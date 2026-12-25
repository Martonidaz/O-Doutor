extends Node3D
# Um boi curraleiro, a raça que os portugueses trouxeram e o sertão encolheu: baixo, de chifre aberto, sem corcova.
# O zebu, com o cupim nas costas, só se espalhou no Brasil no fim do século XIX.
#
# Cada parte é uma malha só, com a cor em cada ponta: o boi inteiro custa sete desenhos.
# Use Boi.novo(cor, mancha) e chame animar(velocidade, delta) a cada quadro.

const Plantas = preload("res://vila/plantas.gd")
const Pessoa = preload("res://vila/pessoa.gd")
const LADOS := 10  # quantos lados tem cada anel do corpo
const PASSOS := 2.6  # radianos de passada por metro andado
const COXA := 0.78  # metros do chão até onde a pata dobra

static var tinta: StandardMaterial3D

var cor := Color("7a4226")
var mancha := Color("e6dcc8")
var pescoco := Node3D.new()
var rabo := Node3D.new()
var tronco := Node3D.new()
var corpo: StaticBody3D
var patas: Array[Node3D] = []
var fase := randf() * TAU
var tempo := randf() * 10.0
var comendo := false
var deitado := 0.0  # de 0 (em pé) a 1
var quer_deitar := false


static func novo(pelo: Color, outra: Color) -> Node3D:
	var boi: Node3D = new()
	boi.cor = pelo
	boi.mancha = outra
	return boi


# Um tubo de anéis achatados, todos no plano que corta o bicho ao meio de comprido.
# "raios" guarda a meia largura e a meia altura de cada anel. "outra" pinta manchas onde o ruído manda.
static func fuso(malha: SurfaceTool, linha: Array, raios: Array, tom: Color, outra := Color.TRANSPARENT) -> void:
	var ruido := FastNoiseLite.new()
	ruido.seed = tom.to_rgba32() % 1000
	ruido.frequency = 1.1
	var aneis: Array[PackedVector3Array] = []
	for i in linha.size():
		var rumo: Vector3 = (linha[mini(i + 1, linha.size() - 1)] - linha[maxi(i - 1, 0)]).normalized()
		var lado := Vector3.RIGHT if absf(rumo.x) < 0.9 else Vector3.FORWARD
		var alto := rumo.cross(lado).normalized()
		lado = alto.cross(rumo).normalized()
		var anel := PackedVector3Array()
		for k in LADOS + 1:
			var angulo := TAU * k / LADOS
			anel.append(linha[i] + lado * cos(angulo) * raios[i].x + alto * sin(angulo) * raios[i].y)
		aneis.append(anel)
	for i in aneis.size() - 1:
		for k in LADOS:
			var pontos := [aneis[i][k], aneis[i][k + 1], aneis[i + 1][k + 1], aneis[i + 1][k]]
			Plantas.quadro(malha, pontos, pontos.map(func(p: Vector3) -> Color:
				return outra if outra.a > 0 and ruido.get_noise_3dv(p) > 0.16 else tom.darkened(clampf(0.25 - p.y * 0.25, 0.0, 0.25))))


func _ready() -> void:
	if tinta == null:
		tinta = Plantas.tinta(Color.WHITE, true)
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(0.7, 1.4, 1.8) * scale
	corpo = Pessoa.dar_corpo(self, caixa, 0.75)
	add_child(tronco)
	peca(tronco, func(malha: SurfaceTool) -> void:
		fuso(malha, [Vector3(0, 1.06, -0.84), Vector3(0, 1.0, -0.72), Vector3(0, 0.98, -0.38), Vector3(0, 0.93, 0.02), Vector3(0, 0.95, 0.4), Vector3(0, 1.0, 0.68), Vector3(0, 1.02, 0.84)],
			[Vector2(0.06, 0.07), Vector2(0.23, 0.25), Vector2(0.29, 0.31), Vector2(0.33, 0.36), Vector2(0.28, 0.33), Vector2(0.2, 0.27), Vector2(0.06, 0.1)], cor, mancha))
	pescoco.position = Vector3(0, 1.08, 0.62)
	tronco.add_child(pescoco)
	peca(pescoco, montar_cabeca)
	rabo.position = Vector3(0, 1.12, -0.82)
	tronco.add_child(rabo)
	peca(rabo, func(malha: SurfaceTool) -> void:
		fuso(malha, [Vector3.ZERO, Vector3(0, -0.3, -0.06), Vector3(0, -0.6, -0.04)], [Vector2(0.028, 0.028), Vector2(0.018, 0.018), Vector2(0.014, 0.014)], cor)
		fuso(malha, [Vector3(0, -0.58, -0.04), Vector3(0, -0.7, -0.04), Vector3(0, -0.84, -0.03)], [Vector2(0.02, 0.02), Vector2(0.05, 0.05), Vector2(0.006, 0.006)], cor.darkened(0.6)))
	for z: float in [0.52, -0.58]:
		for lado: float in [1.0, -1.0]:
			var pata := Node3D.new()
			pata.position = Vector3(0.17 * lado, COXA, z)
			tronco.add_child(pata)
			patas.append(pata)
			var joelho := 0.02 if z > 0 else -0.05  # a de trás dobra para trás
			peca(pata, func(malha: SurfaceTool) -> void:
				fuso(malha, [Vector3(0, 0.12, 0), Vector3(0, -0.1, 0), Vector3(0, -0.36, joelho), Vector3(0, -0.66, 0)],
					[Vector2(0.09, 0.15), Vector2(0.085, 0.11), Vector2(0.05, 0.055), Vector2(0.042, 0.045)], cor.darkened(0.12))
				fuso(malha, [Vector3(0, -0.66, 0), Vector3(0, -0.7, 0.01), Vector3(0, -0.78, 0.02)], [Vector2(0.044, 0.046), Vector2(0.058, 0.065), Vector2(0.062, 0.075)], Color("2a211b")))


