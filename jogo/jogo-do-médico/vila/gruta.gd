extends Node3D
# A Gruta dos Letreiros por dentro: um labirinto de pedra, feito a partir do desenho de letras de regras/andancas.gd.
# É montada quando o doutor entra e apagada quando ele sai, como as salas das casas.

const Regras = preload("res://regras/andancas.gd")
const Materiais = preload("res://vila/materiais.gd")
const LETREIROS = preload("res://vila/letreiros.svg")  # três quadros lado a lado: os veados, a roda e a mão
const ALTA := 3.1
const TORTA := 0.5  # metros: quanto a parede entra ou sai do quadrado
const PEDACOS := 4  # em quantos pedaços cada parede de 3 metros é dobrada
const LADOS: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
# Onde cada pintura fica: o quadro dela e para que lado da casa.
const PINTURAS := {"V": [0, Vector3(0, 0, -1)], "R": [1, Vector3(0, 0, -1)], "M": [2, Vector3(-1, 0, 0)]}

var mapa: Node3D
var ruido := FastNoiseLite.new()
var saida := Marker3D.new()
var marcas := {}  # o id do achado e onde se examina


func montar(dono_dos_blocos: Node3D) -> void:
	mapa = dono_dos_blocos
	position = Regras.CANTO
	ruido.seed = 1878
	ruido.frequency = 0.35
	var pedra := escura(Color("8a6a52"))
	talhar(pedra)
	for linha in Regras.GRUTA.size():
		for coluna in Regras.GRUTA[0].length():
			var casa := Vector2i(coluna, linha)
			if Regras.e_pedra(casa) and LADOS.any(func(lado: Vector2i) -> bool: return not Regras.e_pedra(casa + lado)):
				mapa.parede(Vector3(Regras.QUADRADO + 0.3, ALTA, Regras.QUADRADO + 0.3), daqui(casa) + Vector3.UP * ALTA / 2, self)
	# A caixa de fora: não se vê, mas é ela que segura o sol, que de manhã vem baixo e entraria de lado.
	var largo := Vector2(Regras.GRUTA[0].length(), Regras.GRUTA.size()) * Regras.QUADRADO
	var alto := ALTA + 1.2
	mapa.bloco(Vector3(largo.x, 0.4, largo.y), Vector3(largo.x / 2, alto, largo.y / 2), pedra, true, self)
	for lado: float in [0.0, 1.0]:
		mapa.bloco(Vector3(largo.x, alto, 0.4), Vector3(largo.x / 2, alto / 2, largo.y * lado), pedra, false, self)
		mapa.bloco(Vector3(0.4, alto, largo.y), Vector3(largo.x * lado, alto / 2, largo.y / 2), pedra, false, self)
	por_a_saida()
	for achado: String in Regras.achados_de("gruta"):
		por_achado(achado)
	gotejar()


# O lugar de uma casa do desenho, medido a partir do canto da gruta.
func daqui(casa: Vector2i) -> Vector3:
	return Regras.na_gruta(casa) - Regras.CANTO


# A mesma pedra da rua, mas sem a luz que vem do céu: aqui dentro só clareia o que tem fogo.
func escura(cor: Color) -> StandardMaterial3D:
	var material: StandardMaterial3D = Materiais.cal(cor).duplicate()
	material.disable_ambient_light = true
	return material


# --- As paredes --------------------------------------------------------------

# Cada ponto é empurrado por um ruído que só depende de onde ele está. Duas paredes vizinhas têm a quina
# no mesmo ponto, então recebem o mesmo empurrão, e não abre fresta nenhuma.
func torto(ponto: Vector3) -> Vector3:
	var empurra := Vector3(ruido.get_noise_3dv(ponto), 0.35 * ruido.get_noise_3dv(ponto + Vector3(50, 0, 0)), ruido.get_noise_3dv(ponto + Vector3(0, 50, 0)))
	return ponto + empurra * TORTA * 2.0 * clampf(ponto.y / 0.8, 0.25, 1.0)


