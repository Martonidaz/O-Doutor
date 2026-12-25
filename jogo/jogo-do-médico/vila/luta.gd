extends RefCounted
# As animações de luta. Servem para o médico e para qualquer pessoa da rua, porque o boneco é o mesmo.
# Um golpe tem três poses: "antes" (arma o golpe, e é o aviso de que ele vem), "bate" e a volta para a guarda.

const Materiais = preload("res://vila/materiais.gd")

# "e" e "d" são os braços: giro do ombro (três ângulos) e do cotovelo, em graus, como nas cenas.
# "t" torce o tronco, "c" é a curva das costas (em radianos), "pe" e "pd" são as pernas e "a" agacha.
# O lado direito é escrito como se fosse o esquerdo, e o código espelha.
const POSES := {
	"solto": {"e": [Vector3(0, 0, 6), 0.0], "d": [Vector3(0, 0, 6), 0.0]},
	"guarda": {"e": [Vector3(-48, -14, -6), -98.0], "d": [Vector3(-38, -16, -8), -92.0], "t": -12.0, "c": 0.12},
	"guarda_alta": {"e": [Vector3(-82, -26, -16), -112.0], "d": [Vector3(-78, -28, -18), -112.0], "c": 0.26, "a": 0.18},
	"apanhou": {"e": [Vector3(-20, 10, 30), -40.0], "d": [Vector3(-10, 10, 34), -30.0], "t": 28.0, "c": -0.34},
	"apanhou_forte": {"e": [Vector3(-40, -30, -10), -70.0], "d": [Vector3(-40, -30, -10), -70.0], "c": 0.62, "a": 0.25},
	"bloqueou": {"e": [Vector3(-88, -30, -18), -120.0], "d": [Vector3(-84, -30, -20), -120.0], "c": -0.05, "a": 0.1},
	"aparou": {"e": [Vector3(-100, 40, 40), -40.0], "d": [Vector3(-40, -16, -8), -92.0], "t": 30.0, "c": 0.0},
	"tonto": {"e": [Vector3(-12, 0, 22), -22.0], "d": [Vector3(6, 0, 26), -14.0], "t": 14.0, "c": 0.42, "a": 0.22},
	"rendido": {"e": [Vector3(-160, 0, 18), -34.0], "d": [Vector3(-160, 0, 18), -34.0], "c": 0.1, "a": 1.0},
	"chamou": {"e": [Vector3(-70, 24, 34), -18.0], "d": [Vector3(-70, 24, 34), -18.0], "c": -0.2},
	"bateu_no_peito": {"e": [Vector3(-24, -40, -24), -112.0], "d": [Vector3(-24, -40, -24), -112.0], "c": -0.12},
	"esquivou": {"e": [Vector3(-60, 20, 40), -60.0], "d": [Vector3(-50, 20, 44), -60.0], "t": 34.0, "c": 0.42, "a": 0.5},
	"festejou": {"e": [Vector3(-172, 0, 16), -12.0], "d": [Vector3(-60, 0, 10), -100.0], "c": -0.16},
	# A ginga: o peso vai de um lado para o outro sem parar, e ninguém sabe de onde vem o pé.
	"ginga_e": {"e": [Vector3(-84, -30, -14), -96.0], "d": [Vector3(26, 0, 34), -30.0], "t": -26.0, "c": 0.34, "a": 0.34},
	"ginga_d": {"e": [Vector3(26, 0, 34), -30.0], "d": [Vector3(-84, -30, -14), -96.0], "t": 26.0, "c": 0.28, "a": 0.14},
	"palma_aberta": {"e": [Vector3(-62, -4, 6), -52.0], "d": [Vector3(-62, -4, 6), -52.0]},
	"recarregou": {"e": [Vector3(-38, -20, -14), -86.0], "d": [Vector3(-42, -44, -20), -84.0], "c": 0.3},
}

