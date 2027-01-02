extends RefCounted
# O rosto esculpido. Antes a cabeça era uma bola com outra bola no queixo, e todo mundo tinha a mesma cara.
# Agora ela é uma pele só: um perfil dá a largura e a fundura em cada altura, e pequenos morros e covas
# (a curva do sino, e^(-d²)) fazem sobrancelha, órbita, nariz, maçã, boca e queixo. Os números de cada
# pessoa vêm de vila/tracos.gd, e por isso não há dois rostos iguais.

const MEIO := Vector3(0, 0.16, 0)  # o centro da cabeça, a partir da base do pescoço

# O perfil, de cima para baixo: a altura e, em cada uma, metade da largura, quanto vai para a frente e para trás.
const ALTURAS: Array[float] = [0.35, 0.338, 0.305, 0.262, 0.215, 0.185, 0.14, 0.10, 0.06, 0.02, -0.012, -0.03]
const PERFIL: Array[Vector3] = [
	Vector3(0.0, 0.0, 0.0), Vector3(0.07, 0.066, 0.082), Vector3(0.122, 0.116, 0.136), Vector3(0.15, 0.146, 0.163),
	Vector3(0.156, 0.155, 0.17), Vector3(0.156, 0.152, 0.17), Vector3(0.152, 0.15, 0.158), Vector3(0.141, 0.145, 0.134),
	Vector3(0.121, 0.138, 0.104), Vector3(0.084, 0.132, 0.072), Vector3(0.052, 0.108, 0.05), Vector3(0.0, 0.03, 0.02)]

const NADA := {}  # um só, para não criar um dicionário a cada pergunta: um rosto faz vinte mil
static var detalhe := 1  # 2 é para quem tem placa de sobra: a versão do Unreal


static func sino(d: float, largo: float) -> float:
	return exp(-pow(d / largo, 2.0))


# Um traço da pessoa, de -1 a 1. Zero é o rosto médio.
static func traco(f: Dictionary, nome: String) -> float:
	return f.get("tracos", NADA).get(nome, 0.0)


# A altura "de fábrica": desfaz o rosto comprido ou curto, para achar o olho no lugar do olho.
static func medida(f: Dictionary, y: float) -> float:
	return (y - MEIO.y) / f.get("comprido", 1.0) + MEIO.y


# Quanto de um sinal da doença esta pessoa mostra hoje (regras/quadro.gd). Zero é quem está bom.
static func mal(f: Dictionary, qual: String) -> float:
	return f.get("quadro", NADA).get(qual, 0.0)


static func no_rosto(f: Dictionary, y: float) -> float:
	return (y - MEIO.y) * f.get("comprido", 1.0) + MEIO.y


static func perfil(f: Dictionary, y: float) -> Vector3:
	var h := clampf(medida(f, y), ALTURAS[-1], ALTURAS[0])
	var i := 0
	while i < ALTURAS.size() - 2 and h < ALTURAS[i + 1]:
		i += 1
	var t := (ALTURAS[i] - h) / (ALTURAS[i] - ALTURAS[i + 1])
	var p := PERFIL[i].cubic_interpolate(PERFIL[i + 1], PERFIL[maxi(i - 1, 0)], PERFIL[mini(i + 2, PERFIL.size() - 1)], t)
	p = p.max(Vector3.ZERO)
	var queixo: float = f.get("queixo", 1.0)
	p.x *= f.get("rosto", 1.0) * (1.0 + 0.07 * traco(f, "testa") * sino(h - 0.275, 0.04)
		+ 0.06 * traco(f, "macas") * sino(h - 0.145, 0.03)
		+ (0.14 * traco(f, "mandibula") - (0.06 if f.dela else 0.0) - 0.08 * f.crianca) * sino(h - 0.065, 0.04)
		+ (1.6 * (queixo - 1.0) + 0.16 * traco(f, "queixo_largo")) * sino(h - 0.012, 0.035))
	p.y += 0.013 * traco(f, "queixo_frente") * sino(h - 0.018, 0.035) + 0.008 * traco(f, "testa_frente") * sino(h - 0.27, 0.04)
	p.y += 0.016 * maxf(0.0, traco(f, "papada")) * sino(h + 0.012, 0.022)
	return p


# Onde ficam os olhos e a boca desta pessoa.
static func olho(f: Dictionary, lado: float) -> Vector2:
	return Vector2((0.061 + 0.007 * traco(f, "olho_longe")) * lado, no_rosto(f, 0.188 + 0.006 * traco(f, "olho_alto") + 0.0035 * traco(f, "torto") * lado))


static func boca(f: Dictionary) -> float:
	return no_rosto(f, 0.088 + 0.006 * traco(f, "boca_alta"))


static func ponta_do_nariz(f: Dictionary) -> float:
	return 0.137 + 0.008 * traco(f, "nariz_ponta")


