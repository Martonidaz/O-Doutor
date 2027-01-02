extends Node3D
# Chamar na porta, entrar, tomar café, viver uma cena errada, brigar e levar favores.
# As contas estão em regras/convivio.gd, os textos em textos/moradas.json e a sala em vila/interior.gd.

const Convivio = preload("res://regras/convivio.gd")
const Gente = preload("res://vila/gente.gd")
const Aparencia = preload("res://vila/aparencia.gd")
const Pessoa = preload("res://vila/pessoa.tscn")
const Vida = preload("res://regras/vida.gd")
const Interior = preload("res://vila/interior.gd")
const Crimes = preload("res://regras/crimes.gd")
const Dificuldade = preload("res://regras/dificuldade.gd")
const FLAGRANTE := 0.45  # a chance de o dono voltar enquanto o médico mexe no que não é seu
const LONGE := Vector3(80, 0.04, -45)  # fora do mapa, como a casa do Bento, e um dedo acima da areia
const DIANTE_DA_PORTA := 1.2  # metros: uma porta só chama quem está na frente dela
const CASA_DO_BENTO := 6  # a posição dela na lista de casas
const COM_A_ROTINA_DO_PAI := {"Inacia": "Tonho"}
const VIDA_NO_FIM_DA_BRIGA := 30  # abaixo disso, o médico é posto para fora

var vila: Node3D
var textos: Dictionary
var tudo: Dictionary  # o arquivo inteiro: moradores, cenas, objetos e favores
var fichas := {}  # o id de cada morador e o que se sabe dele
var portas := {}  # a casa de cada id
var dentro := ""  # o id de quem mora na casa onde o médico está
var sala: Node3D
var dono: Node3D  # o boneco de quem mora aqui, se está em casa
var bem_vindo := false
var companheiro: Node3D  # quem casou com o dono da casa e veio morar aqui
var id_do_companheiro := ""
var brigao: CharacterBody3D
var pediu_calma := false
var objeto := {}
var emprestados: Array[Node3D] = []  # quem veio da rua para a sala. O lugar de onde veio fica na marca "rua"


func comecar(dona: Node3D) -> void:
	vila = dona
	tudo = JSON.parse_string(FileAccess.get_file_as_string("res://textos/moradas.json"))
	# Quem pediu ou esperava o favor morreu: não há mais a quem entregar.
	if Partida.favor != "" and not Vida.favor_vale(Partida, favor_na_mao()):
		Partida.favor = ""
	textos = tudo.textos
	var casas := vila.get_node("Casas").get_children()
	for id: String in tudo.moradores:
		var ficha: Dictionary = tudo.moradores[id]
		var paciente: Dictionary = vila.ficha_de(id)
		ficha.nome = ficha.get("nome", vila.textos.nomes.get(id, paciente.get("nome", id)))
		ficha.apelido = ficha.nome.split(",")[0]  # "Nicolau, o mascate" é Nicolau
		ficha.voz = ficha.nome
		morar(id, ficha, casas)
	# Os de fora que já chegaram.
	for id: String in Vida.ler().vindos:
		if Vida.mora(Partida, id):
			var ficha: Dictionary = Vida.ler().vindos[id].duplicate()
			ficha.apelido = ficha.nome
			ficha.voz = ficha.nome
			morar(id, ficha, casas)
	# As outras casas são de gente que não aparece na história, mas também abre a porta.
	var n := 0
	var com_nome: Array = Vida.casas_do_comeco().values()
	for i in casas.size():
		if i == CASA_DO_BENTO or i in com_nome:
			continue
		if casas[i] in portas.values() or not Vida.mora(Partida, "vizinho_%d" % i):
			n += 1  # a casa mudou de dono, mas os vizinhos seguintes continuam os mesmos
			continue
		var modelo: Dictionary = tudo.vizinhos[n % tudo.vizinhos.size()]
		var ficha := modelo.duplicate()
		ficha.nome = modelo.nomes[n / tudo.vizinhos.size() % modelo.nomes.size()]
		ficha.apelido = ficha.nome
		ficha.fixo = {"usa_saia": modelo.saia}  # o resto do corpo é sorteado pelo nome
		instalar("vizinho_%d" % i, ficha, casas[i])
		n += 1


func instalar(id: String, ficha: Dictionary, casa: Node3D) -> void:
	ficha.dica = textos.chamar.format({"nome": ficha.apelido})
	fichas[id] = ficha
	portas[id] = casa


# Quem foi embora continua com ficha, porque ainda se fala dele, mas fica sem porta.
# Quem casou e mudou também: a porta é do outro.
func morar(id: String, ficha: Dictionary, casas: Array) -> void:
	if ficha.get("vida", {}).has("trabalho"):
		ficha.sai = ficha.vida.trabalho.quando
	var casa: int = Vida.casa_de(Partida, id)
	if casa >= 0 and Vida.mora(Partida, id):
		instalar(id, ficha, casas[casa])
	else:
		ficha.dica = ""
		fichas[id] = ficha


func casa_de(id: String) -> Node3D:
	if portas.has(id):
		return portas[id]
	var com: String = Partida.povo.gente.get(id, {}).get("mora", "")
	return portas.get(com, vila.get_node("Casas").get_child(maxi(0, int(fichas[id].get("casa", 0)))))


