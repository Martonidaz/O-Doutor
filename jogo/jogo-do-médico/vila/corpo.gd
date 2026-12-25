extends RefCounted
# Monta o corpo de cada pessoa a partir das feições: uma lista de medidas e escolhas (textos/aparencias.json).
# As medidas são as do boneco comum: 1,79 m de altura, quadril a 0,82 m, frente para +Z.

const Malha = preload("res://vila/malha.gd")
const Materiais = preload("res://vila/materiais.gd")

const ALTURA := 1.79  # metros do boneco comum, sem chapéu
const COURO := Color("5a3a22")
const BRANCO := Color("e9e2d0")
const METAL := Color("d8b45a")
const PARTES: Array[StringName] = [&"Peito", &"Saia", &"CalcaE", &"CalcaD", &"MangaE", &"MangaD", &"PunhoE", &"PunhoD", &"Cabeca", &"Nariz", &"Aba"]
# O que o corpo novo já traz desenhado dentro das peças de cima.
const SOBRAS: Array[StringName] = [&"BotaE", &"BotaD", &"Cinto", &"Garganta", &"OmbroE", &"OmbroD", &"MaoE", &"MaoD", &"Cabelo",
	&"OlhoE", &"OlhoD", &"BrancoE", &"BrancoD", &"SobrancelhaE", &"SobrancelhaD", &"OrelhaE", &"OrelhaD", &"Copa", &"Veu", &"Gola", &"Quebrado", &"Cangaco"]

static var prontas := {}  # cada corpo é feito uma vez só, mesmo que a pessoa apareça em dez cenas
static var tinta_unica: StandardMaterial3D


# Um material para todo mundo: a cor vem de cada ponto da forma.
static func tinta() -> StandardMaterial3D:
	if tinta_unica == null:
		tinta_unica = Materiais.pano(Color.WHITE).duplicate()
		tinta_unica.vertex_color_use_as_albedo = true
		tinta_unica.vertex_color_is_srgb = true
		tinta_unica.roughness = 0.8
	return tinta_unica


static func montar(boneco: Node3D) -> void:
	var f: Dictionary = boneco.feicoes.duplicate()
	f.roupa = boneco.cor_roupa
	f.calcas = boneco.cor_calca
	f.pele = boneco.cor_pele
	f.feltro = boneco.cor_chapeu
	f.de_saia = boneco.usa_saia
	f.de_veu = boneco.usa_veu
	f.de_chapeu = boneco.usa_chapeu
	f.cangaco = boneco.cangaco
	f.dela = f.get("corpo", "dela" if boneco.usa_saia else "dele") == "dela"
	f.crianca = clampf((1.5 - ALTURA * boneco.scale.y) / 0.5, 0.0, 1.0)  # 0 a partir de 1,50 m; 1 com 1 metro
	f.cor2 = Color(f.get("cor2", "e0d6bf"))
	f.cor3 = Color(f.get("cor3", "7a2a26"))
	f.cabelo_cor = Color(f.get("cor_cabelo", "1b1411"))
	f.pecas = f.get("pecas", [])
	var formas := buscar(f)
	for parte in PARTES:
		var peca: MeshInstance3D = boneco.peca(parte)
		peca.mesh = formas.get(parte)
		peca.transform = Transform3D.IDENTITY
		peca.material_override = tinta()
		peca.visible = peca.mesh != null
	for sobra in SOBRAS:
		boneco.peca(sobra).hide()
	boneco.get_node("%Chapeu").visible = formas.get(&"Aba") != null
	boneco.get_node("%Maleta").visible = boneco.tem_maleta
	var boca: MeshInstance3D = boneco.peca(&"Boca")
	boca.material_override = Materiais.pele(Color(f.pele).lerp(Color("7a2a28"), 0.45).darkened(0.12))
	# Onde ficam as juntas: quem tem ombro largo tem os braços mais longe, e a cabeça de criança é maior.
	var ombro := largura(f, 0.45) + 0.012
	boneco.get_node("%BracoE").position.x = ombro
	boneco.get_node("%BracoD").position.x = -ombro
	boneco.get_node("%Pescoco").scale = Vector3.ONE * (float(f.get("cabeca", 1.0)) + 0.24 * f.crianca)


static func buscar(f: Dictionary) -> Dictionary:
	var chave := var_to_str(f)
	if not prontas.has(chave):
		var perna := calca(f)
		var braco := manga(f)
		prontas[chave] = {
			&"Peito": tronco(f), &"Saia": saia(f) if f.de_saia else null,
			&"CalcaE": perna, &"CalcaD": perna,
			&"MangaE": braco, &"MangaD": braco, &"PunhoE": antebraco(f, false), &"PunhoD": antebraco(f, true),
			&"Cabeca": cabeca(f), &"Nariz": rosto(f), &"Aba": chapeu(f)}
	return prontas[chave]


static func lisa(cor: Color) -> Callable:
	return func(_i: int, _j: int) -> Color: return cor


# --- Tronco ------------------------------------------------------------------

# O contorno do corpo: [altura, raio dos lados, raio da frente, quanto vai para a frente].
const DELE := [[0.60, 0.085, 0.08, 0.0], [0.555, 0.185, 0.11, 0.0], [0.51, 0.217, 0.13, 0.0], [0.45, 0.224, 0.145, 0.0], [0.30, 0.216, 0.155, 0.0], [0.12, 0.192, 0.145, 0.0], [0.0, 0.2, 0.15, 0.0], [-0.08, 0.19, 0.14, 0.0]]
const DELA := [[0.60, 0.075, 0.072, 0.0], [0.555, 0.162, 0.1, 0.0], [0.51, 0.19, 0.12, 0.004], [0.45, 0.197, 0.135, 0.008], [0.30, 0.186, 0.158, 0.02], [0.12, 0.158, 0.13, 0.0], [0.0, 0.2, 0.155, 0.0], [-0.08, 0.215, 0.165, 0.0]]


