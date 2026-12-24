extends Node3D
# O que faz a vila ser do Nordeste: o boteco, o varal de cordel, a olaria dos meninos e os recados.

const Pessoa = preload("res://vila/pessoa.tscn")
const Materiais = preload("res://vila/materiais.gd")
const Historia = preload("res://regras/historia.gd")
const OLARIA := Vector3(-14, 0, 31)
const CORDEL := Vector3(4.3, 0, -3.2)
const BOTECO := Vector3(-4.3, 0, 4.2)
const DOSE := 0.3  # quanto cada copo sobe a embriaguez, que vai de 0 a 1
const PASSA := 25.0  # segundos até o efeito de uma dose sumir

var vila: Node3D
var textos: Dictionary
var ze: Node3D
var faisca: Node3D
var entrega: Dictionary = {}  # o recado que o médico está levando
var falta := 0.0
var destino := Node3D.new()
var pessoas: Array[Node3D] = []  # somem da rua durante as cenas da história


func comecar(dona: Node3D) -> void:
	vila = dona
	textos = JSON.parse_string(FileAccess.get_file_as_string("res://textos/cultura.json"))
	add_child(destino)
	var seta := Label3D.new()
	seta.text = "▼"
	seta.font_size = 200
	seta.pixel_size = 0.006
	seta.modulate = Color("8fe0ff")
	seta.outline_size = 30
	seta.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	seta.position.y = 3.2
	destino.add_child(seta)
	destino.hide()
	boteco()
	varal()
	forno()


func boneco(lugar: Vector3, veste: Dictionary, quem: String, escala := 1.0) -> Node3D:
	var novo := Pessoa.instantiate()
	add_child(novo)
	vila.get_node("Mapa").so_de_perto(novo)
	pessoas.append(novo)
	novo.position = lugar
	novo.scale = Vector3.ONE * escala
	for campo: String in veste:
		novo.set(campo, veste[campo])
	novo.ficar_na_rua(quem)
	return novo


func boteco() -> void:
	var madeira := Materiais.madeira(Color("6d4a2e"))
	var mapa := vila.get_node("Mapa")
	mapa.bloco(Vector3(1.0, 0.06, 0.7), BOTECO + Vector3(0, 0.75, 0), madeira, false, self)
	mapa.bloco(Vector3(0.1, 0.72, 0.1), BOTECO + Vector3(0, 0.37, 0), madeira, false, self)
	for x: float in [-0.25, 0.0, 0.2]:
		var copo := MeshInstance3D.new()
		copo.mesh = CylinderMesh.new()
		copo.mesh.top_radius = 0.035
		copo.mesh.bottom_radius = 0.028
		copo.mesh.height = 0.09
		copo.material_override = Materiais.cal(Color("d8e4e4"))
		copo.position = BOTECO + Vector3(x, 0.83, 0.1)
		add_child(copo)
	ze = boneco(BOTECO + Vector3(-0.2, 0, -0.75), {"cor_roupa": Color("8a7a52"), "cor_calca": Color("4a3b2a"), "usa_chapeu": false}, "")
	ze.curvatura = 0.12


# A literatura de cordel tem este nome porque os folhetos ficam pendurados num cordão.
func varal() -> void:
	var madeira := Materiais.madeira(Color("6d4a2e"))
	var mapa := vila.get_node("Mapa")
	for z: float in [-0.9, 0.9]:
		mapa.bloco(Vector3(0.08, 1.9, 0.08), CORDEL + Vector3(0, 0.95, z), madeira, false, self)
	for y: float in [1.75, 1.2]:
		mapa.bloco(Vector3(0.015, 0.015, 1.8), CORDEL + Vector3(0, y, 0), madeira, false, self)
		for i in 7:
			var papel := Color(["e8d9b0", "d8b0a0", "b8ccb8", "e0c870", "c8c0d8"][i % 5])
			var folheto: Node3D = mapa.bloco(Vector3(0.01, 0.26, 0.18), CORDEL + Vector3(0, y - 0.14, -0.72 + 0.24 * i), Materiais.cal(papel), false, self)
			folheto.rotation.x = 0.06 * sin(i * 5.0)
			# A capa é uma xilogravura: um quadro preto com um desenho simples.
			mapa.bloco(Vector3(0.012, 0.13, 0.12), Vector3(0, -0.02, 0), Materiais.cal(Color("2a2522")), false, folheto)


func forno() -> void:
	var barro := Materiais.cal(Color("a8603a"))
	var cupula := MeshInstance3D.new()
	cupula.mesh = SphereMesh.new()
	cupula.mesh.radius = 2.6
	cupula.mesh.height = 5.0
	cupula.material_override = barro
	cupula.position = OLARIA + Vector3(0, 0, -5.4)
	add_child(cupula)
	var mapa := vila.get_node("Mapa")
	mapa.parede(Vector3(4.2, 3, 4.2), cupula.position + Vector3.UP * 1.5, self)
	mapa.bloco(Vector3(1.3, 1.7, 0.5), OLARIA + Vector3(0, 0.85, -3.0), Materiais.cal(Color("1c1512")), false, self)
	mapa.bloco(Vector3(0.8, 2.4, 0.8), OLARIA + Vector3(1.1, 4.4, -6.2), barro, false, self)
	for i in 9:
		mapa.bloco(Vector3(0.5, 0.22, 0.26), OLARIA + Vector3(3.6 + 0.55 * (i % 3), 0.11 + 0.23 * floorf(i / 3.0), -2.4), barro, i < 3, self)
	if "meninos_amigos" in Partida.marcas or "meninos_usados" in Partida.marcas:
		faisca = boneco(OLARIA + Vector3(-1.2, 0, -1.6), {"cor_roupa": Color("8a3f33"), "cor_calca": Color("4a3b2a"), "usa_chapeu": false, "cor_pele": Color("c08d66")}, "Faísca", 0.8)
		boneco(OLARIA + Vector3(0.4, 0, -1.9), {"cor_roupa": Color("7a8a5a"), "cor_calca": Color("5a4a38"), "usa_chapeu": false, "cor_pele": Color("6b452e")}, "um menino", 0.66)
		boneco(OLARIA + Vector3(1.7, 0, -1.2), {"cor_roupa": Color("5a6a7a"), "cor_calca": Color("3a3128"), "usa_chapeu": false, "cor_pele": Color("8f5d3d")}, "um menino", 0.72)


