extends Node3D
# A gente das missões e das casas de fé: põe cada um no seu lugar, conversa e guarda a escolha.
# As regras estão em regras/jornada.gd e os textos em textos/jornada.json.

const Regras = preload("res://regras/jornada.gd")
const Cidades = preload("res://regras/cidades.gd")
const Lugares = preload("res://regras/lugares.gd")
const Pessoa = preload("res://vila/pessoa.tscn")
const Aparencia = preload("res://vila/aparencia.gd")
const Materiais = preload("res://vila/materiais.gd")
const ACORDA := 70.0  # metros: mais longe que isto, a pessoa nem respira
const PERTO := 12.0  # metros: até onde o animal pode ficar de quem espera a carga

var vila: Node3D
var textos: Dictionary
var gente := {}  # o id da missão, e quem está à espera nela
var cidade_vista := -1
var espera := 0.0


func comecar(dona: Node3D) -> void:
	vila = dona
	textos = JSON.parse_string(FileAccess.get_file_as_string("res://textos/jornada.json"))
	atualizar()


func missao(id: String) -> Dictionary:
	for candidata: Dictionary in textos.missoes:
		if candidata.id == id:
			return candidata
	return {}


# A etapa de agora, ou vazio se não há nada a fazer.
func etapa(m: Dictionary) -> Dictionary:
	return m.etapas[Regras.etapa(Partida, m)] if Regras.aberta(Partida, m) else {}


# Quem ou o que está no mapa agora. Numa casa de fé, a pessoa mora ali e continua depois da conversa.
func atualizar() -> void:
	for m: Dictionary in textos.missoes:
		var agora := etapa(m)
		if agora.is_empty() and m.get("fe", false):
			agora = m.etapas[0]
		var antes: Node3D = gente.get(m.id)
		if antes and (agora.is_empty() or antes.get_meta("quem") != agora.quem):
			antes.queue_free()
			gente.erase(m.id)
			antes = null
		if antes == null and not agora.is_empty():
			antes = pedra() if agora.has("pedra") else pessoa(agora)
			antes.set_meta("quem", agora.quem)
			antes.position = Vector3(agora.onde[0], 0, agora.onde[1])
			antes.rotation.y = deg_to_rad(agora.get("giro", 0.0))
			add_child(antes)
			if not agora.has("pedra"):
				antes.ficar_na_rua()
			vila.get_node("Mapa").so_de_perto(antes)
			gente[m.id] = antes
		if antes:
			sinal(antes, not m.get("fe", false) and not etapa(m).is_empty())


func pessoa(ficha: Dictionary) -> Node3D:
	var nova := Pessoa.instantiate()
	Aparencia.vestir(nova, ficha.quem, ficha.get("veste", {}))
	return nova


# O marco da terra: uma pedra lavrada, meio enterrada.
func pedra() -> Node3D:
	var marco := Node3D.new()
	var mapa := vila.get_node("Mapa")
	mapa.bloco(Vector3(0.5, 1.1, 0.24), Vector3(0, 0.4, 0), Materiais.cal(Color("b8b2a4")), true, marco).rotation.z = 0.2
	return marco


# O mesmo "!" das cenas da história, em azul, para não confundir os dois.
func sinal(dono: Node3D, sim: bool) -> void:
	if dono.has_node("Sinal"):
		dono.get_node("Sinal").visible = sim
	elif sim:
		var novo := Label3D.new()
		novo.name = "Sinal"
		novo.text = "!"
		novo.font_size = 160
		novo.outline_size = 30
		novo.modulate = Color("8fe0ff")
		novo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		novo.pixel_size = 0.005
		novo.position.y = 2.7 / dono.scale.y
		dono.add_child(novo)


func _process(delta: float) -> void:
	if vila == null:
		return
	visible = not vila.cena.tocando
	espera -= delta
	if espera > 0:
		return
	espera = 0.5
	for alguem: Node3D in gente.values():
		var longe: bool = alguem.global_position.distance_to(vila.jogador.global_position) > ACORDA
		alguem.process_mode = PROCESS_MODE_DISABLED if longe else PROCESS_MODE_INHERIT
	if Partida.cidade != cidade_vista and not vila.conversando:
		cidade_vista = Partida.cidade
		anunciar()


# Ao chegar, a cidade conta quem procura por você.
func anunciar() -> void:
	for m: Dictionary in textos.missoes:
		var agora := etapa(m)
		if agora.is_empty() or m.get("fe", false) or Regras.etapa(Partida, m) > 0:
			continue
		if Cidades.onde_estou(agora.onde[1]) == Partida.cidade:
			vila.noticias.text += "\n" + textos.aviso.format({"quem": agora.quem, "titulo": m.titulo})


# Uma linha para cada missão em andamento: vai para o menu e para o mapa grande.
func andamento() -> Array[String]:
	var linhas: Array[String] = []
	for m: Dictionary in textos.missoes:
		if Regras.etapa(Partida, m) > 0:
			linhas.append("%s: %s" % [m.titulo, m.etapas[Regras.etapa(Partida, m)].diario])
	return linhas


# --- O que E faz aqui --------------------------------------------------------