# Quanto a pele sobe ou desce em cada ponto da frente, em metros.
static func relevo(f: Dictionary, x: float, y: float) -> float:
	var h := medida(f, y)
	if h > 0.262 or h < -0.02:
		return 0.0
	var lado := signf(x)
	var ax := absf(x)
	var r := (0.005 + 0.005 * traco(f, "arco") - (0.003 if f.dela else 0.0)) * sino(ax - 0.055, 0.042) * sino(h - 0.222, 0.014)
	# A órbita: a cova onde mora o olho.
	var o := olho(f, lado if lado != 0 else 1.0)
	r -= (0.013 + 0.005 * traco(f, "olho_fundo")) * sino(x - o.x, 0.031) * sino(y - o.y, 0.019)
	# O nariz: sobe da raiz até a ponta, e cai de uma vez para o lábio.
	var largo: float = f.get("nariz", 1.0)
	var raiz := 0.214
	var ponta := ponta_do_nariz(f)
	var altura_da_ponta: float = 0.033 + 0.011 * traco(f, "nariz_frente") - 0.008 * f.crianca - (0.003 if f.dela else 0.0)
	var desce := clampf((raiz - h) / (raiz - ponta), 0.0, 1.0)
	var eixo: float = 0.009 * traco(f, "nariz_torto") * desce
	var alto := lerpf(0.003 + 0.005 * (traco(f, "nariz_ponte") + 0.4), altura_da_ponta, pow(desce, 1.2)) + 0.009 * traco(f, "nariz_dorso") * sin(PI * minf(desce * 1.15, 1.0))
	if h < ponta:
		alto *= smoothstep(0.02, 0.0, ponta - h)
	elif h > raiz:
		alto *= smoothstep(0.02, 0.0, h - raiz)
	r += alto * sino(x - eixo, lerpf(0.0125, 0.0165 * lerpf(1.0, largo, 0.8), desce))
	r += 0.015 * sino(absf(x - eixo) - 0.0205 * largo * (1.0 + 0.14 * traco(f, "nariz_asas")), 0.0105) * sino(h - ponta + 0.006, 0.0115)
	# A boca: dois morrinhos e um vinco no meio. O vinco sobe nos cantos de quem ri à toa.
	var larga := 0.045 + 0.01 * traco(f, "boca_larga")
	var vinco := boca(f) + canto(f, x, larga)
	var dentro := smoothstep(1.2, 0.75, ax / larga)
	var labios := 0.0075 + 0.0045 * traco(f, "labios")
	r += labios * dentro * (sino(y - vinco - 0.008, 0.0068) + 1.15 * sino(y - vinco + 0.0095, 0.008)) - 0.006 * dentro * sino(y - vinco, 0.0036)
	# Maçãs, bochechas, queixo e, nos mais velhos, o sulco que desce do nariz.
	r += (0.003 + 0.007 * traco(f, "macas")) * sino(ax - 0.094, 0.03) * sino(h - 0.15, 0.02)
	r += (0.009 * traco(f, "bochecha") + 0.006 * f.crianca) * sino(ax - 0.084, 0.032) * sino(h - 0.108, 0.03)
	r += 0.007 * sino(x, 0.032) * sino(h - 0.022, 0.017)
	if traco(f, "covinha") > 0.55:
		r -= 0.006 * sino(x, 0.0065) * sino(h - 0.02, 0.014)
	if f.get("rugas", false):
		r -= 0.0045 * sino(ax - lerpf(0.034, 0.062, clampf((0.128 - h) / 0.055, 0.0, 1.0)), 0.0055) * smoothstep(0.065, 0.08, h) * smoothstep(0.14, 0.125, h)
		r -= 0.003 * sino(ax - 0.088, 0.03) * sino(h - 0.1, 0.02)
	return r


# Quanto o canto da boca sobe (ou cai) em cada ponto, e a boca torta de quem nasceu assim.
static func canto(f: Dictionary, x: float, larga: float) -> float:
	return 0.011 * traco(f, "sorriso") * pow(x / larga, 2.0) + 0.0035 * traco(f, "torto") * x / larga


# O ponto do rosto em (x, y), visto de frente.
static func frente(f: Dictionary, x: float, y: float, folga := 0.0) -> Vector3:
	var p := perfil(f, y)
	return Vector3(x, y, p.y * sqrt(maxf(0.0, 1.0 - pow(x / maxf(p.x, 0.001), 2.0))) + relevo(f, x, y) + folga)


# --- A cor de cada ponto -----------------------------------------------------