# O raio do corpo numa altura qualquer: reta entre os dois anéis vizinhos, e depois o porte e a barriga.
static func anel(f: Dictionary, y: float, folga := 0.0) -> Array:
	var contorno: Array = DELA if f.dela else DELE
	var achado: Array = contorno[-1]
	for i in contorno.size() - 1:
		if y <= contorno[i][0] and y >= contorno[i + 1][0]:
			var t: float = (contorno[i][0] - y) / (contorno[i][0] - contorno[i + 1][0])
			achado = range(4).map(func(n: int) -> float: return lerpf(contorno[i][n], contorno[i + 1][n], t))
			break
	if y > contorno[0][0]:
		achado = contorno[0]
	var porte: float = f.get("porte", 1.0)
	# O peso vai mais para a cintura do que para os ombros e o pescoço.
	var peso := 1.0 + (porte - 1.0) * smoothstep(0.62, 0.15, y)
	var largo := lerpf(1.0, f.get("ombros", 1.0), smoothstep(0.15, 0.45, y) * smoothstep(0.61, 0.55, y))
	var barriga: float = f.get("barriga", 0.0) * exp(-pow((y - 0.13) / 0.15, 2.0))  # um morrinho em volta de 13 cm
	return [y, achado[1] * peso * largo + 0.35 * barriga + folga, achado[2] * peso + 0.55 * barriga + folga, achado[3] + 0.5 * barriga]


static func largura(f: Dictionary, y: float) -> float:
	return anel(f, y)[1]


# O ponto da frente do corpo a "x" metros do meio: é onde se costura um botão.
static func na_frente(f: Dictionary, x: float, y: float, folga := 0.006) -> Vector3:
	var a := anel(f, y, folga)
	return Vector3(x, y, a[2] * sqrt(maxf(0.0, 1.0 - pow(x / a[1], 2.0))) + a[3])


static func cascas(f: Dictionary, de_y: float, ate_y: float, passos: int, folga := 0.0) -> Array:
	return range(passos + 1).map(func(i: int) -> Array: return anel(f, lerpf(de_y, ate_y, float(i) / passos), folga))


static func tronco(f: Dictionary) -> ArrayMesh:
	var m := Malha.new()
	var pano: Color = f.roupa
	var estampa: String = f.get("estampa", "lisa")
	var tinta_do_pano := func(i: int, j: int) -> Color:
		match estampa:
			"listras": return pano if j % 2 == 0 else f.cor2
			"xadrez": return pano if (i + j) % 2 == 0 else f.cor2
			"barras": return pano if i % 2 == 0 else f.cor2
		return pano
	# O corpo da camisa e o pescoço.
	var linhas := 9 if estampa in ["xadrez", "barras"] else 6
	m.torno(cascas(f, 0.6, -0.08 if f.de_saia else -0.035, linhas), tinta_do_pano, 20 if estampa != "lisa" else 14)
	var fino := 0.9 if f.dela else 1.0
	m.torno([[0.7, 0.062 * fino, 0.062 * fino, 0.0], [0.58, 0.075 * fino, 0.072 * fino, 0.0]], lisa(f.pele), 10)
	if not f.de_saia:
		m.torno(cascas(f, 0.015, -0.035, 1, 0.006), lisa(COURO), 14)
	for item: String in f.pecas:
		vestir(m, f, item)
	if f.cangaco:
		for lado: float in [-1.0, 1.0]:
			faixa(m, f, lado, Color("4a2f1c"), true)
	if f.de_veu:
		m.torno([[0.62, 0.085, 0.085, 0.01], [0.5, 0.235, 0.17, 0.01]], lisa(BRANCO), 14)
		cruz(m, f, METAL)
	return m.fechar()


