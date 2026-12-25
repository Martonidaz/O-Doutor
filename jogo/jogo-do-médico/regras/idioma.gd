extends Translation
# Traduz o jogo na hora de mostrar. Por dentro, tudo continua em português: as falas, as vozes e a partida.
# O Godot pergunta "como se diz isto?" a cada texto que vai para um Label, um botão ou um tr().
# A resposta sai de idiomas/en/*.json, onde a chave é a frase em português e o valor é a tradução.

const PASTA := "res://idiomas/"
const LEMBRA := 2000  # quantas respostas ficam guardadas, para não procurar a mesma frase duas vezes

var frases := {}
var moldes: Array[Dictionary] = []  # as frases com lacuna, como "Dia {dia}." ou "%d moedas"
var memoria := {}
var comandos: Translation  # troca "Press N" por "Tap Sleep" em quem joga com o dedo, e o mesmo no controle
var lacuna := RegEx.create_from_string("\\{\\w+\\}|%\\+?0?\\d*[ds]|%%")
var fim_de_frase := RegEx.create_from_string("(?<=[.!?)\"])\\s+")


static func criar(lingua: String) -> Translation:
	var novo := new()
	novo.locale = lingua
	for arquivo in DirAccess.get_files_at(PASTA + lingua):
		if arquivo.ends_with(".json"):
			novo.juntar(JSON.parse_string(FileAccess.get_file_as_string(PASTA + lingua + "/" + arquivo)))
	# O molde com mais letras fixas é o mais certeiro: ele é tentado primeiro.
	novo.moldes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.fixas > b.fixas)
	return novo


func juntar(novas: Dictionary) -> void:
	for original: String in novas:
		frases[original] = novas[original]
		if lacuna.search(original):
			var molde := fazer_molde(original, novas[original])
			if molde.fixas >= 3:  # "{a} {b}" serviria para qualquer coisa
				moldes.append(molde)


# De "Dia {dia}." para uma busca que aceita "Dia 7." e separa o 7.
func fazer_molde(original: String, traducao: String) -> Dictionary:
	var busca := "^"
	var maior := ""  # o maior pedaço fixo: se ele não está no texto, nem vale a pena procurar
	var fixas := 0
	var nomes: Array[String] = []
	var ate := 0
	for achado in lacuna.search_all(original) + [null]:
		var pedaco := original.substr(ate, (achado.get_start() if achado else original.length()) - ate)
		busca += escapar(pedaco)
		fixas += pedaco.strip_edges().length()
		if pedaco.length() > maior.length():
			maior = pedaco
		if achado == null:
			break
		ate = achado.get_end()
		var nome: String = achado.get_string()
		if nome == "%%":
			busca += "%"
			continue
		busca += "([+-]?\\d+)" if nome.ends_with("d") and nome.begins_with("%") else "(.+?)"
		nomes.append(nome)
	return {"busca": RegEx.create_from_string("(?s)" + busca + "$"), "maior": maior, "fixas": fixas, "nomes": nomes, "traducao": traducao}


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


# Do mais certo ao menos certo. O que ninguém traduziu ainda volta em português.
func traduzir(texto: String) -> String:
	if frases.has(texto):
		return frases[texto]
	var limpo := texto.strip_edges()
	if limpo == "" or limpo.is_valid_float():
		return texto
	if limpo != texto:
		var comeco := texto.find(limpo)
		return texto.left(comeco) + traduzir(limpo) + texto.substr(comeco + limpo.length())
	var pronto := pelos_moldes(texto)
	if pronto != "":
		return pronto
	if "\n" in texto:
		return "\n".join(Array(texto.split("\n")).map(traduzir))
	pronto = por_partes(texto, separar(texto), " ")
	if pronto == texto and ", " in texto:
		pronto = por_partes(texto, Array(texto.split(", ")), ", ")
	if pronto == texto and texto.length() > 2 and texto.ends_with("."):  # uma palavra de lista com ponto no fim
		var palavra := texto.trim_suffix(".")
		return frases.get(palavra, palavra) + "."
	return pronto


func pelos_moldes(texto: String) -> String:
	for molde in moldes:
		if not molde.maior in texto:
			continue
		var achado: RegExMatch = molde.busca.search(texto)
		if achado == null:
			continue
		# Uma lacuna que engoliu duas linhas é outra frase colada nesta: deixa para depois, linha por linha.
		if range(1, molde.nomes.size() + 1).any(func(i: int) -> bool: return "\n" in achado.get_string(i)):
			continue
		return preencher(molde, achado)
	return ""


# "{nome}" vai para o lugar do mesmo nome. "%d" e "%s" vão na ordem em que aparecem.
func preencher(molde: Dictionary, achado: RegExMatch) -> String:
	var com_nome := {}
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
			var dito: String = frases[pedaco] if frases.has(pedaco) else pelos_moldes(pedaco)
			if dito != "":
				pronto.append(dito)
				break
			ate -= 1
		if ate == i:  # esta parte ninguém traduziu
			pronto.append(partes[i])
			ate = i + 1
		i = ate
	return cola.join(pronto)
