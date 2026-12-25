extends Node3D
# A sala de um morador. É montada quando o médico entra e apagada quando ele sai:
# cinquenta casas prontas pesariam no celular, e só uma aparece por vez.

const Materiais = preload("res://vila/materiais.gd")
const Cenario = preload("res://vila/cenario.gd")
const Cavalo = preload("res://vila/cavalo.gd")
const Porta = preload("res://vila/porta.gd")
const Tempo = preload("res://regras/tempo.gd")

const LADO := 4.1  # metros do meio da sala até cada parede
const DONO := Vector3(-1.7, 0, -0.3)  # à esquerda da porta, para o médico não tapar
const JUNTO := Vector3(-2.9, 0, 0.5)
# Onde fica o que cada pessoa tem de seu, encostado nas paredes.
const CANTOS: Array[Vector3] = [Vector3(3.55, 0, 0.9), Vector3(-3.55, 0, -0.9), Vector3(-1.5, 0, -3.6)]

var cenario: RefCounted
var mapa: Node3D
var porta := Porta.new()
var entrada := marco("Entrada", Vector3(0, 0, 2.5))
var saida := marco("Saida", Vector3(0, 0, 3.6))
var mesa := marco("Mesa", Vector3(0.9, 0, -1.0))
var objeto := marco("Objeto", Vector3(2.6, 0, 2.2))


func marco(nome: String, lugar: Vector3) -> Marker3D:
	var novo := Marker3D.new()
	novo.name = nome
	novo.position = lugar
	add_child(novo)
	return novo


func montar(dono_dos_blocos: Node3D, parede: Color, detalhe: Color, enfeites: Array, hora: float) -> void:
	mapa = dono_dos_blocos
	cenario = Cenario.new(mapa, self)
	paredes(Materiais.cal(parede), Materiais.madeira(Color("4a3322")))
	janela(Tempo.ceu(hora).horizonte)
	porta.mesh = BoxMesh.new()
	porta.mesh.size = Vector3(1.1, 2.2, 0.08)
	porta.material_override = Materiais.madeira(detalhe)
	porta.position = Vector3(0, 1.1, LADO - 0.13)
	porta.sentido = -1.0
	add_child(porta)
	moveis(detalhe)
	for i in mini(enfeites.size(), CANTOS.size()):
		enfeitar(enfeites[i], CANTOS[i])
	var noite := Tempo.de_noite(hora)
	cenario.por("lampiao", Vector3(1.4, 0.82, -2.0), {"forca": 0.0})
	# De dia a luz vem da janela e da porta; de noite, só do lampião, que alcança menos.
	cenario.luz(Vector3(0, 2.6, -0.4), Color("ffb870") if noite else Color("ffe2b8"), 1.25 if noite else 1.8, 7.5 if noite else 9.5)


func bloco(tamanho: Vector3, lugar: Vector3, material: Material, solido := false) -> MeshInstance3D:
	return mapa.bloco(tamanho, lugar, material, solido, self)


func paredes(cal: Material, viga: Material) -> void:
	var largo := LADO * 2 + 0.2
	bloco(Vector3(largo, 0.4, largo), Vector3(0, -0.2, 0), Materiais.cal(Color("8f5f42")), true)
	bloco(Vector3(largo, 0.2, largo), Vector3(0, 3.5, 0), viga, true)
	for lado: float in [-1.0, 1.0]:
		bloco(Vector3(largo, 3.4, 0.2), Vector3(0, 1.7, LADO * lado), cal, true)
		bloco(Vector3(0.2, 3.4, largo), Vector3(LADO * lado, 1.7, 0), cal, true)
	for z: float in [-2.6, 0.0, 2.6]:
		bloco(Vector3(LADO * 2, 0.18, 0.18), Vector3(0, 3.3, z), viga)