func montar_cabeca(malha: SurfaceTool) -> void:
	fuso(malha, [Vector3(0, -0.04, -0.06), Vector3(0, 0.04, 0.12), Vector3(0, 0.13, 0.32)], [Vector2(0.17, 0.25), Vector2(0.13, 0.2), Vector2(0.095, 0.13)], cor)
	fuso(malha, [Vector3(0, 0.2, 0.26), Vector3(0, 0.19, 0.38), Vector3(0, 0.1, 0.56), Vector3(0, 0.02, 0.7)],
		[Vector2(0.09, 0.08), Vector2(0.115, 0.125), Vector2(0.085, 0.095), Vector2(0.068, 0.068)], cor, mancha)
	fuso(malha, [Vector3(0, 0.02, 0.7), Vector3(0, -0.015, 0.77), Vector3(0, -0.03, 0.8)], [Vector2(0.07, 0.07), Vector2(0.072, 0.062), Vector2(0.03, 0.02)], Color("3a2a24"))
	# A barbela: a pele que pende do pescoço.
	Plantas.quadro(malha, [Vector3(0, -0.26, -0.02), Vector3(0, -0.12, 0.14), Vector3(0, 0.02, 0.36), Vector3(0, -0.24, 0.14)], [cor, cor, cor, cor.darkened(0.2)])
	for lado: float in [1.0, -1.0]:
		# O chifre sai para o lado, sobe e aponta para a frente.
		Plantas.tubo(malha, [Vector3(0.07 * lado, 0.28, 0.32), Vector3(0.2 * lado, 0.33, 0.33), Vector3(0.29 * lado, 0.44, 0.38), Vector3(0.28 * lado, 0.56, 0.44)],
			[0.041, 0.034, 0.022, 0.004], Color("cfc4ac"))
		Plantas.quadro(malha, [Vector3(0.09 * lado, 0.24, 0.3), Vector3(0.17 * lado, 0.27, 0.27), Vector3(0.27 * lado, 0.19, 0.27), Vector3(0.17 * lado, 0.17, 0.3)], [cor.darkened(0.3), cor, cor, cor.darkened(0.3)])
		fuso(malha, [Vector3(0.098 * lado, 0.19, 0.45), Vector3(0.115 * lado, 0.19, 0.45)], [Vector2(0.02, 0.02), Vector2(0.004, 0.004)], Color.BLACK)


func peca(pai: Node3D, desenho: Callable) -> void:
	var malha := SurfaceTool.new()
	malha.begin(Mesh.PRIMITIVE_TRIANGLES)
	desenho.call(malha)
	malha.generate_normals()
	var nova := MeshInstance3D.new()
	nova.mesh = malha.commit()
	nova.material_override = tinta
	nova.visibility_range_end = 60.0 if OS.has_feature("mobile") else 95.0
	pai.add_child(nova)


# A fase avança com o chão percorrido, então a pata não escorrega.
func animar(velocidade: float, delta: float) -> void:
	tempo += delta
	fase += velocidade * PASSOS * delta
	deitado = move_toward(deitado, 1.0 if quer_deitar and velocidade < 0.05 else 0.0, delta * 0.8)
	for i in patas.size():
		# O passo do boi tem quatro tempos: cada pata sai um quarto de volta depois da outra.
		var anda := sin(fase + [0.0, PI, PI * 1.5, PI * 0.5][i]) * minf(velocidade * 0.42, 0.5)
		patas[i].rotation.x = lerpf(anda, -1.45 if i < 2 else 1.45, deitado)
	tronco.position.y = -0.52 * deitado + 0.012 * absf(sin(fase))
	var abaixa := 1.0 + 0.06 * sin(tempo * 5.0) if comendo and velocidade < 0.05 else 0.06 * sin(fase * 2.0) + 0.03 * sin(tempo)
	pescoco.rotation.x = lerpf(pescoco.rotation.x, abaixa * (1.0 - deitado), minf(1.0, delta * 2.5))
	rabo.rotation.z = 0.35 * sin(tempo * 1.9) * maxf(0.0, sin(tempo * 0.6))  # espanta mosca de vez em quando