# --- O que E faz aqui --------------------------------------------------------

func alvos() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	if ze.is_visible_in_tree():  # de madrugada até ele vai para casa
		lista.append({"no": ze, "dica": textos.beber, "acao": beber, "alcance": 2.2})
	if vila.has_node("LugarDoCordel"):
		lista.append({"no": vila.get_node("LugarDoCordel"), "dica": textos.ler_cordel if Partida.ano >= 1885 else textos.ler_folhas, "acao": ler_cordel, "alcance": 1.8})
	if faisca and entrega.is_empty() and Partida.feito_hoje.count("recado") < 2:
		lista.append({"no": faisca, "dica": textos.pegar_recado, "acao": oferecer_recado})
	return lista


func beber() -> void:
	if Partida.dinheiro < 1:
		vila.noticias.text = textos.fiado
		return
	Partida.dinheiro -= 1
	await vila.agir(func() -> void:
		await vila.gestos.beber(ze.global_position))
	Partida.embriaguez += DOSE
	vila.noticias.text = textos.doses[mini(int(Partida.embriaguez / DOSE + 0.5), textos.doses.size()) - 1]
	if Partida.embriaguez >= 1.0:
		vila.perigo.encerrar("bebeu")


# Cada escolha marcante rende uma sextilha: seis versos, com rima no 2º, no 4º e no 6º.
func ler_cordel(pagina := 0) -> void:
	var versos: Array = [textos.cordel.abertura]
	for marca: String in textos.cordel.estrofes:
		if marca in Partida.marcas:
			versos.append(textos.cordel.estrofes[marca])
	versos.append(textos.cordel.fim)
	if pagina == 0:
		vila.abrir_painel()
	var ultima := pagina == versos.size() - 1
	var opcoes: Array[Dictionary] = [{"texto": textos.fechar if ultima else textos.virar,
		"acao": vila.fechar_painel if ultima else ler_cordel.bind(pagina + 1)}]
	Som.tocar("folhas")
	vila.painel.mostrar(textos.cordel.titulo if Partida.ano >= 1885 else textos.cordel.a_mao, versos[pagina], opcoes)


# --- Recados: uma corrida contra o tempo, com uma escolha antes ---------------

func oferecer_recado() -> void:
	vila.abrir_painel()
	await vila.gestos.aproximar(faisca)
	vila.gestos.falar(faisca)
	var sorteados: Array = textos.recados.duplicate()
	sorteados.shuffle()
	# Sempre um trabalho limpo e um sujo, lado a lado.
	var limpo: Dictionary = sorteados.filter(func(r: Dictionary) -> bool: return r.honra > 0)[0]
	var sujo: Dictionary = sorteados.filter(func(r: Dictionary) -> bool: return r.honra < 0)[0]
	var opcoes: Array[Dictionary] = []
	for recado: Dictionary in [limpo, sujo]:
		opcoes.append({"texto": "%s     (%d segundos)" % [recado.texto, recado.segundos], "acao": levar.bind(recado)})
	opcoes.append({"texto": textos.nenhum, "acao": vila.fechar_painel})
	Som.falar("Faísca", textos.faisca)
	vila.painel.mostrar("Faísca", textos.faisca, opcoes)


func levar(recado: Dictionary) -> void:
	vila.fechar_painel()
	Partida.feito_hoje.append("recado")
	entrega = recado
	falta = recado.segundos
	destino.global_position = Vector3(recado.x, 0, recado.z)
	destino.show()


func _process(delta: float) -> void:
	if vila == null:
		return
	# A embriaguez passa sozinha: uma dose some em PASSA segundos.
	if Partida.embriaguez > 0 and not vila.conversando:
		Partida.embriaguez = maxf(0.0, Partida.embriaguez - delta * DOSE / PASSA)
	if entrega.is_empty() or vila.conversando:
		return
	falta -= delta
	destino.get_child(0).position.y = 3.2 + 0.25 * sin(falta * 4.0)
	vila.legenda.text = textos.correndo.format({"titulo": entrega.titulo, "falta": ceili(falta)})
	var chegou: bool = vila.distancia(destino) < 3.0
	if chegou or falta <= 0:
		if chegou:
			Partida.aplicar({"dinheiro": int(entrega.dinheiro), "honra": int(entrega.honra), "fama": int(entrega.fama)})
			Partida.levantar_suspeita(int(entrega.get("suspeita", 0)))
			Som.tocar("moeda")
			vila.perigo.policiar()
		vila.noticias.text = entrega.fim if chegou else textos.atrasou
		vila.legenda.text = ""
		entrega = {}
		destino.hide()