# Cada peça de roupa entra na mesma forma do tronco, então enfeitar não custa outro desenho.
static func vestir(m: Malha, f: Dictionary, item: String) -> void:
	var escuro: Color = Color(f.roupa).darkened(0.35)
	match item:
		"camisa":  # a gola aberta e a carreira de botões
			m.cano(na_frente(f, 0, 0.56), na_frente(f, 0, 0.42), 0.05, 0.004, f.pele, 5)
			for lado: float in [-1.0, 1.0]:
				m.cano(na_frente(f, 0.062 * lado, 0.575), na_frente(f, 0.012 * lado, 0.43), 0.018, 0.012, Color(f.roupa).lightened(0.12), 5)
			for i in 4:
				m.bola(na_frente(f, 0, 0.37 - 0.09 * i, 0.004), Vector3.ONE * 0.011, escuro, 6, 4)
		"colete":
			m.torno(cascas(f, 0.55, 0.0, 5, 0.012), lisa(f.cor2), 14, 0.32, TAU - 0.32)
			for i in 3:
				m.bola(na_frente(f, 0.07, 0.3 - 0.09 * i, 0.018), Vector3.ONE * 0.012, METAL, 6, 4)
		"paleto":
			m.torno(cascas(f, 0.6, 0.02, 5, 0.004), lisa(f.cor2), 6, -0.5, 0.5)  # a camisa, que aparece no meio
			m.torno(cascas(f, 0.585, -0.17, 6, 0.018), lisa(f.roupa), 14, 0.3, TAU - 0.3)
			for lado: float in [-1.0, 1.0]:
				var ponta := na_frente(f, 0.05 * lado, 0.24 + 0.6 * f.get("barriga", 0.0), 0.026)
				m.cano(na_frente(f, 0.085 * lado, 0.565, 0.02), ponta, 0.03, 0.016, Color(f.roupa).lightened(0.08), 4)
			for i in 3:
				m.bola(na_frente(f, 0, 0.3 - 0.1 * i, 0.012), Vector3.ONE * 0.012, escuro, 6, 4)
		"gravata":
			m.bola(na_frente(f, 0, 0.565, 0.02), Vector3(0.024, 0.02, 0.02), f.cor3, 6, 4)
			for lado: float in [-1.0, 1.0]:
				m.bola(na_frente(f, 0.045 * lado, 0.56, 0.02), Vector3(0.04, 0.024, 0.014), f.cor3, 6, 4)
		"corrente":
			for i in 9:
				var t := i / 4.0 - 1.0  # de -1 a 1: a corrente pendurada faz uma curva
				m.bola(na_frente(f, 0.055 + 0.05 * t, 0.17 + 0.045 * t * t, 0.026), Vector3.ONE * 0.009, METAL, 5, 3)
		"gibao":  # o casaco de couro do vaqueiro, com costura clara
			m.torno(cascas(f, 0.57, -0.13, 6, 0.016), lisa(f.cor2), 14, 0.22, TAU - 0.22)
			for i in 4:
				m.cano(na_frente(f, -0.06, 0.42 - 0.1 * i, 0.022), na_frente(f, 0.06, 0.42 - 0.1 * i, 0.022), 0.007, 0.007, Color("d9b98a"), 4)
		"suspensorio":
			for lado: float in [-1.0, 1.0]:
				tira(m, f, 0.1 * lado, 0.085 * lado, f.cor2, 0.016)
		"avental":
			m.torno(cascas(f, 0.42, 0.0, 4, 0.013), lisa(f.cor2), 5, -0.62, 0.62)
		"xale":
			m.torno([[0.62, 0.1, 0.1, -0.01], [0.55, 0.27, 0.16, 0.0], [0.45, largura(f, 0.45) + 0.13, 0.21, 0.0], [0.24, largura(f, 0.45) + 0.12, 0.215, 0.01], [0.2, largura(f, 0.45) + 0.11, 0.2, 0.01]],
				func(i: int, j: int) -> Color: return f.cor3 if i < 3 or j % 2 == 0 else Color(f.cor3).lightened(0.3), 18)
		"batina":
			m.torno([[0.62, 0.078, 0.078, 0.0], [0.585, 0.086, 0.086, 0.0]], lisa(BRANCO), 10)
			for i in 9:
				m.bola(na_frente(f, 0, 0.52 - 0.065 * i), Vector3.ONE * 0.01, Color("4a4448"), 5, 3)
			cruz(m, f, METAL)
		"farda":
			m.torno([[0.625, 0.08, 0.08, 0.0], [0.57, 0.105, 0.095, 0.0]], lisa(f.cor3), 10)
			for lado: float in [-1.0, 1.0]:
				for i in 5:
					m.bola(na_frente(f, 0.055 * lado, 0.47 - 0.095 * i), Vector3.ONE * 0.013, METAL, 5, 3)
				m.bola(Vector3(0.225 * lado, 0.555, 0), Vector3(0.075, 0.02, 0.06), f.cor3, 8, 4)
			tira(m, f, 0.14, -0.13, BRANCO, 0.018)
		"lenco":  # amarrado no pescoço, com a ponta na frente
			m.torno([[0.625, 0.08, 0.08, 0.0], [0.565, 0.115, 0.1, 0.0]], lisa(f.cor3), 10)
			m.cano(na_frente(f, 0, 0.57, 0.012), na_frente(f, 0, 0.42, 0.012), 0.065, 0.004, f.cor3, 4)
		"bornal":  # a bolsa atravessada
			faixa(m, f, 1.0, f.cor2, false)
			m.caixa(Vector3(largura(f, 0.0) + 0.05, -0.1, 0.05), Vector3(0.09, 0.2, 0.22), f.cor2)
			m.caixa(Vector3(largura(f, 0.0) + 0.055, -0.04, 0.05), Vector3(0.1, 0.09, 0.23), Color(f.cor2).darkened(0.2))
		"rosario":
			for i in 13:
				var t := i / 6.0 - 1.0
				m.bola(na_frente(f, 0.085 * t, 0.36 + 0.2 * t * t, 0.014), Vector3.ONE * 0.012, Color("3a2016"), 5, 3)
			cruz(m, f, Color("8a5a30"))
		"colar":
			for i in 11:
				var t := i / 5.0 - 1.0
				m.bola(na_frente(f, 0.075 * t, 0.5 + 0.055 * t * t, 0.01), Vector3.ONE * 0.014, f.cor3, 6, 4)
		"vidrinho":  # o de Seu João: um cordão e um vidro de rolha, sem nada dentro
			for i in 11:
				var t := i / 5.0 - 1.0
				m.bola(na_frente(f, 0.07 * t, 0.24 + 0.32 * t * t, 0.03), Vector3.ONE * 0.007, Color("6d4a2e"), 5, 3)
			m.bola(na_frente(f, 0, 0.17, 0.04), Vector3(0.03, 0.045, 0.026), Color("bfe3e0"), 8, 6)
			m.bola(na_frente(f, 0, 0.225, 0.04), Vector3(0.013, 0.014, 0.012), Color("a8743c"), 6, 4)
		"babado":  # a gola larga de renda
			m.torno([[0.6, 0.1, 0.09, 0.0], [0.53, 0.215, 0.15, 0.0], [0.47, 0.25, 0.18, 0.01]],
				func(_i: int, j: int) -> Color: return f.cor2 if j % 2 == 0 else Color(f.cor2).darkened(0.1), 18)
		"cinta":  # a faixa de pano na cintura
			m.torno(cascas(f, 0.13, 0.04, 2, 0.02), lisa(f.cor3), 14)


static func cruz(m: Malha, f: Dictionary, cor: Color) -> void:
	var meio := na_frente(f, 0, 0.31, 0.014)
	m.caixa(meio, Vector3(0.013, 0.08, 0.012), cor)
	m.caixa(meio + Vector3(0, 0.014, 0), Vector3(0.046, 0.013, 0.012), cor)


# Uma tira que sobe pela frente e desce pelas costas.
static func tira(m: Malha, f: Dictionary, x_em_cima: float, x_embaixo: float, cor: Color, raio: float) -> void:
	for sentido: float in [1.0, -1.0]:
		var antes := Vector3.INF
		for i in 5:
			var t := i / 4.0
			var p := na_frente(f, lerpf(x_em_cima, x_embaixo * sentido if x_em_cima * x_embaixo < 0 else x_embaixo, t), lerpf(0.555, 0.0, t), 0.004)
			p.z *= sentido
			if antes != Vector3.INF:
				m.cano(antes, p, raio, raio, cor, 4)
			antes = p