const GOLPES := {
	"soco": {
		"antes": {"e": [Vector3(-12, 6, 16), -128.0], "d": [Vector3(-52, -18, -10), -100.0], "t": 22.0, "c": 0.08},
		"bate": {"e": [Vector3(-94, -8, -10), -4.0], "d": [Vector3(-44, -16, -8), -100.0], "t": -30.0, "c": 0.16}},
	"cruzado": {
		"antes": {"d": [Vector3(-34, 50, 52), -84.0], "e": [Vector3(-56, -18, -10), -100.0], "t": -40.0, "c": 0.06},
		"bate": {"d": [Vector3(-96, -34, -16), -38.0], "e": [Vector3(-34, -10, 0), -92.0], "t": 44.0, "c": 0.2}},
	"maletada": {  # o doutor tem uma mala na mão direita, e ela pesa
		"antes": {"d": [Vector3(34, 14, 36), -14.0], "e": [Vector3(-60, -18, -10), -100.0], "t": -46.0, "c": 0.0},
		"bate": {"d": [Vector3(-104, -22, -6), -6.0], "e": [Vector3(-20, 0, 24), -60.0], "t": 46.0, "c": 0.12}},
	"chute": {
		"antes": {"e": [Vector3(-40, 0, 20), -80.0], "d": [Vector3(-40, 0, 20), -80.0], "pd": 34.0, "pe": -6.0, "c": 0.14},
		"bate": {"e": [Vector3(-10, 10, 46), -40.0], "d": [Vector3(20, 10, 40), -30.0], "pd": -88.0, "pe": 10.0, "c": -0.34}},
	"rasteira": {
		"antes": {"e": [Vector3(-60, 10, 30), -30.0], "d": [Vector3(-20, 10, 40), -30.0], "t": 40.0, "c": 0.3},
		"bate": {"e": [Vector3(-20, 10, 60), -20.0], "d": [Vector3(-70, 10, 20), -30.0], "pd": -58.0, "pe": 22.0, "t": -46.0, "c": 0.44}},
	"meia_lua": {  # as mãos descem para o chão e a perna passa por cima, enquanto o corpo dá uma volta: girar()
		"antes": {"e": [Vector3(-70, 20, 20), -30.0], "d": [Vector3(-40, 0, 30), -40.0], "t": 48.0, "c": 0.5, "pe": -12.0, "pd": 26.0},
		"bate": {"e": [Vector3(-120, 0, 10), -6.0], "d": [Vector3(-104, 0, 24), -10.0], "t": -20.0, "c": 1.12, "pe": 14.0, "pd": 104.0}},
	"martelo": {
		"antes": {"e": [Vector3(-60, -10, 20), -90.0], "d": [Vector3(-30, 0, 40), -60.0], "t": 44.0, "c": 0.2, "pd": 38.0, "pe": -8.0},
		"bate": {"e": [Vector3(-30, 0, 62), -30.0], "d": [Vector3(34, 0, 46), -16.0], "t": -56.0, "c": -0.52, "pd": -112.0, "pe": 12.0}},
	"cabecada": {
		"antes": {"e": [Vector3(-60, -10, 0), -60.0], "d": [Vector3(-60, -10, 0), -60.0], "c": -0.4},
		"bate": {"e": [Vector3(20, 0, 24), -30.0], "d": [Vector3(20, 0, 24), -30.0], "c": 0.78}},
	"empurrao": {
		"antes": {"e": [Vector3(-34, -8, 0), -118.0], "d": [Vector3(-34, -8, 0), -118.0], "c": -0.1},
		"bate": {"e": [Vector3(-90, -4, -4), -4.0], "d": [Vector3(-90, -4, -4), -4.0], "c": 0.36}},
	"pancada": {
		"antes": {"e": [Vector3(-176, 0, 4), -58.0], "d": [Vector3(-60, -16, -8), -80.0], "t": 12.0, "c": -0.2},
		"bate": {"e": [Vector3(-56, -10, -8), -10.0], "d": [Vector3(-10, 0, 24), -40.0], "t": -20.0, "c": 0.42}},
	"corte": {
		"antes": {"e": [Vector3(-86, 74, 30), -54.0], "d": [Vector3(-44, -18, -8), -90.0], "t": 42.0, "c": 0.06},
		"bate": {"e": [Vector3(-82, -48, -20), -12.0], "d": [Vector3(0, 0, 30), -40.0], "t": -42.0, "c": 0.2}},
	"relhada": {
		"antes": {"e": [Vector3(-150, 40, 24), -86.0], "d": [Vector3(-30, 0, 16), -70.0], "t": 30.0, "c": -0.14},
		"bate": {"e": [Vector3(-84, -14, -8), -4.0], "d": [Vector3(6, 0, 26), -30.0], "t": -26.0, "c": 0.24}},
	"tiro": {
		"antes": {"e": [Vector3(-90, -12, -4), -2.0], "d": [Vector3(0, 0, 12), -20.0], "t": -8.0, "c": 0.0},
		"bate": {"e": [Vector3(-124, -12, -4), -22.0], "d": [Vector3(0, 0, 18), -20.0], "t": 6.0, "c": -0.14}},
}
const DA_ARMA := {"cacete": "pancada", "relho": "relhada", "facao": "corte", "garrucha": "tiro"}
const PERNAS := ["chute", "rasteira", "meia_lua", "martelo"]  # nestes o corpo todo é do golpe, e as pernas não andam