# A pele não é uma tinta só. O sol escurece o nariz e as maçãs, o chapéu guarda a testa, o sangue aparece no lábio.
static func cor(f: Dictionary, x: float, y: float, z: float) -> Color:
	var h := medida(f, y)
	var pele: Color = f.pele
	var ax := absf(x)
	var na_frente := smoothstep(-0.02, 0.06, z)
	var sol: float = traco(f, "sol")
	var queimada := sol * (0.45 + 0.55 * maxf(sino(x, 0.03) * sino(h - 0.15, 0.035), sino(ax - 0.085, 0.04) * sino(h - 0.15, 0.03)))
	var c := pele.lerp(f.queimado, queimada)
	if f.de_chapeu or f.has("lenco"):
		# A linha do chapéu: dali para cima o sol nunca chegou.
		c = c.lerp(f.guardada, 0.85 * sol * smoothstep(0.236, 0.248, h))
	if z < -0.07 and not f.has("quadro"):
		return c  # da orelha para trás não há lábio, olho, barba nem marca
	c = c.lerp(pele.lerp(Color("a8402c"), 0.3), 0.35 * sino(ax - 0.088, 0.035) * sino(h - 0.125, 0.028) * na_frente * f.pele_clara)
	var o := olho(f, signf(x) if x != 0 else 1.0)
	c = c.darkened(clampf(0.12 + 0.3 * maxf(0.0, traco(f, "olheira")), 0.0, 0.5) * sino(x - o.x, 0.034) * sino(y - o.y + 0.006, 0.02) * na_frente)
	# O lábio.
	var larga := 0.045 + 0.01 * traco(f, "boca_larga")
	var vinco := boca(f) + canto(f, x, larga)
	var labio := smoothstep(1.05, 0.85, ax / larga) * na_frente * smoothstep(0.019 + 0.004 * traco(f, "labios"), 0.011, absf(y - vinco + 0.001))
	var boca_dele := pele.lerp(Color("8a2f2c"), 0.42).darkened(0.1)
	if f.has("quadro"):
		# A febre acende as maçãs; o resfriado, a ponta do nariz; a falta de ar deixa azul em volta da boca.
		c = c.lerp(Color("b8382c").darkened(0.45 * (1.0 - pele.v)), 0.5 * clampf(mal(f, "rubor"), 0.0, 1.0) * sino(ax - 0.085, 0.045) * sino(h - 0.14, 0.035) * na_frente)
		c = c.lerp(Color("c0392f").darkened(0.45 * (1.0 - pele.v)), 0.62 * clampf(mal(f, "nariz_vermelho"), 0.0, 1.0) * sino(x, 0.032) * sino(h - 0.136, 0.022) * na_frente)
		c = c.lerp(Color("4f5a78").darkened(0.4 * (1.0 - pele.v)), 0.4 * clampf(mal(f, "azulado"), 0.0, 1.0) * sino(x, 0.07) * sino(y - vinco, 0.032) * na_frente)
		c = c.lerp(Color("b04038").darkened(0.4 * (1.0 - pele.v)), 0.4 * clampf(mal(f, "olho_vermelho"), 0.0, 1.0) * sino(x - o.x, 0.036) * sino(y - o.y, 0.02) * na_frente)
		boca_dele = boca_dele.lerp(Color("56608a"), 0.6 * clampf(mal(f, "azulado"), 0.0, 1.0)).lerp(Color("c9b0a0").darkened(0.5 * (1.0 - pele.v)), 0.6 * clampf(maxf(mal(f, "labio_seco"), mal(f, "palidez") * 0.8), 0.0, 1.0))
		if mal(f, "manchas") > 0.0:  # roxas no escorbuto, claras no mal de Lázaro
			var onda := sin(x * 71.0 + 1.3) * sin(h * 63.0 + 0.4) + 0.4 * sin(x * 133.0 + h * 97.0)
			var tinta := Color("e3b49a").darkened(0.35 * (1.0 - pele.v)) if f.quadro.doenca == "lazaro" else pele.lerp(Color("5a2440"), 0.6)
			c = c.lerp(tinta, 0.6 * clampf(mal(f, "manchas"), 0.0, 1.0) * smoothstep(0.62, 0.85, onda))
	c = c.lerp(boca_dele, 0.85 * labio)
	c = c.lerp(Color("7c0f14"), clampf(mal(f, "gengiva"), 0.0, 1.0) * 0.9 * smoothstep(1.0, 0.8, ax / larga) * na_frente * sino(y - vinco + 0.003, 0.0055))
	c = c.darkened(0.6 * smoothstep(1.0, 0.85, ax / larga) * na_frente * sino(y - vinco, 0.0026))
	# As narinas.
	c = c.darkened(0.55 * sino(ax - 0.0125 * f.get("nariz", 1.0), 0.0065) * sino(h - ponta_do_nariz(f) + 0.0155, 0.005) * na_frente)
	if f.get("barba", "") == "por_fazer":
		c = c.lerp(f.cabelo_cor, 0.3 * smoothstep(0.125, 0.1, h) * (1.0 - labio) * smoothstep(-0.06, 0.02, z))
	elif not f.dela and f.crianca < 0.1 and f.get("barba", "limpa") in ["limpa", "bigode", "bigodao", "costeletas"]:
		c = c.lerp(f.cabelo_cor, 0.1 * smoothstep(0.115, 0.09, h) * (1.0 - labio) * smoothstep(-0.06, 0.02, z))
	for marca: Array in f.get("tracos", {}).get("marcas", []):
		c = manchar(f, marca, c, x, h, z)
	return c