# A faixa atravessada no peito, com ou sem balas.
static func faixa(m: Malha, f: Dictionary, lado: float, cor: Color, balas: bool) -> void:
	var antes := Vector3.INF
	for i in 15:
		var volta := TAU * i / 14.0
		var y := 0.27 + 0.27 * cos(volta)
		var a := anel(f, y, 0.014)
		var x: float = -lado * cos(volta) * a[1] * 0.72
		var p := Vector3(x, y, (a[2] * sqrt(maxf(0.0, 1.0 - pow(x / a[1], 2.0)))) * signf(sin(volta) + 0.001) + a[3])
		if i in [0, 7, 14]:
			p.z = 0.0
			p.x = -lado * cos(volta) * a[1]
		if antes != Vector3.INF:
			m.cano(antes, p, 0.02, 0.02, cor, 4)
			if balas and p.z > 0.05:
				m.bola((antes + p) / 2 + Vector3(0, 0, 0.02), Vector3(0.011, 0.024, 0.011), METAL, 5, 3)
		antes = p


# --- Saia e pernas -----------------------------------------------------------

static func saia(f: Dictionary) -> ArrayMesh:
	var m := Malha.new()
	var roda: float = f.get("roda", 1.0)
	var barra: float = f.get("barra", -0.76)
	var cintura := anel(f, 0.06, 0.008)
	var quadril := anel(f, -0.06, 0.02)
	var aneis := [cintura, quadril]
	for t: float in [0.35, 0.7, 0.86, 1.0]:
		aneis.append([lerpf(-0.06, barra, t), lerpf(quadril[1], 0.36 * roda, t), lerpf(quadril[2], 0.34 * roda, t), quadril[3] * (1.0 - t)])
	var estampa: String = f.get("estampa", "lisa")
	m.torno(aneis, func(i: int, j: int) -> Color:
		if "avental" in f.pecas and i < 4 and (j < 3 or j > 15):
			return f.cor2
		if f.get("barrado", false) and i == 3:
			return f.cor3
		match estampa:
			"listras": return f.roupa if j % 2 == 0 else f.cor2
			"xadrez": return f.roupa if (i + j) % 2 == 0 else f.cor2
			"barras": return f.roupa if i % 2 == 0 else f.cor2
		return f.roupa, 18)
	return m.fechar()


static func calca(f: Dictionary) -> ArrayMesh:
	var m := Malha.new()
	var grossa: float = lerpf(1.0, f.get("porte", 1.0), 0.7)
	var pele: Color = f.pele
	var tipo: String = "curta" if f.de_saia else f.get("calca", "comprida")
	var fim: float = {"comprida": -0.72, "arregacada": -0.5, "curta": -0.42}[tipo]
	if tipo == "comprida" and f.get("pe", "bota") == "bota":
		fim = -0.54  # a calça entra no cano da bota
	if not f.de_saia:
		m.torno([[0.03, 0.07 * grossa, 0.07 * grossa, 0.0], [-0.06, 0.092 * grossa, 0.1 * grossa, 0.0], [-0.4, 0.077 * grossa, 0.08 * grossa, 0.0], [fim, 0.072 * grossa, 0.075 * grossa, 0.0]], lisa(f.calcas), 10)
		if tipo == "arregacada":
			m.torno([[fim + 0.03, 0.082 * grossa, 0.085 * grossa, 0.0], [fim - 0.02, 0.082 * grossa, 0.085 * grossa, 0.0]], lisa(Color(f.calcas).lightened(0.15)), 10)
	if tipo != "comprida":
		m.torno([[fim + 0.02, 0.056, 0.058, 0.0], [-0.55, 0.056, 0.062, -0.006], [-0.76, 0.036, 0.04, 0.0]], lisa(pele), 8)
	var couro := Color(f.get("cor_pe", "2a1f18"))
	match f.get("pe", "bota"):
		"bota":
			m.torno([[-0.5, 0.08 * grossa + 0.004, 0.083 * grossa + 0.004, 0.0], [-0.72, 0.066, 0.07, 0.0], [-0.79, 0.062, 0.075, 0.0]], lisa(couro), 10)
			m.bola(Vector3(0, -0.765, 0.06), Vector3(0.062, 0.052, 0.135), couro, 10, 5)
			m.caixa(Vector3(0, -0.808, 0.05), Vector3(0.11, 0.02, 0.24), couro.darkened(0.4))
		"sapato":
			m.bola(Vector3(0, -0.77, 0.06), Vector3(0.058, 0.045, 0.135), couro, 10, 5)
			m.caixa(Vector3(0, -0.808, 0.05), Vector3(0.105, 0.02, 0.235), couro.darkened(0.4))
		"alpercata":  # a sandália de couro do sertão
			m.bola(Vector3(0, -0.772, 0.055), Vector3(0.05, 0.036, 0.125), pele, 10, 5)
			m.caixa(Vector3(0, -0.808, 0.05), Vector3(0.112, 0.02, 0.25), Color("8a5a34"))
			for z: float in [0.02, 0.11]:
				m.caixa(Vector3(0, -0.752 - 0.08 * (z - 0.02), z), Vector3(0.108, 0.05, 0.022), Color("6a4226"))
		"descalco":
			m.bola(Vector3(0, -0.785, 0.055), Vector3(0.05, 0.036, 0.125), pele, 10, 5)
	return m.fechar()


# --- Braços ------------------------------------------------------------------

