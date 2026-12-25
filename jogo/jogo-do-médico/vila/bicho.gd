extends Node3D
# Os bichos da rua, do terreiro e do mato. O corpo é montado com formas simples,
# e o comportamento é uma máquina de estados: um estado por vez.

const Movimento = preload("res://regras/movimento.gd")
const Habilidades = preload("res://regras/habilidades.gd")

# Velocidades em metros por segundo. "medo" é a distância que faz fugir.
const JEITOS := {
	"calango": {"andar": 2.6, "correr": 6.5, "medo": 2.4, "passeio": 1.6, "pausa": 3.5},
	"cachorro": {"andar": 1.3, "correr": 4.6, "medo": 0.0, "passeio": 6.0, "pausa": 4.0},
	"gato": {"andar": 0.9, "correr": 5.5, "medo": 2.0, "passeio": 4.0, "pausa": 7.0},
	"galinha": {"andar": 0.7, "correr": 3.6, "medo": 1.5, "passeio": 2.5, "pausa": 2.5},
	"cabra": {"andar": 0.8, "correr": 4.0, "medo": 0.0, "passeio": 3.0, "pausa": 6.0},
	"jumento": {"andar": 0.7, "correr": 3.0, "medo": 0.0, "passeio": 3.0, "pausa": 12.0},
	"caititu": {"andar": 1.1, "correr": 6.0, "medo": 6.0, "passeio": 5.0, "pausa": 4.0},
	"asa_branca": {"andar": 0.4, "correr": 7.0, "medo": 6.0, "passeio": 1.5, "pausa": 3.0},
	"urubu": {"andar": 4.0, "correr": 4.0, "medo": 0.0, "passeio": 0.0, "pausa": 1.0},
}
const PASSOS := {"calango": 26.0, "cachorro": 8.0, "gato": 13.0, "galinha": 16.0, "jumento": 3.5, "cabra": 9.0, "caititu": 12.0, "asa_branca": 18.0, "urubu": 0.0}
const ALTO := 5.0  # metros que a asa-branca sobe quando foge
const PERTO_DO_DONO := 1.7
const NADAR := 1.4  # o médico nada a 1,7: o cachorro fica um pouco para trás
const BOIA := 0.3  # metros de água: daqui para o fundo as patas dele não alcançam
const MOLHA := 0.1  # com mais água que isto, ninguém se abaixa para fazer carinho
const SUSTO := 4.0  # o gato só foge de quem chega mais rápido que isto

@export_enum("calango", "cachorro", "gato", "galinha", "jumento", "cabra", "caititu", "asa_branca", "urubu") var tipo := "calango"
@export var cor := Color("7a6a45")

var centro := Vector3.ZERO  # o meio da cidade onde ele mora
var cercado := 0.0  # se for maior que zero, ele não se afasta do centro mais que isto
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
var asas: Array[Node3D] = []
var agua := 0.0  # metros de água onde ele está
var altura := 0.0  # do chão até o meio do corpo, em pé
var sacudindo := 0.0  # segundos que faltam para acabar de se sacudir
var voo := 0.0  # de 0 (no chão) a 1 (lá em cima)


func _ready() -> void:
	add_child(corpo)
	match tipo:
		"calango":
			montar_calango()
		"cachorro":
			montar_quadrupede(0.34, 0.12, 0.62, 0.16)
		"gato":
			montar_quadrupede(0.2, 0.075, 0.38, 0.1)
		"jumento":
			montar_quadrupede(0.72, 0.21, 1.15, 0.3)
		"cabra":
			montar_quadrupede(0.42, 0.15, 0.7, 0.18)
		"caititu":
			montar_quadrupede(0.32, 0.15, 0.62, 0.2)
		"galinha":
			montar_ave(0.17, 0.09, Color("c03a2a"))
		"asa_branca":
			montar_ave(0.1, 0.055, Color("5a4a44"))
			add_to_group("asa_branca")
		"urubu":
			montar_ave(0.0, 0.13, Color("4a3a3a"))
	altura = corpo.position.y


func manso() -> bool:
	return tipo in ["cachorro", "gato", "jumento"]


# Molhado ele não recebe carinho, e o médico dentro da água não faz.
func quer_carinho() -> bool:
	return manso() and agua <= MOLHA and medico.arredores.fundura(medico.global_position) <= MOLHA


func nadando() -> bool:
	return agua > BOIA


func receber_carinho(quem: CharacterBody3D) -> void:
	estado = "carinho"
	falta = 4.0
	contente = 8.0
	medico = quem
	if not String(name) in Partida.amigos:
		Partida.amigos.append(String(name))


# Alguém assobiou: ele larga o que fazia e vem ver.
func atender(quem: CharacterBody3D) -> void:
	medico = quem
	estado = "andando"
	var volta := global_position - quem.global_position
	volta.y = 0
	destino = na_rua(quem.global_position + volta.normalized() * 1.2)
	falta = 6.0
	contente = 4.0


