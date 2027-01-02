extends Node3D
# Constrói os lugares abertos em volta da vila: açude, roça, cemitério, feira, curral, lajedo, arraial e mina.

const Lugares = preload("res://regras/lugares.gd")
const Materiais = preload("res://vila/materiais.gd")
const Cavalo = preload("res://vila/cavalo.gd")
const ObjetoSolto = preload("res://vila/objeto_solto.gd")
const Pessoa = preload("res://vila/pessoa.tscn")
const Aparencia = preload("res://vila/aparencia.gd")

var mapa: Node3D
var agua: MeshInstance3D
var canoa := Node3D.new()
var alem: Node3D  # o rio e o mar, que ficam em vila/alem.gd


func montar(dono: Node3D) -> void:
	mapa = dono
	for lado: float in [-1.0, 1.0]:
		mapa.estrada(Vector3(Lugares.TRILHA * lado, 0.007, -2), Vector2(3, 62))
		for z: float in Lugares.TRAVESSAS:
			mapa.estrada(Vector3(30 * lado, 0.005, z), Vector2(17, 2.6))
	for id: String in Lugares.LISTA:
		var lugar := Marker3D.new()
		lugar.name = id
		lugar.position = Lugares.LISTA[id].centro
		add_child(lugar)
		call(id, lugar)


func bloco(tamanho: Vector3, onde: Vector3, material: Material, pai: Node3D, solido := false) -> MeshInstance3D:
	return mapa.bloco(tamanho, onde, material, solido, pai)


func disco(raio: float, altura: float, onde: Vector3, material: Material, pai: Node3D) -> MeshInstance3D:
	var forma := CylinderMesh.new()
	forma.top_radius = raio
	forma.bottom_radius = raio
	forma.height = altura
	forma.radial_segments = 32
	var novo := MeshInstance3D.new()
	novo.mesh = forma
	novo.material_override = material
	novo.position = onde
	pai.add_child(novo)
	return novo


# --- Açude -------------------------------------------------------------------

func acude(lugar: Node3D) -> void:
	disco(10.5, 0.02, Vector3(0, 0.01, 0), Materiais.areia(Color("9a7650")), lugar)
	disco(8.6, 0.02, Vector3(0, 0.02, 0), Materiais.areia(Color("6e5138")), lugar)
	var espelho := StandardMaterial3D.new()
	espelho.albedo_color = Color("4a7f92")
	espelho.roughness = 0.12
	espelho.metallic = 0.3
	agua = disco(8.4, 0.02, Vector3(0, 0.035, 0), espelho, lugar)
	# Uma canoa. Na seca, ela descansa no barro.
	var madeira := Materiais.madeira(Color("6b4a30"))
	canoa.position = Vector3(4.6, 0.1, 2.4)
	canoa.rotation.y = 0.7
	lugar.add_child(canoa)
	bloco(Vector3(0.7, 0.08, 3.2), Vector3(0, 0.06, 0), madeira, canoa, true)
	for lado: float in [-1.0, 1.0]:
		bloco(Vector3(0.07, 0.42, 3.2), Vector3(0.38 * lado, 0.24, 0), madeira, canoa).rotation.z = -0.25 * lado
		bloco(Vector3(0.76, 0.42, 0.07), Vector3(0, 0.24, 1.6 * lado), madeira, canoa)


# De 0 (seca) a 1 (depois da chuva): a água cresce do meio para a beira.
func encher(verde: float) -> void:
	if alem:
		alem.encher(verde)
	agua.scale = Vector3(lerpf(0.28, 1.0, verde), 1, lerpf(0.22, 1.0, verde))
	canoa.position.y = 0.1 if verde < 0.9 else 0.16
	canoa.rotation.z = 0.12 if verde < 0.9 else 0.0  # sem água, ela tomba no barro


# Quantos metros de água há neste ponto. O fundo desce 40 centímetros a cada metro, até 1,30.
func fundura(ponto: Vector3) -> float:
	var reta := ponto - agua.global_position
	# Dividir pelo tamanho desfaz o achatado: a poça vira um círculo de raio 8,4.
	var longe := Vector2(reta.x / agua.scale.x, reta.z / agua.scale.z).length()
	var no_acude := clampf((8.4 - longe) * agua.scale.z * 0.4, 0.0, 1.3)
	return maxf(no_acude, alem.fundura(ponto)) if alem else no_acude


# --- Roça --------------------------------------------------------------------

