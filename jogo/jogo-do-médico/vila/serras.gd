extends Node3D
# As serras em volta das vilas. No sertão de Pernambuco o chão é quase plano, e dele sobem de repente
# morros de pedra: granito que a chuva foi deixando à mostra, enquanto a terra em volta se gastava.
# Os geógrafos chamam de inselbergue, "monte ilha". Não há duna nem morro de areia no sertão.

const Plantas = preload("res://vila/plantas.gd")
# A névoa do jogo apagaria a serra, então ela fica fora da névoa, e estas cores já vêm um pouco desbotadas.
const ROCHA := Color("77736f")
const ESCORRIDO := Color("54514f")  # a marca escura que a água da chuva deixa na pedra
const TERRA := Color("74654f")
const MATO := Color("666249")
const ATE := 330.0  # metros: daqui para lá nem a serra se vê
const LADO := 34
const Cidades = preload("res://regras/cidades.gd")
const ORLA := 52.0  # metros de mato para lá da cerca, onde ninguém pisa  # quantos quadros a malha tem de cada lado

# [onde, meia largura, altura, quão em pé é a encosta, quanto de pedra aparece]. Alturas em metros.
# "em pé" 1 faz uma serra de encosta mansa. 4 faz um paredão com o topo arredondado, como o da Pedra do Cachorro.
const LISTA := [
	[Vector3(-150, 0, -128), Vector2(64, 30), 30.0, 1.5, 0.35],
	[Vector3(52, 0, -152), Vector2(25, 21), 27.0, 3.6, 0.9],
	[Vector3(104, 0, -136), Vector2(46, 24), 17.0, 1.3, 0.25],
	[Vector3(-176, 0, 18), Vector2(34, 74), 27.0, 1.4, 0.3],
	[Vector3(158, 0, 40), Vector2(22, 27), 30.0, 3.2, 0.85],
	[Vector3(184, 0, 128), Vector2(36, 84), 24.0, 1.4, 0.3],
	[Vector3(-152, 0, 150), Vector2(20, 24), 24.0, 3.8, 0.95],
	[Vector3(-184, 0, 245), Vector2(36, 76), 32.0, 1.6, 0.4],
	[Vector3(160, 0, 275), Vector2(30, 46), 29.0, 2.4, 0.6],
	[Vector3(-170, 0, 372), Vector2(32, 62), 19.0, 1.3, 0.25],
	[Vector3(180, 0, 405), Vector2(34, 58), 15.0, 1.2, 0.2],
]

# 1 no Godot. O Unreal pede 3: nove vezes mais quadrinhos, com fendas, lascas e a marca da enxurrada.
static var detalhe := 1

var arbustos := Plantas.tinta(Color.WHITE)
var pedra := Plantas.tinta(Color.WHITE)
var mata := Plantas.tinta(Color.WHITE)  # a que fica logo depois da cerca


func montar() -> void:
	var moita := forma_da_moita()
	arbustos.disable_fog = true
	if detalhe > 1:
		arbustos.cull_mode = BaseMaterial3D.CULL_DISABLED
		mata.cull_mode = BaseMaterial3D.CULL_DISABLED
	pedra.disable_fog = true
	orla(moita)
	for i in LISTA.size():
		var ficha: Array = LISTA[i]
		var ruido := FastNoiseLite.new()
		ruido.seed = 1878 + i
		ruido.frequency = 0.016
		ruido.fractal_octaves = 3
		ruido.fractal_gain = 0.35
		var serra := MeshInstance3D.new()
		serra.name = "Serra%d" % (i + 1)
		serra.mesh = malha(ficha, ruido)
		serra.material_override = pedra
		serra.position = ficha[0]
		serra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		serra.visibility_range_end = ATE
		add_child(serra)
		vestir(serra, ficha, ruido, moita, i)