# Quem casou e veio morar na casa desta pessoa, ou "".
func quem_mora_junto(id: String) -> String:
	for outro: String in Partida.povo.gente:
		if Partida.povo.gente[outro].mora == id and Vida.mora(Partida, outro):
			return outro
	return ""


# Bateu na porta: atende o dono ou, se ele saiu, quem mora com ele.
func quem_atende(id: String) -> String:
	var junto := quem_mora_junto(id)
	return junto if junto != "" and not em_casa(id) and em_casa(junto) else id


# --- Quem está em casa -------------------------------------------------------

# Quem tem um boneco na rua: os oito moradores, Inácia e Zé.
func na_rua(id: String) -> Node3D:
	if vila.vida.na_lida.has(id):
		return vila.vida.na_lida[id].boneco
	return vila.cultura.ze if id == "Ze" else vila.get_node("Moradores").get_node_or_null(id)


func quando() -> String:
	return Convivio.periodo(vila.hora_de_agora())


func em_casa(id: String) -> bool:
	var ficha: Dictionary = fichas[id]
	var hora := quando()
	if not Partida.vivo(id) or vila.vida.na_lida.has(id):
		return false  # morreu, foi embora ou está no trabalho, à vista de todos
	if em_obra(id):
		return false  # está do lado de fora, com o martelo
	if em_cena(id):
		return false  # está na cena da história que espera na rua
	if Partida.tem_paciente() and Partida.fila[0] == posicao_na_fila(id):
		return false  # está no alpendre do consultório
	if hora == "noite" and vila.forro.ligado and not ficha.get("caseiro", false):
		return false  # está no forró
	if ficha.has("em_casa"):
		return hora in ficha.em_casa
	return not hora in ficha.get("sai", [])


func em_obra(id: String) -> bool:
	return Partida.obras.has("casa:%d" % vila.get_node("Casas").get_children().find(casa_de(id)))


# Numa cena da história, tocando agora ou à espera na rua, ou chamando para uma conversa.
func em_cena(id: String) -> bool:
	return vila.cena.quem_chama == id or (vila.cena.tocando or vila.cena.espera_na_rua()) and vila.cena.atores.has(id)


func posicao_na_fila(id: String) -> int:
	return vila.textos_da_consulta.pacientes.find_custom(func(p: Dictionary) -> bool: return p.id == id)


# Quem está em casa não está na rua. A marca "recolhido" evita trazer de volta quem sumiu por outro motivo.
func recolher() -> void:
	var todos := COM_A_ROTINA_DO_PAI.keys() + fichas.keys().filter(func(id: String) -> bool: return na_rua(id) != null)
	for id: String in todos:
		var boneco := na_rua(id)
		var foi: bool = em_casa(id) if fichas.has(id) else filha_em_casa()  # ou com o pai
		if not Partida.vivo(id):
			boneco.hide()
		elif foi:
			boneco.hide()
			boneco.set_meta("recolhido", true)
		elif boneco.has_meta("recolhido") and not (vila.cena.espera_na_rua() and vila.cena.atores.has(id)):  # na cena já há outro boneco dele
			boneco.show()
			boneco.remove_meta("recolhido")


# No primeiro dia, e sempre que Seu Tonho é o doente, Inácia está com ele no alpendre (o boneco "Filha").
func com_o_pai() -> bool:
	return Partida.dia == 1 or Partida.tem_paciente() and Partida.fila[0] == posicao_na_fila(COM_A_ROTINA_DO_PAI.Inacia)


func filha_em_casa() -> bool:
	return com_o_pai() or quando() in ["noite", "madrugada"] and not vila.forro.ligado and not em_cena("Inacia")


func boneco_de(id: String) -> Node3D:
	var novo := Pessoa.instantiate()
	var modelo := na_rua(id)
	if modelo:
		Aparencia.copiar(modelo, novo)
	else:
		Aparencia.vestir(novo, fichas[id].nome, fichas[id].get("fixo", {}))
	return novo


# --- O que E faz -------------------------------------------------------------

func alvos_da_rua() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var favor := favor_na_mao()
	if favor:
		lista.append({"no": destino(), "dica": favor.dica, "acao": entregar.bind(favor), "alcance": 1.8, "cede": 0.0 if destino() != casa_de(favor.leva_a).get_node("Frente") else 0.5})
	for id: String in portas:
		var casa: Node3D = portas[id]
		if not vila.tem_visita(casa) and not em_obra(id) and not vila.borboleta.socorro.arde(casa):
			lista.append({"no": casa.get_node("Frente"), "dica": fichas[id].dica,
				"acao": chamar.bind(id), "alcance": DIANTE_DA_PORTA,
				# Bem na soleira a porta ganha. De longe, ela cede a vez a quem está na rua.
				"cede": 0.0 if vila.distancia(casa.get_node("Frente")) < 0.6 else 1.0})
	return lista