func amigo() -> bool:
	return String(name) in Partida.amigos


func na_rua(ponto: Vector3) -> Vector3:
	# O cachorro amigo larga a rua dele e vai aonde você for.
	if tipo == "cachorro" and amigo():
		return ponto
	if cercado > 0.0:
		return centro + (ponto - centro).limit_length(cercado)
	return centro + Movimento.dentro_da_rua(ponto - centro)


# --- Decidir -----------------------------------------------------------------

func _process(delta: float) -> void:
	if medico and global_position.distance_to(medico.global_position) > 45.0:
		return  # daqui para longe ele não é desenhado
	tempo += delta
	if tipo == "urubu":
		return planar()
	falta -= delta
	contente -= delta
	if tipo == "cachorro" and medico:
		molhar(delta)
	decidir()
	mover(delta)
	animar(delta)


# Só o cachorro amigo entra no açude, atrás do dono. Ao sair, ele se sacode.
func molhar(delta: float) -> void:
	var antes := agua
	agua = medico.arredores.fundura(global_position)
	if antes <= BOIA and nadando():
		Som.tocar("liquido", self, 1.2)
	elif antes > 0.0 and agua == 0.0:
		sacudindo = 1.2
	sacudindo = maxf(0.0, sacudindo - delta)


func decidir() -> void:
	if medico == null or estado == "carinho" and falta > 0:
		return
	var jeito: Dictionary = JEITOS[tipo]
	var ate_ele := medico.global_position - global_position
	ate_ele.y = 0
	var longe := ate_ele.length()
	var assustou: bool = longe < Habilidades.distancia_do_medo(jeito.medo, Partida.nivel("animais")) and (tipo != "gato" or medico.velocity.length() > SUSTO)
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
	if nadando():
		quer = minf(quer, NADAR)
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


# O urubu não bate asa: sobe na coluna de ar quente e gira nela. Onze segundos por volta.
func planar() -> void:
	var angulo := tempo * TAU / 11.0
	position = centro + Vector3(cos(angulo) * cercado, 13.0 + cercado * 0.4 + sin(tempo * 0.3), sin(angulo) * cercado)
	rotation = Vector3(0, -angulo, 0.35)


# --- Corpo -------------------------------------------------------------------

func animar(delta: float) -> void:
	# Bicho pequeno dá mais passos por metro.
	fase += velocidade * delta * PASSOS[tipo]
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
		nadar_ou_andar()
	elif tipo in ["galinha", "asa_branca"]:
		# Parada, ela bica o chão. Assustada, a asa-branca sobe e a galinha só bate as asas.
		cabeca.rotation.x = 1.5 * maxf(0.0, sin(tempo * 1.4)) * absf(sin(tempo * 7.0)) * (1.0 - passada)
		var foge := estado == "fugindo"
		if tipo == "asa_branca":
			voo = move_toward(voo, 1.0 if foge else 0.0, delta * (0.8 if foge else 0.25))
			corpo.position.y = 0.1 + ALTO * smoothstep(0.0, 1.0, voo)
		for i in asas.size():
			var aberta := foge or voo > 0.05
			asas[i].rotation.z = (0.9 * sin(tempo * 26.0) if aberta else -1.35) * (1.0 if i == 0 else -1.0)
			asas[i].scale.x = 1.0 if aberta else 0.45  # dobrada, a asa cabe ao lado do corpo
	else:
		rabo.rotation.z = sin(tempo * 1.7) * 0.35
		cabeca.rotation.y = sin(tempo * 0.6) * 0.5 * (1.0 - passada)


# O chão continua plano: quem desce é o corpo, até boiar com o lombo e a cabeça de fora.
func nadar_ou_andar() -> void:
	corpo.position.y = altura - minf(agua, BOIA)
	corpo.rotation.x = -0.2 if nadando() else 0.0  # nada de focinho para cima
	corpo.rotation.z = 0.3 * sin(tempo * 45.0) * minf(sacudindo, 1.0)
	if nadando():
		corpo.position.y += 0.02 * sin(tempo * 3.0)
		# As patas remam mesmo quando ele não sai do lugar.
		for i in patas.size():
			patas[i].rotation.x = 0.8 * sin(tempo * 9.0 + (0.0 if i in [0, 3] else PI))