static func manga(f: Dictionary) -> ArrayMesh:
	var m := Malha.new()
	var grosso: float = lerpf(0.88 if f.dela else 1.0, f.get("porte", 1.0), 0.6)
	var cor: Color = f.cor2 if "colete" in f.pecas and f.get("mangas_do_colete", false) else f.roupa
	var curta: bool = f.get("manga", "comprida") == "curta"
	var bufante: float = 1.35 if f.get("manga", "") == "bufante" else 1.0
	m.bola(Vector3(-0.012, -0.03, 0), Vector3(0.078, 0.074, 0.076) * grosso * bufante, cor, 10, 6)
	if curta:
		m.torno([[0.0, 0.074 * grosso, 0.074 * grosso, 0.0], [-0.15, 0.078 * grosso, 0.078 * grosso, 0.0]], lisa(cor), 10)
		m.cano(Vector3(0, -0.1, 0), Vector3(0, -0.29, 0), 0.054 * grosso, 0.047 * grosso, f.pele, 8)
	else:
		m.torno([[0.0, 0.072 * grosso * bufante, 0.072 * grosso * bufante, 0.0], [-0.14, 0.066 * grosso, 0.066 * grosso, 0.0], [-0.3, 0.06 * grosso, 0.06 * grosso, 0.0]], lisa(cor), 10)
	return m.fechar()


static func antebraco(f: Dictionary, direito: bool) -> ArrayMesh:
	var m := Malha.new()
	var grosso: float = lerpf(0.88 if f.dela else 1.0, f.get("porte", 1.0), 0.5)
	var jeito: String = f.get("manga", "comprida")
	var pele: Color = f.pele
	if jeito in ["curta", "arregacada"]:
		m.bola(Vector3.ZERO, Vector3.ONE * 0.05 * grosso, pele if jeito == "curta" else f.roupa, 8, 5)
		m.cano(Vector3.ZERO, Vector3(0, -0.24, 0), 0.049 * grosso, 0.034 * grosso, pele, 8)
		if jeito == "arregacada":
			m.cano(Vector3(0, 0.0, 0), Vector3(0, -0.06, 0), 0.064 * grosso, 0.064 * grosso, Color(f.roupa).lightened(0.1), 10)
	else:
		m.bola(Vector3.ZERO, Vector3.ONE * 0.06 * grosso, f.roupa, 8, 5)
		m.cano(Vector3.ZERO, Vector3(0, -0.225, 0), 0.06 * grosso, 0.05 * grosso, f.roupa, 10)
		if "paleto" in f.pecas or "farda" in f.pecas:
			m.cano(Vector3(0, -0.215, 0), Vector3(0, -0.24, 0), 0.047 * grosso, 0.047 * grosso, f.cor3 if "farda" in f.pecas else f.cor2, 10)
	# A mão: a palma e o polegar, que aponta para a frente.
	m.bola(Vector3(0, -0.285, 0), Vector3(0.034, 0.064, 0.05), pele, 8, 5)
	m.bola(Vector3(0, -0.265, 0.045), Vector3(0.017, 0.036, 0.018), pele, 6, 4)
	if direito and f.get("bengala", false):
		m.cano(Vector3(0, -0.25, 0.06), Vector3(0.0, -0.74, 0.1), 0.015, 0.011, Color("6a4428"), 6)
		m.cano(Vector3(0, -0.25, 0.1), Vector3(0, -0.25, -0.03), 0.018, 0.016, Color("6a4428"), 6)
	return m.fechar()


# --- Cabeça ------------------------------------------------------------------

const MEIO := Vector3(0, 0.16, 0)  # o centro da cabeça, a partir da base do pescoço


static func cranio(f: Dictionary) -> Vector3:
	return Vector3(0.162 * f.get("rosto", 1.0), 0.19 * f.get("comprido", 1.0), 0.168)


# O ponto do rosto em (x, y): a equação do elipsoide resolvida para z.
static func na_cara(f: Dictionary, x: float, y: float, folga := 0.0) -> Vector3:
	var r := cranio(f)
	var resto := 1.0 - pow(x / r.x, 2.0) - pow((y - MEIO.y) / r.y, 2.0)
	return Vector3(x, y, r.z * sqrt(maxf(0.0, resto)) + folga)


static func cabeca(f: Dictionary) -> ArrayMesh:
	var m := Malha.new()
	var pele: Color = f.pele
	var r := cranio(f)
	m.bola(MEIO, r, pele, 16, 10)
	var queixo: float = f.get("queixo", 0.9 if f.dela else 1.0)
	var por_fazer: bool = f.get("barba", "") == "por_fazer"
	m.bola(Vector3(0, 0.065, 0.024), Vector3(0.118 * queixo, 0.092, 0.118), pele.lerp(f.cabelo_cor, 0.28) if por_fazer else pele, 12, 7)
	var nariz: float = f.get("nariz", 1.0)
	m.bola(na_cara(f, 0, 0.137, 0.012), Vector3(0.03 * nariz, 0.026, 0.032), pele, 8, 5)
	m.bola(na_cara(f, 0, 0.165, 0.004), Vector3(0.016, 0.034, 0.02), pele, 6, 4)
	for lado: float in [-1.0, 1.0]:
		if not f.de_veu:
			m.bola(Vector3(r.x * lado, 0.155, -0.005), Vector3(0.018, 0.04, 0.03), pele, 6, 5)
	cabelo(m, f)
	barba(m, f)
	return m.fechar()