# A altura num ponto da serra, em metros. "x" e "z" são medidos a partir do meio dela.
func altura(ficha: Array, ruido: FastNoiseLite, x: float, z: float) -> float:
	var meia: Vector2 = ficha[1]
	# Uma elipse: 0 no meio, 1 na beira. O ruído entorta a beira, porque nenhuma serra é redonda.
	var longe := Vector2(x / meia.x, z / meia.y).length() + ruido.get_noise_2d(x, z) * 0.5
	if longe >= 1.0:
		return 0.0
	# 1 - longe^n: com n pequeno a encosta é mansa. Com n grande, o topo fica largo e a beira cai quase a prumo.
	var perfil := 1.0 - pow(maxf(longe, 0.0), ficha[3])
	var cristas := 1.0 - absf(ruido.get_noise_2d(x * 1.5 + 300, z * 1.5)) * 0.5  # vales e espinhaços
	var alto: float = ficha[2] * perfil * cristas
	if detalhe > 1:
		# A pedra racha em blocos e a água abre sulcos. Perto do chão o sulco some: ali a terra já cobriu tudo.
		var lasca := absf(ruido.get_noise_2d(x * 5.0 + 40, z * 5.0)) * 2.4 + absf(ruido.get_noise_2d(x * 13.0, z * 13.0 + 60)) * 1.1
		alto -= lasca * smoothstep(0.0, 6.0, alto) * (0.4 + ficha[4]) * minf(1.0, ficha[2] / 20.0)
	return maxf(alto, 0.0)


func malha(ficha: Array, ruido: FastNoiseLite) -> ArrayMesh:
	var meia: Vector2 = ficha[1] * 1.35
	var lado := LADO * detalhe
	var pontos := PackedVector3Array()
	for j in lado + 1:
		for i in lado + 1:
			var x := lerpf(-meia.x, meia.x, float(i) / lado)
			var z := lerpf(-meia.y, meia.y, float(j) / lado)
			pontos.append(Vector3(x, altura(ficha, ruido, x, z) - 0.3, z))
	var cores := PackedColorArray()  # uma conta por ponto, e não uma por canto de cada triângulo
	for ponto in pontos:
		cores.append(cor(ficha, ruido, ponto) if ponto.y > -0.3 else TERRA)
	var tecido := SurfaceTool.new()
	tecido.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in lado:
		for i in lado:
			var a := j * (lado + 1) + i
			var quadro := [a, a + 1, a + lado + 2, a + lado + 1]
			if quadro.all(func(n: int) -> bool: return pontos[n].y < 0.0):
				continue  # fora da serra, o chão já existe
			for n: int in [quadro[0], quadro[1], quadro[2], quadro[0], quadro[2], quadro[3]]:
				tecido.set_smooth_group(0)
				tecido.set_color(cores[n])
				tecido.add_vertex(pontos[n])
	tecido.index()
	tecido.generate_normals()
	return tecido.commit()


# Quanto a encosta sobe por metro andado: 1 é uma subida de 45 graus.
func inclinacao(ficha: Array, ruido: FastNoiseLite, ponto: Vector3) -> float:
	var em_x := altura(ficha, ruido, ponto.x + 1, ponto.z) - altura(ficha, ruido, ponto.x - 1, ponto.z)
	var em_z := altura(ficha, ruido, ponto.x, ponto.z + 1) - altura(ficha, ruido, ponto.x, ponto.z - 1)
	return Vector2(em_x, em_z).length() / 2.0


# Onde a terra não para, aparece a pedra. Onde para, cresce mato.
func cor(ficha: Array, ruido: FastNoiseLite, ponto: Vector3) -> Color:
	var pedra := clampf(inclinacao(ficha, ruido, ponto) - 0.9 + ficha[4] + ruido.get_noise_2d(ponto.x * 5, ponto.z * 5) * 0.5, 0.0, 1.0)
	var risco := clampf(ruido.get_noise_2d(ponto.x * 11 + 90, ponto.z * 11) * 2.2, 0.0, 0.75)
	if detalhe > 1:
		# A enxurrada escorre do topo para a beira: a mancha é fina de lado e comprida na descida.
		var volta := atan2(ponto.z / ficha[1].y, ponto.x / ficha[1].x)
		risco = clampf(ruido.get_noise_2d(volta * 260.0, ponto.y * 1.5) * 3.2 + 0.25, 0.0, 1.0)
	var chao := TERRA.lerp(MATO, 0.5 + ruido.get_noise_2d(ponto.x * 4, ponto.z * 4 + 70))
	return chao.lerp(ROCHA.lerp(ESCORRIDO, risco), pedra)


