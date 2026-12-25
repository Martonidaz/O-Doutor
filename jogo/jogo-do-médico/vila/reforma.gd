extends Node3D
# Desenha o que o doutor comprou para a casa e para o consultório, e pinta as paredes.
# Os móveis são feitos em torno do zero, com a frente para o sul, e depois levados para o canto deles.

const Casa = preload("res://regras/casa.gd")
const Materiais = preload("res://vila/materiais.gd")

# O lugar de cada canto dentro da casa, e para onde o móvel olha, em quartos de volta.
const CANTOS := {
	"fundo": [Vector3(-2.6, 0, -3.72), 0.0], "bau": [Vector3(-3.72, 0, -0.75), 1.0], "canto": [Vector3(-3.72, 0, 2.95), 1.0],
	"porta_esquerda": [Vector3(-2.1, 0, 3.72), 2.0], "porta_direita": [Vector3(2.1, 0, 3.72), 2.0],
}
# No consultório cada peça tem o seu lugar, medido a partir da casa dele. O banco dos pacientes está em x = -1,7.
const NO_CONSULTORIO := {
	"maca": [Vector3(1.6, 0, 2.5), 0.0], "biombo": [Vector3(2.95, 0, 3.75), -1.0], "armario": [Vector3(2.95, 0, 2.45), -1.0],
	"lavatorio": [Vector3(-2.95, 0, 3.4), 1.0], "jardineira": [Vector3(-2.7, 0, 4.75), 0.0], "placa": [Vector3(0, 0, 4.62), 0.0],
}

var vila: Node3D
var mapa: Node3D
var consultorios: Array[Node3D] = []
var antes := {}  # as cores de fábrica, para quem nunca pintou
var postos: Array[Node3D] = []


func comecar(dona: Node3D) -> void:
	vila = dona
	mapa = vila.get_node("Mapa")
	# Cada cidade tem um consultório igual ao da vila, e a reforma vale para todos.
	consultorios.append(vila.get_node("Consultorio"))
	for no in mapa.get_children():
		if no.has_node("Casa") and no.has_node("Letreiro"):
			consultorios.append(no)
	arrumar()


func arrumar() -> void:
	for velho in postos:
		velho.queue_free()
	postos.clear()
	for movel: String in Partida.casa.moveis:
		var canto: String = Partida.casa.moveis[movel]
		if canto != "":
			por(movel, vila.casa, CANTOS[canto])
	for consultorio in consultorios:
		for peca: String in NO_CONSULTORIO:
			if Casa.tem(peca, Partida):
				por(peca, consultorio, NO_CONSULTORIO[peca])
	pintar()


func por(movel: String, pai: Node3D, onde: Array) -> void:
	var lugar := Node3D.new()
	lugar.name = "Movel_" + movel
	lugar.position = onde[0]
	lugar.rotation.y = onde[1] * PI / 2
	pai.add_child(lugar)
	postos.append(lugar)
	desenhar(movel, lugar)
	mapa.so_de_perto(lugar)


func pintar() -> void:
	var casa_da_rua: Node3D = vila.get_node("Casas/Casa7")
	tingir(casa_da_rua, "cor_parede", "fora")
	tingir(casa_da_rua, "cor_detalhe", "porta")
	for consultorio in consultorios:
		tingir(consultorio.get_node("Casa"), "cor_parede", "consultorio")
		tingir(consultorio.get_node("Casa"), "cor_detalhe", "detalhe")
	if Partida.casa.cores.has("dentro"):
		for parede: String in ["ParedeN", "ParedeS", "ParedeO", "ParedeL"]:
			vila.casa.get_node(parede).material_override = Materiais.cal(Color(Casa.CORES[Partida.casa.cores.dentro]))


func tingir(casa: Node3D, onde: String, parte: String) -> void:
	if Partida.casa.cores.has(parte):
		casa.set(onde, Color(Casa.CORES[Partida.casa.cores[parte]]))


# --- As formas ---------------------------------------------------------------

func bloco(lugar: Node3D, tamanho: Vector3, onde: Vector3, material: Material, solido := false) -> MeshInstance3D:
	return mapa.bloco(tamanho, onde, material, solido, lugar)


