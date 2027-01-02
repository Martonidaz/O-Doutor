extends RefCounted
# O palco das lembranças: Salvador em 1837, a Paraíba em 1874 e a praia de Fortaleza em 1881.
# Fica longe da vila, sem nada em volta. Por isso traz o próprio chão, e o horizonte é pintado com blocos.
# Quem chama é vila/cenario.gd, que sabe fazer cada bloco.

const Materiais = preload("res://vila/materiais.gd")
const Carro = preload("res://vila/carro.gd")
const Fogueira = preload("res://vila/fogueira.gd")
const LUGAR := Vector3(-420, 0, 0)
const CORES_DOS_SOBRADOS: Array[String] = ["d8c49a", "c98f72", "8fa7a8", "e6ddc8", "b98b5a", "a9b48c", "d9b3a0"]


# Devolve falso se não conhece o objeto.
static func por(c: RefCounted, tipo: String, lugar: Vector3, ficha: Dictionary) -> bool:
	match tipo:
		"forte":
			chao(c, Color("8d8271"))
			forte(c, lugar)
		"sobrados":
			chao(c, Color("94887a"))
			sobrados(c, lugar, ficha.get("fogo", false))
		"barracas":
			chao(c, Color("b98f5f"))
			barracas(c, lugar)
		"mar":
			chao(c, Color("dcc79a"))
			mar(c, lugar)
		"canhao":
			canhao(c, lugar)
		"barricada":
			barricada(c, lugar)
		"bandeira":
			c.bloco(Vector3(0.07, 4.2, 0.07), lugar + Vector3(0, 2.1, 0), Materiais.madeira(Color("5a3f2a")))
			c.bloco(Vector3(1.3, 0.8, 0.02), lugar + Vector3(0.7, 3.7, 0), Materiais.pano(Color("e8e2d2")))
		"balanca":
			balanca(c, lugar)
		"jangada":
			var nova: Node3D = Carro.novo("jangada")
			c.palco.add_child(nova)
			nova.position = lugar
			nova.rotation.y = 0.5 if lugar.x < 0 else -0.5
			nova.process_mode = Node.PROCESS_MODE_DISABLED
		"navio":
			navio(c, lugar)
		_:
			return false
	return true


static func chao(c: RefCounted, cor: Color) -> void:
	c.bloco(Vector3(90, 0.4, 60), Vector3(0, -0.2, -6), Materiais.areia(cor), true)


static func forte(c: RefCounted, lugar: Vector3) -> void:
	var pedra := Materiais.cal(Color("a79a86"))
	var clara := Materiais.cal(Color("cfc4ae"))
	for lado: float in [-1.0, 1.0]:
		c.bloco(Vector3(13, 4.6, 1.6), lugar + Vector3(8.2 * lado, 2.3, -1), pedra)
		c.bloco(Vector3(0.5, 4.4, 0.4), lugar + Vector3(1.75 * lado, 2.2, -0.1), clara)
		c.bloco(Vector3(2.4, 6.0, 2.4), lugar + Vector3(13.5 * lado, 3.0, -0.6), clara)  # as guaritas dos cantos
	c.bloco(Vector3(4.2, 1.5, 1.7), lugar + Vector3(0, 3.95, -1), pedra)
	c.bloco(Vector3(4.4, 0.35, 0.5), lugar + Vector3(0, 3.3, -0.1), clara)
	for i in 15:  # as ameias: um dente, um vão
		c.bloco(Vector3(1.0, 0.7, 0.8), lugar + Vector3(-12.6 + 1.8 * i, 5.0, -0.8), pedra)
	for lado: float in [-1.0, 1.0]:  # o portão aberto
		var folha: MeshInstance3D = c.bloco(Vector3(1.5, 3.1, 0.12), lugar + Vector3(1.9 * lado, 1.55, 0.6), Materiais.madeira(Color("4a3322")))
		folha.rotation.y = 1.15 * lado
	c.bloco(Vector3(4, 3.3, 0.1), lugar + Vector3(0, 1.6, -2.6), Materiais.cal(Color("1e1a18")))
	c.luz(lugar + Vector3(-2.6, 2.7, 0.9), Color("ffb060"), 1.6, 8.0)
	c.luz(lugar + Vector3(2.6, 2.7, 0.9), Color("ffb060"), 1.6, 8.0)