static var gestos := {}  # o Tween de cada boneco: um golpe novo interrompe o anterior


# Um Tween novo para este boneco. O antigo para onde estava.
static func comecar(boneco: Node3D, segura: int) -> Tween:
	largar(boneco)
	boneco.luta = segura
	var gesto := boneco.create_tween().set_trans(Tween.TRANS_SINE)
	gestos[boneco.get_instance_id()] = gesto
	return gesto


static func largar(boneco: Node3D) -> void:
	var antigo: Tween = gestos.get(boneco.get_instance_id())
	if antigo and antigo.is_valid():
		antigo.kill()
	gestos.erase(boneco.get_instance_id())


# Acrescenta ao gesto uma pose: todas as juntas andam juntas e chegam juntas.
static func ir(gesto: Tween, boneco: Node3D, pose: Dictionary, tempo: float) -> void:
	gesto.tween_property(boneco, "torcao", deg_to_rad(pose.get("t", 0.0)), tempo)
	gesto.parallel().tween_property(boneco, "curvatura", pose.get("c", 0.0), tempo)
	gesto.parallel().tween_property(boneco, "agachado", pose.get("a", 0.0), tempo)
	for lado: String in ["e", "d"]:
		if not pose.has(lado):
			continue
		var ombro: Vector3 = pose[lado][0]
		if lado == "d":
			ombro = Vector3(ombro.x, -ombro.y, -ombro.z)
		var nome := lado.to_upper()
		gesto.parallel().tween_property(boneco.get_node("%Braco" + nome), "rotation_degrees", ombro, tempo)
		gesto.parallel().tween_property(boneco.get_node("%Cotovelo" + nome), "rotation_degrees:x", pose[lado][1], tempo)
	if boneco.luta == 2:
		gesto.parallel().tween_property(boneco.get_node("%PernaE"), "rotation_degrees:x", pose.get("pe", 0.0), tempo)
		gesto.parallel().tween_property(boneco.get_node("%PernaD"), "rotation_degrees:x", pose.get("pd", 0.0), tempo)


# Vai para uma pose e fica nela.
static func pose(boneco: Node3D, nome: String, tempo := 0.18) -> void:
	ir(comecar(boneco, 1), boneco, POSES[nome], tempo)


# Uma reação: vai depressa para a pose e volta para outra.
static func reagir(boneco: Node3D, nome: String, tempo := 0.34, depois := "guarda") -> void:
	var gesto := comecar(boneco, 1)
	ir(gesto, boneco, POSES[nome], 0.07)
	gesto.tween_interval(tempo)
	ir(gesto, boneco, POSES[depois], 0.2)


# A primeira metade: o braço vai para trás. Quem apanha tem este tempo para se defender.
static func armar(boneco: Node3D, nome: String, tempo: float) -> void:
	ir(comecar(boneco, 2 if nome in PERNAS else 1), boneco, GOLPES[nome].antes, tempo)


# A segunda metade: o golpe sai depressa e a guarda volta devagar.
static func bater(boneco: Node3D, nome: String, tempo := 0.08, volta := 0.22) -> void:
	var gesto := comecar(boneco, 2 if nome in PERNAS else 1)
	ir(gesto, boneco, GOLPES[nome].bate, tempo)
	gesto.tween_interval(0.06)
	ir(gesto, boneco, POSES.guarda, volta)
	if boneco.luta == 2:
		gesto.tween_callback(func() -> void: boneco.luta = 1)
	if nome == "meia_lua":  # uma volta inteira, e termina olhando para onde começou
		boneco.create_tween().tween_property(boneco, "rotation:y", TAU, 0.34).as_relative()


# Fim da briga: os braços descem e o boneco volta a andar como sempre.
static func soltar(boneco: Node3D, tempo := 0.25) -> void:
	if boneco.luta == 0:
		return
	var gesto := comecar(boneco, 1)
	ir(gesto, boneco, POSES.solto, tempo)
	gesto.tween_callback(func() -> void: boneco.luta = 0)


# O mesmo, sem esperar: outra animação vai começar já.
static func soltar_ja(boneco: Node3D) -> void:
	if boneco.luta == 0:
		return
	largar(boneco)
	boneco.luta = 0
	boneco.torcao = 0.0
	boneco.curvatura = 0.0
	boneco.agachado = 0.0
	boneco.get_node("%Tronco").rotation.y = 0.0
	for lado: String in ["E", "D"]:
		boneco.get_node("%Braco" + lado).rotation_degrees = Vector3(0, 0, 6 if lado == "E" else -6)
		boneco.get_node("%Cotovelo" + lado).rotation_degrees.x = 0.0
		boneco.get_node("%Perna" + lado).rotation = Vector3.ZERO