func tubo(lugar: Node3D, em_cima: float, embaixo: float, altura: float, onde: Vector3, material: Material) -> MeshInstance3D:
	return vila.comercio.tubo(lugar, em_cima, embaixo, altura, material, onde)


func bola(lugar: Node3D, raio: float, onde: Vector3, material: Material) -> MeshInstance3D:
	var forma := SphereMesh.new()
	forma.radius = raio
	forma.height = raio * 2
	forma.radial_segments = 12
	forma.rings = 6
	return vila.comercio.peca(lugar, forma, material, onde)


func brilho(cor: Color) -> StandardMaterial3D:
	var aceso := StandardMaterial3D.new()
	aceso.albedo_color = cor
	aceso.emission_enabled = true
	aceso.emission = cor
	aceso.emission_energy_multiplier = 1.6
	return aceso


func desenhar(movel: String, l: Node3D) -> void:
	var escura := Materiais.madeira(Color("5a3f2a"))
	var clara := Materiais.madeira(Color("9a7248"))
	var barro := Materiais.cal(Color("a8603a"))
	var branco := Materiais.pano(Color("efe9dc"))
	var dourado := StandardMaterial3D.new()
	dourado.albedo_color = Color("d9b04a")
	dourado.metallic = 0.6
	dourado.roughness = 0.35
	match movel:
		"piano":
			bloco(l, Vector3(1.35, 1.2, 0.36), Vector3(0, 0.6, -0.1), Materiais.madeira(Color("3a1f16")), true)
			bloco(l, Vector3(1.42, 0.05, 0.42), Vector3(0, 1.22, -0.1), escura)
			bloco(l, Vector3(1.35, 0.1, 0.3), Vector3(0, 0.7, 0.2), Materiais.madeira(Color("3a1f16")))
			bloco(l, Vector3(1.2, 0.02, 0.2), Vector3(0, 0.76, 0.22), branco)
			for i in 15:
				if i % 7 in [0, 1, 3, 4, 5]:  # as pretas vêm em grupos de duas e de três
					bloco(l, Vector3(0.035, 0.03, 0.12), Vector3(-0.54 + 0.077 * i, 0.78, 0.18), Materiais.cal(Color("18161a")))
			for lado: float in [-1.0, 1.0]:
				bloco(l, Vector3(0.08, 0.68, 0.08), Vector3(0.6 * lado, 0.34, 0.28), escura)
				tubo(l, 0.02, 0.02, 0.16, Vector3(0.45 * lado, 1.33, -0.1), branco)
				bola(l, 0.022, Vector3(0.45 * lado, 1.43, -0.1), brilho(Color("ffc860")))
			bloco(l, Vector3(0.42, 0.3, 0.02), Vector3(0, 0.98, 0.1), Materiais.pano(Color("efe6cf"))).rotation.x = -0.2
		"poltrona":
			var couro := Materiais.pano(Color("6b2f24"))
			bloco(l, Vector3(0.85, 0.4, 0.75), Vector3(0, 0.3, 0.05), couro, true)
			bloco(l, Vector3(0.85, 0.75, 0.18), Vector3(0, 0.8, -0.28), couro).rotation.x = -0.12
			for lado: float in [-1.0, 1.0]:
				bloco(l, Vector3(0.16, 0.6, 0.75), Vector3(0.46 * lado, 0.4, 0.05), couro)
				bloco(l, Vector3(0.18, 0.05, 0.6), Vector3(0.46 * lado, 0.72, 0.08), escura)
			bloco(l, Vector3(0.5, 0.12, 0.5), Vector3(0, 0.55, 0.08), Materiais.pano(Color("c9a24a")))
		"comoda":
			bloco(l, Vector3(1.2, 0.95, 0.5), Vector3(0, 0.48, 0), clara, true)
			for i in 3:
				bloco(l, Vector3(1.06, 0.24, 0.02), Vector3(0, 0.2 + 0.29 * i, 0.255), escura)
				for lado: float in [-1.0, 1.0]:
					bola(l, 0.03, Vector3(0.3 * lado, 0.2 + 0.29 * i, 0.28), dourado)
			bloco(l, Vector3(0.7, 0.95, 0.05), Vector3(0, 1.5, -0.18), escura)
			var vidro := StandardMaterial3D.new()
			vidro.albedo_color = Color("b8ccd4")
			vidro.metallic = 0.7
			vidro.roughness = 0.12
			bloco(l, Vector3(0.58, 0.82, 0.02), Vector3(0, 1.5, -0.145), vidro)
		"estante":
			bloco(l, Vector3(1.3, 2.1, 0.06), Vector3(0, 1.05, -0.2), escura, true)
			for lado: float in [-1.0, 1.0]:
				bloco(l, Vector3(0.06, 2.1, 0.4), Vector3(0.64 * lado, 1.05, 0), escura)
			for andar in 5:
				bloco(l, Vector3(1.3, 0.05, 0.4), Vector3(0, 0.05 + 0.5 * andar, 0), escura)
				if andar == 4:
					break
				for i in 9 - andar % 2:
					var altura := 0.3 + 0.08 * sin(i * 2.3 + andar)
					bloco(l, Vector3(0.085, altura, 0.24), Vector3(-0.54 + 0.115 * i, 0.08 + 0.5 * andar + altura / 2, 0),
						Materiais.pano(Color(["7a2a26", "2f4f6a", "3f5a3a", "b08a3a", "4a3050"][(i + andar * 2) % 5])))
		"oratorio":
			bloco(l, Vector3(0.7, 0.8, 0.42), Vector3(0, 0.4, 0), escura, true)
			bloco(l, Vector3(0.56, 0.75, 0.04), Vector3(0, 1.2, -0.14), Materiais.cal(Color("2f5f8f")))
			for lado: float in [-1.0, 1.0]:
				bloco(l, Vector3(0.28, 0.75, 0.03), Vector3(0.36 * lado, 1.2, 0.0), clara).rotation.y = -0.9 * lado
			tubo(l, 0.05, 0.11, 0.34, Vector3(0, 0.98, 0), Materiais.pano(Color("7a5a8a")))
			bola(l, 0.055, Vector3(0, 1.2, 0), Materiais.pele(Color("8d5b3c")))
			for lado: float in [-1.0, 1.0]:
				tubo(l, 0.025, 0.025, 0.14, Vector3(0.2 * lado, 0.87, 0.1), branco)
				bola(l, 0.022, Vector3(0.2 * lado, 0.965, 0.1), brilho(Color("ffc860")))
		"filtro":
			bloco(l, Vector3(0.6, 0.7, 0.45), Vector3(0, 0.35, 0), clara, true)
			tubo(l, 0.2, 0.18, 0.42, Vector3(0, 0.91, 0), barro)
			tubo(l, 0.19, 0.2, 0.34, Vector3(0, 1.3, 0), barro)
			bola(l, 0.05, Vector3(0, 1.5, 0), barro)
			tubo(l, 0.02, 0.02, 0.1, Vector3(0, 0.8, 0.22), dourado).rotation.x = PI / 2
			tubo(l, 0.045, 0.035, 0.1, Vector3(0.2, 0.75, 0.1), Materiais.cal(Color("8a9aa0")))
		"vaso":
			tubo(l, 0.26, 0.18, 0.4, Vector3(0, 0.2, 0), barro)
			var verde := Materiais.pano(Color("4f7a45"))
			tubo(l, 0.09, 0.1, 1.0, Vector3(0, 0.85, 0), verde)
			for lado: float in [-1.0, 1.0]:
				tubo(l, 0.06, 0.06, 0.24, Vector3(0.16 * lado, 0.85 + 0.14 * lado, 0), verde).rotation.z = PI / 2
				tubo(l, 0.06, 0.06, 0.4, Vector3(0.27 * lado, 1.03 + 0.14 * lado, 0), verde)
			bola(l, 0.07, Vector3(0, 1.38, 0), Materiais.pano(Color("f0e6ee")))
		"maca":
			bloco(l, Vector3(1.75, 0.1, 0.62), Vector3(0, 0.72, 0), Materiais.madeira(Color("7a5638")), true)
			bloco(l, Vector3(1.7, 0.1, 0.58), Vector3(0, 0.8, 0), branco)
			bloco(l, Vector3(0.36, 0.12, 0.44), Vector3(-0.62, 0.9, 0), Materiais.pano(Color("d8e2e4"))).rotation.z = 0.2
			for x: float in [-0.75, 0.75]:
				for z: float in [-0.24, 0.24]:
					bloco(l, Vector3(0.06, 0.7, 0.06), Vector3(x, 0.35, z), escura)
		"biombo":
			for i in 3:
				var dobra := Node3D.new()
				dobra.position = Vector3(-0.6 + 0.6 * i, 0, 0.0)
				dobra.rotation.y = 0.45 * (1.0 if i % 2 else -1.0)
				l.add_child(dobra)
				bloco(dobra, Vector3(0.6, 1.55, 0.02), Vector3(0, 0.95, 0), Materiais.pano(Color("c9d8d2")))
				for lado: float in [-1.0, 1.0]:
					bloco(dobra, Vector3(0.04, 1.75, 0.04), Vector3(0.3 * lado, 0.88, 0), escura)
		"armario":
			bloco(l, Vector3(0.9, 1.9, 0.4), Vector3(0, 0.95, 0), Materiais.madeira(Color("d8d2c0")), true)
			for andar in 4:
				bloco(l, Vector3(0.78, 0.36, 0.02), Vector3(0, 0.32 + 0.42 * andar, 0.2), Materiais.cal(Color("4a5a5a")))
				for i in 5:
					tubo(l, 0.04, 0.05, 0.22, Vector3(-0.3 + 0.15 * i, 0.26 + 0.42 * andar, 0.235), Materiais.cal(Color(["6d7f4a", "8a4a2c", "a88a4a", "5a7a8a"][(i + andar) % 4])))
		"lavatorio":
			bloco(l, Vector3(0.62, 0.05, 0.5), Vector3(0, 0.8, 0), clara, true)
			for x: float in [-0.26, 0.26]:
				for z: float in [-0.2, 0.2]:
					bloco(l, Vector3(0.05, 0.8, 0.05), Vector3(x, 0.4, z), clara)
			tubo(l, 0.24, 0.12, 0.14, Vector3(0, 0.89, 0), Materiais.cal(Color("f0efe8")))
			tubo(l, 0.07, 0.12, 0.3, Vector3(0, 0.4, 0), Materiais.cal(Color("f0efe8")))
			bloco(l, Vector3(0.3, 0.42, 0.02), Vector3(0, 0.6, 0.26), branco)
		"jardineira":
			bloco(l, Vector3(1.3, 0.32, 0.36), Vector3(0, 0.16, 0), barro, true)
			for i in 9:
				var x := -0.54 + 0.135 * i
				tubo(l, 0.01, 0.015, 0.26, Vector3(x, 0.42, 0.07 * sin(i * 2.0)), Materiais.pano(Color("4f7a45")))
				bola(l, 0.07, Vector3(x, 0.56 + 0.04 * sin(i * 1.7), 0.07 * sin(i * 2.0)), Materiais.pano(Color(["d0486a", "e3b23c", "e8e0f0"][i % 3])))
		"placa":
			# Uma moldura dourada em volta da placa que já existe.
			for y: float in [2.7, 3.26]:
				bloco(l, Vector3(3.5, 0.07, 0.05), Vector3(0, y, 0), dourado)
			for lado: float in [-1.0, 1.0]:
				bloco(l, Vector3(0.07, 0.62, 0.05), Vector3(1.72 * lado, 2.98, 0), dourado)
				bola(l, 0.1, Vector3(1.72 * lado, 3.34, 0), dourado)
				bloco(l, Vector3(0.09, 0.3, 0.05), Vector3(1.45 * lado, 2.98, 0), Materiais.cal(Color("b5382c")))
				bloco(l, Vector3(0.3, 0.09, 0.05), Vector3(1.45 * lado, 2.98, 0.001), Materiais.cal(Color("b5382c")))