func roca(lugar: Node3D) -> void:
	var terra := Materiais.areia(Color("7a5236"))
	var pe := PrismMesh.new()
	pe.size = Vector3(0.4, 1.1, 0.05)
	pe.material = Materiais.planta(Color("b59a55"))  # a mesma tinta do capim: a chuva deixa verde
	var milho := MultiMesh.new()
	milho.transform_format = MultiMesh.TRANSFORM_3D
	milho.mesh = pe
	milho.instance_count = 8 * 16
	for fila in 8:
		bloco(Vector3(14, 0.16, 0.8), Vector3(0, 0.06, -6 + 1.7 * fila), terra, lugar)
		for n in 16:
			var giro := Basis(Vector3.UP, n * 2.4 + fila).scaled(Vector3.ONE * (0.75 + 0.35 * absf(sin(n * 3.1 + fila))))
			milho.set_instance_transform(fila * 16 + n, Transform3D(giro, Vector3(-6.6 + 0.88 * n, 0.6, -6 + 1.7 * fila)))
	var todo := MultiMeshInstance3D.new()
	todo.multimesh = milho
	lugar.add_child(todo)
	# O espantalho veste um paletó velho de doutor.
	var pau := Materiais.madeira(Color("8a643f"))
	bloco(Vector3(0.1, 2.2, 0.1), Vector3(1.5, 1.1, 0.1), pau, lugar)
	bloco(Vector3(1.7, 0.08, 0.08), Vector3(1.5, 1.6, 0.1), pau, lugar)
	bloco(Vector3(0.62, 0.8, 0.26), Vector3(1.5, 1.35, 0.1), Materiais.pano(Color("343a46")), lugar)
	disco(0.42, 0.04, Vector3(1.5, 2.2, 0.1), Materiais.pano(Color("b8975a")), lugar)


# --- Cemitério ---------------------------------------------------------------

func cemiterio(lugar: Node3D) -> void:
	var cal := Materiais.cal(Color("e6dfcd"))
	bloco(Vector3(14, 0.9, 0.3), Vector3(0, 0.45, -6), cal, lugar, true)
	for lado: float in [-1.0, 1.0]:
		bloco(Vector3(0.3, 0.9, 12), Vector3(7 * lado, 0.45, 0), cal, lugar, true)
		bloco(Vector3(5.4, 0.9, 0.3), Vector3(4.3 * lado, 0.45, 6), cal, lugar, true)
		bloco(Vector3(0.45, 2.2, 0.45), Vector3(1.6 * lado, 1.1, 6), cal, lugar, true)
	var madeira := Materiais.madeira(Color("5a4636"))
	for i in 15:  # a fileira da frente fica para quem morre durante o jogo, em vila/vida.gd
		# Mais da metade das cruzes é pequena.
		var tamanho := 0.6 if i % 5 < 3 else 1.0
		var onde := Vector3(-5.2 + 2.6 * (i % 5), 0, -4.4 + 2.6 * (i / 5))
		bloco(Vector3(0.7, 0.14, 1.5) * tamanho, onde + Vector3(0, 0.07, 0.8 * tamanho), Materiais.areia(Color("a87c50")), lugar)
		var cruz := Node3D.new()
		cruz.position = onde
		cruz.rotation.z = 0.12 * sin(i * 5.0)
		lugar.add_child(cruz)
		bloco(Vector3(0.09, 1.2, 0.09) * tamanho, Vector3(0, 0.6 * tamanho, 0), madeira, cruz)
		bloco(Vector3(0.6, 0.09, 0.09) * tamanho, Vector3(0, 0.85 * tamanho, 0), madeira, cruz)


# --- Feira -------------------------------------------------------------------

