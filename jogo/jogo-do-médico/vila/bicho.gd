extends Node3D
# Calangos, cachorros e gatos. O corpo é montado com formas simples,
# e o comportamento é uma máquina de estados: um estado por vez.

const Movimento = preload("res://regras/movimento.gd")

# Velocidades em metros por segundo. "medo" é a distância que faz fugir.
const JEITOS := {
	"calango": {"andar": 2.6, "correr": 6.5, "medo": 2.4, "passeio": 1.6, "pausa": 3.5},
	"cachorro": {"andar": 1.3, "correr": 4.6, "medo": 0.0, "passeio": 6.0, "pausa": 4.0},
	"gato": {"andar": 0.9, "correr": 5.5, "medo": 2.0, "passeio": 4.0, "pausa": 7.0},
}
const PERTO_DO_DONO := 1.7
const SUSTO := 4.0  # o gato só foge de quem chega mais rápido que isto

@export_enum("calango", "cachorro", "gato") var tipo := "calango"
@export var cor := Color("7a6a45")

var centro := Vector3.ZERO  # o meio da cidade onde ele mora
var medico: CharacterBody3D
var estado := "parado"
var destino := Vector3.ZERO
var falta := 0.0  # segundos até decidir de novo
var velocidade := 0.0
var fase := 0.0
var tempo := randf() * 10.0
var contente := 0.0
var corpo := Node3D.new()
var cabeca := Node3D.new()
var rabo := Node3D.new()
var patas: Array[Node3D] = []


func _ready() -> void:
	add_child(corpo)
	match tipo:
		"calango":
			montar_calango()
		"cachorro":
			montar_quadrupede(0.34, 0.12, 0.62, 0.16)
		"gato":
			montar_quadrupede(0.2, 0.075, 0.38, 0.1)


func manso() -> bool:
	return tipo != "calango"


func receber_carinho(quem: CharacterBody3D) -> void:
	estado = "carinho"
	falta = 4.0
	contente = 8.0
	medico = quem
	if not String(name) in Partida.amigos:
		Partida.amigos.append(String(name))


func amigo() -> bool:
	return String(name) in Partida.amigos


func na_rua(ponto: Vector3) -> Vector3:
	# O cachorro amigo larga a rua dele e vai aonde você for.
	if tipo == "cachorro" and amigo():
		return ponto
	return centro + Movimento.dentro_da_rua(ponto - centro)


# --- Decidir -----------------------------------------------------------------

func _process(delta: float) -> void:
	if medico and global_position.distance_to(medico.global_position) > 45.0:
		return  # daqui para longe ele não é desenhado
	tempo += delta
	falta -= delta
	contente -= delta
	decidir()
	mover(delta)
	animar(delta)


func decidir() -> void:
	if medico == null or estado == "carinho" and falta > 0:
		return
	var jeito: Dictionary = JEITOS[tipo]
	var ate_ele := medico.global_position - global_position
	ate_ele.y = 0
	var longe := ate_ele.length()
	var assustou: bool = longe < jeito.medo and (tipo == "calango" or medico.velocity.length() > SUSTO)
	if assustou:
		if estado != "fugindo" or falta <= 0:
			estado = "fugindo"
			falta = 0.8
			# Foge para o lado oposto, com um desvio sorteado.
			var fuga := -ate_ele.normalized().rotated(Vector3.UP, randf_range(-0.7, 0.7))
			destino = na_rua(global_position + fuga * 5.0)
	elif tipo == "cachorro" and amigo() and longe < 25.0:
		estado = "seguindo" if longe > PERTO_DO_DONO else "parado"
		destino = na_rua(medico.global_position)
		falta = 1.0
	elif falta <= 0:
		if estado == "parado":
			estado = "andando"
			var passeio: Vector3 = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * jeito.passeio
			destino = na_rua(global_position + passeio)
			falta = 6.0
		else:
			estado = "parado"
			falta = randf_range(0.4, 1.0) * jeito.pausa