func alvos_de_dentro() -> Array[Dictionary]:
	if vila.borboleta.socorro.dentro_de:
		return vila.borboleta.socorro.alvos_de_dentro()
	var lista: Array[Dictionary] = []
	if brigao:
		if not pediu_calma:
			lista.append({"no": brigao, "dica": textos.briga.dica, "acao": pedir_calma, "alcance": 2.2})
		lista.append({"no": sala.saida, "dica": textos.briga.fugir, "acao": fugir, "alcance": 1.6})
		return lista
	lista.append({"no": sala.saida, "dica": textos.sair, "acao": sair, "alcance": 1.6})
	if dono:
		lista.append({"no": dono, "dica": textos.falar.format({"nome": fichas[dentro].apelido}), "acao": falar})
		if bem_vindo and not "cafe:" + dentro in Partida.feito_hoje:
			lista.append({"no": sala.mesa, "dica": textos.cachaca if fichas[dentro].get("cachaca", false) else textos.cafe, "acao": tomar_cafe, "alcance": 1.6})
		if companheiro:
			lista.append({"no": companheiro, "dica": textos.falar.format({"nome": fichas[id_do_companheiro].apelido}),
				"acao": func() -> void: vila.prosa.solta(id_do_companheiro, fichas[id_do_companheiro].cafe.pick_random())})
	elif objeto and not "objeto:" + dentro in Partida.feito_hoje:
		lista.append({"no": sala.objeto, "dica": objeto.dica, "acao": mexer, "alcance": 1.6})
	if not dono and Partida.aconteceu("cometeu_roubo", dentro, Crimes.DIAS_ENTRE_ROUBOS) == 0:
		lista.append({"no": sala.mesa, "dica": vila.perigo.textos.crimes.gaveta, "acao": roubar_gaveta, "alcance": 1.6})
	return lista


# --- Uma escolha com consequência --------------------------------------------

func opcao(texto: String, acao: Callable, ativa := true) -> Dictionary:
	return {"texto": texto, "acao": acao, "ativa": ativa}


func escrever(texto: String, id: String) -> String:
	return texto.format({"nome": fichas[id].apelido})


# O narrador conta. O nome de quem mora na casa entra no lugar de {nome}.
func contar(texto: String, id: String) -> void:
	Som.falar_em_fila("Narrador", Som.pedacos(texto, fichas[id].apelido))


# Mostra um texto e as respostas dele. "depois" recebe a resposta que valeu: a escolhida ou a falha dela.
# "de_todos" marca o que pode acontecer em qualquer casa: aí quem conta o fim é o narrador.
func perguntar(id: String, fala: String, respostas: Array, depois: Callable, de_todos := false) -> void:
	var opcoes: Array[Dictionary] = []
	for resposta: Dictionary in respostas:
		var texto: String = resposta.texto
		if resposta.has("jeito"):
			texto = vila.prosa.escrever_chance(id, texto, resposta.jeito)
		elif resposta.get("convencer", false):
			texto += "     (convencer: %d%%)" % Partida.chance_de_convencer(id)
		opcoes.append(opcao(texto, resolver.bind(id, resposta, depois, de_todos), Partida.pode_viver(resposta)))
	if opcoes.all(func(item: Dictionary) -> bool: return not item.ativa):
		opcoes.append(opcao(textos.opcoes.embora, depois.bind({})))
	vila.painel.mostrar(fichas[id].nome, escrever(fala, id), opcoes)


func resolver(id: String, resposta: Dictionary, depois: Callable, de_todos := false) -> void:
	var valeu := resposta
	if resposta.has("jeito"):
		if not Partida.tentar_jeito(resposta.jeito, id):
			valeu = resposta.falha
	elif resposta.get("convencer", false) and not Partida.convencer(id):
		valeu = resposta.falha
	mudar(id, valeu)
	if int(valeu.get("dinheiro", 0)) != 0:
		Som.tocar("moeda")
	var fim := escrever(valeu.fim, id)
	if de_todos:
		contar(valeu.fim, id)
	else:
		Som.falar(fichas[id].voz, fim)
	var opcoes: Array[Dictionary] = [opcao(textos.opcoes.seguir, depois.bind(valeu))]
	vila.painel.mostrar(fichas[id].nome, fim, opcoes)


# Quando a pessoa passa a ver o médico de outro jeito, quem avisa é vila.avisar_afinidade.
func mudar(id: String, efeito: Dictionary) -> void:
	Partida.conviver(id, efeito)
	vila.perigo.policiar()


func uma_vez_por_dia(chave: String, id: String, efeito: Dictionary) -> void:
	if not chave + id in Partida.feito_hoje:
		Partida.feito_hoje.append(chave + id)
		mudar(id, efeito)


# --- Na porta ----------------------------------------------------------------

func chamar(id: String) -> void:
	id = quem_atende(id)
	var folha: Node3D = casa_de(id).get_node("%Porta")
	await vila.agir(func() -> void:
		await vila.jogador.caminhar_ate(casa_de(id).get_node("Frente").global_position)
		await vila.gestos.virar(vila.jogador.boneco, folha.global_position)
		for i in 3:
			Som.tocar("madeira", folha, 1.3)
			await vila.gestos.esperar(0.18)
		await vila.gestos.esperar(0.5))
	vila.abrir_painel()
	if not em_casa(id):
		ninguem_responde(id, "vazia")
	elif Convivio.ocupado(id, Partida.dia, quando()):
		ninguem_responde(id, "invadiu")
	else:
		await abrir_a_porta(id)
		receber(id)