static func cabelo(m: Malha, f: Dictionary) -> void:
	var tipo: String = f.get("cabelo", "curto")
	var cor: Color = f.cabelo_cor
	var r := cranio(f)
	var coberto: bool = f.de_chapeu or f.has("lenco") or f.de_veu
	if tipo == "careca" or f.de_veu:
		return
	if tipo == "calvo":  # só a coroa em volta
		m.bola(Vector3(0, 0.14, -0.035), Vector3(r.x + 0.014, 0.1, r.z - 0.012), cor, 14, 6)
		return
	if tipo == "raspado":
		m.bola(Vector3(0, 0.185, -0.016), Vector3(r.x + 0.004, r.y - 0.012, r.z - 0.002), cor.lerp(f.pele, 0.12), 14, 8)
		return
	# A touca de cabelo: uma bola um pouco para trás e para cima, que deixa a testa de fora.
	m.bola(Vector3(0, 0.195 if not coberto else 0.18, -0.032), Vector3(r.x + 0.017, r.y - (0.0 if not coberto else 0.03), r.z + 0.008), cor, 16, 8)
	match tipo:
		"crespo":  # o cabelo que cresce para cima e para os lados
			var cheio: float = 0.055 * f.get("volume", 1.0)
			if coberto:
				m.bola(Vector3(0, 0.13, -0.05), Vector3(r.x + cheio, 0.1, r.z + cheio * 0.6), cor, 12, 6)
			else:
				m.bola(Vector3(0, 0.27, -0.06), Vector3(r.x + cheio + 0.012, r.y + cheio * 0.35, r.z + cheio * 0.8), cor, 14, 8)
				for i in 14:
					var p := espiral(i, 14)
					m.bola(Vector3(0, 0.275, -0.065) + p * Vector3(r.x + cheio - 0.02, r.y + cheio * 0.3 - 0.02, r.z + cheio * 0.7 - 0.02), Vector3.ONE * 0.056, cor.lightened(0.03 * (i % 3)), 6, 4)
		"cacheado":
			for i in 16:
				var p := espiral(i, 16)
				if coberto and p.y > 0.2:
					continue
				m.bola(Vector3(0, 0.17, -0.045) + p * Vector3(r.x + 0.01, r.y + 0.005, r.z + 0.005), Vector3.ONE * (0.05 + 0.008 * (i % 3)), cor.lightened(0.04 * (i % 3)), 6, 4)
		"liso", "ondulado":
			var longo: float = f.get("comprimento", 0.2)
			m.bola(Vector3(0, 0.13 - longo * 0.5, -0.095), Vector3(r.x - 0.005, 0.08 + longo * 0.62, 0.085), cor, 12, 7)
			for lado: float in [-1.0, 1.0]:
				m.bola(Vector3((r.x + 0.002) * lado, 0.12 - longo * 0.25, -0.03), Vector3(0.032, 0.07 + longo * 0.35, 0.06), cor, 8, 6)
				if tipo == "ondulado":
					for i in 4:
						m.bola(Vector3((r.x - 0.01 - 0.03 * i) * lado, 0.02 - longo * 0.5 + 0.02 * (i % 2), -0.11), Vector3.ONE * 0.052, cor.lightened(0.05 * (i % 2)), 6, 4)
		"coque":
			m.bola(Vector3(0, 0.2, -0.215), Vector3(0.075, 0.075, 0.062), cor.lightened(0.04), 10, 6)
		"coque_alto":
			if not coberto:
				m.bola(Vector3(0, 0.405, -0.06), Vector3(0.082, 0.07, 0.08), cor.lightened(0.04), 10, 6)
		"rabo":
			m.bola(Vector3(0, 0.22, -0.205), Vector3(0.05, 0.05, 0.05), Color(f.cor3), 8, 5)
			m.bola(Vector3(0, 0.08, -0.235), Vector3(0.058, 0.15, 0.055), cor, 8, 6)
		"trancas":
			for lado: float in [-1.0, 1.0]:
				for i in 6:
					m.bola(Vector3((0.155 + 0.004 * i) * lado, 0.09 - 0.05 * i, 0.0 + 0.018 * i), Vector3.ONE * (0.036 - 0.002 * i), cor.lightened(0.05 * (i % 2)), 6, 4)
				m.bola(Vector3(0.18 * lado, -0.205, 0.105), Vector3(0.03, 0.014, 0.03), f.cor3, 6, 4)
		"tranca":
			for i in 8:
				m.bola(Vector3(0, 0.1 - 0.055 * i, -0.19 - 0.002 * i), Vector3.ONE * (0.045 - 0.002 * i), cor.lightened(0.05 * (i % 2)), 6, 4)
		"nago":  # as tranças rentes, da testa à nuca
			for i in 5:
				var x := (i - 2) * 0.062
				for n in 6:
					var volta := 0.5 + n * 0.42
					var fundo := sqrt(maxf(0.05, 1.0 - pow(x / (r.x + 0.02), 2.0)))
					if not (coberto and cos(volta - 0.9) > 0.3):
						m.bola(Vector3(x, 0.19 + (r.y + 0.004) * fundo * sin(volta), -0.03 + (r.z + 0.012) * fundo * cos(volta)), Vector3(0.024, 0.026, 0.032), cor.lightened(0.07 * (n % 2)), 5, 3)
		"topete":
			if not coberto:
				m.bola(Vector3(0.03, 0.33, 0.075), Vector3(0.115, 0.045, 0.075), cor.lightened(0.03), 10, 6)


# Pontos bem espalhados na metade de cima e de trás da cabeça: a mesma espiral do girassol.
static func espiral(i: int, total: int) -> Vector3:
	var y := 1.0 - 1.25 * (i + 0.5) / total
	var raio := sqrt(maxf(0.0, 1.0 - y * y))
	var volta := i * 2.39996  # o ângulo de ouro, em radianos
	var p := Vector3(cos(volta) * raio, y, sin(volta) * raio)
	if p.z > 0.1 and p.y < 0.75:
		p.z = -p.z  # nada na frente dos olhos
	return p


static func barba(m: Malha, f: Dictionary) -> void:
	var tipo: String = f.get("barba", "limpa")
	var pelo := Color(f.get("cor_barba", f.cabelo_cor))
	if tipo in ["bigode", "cavanhaque", "cheia", "comprida"]:
		for lado: float in [-1.0, 1.0]:
			m.cano(Vector3(0.004 * lado, 0.111, 0.17), Vector3(0.062 * lado, 0.092, 0.148), 0.017, 0.007, pelo, 6)
	match tipo:
		"bigodao":  # as pontas sobem
			for lado: float in [-1.0, 1.0]:
				m.cano(Vector3(0.0, 0.11, 0.172), Vector3(0.07 * lado, 0.092, 0.156), 0.021, 0.018, pelo, 6)
				m.cano(Vector3(0.068 * lado, 0.092, 0.157), Vector3(0.12 * lado, 0.13, 0.142), 0.018, 0.003, pelo, 6)
		"cavanhaque":
			m.bola(Vector3(0, 0.015, 0.128), Vector3(0.036, 0.058, 0.034), pelo, 8, 6)
		"cheia", "comprida":
			m.bola(Vector3(0, 0.04, 0.022), Vector3(0.142, 0.1, 0.134), pelo, 14, 7)
			if tipo == "comprida":
				m.bola(Vector3(0, -0.07, 0.085), Vector3(0.095, 0.145, 0.065), pelo.lightened(0.08), 10, 7)
		"costeletas":
			for lado: float in [-1.0, 1.0]:
				m.bola(Vector3(0.137 * lado, 0.105, 0.045), Vector3(0.024, 0.07, 0.045), pelo, 8, 6)


