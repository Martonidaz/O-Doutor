extends Translation
# Traduz o jogo na hora de mostrar. Por dentro, tudo continua em português: as falas, as vozes e a partida.
# O Godot pergunta "como se diz isto?" a cada texto que vai para um Label, um botão ou um tr().
# A resposta sai de idiomas/en/*.json, onde a chave é a frase em português e o valor é a tradução.

const Tempo = preload("res://regras/tempo.gd")
const PASTA := "res://idiomas/"
const DE_NOITE := {"Good morning": "Good evening", "Good afternoon": "Good evening", "good morning": "good evening", "good afternoon": "good evening", "Morning, doc": "Evening, doc"}
const MAIOR_MOLDE := 12  # nenhuma frase com lacuna tem mais partes que isto: juntar mais seria procurar à toa
const LEMBRA := 2000  # quantas respostas ficam guardadas, para não procurar a mesma frase duas vezes

var frases := {}
var moldes: Array[Dictionary] = []  # as frases com lacuna, como "Dia {dia}." ou "%d moedas"
var por_palavra := {}  # palavra -> os moldes que só servem se ela estiver no texto
var palavra := RegEx.create_from_string("(*UCP)\\w+")
var memoria := {}
var comandos: Translation  # troca "Press N" por "Tap Sleep" em quem joga com o dedo, e o mesmo no controle
var faltas := 0  # quantos pedaços ficaram em português
var numero_na_frente := RegEx.create_from_string("(?s)^([\\d/?%]+ {2,}|[♪●○•] +)(.+)$")
var aviso_no_fim := RegEx.create_from_string("^(.+?)( {2,})(\\(.+\\))$")  # "Brigar  (30%)"
var numero_no_fim := RegEx.create_from_string("^([^.!?:,]{3,})( \\d+)$")  # "milho verde 4"
var ditas := {}  # o que já se procurou: a tradução e quantos pedaços dela ficaram em português
var caminhos: Array[Callable] = [pelos_moldes, sem_aspas, linha_por_linha, com_quem_fala, frase_por_frase, pelos_moldes.bind(true),
	com_aviso, com_numero, item_por_item, juntar_nomes, com_outra_cara]
var quem_fala := RegEx.create_from_string("(?s)^([^:.!?\"(\\n]{2,40}):( +)(.+)$")
var lacuna := RegEx.create_from_string("\\{\\w+\\}|%\\+?0?\\d*[ds]|%%")
var fim_de_frase := RegEx.create_from_string("(?<=[.!?)\"])\\s+")


# As pastas seguintes passam por cima das primeiras: "en_ela" só tem as frases que mudam quando quem joga é mulher.
static func criar(lingua: String, por_cima := "") -> Translation:
	var novo := new()
	novo.locale = lingua
	var todas := {}
	for pasta: String in [lingua, por_cima]:
		for arquivo in DirAccess.get_files_at(PASTA + pasta) if pasta else PackedStringArray():
			if arquivo.ends_with(".json"):
				todas.merge(JSON.parse_string(FileAccess.get_file_as_string(PASTA + pasta + "/" + arquivo)), true)
	novo.juntar(todas)
	# O molde com mais letras fixas é o mais certeiro: ele é tentado primeiro.
	novo.moldes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.fixas > b.fixas)
	for i in novo.moldes.size():
		novo.por_palavra.get_or_add(novo.palavra_que_marca(novo.moldes[i].fixos), []).append(i)
	return novo


func juntar(novas: Dictionary) -> void:
	for original: String in novas:
		guardar(original, novas[original])
		# De noite, regras/tempo.gd troca o "Bom dia" da fala. A tradução troca junto.
		var de_noite := Tempo.saudar(original, 0.0)
		if de_noite != original and not novas.has(de_noite):
			var dito := Tempo.saudar(novas[original], 0.0)  # idiomas/ela também é em português
			for de_dia: String in DE_NOITE:
				dito = dito.replace(de_dia, DE_NOITE[de_dia])
			guardar(de_noite, dito)