func talhar(pedra: Material) -> void:
	var malha := SurfaceTool.new()
	malha.begin(Mesh.PRIMITIVE_TRIANGLES)
	var meio := Regras.QUADRADO / 2
	for linha in Regras.GRUTA.size():
		for coluna in Regras.GRUTA[0].length():
			var casa := Vector2i(coluna, linha)
			if Regras.e_pedra(casa):
				continue
			var centro := daqui(casa)
			for lado in LADOS:
				if Regras.e_pedra(casa + lado):
					var fora := Vector3(lado.x, 0, lado.y) * meio
					var ao_longo := Vector3(-lado.y, 0, lado.x) * meio
					pano(malha, centro + fora - ao_longo, ao_longo * 2, Vector3.UP * ALTA)
			pano(malha, centro + Vector3(-meio, ALTA, meio), Vector3.RIGHT * meio * 2, Vector3.FORWARD * meio * 2)
			pano(malha, centro + Vector3(-meio, 0, -meio), Vector3.RIGHT * meio * 2, Vector3.BACK * meio * 2, true)
	malha.generate_normals()
	var todas := MeshInstance3D.new()
	todas.mesh = malha.commit()
	todas.material_override = pedra
	todas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	add_child(todas)


# Um retângulo de pedra dobrado em pedaços. O chão fica liso, porque o pé do doutor anda na altura zero.
func pano(malha: SurfaceTool, canto: Vector3, um: Vector3, outro: Vector3, chao := false) -> void:
	for i in PEDACOS:
		for j in PEDACOS:
			var pontos: Array[Vector3] = []
			for par: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var ponto: Vector3 = canto + um * par[0] / PEDACOS + outro * par[1] / PEDACOS
				pontos.append(Vector3(ponto.x, 0.02, ponto.z) if chao else torto(ponto))
			for k: int in [0, 2, 1, 0, 3, 2]:
				malha.add_vertex(pontos[k])


# --- O que há dentro ---------------------------------------------------------

func por_a_saida() -> void:
	var casa := daqui(Regras.casa_da_gruta("E"))
	saida.name = "Saida"
	saida.position = casa + Vector3(0, 0, 1.0)
	add_child(saida)
	# A claridade da boca: um vão aceso no fundo e uma luz fria que entra por ele.
	var dia := StandardMaterial3D.new()
	dia.albedo_color = Color("f4ecd0")
	dia.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var vao := SphereMesh.new()
	vao.radius = 0.95
	vao.height = 2.3
	mapa.alem.forma(vao, casa + Vector3(0, 0.95, 1.95), dia, self)
	luz(casa + Vector3(0, 1.6, 0.6), Color("dfe8ff"), 1.6, 6.5)


func luz(onde: Vector3, cor: Color, forca: float, alcance: float) -> OmniLight3D:
	var nova := OmniLight3D.new()
	nova.position = onde
	nova.light_color = cor
	nova.light_energy = forca
	nova.omni_range = alcance
	add_child(nova)
	return nova


func por_achado(achado: String) -> void:
	var letra: String = Regras.ACHADOS[achado].letra
	var casa := daqui(Regras.casa_da_gruta(letra))
	var marca := Marker3D.new()
	marca.position = casa
	add_child(marca)
	marcas[achado] = marca
	if PINTURAS.has(letra):
		pintura(PINTURAS[letra][0], casa, PINTURAS[letra][1])
		# De onde a câmera olha a pintura: do meio do caminho, de frente.
		var para: Vector3 = PINTURAS[letra][1]
		marca.set_meta("olho", Transform3D(Basis.IDENTITY, position + casa - para * 2.1 + Vector3.UP * 1.5).looking_at(position + casa + para + Vector3.UP * 1.35))
	elif letra == "C":
		marca.set_meta("olho", Transform3D(Basis.IDENTITY, position + casa + Vector3(0.9, 1.5, 1.2)).looking_at(position + casa + Vector3(-0.5, 0.1, -0.3)))
		dente(casa + Vector3(-0.6, 0, -0.5))
		luz(casa + Vector3(0.2, 1.9, 0.2), Color("ffb870"), 0.7, 4.0)
	else:
		marca.set_meta("olho", Transform3D(Basis.IDENTITY, position + casa + Vector3(0.5, 1.6, 1.2)).looking_at(position + casa + Vector3(0, 0.3, -0.75)))
		arca(casa + Vector3(0, 0, -0.75))
		luz(casa + Vector3(0, 2.0, 0.3), Color("ffb870"), 0.7, 4.0)


