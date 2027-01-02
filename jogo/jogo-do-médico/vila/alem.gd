extends Node3D
# O que há para lá de Serra Dourada: o rio, as casas de fé, Fortaleza e o mar.
# O que se repete muito (portas, janelas, postes, barracas) é um desenho só, feito muitas vezes.

const Cidades = preload("res://regras/cidades.gd")
const Lugares = preload("res://regras/lugares.gd")
const Materiais = preload("res://vila/materiais.gd")
const Tempo = preload("res://regras/tempo.gd")
const PRAIA := 592.0
const MAR := 612.0  # onde a água começa
const PIER := Rect2(-15.5, 600, 3.0, 34)  # x, z, largura e comprimento
const PONTE := 3.0  # metros do meio da estrada até a beira da ponte
const FACHADAS: Array[String] = ["8fb4c4", "e3c069", "e9d9b0", "c98f7a", "a8bf9a", "efe6d2", "d8b0a0"]
const ESPUMAS := 3

var mapa: Node3D
var centro: Vector3 = Cidades.LISTA[4].centro
var rio: MeshInstance3D
var cheio := 0.0  # de 0 (seca) a 1: quanta água o rio leva
var espumas: Array[MeshInstance3D] = []
var globos := StandardMaterial3D.new()
var luzes: Array[OmniLight3D] = []
var tempo := 0.0


func montar(dono: Node3D) -> void:
	mapa = dono
	atravessar_o_rio()
	for id: String in Lugares.SAGRADOS:
		var lugar := Node3D.new()
		lugar.name = id
		lugar.position = Lugares.SAGRADOS[id]
		add_child(lugar)
		call(id, lugar)
	calcada()
	sobrados()
	catedral(centro + Vector3(-23, 0, 0))
	postes()
	abarracamento(lugar_da_capital("abarracamento"))
	passeio(lugar_da_capital("passeio"))
	junta(lugar_da_capital("junta"))
	farol(lugar_da_capital("farol"))
	praia()


func lugar_da_capital(id: String) -> Node3D:
	var lugar := Node3D.new()
	lugar.name = id
	lugar.position = Lugares.CAPITAL[id].centro
	add_child(lugar)
	return lugar


# --- Peças -------------------------------------------------------------------

func bloco(tamanho: Vector3, onde: Vector3, material: Material, pai: Node3D, solido := false) -> MeshInstance3D:
	return mapa.bloco(tamanho, onde, material, solido, pai)


func forma(malha: Mesh, onde: Vector3, material: Material, pai: Node3D) -> MeshInstance3D:
	var nova := MeshInstance3D.new()
	nova.mesh = malha
	nova.material_override = material
	nova.position = onde
	pai.add_child(nova)
	return nova


func cilindro(raio: float, altura: float, em_cima := -1.0) -> CylinderMesh:
	var novo := CylinderMesh.new()
	novo.bottom_radius = raio
	novo.top_radius = raio if em_cima < 0 else em_cima
	novo.height = altura
	novo.radial_segments = 14
	novo.rings = 1
	return novo


func caixa(tamanho: Vector3) -> BoxMesh:
	var nova := BoxMesh.new()
	nova.size = tamanho
	return nova


func telhado(tamanho: Vector3, onde: Vector3, pai: Node3D, material: Material = Materiais.telha()) -> MeshInstance3D:
	var prisma := PrismMesh.new()
	prisma.size = tamanho
	return forma(prisma, onde, material, pai)


# A mesma malha em muitos lugares, num pedido só à placa de vídeo.
func varias(malha: Mesh, material: Material, onde: Array[Transform3D], pai: Node3D = self) -> MultiMeshInstance3D:
	var todas := MultiMesh.new()
	todas.transform_format = MultiMesh.TRANSFORM_3D
	todas.mesh = malha
	todas.instance_count = onde.size()
	for i in onde.size():
		todas.set_instance_transform(i, onde[i])
	var no := MultiMeshInstance3D.new()
	no.multimesh = todas
	no.material_override = material
	no.visibility_range_end = 120.0
	pai.add_child(no)
	return no


func reto(x: float, y: float, z: float, giro := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, giro), Vector3(x, y, z))