func feira(lugar: Node3D) -> void:
	disco(10.5, 0.02, Vector3(0, 0.01, 0), Materiais.areia(Color("b8966f")), lugar)
	var madeira := Materiais.madeira(Color("7a5638"))
	var panos: Array[Color] = [Color("c8453a"), Color("e3b23c"), Color("3f7f8f"), Color("7fa05a"), Color("d8683a")]
	for i in panos.size():
		# As barracas ficam em meia-lua: cada uma gira um pouco mais que a anterior.
		var barraca := Node3D.new()
		var angulo := -1.3 + 0.65 * i
		barraca.position = Vector3(sin(angulo) * 7.5, 0, -cos(angulo) * 7.5)
		barraca.rotation.y = -angulo
		lugar.add_child(barraca)
		for x: float in [-1.2, 1.2]:
			for z: float in [-0.8, 0.8]:
				bloco(Vector3(0.09, 2.2, 0.09), Vector3(x, 1.1, z), madeira, barraca)
		bloco(Vector3(2.9, 0.05, 2.3), Vector3(0, 2.25, 0), Materiais.pano(panos[i]), barraca).rotation.x = 0.16
		bloco(Vector3(2.4, 0.9, 0.8), Vector3(0, 0.45, 0.3), madeira, barraca, true)
		for n in 5:
			var fruta := SphereMesh.new()
			fruta.radius = 0.13
			fruta.height = 0.24
			var nova := MeshInstance3D.new()
			nova.mesh = fruta
			nova.material_override = Materiais.pano(panos[(i + n) % 5])
			nova.position = Vector3(-0.8 + 0.4 * n, 1.0, 0.3)
			barraca.add_child(nova)
		if i in [0, 4]:  # na barraca do meio quem vende é Dona Maroca, em vila/comercio.gd
			var feirante := Pessoa.instantiate()
			Aparencia.por(feirante, Aparencia.sortear(60 + i, 0, {"idade": "adulto"}))
			feirante.position = Vector3(0.3, 0, -0.6)
			barraca.add_child(feirante)
			feirante.ficar_na_rua("um feirante")
	for item: Array in [["caixote", -2.0, 1.0], ["caixote", -1.2, 1.4], ["barril", 3.0, 1.5], ["pote", 1.0, -2.0], ["pote", 1.6, -2.3], ["pote", -3.0, -1.5]]:
		var solto := ObjetoSolto.new()
		solto.tipo = item[0]
		solto.position = lugar.position + Vector3(item[1], ObjetoSolto.TIPOS[item[0]].altura / 2 + 0.03, item[2])
		mapa.vila.get_node("Soltos").add_child(solto)


# --- Curral ------------------------------------------------------------------

func curral(lugar: Node3D) -> void:
	var c := lugar.position
	mapa.cerca(c + Vector3(-7, 0, -6), c + Vector3(7, 0, -6))
	mapa.cerca(c + Vector3(-7, 0, 6), c + Vector3(7, 0, 6))
	mapa.cerca(c + Vector3(7, 0, -6), c + Vector3(7, 0, 6))
	mapa.cerca(c + Vector3(-7, 0, -6), c + Vector3(-7, 0, -1.6))
	mapa.cerca(c + Vector3(-7, 0, 1.6), c + Vector3(-7, 0, 6))
	bloco(Vector3(2.4, 0.45, 0.7), Vector3(3.6, 0.22, -4.6), Materiais.madeira(Color("5a3f2a")), lugar, true)
	for item: Array in [[-2.0, -2.0, 0.6], [1.4, 1.0, 2.4], [3.2, -3.0, 0.2], [-1.0, 3.4, 4.0], [4.6, 3.0, 5.2]]:
		var bode := Cavalo.bode(Color("d8cfc0") if item[0] > 0 else Color("6b5442"))
		bode.position = Vector3(item[0], 0, item[1])
		bode.rotation.y = item[2]
		lugar.add_child(bode)


# --- Fora da primeira vila ---------------------------------------------------

func lajedo(lugar: Node3D) -> void:
	mapa.pedra_branca(lugar.position)


func mina(lugar: Node3D) -> void:
	mapa.mina(lugar.position)


# Um povoado sem médico, sem porteira e sem placa: quatro casas, um cruzeiro e um umbuzeiro.
func arraial(lugar: Node3D) -> void:
	var c := lugar.position
	mapa.estrada(c + Vector3(-18, 0.005, 0), Vector2(31, 2.6))
	disco(9.0, 0.02, Vector3(0, 0.01, 0), Materiais.areia(Color("b8966f")), lugar)
	for item: Array in [[-3.0, -9.0, 0.0], [5.0, -9.0, 0.0], [-3.0, 9.0, 2.0], [5.0, 9.0, 2.0]]:
		# 0 olha para o sul e 2 para o norte: as quatro portas dão para o terreiro.
		mapa.casa(c + Vector3(item[0], 0, item[1]), item[2], 0.9)
	var madeira := Materiais.madeira(Color("5a4636"))
	bloco(Vector3(1.4, 0.4, 1.4), Vector3(9, 0.2, 0), Materiais.cal(Color("e6dfcd")), lugar, true)
	bloco(Vector3(0.18, 3.4, 0.18), Vector3(9, 2.0, 0), madeira, lugar)
	bloco(Vector3(0.18, 0.18, 1.6), Vector3(9, 2.9, 0), madeira, lugar)
	mapa.caatinga.plantar_uma("umbuzeiro", c + Vector3(-1.5, 0, 0), 0.9)
