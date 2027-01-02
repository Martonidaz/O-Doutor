extends RefCounted
# As superfícies da versão do Unreal: reboco, taipa, madeira, barro, pano e chão, com 1024 pontos de lado.
# Nenhuma é foto. Cada uma é ruído calculado, com as marcas que o tempo deixa: trinca, mancha, veio, pedrisco.
# Elas entram no lugar das de vila/materiais.gd antes de a vila ser montada. Para o jogo, são as mesmas tintas.

const Materiais = preload("res://vila/materiais.gd")
const LADO := 1024


static func preparar() -> void:
	guardar("areia", chao())
	guardar("cal", reboco())
	guardar("madeira", madeira())
	guardar("pano", pano())
	guardar("planta", simples(0.03, 0.35, 11))
	guardar("barro", simples(0.05, 0.4, 12))
	guardar("taipa", taipa())
	guardar("rocha", rocha())


# "feito" são dois desenhos: a cor e a altura de cada ponto. Da altura sai o relevo, que diz para onde a luz rebate.
static func guardar(nome: String, feito: Array) -> void:
	var cores: Image = feito[0]
	var alturas: Image = feito[1]
	alturas.convert(Image.FORMAT_RGB8)
	alturas.bump_map_to_normal_map(feito[2])
	Materiais.prontos["textura %s false" % nome] = ImageTexture.create_from_image(cores)
	Materiais.prontos["textura %s true" % nome] = ImageTexture.create_from_image(alturas)


# Um desenho de ruído que emenda nas quatro beiras. Cada ponto vai de 0 a 255.
static func ruido(tipo: int, frequencia: float, semente: int, oitavas := 5, retorno := -1) -> PackedByteArray:
	var novo := FastNoiseLite.new()
	novo.noise_type = tipo
	novo.seed = semente
	novo.frequency = frequencia
	novo.fractal_octaves = oitavas
	if oitavas == 1:
		novo.fractal_type = FastNoiseLite.FRACTAL_NONE
	if retorno >= 0:
		novo.cellular_return_type = retorno
	return novo.get_seamless_image(LADO, LADO).get_data()


static func montar(cores: PackedByteArray, alturas: PackedByteArray, forca: float) -> Array:
	return [Image.create_from_data(LADO, LADO, false, Image.FORMAT_RGB8, cores), Image.create_from_data(LADO, LADO, false, Image.FORMAT_L8, alturas), forca]


static func por(cores: PackedByteArray, i: int, tom: float, r := 1.0, g := 1.0, b := 1.0) -> void:
	cores[i * 3] = clampi(int(tom * r * 255), 0, 255)
	cores[i * 3 + 1] = clampi(int(tom * g * 255), 0, 255)
	cores[i * 3 + 2] = clampi(int(tom * b * 255), 0, 255)


static func vazios() -> Array[PackedByteArray]:
	var cores := PackedByteArray()
	cores.resize(LADO * LADO * 3)
	var alturas := PackedByteArray()
	alturas.resize(LADO * LADO)
	return [cores, alturas]


static func simples(frequencia: float, manchas: float, semente: int) -> Array:
	var a := ruido(FastNoiseLite.TYPE_SIMPLEX_SMOOTH, frequencia, semente)
	var v := vazios()
	for i in LADO * LADO:
		por(v[0], i, 1.0 - manchas * (1.0 - a[i] / 255.0))
		v[1][i] = a[i]
	return montar(v[0], v[1], 3.0)


# Terra batida: manchas largas, grão fino e pedrisco solto. Cada pedra é uma célula do ruído celular.
static func chao() -> Array:
	var manchas := ruido(FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 0.004, 1, 3)
	var grao := ruido(FastNoiseLite.TYPE_SIMPLEX, 0.09, 2, 4)
	var perto := ruido(FastNoiseLite.TYPE_CELLULAR, 0.045, 3, 1, FastNoiseLite.RETURN_DISTANCE)
	var qual := ruido(FastNoiseLite.TYPE_CELLULAR, 0.045, 3, 1, FastNoiseLite.RETURN_CELL_VALUE)
	var v := vazios()
	for i in LADO * LADO:
		var tom := 0.72 + 0.2 * (manchas[i] / 255.0) + 0.16 * (grao[i] / 255.0 - 0.5)
		var alto := 90.0 + 50.0 * (grao[i] / 255.0) + 30.0 * (manchas[i] / 255.0)
		if qual[i] > 205 and perto[i] < 60:  # só uma célula em cinco tem pedra
			var redondo := 1.0 - perto[i] / 60.0
			tom = lerpf(tom * 0.75, 0.95 if qual[i] % 2 else 0.62, minf(redondo * 3.0, 1.0))
			alto += 90.0 * sqrt(redondo)
			por(v[0], i, tom, 0.95, 0.97, 1.0)
		else:
			por(v[0], i, tom, 1.0, 0.985, 0.96)
		v[1][i] = clampi(int(alto), 0, 255)
	return montar(v[0], v[1], 4.0)


