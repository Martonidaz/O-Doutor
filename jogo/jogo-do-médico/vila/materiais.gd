extends RefCounted
# As superfícies do jogo. O relevo e as manchas são ruído calculado, sem foto nenhuma.
# Cada material é feito uma vez e reaproveitado, para a placa de vídeo trabalhar menos.

static var prontos := {}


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
	if nome == "telha" or nome == "pano":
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


static func telha() -> StandardMaterial3D:
	return superficie("telha", Color("a35a38"), 1.2, 1.0, 0.5, Vector3(1, 1, 1))


# Esticada em Y, a mancha vira veio de madeira.
static func madeira(cor: Color) -> StandardMaterial3D:
	return superficie("madeira", cor, 2.5, 0.8, 0.45, Vector3(1, 0.12, 1))


static func pano(cor: Color) -> StandardMaterial3D:
	return superficie("pano", cor, 5.0, 0.35, 0.25)


static func pele(cor: Color) -> StandardMaterial3D:
	var material := superficie("pele", cor, 3.0, 0.12, 0.1)
	material.roughness = 0.6
	return material


static func planta(cor: Color) -> StandardMaterial3D:
	return superficie("planta", cor, 1.5, 0.5, 0.3)