func ninguem_responde(id: String, como: String) -> void:
	vila.gestos.enquadrar(vila.jogador.global_position, casa_de(id).global_position)
	var opcoes: Array[Dictionary] = [
		opcao(textos.opcoes.sem_licenca, entrar.bind(id, como)),
		opcao(textos.opcoes.recado, func() -> void:
			uma_vez_por_dia("recado:", id, {"intimidade": 3})
			dizer_na_porta(id, textos.recado, "Narrador")),
		opcao(textos.opcoes.embora, despedir.bind(id)).merged({"sai": true})]
	vila.painel.mostrar(fichas[id].nome, textos.vazia if como == "vazia" else textos.ocupado, opcoes)


# A folha abre, e quem mora ali aparece na soleira.
func abrir_a_porta(id: String) -> void:
	var casa := casa_de(id)
	Som.tocar("porta_abre", casa)
	await casa.get_node("%Porta").mover(1.6, 0.5)
	dono = boneco_de(id)
	casa.add_child(dono)
	dono.position = Vector3(0, 0, 2.2)
	await chegar_perto(dono)
	vila.gestos.falar(dono)


# Quem é da rua cumprimenta sozinho ao ver o médico. "atento" cala isso enquanto dura a conversa.
func chegar_perto(pessoa: Node3D) -> void:
	if "atento" in pessoa:
		vila.interlocutor = pessoa
		pessoa.atento = true
	vila.gestos.aproximar(pessoa)  # sem esperar: a conversa começa enquanto ele chega


func acolhida(id: String) -> int:
	return Convivio.acolhida(Partida.intimidade.get(id, 0), int(fichas[id].jeito), Partida.fama, Partida.honra, quando()) + Partida.Estado.soma(Partida.estados(), "porta")


func receber(id: String) -> void:
	var jeito := Convivio.reacao(acolhida(id))
	var de_madrugada := quando() == "madrugada"
	var fala: String = fichas[id].falas["sono" if de_madrugada else jeito]
	if Partida.embriaguez > 0.5 and jeito != "convida":
		fala = textos.bebado
	Som.falar(fichas[id].voz, fala)
	var opcoes: Array[Dictionary] = []
	if de_madrugada and jeito != "convida":
		uma_vez_por_dia("acordou:", id, {"fama": -1, "intimidade": -4})
	match jeito:
		"convida":
			opcoes.append(opcao(textos.opcoes.entrar, entrar.bind(id, "convidado")))
		"porta":
			opcoes.append(opcao("%s     (convencer: %d%%)" % [textos.opcoes.pedir, Partida.chance_de_convencer(id)], pedir_para_entrar.bind(id)))
			opcoes.append(engrossar(id))
		"frio":
			opcoes.append(engrossar(id))
			if de_madrugada:
				opcoes.append(opcao("%s     (convencer: %d%%)" % [textos.opcoes.errou, Partida.chance_de_convencer(id)], errar_de_casa.bind(id)))
			else:
				opcoes.append(opcao(textos.opcoes.desculpa, func() -> void:
					uma_vez_por_dia("saude:", id, {"intimidade": 3})
					dizer_na_porta(id, textos.desculpou)))
			opcoes.append(opcao(textos.opcoes.forcar, forcar.bind(id)))
	if jeito != "frio":
		opcoes.append(opcao(textos.opcoes.saude, func() -> void:
			uma_vez_por_dia("saude:", id, {"intimidade": 5})
			dizer_na_porta(id, "\"%s\"" % textos.saude.pick_random())))
	opcoes.append(opcao(textos.opcoes.embora, despedir.bind(id)).merged({"sai": true}))
	vila.painel.mostrar(fichas[id].nome, fala + "\n\n" + como_vai(id), opcoes)


# Uma linha para o jogador saber em que pé está a amizade.
func como_vai(id: String) -> String:
	var reparou := Partida.estados().filter(func(estado: String) -> bool: return estado in vila.asseio.textos.na_porta)
	var antes: String = vila.asseio.textos.na_porta[reparou[0]] + "\n\n" if reparou else ""
	return antes + vila.prosa.como_vai(id)


func dizer_na_porta(id: String, texto: String, quem: String = fichas[id].voz) -> void:
	Som.falar(quem, texto)
	var opcoes: Array[Dictionary] = [opcao(textos.opcoes.embora, despedir.bind(id))]
	vila.painel.mostrar(fichas[id].nome, escrever(texto, id), opcoes)


func pedir_para_entrar(id: String) -> void:
	# Uma tentativa por dia: insistir até dar certo não é conversa, é sorteio.
	if "pediu:" + id in Partida.feito_hoje or not Partida.convencer(id):
		if not "pediu:" + id in Partida.feito_hoje:
			Partida.feito_hoje.append("pediu:" + id)
		dizer_na_porta(id, textos.pediu.nao)
		return
	Som.falar(fichas[id].voz, textos.pediu.sim)
	var opcoes: Array[Dictionary] = [opcao(textos.opcoes.entrar, entrar.bind(id, "convidado"))]
	vila.painel.mostrar(fichas[id].nome, textos.pediu.sim, opcoes)