func guardar(original: String, traducao: String) -> void:
	frases[original] = traducao
	# ", de luto" e " Veio de: {de}." entram coladas em outra frase: valem também sem a vírgula e sem o espaço.
	var solta := original.trim_prefix(", ").strip_edges()
	if solta != original and not frases.has(solta):
		guardar(solta, traducao.trim_prefix(", ").strip_edges())
	if lacuna.search(original):
		var molde := fazer_molde(original, traducao)
		if molde.fixas >= 3:  # "{a} {b}" serviria para qualquer coisa
			moldes.append(molde)


# A palavra mais comprida das partes fixas. Só vale testar o molde nos textos que têm essa palavra.
# As das pontas não contam: em "{dias} dias{rustica}", o texto pode ter "diasrústicos", que é outra palavra.
func palavra_que_marca(fixos: Array[String]) -> String:
	var maior := ""
	for pedaco in fixos:
		for achado in palavra.search_all(pedaco):
			var ponta := achado.get_start() == 0 or achado.get_end() == pedaco.length()
			if not ponta and achado.get_string().length() > maior.length():
				maior = achado.get_string()
	return maior


# De "Dia {dia}." para uma busca que aceita "Dia 7." e separa o 7.
func fazer_molde(original: String, traducao: String) -> Dictionary:
	var busca := "^"
	var fixos: Array[String] = []  # os pedaços sem lacuna: se algum não está no texto, nem vale a pena procurar
	var fixas := 0
	var nomes: Array[String] = []
	var vazias: Array[String] = []
	var ate := 0
	var achados := lacuna.search_all(original)
	for i in achados.size() + 1:
		var achado: RegExMatch = achados[i] if i < achados.size() else null
		var pedaco := original.substr(ate, (achado.get_start() if achado else original.length()) - ate)
		busca += escapar(pedaco)
		fixas += pedaco.strip_edges().length()
		if pedaco != "":
			fixos.append(pedaco)
		if achado == null:
			break
		var nome: String = achado.get_string()
		if nome == "%%":
			busca += "%"
		elif nome.begins_with("{") and i > 0 and ate > 0 and pedaco == "" and nomes:
			vazias.append(nome)  # "{nome}{e_outro}": não dá para saber onde uma acaba, então a primeira leva as duas
		elif nome.begins_with("%") and nome.ends_with("d"):
			busca += "([+-]?\\d+)"
			nomes.append(nome)
		else:
			# Colada na palavra ou no ponto, como em "{dias} dias{rustica}", a lacuna às vezes vem vazia.
			var colada := pedaco != "" and not pedaco.right(1) in " \n\"(“"
			busca += "(.*?)" if colada else "(.+?)"
			nomes.append(nome)
		ate = achado.get_end()
	return {"busca": RegEx.create_from_string("(?s)" + busca + "\\z"), "fixos": fixos, "fixas": fixas, "nomes": nomes, "vazias": vazias, "linhas": "\n" in original, "citada": "\"{" in original and fixas >= 20, "traducao": traducao}


static func escapar(texto: String) -> String:
	var pronto := ""
	for letra in texto:
		pronto += "\\" + letra if letra in "\\.^$|?*+()[]{}" else letra
	return pronto


func _get_message(original: StringName, _contexto: StringName) -> StringName:
	if not memoria.has(original):
		if memoria.size() >= LEMBRA:
			memoria.clear()
		var pronto := traduzir(String(original))
		memoria[original] = StringName(comandos.trocar(pronto) if comandos else pronto)
	return memoria[original]


# O que ninguém traduziu ainda volta em português. "faltas" soma quantos pedaços ficaram assim.
func traduzir(texto: String) -> String:
	if frases.has(texto):
		return frases[texto]
	if not ditas.has(texto):
		if ditas.size() >= LEMBRA:
			ditas.clear()
		var antes := faltas
		var pronto := procurar(texto)
		ditas[texto] = [pronto, faltas - antes]
		faltas = antes
	faltas += ditas[texto][1]
	return ditas[texto][0]