func peca(forma: Mesh, tinta: Color, lugar: Vector3, graus := Vector3.ZERO, pai: Node3D = corpo) -> void:
	var nova := MeshInstance3D.new()
	nova.mesh = forma
	var material := StandardMaterial3D.new()
	material.albedo_color = tinta
	material.roughness = 0.9
	nova.material_override = material
	nova.position = lugar
	nova.rotation_degrees = graus
	# A mesma conta do mapa: some quando ficaria com menos de 4 pontos na tela. Olho de cachorro, só de perto.
	nova.visibility_range_end = clampf(141.0 * forma.get_aabb().size.length(), 8.0, 15.0 if tipo == "calango" else 45.0)
	if tipo in ["calango", "galinha", "asa_branca", "urubu"]:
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
		elif tipo == "cachorro":
			peca(capsula(craneo * 0.17, craneo * 0.75), cor.darkened(0.3), Vector3(craneo * 0.6 * lado, 0, -craneo * 0.05), Vector3(0, 0, 14 * lado), cabeca)
	rabo.position = Vector3(0, grossura * 0.5, -comprimento * 0.45)
	corpo.add_child(rabo)
	if tipo == "jumento":
		# Orelha comprida em pé e a cruz escura no lombo, que todo jumento nordestino tem.
		peca(capsula(grossura * 0.62, 0.62), cor, Vector3(0, -0.2, -0.2), Vector3(42, 0, 0), cabeca)
		for lado: float in [1.0, -1.0]:
			peca(capsula(0.045, 0.34), cor.darkened(0.25), Vector3(0.1 * lado, 0.28, -0.04), Vector3(0, 0, -14 * lado), cabeca)
		peca(capsula(0.03, 0.9), cor.darkened(0.55), Vector3(0, grossura * 0.93, 0), Vector3(90, 0, 0))
		peca(capsula(0.03, 0.4), cor.darkened(0.55), Vector3(0, grossura * 0.93, 0.25), Vector3(0, 0, 90))
	elif tipo == "cabra":
		# Chifre para trás, barbicha e o rabo curto de pé.
		rabo.scale = Vector3.ONE * 0.35
		peca(capsula(0.07, 0.3), cor, Vector3(0, -0.1, -0.1), Vector3(40, 0, 0), cabeca)
		peca(cone(0.02, 0.09), cor.darkened(0.35), Vector3(0, -0.12, 0.13), Vector3(180, 0, 0), cabeca)
		for lado: float in [1.0, -1.0]:
			peca(cone(0.022, 0.17), Color("5a5046"), Vector3(0.045 * lado, 0.14, -0.05), Vector3(-35, 0, -10 * lado), cabeca)
			peca(capsula(0.025, 0.13), cor.darkened(0.2), Vector3(0.11 * lado, 0.02, -0.02), Vector3(0, 0, 65 * lado), cabeca)
	elif tipo == "caititu":
		# O colar de pelo claro no pescoço dá o outro nome dele: porco-do-mato-de-coleira.
		rabo.scale = Vector3.ONE * 0.25
		peca(capsula(grossura * 1.04, grossura * 2.3), Color("cfc6b0"), Vector3(0, 0.02, comprimento * 0.3), Vector3(35, 0, 0))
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


# Galinha, asa-branca e urubu são a mesma ave, com medidas e cores diferentes.
func montar_ave(perna: float, grossura: float, rosto: Color) -> void:
	corpo.position.y = perna + grossura
	peca(capsula(grossura, grossura * 3.0), cor, Vector3.ZERO, Vector3(72, 0, 0))
	cabeca.position = Vector3(0, grossura * 1.1, grossura * 1.3)
	corpo.add_child(cabeca)
	peca(capsula(grossura * 0.45, grossura * 1.9), cor if tipo != "urubu" else rosto, Vector3(0, grossura * 0.3, 0), Vector3(15, 0, 0), cabeca)
	peca(cone(grossura * 0.2, grossura * 0.7), Color("c9a040"), Vector3(0, grossura * 0.8, grossura * 0.75), Vector3(90, 0, 0), cabeca)
	if tipo == "galinha":
		peca(bola(grossura * 0.3), rosto, Vector3(0, grossura * 1.4, grossura * 0.2), Vector3.ZERO, cabeca)
	peca(cone(grossura * 0.75, grossura * 2.2), cor.darkened(0.3), Vector3(0, grossura * 0.5, -grossura * 1.7), Vector3(-60 if tipo == "galinha" else -95, 0, 0))
	var envergadura := grossura * (6.5 if tipo == "urubu" else 3.2)
	for lado: float in [1.0, -1.0]:
		var asa := Node3D.new()
		asa.position = Vector3(grossura * 0.7 * lado, grossura * 0.4, 0)
		corpo.add_child(asa)
		asas.append(asa)
		var pena := BoxMesh.new()
		pena.size = Vector3(envergadura, grossura * 0.15, grossura * 1.9)
		# Na asa-branca, a faixa clara só aparece de asa aberta. É dela que vem o nome.
		peca(pena, Color("f2efe6") if tipo == "asa_branca" else cor.darkened(0.15), Vector3(envergadura * 0.5 * lado, 0, -grossura * 0.2), Vector3.ZERO, asa)
		if perna > 0:
			var pata := Node3D.new()
			pata.position = Vector3(grossura * 0.45 * lado, -grossura * 0.6, 0)
			corpo.add_child(pata)
			patas.append(pata)
			peca(capsula(grossura * 0.12, perna), Color("c9a040"), Vector3(0, -perna * 0.5, 0), Vector3.ZERO, pata)