# As marcas que são só cor: queimadura, vitiligo, pano da gravidez, manchas da idade.
static func manchar(f: Dictionary, marca: Array, c: Color, x: float, h: float, z: float) -> Color:
	var lado: float = marca[1]
	var onda := 0.006 * sin(x * 190.0 + lado) + 0.005 * sin(h * 230.0)  # a borda de uma mancha nunca é lisa
	match marca[0]:
		"queimadura":
			var d := Vector2(x - 0.11 * lado, h - 0.11).length() + onda
			return c.lerp(Color(f.pele).lerp(Color("c46a58"), 0.55).lightened(0.08), 0.8 * smoothstep(0.066, 0.05, d) * smoothstep(-0.07, -0.02, z))
		"vitiligo":
			var d := minf(Vector2(x - 0.07 * lado, h - 0.215).length() * 1.1, Vector2(x + 0.03 * lado, h - 0.055).length()) + onda
			return c.lerp(Color("e6c8b0"), 0.85 * smoothstep(0.045, 0.036, d) * smoothstep(0.0, 0.05, z))
		"melasma":
			var d := sino(absf(x) - 0.08, 0.03) * sino(h - 0.15 + onda, 0.016) + 0.7 * sino(x, 0.05) * sino(h - 0.245, 0.014)
			return c.darkened(0.3 * clampf(d * 1.4, 0.0, 1.0) * smoothstep(0.0, 0.05, z))
		"nascenca":  # a mancha cor de vinho, de nascença
			var d := Vector2((x - 0.075 * lado) * 0.9, (h - 0.2) * 0.75).length() + onda
			return c.lerp(Color(f.pele).lerp(Color("7c2a3a"), 0.6), 0.75 * smoothstep(0.052, 0.042, d) * smoothstep(0.0, 0.05, z))
	return c


# --- A forma -----------------------------------------------------------------

static func esculpir(m: RefCounted, f: Dictionary) -> void:
	var colunas := 26 if detalhe == 1 else 72
	var linhas := 20 if detalhe == 1 else 54
	var de := no_rosto(f, ALTURAS[0])
	var ate := no_rosto(f, ALTURAS[-1])
	var lugares := PackedVector3Array()
	for i in linhas + 1:
		var y := lerpf(de, ate, float(i) / linhas)
		var p := perfil(f, y)
		for j in colunas + 1:
			# As colunas se juntam na frente, onde está o que se olha: o cubo espalha as de trás.
			var t := 2.0 * j / colunas - 1.0
			var angulo := PI * (0.5 * t + 0.5 * t * t * t)
			var x := p.x * sin(angulo)
			var c := cos(angulo)
			lugares.append(Vector3(x, y, p.y * c + relevo(f, x, y) * smoothstep(0.0, 0.3, c) if c > 0 else p.z * c))
	var base: int = m.pontos.size()
	for i in linhas + 1:
		for j in colunas + 1:
			var aqui := i * (colunas + 1) + j
			var antes := aqui - 1 if j > 0 else aqui + colunas - 1
			var depois := aqui + 1 if j < colunas else aqui - colunas + 1
			var normal := (lugares[mini(i + 1, linhas) * (colunas + 1) + j] - lugares[maxi(i - 1, 0) * (colunas + 1) + j]).cross(lugares[depois] - lugares[antes])
			if normal.length_squared() < 1e-12:
				normal = Vector3.UP if i < linhas / 2 else Vector3.DOWN
			var lugar := lugares[aqui]
			m.ponto(lugar, normal.normalized(), cor(f, lugar.x, lugar.y, lugar.z))
	m.costurar(base, linhas, colunas)


# --- Cabelo ------------------------------------------------------------------

# A linha do cabelo: a altura em que ele começa, para cada volta da cabeça (0 é a frente, PI é a nuca).
const VOLTAS: Array[float] = [0.0, 0.55, 0.95, 1.2, 1.36, 1.5, 1.95, 2.4, 3.1416]
const LINHA: Array[float] = [0.288, 0.284, 0.262, 0.215, 0.15, 0.178, 0.165, 0.07, 0.03]


# O lenço amarrado cobre as orelhas, e o véu da freira só deixa o rosto.
const LENCO: Array[float] = [0.272, 0.268, 0.246, 0.19, 0.13, 0.09, 0.05, 0.03, 0.0]
const VEU: Array[float] = [0.262, 0.256, 0.226, 0.15, 0.07, 0.03, 0.0, -0.01, -0.02]


