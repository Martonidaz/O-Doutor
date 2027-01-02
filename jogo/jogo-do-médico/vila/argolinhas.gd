extends Node3D
# A corrida das argolinhas: sete fitas penduradas sobre a estrada, um risco no chão e o relógio.
# Ela se arma quando o doutor aceita e começa quando ele cruza o risco montado. As contas estão em regras/passatempos.gd.

const Regras = preload("res://regras/passatempos.gd")
const Materiais = preload("res://vila/materiais.gd")
const CORES: Array[String] = ["2f5f9a", "a3271b"]  # o azul dos cristãos e o encarnado dos mouros
const LADO_DO_POSTE := 3.3

var passatempos: Node3D
var vila: Node3D
var textos: Dictionary
var armada := ""  # o lugar que chamou, ou "" quando não há corrida
var aposta := 0
var dele := 0
var correndo := false
var relogio := 0.0
var proxima := 0
var pegas := 0
var antes := Vector3.INF
var fitas: Array[Node3D] = []


func comecar(dona: Node3D) -> void:
	passatempos = dona
	vila = dona.vila
	textos = dona.textos.argolinhas
	var mapa: Node3D = vila.get_node("Mapa")
	var madeira := Materiais.madeira(Color("6b4a30"))
	mapa.bloco(Vector3(5.0, 0.012, 0.3), Vector3(0, 0.02, Regras.LARGADA), Materiais.cal(Color("f4ead0")), false, self)
	for i in Regras.LADOS.size():
		var onde := Regras.argola(i)
		for lado: float in [-1.0, 1.0]:
			mapa.bloco(Vector3(0.12, 3.5, 0.12), Vector3(LADO_DO_POSTE * lado, 1.75, onde.z), madeira, true, self)
		mapa.bloco(Vector3(LADO_DO_POSTE * 2, 0.03, 0.03), Vector3(0, 3.42, onde.z), Materiais.pano(Color("e8dcc0")), false, self)
		var fita := Node3D.new()
		fita.position = onde
		add_child(fita)
		var pano := Materiais.pano(Color(CORES[i % 2]))
		var anel := TorusMesh.new()
		anel.inner_radius = 0.15
		anel.outer_radius = 0.2
		anel.rings = 18
		anel.ring_segments = 6
		var roda: MeshInstance3D = mapa.alem.forma(anel, Vector3.ZERO, pano, fita)
		roda.rotation.x = PI / 2
		mapa.bloco(Vector3(0.05, 0.5, 0.02), Vector3(0, 0.42, 0), pano, false, fita)
		for torta: float in [-0.25, 0.25]:
			var ponta: MeshInstance3D = mapa.bloco(Vector3(0.05, 0.4, 0.02), Vector3(torta * 0.35, -0.36, 0), pano, false, fita)
			ponta.rotation.z = torta
		fitas.append(fita)
	mapa.so_de_perto(self)


func armar(lugar: String, moedas: int, descuido: float) -> void:
	armada = lugar
	aposta = moedas
	dele = Regras.acertos(Regras.LADOS.size(), descuido, Partida.dado)
	por_as_fitas()
	avisar(textos.monte, {})


func por_as_fitas() -> void:
	correndo = false
	antes = Vector3.INF
	proxima = 0
	pegas = 0
	for fita in fitas:
		fita.show()


func rival() -> String:
	return passatempos.textos.lugares[armada].rival


func avisar(frase: String, com: Dictionary) -> void:
	vila.noticias.text = frase.format({"rival": rival(), "dele": dele, "pegas": pegas}.merged(com))


func desistir() -> void:
	if armada != "":
		terminar(-1)


func _physics_process(delta: float) -> void:
	for i in fitas.size():
		if absf(fitas[i].global_position.z - vila.jogador.global_position.z) < 40.0:
			fitas[i].rotation.z = 0.12 * sin(Time.get_ticks_msec() / 700.0 + i * 1.3)
	if armada == "" or vila.conversando:
		return
	var agora: Vector3 = vila.jogador.global_position
	if not correndo:
		if vila.jogador.cavalo and antes != Vector3.INF and antes.z < Regras.LARGADA and agora.z >= Regras.LARGADA and absf(agora.x) < LADO_DO_POSTE:
			correndo = true
			relogio = Regras.TEMPO_DA_CORRIDA
			Som.tocar("assobio")
		antes = agora
		return
	relogio -= delta
	if vila.jogador.cavalo == null:
		avisar(textos.caiu_fora, {})
		terminar(-1)
		return
	var metros_por_segundo: float = Vector2(vila.jogador.velocity.x, vila.jogador.velocity.z).length()
	while proxima < fitas.size() and agora.z >= Regras.argola(proxima).z:
		if Regras.pegou_argola(proxima, antes, agora, metros_por_segundo):
			pegas += 1
			fitas[proxima].hide()
			Som.tocar("moeda", null, 1.0 + 0.08 * pegas)
			vila.legenda.text = textos.pegou
		else:
			Som.tocar("madeira", null, 0.7)
			vila.legenda.text = textos.devagar if metros_por_segundo < Regras.GALOPE else textos.perdeu_uma
		proxima += 1
	antes = agora
	avisar(textos.valendo, {"passou": proxima, "segundos": ceili(maxf(relogio, 0.0))})
	if relogio <= 0.0 or agora.z > Regras.fim_da_pista():
		var como := Regras.quem_ganhou(pegas, dele)
		avisar({1: textos.ganhou, -1: textos.perdeu, 0: textos.empatou}[como], {})
		terminar(como)


func terminar(como: int) -> void:
	var lugar := armada
	vila.legenda.text = ""
	por_as_fitas()
	armada = ""
	passatempos.fechar_a_conta(lugar, como, aposta)
