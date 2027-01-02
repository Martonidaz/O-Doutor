extends Node3D
# As revoltas de verdade. Duas são lembranças de quem esteve lá, e quem joga decide por essa pessoa:
# a Sabinada (1837 e 1838), contada por Custódio, e os Quebra-Quilos (1874), por Joaquina.
# A terceira é no tempo do jogo: a greve dos jangadeiros de Fortaleza, em janeiro de 1881.
# As cenas estão em textos/revoltas.json, no mesmo formato de textos/historia.json.

const Regras = preload("res://regras/cativeiro.gd")
const CUSTODIO := Vector3(-24, 0, 20)
const JOAQUINA := Vector3(30, 0, 92)
const NAPOLEAO := Vector3(2.5, 0, 592)
const PRAIA := {"vicente": Vector3(6, 0, 596), "gregorio": Vector3(14, 0, 600), "germana": Vector3(-8, 0, 598)}

var dona: Node3D  # vila/cativeiro.gd
var vila: Node3D
var textos: Dictionary
var cenas: Dictionary
var gente := {}


func comecar(quem: Node3D) -> void:
	dona = quem
	vila = dona.vila
	var tudo: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/revoltas.json"))
	cenas = tudo.cenas
	vila.cena.historia.epilogos.merge(tudo.epilogos)  # o que o fim do jogo lembra
	gente.custodio = dona.por_na_rua("custodio", textos.nomes.custodio, textos.custodio.rua, Transform3D(Basis(Vector3.UP, PI / 2), CUSTODIO))
	gente.joaquina = dona.por_na_rua("joaquina", textos.nomes.joaquina, textos.joaquina.rua, Transform3D(Basis(Vector3.UP, -PI / 2), JOAQUINA))


# A praia só se junta no tempo da greve.
func arrumar() -> void:
	var agora := Regras.tempo_da_greve(Partida)
	for id: String in PRAIA:
		if agora and not gente.has(id):
			var ficha: Dictionary = textos.greve.gente[id]
			gente[id] = dona.por_na_rua(id, ficha.nome, ficha.rua, Transform3D(Basis(Vector3.UP, PI), PRAIA[id]))
		elif not agora and gente.has(id):
			gente[id].queue_free()
			gente.erase(id)
	if agora and not gente.has("napoleao"):
		gente.napoleao = dona.por_na_rua("napoleao", "José Napoleão", textos.greve.rua, Transform3D(Basis(Vector3.UP, PI), NAPOLEAO))
	elif not agora and gente.has("napoleao"):
		gente.napoleao.queue_free()
		gente.erase("napoleao")


func noticia() -> String:
	return "\n" + textos.greve.aviso if Regras.tempo_da_greve(Partida) and Partida.cativeiro.praia.is_empty() else ""


func andamento() -> Array[String]:
	var linhas: Array[String] = []
	if Regras.tempo_da_greve(Partida):
		linhas.append(textos.andamento.greve_pronta if Regras.praia_pronta(Partida) else textos.andamento.greve.format({"n": Partida.cativeiro.praia.size()}))
	return linhas


func no_mapa(todos: bool) -> Array:
	var lista := []
	if todos:
		lista.append(["mestre", CUSTODIO, false])
		lista.append(["mestre", JOAQUINA, false])
	if Regras.tempo_da_greve(Partida):
		lista.append(["jangada", NAPOLEAO, Partida.cidade == 4])
	return lista


func alvos() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for id: String in gente:
		var nome: String = textos.nomes.get(id, "José Napoleão")
		var acao := contador.bind(id, "sabinada") if id == "custodio" else contador.bind(id, "quebra_quilos")
		if PRAIA.has(id):
			nome = textos.greve.gente[id].nome
			acao = jangadeiro.bind(id)
		elif id == "napoleao":
			acao = napoleao
		lista.append({"no": gente[id], "dica": textos.falar.format({"nome": nome}), "acao": acao, "cede": -0.4})
	return lista


# --- As lembranças -----------------------------------------------------------

func contador(id: String, qual: String) -> void:
	await dona.chegar_em(gente[id])
	oferecer(id, qual, textos[id].conta if Regras.vividas(Partida, qual) == 0 else textos[id].fala)


func oferecer(id: String, qual: String, fala: String) -> void:
	var t: Dictionary = textos[id]
	var opcoes: Array[Dictionary] = []
	var proxima := Regras.proxima_lembranca(Partida, qual)
	if proxima == "":
		opcoes.append(dona.opcao(t.rever, lembrar.bind(id, qual, Regras.LEMBRANCAS[qual][0], true)))
	else:
		opcoes.append(dona.opcao(t.ouvir if Regras.vividas(Partida, qual) == 0 else t.continuar, lembrar.bind(id, qual, proxima, false)))
	opcoes.append(dona.sair(textos.embora))
	dona.dizer(textos.nomes[id], fala, opcoes)