# Um pedaço do céu desta hora, com a moldura em volta.
func janela(ceu: Color) -> void:
	var vidro := StandardMaterial3D.new()
	vidro.albedo_color = ceu
	vidro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var viga := Materiais.madeira(Color("4a3322"))
	bloco(Vector3(0.04, 1.0, 1.0), Vector3(-LADO + 0.12, 1.8, 1.4), vidro)
	for z: float in [0.86, 1.4, 1.94]:
		bloco(Vector3(0.08, 1.14, 0.08), Vector3(-LADO + 0.15, 1.8, z), viga)


func moveis(cor: Color) -> void:
	var madeira := Materiais.madeira(Color("6d4a2e"))
	cenario.por("mesa", Vector3(0.9, 0, -2.0), {})
	mapa.parede(Vector3(1.6, 0.9, 0.8), Vector3(0.9, 0.45, -2.0), self)
	for x: float in [-0.35, 2.15]:
		cenario.por("cadeira", Vector3(x, 0, -2.0), {})
	for x: float in [0.65, 1.0]:
		var xicara := CylinderMesh.new()
		xicara.top_radius = 0.045
		xicara.bottom_radius = 0.03
		xicara.height = 0.07
		cenario.solta(xicara, Materiais.cal(Color("ece6d8")), Vector3(x, 0.85, -1.85))
	# O fogão a lenha, com a brasa acesa e a chaleira do café.
	bloco(Vector3(1.3, 0.8, 0.8), Vector3(-3.3, 0.4, -3.5), Materiais.cal(Color("a8603a")), true)
	var brasa := StandardMaterial3D.new()
	brasa.albedo_color = Color("ff8a3c")
	brasa.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bloco(Vector3(0.45, 0.22, 0.03), Vector3(-3.3, 0.35, -3.09), brasa)
	var chaleira := CylinderMesh.new()
	chaleira.top_radius = 0.1
	chaleira.bottom_radius = 0.16
	chaleira.height = 0.24
	cenario.solta(chaleira, Materiais.cal(Color("3c3a3c")), Vector3(-3.5, 0.92, -3.5))
	# A cama, com a colcha da cor da porta.
	bloco(Vector3(1.2, 0.4, 2.1), Vector3(3.3, 0.22, -2.7), madeira, true)
	bloco(Vector3(1.1, 0.12, 1.5), Vector3(3.3, 0.47, -2.4), Materiais.pano(cor.lightened(0.25)))
	bloco(Vector3(0.8, 0.14, 0.36), Vector3(3.3, 0.49, -3.45), Materiais.pano(Color("ebe5d6")))
	bloco(Vector3(1.9, 0.02, 1.2), Vector3(0, 0.01, 1.3), Materiais.pano(cor))