# Uma rua de casas altas, coladas uma na outra, com sacada e telhado.
static func sobrados(c: RefCounted, lugar: Vector3, fogo: bool) -> void:
	var x := -18.0
	for i in 7:
		var largura: float = 4.6 + 0.7 * (i % 3)
		var alto: float = 6.4 + 1.3 * ((i * 2) % 3)
		var meio := lugar + Vector3(x + largura / 2, 0, -0.5 * (i % 2))
		var cor := Color(CORES_DOS_SOBRADOS[i])
		var queimado := fogo and i in [1, 3, 4]
		c.bloco(Vector3(largura - 0.06, alto, 4), meio + Vector3(0, alto / 2, -2), Materiais.cal(cor.darkened(0.65) if queimado else cor))
		if not queimado:
			c.bloco(Vector3(largura + 0.3, 0.3, 4.6), meio + Vector3(0, alto + 0.12, -2), Materiais.telha())
		for andar in 2:
			for j in 3:
				var onde := meio + Vector3((j - 1) * largura * 0.3, 1.15 if andar == 0 else 4.1, 0.02)
				var vao := StandardMaterial3D.new()
				vao.albedo_color = Color("ff9838") if queimado and andar == 1 else Color("2a211c")
				vao.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if queimado else BaseMaterial3D.SHADING_MODE_PER_PIXEL
				c.bloco(Vector3(0.95, 2.1, 0.08), onde, vao)
				if andar == 1:
					c.bloco(Vector3(1.25, 0.08, 0.5), onde + Vector3(0, -1.1, 0.2), Materiais.madeira(Color("3a2c22")))
		if queimado:
			var chama := Fogueira.new()
			chama.position = meio + Vector3(0, alto - 0.3, -0.6)
			chama.scale = Vector3.ONE * 2.4
			c.palco.add_child(chama)
			c.luz(meio + Vector3(0, 4.5, 1.6), Color("ff8a3a"), 3.0, 13.0)
		x += largura


static func barracas(c: RefCounted, lugar: Vector3) -> void:
	var madeira := Materiais.madeira(Color("6b4a30"))
	var panos := ["c9a96a", "b5533f", "e0d6bf", "6b7f94", "c08a4a"]
	for i in 5:
		var onde := lugar + Vector3(-9.0 + 4.4 * i, 0, -0.9 * (i % 2))
		for x: float in [-1.3, 1.3]:
			for z: float in [-0.8, 0.8]:
				c.bloco(Vector3(0.09, 2.2, 0.09), onde + Vector3(x, 1.1, z), madeira)
		var toldo: MeshInstance3D = c.bloco(Vector3(3.1, 0.05, 2.3), onde + Vector3(0, 2.25, 0), Materiais.pano(Color(panos[i])))
		toldo.rotation.x = 0.16
		c.bloco(Vector3(2.7, 0.08, 0.9), onde + Vector3(0, 0.8, 0.3), madeira)
		for j in 4:
			var monte := SphereMesh.new()
			monte.radius = 0.24
			monte.height = 0.34
			c.solta(monte, Materiais.pano(Color(["8a5a34", "d9b85f", "efe6cf", "7c3b2a"][(i + j) % 4])), onde + Vector3(-0.95 + 0.62 * j, 0.92, 0.35))
	# O feijão de Joaquina e a cuia, no chão.
	for j in 3:
		var saco := SphereMesh.new()
		saco.radius = 0.32
		saco.height = 0.6
		c.solta(saco, Materiais.pano(Color("b9a27a")), Vector3(-1.9 + 0.55 * j, 0.25, 1.0 + 0.12 * (j % 2)))