# Tenta cada caminho, do mais certo ao menos certo, e para no primeiro que não deixa nada em português.
# Se todos deixam alguma coisa, fica o que deixa menos.
func procurar(texto: String) -> String:
	var limpo := texto.strip_edges()
	if limpo == "" or limpo.is_valid_float():
		return texto
	if limpo != texto:
		var comeco := texto.find(limpo)
		return texto.left(comeco) + traduzir(limpo) + texto.substr(comeco + limpo.length())
	var achado := numero_na_frente.search(texto)
	if achado:
		return achado.get_string(1) + traduzir(achado.get_string(2))
	var melhor := texto
	var faltou := 0 if so_nomes(texto) else 1000
	var antes := faltas
	for caminho: Callable in caminhos:
		faltas = antes
		var pronto: String = caminho.call(texto)
		if pronto in ["", texto]:
			continue
		if faltas - antes < faltou or melhor == texto and faltas - antes <= faltou:
			melhor = pronto
			faltou = faltas - antes
			if faltou == 0:
				break
	faltas = antes + (1 if faltou == 1000 else faltou)
	return melhor


# O que vem em volta da frase: "(pensando)", "\"Pois não.\"".
func sem_aspas(texto: String) -> String:
	if texto.length() < 3 or not texto[0] + texto[-1] in ["()", "\"\""] or texto[0] in texto.substr(1, texto.length() - 2):
		return ""
	return texto[0] + traduzir(texto.substr(1, texto.length() - 2)) + texto[-1]


# "Pedir para entrar     (convencer: 40%)"
func com_aviso(texto: String) -> String:
	var achado := aviso_no_fim.search(texto)
	return traduzir(achado.get_string(1)) + achado.get_string(2) + traduzir(achado.get_string(3)) if achado else ""


# "milho verde 4"
func com_numero(texto: String) -> String:
	var achado := numero_no_fim.search(texto)
	return traduzir(achado.get_string(1)) + achado.get_string(2) if achado else ""


# "Dona Zefa: Bom dia, doutor." e "Conhecidos: Dona Zefa"
func com_quem_fala(texto: String) -> String:
	var achado := quem_fala.search(texto)
	if achado == null:
		return ""
	var quem := achado.get_string(1)
	var dito := traduzir(quem) + ":"
	if dito == quem + ":":
		dito = traduzir(quem + ":")
		if dito == quem + ":" and not so_nomes(quem):
			return ""
	return dito + achado.get_string(2) + traduzir(achado.get_string(3))


func linha_por_linha(texto: String) -> String:
	return por_partes(texto, Array(texto.split("\n")), "\n") if "\n" in texto else ""


func frase_por_frase(texto: String) -> String:
	return por_partes(texto, separar(texto), " ") if not "\n" in texto else ""


func item_por_item(texto: String) -> String:
	for cola: String in ["   ", " · ", ", "]:
		if cola in texto and not "\n" in texto:
			return por_partes(texto, Array(texto.split(cola)), cola)
	return ""


# "milho verde" quando só "Milho verde" foi traduzido, ou o contrário, ou com o ponto do fim da lista.
func com_outra_cara(texto: String) -> String:
	if texto.length() > 2 and texto.ends_with("."):
		var sem_ponto := texto.trim_suffix(".")
		var dita := traduzir(sem_ponto)
		return dita + "." if dita != sem_ponto else texto
	var letra := texto.left(1)
	var trocada := (letra.to_upper() if letra == letra.to_lower() else letra.to_lower()) + texto.substr(1)
	if not frases.has(trocada):
		return texto
	var dito: String = frases[trocada]
	return (dito.left(1).to_lower() if letra == letra.to_lower() else dito.left(1).to_upper()) + dito.substr(1)


# "folgado" aceita que a lacuna leve mais de uma frase, como o recado inteiro em "{nome}: {recado}".
func pelos_moldes(texto: String, folgado := false) -> String:
	var quais: Array = por_palavra.get("", []).duplicate()
	var vistas := {"": true}
	for achada in palavra.search_all(texto):
		var qual := achada.get_string()
		if not vistas.has(qual):
			vistas[qual] = true
			quais.append_array(por_palavra.get(qual, []))
	quais.sort()
	for i: int in quais:
		var molde := moldes[i]
		if not tem_os_fixos(texto, molde.fixos):
			continue
		var achado: RegExMatch = molde.busca.search(texto)
		if achado == null:
			continue
		# Uma lacuna que engoliu duas linhas é outra frase colada nesta: deixa para depois, linha por linha.
		if range(1, molde.nomes.size() + 1).any(func(i: int) -> bool:
				return "\n" in achado.get_string(i) and not molde.linhas or not (folgado or molde.citada) and fim_de_frase.search(achado.get_string(i)) != null):
			continue
		return preencher(molde, achado)
	return ""