static func linha_do_cabelo(f: Dictionary, angulo: float, calvo: bool, linha := LINHA) -> float:
	var a := absf(angulo)
	var i := 0
	while i < VOLTAS.size() - 2 and a > VOLTAS[i + 1]:
		i += 1
	var h := lerpf(linha[i], linha[i + 1], clampf((a - VOLTAS[i]) / (VOLTAS[i + 1] - VOLTAS[i]), 0.0, 1.0))
	if linha != LINHA:
		return h
	h += 0.014 * traco(f, "cabelo_alto") * smoothstep(1.3, 0.7, a) + 0.004 * traco(f, "torto") * sin(angulo * 2.0)
	if f.get("rugas", false) and not f.dela:  # as entradas
		h += 0.03 * sino(a - 0.62, 0.3)
	if f.dela:
		h += 0.02 * sino(a - 1.36, 0.12)  # sem costeleta
	return maxf(h, 0.4 * smoothstep(1.35, 1.1, a)) if calvo else h


# O cabelo nasce da própria cabeça: a mesma pele, um pouco mais grossa dali para trás.
static func touca(m: RefCounted, f: Dictionary, tinta: Color, grosso: float, calvo := false, linha := LINHA, crespo := false) -> void:
	var colunas := 26 if detalhe == 1 else 100
	var linhas := 18 if detalhe == 1 else 44
	var de := no_rosto(f, ALTURAS[0])
	var de_pano := linha != LINHA
	var ate := no_rosto(f, -0.02 if de_pano else 0.0)
	var base: int = m.pontos.size()
	var lugares := PackedVector3Array()
	var cores := PackedColorArray()
	for i in linhas + 1:
		var y := lerpf(de, ate, float(i) / linhas)
		var p := perfil(f, y)
		var h := medida(f, y)
		for j in colunas + 1:
			var angulo := PI * (2.0 * j / colunas - 1.0)
			# O fio nasce rente e engrossa para trás; o pano tem a beirada inteira.
			var acima := h - linha_do_cabelo(f, angulo, calvo, linha)
			var dentro := smoothstep(-0.004, 0.006, acima) * (1.0 if de_pano else 0.3 + 0.7 * smoothstep(0.0, 0.06, acima) if not crespo else 0.22 + 0.78 * smoothstep(0.0, 0.16, acima)) * (smoothstep(0.31, 0.27, h) if calvo else 1.0)
			# Os fios: um sobe e desce miúdo, que só se vê com detalhe.
			var fio := sin(angulo * 58.0 + 7.0 * sin(h * 24.0)) * sin(angulo * 23.0 + h * 40.0) if detalhe > 1 and not de_pano else 0.0
			if crespo:  # os cachos miúdos: carocinhos em fileiras desencontradas
				fio = (absf(sin(angulo * 15.0 + 1.5 * sin(h * 31.0)) * sin(h * 74.0 + 2.0 * sin(angulo * 9.0))) * 2.0 - 1.0) * (1.0 if detalhe > 1 else 0.0)
			var para_fora := lerpf(-0.012, grosso * (1.0 + 0.12 * fio), dentro)
			var c := cos(angulo)
			var direcao := Vector3(sin(angulo), 0.0, c)
			var cheio := Vector3(p.x * direcao.x, y, (p.y if c > 0 else p.z) * c)
			lugares.append(cheio + (cheio - MEIO).normalized() * para_fora)
			cores.append(tinta.lightened(0.05 + 0.07 * fio) if fio > 0 else tinta.darkened(-0.22 * fio))
	for i in linhas + 1:
		for j in colunas + 1:
			var aqui := i * (colunas + 1) + j
			var antes := aqui - 1 if j > 0 else aqui + colunas - 1
			var depois := aqui + 1 if j < colunas else aqui - colunas + 1
			var normal := (lugares[mini(i + 1, linhas) * (colunas + 1) + j] - lugares[maxi(i - 1, 0) * (colunas + 1) + j]).cross(lugares[depois] - lugares[antes])
			m.ponto(lugares[aqui], normal.normalized() if normal.length_squared() > 1e-12 else Vector3.UP, cores[aqui])
	m.costurar(base, linhas, colunas)


# --- Olhos -------------------------------------------------------------------

# Um pedaço de casca de bola. Serve de pálpebra: a beirada é a curva que abre o olho.
static func casca(m: RefCounted, centro: Vector3, raio: float, de: Callable, ate: Callable, tinta: Color, lados: int, aneis := 2) -> void:
	var base: int = m.pontos.size()
	for i in aneis + 1:
		for j in lados + 1:
			var volta := lerpf(-1.45, 1.45, float(j) / lados)
			var sobe := lerpf(de.call(volta), ate.call(volta), float(i) / aneis)
			var direcao := Vector3(sin(volta) * cos(sobe), sin(sobe), cos(volta) * cos(sobe))
			m.ponto(centro + direcao * raio, direcao, tinta)
	m.costurar(base, aneis, lados)


# A íris e a pupila são moedas coladas na bola do olho.
static func moeda(m: RefCounted, centro: Vector3, raio: float, abertura: float, olhar: Vector2, dentro: Color, fora: Color, lados: int) -> void:
	var giro := Basis.from_euler(Vector3(-olhar.y, olhar.x, 0))
	var base: int = m.pontos.size()
	m.ponto(centro + giro * Vector3(0, 0, raio), giro * Vector3(0, 0, 1), dentro)
	for j in lados + 1:
		var volta := TAU * j / lados
		var direcao := giro * Vector3(sin(volta) * sin(abertura), cos(volta) * sin(abertura), cos(abertura))
		m.ponto(centro + direcao * raio, direcao, fora)
	for j in lados:
		m.indices.append_array([base, base + 1 + j, base + 2 + j])