static func balanca(c: RefCounted, lugar: Vector3) -> void:
	var latao := Materiais.cal(Color("b08a3c"))
	c.bloco(Vector3(0.9, 0.75, 0.6), lugar + Vector3(0, 0.375, 0), Materiais.madeira(Color("6b4a30")))
	c.bloco(Vector3(0.05, 0.7, 0.05), lugar + Vector3(0, 1.1, 0), latao)
	var travessa: MeshInstance3D = c.bloco(Vector3(0.8, 0.04, 0.04), lugar + Vector3(0, 1.42, 0), latao)
	travessa.rotation.z = 0.14
	for lado: float in [-1.0, 1.0]:
		var prato := CylinderMesh.new()
		prato.top_radius = 0.16
		prato.bottom_radius = 0.1
		prato.height = 0.04
		c.solta(prato, latao, lugar + Vector3(0.38 * lado, 1.08 + 0.055 * lado, 0))
		c.bloco(Vector3(0.012, 0.3, 0.012), lugar + Vector3(0.38 * lado, 1.25 + 0.055 * lado, 0), latao)


static func canhao(c: RefCounted, lugar: Vector3) -> void:
	var ferro := Materiais.cal(Color("2c2b2c"))
	var cano := CylinderMesh.new()
	cano.top_radius = 0.14
	cano.bottom_radius = 0.2
	cano.height = 1.9
	var peca: MeshInstance3D = c.solta(cano, ferro, lugar + Vector3(0, 0.75, 0))
	peca.rotation = Vector3(0, 0, 1.45)
	for z: float in [-0.35, 0.35]:
		var roda := CylinderMesh.new()
		roda.top_radius = 0.42
		roda.bottom_radius = 0.42
		roda.height = 0.09
		var girada: MeshInstance3D = c.solta(roda, Materiais.madeira(Color("5a3f2a")), lugar + Vector3(0.2, 0.42, z))
		girada.rotation.x = PI / 2


static func barricada(c: RefCounted, lugar: Vector3) -> void:
	var madeira := Materiais.madeira(Color("6b4a30"))
	for i in 9:
		var tabua: MeshInstance3D = c.bloco(Vector3(1.7, 0.18, 0.28), lugar + Vector3(0.5 * sin(i * 2.3), 0.12 + 0.15 * i, 0.2 * cos(i * 1.7)), madeira)
		tabua.rotation = Vector3(0.1 * sin(i), 0.5 * sin(i * 1.3), 0.16 * cos(i * 2.1))
	for x: float in [-0.9, 0.9]:
		var barril := CylinderMesh.new()
		barril.top_radius = 0.3
		barril.bottom_radius = 0.3
		barril.height = 0.85
		c.solta(barril, Materiais.madeira(Color("7a5638")), lugar + Vector3(x, 0.42, 0.55))


static func mar(c: RefCounted, lugar: Vector3) -> void:
	var agua := StandardMaterial3D.new()
	agua.albedo_color = Color("2f7f8c")
	agua.roughness = 0.15
	c.bloco(Vector3(240, 0.06, 120), lugar + Vector3(0, 0.03, -60), agua)
	for i in 4:  # a espuma das ondas
		c.bloco(Vector3(90, 0.05, 0.35 + 0.12 * (i % 2)), lugar + Vector3(4 * sin(i * 2.0), 0.07, -0.4 - 3.1 * i), Materiais.cal(Color("eef2ec")))


# Parado ao largo. Jangada nenhuma vai até ele.
static func navio(c: RefCounted, lugar: Vector3) -> void:
	var casco := Materiais.madeira(Color("2b2320"))
	c.bloco(Vector3(17, 2.6, 4), lugar + Vector3(0, 1.1, 0), casco)
	c.bloco(Vector3(4, 1.4, 3.6), lugar + Vector3(-6.2, 3.0, 0), casco)
	c.bloco(Vector3(17.2, 0.22, 4.1), lugar + Vector3(0, 2.0, 0), Materiais.cal(Color("d8cdb4")))
	for i in 3:
		var x := -5.0 + 5.0 * i
		c.bloco(Vector3(0.24, 10, 0.24), lugar + Vector3(x, 7, 0), casco)
		for andar in 2:
			c.bloco(Vector3(0.12, 2.6, 4.6 - andar), lugar + Vector3(x + 0.2, 5.6 + 3.1 * andar, 0), Materiais.pano(Color("d9cfb8")))