# Uma lembrança atrás da outra, até acabar ou até o doutor querer parar.
func lembrar(id: String, qual: String, cena: String, de_novo: bool) -> void:
	await viver(cena, de_novo)
	if not is_inside_tree():
		return
	var lista: Array = Regras.LEMBRANCAS[qual]
	var depois: int = lista.find(cena) + 1
	await dona.chegar_em(gente[id])
	if depois == lista.size():
		dona.dizer(textos.nomes[id], textos[id].fim, [dona.sair(textos.seguir)] as Array[Dictionary])
	else:
		dona.dizer(textos.nomes[id], textos[id].fala, [dona.opcao(textos[id].continuar, lembrar.bind(id, qual, lista[depois], de_novo)), dona.sair(textos.embora)] as Array[Dictionary])


# Toca uma cena nossa no palco da história. A que esperava na rua é desmontada e montada outra vez.
func viver(qual: String, de_novo := false) -> void:
	var palco: Node3D = vila.cena
	var da_vez: Dictionary = palco.cena
	var ultima: int = Partida.ultima_cena
	var marcas: Array = Partida.marcas.duplicate()
	var recados: Array = Partida.recados.duplicate()
	var esperava: bool = palco.espera_na_rua()
	if esperava:
		limpar(palco)
	palco.cena = cenas[qual]
	await palco.tocar()
	palco.cena = da_vez
	Partida.ultima_cena = ultima
	if de_novo:  # ouvir outra vez não muda o que já ficou
		Partida.marcas.assign(marcas)
		Partida.recados.assign(recados)
	if esperava:
		palco.montar()
	vila.andar_o_dia(true)
	await vila.escurecer(0.0)


func limpar(palco: Node3D) -> void:
	palco.palco.free()
	palco.palco = Node3D.new()
	palco.add_child(palco.palco)
	for morador: Node3D in vila.get_node("Moradores").get_children():
		morador.visible = true


# --- A greve -----------------------------------------------------------------

func jangadeiro(id: String) -> void:
	await dona.chegar_em(gente[id])
	var ficha: Dictionary = textos.greve.gente[id]
	if id in Partida.cativeiro.praia:
		dona.dizer(ficha.nome, textos.greve.depois, [dona.sair(textos.embora)] as Array[Dictionary])
		return
	var opcoes: Array[Dictionary] = []
	for resposta: Dictionary in ficha.opcoes:
		var texto: String = resposta.texto
		if resposta.has("convencer"):
			texto += "     (%s: %d%%)" % ["medicina" if resposta.convencer is String else "convencer", Partida.chance_na_cena(resposta.convencer)]
		var hoje := "praia:" + id in Partida.feito_hoje and resposta.has("convencer")
		opcoes.append(dona.opcao(texto, responder.bind(id, resposta), not hoje and Partida.dinheiro >= int(resposta.get("custo", 0))))
	opcoes.append(dona.sair(textos.embora))
	dona.dizer(ficha.nome, ficha.fala, opcoes)


func responder(id: String, resposta: Dictionary) -> void:
	var ficha: Dictionary = textos.greve.gente[id]
	var custo := int(resposta.get("custo", 0))
	var deu: bool = not resposta.has("convencer") or Partida.tentar(resposta.convencer)
	if custo:
		Partida.dinheiro -= custo
		Som.tocar("moeda")
	if deu:
		Partida.cativeiro.praia.append(id)
		Partida.aplicar({"dinheiro": 0, "honra": 2, "fama": 1})
		vila.noticias.text = "\n".join(andamento())
	else:
		Partida.feito_hoje.append("praia:" + id)
	dona.dizer(ficha.nome, resposta.sim if deu else resposta.nao, [dona.sair(textos.seguir)] as Array[Dictionary])


func napoleao() -> void:
	await dona.chegar_em(gente.napoleao)
	if not Regras.praia_pronta(Partida):
		dona.dizer("José Napoleão", textos.greve.falta, [dona.sair(textos.embora)] as Array[Dictionary])
		return
	dona.dizer("José Napoleão", textos.greve.depois, [dona.opcao(textos.greve.comecar, fazer_a_greve), dona.sair(textos.embora)] as Array[Dictionary])


func fazer_a_greve() -> void:
	Partida.data = maxi(Partida.data, Regras.GREVE)
	await viver("greve")
	if is_inside_tree():
		arrumar()
		vila.fechar_painel()