# Entrar pelo medo. Dá certo ou não, a pessoa não esquece. Também é uma tentativa por dia.
func engrossar(id: String) -> Dictionary:
	return opcao(textos.opcoes.engrossar + Partida.chance_escrita({"intimidar": true}, id), func() -> void:
		Partida.feito_hoje.append("pediu:" + id)
		var recuou: bool = Partida.intimidar(id)
		mudar(id, {"intimidade": -12})
		if not recuou:
			dizer_na_porta(id, textos.engrossou.nao)
			return
		Som.falar("Narrador", textos.engrossou.sim)
		var opcoes: Array[Dictionary] = [opcao(textos.opcoes.entrar, entrar.bind(id, "convidado"))]
		vila.painel.mostrar(fichas[id].nome, textos.engrossou.sim, opcoes),
		not "pediu:" + id in Partida.feito_hoje)


func errar_de_casa(id: String) -> void:
	var colou: bool = Partida.convencer(id)
	uma_vez_por_dia("errou:", id, {"intimidade": 4 if colou else -4})
	dizer_na_porta(id, textos.errou.sim if colou else textos.errou.nao)


func forcar(id: String) -> void:
	mudar(id, {"honra": -6, "fama": -2, "suspeita": 20, "crime": "invasao", "intimidade": -20})
	vila.noticias.text = textos.forcou
	entrar(id, "forcou")


func despedir(id: String) -> void:
	vila.fechar_painel()
	fechar_a_porta(id)


func fechar_a_porta(id: String) -> void:
	soltar_dono()
	var folha: Node3D = casa_de(id).get_node("%Porta")
	if folha.esta_aberta():
		Som.tocar("porta_fecha", folha)
		folha.mover(0.0)


func soltar_dono() -> void:
	if dono and not dono in emprestados:
		vila.gestos.calar(dono)
		dono.queue_free()
	dono = null


# --- Entrar e sair -----------------------------------------------------------

func entrar(id: String, como: String) -> void:
	vila.fechar_painel()
	var folha: Node3D = casa_de(id).get_node("%Porta")
	await vila.agir(func() -> void:
		if not folha.esta_aberta():
			Som.tocar("porta_abre", folha)
			await folha.mover(folha.ABERTA, 0.4)
		await vila.escurecer(1.0))
	folha.abertura = 0.0
	soltar_dono()
	dentro = id
	bem_vindo = como == "convidado"
	if not Partida.tem_paciente():
		Partida.relogio += Convivio.HORA_POR_VISITA
		Partida.feito_hoje.append("serao")  # de noite, cada visita gasta um pedaço da hora
	montar_sala(como)
	await vila.levar_para(sala.entrada.global_position, 0.0, comecar_visita.bind(como))


func comecar_visita(como: String) -> void:
	vila.ceu.marcar(vila.hora_de_agora(), vila.tempo_de_hoje(), true)
	if como == "forcou":
		expulsar()
		return
	vila.noticias.text = textos.entrou[como]
	var cenas := Convivio.cenas_para(tudo.cenas, dentro, como, quando(), Partida.marcas, Partida.vividas)
	# A cena da própria pessoa vem sempre. As outras, conforme a sorte: ninguém vive um susto por porta.
	var chance: float = {"convidado": 0.3, "vazia": 0.5, "invadiu": 1.0}[como]
	if not cenas.is_empty() and (cenas[0].has("quem") or Partida.dado.randf() < chance):
		viver(cenas[Partida.dado.randi() % cenas.size()])


func montar_sala(como: String) -> void:
	var casa := casa_de(dentro)
	sala = Interior.new()
	add_child(sala)
	sala.global_position = LONGE
	sala.montar(vila.get_node("Mapa"), casa.cor_parede, casa.cor_detalhe, fichas[dentro].get("enfeites", []), vila.hora_de_agora())
	objeto = {}
	if como == "vazia":
		objeto = tudo.objetos[absi(dentro.hash()) % tudo.objetos.size()]
		sala.mostrar_objeto(objeto.id)
	else:
		dono = trazer(dentro, Interior.DONO)
	for id: String in fichas[dentro].get("junto", []):
		if filha_em_casa():
			trazer(id, Interior.JUNTO)
	receber_a_familia()


# Quem mora junto e as crianças que nasceram aqui.
func receber_a_familia() -> void:
	var gente: Dictionary = Partida.povo.gente
	if not gente.has(dentro):
		return
	var outro: String = quem_mora_junto(dentro) if gente[dentro].mora == "" else gente[dentro].mora
	if outro != "" and dono and em_casa(outro):
		companheiro = trazer(outro, Interior.JUNTO)
		id_do_companheiro = outro
	var lugar := 0
	for filho: Dictionary in gente[dentro].filhos:
		var anos := floori((Partida.data - int(filho.nasceu)) / 365.25)
		if anos < 2:
			sala.por_berco()
		elif anos < 14 and lugar < 2:
			var crianca := Pessoa.instantiate()
			Aparencia.vestir(crianca, filho.nome + dentro, {"usa_saia": filho.ela, "idade": "jovem", "altura": Vida.altura_de_crianca(anos),
				"barba": "limpa", "bengala": false, "usa_chapeu": false, "porte": 0.9})
			sala.add_child(crianca)
			crianca.position = Vector3(-0.6 - 0.9 * lugar, 0, 1.7)
			lugar += 1