func mover(delta: float) -> void:
	var jeito: Dictionary = JEITOS[tipo]
	var caminho := destino - global_position
	caminho.y = 0
	var quer := 0.0
	if estado == "fugindo" or estado == "seguindo" and caminho.length() > 4.0:
		quer = jeito.correr
	elif estado == "andando" or estado == "seguindo":
		quer = jeito.andar if caminho.length() < 2.5 else jeito.andar * 2.0
	if caminho.length() < 0.1:
		quer = 0.0
		if estado == "andando":
			falta = 0.0
	velocidade = move_toward(velocidade, quer, 14.0 * delta)
	if velocidade > 0.01 and caminho.length() > 0.02:
		# minf: nunca passa do ponto.
		global_position += caminho.normalized() * minf(velocidade * delta, caminho.length())
		global_position = na_rua(global_position)
		rotation.y = lerp_angle(rotation.y, Movimento.giro_para(caminho), Movimento.suavizar(10.0, delta))
	elif estado == "carinho":
		rotation.y = lerp_angle(rotation.y, Movimento.giro_para(medico.global_position - global_position),
			Movimento.suavizar(6.0, delta))


# --- Corpo -------------------------------------------------------------------

func animar(delta: float) -> void:
	# Bicho pequeno dá mais passos por metro.
	fase += velocidade * delta * {"calango": 26.0, "cachorro": 8.0, "gato": 13.0}[tipo]
	var passada := clampf(velocidade / 2.0, 0.0, 1.0)
	for i in patas.size():
		# Patas em diagonal andam juntas: 0 com 3, 1 com 2.
		var lado := 1.0 if i in [0, 3] else -1.0
		if tipo == "calango":
			patas[i].rotation.y = sin(fase) * 0.6 * lado * passada
		else:
			patas[i].rotation.x = sin(fase) * 0.6 * lado * passada
	if tipo == "calango":
		rabo.rotation.y = sin(fase * 0.5) * 0.5 * passada
		# Parado, o calango balança a cabeça para cima e para baixo.
		var aceno := maxf(0.0, sin(tempo * 1.3)) * (1.0 - passada)
		corpo.rotation.x = -0.18 * aceno * absf(sin(tempo * 9.0))
	elif tipo == "cachorro":
		rabo.rotation.y = sin(tempo * (16.0 if contente > 0 else 5.0)) * (0.7 if contente > 0 else 0.25)
		cabeca.rotation.x = -0.25 if contente > 0 else 0.05 * sin(tempo)
	else:
		rabo.rotation.z = sin(tempo * 1.7) * 0.35
		cabeca.rotation.y = sin(tempo * 0.6) * 0.5 * (1.0 - passada)


func peca(forma: Mesh, tinta: Color, lugar: Vector3, graus := Vector3.ZERO, pai: Node3D = corpo) -> void:
	var nova := MeshInstance3D.new()
	nova.mesh = forma
	var material := StandardMaterial3D.new()
	material.albedo_color = tinta
	material.roughness = 0.9
	nova.material_override = material
	nova.position = lugar
	nova.rotation_degrees = graus
	nova.visibility_range_end = 15.0 if tipo == "calango" else 45.0
	if tipo == "calango":
		nova.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(nova)


static func bola(raio: float) -> SphereMesh:
	var forma := SphereMesh.new()
	forma.radius = raio
	forma.height = raio * 2
	forma.radial_segments = 12
	forma.rings = 6
	return forma


static func capsula(raio: float, altura: float) -> CapsuleMesh:
	var forma := CapsuleMesh.new()
	forma.radius = raio
	forma.height = altura
	forma.radial_segments = 10
	forma.rings = 3
	return forma


static func cone(raio: float, altura: float) -> CylinderMesh:
	var forma := CylinderMesh.new()
	forma.top_radius = 0.0
	forma.bottom_radius = raio
	forma.height = altura
	forma.radial_segments = 8
	return forma


