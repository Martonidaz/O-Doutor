extends RefCounted
# Os objetos das cenas que se passam entre quatro paredes, ou numa capela.
# Um cenário de teatro: a sala tem fundo, lados e teto. A frente é aberta, para a câmera.

const Materiais = preload("res://vila/materiais.gd")
const Memoria = preload("res://vila/memoria.gd")

var mapa: Node3D  # sabe fazer blocos
var palco: Node3D


func _init(dono_dos_blocos: Node3D, onde: Node3D) -> void:
	mapa = dono_dos_blocos
	palco = onde


func bloco(tamanho: Vector3, lugar: Vector3, material: Material, solido := false) -> MeshInstance3D:
	return mapa.bloco(tamanho, lugar, material, solido, palco)


# Devolve falso se não conhece o objeto.
func por(tipo: String, lugar: Vector3, ficha: Dictionary) -> bool:
	var escura := Materiais.madeira(Color("5a3f2a"))
	match tipo:
		"sala":
			sala(Color(ficha.get("cor", "e8dfc8")), Color(ficha.get("ceu", "26324f")))
		"mesa":
			var largura: float = ficha.get("largura", 1.6)
			bloco(Vector3(largura, 0.07, 0.8), lugar + Vector3(0, 0.78, 0), escura)
			for x: float in [-1.0, 1.0]:
				for z: float in [-0.32, 0.32]:
					bloco(Vector3(0.08, 0.76, 0.08), lugar + Vector3(x * (largura / 2 - 0.1), 0.38, z), escura)
		"cadeira":
			bloco(Vector3(0.55, 0.07, 0.5), lugar + Vector3(0, 0.5, 0), escura)
			bloco(Vector3(0.55, 1.0, 0.07), lugar + Vector3(0, 1.0, -0.24), escura)
			for x: float in [-0.23, 0.23]:
				for z: float in [-0.2, 0.2]:
					bloco(Vector3(0.06, 0.5, 0.06), lugar + Vector3(x, 0.25, z), escura)
		"papeis":
			for i in 9:
				var folha := bloco(Vector3(0.24, 0.008, 0.32), lugar + Vector3(0.01 * sin(i * 3.0), 0.83 + 0.01 * i, 0), Materiais.cal(Color("efe6cf")))
				folha.rotation.y = 0.12 * sin(i * 2.0)
		"mapa_da_vila":
			mapa_da_vila(lugar)
		"mala":
			bloco(Vector3(0.5, 0.3, 0.22), lugar + Vector3(0, 0.15, 0), Materiais.madeira(Color("4a2c1a")))
			bloco(Vector3(0.18, 0.05, 0.05), lugar + Vector3(0, 0.34, 0), Materiais.madeira(Color("8a5a34")))
		"prateleira":
			for y: float in [1.25, 1.75]:
				bloco(Vector3(1.6, 0.05, 0.28), lugar + Vector3(0, y, 0), escura)
				for i in 5:
					var vidro := CylinderMesh.new()
					vidro.top_radius = 0.045
					vidro.bottom_radius = 0.055
					vidro.height = 0.22
					solta(vidro, Materiais.cal(Color(["6d7f4a", "8a4a2c", "a88a4a"][i % 3])), lugar + Vector3(-0.6 + 0.3 * i, y + 0.14, 0))
		"lampiao":
			var vidro := CylinderMesh.new()
			vidro.top_radius = 0.05
			vidro.bottom_radius = 0.07
			vidro.height = 0.2
			var aceso := StandardMaterial3D.new()
			aceso.albedo_color = Color("ffd890")
			aceso.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			solta(vidro, aceso, lugar + Vector3(0, 0.1, 0))
			luz(lugar + Vector3(0, 0.55, 0.25), Color("ffbf78"), ficha.get("forca", 1.5), 7.0)
		"mula":
			var mula: Node3D = preload("res://vila/cavalo.gd").new()
			mula.cor = Color("7d6e60")
			palco.add_child(mula)
			mula.position = lugar
			mula.scale = Vector3.ONE * 0.86
			mula.rotation.y = PI / 2
		"capela":
			capela(lugar)
		"caixote":  # aberto, com a palha aparecendo
			bloco(Vector3(0.5, 0.26, 0.34), lugar + Vector3(0, 0.13, 0), escura)
			bloco(Vector3(0.44, 0.04, 0.28), lugar + Vector3(0, 0.27, 0), Materiais.pano(Color("d9b85f")))
		"potes":
			for i in 5:
				var barro := SphereMesh.new()
				barro.radius = 0.17
				barro.height = 0.36
				solta(barro, Materiais.cal(Color("a8603a")), lugar + Vector3(0.38 * i, 0.17, 0.12 * sin(i * 2.0)))
		_:
			return Memoria.por(self, tipo, lugar, ficha)  # as lembranças têm o próprio cenário
	return true


func solta(malha: Mesh, material: Material, lugar: Vector3) -> MeshInstance3D:
	var nova := MeshInstance3D.new()
	nova.mesh = malha
	nova.material_override = material
	nova.position = lugar
	palco.add_child(nova)
	return nova


func luz(lugar: Vector3, cor: Color, forca: float, alcance: float) -> void:
	var nova := OmniLight3D.new()
	nova.light_color = cor
	nova.light_energy = forca
	nova.omni_range = alcance
	nova.position = lugar
	palco.add_child(nova)