func enfeitar(tipo: String, lugar: Vector3) -> void:
	var madeira := Materiais.madeira(Color("6d4a2e"))
	var ferro := Materiais.cal(Color("4a4a4e"))
	match tipo:
		"ervas":
			bloco(Vector3(0.05, 0.05, 1.3) if absf(lugar.x) > 2 else Vector3(1.3, 0.05, 0.05), lugar + Vector3(0, 2.3, 0), madeira)
			for i in 5:
				var passo := -0.5 + 0.25 * i
				var ramo := bloco(Vector3(0.14, 0.4, 0.14), lugar + (Vector3(0, 2.05, passo) if absf(lugar.x) > 2 else Vector3(passo, 2.05, 0)), Materiais.planta(Color(["6d8a4a", "8a8a4a", "55753f"][i % 3])))
				ramo.rotation.y = i * 0.7
		"santo":
			bloco(Vector3(0.5, 0.9, 0.5), lugar + Vector3(0, 0.45, 0), madeira, true)
			bloco(Vector3(0.14, 0.4, 0.12), lugar + Vector3(0, 1.1, 0), Materiais.pano(Color("4f6b9a")))
			var rosto := SphereMesh.new()
			rosto.radius = 0.06
			rosto.height = 0.13
			cenario.solta(rosto, Materiais.pele(Color("a9744f")), lugar + Vector3(0, 1.36, 0))
			for x: float in [-0.17, 0.17]:
				bloco(Vector3(0.04, 0.16, 0.04), lugar + Vector3(x, 0.98, 0.1), Materiais.cal(Color("f4ecd0")))
		"garrafas":
			for i in 7:
				var vidro := CylinderMesh.new()
				vidro.top_radius = 0.03
				vidro.bottom_radius = 0.07
				vidro.height = 0.32
				cenario.solta(vidro, Materiais.cal(Color(["6d7f4a", "8a4a2c", "a88a4a"][i % 3])), lugar + Vector3(0.12 * sin(i * 2.1), 0.76, -0.45 + 0.15 * i))
			bloco(Vector3(0.45, 0.6, 1.2), lugar + Vector3(0, 0.3, 0), madeira, true)
		"livros":
			bloco(Vector3(0.4, 1.7, 1.2), lugar + Vector3(0, 0.85, 0), madeira, true)
			var dentro := -signf(lugar.x) if absf(lugar.x) > 2 else 0.0
			for i in 12:
				bloco(Vector3(0.1, 0.3, 0.09), lugar + Vector3(0.18 * dentro, 0.62 + 0.62 * floorf(i / 6.0), -0.42 + 0.17 * (i % 6)), Materiais.pano(Color(["8a3f33", "3f5f7a", "5d7664", "b58a3a"][i % 4])))
		"panos":
			for i in 3:
				bloco(Vector3(0.6 - 0.08 * i, 0.16, 0.7 - 0.08 * i), lugar + Vector3(0, 0.62 + 0.16 * i, 0), Materiais.pano(Color(["b5533f", "e0d6c0", "6b7f94"][i])))
			bloco(Vector3(0.7, 0.54, 0.9), lugar + Vector3(0, 0.27, 0), madeira, true)
		"ferro":
			bloco(Vector3(0.45, 0.55, 0.45), lugar + Vector3(0, 0.27, 0), madeira, true)
			bloco(Vector3(0.28, 0.2, 0.6), lugar + Vector3(0, 0.65, 0), ferro)
			bloco(Vector3(0.05, 1.1, 0.05), lugar + Vector3(0, 0.75, 0.65), madeira).rotation.x = 0.25
		"rabeca":
			bloco(Vector3(0.5, 0.5, 0.5), lugar + Vector3(0, 0.25, 0), madeira, true)
			var caixa := bloco(Vector3(0.24, 0.42, 0.09), lugar + Vector3(0, 0.72, 0), Materiais.madeira(Color("a8642c")))
			caixa.rotation.z = 0.15
			bloco(Vector3(0.05, 0.4, 0.05), lugar + Vector3(-0.06, 1.1, 0), Materiais.madeira(Color("3a2a1e"))).rotation.z = 0.15
		"caixotes":
			bloco(Vector3(0.7, 0.6, 0.7), lugar + Vector3(0, 0.3, 0), madeira, true)
			bloco(Vector3(0.5, 0.45, 0.5), lugar + Vector3(0.03, 0.82, 0.06), Materiais.madeira(Color("a8743c"))).rotation.y = 0.3
		"sela":
			bloco(Vector3(0.12, 0.8, 1.0), lugar + Vector3(0, 0.4, 0), madeira, true)
			bloco(Vector3(0.5, 0.14, 0.66), lugar + Vector3(0, 0.86, 0), Materiais.pano(Color("6a3f22")))
			for z: float in [-0.3, 0.3]:
				bloco(Vector3(0.4, 0.2, 0.08), lugar + Vector3(0, 0.98, z), Materiais.pano(Color("4a2a16")))
		"retrato":
			var de_frente := absf(lugar.x) < 2
			bloco(Vector3(0.7, 0.9, 0.05) if de_frente else Vector3(0.05, 0.9, 0.7), lugar * 1.11 + Vector3(0, 1.8, 0) if not de_frente else lugar + Vector3(0, 1.8, -0.35), Materiais.madeira(Color("b58a3a")))
			bloco(Vector3(0.54, 0.74, 0.07) if de_frente else Vector3(0.07, 0.74, 0.54), lugar * 1.11 + Vector3(0, 1.8, 0) if not de_frente else lugar + Vector3(0, 1.8, -0.35), Materiais.cal(Color("3a332c")))
		"papeis":
			bloco(Vector3(0.8, 0.8, 0.6), lugar + Vector3(0, 0.4, 0), madeira, true)
			cenario.por("papeis", lugar, {})
		"berco":
			bloco(Vector3(0.55, 0.3, 0.9), lugar + Vector3(0, 0.45, 0), madeira, true)
			bloco(Vector3(0.45, 0.06, 0.8), lugar + Vector3(0, 0.62, 0), Materiais.pano(Color("dfe6e8")))
		"potes":
			cenario.por("potes", lugar + Vector3(-1.5 if lugar.x > 0 else 0.0, 0, 0), {})
		"trouxas":
			for i in 3:
				var pano := SphereMesh.new()
				pano.radius = 0.28
				pano.height = 0.44
				cenario.solta(pano, Materiais.pano(Color(["b9a27a", "8a6a5a", "7d8a72"][i])), lugar + Vector3(0, 0.2, -0.6 + 0.55 * i))