# O que só se vê de perto: olhos, sobrancelhas, óculos e as marcas da vida. Some a 20 metros.
static func rosto(f: Dictionary) -> ArrayMesh:
	var m := Malha.new()
	var pele: Color = f.pele
	var iris := Color(f.get("olhos", "2a1a12"))
	var grandes: float = 1.0 + 0.18 * f.crianca + (0.06 if f.dela else 0.0)
	var pelo: Color = Color(f.cabelo_cor).lerp(Color("2a1f1a"), 0.25)
	for lado: float in [-1.0, 1.0]:
		var olho := na_cara(f, 0.062 * lado, 0.188)
		m.bola(olho + Vector3(0, 0, -0.012), Vector3(0.033, 0.024, 0.024) * grandes, Color("ece6dc"), 10, 6)
		m.bola(olho + Vector3(-0.002 * lado, 0, 0.007), Vector3(0.0165, 0.0185, 0.009) * grandes, iris, 8, 5)
		m.bola(olho + Vector3(-0.002 * lado, 0, 0.0125), Vector3(0.008, 0.009, 0.005) * grandes, Color("0c0a0a"), 6, 4)
		# A pálpebra: quanto mais caída, mais cansado o olhar.
		var caida: float = f.get("palpebra", 0.35)
		m.bola(olho + Vector3(0, 0.02 - 0.012 * caida, -0.011), Vector3(0.036, 0.02, 0.027) * grandes, pele.darkened(0.08), 10, 5)
		var grossa: float = f.get("sobrancelha", 0.8 if f.dela else 1.15)
		var tilt: float = f.get("cenho", 0.0)  # positivo é bravo, negativo é triste
		m.cano(na_cara(f, 0.028 * lado, 0.226 - 0.012 * tilt, 0.004), na_cara(f, 0.098 * lado, 0.226 + 0.01 * tilt, 0.004), 0.0095 * grossa, 0.005 * grossa, pelo, 5)
		if f.get("rugas", false):
			var sulco := pele.darkened(0.28)
			m.cano(na_cara(f, 0.045 * lado, 0.135, 0.002), na_cara(f, 0.066 * lado, 0.085, 0.012), 0.004, 0.003, sulco, 4)
			m.cano(na_cara(f, 0.038 * lado, 0.158, 0.002), na_cara(f, 0.09 * lado, 0.16, 0.002), 0.0035, 0.002, sulco, 4)
		if f.get("oculos", false):
			var antes := Vector3.INF
			for i in 11:
				var volta := TAU * i / 10.0
				var p := olho + Vector3(0.041 * cos(volta), 0.039 * sin(volta), 0.027)
				if antes != Vector3.INF:
					m.cano(antes, p, 0.0035, 0.0035, METAL, 4)
				antes = p
			m.cano(olho + Vector3(0.041 * lado, 0, 0.027), Vector3(cranio(f).x * lado, 0.18, 0.0), 0.003, 0.003, METAL, 4)
	if f.get("oculos", false):
		m.cano(na_cara(f, -0.02, 0.19, 0.028), na_cara(f, 0.02, 0.19, 0.028), 0.0035, 0.0035, METAL, 4)
	if f.get("rugas", false):
		for y: float in [0.262, 0.28]:
			m.cano(na_cara(f, -0.05, y, 0.001), na_cara(f, 0.05, y, 0.001), 0.003, 0.003, pele.darkened(0.22), 4)
	if f.get("sardas", false):
		for i in 12:
			var x := 0.03 + 0.012 * (i % 5)
			m.bola(na_cara(f, x * (1.0 if i % 2 else -1.0), 0.128 + 0.009 * (i % 4), 0.0), Vector3.ONE * 0.0045, pele.darkened(0.3), 4, 3)
	if f.has("cicatriz"):
		var lado: float = f.cicatriz
		m.cano(na_cara(f, 0.055 * lado, 0.155, 0.002), na_cara(f, 0.105 * lado, 0.105, 0.004), 0.0045, 0.003, pele.lightened(0.25), 4)
	if f.get("brincos", false):
		for lado: float in [-1.0, 1.0]:
			m.bola(Vector3((cranio(f).x + 0.012) * lado, 0.1, 0.002), Vector3.ONE * 0.014, METAL, 6, 4)
	return m.fechar()


# --- O que vai na cabeça -----------------------------------------------------