# Uma casa de taipa com a frente para "giro". Por fora, toda casa de fé é só uma casa.
func casinha(pai: Node3D, onde: Vector3, giro: float, parede: Color, porta: Color, tamanho := Vector3(6, 3, 5), palha := false) -> Node3D:
	var casa := Node3D.new()
	casa.position = onde
	casa.rotation.y = giro
	pai.add_child(casa)
	bloco(tamanho, Vector3(0, tamanho.y / 2, 0), Materiais.cal(parede), casa, true)
	telhado(Vector3(tamanho.x + 0.9, 1.5, tamanho.z + 1.0), Vector3(0, tamanho.y + 0.75, 0), casa,
		Materiais.pano(Color("a88a52")) if palha else Materiais.telha())
	var frente := tamanho.z / 2 + 0.03
	bloco(Vector3(1.0, 2.1, 0.08), Vector3(0, 1.05, frente), Materiais.madeira(porta), casa)
	for lado: float in [-1.0, 1.0]:
		bloco(Vector3(0.9, 0.9, 0.08), Vector3(tamanho.x * 0.33 * lado, 1.6, frente), Materiais.madeira(porta), casa)
	return casa


func banco(pai: Node3D, onde: Vector3, giro := 0.0, comprido := 1.8) -> void:
	var novo := bloco(Vector3(comprido, 0.08, 0.36), onde + Vector3(0, 0.45, 0), Materiais.madeira(Color("7a5638")), pai)
	novo.rotation.y = giro
	for lado: float in [-1.0, 1.0]:
		bloco(Vector3(0.08, 0.42, 0.3), Vector3((comprido / 2 - 0.15) * lado, -0.22, 0), Materiais.madeira(Color("6b4a30")), novo)


# --- O rio -------------------------------------------------------------------

func atravessar_o_rio() -> void:
	var leito := PlaneMesh.new()
	leito.size = Vector2(Cidades.LARGURA * 2, Lugares.MARGEM * 2 + 2)
	forma(leito, Vector3(0, 0.012, Lugares.RIO), Materiais.areia(Color("8a6a48")), self)
	var corrente := PlaneMesh.new()
	corrente.size = Vector2(Cidades.LARGURA * 2, Lugares.MARGEM * 2)
	rio = forma(corrente, Vector3(0, 0.03, Lugares.RIO), agua(Color("4f7f80")), self)
	var madeira := Materiais.madeira(Color("7a5638"))
	bloco(Vector3(PONTE * 2, 0.05, Lugares.MARGEM * 2 + 2.4), Vector3(0, 0.06, Lugares.RIO), madeira, self)
	var estacas: Array[Transform3D] = []
	for i in 6:
		for lado: float in [-1.0, 1.0]:
			estacas.append(reto(PONTE * lado, 0.5, Lugares.RIO - 5.2 + 2.08 * i))
	varias(caixa(Vector3(0.14, 1.0, 0.14)), madeira, estacas)
	for lado: float in [-1.0, 1.0]:
		bloco(Vector3(0.09, 0.09, Lugares.MARGEM * 2 + 1.8), Vector3(PONTE * lado, 0.95, Lugares.RIO), madeira, self)
		mapa.parede(Vector3(0.1, 2, Lugares.MARGEM * 2 + 1.8), Vector3(PONTE * lado, 1, Lugares.RIO), self)