# Cal sobre barro, passada à mão muitas vezes: ondas da colher, trincas, mancha de chuva e, aqui e ali, o barro aparecendo.
static func reboco() -> Array:
	var largo := ruido(FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 0.005, 21, 4)
	var fino := ruido(FastNoiseLite.TYPE_SIMPLEX, 0.06, 22, 4)
	var trinca := ruido(FastNoiseLite.TYPE_CELLULAR, 0.008, 23, 1, FastNoiseLite.RETURN_DISTANCE2_SUB)
	var falha := ruido(FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 0.011, 24, 5)
	var v := vazios()
	for i in LADO * LADO:
		var tom := 0.86 + 0.12 * (largo[i] / 255.0) + 0.06 * (fino[i] / 255.0 - 0.5)
		var alto := 130.0 + 60.0 * (largo[i] / 255.0) + 26.0 * (fino[i] / 255.0)
		if trinca[i] < 5 and largo[i] > 120:
			tom *= 0.66
			alto -= 40.0
		if falha[i] > 214:  # caiu a casca: o barro é mais fundo e mais escuro
			var fundo := minf((falha[i] - 214) / 8.0, 1.0)
			por(v[0], i, tom * lerpf(1.0, 0.72, fundo), 1.0, lerpf(1.0, 0.8, fundo), lerpf(1.0, 0.6, fundo))
			alto -= 55.0 * fundo
		else:
			por(v[0], i, tom)
		v[1][i] = clampi(int(alto), 0, 255)
	return montar(v[0], v[1], 3.0)


# Taipa de mão sem reboco: barro socado numa grade de varas. Seco, ele racha, e as varas marcam a parede.
static func taipa() -> Array:
	var largo := ruido(FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 0.009, 31, 5)
	var fino := ruido(FastNoiseLite.TYPE_SIMPLEX, 0.08, 32, 4)
	var racha := ruido(FastNoiseLite.TYPE_CELLULAR, 0.017, 33, 1, FastNoiseLite.RETURN_DISTANCE2_SUB)
	var v := vazios()
	for y in LADO:
		for x in LADO:
			var i := y * LADO + x
			var torto := (largo[i] - 128) * 0.14
			var vara := pow(maxf(cos(TAU * (x + torto) / 256.0), cos(TAU * (y + torto) / 204.8)), 24.0)  # uma a cada meio metro, outra a cada 40 centímetros
			var tom := 0.7 + 0.22 * (largo[i] / 255.0) + 0.2 * (fino[i] / 255.0 - 0.5) - 0.12 * vara
			var alto := 90.0 + 70.0 * (largo[i] / 255.0) + 40.0 * (fino[i] / 255.0) + 35.0 * vara
			if racha[i] < 11:
				tom *= 0.55
				alto -= 70.0
			por(v[0], i, tom, 1.0, 0.97, 0.92)
			v[1][i] = clampi(int(alto), 0, 255)
	return montar(v[0], v[1], 5.0)


# Tábua velha: veio fino e comprido, e a tinta gasta onde a mão passa.
# A tinta do jogo já estica este desenho oito vezes na altura, então aqui o veio pode ser um ruído comum.
static func madeira() -> Array:
	var veio := ruido(FastNoiseLite.TYPE_SIMPLEX, 0.035, 41, 5)
	var largo := ruido(FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 0.006, 42, 3)
	var v := vazios()
	for i in LADO * LADO:
		var fibra := absf(veio[i] / 127.5 - 1.0)  # perto de zero é o sulco do veio
		var tom := 0.55 + 0.4 * minf(fibra * 2.2, 1.0) + 0.14 * (largo[i] / 255.0 - 0.5)
		var gasto := clampf((largo[i] - 190) / 30.0, 0.0, 1.0)
		por(v[0], i, tom * lerpf(1.0, 1.15, gasto))
		v[1][i] = clampi(int(70 + 150 * minf(fibra * 2.2, 1.0)), 0, 255)
	return montar(v[0], v[1], 3.0)


# Algodão grosso de tear: um fio por cima, um por baixo.
static func pano() -> Array:
	var largo := ruido(FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 0.006, 51, 4)
	var v := vazios()
	for y in LADO:
		for x in LADO:
			var i := y * LADO + x
			var fio := absf(sin(PI * x / 16.0)) if (x / 16 + y / 16) % 2 else absf(sin(PI * y / 16.0))
			por(v[0], i, 0.78 + 0.1 * fio + 0.12 * (largo[i] / 255.0))
			v[1][i] = int(90 + 120 * fio)
	return montar(v[0], v[1], 1.5)


# Granito exposto: grão salpicado, líquen claro e o escorrido escuro da chuva.
static func rocha() -> Array:
	var largo := ruido(FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 0.008, 61, 5)
	var grao := ruido(FastNoiseLite.TYPE_SIMPLEX, 0.2, 62, 2)
	var racha := ruido(FastNoiseLite.TYPE_CELLULAR, 0.009, 63, 1, FastNoiseLite.RETURN_DISTANCE2_SUB)
	var v := vazios()
	for i in LADO * LADO:
		var tom := 0.6 + 0.35 * (largo[i] / 255.0) + 0.22 * (grao[i] / 255.0 - 0.5)
		var alto := 60.0 + 140.0 * (largo[i] / 255.0) + 30.0 * (grao[i] / 255.0)
		if racha[i] < 7:
			tom *= 0.5
			alto -= 60.0
		por(v[0], i, tom)
		v[1][i] = clampi(int(alto), 0, 255)
	return montar(v[0], v[1], 5.0)