# Uma laje lisa encostada na parede, e o desenho colado nela.
func pintura(quadro: int, casa: Vector3, para: Vector3) -> void:
	var onde := Node3D.new()
	onde.position = casa + para * (Regras.QUADRADO / 2 - 0.42)
	onde.rotation.y = atan2(-para.x, -para.z)
	add_child(onde)
	var laje := mapa.bloco(Vector3(2.5, 2.3, 0.5), Vector3(0, 1.25, -0.28), escura(Color("b58a68")), false, onde) as MeshInstance3D
	laje.rotation.z = 0.03
	var tinta := StandardMaterial3D.new()
	tinta.albedo_texture = LETREIROS
	tinta.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tinta.uv1_scale = Vector3(1.0 / 3, 1, 1)
	tinta.uv1_offset = Vector3(quadro / 3.0, 0, 0)
	tinta.roughness = 1.0
	tinta.disable_ambient_light = true
	var folha := QuadMesh.new()
	folha.size = Vector2(2.2, 1.65)
	mapa.alem.forma(folha, Vector3(0, 1.4, -0.015), tinta, onde)
	luz(onde.position + Vector3(0, 1.9, 0) - para * 1.2, Color("ffb870"), 1.0, 3.6)


func dente(onde: Vector3) -> void:
	var osso := escura(Color("d8c8a4"))
	mapa.bloco(Vector3(0.34, 0.2, 0.2), onde + Vector3(0, 0.1, 0), osso, false, self).rotation.y = 0.5
	for i in 4:
		mapa.bloco(Vector3(0.05, 0.07, 0.19), onde + Vector3(0, 0.22, 0) + Vector3(-0.12 + 0.08 * i, 0, 0).rotated(Vector3.UP, 0.5), osso, false, self).rotation.y = 0.5
	for i in 5:  # as costelas que ainda saem do chão
		var costela := TorusMesh.new()
		costela.inner_radius = 0.42 - 0.03 * i
		costela.outer_radius = 0.49 - 0.03 * i
		costela.rings = 20
		costela.ring_segments = 6
		mapa.alem.forma(costela, onde + Vector3(0.2 + 0.05 * i, 0.02, 0.5 + 0.26 * i), osso, self).rotation = Vector3(PI / 2, 0.2, 0)


func arca(onde: Vector3) -> void:
	var ferro := escura(Color("5a4a40"))
	mapa.bloco(Vector3(1.0, 0.5, 0.55), onde + Vector3(0, 0.25, 0), ferro, true, self)
	var tampa: MeshInstance3D = mapa.bloco(Vector3(1.04, 0.08, 0.58), onde + Vector3(0, 0.66, -0.28), ferro, false, self)
	tampa.rotation.x = 1.0
	for x: float in [-0.35, 0.0, 0.35]:
		mapa.bloco(Vector3(0.1, 0.14, 0.04), onde + Vector3(x, 0.38, 0.29), escura(Color("a8824a")), false, self)
	for i in 3:
		mapa.bloco(Vector3(0.16, 0.1, 0.14), onde + Vector3(-0.28 + 0.26 * i, 0.52, 0.05), escura(Color("a89a84")), false, self).rotation.y = i * 0.8


# Pingos do teto, para a gruta ter som.
func gotejar() -> void:
	while is_inside_tree():
		await get_tree().create_timer(randf_range(2.5, 6.0)).timeout
		if is_inside_tree():
			Som.tocar("gota", null, randf_range(0.8, 1.2), -10.0)