# "Rita e Juca" vira "Rita and Juca", mas só quando os dois lados são nomes ou coisas já traduzidas.
func juntar_nomes(texto: String) -> String:
	if texto.begins_with("e "):
		return "%s %s" % [frases.get("e", "e"), traduzir(texto.substr(2))]
	for cola: String in [" e ", " ou "]:
		var meio := texto.rfind(cola)
		if meio < 1:
			continue
		var lados := [texto.left(meio), texto.substr(meio + cola.length())]
		var ditos := lados.map(traduzir)
		if range(2).all(func(i: int) -> bool: return ditos[i] != lados[i] or so_nomes(lados[i])):
			return "%s %s %s" % [ditos[0], frases.get(cola.strip_edges(), cola.strip_edges()), ditos[1]]
	return texto


func so_nomes(texto: String) -> bool:
	return Array(texto.split(" ")).all(func(palavra: String) -> bool:
		return palavra in ["de", "da", "do", "das", "dos"] or palavra.left(1) != palavra.left(1).to_lower())


# Bem mais rápido que a busca com lacunas, e descarta quase todos os moldes.
func tem_os_fixos(texto: String, fixos: Array[String]) -> bool:
	var ate := 0
	for pedaco in fixos:
		ate = texto.find(pedaco, ate)
		if ate < 0:
			return false
		ate += pedaco.length()
	return true


# "{nome}" vai para o lugar do mesmo nome. "%d" e "%s" vão na ordem em que aparecem.
func preencher(molde: Dictionary, achado: RegExMatch) -> String:
	var com_nome := {}
	for nome: String in molde.vazias:
		com_nome[nome] = ""
	var na_ordem: Array[String] = []
	for i in molde.nomes.size():
		var valor := traduzir(achado.get_string(i + 1))
		if molde.nomes[i].begins_with("{"):
			com_nome[molde.nomes[i]] = valor
		else:
			na_ordem.append(valor)
	var pronto := ""
	var ate := 0
	for lugar in lacuna.search_all(molde.traducao):
		pronto += molde.traducao.substr(ate, lugar.get_start() - ate)
		var nome := lugar.get_string()
		if nome == "%%":
			pronto += "%"
		elif nome.begins_with("{"):
			pronto += com_nome.get(nome, nome)
		else:
			pronto += na_ordem.pop_front() if na_ordem else nome
		ate = lugar.get_end()
	return pronto + molde.traducao.substr(ate)


func separar(texto: String) -> Array:
	var partes := []
	var ate := 0
	for achado in fim_de_frase.search_all(texto):
		partes.append(texto.substr(ate, achado.get_start() - ate))
		ate = achado.get_end()
	partes.append(texto.substr(ate))
	return partes


# O jogo cola frases umas nas outras. Procura o maior começo conhecido e segue do ponto em que ele acaba.
func por_partes(texto: String, partes: Array, cola: String) -> String:
	if partes.size() < 2:
		return texto
	var pronto := []
	var i := 0
	while i < partes.size():
		var ate := partes.size() if i > 0 else partes.size() - 1
		while ate > i:
			var pedaco := cola.join(partes.slice(i, ate))
			var dito: String = frases[pedaco] if frases.has(pedaco) else "" if partes[ate - 1] == "" or ate - i > MAIOR_MOLDE else pelos_moldes(pedaco)
			if dito != "":
				pronto.append(dito)
				break
			ate -= 1
		if ate == i:  # esta parte ninguém traduziu
			pronto.append(traduzir(partes[i]))
			ate = i + 1
		i = ate
	return cola.join(pronto)