# Os oito moradores vêm da rua com tudo o que já sabem conversar. Os outros são bonecos novos.
func trazer(id: String, lugar: Vector3) -> Node3D:
	var boneco := na_rua(id)
	if boneco and boneco.get_parent().name == "Moradores":
		boneco.set_meta("rua", boneco.global_transform)
		boneco.show()
		emprestados.append(boneco)
	else:
		boneco = boneco_de(id)
		sala.add_child(boneco)
		boneco.ficar_na_rua()
	boneco.global_position = sala.global_position + lugar
	boneco.rotation.y = 0.0
	return boneco


func sair() -> void:
	var casa := casa_de(dentro)
	await vila.agir(vila.gestos.mexer_na_porta.bind(sala.porta, sala.entrada.global_position, true))
	await por_na_rua(casa)


func por_na_rua(casa: Node3D) -> void:
	# A câmera sai olhando para a rua: meia-volta em relação à frente da casa.
	var folha: Node3D = casa.get_node("%Porta")
	folha.abertura = folha.ABERTA
	await vila.levar_para(casa.get_node("Frente").global_position, casa.global_rotation.y + PI, func() -> void:
		desmontar()
		folha.mover(0.0))


func desmontar() -> void:
	soltar_dono()
	encerrar_briga()
	for boneco in emprestados:
		boneco.global_transform = boneco.get_meta("rua")
		boneco.remove_meta("rua")
	emprestados.clear()
	if sala:
		sala.queue_free()
	sala = null
	companheiro = null
	id_do_companheiro = ""
	dentro = ""
	recolher()


func _process(_delta: float) -> void:
	# Se outra coisa levou o médico embora, a sala não fica para trás.
	if dentro != "" and vila and not vila.conversando and vila.jogador.global_position.x < 60:
		desmontar()


# --- Lá dentro ---------------------------------------------------------------

func viver(cena: Dictionary) -> void:
	Partida.vividas.append(cena.id)
	if cena.get("bicho", false):
		sala.por_bode()
	vila.abrir_painel()
	if dono:
		await chegar_perto(dono)
	else:
		vila.gestos.enquadrar(vila.jogador.global_position, sala.mesa.global_position + Vector3(0, 0, -1.0))
	contar(cena.fala, dentro)
	perguntar(dentro, cena.fala, cena.respostas, depois_da_escolha, not cena.has("quem"))


func depois_da_escolha(resultado: Dictionary) -> void:
	vila.fechar_painel()
	match resultado.get("depois", ""):
		"sai":
			await sair()
		"briga":
			expulsar()
		_:
			bem_vindo = Partida.intimidade.get(dentro, 0) > -15


func falar() -> void:
	vila.abrir_painel()
	await chegar_perto(dono)
	vila.gestos.falar(dono)
	var id := dentro
	var fala: String = fichas[id].falas[Convivio.reacao(acolhida(id))]
	var opcoes: Array[Dictionary] = []
	if vila.tem_conversa(id):
		opcoes.append(opcao(textos.opcoes.assunto, func() -> void:
			vila.fechar_painel()
			vila.conversar(id)))
	if id == "Nicolau":
		opcoes.append(opcao(textos.opcoes.loja, vila.abrir_loja))
	opcoes.append(opcao(textos.opcoes.prosa, func() -> void:
		uma_vez_por_dia("prosa:", id, {"intimidade": 3})
		vila.prosa.solta(id, fichas[id].cafe.pick_random())))
	opcoes.append(opcao(textos.opcoes.favor, oferecer_ajuda))
	opcoes.append_array(vila.perigo.rixa.opcao(dono))
	opcoes.append(opcao(textos.opcoes.voltar, vila.fechar_painel).merged({"sai": true}))
	Som.falar(fichas[id].voz, fala)
	vila.painel.mostrar(fichas[id].nome, fala + "\n\n" + como_vai(id), opcoes)


func responder(texto: String, id := dentro) -> void:
	Som.falar(fichas[id].voz, texto)
	mostrar(texto, id)


func mostrar(texto: String, id := dentro) -> void:
	var opcoes: Array[Dictionary] = [opcao(textos.opcoes.voltar, vila.fechar_painel)]
	vila.painel.mostrar(fichas[id].nome, texto, opcoes)