func sala(cor: Color, ceu: Color) -> void:
	var cal := Materiais.cal(cor)
	var viga := Materiais.madeira(Color("4a3322"))
	bloco(Vector3(8.4, 0.2, 9.0), Vector3(0, -0.1, 0.8), Materiais.madeira(Color("7a5638")), true)
	bloco(Vector3(8.4, 3.4, 0.2), Vector3(0, 1.7, -3.0), cal)
	for lado: float in [-1.0, 1.0]:
		bloco(Vector3(0.2, 3.4, 9.0), Vector3(4.1 * lado, 1.7, 0.8), cal)
	bloco(Vector3(8.4, 0.12, 9.0), Vector3(0, 3.4, 0.8), viga)
	for z: float in [-2.0, -0.4, 1.2]:
		bloco(Vector3(8.2, 0.16, 0.16), Vector3(0, 3.24, z), viga)
	# A janela é um pedaço de céu na parede: noite, manhã ou chuva.
	var noite := StandardMaterial3D.new()
	noite.albedo_color = ceu
	noite.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bloco(Vector3(0.9, 0.9, 0.04), Vector3(-2.2, 1.75, -2.89), noite)
	for x: float in [-2.68, -2.2, -1.72]:
		bloco(Vector3(0.07, 1.04, 0.07), Vector3(x, 1.75, -2.86), viga)


# O desenho de Inácia: a vila vista de cima. Risco vermelho é dor de barriga.
func mapa_da_vila(lugar: Vector3) -> void:
	bloco(Vector3(1.5, 0.95, 0.02), lugar, Materiais.cal(Color("efe0bc")))
	var telhado := Materiais.cal(Color("6a5a48"))
	var carvao := Materiais.cal(Color("b0382c"))
	for coluna in 6:
		for fila in 2:
			var casa := Vector3(-0.6 + 0.24 * coluna, 0.25 - 0.5 * fila, 0.02)
			bloco(Vector3(0.12, 0.1, 0.01), lugar + casa, telhado)
			# Do lado direito fica quem compra do barril. Lá está quase todo mundo doente.
			if coluna >= 3 or coluna == 1 and fila == 0:
				var risco := bloco(Vector3(0.2, 0.025, 0.01), lugar + casa + Vector3(0, 0, 0.012), carvao)
				risco.rotation.z = 0.7
	bloco(Vector3(1.4, 0.03, 0.01), lugar + Vector3(0, 0, 0.02), Materiais.cal(Color("c79a63")))


func capela(lugar: Vector3) -> void:
	var cal := Materiais.cal(Color("f0eadb"))
	bloco(Vector3(4.6, 3.0, 0.2), lugar + Vector3(0, 1.5, -0.6), cal)
	for lado: float in [-1.0, 1.0]:
		bloco(Vector3(0.2, 3.0, 2.0), lugar + Vector3(2.3 * lado, 1.5, 0.3), cal)
		var agua := bloco(Vector3(2.9, 0.12, 2.6), lugar + Vector3(1.22 * lado, 3.42, 0.3), Materiais.telha())
		agua.rotation.z = -0.36 * lado
		# Muletas de quem saiu andando, ou disse que saiu.
		for i in 2:
			var pau := bloco(Vector3(0.05, 1.3, 0.05), lugar + Vector3((1.35 + 0.35 * i) * lado, 1.5, -0.44), Materiais.madeira(Color("8a643f")))
			pau.rotation.z = 0.12 * lado
			bloco(Vector3(0.3, 0.05, 0.06), pau.position + Vector3(-0.08 * lado, 0.66, 0), Materiais.madeira(Color("8a643f")))
	var frente := PrismMesh.new()
	frente.size = Vector3(4.6, 0.85, 0.2)
	solta(frente, cal, lugar + Vector3(0, 3.42, -0.6))
	retrato(lugar + Vector3(0, 1.75, -0.47))
	bloco(Vector3(1.5, 0.75, 0.5), lugar + Vector3(0, 0.37, -0.2), cal)
	var cera := Materiais.cal(Color("f4ecd0"))
	var chama := StandardMaterial3D.new()
	chama.albedo_color = Color("ffc860")
	chama.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in 7:
		var alto := 0.16 + 0.05 * absf(sin(i * 2.3))
		var pe := lugar + Vector3(-0.6 + 0.2 * i, 0.75, -0.1 + 0.08 * sin(i * 1.7))
		bloco(Vector3(0.05, alto, 0.05), pe + Vector3(0, alto / 2, 0), cera)
		var fogo := SphereMesh.new()
		fogo.radius = 0.025
		fogo.height = 0.09
		solta(fogo, chama, pe + Vector3(0, alto + 0.04, 0))
	luz(lugar + Vector3(0, 1.4, 0.4), Color("ffb060"), 1.6, 5.0)


# Bento a carvão: chapéu, rosto e paletó. O artista nunca o viu de perto.
func retrato(lugar: Vector3) -> void:
	var carvao := Materiais.cal(Color("2a2624"))
	bloco(Vector3(0.95, 1.2, 0.05), lugar, Materiais.madeira(Color("a8743c")))
	bloco(Vector3(0.82, 1.07, 0.03), lugar + Vector3(0, 0, 0.02), Materiais.cal(Color("e6d9b8")))
	bloco(Vector3(0.56, 0.38, 0.02), lugar + Vector3(0, -0.33, 0.04), carvao)
	bloco(Vector3(0.24, 0.3, 0.02), lugar + Vector3(0, 0.02, 0.04), Materiais.cal(Color("b08a68")))
	bloco(Vector3(0.52, 0.05, 0.02), lugar + Vector3(0, 0.19, 0.05), carvao)
	bloco(Vector3(0.28, 0.2, 0.02), lugar + Vector3(0, 0.29, 0.05), carvao)