# O zero daqui é o nó do chapéu, 29 cm acima da base do pescoço.
static func chapeu(f: Dictionary) -> ArrayMesh:
	var m := Malha.new()
	var r := cranio(f)
	var cor: Color = f.feltro
	if f.de_veu:
		var veu := Color(f.get("veu", "22222a"))
		m.bola(Vector3(0, -0.11, -0.05), Vector3(r.x + 0.045, r.y + 0.045, r.z + 0.035), veu, 16, 10)
		m.torno([[-0.2, r.x + 0.03, 0.15, -0.06], [-0.5, 0.25, 0.15, -0.09]], lisa(veu), 10, PI * 0.42, PI * 1.58)
		# A tira branca da testa.
		m.torno([[0.0, r.x + 0.005, r.z + 0.002, 0.0], [-0.055, r.x + 0.016, r.z + 0.008, 0.0]], lisa(BRANCO), 10, -1.2, 1.2)
		return m.fechar()
	if f.has("lenco") and not f.de_chapeu:
		var pano := Color(f.lenco)
		m.bola(Vector3(0, -0.092, -0.036), Vector3(r.x + 0.03, r.y + 0.012, r.z + 0.022), pano, 16, 9)
		m.bola(Vector3(0, -0.2, -0.2), Vector3(0.04, 0.035, 0.03), pano.darkened(0.12), 7, 5)
		for lado: float in [-1.0, 1.0]:
			m.cano(Vector3(0, -0.2, -0.205), Vector3(0.07 * lado, -0.34, -0.225), 0.022, 0.035, pano.darkened(0.06), 5)
		return m.fechar()
	if not f.de_chapeu:
		return null
	var fita := Color(f.get("fita", cor.darkened(0.45).to_html(false)))
	var l := r.x / 0.162  # a copa acompanha a largura da cabeça
	var tipo: String = "cangaceiro" if f.cangaco else f.get("chapeu", "feltro")
	match tipo:
		"feltro", "panama":
			aba(m, cor, 0.3, 0.018, -0.012)
			m.torno([[0.15, 0.03, 0.03, 0.0], [0.165, 0.1, 0.105, 0.0], [0.15, 0.142 * l, 0.15, 0.0], [0.0, 0.18 * l, 0.186, 0.0]], lisa(cor), 14)
			m.torno([[0.042, 0.176 * l, 0.182, 0.0], [0.004, 0.186 * l, 0.191, 0.0]], lisa(fita), 14)
		"palha":
			aba(m, cor, 0.37, 0.012, -0.05)
			m.torno([[0.15, 0.01, 0.01, 0.0], [0.145, 0.11, 0.115, 0.0], [0.0, 0.181 * l, 0.187, 0.0]], func(i: int, j: int) -> Color: return cor if (i + j) % 2 else cor.darkened(0.08), 14)
			m.torno([[0.035, 0.178 * l, 0.184, 0.0], [0.004, 0.187 * l, 0.192, 0.0]], lisa(fita), 14)
		"couro":  # o do vaqueiro: copa redonda e barbicacho
			aba(m, cor, 0.28, 0.02, 0.022)
			m.bola(Vector3(0, -0.03, 0), Vector3(0.187 * l, 0.17, 0.192), cor, 14, 8)
			m.torno([[0.03, 0.182 * l, 0.187, 0.0], [0.015, 0.187 * l, 0.192, 0.0]], lisa(Color("d9b98a")), 14)
			for lado: float in [-1.0, 1.0]:
				m.cano(Vector3((r.x + 0.012) * lado, -0.03, 0.03), Vector3(0.0, -0.32, 0.12), 0.006, 0.006, Color("d9b98a"), 4)
		"coco":
			aba(m, cor, 0.245, 0.02, 0.03)
			m.bola(Vector3(0, 0.0, 0), Vector3(0.183 * l, 0.165, 0.188), cor, 14, 8)
			m.torno([[0.045, 0.181 * l, 0.186, 0.0], [0.004, 0.188 * l, 0.193, 0.0]], lisa(fita), 14)
		"cartola":
			aba(m, cor, 0.26, 0.02, 0.022)
			m.torno([[0.3, 0.01, 0.01, 0.0], [0.298, 0.172 * l, 0.176, 0.0], [0.14, 0.16 * l, 0.165, 0.0], [0.0, 0.181 * l, 0.187, 0.0]], lisa(cor), 14)
			m.torno([[0.05, 0.178 * l, 0.183, 0.0], [0.004, 0.187 * l, 0.192, 0.0]], lisa(fita), 14)
		"cangaceiro":  # a aba virada na frente, com a estrela
			aba(m, cor, 0.215, 0.018, 0.0)
			m.bola(Vector3(0, -0.02, 0), Vector3(0.185 * l, 0.165, 0.19), cor, 14, 8)
			m.meia_lua(0.2, 0.27, 0.2, cor.lightened(0.06))
			for i in 3:
				var p := Vector3((i - 1) * 0.11, 0.105 - 0.02 * absf(i - 1), 0.236 - 0.026 * absf(i - 1))
				for n in 5:
					var ponta := Vector2.from_angle(PI / 2 + TAU * n / 5) * 0.032
					m.cano(p, p + Vector3(ponta.x, ponta.y, 0), 0.013, 0.002, METAL, 4)
		"quepe":  # o boné da farda
			m.torno([[0.12, 0.01, 0.01, 0.02], [0.125, 0.15 * l, 0.15, 0.02], [0.0, 0.18 * l, 0.186, 0.0], [-0.03, 0.182 * l, 0.188, 0.0]], lisa(cor), 14)
			m.torno([[0.015, 0.181 * l, 0.187, 0.0], [-0.03, 0.187 * l, 0.193, 0.0]], lisa(f.cor3), 14)
			m.bola(Vector3(0, -0.03, 0.2), Vector3(0.12, 0.012, 0.075), Color("14110f"), 12, 4)
			m.bola(Vector3(0, 0.06, 0.176), Vector3(0.025, 0.025, 0.01), METAL, 6, 4)
		"gorro":
			m.bola(Vector3(0, -0.045, -0.02), Vector3(0.188 * l, 0.15, 0.196), cor, 14, 8)
			m.torno([[-0.01, 0.19 * l, 0.196, -0.005], [-0.055, 0.19 * l, 0.197, -0.005]], lisa(cor.darkened(0.2)), 14)
	return m.fechar()


# A aba, por cima e por baixo. "cai" é quanto a beirada desce (ou sobe, se positivo).
static func aba(m: Malha, cor: Color, raio: float, grossa: float, cai: float) -> void:
	m.torno([[grossa, 0.12, 0.12, 0.0], [grossa / 2 + cai * 0.35, raio * 0.75, raio * 0.77, 0.0], [cai, raio, raio * 1.03, 0.0],
		[cai - grossa / 2, raio, raio * 1.03, 0.0], [-grossa / 2, 0.12, 0.12, 0.0]], lisa(cor), 18)