# O que chama a atenção de quem está sozinho na sala dos outros.
func mostrar_objeto(tipo: String) -> void:
	var madeira := Materiais.madeira(Color("6d4a2e"))
	var lugar := Vector3(3.4, 0, 2.6)
	bloco(Vector3(0.7, 0.7, 0.7), lugar + Vector3(0, 0.35, 0), madeira, true)
	match tipo:
		"pote":
			var barro := SphereMesh.new()
			barro.radius = 0.19
			barro.height = 0.4
			cenario.solta(barro, Materiais.cal(Color("a8603a")), lugar + Vector3(0, 0.88, 0))
		"carta":
			bloco(Vector3(0.3, 0.012, 0.22), lugar + Vector3(0, 0.71, 0), Materiais.cal(Color("efe6cf"))).rotation.y = 0.4
		"tonico":
			var vidro := CylinderMesh.new()
			vidro.top_radius = 0.035
			vidro.bottom_radius = 0.075
			vidro.height = 0.34
			cenario.solta(vidro, Materiais.cal(Color("8a4a2c")), lugar + Vector3(0, 0.87, 0))
		"santo":
			bloco(Vector3(0.15, 0.42, 0.13), lugar + Vector3(0, 0.91, 0), Materiais.madeira(Color("a8743c")))


# Um berço de balanço, com o pano por cima.
func por_berco() -> void:
	if has_node("Berco"):
		return
	var berco := Node3D.new()
	berco.name = "Berco"
	berco.position = Vector3(2.9, 0, -0.6)
	add_child(berco)
	var madeira := Materiais.madeira(Color("7a5230"))
	mapa.bloco(Vector3(0.6, 0.06, 1.0), Vector3(0, 0.35, 0), madeira, false, berco)
	for lado: float in [-1.0, 1.0]:
		mapa.bloco(Vector3(0.05, 0.36, 1.0), Vector3(0.3 * lado, 0.5, 0), madeira, false, berco)
		mapa.bloco(Vector3(0.6, 0.5, 0.05), Vector3(0, 0.45, 0.5 * lado), madeira, false, berco)
		mapa.bloco(Vector3(0.7, 0.35, 0.05), Vector3(0, 0.17, 0.4 * lado), madeira, false, berco)
	mapa.bloco(Vector3(0.5, 0.14, 0.7), Vector3(0, 0.47, 0.1), Materiais.pano(Color("e8dcc0")), false, berco)


func por_bode() -> void:
	var bode := Cavalo.bode(Color("d8cfc0"))
	add_child(bode)
	bode.position = Vector3(0.9, 0.82, -2.0)
	bode.rotation.y = 0.4
	bode.scale *= 0.8