# Três quedas diferentes: de costas, de cara e de lado.
static func derrubar(boneco: Node3D, jeito: int) -> void:
	soltar_ja(boneco)
	boneco.posando = true
	var queda := boneco.create_tween().set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	var giro: Vector3 = [Vector3(-PI / 2, 0, 0), Vector3(PI / 2, 0, 0), Vector3(0, 0, PI / 2)][jeito]
	queda.tween_property(boneco, "rotation", Vector3(giro.x, boneco.rotation.y, giro.z), 0.6)
	queda.parallel().tween_property(boneco, "position:y", 0.15 if jeito == 0 else 0.2, 0.6)
	queda.parallel().tween_property(boneco.get_node("%BracoE"), "rotation_degrees", Vector3(-20, 0, 58), 0.3)
	queda.parallel().tween_property(boneco.get_node("%BracoD"), "rotation_degrees", Vector3(-10, 0, -50), 0.3)


# --- Armas -------------------------------------------------------------------

# O cabo fica na mão esquerda, a que está sempre livre. Com o braço dobrado para a frente, +Z aponta para cima.
static func empunhar(boneco: Node3D, arma: String) -> void:
	var mao: Node3D = boneco.get_node("%CotoveloE")
	var antiga := mao.get_node_or_null("Arma")
	if antiga:
		if antiga.get_meta("qual") == arma:
			return
		mao.remove_child(antiga)
		antiga.queue_free()
	if arma == "":
		return
	var nova := fazer(arma)
	mao.add_child(nova)
	nova.position = Vector3(0, -0.29, 0)


static func fazer(arma: String) -> Node3D:
	var tudo := Node3D.new()
	tudo.name = "Arma"
	tudo.set_meta("qual", arma)
	var pau := Materiais.madeira(Color("5b3a22"))
	var ferro := StandardMaterial3D.new()
	ferro.albedo_color = Color("b9bdc2")
	ferro.metallic = 0.6
	ferro.roughness = 0.35
	match arma:
		"cacete":
			vara(tudo, 0.022, 0.034, 0.78, Vector3(0, 0, 0.28), pau)
		"relho":
			vara(tudo, 0.016, 0.018, 0.34, Vector3(0, 0, 0.1), pau)
			# A tira de couro: pedaços em curva, cada um mais baixo e mais fino que o anterior.
			var couro := Materiais.madeira(Color("2c1a10"))
			for i in 6:
				var t := i / 5.0
				var pedaco := vara(tudo, 0.011 - 0.005 * t, 0.011 - 0.005 * t, 0.17, Vector3(0, -0.2 * t * t, 0.34 + 0.14 * i), couro)
				pedaco.rotation.x += 0.35 * t
		"facao":
			vara(tudo, 0.018, 0.018, 0.14, Vector3(0, 0, 0.0), pau)
			caixa(tudo, Vector3(0.008, 0.055, 0.46), Vector3(0, -0.008, 0.3), ferro)
		"garrucha":  # o cano segue o antebraço, para o braço esticado apontar
			caixa(tudo, Vector3(0.035, 0.05, 0.13), Vector3(0, 0.0, -0.03), pau)
			var cano := vara(tudo, 0.014, 0.016, 0.24, Vector3(0, -0.13, 0.03), ferro)
			cano.rotation = Vector3.ZERO
	return tudo


static func vara(onde: Node3D, fino: float, grosso: float, comprido: float, lugar: Vector3, tinta: Material) -> MeshInstance3D:
	var forma := CylinderMesh.new()
	forma.top_radius = grosso
	forma.bottom_radius = fino
	forma.height = comprido
	forma.radial_segments = 8
	forma.rings = 1
	var peca := por(onde, forma, lugar, tinta)
	peca.rotation.x = PI / 2  # o cilindro nasce em pé: deita ao longo de Z
	return peca


static func caixa(onde: Node3D, tamanho: Vector3, lugar: Vector3, tinta: Material) -> MeshInstance3D:
	var forma := BoxMesh.new()
	forma.size = tamanho
	return por(onde, forma, lugar, tinta)


static func por(onde: Node3D, forma: Mesh, lugar: Vector3, tinta: Material) -> MeshInstance3D:
	var peca := MeshInstance3D.new()
	peca.mesh = forma
	peca.position = lugar
	peca.material_override = tinta
	peca.visibility_range_end = 40.0
	onde.add_child(peca)
	return peca