static func olhos(m: RefCounted, f: Dictionary) -> void:
	var lados := 8 if detalhe == 1 else 20
	var cego := 0.0
	for marca: Array in f.get("tracos", {}).get("marcas", []):
		if marca[0] == "olho_branco":
			cego = marca[1]
	for lado: float in [-1.0, 1.0]:
		var o := olho(f, lado)
		var raio: float = 0.0285 * (1.0 + 0.1 * traco(f, "olho_tamanho") + 0.16 * f.crianca + (0.05 if f.dela else 0.0))
		var centro := frente(f, o.x, o.y) - Vector3(0, 0, raio * 0.72)
		var branco := Color("e9e2d6").lerp(Color("d8b43a"), 0.6 * clampf(mal(f, "olho_amarelo"), 0.0, 1.0)).lerp(Color("cf6a5a"), 0.5 * clampf(mal(f, "olho_vermelho"), 0.0, 1.0))
		m.bola(centro, Vector3.ONE * raio, branco, lados, lados / 2 + 1)
		var iris := Color(f.get("olhos", "2a1a12"))
		var olhar := Vector2(-0.05 * lado, 0.0)
		if cego == lado:
			iris = Color("b9c4c8")
		moeda(m, centro, raio * 1.012, 0.5, olhar, iris.lightened(0.18), iris.darkened(0.25), 10 if detalhe == 1 else 24)
		moeda(m, centro, raio * 1.03, 0.22, olhar, Color("0b0909") if cego != lado else Color("dfe4e4"), Color("0b0909") if cego != lado else Color("c6cfd1"), 8 if detalhe == 1 else 20)
		if detalhe > 1:  # o brilho, sempre do lado do sol
			moeda(m, centro, raio * 1.045, 0.06, olhar + Vector2(0.14, 0.16), Color.WHITE, Color.WHITE, 8)
		# A pálpebra de cima desce com o cansaço; a de baixo sobe com o sol na cara.
		var caida: float = f.get("palpebra", 0.35)
		var cima := lerpf(0.52, 0.16, clampf(caida + 0.12 * traco(f, "torto") * lado, 0.0, 1.0))
		var baixo := 0.3 - 0.1 * traco(f, "sol") + 0.05 * traco(f, "olho_tamanho")
		var puxa := 0.16 * traco(f, "olho_canto") * lado
		var pele: Color = Color(f.pele).lerp(f.queimado, 0.5 * traco(f, "sol"))
		casca(m, centro, raio * 1.09, func(_v: float) -> float: return 1.35, func(v: float) -> float: return cima * cos(v * 0.95) + puxa * sin(v), pele.darkened(0.1), lados)
		casca(m, centro, raio * 1.07, func(v: float) -> float: return -baixo * cos(v * 0.95) + puxa * sin(v), func(_v: float) -> float: return -1.3, pele.darkened(0.06), lados)
		# A beirada de cima é escura: são os cílios.
		casca(m, centro, raio * 1.115, func(v: float) -> float: return cima * cos(v * 0.95) + puxa * sin(v) + 0.07, func(v: float) -> float: return cima * cos(v * 0.95) + puxa * sin(v) - (0.03 if f.dela else 0.0), pele.darkened(0.72), lados, 1)


static func sobrancelhas(m: RefCounted, f: Dictionary) -> void:
	var grossa: float = f.get("sobrancelha", 0.8 if f.dela else 1.15) * (1.0 + 0.35 * traco(f, "sobrancelha_grossa"))
	var tilt: float = f.get("cenho", 0.0)  # positivo é bravo, negativo é triste
	var pelo: Color = Color(f.cabelo_cor).lerp(Color("2a1f1a"), 0.25)
	var falha := 0.0
	for marca: Array in f.get("tracos", {}).get("marcas", []):
		if marca[0] == "corte_sobrancelha":
			falha = marca[1]
	for lado: float in [-1.0, 1.0]:
		var o := olho(f, lado)
		var alto := o.y + 0.034 + 0.005 * traco(f, "sobrancelha_alta") + 0.003 * traco(f, "torto") * lado
		var antes := Vector3.INF
		var passos := 4 if detalhe == 1 else 10
		for i in passos + 1:
			var t := float(i) / passos
			var x := lerpf(0.024 - (0.014 if traco(f, "sobrancelha_grossa") > 0.85 and not f.dela else 0.0), 0.1, t) * lado
			var y := alto + lerpf(-0.012, 0.008, t) * tilt + (0.006 + 0.006 * traco(f, "sobrancelha_arco")) * sin(PI * minf(t * 1.25, 1.0)) - 0.006 * t
			var p := frente(f, x, y, 0.0015)
			if antes != Vector3.INF and not (falha == lado and absf(t - 0.62) < 0.55 / passos + 0.03):
				m.cano(antes, p, 0.0085 * grossa * (1.1 - 0.6 * (t - 1.0 / passos)), 0.0085 * grossa * (1.1 - 0.6 * t), pelo, 5 if detalhe == 1 else 8)
			antes = p