# Café descansa e aproxima. Na casa de Zé não há café.
func tomar_cafe() -> void:
	var id := dentro
	await vila.agir(func() -> void:
		await vila.jogador.caminhar_ate(sala.mesa.global_position)
		await vila.gestos.beber(dono.global_position))
	uma_vez_por_dia("cafe:", id, {"intimidade": 9, "vida": 0 if fichas[id].get("cachaca", false) else 10,
		"fome": 15, "sede": -5 if fichas[id].get("cachaca", false) else 20})
	if fichas[id].get("cachaca", false):
		Partida.embriaguez = minf(Partida.embriaguez + vila.cultura.DOSE, 0.95)
	vila.abrir_painel()
	await chegar_perto(dono)
	vila.gestos.falar(dono)
	var favor := favor_daqui()
	var seguir := func() -> void:
		if favor and Partida.favor == "":
			pedir(favor)
		else:
			vila.fechar_painel()
	var fala: String = fichas[id].cafe[Partida.dia % 2]
	Som.falar(fichas[id].voz, fala)
	var opcoes: Array[Dictionary] = [opcao(textos.opcoes.seguir, seguir)]
	vila.painel.mostrar(fichas[id].nome, fala, opcoes)


# Sozinho na casa dos outros. Quem demora pode ser visto.
func mexer() -> void:
	Partida.feito_hoje.append("objeto:" + dentro)
	await vila.agir(vila.gestos.chegar.bind(sala.objeto.global_position + Vector3(0.8, 0, 0.4), 0.95))
	vila.abrir_painel()
	contar(objeto.fala, dentro)
	perguntar(dentro, objeto.fala, objeto.respostas, func(_resultado: Dictionary) -> void:
		vila.fechar_painel()
		if Partida.dado.randf() < FLAGRANTE:
			flagrar(), true)


# Ninguém em casa, e a gaveta não tem chave. Se o dono chega no meio, ele vê.
func roubar_gaveta() -> void:
	await vila.agir(vila.gestos.chegar.bind(sala.mesa.global_position, 0.6))
	var quanto := Partida.dado.randi_range(Crimes.RENDE_DA_CASA.x, Crimes.RENDE_DA_CASA.y)
	var visto: bool = Partida.dado.randf() < FLAGRANTE
	Partida.dinheiro += quanto
	Som.tocar("moeda")
	Partida.cometer("roubo", dentro, visto)
	Partida.aproximar(dentro, -25 if visto else -8)
	vila.noticias.text = vila.perigo.textos.crimes.gavetou.format({"n": vila.comercio.em_moedas(quanto)})
	vila.perigo.policiar()
	if visto:
		flagrar()


func flagrar() -> void:
	vila.abrir_painel()
	Som.tocar("porta_abre", sala.porta)
	await sala.porta.mover(sala.porta.ABERTA, 0.5)
	dono = trazer(dentro, Vector3(0, 0, 3.0))
	dono.rotation.y = PI
	await chegar_perto(dono)
	sala.porta.mover(0.0)
	if Partida.intimidade.get(dentro, 0) >= 45:
		mudar(dentro, {"intimidade": 4})
		bem_vindo = true
		contar(textos.flagra.amigo, dentro)
		mostrar(escrever(textos.flagra.amigo, dentro))
	else:
		contar(textos.flagra.outro, dentro)
		perguntar(dentro, textos.flagra.outro, textos.flagra.respostas, depois_da_escolha, true)


# --- Briga -------------------------------------------------------------------

# Nem todo mundo briga com as mãos. Quem não briga tem uma vassoura.
func expulsar() -> void:
	if not dono:
		dono = trazer(dentro, Interior.DONO)
	if fichas[dentro].get("briga", false):
		brigar()
		return
	vila.abrir_painel()
	await chegar_perto(dono)
	Partida.conviver(dentro, {"vida": -8})
	Som.tocar("golpe")
	vila.jogador.tremer()
	var opcoes: Array[Dictionary] = [opcao(textos.opcoes.seguir, func() -> void:
		vila.fechar_painel()
		sair())]
	contar(textos.vassoura, dentro)
	vila.painel.mostrar(fichas[dentro].nome, escrever(textos.vassoura, dentro), opcoes)


func brigar() -> void:
	brigao = Gente.new()
	brigao.papel = "brigao"
	brigao.medico = vila.jogador
	brigao.falta = 1.0
	vila.get_node("Gente").add_child(brigao)
	brigao.global_position = dono.global_position
	Aparencia.copiar(dono, brigao.boneco)
	brigao.dificultar(Dificuldade.de(dentro))
	brigao.vida = Dificuldade.vida(brigao.vida, brigao.dificuldade, brigao.fraqueza())
	brigao.guarda = maxf(0.0, brigao.estilo.guarda)
	dono.hide()
	brigao.golpeou.connect(levar_golpe)
	brigao.foi_atingido.connect(func(_quem: Node) -> void:
		if brigao.vida <= 0:
			vencer())
	pediu_calma = false
	vila.noticias.text = escrever(textos.briga.aviso, dentro)


func levar_golpe(dano: int, quem: Node = null) -> void:
	if vila.conversando or not brigao:
		return
	dano = vila.perigo.briga.defender(dano, quem)
	if dano == 0:
		return
	vila.jogador.tremer()
	Partida.conviver(dentro, {"vida": -dano})
	if Partida.vida <= VIDA_NO_FIM_DA_BRIGA:
		mudar(dentro, {"fama": -3, "intimidade": -8})
		escapar(textos.briga.perdeu)


func fugir() -> void:
	mudar(dentro, {"fama": -2})
	escapar(textos.briga.fugiu)