func alvos() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	if not visible:
		return lista
	for m: Dictionary in textos.missoes:
		if not gente.has(m.id):
			continue
		var agora := etapa(m)
		if agora.is_empty() and not m.has("volta"):
			continue  # a missão fechou agora, e quem esperava ainda não saiu da rua
		if agora.is_empty():
			if m.get("fe", false):  # casa de fé já visitada
				lista.append({"no": gente[m.id], "dica": m.etapas[0].dica, "acao": vila.prosear.bind(gente[m.id], m.etapas[0].quem, m.volta)})
		else:
			lista.append({"no": gente[m.id], "dica": agora.dica, "alcance": 3.0, "cede": -0.5, "acao": conversar.bind(m)})
	return lista


# O animal com a carga tem de estar por perto, montado ou não.
func chegou_a_carga(m: Dictionary) -> bool:
	if Partida.levando.get("missao", "") != m.id or Partida.levando.animal == "":
		return false
	var animal: Node3D = vila.montarias.quem_leva()
	return animal != null and animal.global_position.distance_to(gente[m.id].global_position) < PERTO


func conversar(m: Dictionary) -> void:
	var agora := etapa(m)
	if "jornada_" + m.id in Partida.feito_hoje:
		vila.noticias.text = textos.amanha.format(agora)
		return
	if agora.get("espera_carga", false) and not chegou_a_carga(m):
		vila.noticias.text = textos.sem_carga.format({"nome": Partida.levando.get("nome", "")})
		return
	vila.abrir_painel()
	var com_quem: Node3D = gente[m.id]
	if not agora.has("pedra"):
		vila.gestos.virar(com_quem, vila.jogador.global_position)
		await vila.gestos.aproximar(com_quem)
		vila.gestos.falar(com_quem)
	mostrar(m, agora)


func mostrar(m: Dictionary, agora: Dictionary) -> void:
	var opcoes: Array[Dictionary] = []
	for resposta: Dictionary in agora.respostas:
		if not Regras.vale(Partida, resposta):
			continue
		var texto: String = resposta.texto
		var motivo := Regras.falta(Partida, resposta)
		if motivo != "":
			texto += "     (%s)" % textos.falta[motivo]
		elif resposta.has("convencer"):
			texto += "     (%s: %d%%)" % ["medicina" if resposta.convencer is String else "convencer", Partida.chance_na_cena(resposta.convencer)]
		opcoes.append({"texto": texto, "ativa": motivo == "", "acao": escolher.bind(m, resposta)})
	opcoes.append({"texto": textos.depois, "acao": fechar.bind(m)})
	vila.painel.mostrar(m.titulo, agora.texto, opcoes)
	Som.falar(agora.quem, agora.texto)


func escolher(m: Dictionary, resposta: Dictionary) -> void:
	var quem: String = etapa(m).quem
	var abertas: int = Partida.cidades_abertas
	if resposta.has("convencer") and not Partida.tentar(resposta.convencer):
		resposta = resposta.falha
	Regras.viver(Partida, m, resposta)
	if int(resposta.get("dinheiro", 0)) != 0:
		Som.tocar("moeda")
	if resposta.get("entrega", false):
		vila.montarias.descarregar()
	vila.montarias.quem_espera()
	Som.falar(quem, resposta.fim)
	var texto: String = resposta.fim
	if resposta.has("leva"):
		texto += "\n\n" + textos.ajuda[resposta.leva.tipo]
	if m.get("fe", false) and Regras.casas_de_fe(Partida, textos.missoes) == Lugares.SAGRADOS.size():
		texto += "\n\n" + textos.todas_as_casas
		Partida.marcas.append("seis_portas")
		Partida.aplicar({"dinheiro": 0, "honra": 6, "fama": 2})
	if Partida.cidades_abertas > abertas:
		vila.get_node("Mapa").atualizar_porteiras()
		Partida.cidades_vistas = Partida.cidades_abertas
		texto += "\n\n" + textos.porteira_aberta.format(Cidades.LISTA[Partida.cidades_abertas - 1])
	var ao_fechar := acabar.bind(m, resposta) if resposta.has("final") else fechar.bind(m)
	var opcoes: Array[Dictionary] = [{"texto": textos.seguir, "acao": ao_fechar}]
	vila.painel.mostrar(m.titulo, texto, opcoes)


func fechar(m: Dictionary) -> void:
	if gente.has(m.id) and gente[m.id].get("posando") != null:
		vila.gestos.calar(gente[m.id])
	vila.fechar_painel()
	atualizar()
	vila.perigo.policiar()
	Partida.guardar()


# O fim da capital: a tela escurece e o narrador conta. Depois, o jogo segue.
func acabar(m: Dictionary, resposta: Dictionary) -> void:
	if not vila.painel.visible:
		return  # segundo toque no mesmo botão
	vila.painel.hide()
	var fim: Dictionary = textos.finais[resposta.final]
	Som.musica("lembranca")
	await vila.escurecer(1.0)
	await vila.cartao(textos.fim_da_capital, fim.nome, "", 2.6)
	await vila.cartao(fim.nome, fim.texto, "", maxf(9.0, Som.falar("Narrador", fim.texto)))
	await vila.escurecer(0.0)
	fechar(m)
	if fim.get("preso", false):
		vila.perigo.encerrar("preso")