# --- As marcas da vida -------------------------------------------------------

# Cada marca é [qual, lado, a, b]: o lado é -1 ou 1, e "a" e "b" (de -1 a 1) tiram a marca do lugar de sempre.
static func marcas(m: RefCounted, f: Dictionary) -> void:
	var pele: Color = Color(f.pele).lerp(f.queimado, 0.6 * traco(f, "sol"))
	var claro: Color = pele.lerp(Color("e2b8a4"), 0.5)  # a cicatriz não pega sol
	for marca: Array in f.get("tracos", {}).get("marcas", []):
		var lado: float = marca[1]
		var a: float = marca[2]
		var b: float = marca[3]
		match marca[0]:
			"corte_face":
				risco(m, f, Vector2((0.05 + 0.012 * a) * lado, 0.158 + 0.01 * b), Vector2((0.104 + 0.01 * b) * lado, 0.098 - 0.014 * a), claro, 0.0048, 0.25 * a)
			"corte_sobrancelha":
				risco(m, f, Vector2((0.072 + 0.006 * a) * lado, 0.25 + 0.006 * b), Vector2((0.08 + 0.01 * b) * lado, 0.208), claro, 0.0036, 0.1)
			"corte_labio":
				risco(m, f, Vector2((0.014 + 0.008 * a) * lado, 0.118), Vector2((0.02 + 0.008 * b) * lado, 0.074), claro, 0.0036, 0.15)
			"corte_queixo":
				risco(m, f, Vector2(0.03 * a, 0.04 + 0.006 * b), Vector2(0.03 * a + 0.03 * lado, 0.018), claro, 0.004, 0.2)
			"corte_testa":
				risco(m, f, Vector2((0.01 + 0.02 * a) * lado, 0.262 + 0.008 * b), Vector2((0.07 + 0.012 * b) * lado, 0.24), claro, 0.0042, -0.3)
			"corte_nariz":
				risco(m, f, Vector2(-0.022 * lado, 0.168 + 0.006 * a), Vector2(0.024 * lado, 0.158 + 0.006 * b), claro, 0.0036, 0.0)
			"pinta":  # "a" e "b" correm o rosto todo
				m.bola(no_ponto(f, Vector2((0.06 + 0.04 * a) * lado, 0.12 + 0.065 * b), -0.001), Vector3.ONE * (0.0046 + 0.0014 * b), pele.lerp(Color("20100c"), 0.78), 6 * detalhe, 4 * detalhe)
			"bexigas":  # quem teve a bexiga e escapou leva o rosto furado para o resto da vida
				var dado := RandomNumberGenerator.new()
				dado.seed = hash([a, b])
				for i in 26:
					var onde := Vector2(dado.randf_range(-0.115, 0.115), dado.randf_range(0.05, 0.25))
					if absf(onde.y - 0.188) < 0.03 and absf(absf(onde.x) - 0.062) < 0.04 or absf(onde.y - 0.088) < 0.02 and absf(onde.x) < 0.055:
						continue
					m.bola(no_ponto(f, onde, -0.0022), Vector3(0.0062, 0.0055, 0.003) * dado.randf_range(0.7, 1.2), pele.darkened(0.24), 5 * detalhe, 3 * detalhe)
			"manchas":  # as da idade e do sol, nas têmporas e na testa
				var dado := RandomNumberGenerator.new()
				dado.seed = hash([b, a])
				for i in 9:
					var onde := Vector2(dado.randf_range(0.05, 0.125) * (1 if i % 2 else -1), dado.randf_range(0.12, 0.255))
					m.bola(no_ponto(f, onde, -0.0038), Vector3(0.0085, 0.0068, 0.0045) * dado.randf_range(0.6, 1.2), pele.darkened(0.2), 7 * detalhe, 3 * detalhe)
			"verruga":
				m.bola(no_ponto(f, Vector2((0.034 + 0.03 * a) * lado, 0.135 + 0.06 * b), 0.001), Vector3(0.0068, 0.0066, 0.0066), pele.darkened(0.14), 7 * detalhe, 4 * detalhe)
	if f.get("sardas", false):
		var dado := RandomNumberGenerator.new()
		dado.seed = hash(f.pele)
		for i in 22 * detalhe:
			m.bola(no_ponto(f, Vector2(dado.randfn(0.0, 0.048), dado.randfn(0.148, 0.016)), -0.0018), Vector3.ONE * dado.randf_range(0.0028, 0.0044), pele.lerp(Color("7a3c1c"), 0.5), 4, 3)
	if f.get("rugas", false) or traco(f, "sol") > 0.72:
		# Pés de galinha: de tanto apertar os olhos contra o clarão.
		for lado: float in [-1.0, 1.0]:
			for i in 3:
				var o := olho(f, lado)
				risco(m, f, Vector2(o.x + 0.036 * lado, medida(f, o.y) + 0.005 * (i - 1)), Vector2(o.x + 0.056 * lado, medida(f, o.y) + 0.016 * (i - 1)), pele.darkened(0.3), 0.0019, 0.0)
	if f.get("rugas", false):
		for y: float in [0.248, 0.264, 0.28]:
			risco(m, f, Vector2(-0.05 - 0.01 * traco(f, "testa"), y), Vector2(0.05 + 0.01 * traco(f, "arco"), y + 0.003 * traco(f, "torto")), pele.darkened(0.24), 0.0024, 0.1)


