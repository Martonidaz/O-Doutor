extends RefCounted
# As superfícies do jogo. O relevo e as manchas são ruído calculado, sem foto nenhuma.
# Cada material é feito uma vez e reaproveitado, para a placa de vídeo trabalhar menos.

static var prontos := {}
# O relevo dobra as leituras de textura em cada ponto da tela. O celular fica só com a cor.
static var com_relevo := not OS.has_feature("mobile")


# "escala" é o tamanho do desenho: quanto maior, mais repetições por metro.
static func superficie(nome: String, cor: Color, escala: float, relevo: float, manchas: float, estica := Vector3.ONE) -> StandardMaterial3D:
	var chave := "%s %s" % [nome, cor.to_html()]
	if prontos.has(chave):
		return prontos[chave]
	var material := StandardMaterial3D.new()
	material.albedo_color = cor
	material.roughness = 0.92
	# Triplanar: a textura é projetada pelos três eixos, então serve em qualquer forma.
	material.uv1_triplanar = true
	material.uv1_world_triplanar = nome != "pano" and nome != "pele"
	material.uv1_scale = estica * escala
	material.albedo_texture = textura(nome, false, manchas)
	if com_relevo:
		material.normal_enabled = true
		material.normal_texture = textura(nome, true, manchas)
		material.normal_scale = relevo
	prontos[chave] = material
	return material


static func textura(nome: String, de_relevo: bool, manchas: float) -> NoiseTexture2D:
	var chave := "textura %s %s" % [nome, de_relevo]
	if prontos.has(chave):
		return prontos[chave]
	var ruido := FastNoiseLite.new()
	ruido.seed = hash(nome)
	ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	ruido.frequency = 0.02
	ruido.fractal_octaves = 5
	if nome == "pano":
		ruido.fractal_octaves = 3
	var nova := NoiseTexture2D.new()
	nova.width = 256
	nova.height = 256
	nova.seamless = true
	nova.generate_mipmaps = true
	nova.noise = ruido
	if de_relevo:
		nova.as_normal_map = true
		nova.bump_strength = 6.0
	else:
		# As manchas escurecem a cor: 0.3 vai de 70% a 100% dela.
		var tons := Gradient.new()
		tons.set_color(0, Color.WHITE.darkened(manchas))
		tons.set_color(1, Color.WHITE)
		nova.color_ramp = tons
	prontos[chave] = nova
	return nova


static func areia(cor := Color("c79a63")) -> StandardMaterial3D:
	return superficie("areia", cor, 0.35, 0.7, 0.35)


static func cal(cor: Color) -> StandardMaterial3D:
	return superficie("cal", cor, 0.5, 0.5, 0.22)


# Telha de barro: fileiras de meia-cana. O seno faz a curva de cada telha.
static func telha() -> StandardMaterial3D:
	if prontos.has("telha"):
		return prontos.telha
	var lado := 128
	var cores := Image.create(lado, lado, true, Image.FORMAT_RGB8)
	var alturas := Image.create(lado, lado, true, Image.FORMAT_RGB8)
	var ruido := FastNoiseLite.new()
	ruido.frequency = 0.05
	for x in lado:
		for y in lado:
			var curva := absf(sin(PI * 4 * y / lado))  # quatro fileiras lado a lado
			var degrau := fposmod(4.0 * x / lado, 1.0)  # onde uma telha cobre a outra
			var sorte := fposmod(sin(floorf(4.0 * x / lado) * 12.9 + floorf(4.0 * y / lado) * 78.2) * 43758.5, 1.0)
			var tom := (0.45 + 0.55 * curva) * (0.8 + 0.2 * degrau) * (0.78 + 0.22 * sorte) * (1.0 + 0.15 * ruido.get_noise_2d(x, y))
			cores.set_pixel(x, y, Color(tom, tom, tom))
			var altura := curva * 0.8 + degrau * 0.2
			alturas.set_pixel(x, y, Color(altura, altura, altura))
	alturas.bump_map_to_normal_map(5.0)
	cores.generate_mipmaps()
	alturas.generate_mipmaps()
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("b5623d")
	material.albedo_texture = ImageTexture.create_from_image(cores)
	material.normal_enabled = com_relevo
	material.normal_texture = ImageTexture.create_from_image(alturas)
	material.roughness = 0.9
	material.uv1_triplanar = true
	material.uv1_scale = Vector3.ONE * 0.9
	prontos["telha"] = material
	return material


# Esticada em Y, a mancha vira veio de madeira.
static func madeira(cor: Color) -> StandardMaterial3D:
	return superficie("madeira", cor, 2.5, 0.8, 0.45, Vector3(1, 0.12, 1))


static func pano(cor: Color) -> StandardMaterial3D:
	return superficie("pano", cor, 9.0, 0.2, 0.13)


static func pele(cor: Color) -> StandardMaterial3D:
	var material := superficie("pele", cor, 3.0, 0.12, 0.1)
	material.roughness = 0.6
	return material


static func planta(cor: Color) -> StandardMaterial3D:
	return superficie("planta", cor, 1.5, 0.5, 0.3)