# Um arbusto visto de longe: cinco lados e uma ponta torta.
func forma_da_moita() -> ArrayMesh:
	var tecido := SurfaceTool.new()
	tecido.begin(Mesh.PRIMITIVE_TRIANGLES)
	if detalhe > 1:  # de perto, um arbusto é um punhado de folhas soltas em três tufos
		var dado := RandomNumberGenerator.new()
		dado.seed = 5
		for tufo: Vector3 in [Vector3(0, 0.55, 0), Vector3(0.5, 0.3, 0.25), Vector3(-0.45, 0.35, -0.2)]:
			Plantas.copa(tecido, dado, tufo, Vector3(0.6, 0.5, 0.6), 13, 0.34, Color("5f6045"))
		return tecido.commit()
	for i in 5:
		var a := Vector3(cos(TAU * i / 5), 0.45, sin(TAU * i / 5))
		var b := Vector3(cos(TAU * (i + 1) / 5), 0.45, sin(TAU * (i + 1) / 5))
		for ponto: Vector3 in [a, b, Vector3(0.15, 1.1, 0.1), b, a, Vector3(0, -0.5, 0)]:
			tecido.set_color(Color("5f6045").darkened(0.3 if ponto.y < 0 else 0.0))
			tecido.add_vertex(ponto)
	tecido.generate_normals()
	return tecido.commit()


func vestir(serra: Node3D, ficha: Array, ruido: FastNoiseLite, moita: Mesh, qual: int) -> void:
	var dado := RandomNumberGenerator.new()
	dado.seed = 77 + qual  # um dado só dela: não muda o sorteio do resto do mapa
	var lugares: Array[Transform3D] = []
	var meia: Vector2 = ficha[1]
	for i in int(meia.x * meia.y * 0.8):
		var x := dado.randf_range(-1, 1) * meia.x
		var z := dado.randf_range(-1, 1) * meia.y
		var y := altura(ficha, ruido, x, z)
		if y > 0.4 and inclinacao(ficha, ruido, Vector3(x, y, z)) < 1.5 - ficha[4] * 0.9:
			var tamanho := dado.randf_range(0.7, 1.7)
			lugares.append(Transform3D(Basis(Vector3.UP, dado.randf() * TAU).scaled(Vector3(tamanho, tamanho * dado.randf_range(0.7, 1.2), tamanho)), Vector3(x, y, z)))
	espalhar(moita, lugares, arbustos, ATE, serra)


# O sertão não acaba na cerca: dos dois lados continua a caatinga fechada, até perder de vista.
func orla(moita: Mesh) -> void:
	var dado := RandomNumberGenerator.new()
	dado.seed = 1877
	for lado: float in [-1.0, 1.0]:
		for faixa in 10:
			var lugares: Array[Transform3D] = []
			for i in 260:
				var x := Cidades.LARGURA + 1.5 + ORLA * dado.randf()
				var tamanho := dado.randf_range(0.7, 1.9)
				lugares.append(Transform3D(Basis(Vector3.UP, dado.randf() * TAU).scaled(Vector3(tamanho, tamanho * dado.randf_range(0.7, 1.3), tamanho)),
					Vector3(x * lado, 0.3 * tamanho, -44.0 + 62.0 * (faixa + dado.randf()))))
			espalhar(moita, lugares, mata, 170.0, self)
	var norte: Array[Transform3D] = []
	for i in 420:
		var tamanho := dado.randf_range(0.7, 1.9)
		norte.append(Transform3D(Basis(Vector3.UP, dado.randf() * TAU).scaled(Vector3.ONE * tamanho), Vector3(dado.randf_range(-110, 110), 0.3 * tamanho, -46.0 - ORLA * dado.randf())))
	espalhar(moita, norte, mata, 170.0, self)


func espalhar(moita: Mesh, lugares: Array[Transform3D], tinta: Material, ate: float, pai: Node3D) -> void:
	var todas := MultiMesh.new()
	todas.transform_format = MultiMesh.TRANSFORM_3D
	todas.mesh = moita
	todas.instance_count = lugares.size()
	for i in lugares.size():
		todas.set_instance_transform(i, lugares[i])
	var no := MultiMeshInstance3D.new()
	no.multimesh = todas
	no.material_override = tinta
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.visibility_range_end = ate
	pai.add_child(no)


# De 0 (seca, mato cinza) a 1 (depois da chuva).
func verdejar(quanto: float) -> void:
	arbustos.albedo_color = Color(1.05, 0.95, 0.85).lerp(Color(0.75, 1.15, 0.6), quanto)
	mata.albedo_color = arbustos.albedo_color * 1.35