func agua(cor: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = cor
	material.roughness = 0.14
	material.metallic = 0.3
	return material


# Na seca sobra um fio de água no meio do leito. O mar não muda.
func encher(verde: float) -> void:
	cheio = lerpf(0.2, 1.0, verde)
	rio.scale.z = cheio


# Quantos metros de água há neste ponto, no rio ou no mar.
func fundura(ponto: Vector3) -> float:
	if ponto.x > 60:
		return 0.0  # as salas ficam ao lado do mapa, e não dentro do rio
	if ponto.z > MAR:
		if PIER.has_point(Vector2(ponto.x, ponto.z)):
			return 0.0
		return minf((ponto.z - MAR) * 0.12, 1.3)  # desce 12 centímetros a cada metro
	if absf(ponto.x) < PONTE:
		return 0.0
	var largura := Lugares.MARGEM * cheio
	return clampf((largura - absf(ponto.z - Lugares.RIO)) * 0.4 * cheio, 0.0, 1.3)


# --- As casas de fé ----------------------------------------------------------

func crentes(lugar: Node3D) -> void:
	casinha(lugar, Vector3(0, 0, -3), 0.0, Color("efe6d2"), Color("4d6b57"), Vector3(7, 3.2, 5))
	for z: float in [1.6, 2.8, 4.0]:
		banco(lugar, Vector3(-1.9, 0, z))
		banco(lugar, Vector3(1.9, 0, z))
	bloco(Vector3(0.7, 1.0, 0.5), Vector3(-3.4, 0.5, 0.6), Materiais.madeira(Color("5a3f2a")), lugar, true)
	bloco(Vector3(0.36, 0.07, 0.26), Vector3(-3.4, 1.04, 0.6), Materiais.pano(Color("1f1a18")), lugar)


func terreiro(lugar: Node3D) -> void:
	casinha(lugar, Vector3(0, 0, -4), 0.0, Color("f4f0e6"), Color("3f6f8f"), Vector3(7, 3, 4.6), true)
	forma(cilindro(4.2, 0.02), Vector3(0, 0.012, 1.8), Materiais.areia(Color("d8b88c")), lugar)
	# Bandeirinhas de papel branco num cordão, de estaca a estaca.
	var madeira := Materiais.madeira(Color("6b4a30"))
	var bandeiras: Array[Transform3D] = []
	for lado: float in [-1.0, 1.0]:
		for z: float in [-1.2, 5.0]:
			bloco(Vector3(0.1, 2.8, 0.1), Vector3(4.0 * lado, 1.4, z), madeira, lugar)
	for z: float in [-1.2, 5.0]:
		for i in 15:
			var t := i / 14.0 * 2 - 1
			bandeiras.append(reto(3.9 * t, 2.5 - 0.35 * (1 - t * t), z))
	varias(caixa(Vector3(0.22, 0.28, 0.01)), Materiais.pano(Color("fbf8f0")), bandeiras, lugar)
	for i in 3:  # três atabaques: grave, médio e agudo
		var altura := 1.15 - 0.2 * i
		forma(cilindro(0.2, altura, 0.27), Vector3(-2.6 + 0.75 * i, altura / 2, -0.7), Materiais.madeira(Color("8a4b32")), lugar)
		forma(cilindro(0.28, 0.05), Vector3(-2.6 + 0.75 * i, altura, -0.7), Materiais.pano(Color("e8dcc0")), lugar)


func velas(lugar: Node3D) -> void:
	casinha(lugar, Vector3(0, 0, -3), 0.0, Color("e3c9a5"), Color("5b4a3a"))
	banco(lugar, Vector3(-2.2, 0, 0.4))
	# O pote com as duas velas dentro. Da rua só se vê um pote.
	forma(cilindro(0.26, 0.6, 0.34), Vector3(1.9, 0.75, 0.2), Materiais.cal(Color("a8603a")), lugar)
	bloco(Vector3(0.8, 0.45, 0.6), Vector3(1.9, 0.22, 0.2), Materiais.madeira(Color("6b4a30")), lugar, true)
	var cera := StandardMaterial3D.new()
	cera.albedo_color = Color("ffdf9a")
	cera.emission_enabled = true
	cera.emission = Color("ffb14a")
	for x: float in [-0.1, 0.1]:
		forma(cilindro(0.035, 0.3), Vector3(1.9 + x, 1.08, 0.2), cera, lugar)


func aldeia(lugar: Node3D) -> void:
	var palha := Materiais.pano(Color("a88a52"))
	for item: Array in [[-5.0, -3.5], [0.0, -5.5], [5.0, -3.5]]:
		var oca := Node3D.new()
		oca.position = Vector3(item[0], 0, item[1])
		lugar.add_child(oca)
		forma(cilindro(2.3, 1.7), Vector3(0, 0.85, 0), Materiais.cal(Color("b08a5c")), oca)
		forma(cilindro(2.9, 2.4, 0.1), Vector3(0, 2.8, 0), palha, oca)
		bloco(Vector3(0.9, 1.5, 0.1), Vector3(0, 0.75, 2.28), Materiais.madeira(Color("3a2a1e")), oca)
		mapa.parede(Vector3(3.6, 3, 3.6), Vector3(0, 1.5, 0), oca)
	forma(cilindro(4.6, 0.02), Vector3(0, 0.012, 2.4), Materiais.areia(Color("d0a878")), lugar)
	mapa.vila.fogueira(lugar, Vector3(0, 0, 2.4))


func mesa(lugar: Node3D) -> void:
	casinha(lugar, Vector3(0, 0, -3), 0.0, Color("c8b8c4"), Color("5c4a61"), Vector3(7, 3.4, 5))
	forma(cilindro(1.0, 0.07), Vector3(0, 0.78, 2.0), Materiais.madeira(Color("5a3f2a")), lugar)
	forma(cilindro(0.1, 0.76), Vector3(0, 0.38, 2.0), Materiais.madeira(Color("5a3f2a")), lugar)
	mapa.parede(Vector3(1.2, 2, 1.2), Vector3(0, 1, 2.0), lugar)
	for i in 4:
		var angulo := TAU * i / 4 + PI / 4
		bloco(Vector3(0.4, 0.45, 0.4), Vector3(sin(angulo) * 1.6, 0.22, 2.0 + cos(angulo) * 1.6), Materiais.madeira(Color("7a5638")), lugar)
	forma(cilindro(0.05, 0.22), Vector3(0, 0.92, 2.0), Materiais.cal(Color("f4ecd8")), lugar)


func alufa(lugar: Node3D) -> void:
	casinha(lugar, Vector3(0, 0, -3), 0.0, Color("e8e0cc"), Color("2f5d50"))
	# A banca de tecidos, e uma esteira virada para o nascente, que é para onde fica Meca vista do Ceará.
	bloco(Vector3(2.6, 0.8, 0.8), Vector3(-1.8, 0.4, 0.9), Materiais.madeira(Color("6b4a30")), lugar, true)
	for i in 5:
		bloco(Vector3(0.4, 0.2, 0.7), Vector3(-2.8 + 0.5 * i, 0.9, 0.9), Materiais.pano(Color(["c8453a", "e3b23c", "2f5d50", "efe6d2", "3f6f8f"][i])), lugar)
	bloco(Vector3(1.7, 0.03, 0.8), Vector3(3.0, 0.03, 1.4), Materiais.pano(Color("b8975a")), lugar).rotation.y = -0.2


# --- Fortaleza ---------------------------------------------------------------

func calcada() -> void:
	var pedra := Materiais.cal(Color("8f877a"))
	bloco(Vector3(8.4, 0.02, 74), centro + Vector3(0, 0.014, -5), pedra, self)
	bloco(Vector3(28, 0.02, 12), centro + Vector3(-9, 0.012, 0), pedra, self)
	for z: float in [-28.0, 13.5]:
		bloco(Vector3(68, 0.02, 5), centro + Vector3(0, 0.01, z), pedra, self)
	for lado: float in [-1.0, 1.0]:
		bloco(Vector3(5, 0.02, 74), centro + Vector3(26 * lado, 0.008, 1), pedra, self)


# Casas de dois andares, coladas uma na outra: a frente dá para a rua.
func sobrados() -> void:
	var portas: Array[Transform3D] = []
	var janelas: Array[Transform3D] = []
	var sacadas: Array[Transform3D] = []
	var n := 0
	for lado: float in [-1.0, 1.0]:
		for z: float in [-22.0, -14.6, -7.2, 0.2, 7.6, 20.0]:
			# O consultório fica a leste e a praça da catedral, a oeste.
			if (lado > 0 and absf(z + 7.2) < 4) or (lado < 0 and absf(z) < 1):
				continue
			var onde := centro + Vector3(8.6 * lado, 0, z)
			var alto := 6.2 + 0.7 * ((n * 7) % 3)
			bloco(Vector3(7, alto, 7.2), onde + Vector3(0, alto / 2, 0), Materiais.cal(Color(FACHADAS[n % FACHADAS.size()])), self, true)
			bloco(Vector3(7.3, 0.3, 7.3), onde + Vector3(0, alto, 0), Materiais.cal(Color("f2ead8")), self)
			telhado(Vector3(7.2, 1.3, 7.0), onde + Vector3(0, alto + 0.8, 0), self)
			var face := centro.x + (8.6 - 3.53) * lado
			var giro := -PI / 2 * lado
			for i in 3:
				var dz := centro.z + z - 2.3 + 2.3 * i
				portas.append(reto(face, 1.2, dz, giro))
				janelas.append(reto(face, 4.3, dz, giro))
				sacadas.append(reto(face - 0.28 * lado, 3.4, dz, giro))
			n += 1
	var madeira := Materiais.madeira(Color("2f5d50"))
	varias(caixa(Vector3(1.1, 2.4, 0.1)), madeira, portas)
	varias(caixa(Vector3(1.0, 1.9, 0.1)), madeira, janelas)
	varias(caixa(Vector3(1.4, 0.75, 0.5)), Materiais.cal(Color("2c2a2c")), sacadas)


# Duas torres e um frontão, com a frente para a rua principal.
func catedral(onde: Vector3) -> void:
	var igreja := Node3D.new()
	igreja.position = onde
	igreja.rotation.y = PI / 2
	add_child(igreja)
	var cal := Materiais.cal(Color("f4efe2"))
	var ocre := Materiais.cal(Color("c9a45a"))
	bloco(Vector3(8, 8, 14), Vector3(0, 4, -4), cal, igreja, true)
	telhado(Vector3(8.4, 2.6, 14), Vector3(0, 9.3, -4), igreja)
	for lado: float in [-1.0, 1.0]:
		bloco(Vector3(3, 12, 3), Vector3(4.6 * lado, 6, 2), cal, igreja, true)
		bloco(Vector3(3.3, 0.3, 3.3), Vector3(4.6 * lado, 9.0, 2), ocre, igreja)
		forma(cilindro(1.7, 2.4, 0.0), Vector3(4.6 * lado, 13.2, 2), ocre, igreja)
		bloco(Vector3(1.0, 1.8, 0.1), Vector3(4.6 * lado, 10.4, 3.52), Materiais.madeira(Color("3a2a1e")), igreja)
	bloco(Vector3(2.2, 3.6, 0.12), Vector3(0, 1.8, 3.05), Materiais.madeira(Color("5a3a26")), igreja)
	bloco(Vector3(0.18, 1.8, 0.18), Vector3(0, 11.4, 2.6), ocre, igreja)
	bloco(Vector3(1.0, 0.18, 0.18), Vector3(0, 11.7, 2.6), ocre, igreja)


# Fortaleza tinha gás na rua desde 1867.
func postes() -> void:
	var hastes: Array[Transform3D] = []
	var bolas: Array[Transform3D] = []
	for z: float in [-29.0, -11.0, 4.0, 11.5, 27.0]:
		for lado: float in [-1.0, 1.0]:
			hastes.append(reto(4.3 * lado, 1.6, centro.z + z))
			bolas.append(reto(4.3 * lado, 3.35, centro.z + z))
	varias(cilindro(0.09, 3.2, 0.05), Materiais.cal(Color("26302c")), hastes)
	globos.albedo_color = Color("efe8d0")
	globos.emission = Color("ffd68a")
	var bola := SphereMesh.new()
	bola.radius = 0.2
	bola.height = 0.42
	bola.radial_segments = 10
	bola.rings = 6
	varias(bola, globos, bolas)
	# Só três luzes de verdade: o resto é o brilho do vidro.
	for z: float in [-20.0, 4.0, 27.0]:
		var luz := OmniLight3D.new()
		luz.position = centro + Vector3(0, 4.2, z)
		luz.light_color = Color("ffcf86")
		luz.light_energy = 1.3
		luz.omni_range = 13.0
		luz.distance_fade_enabled = true
		luz.distance_fade_begin = 45.0
		add_child(luz)
		luzes.append(luz)


# Os retirantes da seca não entravam na cidade: ficavam em barracas, do lado de fora.
func abarracamento(lugar: Node3D) -> void:
	var panos: Array[Transform3D] = []
	var paus: Array[Transform3D] = []
	for i in 14:
		var onde := Vector3(-9 + 4.4 * (i % 5), 0, -8 + 6.5 * (i / 5))
		if onde.length() < 3 or onde.x > 5 and absf(onde.z) < 2:
			continue
		var torto := 0.25 * sin(i * 4.0)
		for lado: float in [-1.0, 1.0]:
			panos.append(Transform3D(Basis(Vector3.UP, torto) * Basis(Vector3.BACK, 0.7 * lado), onde + Basis(Vector3.UP, torto) * Vector3(0.62 * lado, 0.75, 0)))
		paus.append(reto(onde.x, 1.5, onde.z, torto))
	varias(caixa(Vector3(0.04, 2.0, 2.4)), Materiais.pano(Color("a8977a")), panos, lugar)
	varias(caixa(Vector3(0.07, 0.07, 2.8)), Materiais.madeira(Color("5a3f2a")), paus, lugar)
	mapa.vila.fogueira(lugar, Vector3.ZERO)
	for i in 9:  # as covas de hoje
		bloco(Vector3(0.7, 0.14, 1.5), Vector3(-8 + 1.3 * i, 0.07, 11.2), Materiais.areia(Color("a87c50")), lugar)


func passeio(lugar: Node3D) -> void:
	forma(cilindro(11, 0.02), Vector3(0, 0.012, 0), Materiais.areia(Color("dcc7a0")), lugar)
	var pedra := Materiais.cal(Color("d8d2c4"))
	forma(cilindro(2.2, 0.5), Vector3(0, 0.25, 0), pedra, lugar)
	forma(cilindro(1.9, 0.04), Vector3(0, 0.5, 0), agua(Color("5a93a2")), lugar)
	forma(cilindro(0.25, 1.8, 0.16), Vector3(0, 1.1, 0), pedra, lugar)
	forma(cilindro(0.2, 0.16, 0.8), Vector3(0, 1.95, 0), pedra, lugar)
	mapa.parede(Vector3(3.6, 3, 3.6), Vector3(0, 1.5, 0), lugar)
	for i in 6:
		var angulo := TAU * i / 6 + 0.3
		var raio := Vector3(sin(angulo), 0, cos(angulo))
		banco(lugar, raio * 6.0, angulo)
		mapa.caatinga.plantar_uma(["coqueiro", "juazeiro"][i % 2], lugar.position + raio * 9.0, 0.95)


func junta(lugar: Node3D) -> void:
	var cal := Materiais.cal(Color("f0e8d4"))
	var barra := Materiais.cal(Color("c98f5a"))
	bloco(Vector3(15, 6.4, 8), Vector3(0, 3.2, 3), Materiais.cal(Color("e3c069")), lugar, true)
	bloco(Vector3(15.6, 0.5, 8.6), Vector3(0, 6.6, 3), cal, lugar)
	telhado(Vector3(9, 2.0, 1.6), Vector3(0, 7.8, -1.0), lugar, cal)
	bloco(Vector3(9, 0.4, 1.8), Vector3(0, 5.6, -1.6), cal, lugar)
	var colunas: Array[Transform3D] = []
	for x: float in [-4.0, -1.5, 1.5, 4.0]:
		colunas.append(reto(x, 2.7, -2.2))
		mapa.parede(Vector3(0.5, 3, 0.5), Vector3(x, 1.5, -2.2), lugar)
	varias(cilindro(0.3, 5.4, 0.25), cal, colunas, lugar)
	bloco(Vector3(1.8, 3.2, 0.1), Vector3(0, 1.6, -1.04), Materiais.madeira(Color("4a2f1c")), lugar)
	for lado: float in [-1.0, 1.0]:
		for x: float in [3.0, 5.8]:
			bloco(Vector3(1.2, 2.2, 0.1), Vector3(x * lado, 2.6, -1.04), Materiais.madeira(Color("2f5d50")), lugar)
		bloco(Vector3(0.12, 0.7, 8.1), Vector3(7.5 * lado, 0.35, 3), barra, lugar)
	mapa.letreiro("Inspetoria de Higiene", lugar.position + Vector3(0, 5.6, -2.42), 72)


func farol(lugar: Node3D) -> void:
	forma(cilindro(2.2, 11, 1.4), Vector3(0, 5.5, 0), Materiais.cal(Color("f4efe2")), lugar)
	forma(cilindro(1.95, 0.35), Vector3(0, 11.1, 0), Materiais.cal(Color("a83a32")), lugar)
	forma(cilindro(0.9, 1.5), Vector3(0, 12.0, 0), globos, lugar)
	forma(cilindro(1.3, 1.0, 0.0), Vector3(0, 13.2, 0), Materiais.cal(Color("a83a32")), lugar)
	bloco(Vector3(0.9, 2.0, 0.2), Vector3(0, 1.0, -2.1), Materiais.madeira(Color("4a2f1c")), lugar)
	mapa.parede(Vector3(3.4, 8, 3.4), Vector3(0, 4, 0), lugar)


func praia() -> void:
	var areia := PlaneMesh.new()
	areia.size = Vector2(500, 60)
	forma(areia, Vector3(0, 0.015, PRAIA + 30), Materiais.areia(Color("cbb792")), self)
	var plano := PlaneMesh.new()
	plano.size = Vector2(700, 300)
	var oceano := forma(plano, Vector3(0, 0.03, MAR + 150), agua(Color("2f7f8f")), self)
	oceano.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in ESPUMAS:
		var branca := StandardMaterial3D.new()
		branca.albedo_color = Color(1, 1, 1, 0.7)
		branca.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var faixa := PlaneMesh.new()
		faixa.size = Vector2(500, 0.7)
		espumas.append(forma(faixa, Vector3(0, 0.04 + 0.004 * i, MAR), branca, self))
	var coqueiros: Array[Transform3D] = []
	for i in 22:
		var x := -56.0 + 5.3 * i
		if absf(x) > 4.0 and absf(x - PIER.get_center().x) > 3.0:  # a estrada e o trapiche ficam livres
			coqueiros.append(Transform3D(Basis(Vector3.UP, i * 2.4), Vector3(x, 0, 596.5 + 3.5 * sin(i * 2.1))))
	mapa.caatinga.semear("coqueiro", 0, coqueiros)
	var madeira := Materiais.madeira(Color("7a6248"))
	var meio := PIER.get_center()
	bloco(Vector3(PIER.size.x, 0.06, PIER.size.y), Vector3(meio.x, 0.08, meio.y), madeira, self)
	var estacas: Array[Transform3D] = []
	for i in 9:
		for lado: float in [-1.0, 1.0]:
			estacas.append(reto(meio.x + 1.5 * lado, 0.45, PIER.position.y + 1 + 4 * i))
	varias(cilindro(0.11, 0.9), madeira, estacas)
	for item: Array in [[-26.0, 605.0, 0.3], [-20.0, 607.5, -0.2], [6.0, 606.0, 0.5], [13.0, 607.0, 0.1], [-6.0, 622.0, 1.2]]:
		jangada(Vector3(item[0], 0.05, item[1]), item[2])


# Seis paus amarrados, sem prego nenhum, e uma vela de três pontas.
func jangada(onde: Vector3, giro: float) -> void:
	var barco := Node3D.new()
	barco.position = onde
	barco.rotation.y = giro
	add_child(barco)
	var paus: Array[Transform3D] = []
	for i in 6:
		paus.append(Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(-0.65 + 0.26 * i, 0.12, 0)))
	varias(cilindro(0.13, 5.2, 0.1), Materiais.madeira(Color("a08058")), paus, barco)
	mapa.parede(Vector3(1.6, 1.2, 5), Vector3(0, 0.6, 0), barco)
	forma(cilindro(0.06, 4.6, 0.03), Vector3(0, 2.4, 0.9), Materiais.madeira(Color("6b4a30")), barco)
	var vela := SurfaceTool.new()
	vela.begin(Mesh.PRIMITIVE_TRIANGLES)
	vela.set_normal(Vector3.RIGHT)
	for ponto: Vector3 in [Vector3(0, 0.7, 0.8), Vector3(0, 4.6, 0.8), Vector3(0.5, 1.0, -1.9)]:
		vela.add_vertex(ponto)
	var pano := StandardMaterial3D.new()
	pano.albedo_color = Color("f2ead6")
	pano.cull_mode = BaseMaterial3D.CULL_DISABLED
	forma(vela.commit(), Vector3.ZERO, pano, barco)


# As ondas vão e voltam, cada uma no seu tempo. De noite, o gás acende.
func _process(delta: float) -> void:
	tempo += delta
	var jogador: Node3D = mapa.vila.jogador
	if jogador.global_position.z < 440:
		return
	for i in espumas.size():
		var volta := fposmod(tempo * 0.09 + float(i) / ESPUMAS, 1.0)
		espumas[i].position.z = MAR + 13.0 - 14.0 * volta
		espumas[i].material_override.albedo_color.a = 0.75 * sin(PI * volta)
	var noite := Tempo.de_noite(mapa.vila.ceu.hora)
	globos.emission_enabled = noite
	for luz in luzes:
		luz.visible = noite