func escapar(texto: String) -> void:
	var frase := escrever(texto, dentro)
	encerrar_briga()
	await por_na_rua(casa_de(dentro))
	vila.noticias.text = frase


func pedir_calma() -> void:
	pediu_calma = true
	if Partida.convencer(dentro):
		mudar(dentro, {"honra": 2, "intimidade": 6})
		encerrar_briga()
		vila.noticias.text = escrever(textos.briga.acalmou, dentro)
	else:
		vila.noticias.text = escrever(textos.briga.nao_acalmou, dentro)


func vencer() -> void:
	vila.conversando = true
	vila.jogador.ativo = false
	await get_tree().create_timer(1.4).timeout
	vila.abrir_painel()
	contar(textos.briga.venceu, dentro)
	perguntar(dentro, textos.briga.venceu, textos.briga.respostas, func(_resultado: Dictionary) -> void:
		vila.fechar_painel()
		encerrar_briga()
		sair(), true)


func encerrar_briga() -> void:
	if brigao:
		brigao.queue_free()
	brigao = null
	if dono:
		dono.show()


# --- Favores -----------------------------------------------------------------

func favor_na_mao() -> Dictionary:
	if Partida.favor == "":
		return {}
	return tudo.favores.filter(func(favor: Dictionary) -> bool: return favor.id == Partida.favor)[0]


func favor_daqui(id := dentro) -> Dictionary:
	if "favor:" + id in Partida.feito_hoje:
		return {}
	return Convivio.favor_de(tudo.favores.filter(func(favor: Dictionary) -> bool: return Vida.favor_vale(Partida, favor)), id, Partida.afinidade(id), Partida.marcas, Partida.favores)


# Aonde levar: até a pessoa, se ela está na rua, ou até a porta dela. O minimapa também pergunta.
func destino() -> Node3D:
	var favor := favor_na_mao()
	if favor.is_empty():
		return null
	var pessoa := na_rua(favor.leva_a)
	if pessoa and pessoa.is_visible_in_tree():
		return pessoa
	return casa_de(favor.leva_a).get_node("Frente")


func oferecer_ajuda() -> void:
	var favor := favor_daqui()
	if favor.is_empty():
		responder(textos.favor.nada.pick_random())
	elif Partida.favor != "":
		# A voz diz a primeira frase. De quem é o favor, o texto conta.
		Som.falar(fichas[dentro].voz, textos.favor.ocupado.get_slice(".", 0) + ".")
		mostrar(textos.favor.ocupado.format({"nome": fichas[favor_na_mao().quem].apelido}))
	else:
		pedir(favor)


func pedir(favor: Dictionary) -> void:
	var id: String = favor.quem
	Som.falar(fichas[id].voz, favor.pede)
	var recusar := func() -> void:
		Partida.feito_hoje.append("favor:" + id)
		mudar(id, favor.recusar)
		responder(favor.recusar.fim, id)
	if favor.leva_a == null:
		# Resolve ali mesmo: as respostas do favor e, no fim, a recusa.
		var respostas: Array = favor.respostas + [favor.recusar.merged({"recusa": true})]
		perguntar(id, favor.pede, respostas, func(resultado: Dictionary) -> void:
			if resultado.is_empty() or resultado.get("recusa", false):
				Partida.feito_hoje.append("favor:" + id)
			else:
				Partida.favores.append(favor.id)
			vila.fechar_painel())
		return
	var opcoes: Array[Dictionary] = [
		opcao(favor.aceitar.texto, func() -> void:
			Partida.favor = favor.id
			responder(favor.aceitar.fim + "\n\n" + textos.favor.leva.format({"nome": fichas[favor.leva_a].apelido}), id)),
		opcao(favor.recusar.texto, recusar)]
	vila.painel.mostrar(fichas[id].nome, favor.pede, opcoes)


# Num favor há duas pessoas: "intimidade" é a de quem pediu, e "intimidade_la" é a de quem recebe.
func para_quem_recebe(resposta: Dictionary) -> Dictionary:
	var nova := resposta.duplicate()
	nova.de_quem_pediu = int(resposta.get("intimidade", 0))
	nova.intimidade = int(resposta.get("intimidade_la", 0))
	if resposta.has("falha"):
		nova.falha = para_quem_recebe(resposta.falha)
	return nova


func entregar(favor: Dictionary) -> void:
	var id: String = favor.leva_a
	var pessoa := destino()
	var na_porta: bool = pessoa == casa_de(id).get_node("Frente")
	if na_porta and not em_casa(id):
		vila.noticias.text = textos.favor.ausente
		return
	vila.abrir_painel()
	if na_porta:
		await abrir_a_porta(id)
	else:
		await chegar_perto(pessoa)
		vila.gestos.falar(pessoa)
	Som.falar(fichas[id].voz, favor.chega)
	perguntar(id, favor.chega, favor.respostas.map(para_quem_recebe), func(resultado: Dictionary) -> void:
		if not resultado.is_empty():
			mudar(favor.quem, {"intimidade": resultado.de_quem_pediu})
			Partida.favores.append(favor.id)
			Partida.favor = ""
		vila.fechar_painel()
		if na_porta:
			fechar_a_porta(id))