# O que a doença põe em cima da pele: o suor, a lágrima, o galo na testa.
static func sintomas(m: RefCounted, f: Dictionary) -> void:
	if not f.has("quadro"):
		return
	var dado := RandomNumberGenerator.new()
	dado.seed = hash(f.pele)
	var gota: Color = Color(f.pele).lerp(Color("f4fbff"), 0.34)
	for i in int(15.0 * clampf(mal(f, "suor"), 0.0, 1.3)) * (1 if detalhe == 1 else 2):
		# Na testa, nas têmporas, no buço e no pescoço: onde o suor junta antes de correr.
		var onde := Vector2(dado.randf_range(-0.1, 0.1), dado.randf_range(0.235, 0.275))
		if i % 4 == 1:
			onde = Vector2(dado.randf_range(0.095, 0.125) * (1 if i % 8 == 1 else -1), dado.randf_range(0.1, 0.23))
		elif i % 4 == 3:
			onde = Vector2(dado.randf_range(-0.04, 0.04), dado.randf_range(0.108, 0.12))
		var grande := dado.randf_range(0.0026, 0.0044)
		var p := no_ponto(f, onde, -0.0008)
		m.bola(p, Vector3(grande, grande * 1.5, grande), gota, 5, 4)
		if i % 5 == 0:  # esta já correu, e deixou o rastro
			m.cano(p, no_ponto(f, onde - Vector2(-0.004, 0.032), -0.001), grande * 0.45, grande * 0.8, gota, 4)
	if mal(f, "lagrima") > 0.2:
		for lado: float in [-1.0, 1.0]:
			var antes := Vector3.INF
			for i in 7:
				var o := olho(f, lado)
				var p := no_ponto(f, Vector2(o.x + (0.012 - 0.002 * i) * lado, medida(f, o.y) - 0.022 - 0.014 * i), -0.0006)
				if antes != Vector3.INF:
					m.cano(antes, p, 0.0024, 0.0028, gota, 5)
				antes = p
			m.bola(antes, Vector3(0.0048, 0.0068, 0.0046), gota, 6, 5)
	if mal(f, "galo") > 0.2:
		var inchado: Color = Color(f.pele).lerp(Color("6a2040"), 0.45)
		m.bola(no_ponto(f, Vector2(-0.058, 0.25), -0.007), Vector3(0.03, 0.026, 0.021), inchado, 12, 8)
		risco(m, f, Vector2(-0.066, 0.256), Vector2(-0.046, 0.246), Color("6a1214"), 0.0035, 0.1)
	if mal(f, "inchaco") > 0.6 and f.quadro.doenca == "lazaro":  # os caroços do mal de Lázaro
		for i in 9:
			var onde := Vector2(dado.randf_range(0.03, 0.11) * (1 if i % 2 else -1), [0.245, 0.14, 0.06][i % 3] + dado.randf_range(-0.014, 0.014))
			m.bola(no_ponto(f, onde, -0.003), Vector3.ONE * dado.randf_range(0.008, 0.013), Color(f.pele).lerp(Color("a3584a"), 0.25), 8, 5)


static func no_ponto(f: Dictionary, onde: Vector2, folga: float) -> Vector3:
	return frente(f, onde.x, no_rosto(f, onde.y), folga)


# Um risco que acompanha a pele, fino nas pontas. "curva" o entorta.
static func risco(m: RefCounted, f: Dictionary, de: Vector2, ate: Vector2, tinta: Color, grosso: float, curva: float) -> void:
	var passos := 4 if detalhe == 1 else 9
	var normal := (ate - de).orthogonal() * curva
	var antes := Vector3.INF
	for i in passos + 1:
		var t := float(i) / passos
		var p := no_ponto(f, de.lerp(ate, t) + normal * sin(PI * t), 0.0006 - grosso * 0.35)
		if antes != Vector3.INF:
			m.cano(antes, p, grosso * (0.35 + 0.65 * sin(PI * (t - 1.0 / passos))), grosso * (0.35 + 0.65 * sin(PI * t)), tinta, 4 * detalhe)
		antes = p