# A frente é +Z, como nas pessoas.
func montar_calango() -> void:
	corpo.position.y = 0.045
	peca(capsula(0.035, 0.2), cor, Vector3.ZERO, Vector3(90, 0, 0))
	peca(capsula(0.012, 0.19), cor.lightened(0.35), Vector3(0, 0.027, 0), Vector3(90, 0, 0))
	cabeca.position = Vector3(0, 0.012, 0.12)
	corpo.add_child(cabeca)
	peca(capsula(0.026, 0.085), cor.darkened(0.1), Vector3(0, 0, 0.02), Vector3(90, 0, 0), cabeca)
	for lado: float in [1.0, -1.0]:
		peca(bola(0.008), Color.BLACK, Vector3(0.02 * lado, 0.014, 0.03), Vector3.ZERO, cabeca)
	rabo.position = Vector3(0, 0, -0.09)
	corpo.add_child(rabo)
	peca(cone(0.026, 0.26), cor.darkened(0.15), Vector3(0, 0, -0.13), Vector3(-90, 0, 0), rabo)
	for z: float in [0.07, -0.06]:
		for lado: float in [1.0, -1.0]:
			var pata := Node3D.new()
			pata.position = Vector3(0.03 * lado, -0.01, z)
			corpo.add_child(pata)
			patas.append(pata)
			peca(capsula(0.009, 0.08), cor, Vector3(0.035 * lado, -0.012, 0), Vector3(0, 0, 65 * lado), pata)


func montar_quadrupede(altura: float, grossura: float, comprimento: float, craneo: float) -> void:
	var gato := tipo == "gato"
	corpo.position.y = altura
	peca(capsula(grossura, comprimento), cor, Vector3.ZERO, Vector3(90, 0, 0))
	cabeca.position = Vector3(0, grossura * 1.3, comprimento * 0.55)
	corpo.add_child(cabeca)
	peca(bola(craneo * 0.62), cor, Vector3.ZERO, Vector3.ZERO, cabeca)
	peca(capsula(craneo * 0.28, craneo * (0.8 if gato else 1.3)), cor.lightened(0.12),
		Vector3(0, -craneo * 0.18, craneo * 0.6), Vector3(90, 0, 0), cabeca)
	peca(bola(craneo * 0.13), Color.BLACK, Vector3(0, -craneo * 0.1, craneo * (0.98 if gato else 1.25)), Vector3.ZERO, cabeca)
	for lado: float in [1.0, -1.0]:
		peca(bola(craneo * 0.09), Color.BLACK, Vector3(craneo * 0.27 * lado, craneo * 0.18, craneo * 0.52), Vector3.ZERO, cabeca)
		if gato:
			peca(cone(craneo * 0.22, craneo * 0.45), cor.darkened(0.15), Vector3(craneo * 0.33 * lado, craneo * 0.65, 0), Vector3.ZERO, cabeca)
		else:
			peca(capsula(craneo * 0.17, craneo * 0.75), cor.darkened(0.3), Vector3(craneo * 0.6 * lado, 0, -craneo * 0.05), Vector3(0, 0, 14 * lado), cabeca)
	rabo.position = Vector3(0, grossura * 0.5, -comprimento * 0.45)
	corpo.add_child(rabo)
	var tamanho := comprimento * (0.85 if gato else 0.5)
	var inclinado := Vector3(-20 if gato else -45, 0, 0)
	peca(capsula(grossura * 0.24, tamanho), cor, Vector3(0, tamanho * 0.4, -tamanho * (0.15 if gato else 0.35)), inclinado, rabo)
	for z: float in [0.32, -0.32]:
		for lado: float in [1.0, -1.0]:
			var pata := Node3D.new()
			pata.position = Vector3(grossura * 0.6 * lado, 0, comprimento * z)
			corpo.add_child(pata)
			patas.append(pata)
			peca(capsula(grossura * 0.3, altura), cor.darkened(0.08), Vector3(0, -altura * 0.5, 0), Vector3.ZERO, pata)
