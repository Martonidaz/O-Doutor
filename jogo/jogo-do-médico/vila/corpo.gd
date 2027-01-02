extends RefCounted
# Monta o corpo de cada pessoa a partir das feições: uma lista de medidas e escolhas (textos/aparencias.json).
# As medidas são as do boneco comum: 1,79 m de altura, quadril a 0,82 m, frente para +Z.

const Malha = preload("res://vila/malha.gd")
const Materiais = preload("res://vila/materiais.gd")
const Rosto = preload("res://vila/rosto.gd")

const ALTURA := 1.79  # metros do boneco comum, sem chapéu
const COURO := Color("5a3a22")
const BRANCO := Color("e9e2d0")
const METAL := Color("d8b45a")
const PARTES: Array[StringName] = [&"Peito", &"Saia", &"CalcaE", &"CalcaD", &"MangaE", &"MangaD", &"PunhoE", &"PunhoD", &"Cabeca", &"Nariz", &"Aba"]
# O que o corpo novo já traz desenhado dentro das peças de cima.
const SOBRAS: Array[StringName] = [&"BotaE", &"BotaD", &"Cinto", &"Garganta", &"OmbroE", &"OmbroD", &"MaoE", &"MaoD", &"Cabelo",
	&"OlhoE", &"OlhoD", &"BrancoE", &"BrancoD", &"SobrancelhaE", &"SobrancelhaD", &"OrelhaE", &"OrelhaD", &"Copa", &"Veu", &"Gola", &"Quebrado", &"Cangaco"]

# O tamanho da cabeça em relação ao corpo. No Godot ela é maior que a de verdade, para se ver o rosto num celular.
static var proporcao := 0.88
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


# As feições e as roupas do boneco, juntas numa ficha só. Dela sai o corpo inteiro, aqui e no Unreal.
static func ficha(boneco: Node3D) -> Dictionary:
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
	return f


static func montar(boneco: Node3D) -> void:
	var f := ficha(boneco)
	so_dele(f)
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
	boca.position = Rosto.frente(f, 0.0, Rosto.boca(f), -0.008)
	boca.visible = Rosto.detalhe == 1  # com mais detalhe, a boca já está esculpida
	var j := juntas(f)
	boneco.get_node("%BracoE").position = Vector3(j.ombro, j.caido, 0)
	boneco.get_node("%BracoD").position = Vector3(-j.ombro, j.caido, 0)
	boneco.get_node("%PernaE").position.x = j.quadril
	boneco.get_node("%PernaD").position.x = -j.quadril
	boneco.get_node("%Pescoco").position.y = j.pescoco
	boneco.get_node("%Pescoco").scale = Vector3.ONE * j.cabeca
	boneco.repousar(f)


# Onde ficam as juntas: quem tem ombro largo tem os braços mais longe, e a cabeça de criança é maior.
static func juntas(f: Dictionary) -> Dictionary:
	return {"ombro": largura(f, 0.45) + 0.004, "caido": 0.52 - 0.016 * Rosto.traco(f, "ombro_caido"),
		"quadril": 0.11 + 0.012 * Rosto.traco(f, "quadril"), "pescoco": 0.62 + 0.014 * Rosto.traco(f, "pescoco"),
		"cabeca": (float(f.get("cabeca", 1.0)) + 0.24 * f.crianca) * proporcao}


# Junta a ficha com os traços: o que a ficha não disse vem do traço, e o que ela disse só balança um pouco.
# É aqui que dois homens de 1,70 m e porte 0,98 deixam de ter o mesmo corpo.
static func so_dele(f: Dictionary) -> void:
	var t: Dictionary = f.get("tracos", {})
	var pele := Color(f.pele)
	f.pele_clara = clampf((pele.get_luminance() - 0.25) * 2.2, 0.0, 1.0)
	if not t.is_empty():
		f.porte = clampf(f.get("porte", 1.0) + 0.045 * t.peso, 0.7, 1.5)
		f.ombros = f.ombros + 0.02 * t.largo if f.has("ombros") else 1.0 + 0.07 * t.largo
		f.rosto = f.get("rosto", 1.0 + 0.055 * t.macas) + 0.02 * t.mandibula
		f.comprido = f.get("comprido", 1.0 + 0.05 * t.testa) + 0.015 * t.queixo_frente
		f.nariz = f.get("nariz", 1.0 + 0.28 * t.nariz_asas) + 0.06 * t.nariz_ponta
		f.queixo = f.get("queixo", (0.95 if f.dela else 1.0) + 0.05 * t.mandibula)
		f.palpebra = f.get("palpebra", 0.38 + 0.3 * t.olheira)
		f.cenho = f.get("cenho", 0.6 * t.arco)
		f.sobrancelha = f.get("sobrancelha", (0.8 if f.dela else 1.15) * (1.0 + 0.25 * t.sobrancelha_grossa))
		pele = pele.lightened(0.035 * t.pele) if t.pele > 0 else pele.darkened(-0.05 * t.pele)
		pele = pele.lerp(Color("a5542e") if t.pele_quente > 0 else Color("6f6a3a"), 0.06 * absf(t.pele_quente))
	pele = adoecer(f, pele)
	t = f.get("tracos", {})
	f.pele = pele
	# A mesma pele em três lugares: onde o sol bate todo dia, e onde a roupa e o chapéu não deixam.
	f.queimado = pele.lerp(Color("8c3f22"), 0.28 * f.pele_clara).darkened(0.14)
	f.guardada = pele.lightened(0.1 + 0.06 * f.pele_clara)
	var sol: float = t.get("sol", 0.0)
	f.braco_de_fora = pele.lerp(f.queimado, sol)
	f.braco_guardado = pele.lerp(f.guardada, sol)


# A doença por cima da pessoa: o rosto continua sendo o dela, e a cor, o peso e o inchaço são do mal (regras/quadro.gd).
static func adoecer(f: Dictionary, pele: Color) -> Color:
	var q: Dictionary = f.get("quadro", {})
	if q.is_empty():
		return pele
	# A palidez tira o vermelho, e não a cor: a pele escura fica cinza, e não branca.
	var cinza := Color.from_hsv(pele.h, pele.s * 0.45, minf(pele.v * 1.1, 1.0))
	pele = pele.lerp(cinza, 0.85 * clampf(mal(f, "palidez"), 0.0, 1.0))
	pele = pele.lerp(Color("c9a227").darkened(0.6 * (1.0 - pele.v)), 0.3 * clampf(mal(f, "amarelo"), 0.0, 1.0))
	pele = pele.lerp(Color("b5382c").darkened(0.5 * (1.0 - pele.v)), 0.13 * clampf(mal(f, "rubor"), 0.0, 1.0))
	f.porte = clampf(f.get("porte", 1.0) - 0.13 * mal(f, "magreza"), 0.66, 1.5)
	f.barriga = f.get("barriga", 0.0) * (1.0 - 0.6 * mal(f, "magreza")) + 0.24 * mal(f, "barriga")
	f.palpebra = clampf(f.get("palpebra", 0.35) + 0.45 * mal(f, "pesada") + 0.15 * mal(f, "fraqueza") - 0.5 * mal(f, "olho_aberto"), 0.0, 0.95)
	f.cenho = f.get("cenho", 0.0) * 0.5 - 0.7 * maxf(maxf(mal(f, "dor"), mal(f, "lagrima")), 0.7 * mal(f, "fraqueza"))  # a testa de quem sofre
	if mal(f, "sem_sobrancelha") > 0.4:
		f.sobrancelha = 0.25
	var t: Dictionary = f.get("tracos", {}).duplicate()
	if not t.is_empty():
		t.olheira = t.olheira + 1.5 * mal(f, "olheira")
		t.olho_fundo = t.olho_fundo + 1.6 * mal(f, "olhos_fundos")
		t.bochecha = t.bochecha - 1.5 * mal(f, "magreza") + 1.8 * mal(f, "inchaco")
		t.macas = t.macas + 0.8 * mal(f, "magreza") - 0.4 * mal(f, "inchaco")
		t.papada = t.papada + 0.9 * mal(f, "inchaco")
		t.sorriso = minf(t.sorriso, 1.0) - 1.1 * mal(f, "fraqueza") - 0.8 * mal(f, "dor")
		t.pernas = t.pernas + 3.2 * mal(f, "pernas")
		t.bracos = t.bracos - 1.1 * mal(f, "magreza")
		f.tracos = t
	return pele


static func mal(f: Dictionary, qual: String) -> float:
	return f.get("quadro", {}).get(qual, 0.0)


static func buscar(f: Dictionary) -> Dictionary:
	var chave := var_to_str(f)
	if not prontas.has(chave):
		prontas[chave] = fazer(f)
	return prontas[chave]


# As onze peças de uma pessoa. Null é a peça que ela não tem.
static func fazer(f: Dictionary) -> Dictionary:
	var perna := calca(f)
	var mordida := calca(f, true) if f.get("quadro", {}).get("ferida", "") == "cobra" or f.get("quadro", {}).get("perna", "") == "gota" else perna
	var braco := manga(f)
	return {
		&"Peito": tronco(f), &"Saia": saia(f) if f.de_saia else null,
		&"CalcaE": perna, &"CalcaD": mordida,
		&"MangaE": braco, &"MangaD": braco, &"PunhoE": antebraco(f, false), &"PunhoD": antebraco(f, true),
		&"Cabeca": cabeca(f), &"Nariz": rosto(f), &"Aba": chapeu(f)}


static func lisa(cor: Color) -> Callable:
	return func(_i: int, _j: int) -> Color: return cor


# --- Tronco ------------------------------------------------------------------

# O contorno do corpo: [altura, raio dos lados, raio da frente, quanto vai para a frente].
const DELE := [[0.60, 0.078, 0.074, 0.0], [0.575, 0.118, 0.088, 0.0], [0.545, 0.162, 0.106, 0.0], [0.50, 0.186, 0.124, 0.002], [0.43, 0.192, 0.138, 0.006], [0.30, 0.184, 0.142, 0.008], [0.12, 0.163, 0.128, 0.004], [0.0, 0.172, 0.132, 0.0], [-0.08, 0.17, 0.132, -0.002]]
const DELA := [[0.60, 0.066, 0.064, 0.0], [0.575, 0.102, 0.078, 0.0], [0.545, 0.14, 0.094, 0.0], [0.50, 0.162, 0.112, 0.004], [0.43, 0.166, 0.13, 0.012], [0.33, 0.158, 0.146, 0.022], [0.14, 0.13, 0.112, 0.004], [0.0, 0.172, 0.138, -0.002], [-0.08, 0.19, 0.152, -0.006]]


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
	var peito: float = 1.0 + 0.07 * Rosto.traco(f, "peito") * exp(-pow((y - 0.38) / 0.12, 2.0))
	var quadril: float = 1.0 + 0.08 * Rosto.traco(f, "quadril") * smoothstep(0.12, -0.04, y)
	return [y, achado[1] * peso * largo * quadril + 0.35 * barriga + folga, achado[2] * peso * peito + 0.55 * barriga + folga, achado[3] + 0.5 * barriga]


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
	fino *= 1.0 + 0.1 * Rosto.traco(f, "mandibula") + 0.35 * (f.get("porte", 1.0) - 1.0)
	m.torno([[0.72, 0.061 * fino, 0.062 * fino, 0.004], [0.64, 0.063 * fino, 0.065 * fino, 0.002], [0.57, 0.08 * fino, 0.076 * fino, 0.0]], lisa(f.braco_de_fora), 10)
	if not f.de_saia:
		m.torno(cascas(f, 0.015, -0.035, 1, 0.006), lisa(COURO), 14)
	for item: String in f.pecas:
		vestir(m, f, item)
	if mal(f, "suor") > 0.35 and not "paleto" in f.pecas:  # a camisa molhada no peito
		var molhado: Color = Color(f.roupa).darkened(0.3)
		var larga := 0.24 if "colete" in f.pecas or "gibao" in f.pecas else 0.3 + 0.35 * mal(f, "suor")
		# Mais molhada no meio, e na beira a cor já é a da roupa seca: mancha de suor não tem canto.
		var mancha := func(i: int, j: int) -> Color:
			return molhado.lerp(f.roupa, clampf(pow(absf(j - 5) / 5.0, 2.0) + pow(absf(i - 2) / 4.0, 2.0), 0.0, 1.0))
		m.torno(cascas(f, 0.53, 0.5 - 0.2 * mal(f, "suor"), 6, 0.0025), mancha, 10, -larga, larga)
		if not "colete" in f.pecas and not "gibao" in f.pecas:
			m.torno(cascas(f, 0.53, 0.47 - 0.25 * mal(f, "suor"), 6, 0.0025), mancha, 10, PI - larga, PI + larga)
	if f.get("quadro", {}).get("ferida", "") == "bala":
		var onde := na_frente(f, -0.1, 0.2, 0.0)
		if f.quadro.get("curativo", false):
			m.torno(cascas(f, 0.27, 0.13, 2, 0.012), lisa(BRANCO), 16)
		else:
			for i in 9:
				var r := 0.016 * sqrt(float(i))
				m.bola(na_frente(f, -0.1 + r * cos(i * 2.4), 0.19 - 0.012 * i + r * sin(i * 2.4), -0.006), Vector3(0.034, 0.036, 0.012), Color("7a1512") if i else Color("3a0808"), 9, 5)
			m.bola(onde, Vector3.ONE * 0.012, Color("2a0606"), 8, 5)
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
			m.cano(na_frente(f, 0, 0.56), na_frente(f, 0, 0.42), 0.05, 0.004, f.braco_de_fora, 5)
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
				m.bola((antes + p) / 2 + Vector3(0, 0, 0.02), Vector3(0.011, 0.024, 0.011), Color("a8824a"), 5, 3)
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


static func calca(f: Dictionary, mordida := false) -> ArrayMesh:
	var m := Malha.new()
	var grossa: float = lerpf(1.0, f.get("porte", 1.0), 0.7) * (1.0 + 0.09 * Rosto.traco(f, "pernas"))
	var pele: Color = f.braco_de_fora
	var tipo: String = "curta" if f.de_saia else f.get("calca", "comprida")
	var gota: bool = mordida and f.quadro.get("perna", "") == "gota"
	if gota and not f.de_saia:
		tipo = "arregacada"  # o pé que dói anda descalço, e de calça enrolada
	var fim: float = {"comprida": -0.72, "arregacada": -0.5, "curta": -0.42}[tipo]
	if tipo == "comprida" and f.get("pe", "bota") == "bota":
		fim = -0.54  # a calça entra no cano da bota
	if not f.de_saia:
		var joelho := 0.068 * grossa
		m.torno([[0.03, 0.07 * grossa, 0.075 * grossa, 0.0], [-0.06, 0.088 * grossa, 0.1 * grossa, 0.0], [-0.22, 0.079 * grossa, 0.088 * grossa, 0.004], [-0.37, joelho, joelho * 1.04, 0.006], [-0.47, 0.066 * grossa, 0.071 * grossa, -0.004], [fim, 0.062 * grossa if fim < -0.6 else 0.067 * grossa, 0.068 * grossa, 0.0]], lisa(f.calcas), 10)
		if tipo == "arregacada":
			m.torno([[fim + 0.03, 0.082 * grossa, 0.085 * grossa, 0.0], [fim - 0.02, 0.082 * grossa, 0.085 * grossa, 0.0]], lisa(Color(f.calcas).lightened(0.15)), 10)
	if tipo != "comprida":
		m.torno([[fim + 0.02, 0.05 * grossa, 0.052 * grossa, 0.0], [-0.53, 0.052 * grossa, 0.06 * grossa, -0.012], [-0.66, 0.038 * grossa, 0.043 * grossa, -0.008], [-0.76, 0.033, 0.04, 0.0]], lisa(pele), 8)
	if gota:  # o pé incha em volta do dedão, que é a junta que dói
		var brasa := pele.lerp(Color("c8402f"), 0.62)
		m.bola(Vector3(0, -0.782, 0.055), Vector3(0.056, 0.043, 0.13), pele.lerp(brasa, 0.35), 12, 6)
		m.bola(Vector3(-0.03, -0.782, 0.14), Vector3(0.038, 0.037, 0.05), brasa, 10, 6)
		return m.fechar()
	if mordida:  # a perna incha e escurece em volta dos dois furos
		var roxo := pele.lerp(Color("4a1f33"), 0.6)
		m.torno([[-0.44, 0.07 * grossa, 0.075 * grossa, 0.0], [-0.56, 0.088 * grossa, 0.094 * grossa, -0.006], [-0.7, 0.074, 0.08, 0.0], [-0.77, 0.056, 0.07, 0.01]], func(i: int, j: int) -> Color: return roxo if i == 1 else pele.lerp(roxo, 0.3 + 0.1 * (j % 3)), 12)
		for x: float in [-0.012, 0.012]:
			m.bola(Vector3(x, -0.6, 0.09 * grossa), Vector3.ONE * 0.006, Color("2a0c10"), 6, 4)
		if f.quadro.get("curativo", false):
			m.torno([[-0.52, 0.09 * grossa, 0.096 * grossa, -0.004], [-0.66, 0.084 * grossa, 0.09 * grossa, 0.0]], lisa(BRANCO), 12)
		m.bola(Vector3(0, -0.785, 0.055), Vector3(0.058, 0.042, 0.13), pele.lerp(roxo, 0.35), 10, 5)
		return m.fechar()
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
	var grosso: float = lerpf(0.88 if f.dela else 1.0, f.get("porte", 1.0), 0.6) * (1.0 + 0.11 * Rosto.traco(f, "bracos"))
	var cor: Color = f.cor2 if "colete" in f.pecas and f.get("mangas_do_colete", false) else f.roupa
	var curta: bool = f.get("manga", "comprida") == "curta"
	var bufante: float = 1.35 if f.get("manga", "") == "bufante" else 1.0
	m.bola(Vector3(-0.014, -0.026, 0), Vector3(0.066, 0.064, 0.07) * grosso * bufante, cor, 12, 6)
	if curta:
		m.torno([[-0.02, 0.064 * grosso, 0.069 * grosso, 0.0], [-0.15, 0.066 * grosso, 0.068 * grosso, 0.0]], lisa(cor), 10)
		m.cano(Vector3(0, -0.1, 0), Vector3(0, -0.29, 0), 0.052 * grosso, 0.042 * grosso, f.braco_guardado, 8)
	else:
		m.torno([[-0.02, 0.064 * grosso * bufante, 0.069 * grosso * bufante, 0.0], [-0.14, 0.06 * grosso, 0.063 * grosso, 0.0], [-0.3, 0.051 * grosso, 0.052 * grosso, 0.0]], lisa(cor), 10)
	return m.fechar()


static func antebraco(f: Dictionary, direito: bool) -> ArrayMesh:
	var m := Malha.new()
	var grosso: float = lerpf(0.88 if f.dela else 1.0, f.get("porte", 1.0), 0.5) * (1.0 + 0.09 * Rosto.traco(f, "bracos"))
	var jeito: String = f.get("manga", "comprida")
	var pele: Color = f.braco_de_fora
	if jeito in ["curta", "arregacada"]:
		m.bola(Vector3.ZERO, Vector3.ONE * 0.044 * grosso, pele if jeito == "curta" else f.roupa, 8, 5)
		m.cano(Vector3.ZERO, Vector3(0, -0.24, 0), 0.045 * grosso, 0.029 * grosso, pele, 8)
		if jeito == "arregacada":
			m.cano(Vector3(0, 0.0, 0), Vector3(0, -0.06, 0), 0.055 * grosso, 0.056 * grosso, Color(f.roupa).lightened(0.1), 10)
	else:
		m.bola(Vector3.ZERO, Vector3.ONE * 0.052 * grosso, f.roupa, 8, 5)
		m.cano(Vector3.ZERO, Vector3(0, -0.225, 0), 0.052 * grosso, 0.04 * grosso, f.roupa, 10)
		if "paleto" in f.pecas or "farda" in f.pecas:
			m.cano(Vector3(0, -0.215, 0), Vector3(0, -0.24, 0), 0.041 * grosso, 0.041 * grosso, f.cor3 if "farda" in f.pecas else f.cor2, 10)
	if direito:
		ferir(m, f, grosso, pele)
	mao(m, f, pele, lerpf(1.0, grosso, 0.5))
	if direito and f.get("bengala", false):
		m.cano(Vector3(0, -0.25, 0.06), Vector3(0.0, -0.74, 0.1), 0.015, 0.011, Color("6a4428"), 6)
		m.cano(Vector3(0, -0.25, 0.1), Vector3(0, -0.25, -0.03), 0.018, 0.016, Color("6a4428"), 6)
	return m.fechar()


# A ferida fica no antebraço direito, o lado que a câmera da consulta vê.
static func ferir(m: Malha, f: Dictionary, grosso: float, pele: Color) -> void:
	var q: Dictionary = f.get("quadro", {})
	var qual: String = q.get("ferida", "")
	if qual in ["", "cobra", "bala"]:
		return
	var sangue := Color("7a1512")
	if q.get("curativo", false):
		var fim := -0.2 if qual == "corte" else -0.23
		m.torno([[-0.03, 0.056 * grosso, 0.057 * grosso, 0.0], [fim, 0.046 * grosso, 0.047 * grosso, 0.0]], func(i: int, j: int) -> Color: return BRANCO if (i + j) % 2 else BRANCO.darkened(0.07), 12)
		if qual == "osso":  # a tala: duas ripas e três amarras
			for x: float in [-1.0, 1.0]:
				m.caixa(Vector3(0.056 * grosso * x, -0.13, 0), Vector3(0.008, 0.25, 0.036), Color("8a6238"))
			for y: float in [-0.04, -0.13, -0.21]:
				m.cano(Vector3(0, y, 0), Vector3(0, y - 0.014, 0), 0.066 * grosso, 0.064 * grosso, Color("c9b48a"), 10)
		return
	match qual:
		"corte":
			for i in 7:  # o sangue desce em fios até a mão
				var volta := 0.4 + 0.32 * i
				var raio := 0.049 * grosso
				var de := Vector3(raio * cos(volta), -0.1 - 0.008 * (i % 3), raio * sin(volta))
				m.cano(de, Vector3(de.x * 0.72, -0.2 - 0.016 * (i * 5 % 4), de.z * 0.72), 0.0062, 0.0028, sangue, 4)
			m.cano(Vector3(0.03, -0.09, 0.045) * Vector3(grosso, 1, grosso), Vector3(-0.03, -0.125, 0.045) * Vector3(grosso, 1, grosso), 0.008, 0.004, sangue.darkened(0.35), 5)
		"queimadura":
			var viva := pele.lerp(Color("c2452f"), 0.62)
			m.torno([[-0.02, 0.05 * grosso, 0.051 * grosso, 0.0], [-0.12, 0.046 * grosso, 0.047 * grosso, 0.0], [-0.235, 0.037 * grosso, 0.038 * grosso, 0.0]], func(i: int, j: int) -> Color: return viva if (i * 3 + j) % 4 else viva.lerp(Color("e39a7c"), 0.5), 12)
			for i in 9:  # as bolhas
				var volta := i * 2.4
				m.bola(Vector3(0.043 * grosso * cos(volta), -0.05 - 0.018 * i, 0.043 * grosso * sin(volta)), Vector3.ONE * (0.009 + 0.003 * (i % 3)), Color("e8b79a"), 6, 4)
		"osso":  # a curva onde não devia haver curva, e o inchaço roxo
			m.bola(Vector3(0.016, -0.13, 0.018), Vector3(0.054, 0.062, 0.054) * grosso, pele.lerp(Color("5a2a4a"), 0.42), 10, 7)
			m.bola(Vector3(0.024, -0.145, 0.03), Vector3(0.038, 0.03, 0.036) * grosso, pele.lerp(Color("5a2a4a"), 0.6), 8, 5)


# A palma e o polegar, que aponta para a frente. Com mais detalhe, os quatro dedos, meio fechados como os de quem descansa.
static func mao(m: Malha, f: Dictionary, pele: Color, grossa: float) -> void:
	if Rosto.detalhe == 1:
		m.bola(Vector3(0, -0.285, 0), Vector3(0.034, 0.064, 0.05) * grossa, pele, 8, 5)
		m.bola(Vector3(0, -0.265, 0.045), Vector3(0.017, 0.036, 0.018) * grossa, pele, 6, 4)
		return
	m.bola(Vector3(0, -0.268, 0.002), Vector3(0.021, 0.05, 0.042) * grossa, pele, 10, 7)
	var comprida := 1.0 + 0.1 * Rosto.traco(f, "pescoco")
	for i in 4:
		var z: float = (0.029 - 0.0195 * i) * grossa
		var longo: float = [0.05, 0.057, 0.053, 0.042][i] * comprida
		var raiz := Vector3(0, -0.303 + 0.004 * absf(i - 1.3), z)
		var meio := raiz + Vector3(-0.006, -longo * 0.62, 0.001)
		var ponta := meio + Vector3(-0.016, -longo * 0.5, 0.002)
		m.cano(raiz, meio, 0.0104 * grossa, 0.0094 * grossa, pele, 6)
		m.bola(meio, Vector3.ONE * (0.0097 + 0.0045 * Rosto.mal(f, "juntas")) * grossa, pele.lerp(Color("c25a4a"), 0.35 * clampf(Rosto.mal(f, "juntas"), 0.0, 1.0)), 6, 4)
		m.cano(meio, ponta, 0.0094 * grossa, 0.0078 * grossa, pele, 6)
		m.bola(ponta, Vector3.ONE * 0.008 * grossa, pele.lightened(0.12), 6, 4)
	m.cano(Vector3(0, -0.245, 0.033), Vector3(-0.005, -0.283, 0.058), 0.0125 * grossa, 0.0108 * grossa, pele, 6)
	m.bola(Vector3(-0.005, -0.283, 0.058), Vector3.ONE * 0.011 * grossa, pele, 6, 4)
	m.cano(Vector3(-0.005, -0.283, 0.058), Vector3(-0.009, -0.31, 0.062), 0.0105 * grossa, 0.0085 * grossa, pele, 6)
	m.bola(Vector3(-0.009, -0.31, 0.062), Vector3.ONE * 0.0088 * grossa, pele.lightened(0.12), 6, 4)


# --- Cabeça ------------------------------------------------------------------

const MEIO := Rosto.MEIO


static func cranio(f: Dictionary) -> Vector3:
	return Vector3(0.162 * f.get("rosto", 1.0), 0.19 * f.get("comprido", 1.0), 0.168)


static func cabeca(f: Dictionary) -> ArrayMesh:
	var m := Malha.new()
	Rosto.esculpir(m, f)
	var r := cranio(f)
	var pele: Color = f.braco_de_fora
	if not f.de_veu:
		for lado: float in [-1.0, 1.0]:
			var tamanho := 1.0 + 0.2 * Rosto.traco(f, "orelha")
			var onde := Vector3((r.x - 0.002 + 0.004 * Rosto.traco(f, "orelha")) * lado, Rosto.no_rosto(f, 0.16), -0.008)
			m.bola(onde, Vector3(0.016, 0.038, 0.026) * tamanho, pele, 7, 6, Basis.from_euler(Vector3(-0.15, 0.3 * lado, 0)))
			m.bola(onde + Vector3(0.006 * lado, 0.003, 0.004), Vector3(0.013, 0.024, 0.015) * tamanho, pele.darkened(0.3), 6, 4)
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
		Rosto.touca(m, f, cor, 0.011, true)
		return
	if tipo == "raspado":
		Rosto.touca(m, f, cor.lerp(f.pele, 0.15), 0.004)
		return
	# Cada cabelo tem a sua grossura: o curto de um não é o curto do outro.
	Rosto.touca(m, f, cor, (0.013 + 0.005 * Rosto.traco(f, "bochecha")) * (0.7 if coberto else 1.0))
	match tipo:
		"crespo":  # o cabelo que cresce para cima e para os lados
			var cheio: float = 0.055 * f.get("volume", 1.0)
			Rosto.touca(m, f, cor, (0.5 if coberto else 1.0) * (0.02 + 1.15 * cheio), false, Rosto.LINHA, true)
			if Rosto.detalhe == 1 and not coberto:
				for i in 14:
					var p := espiral(i, 14)
					m.bola(Vector3(0, 0.215, -0.045) + p * Vector3(r.x + cheio * 0.7, r.y * 0.85 + cheio * 0.8, r.z + cheio * 0.6), Vector3.ONE * 0.042, cor.lightened(0.03 * (i % 3)), 6, 4)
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
	var labio := Rosto.boca(f) + 0.0215  # o meio entre o nariz e a boca
	if tipo in ["bigode", "cavanhaque", "cheia", "comprida"]:
		for lado: float in [-1.0, 1.0]:
			m.cano(Rosto.frente(f, 0.003 * lado, labio, 0.002), Rosto.frente(f, 0.032 * lado, labio - 0.003, 0.002), 0.0115, 0.011, pelo, 6)
			m.cano(Rosto.frente(f, 0.032 * lado, labio - 0.003, 0.002), Rosto.frente(f, 0.066 * lado, labio - 0.02, 0.001), 0.011, 0.004, pelo, 6)
	match tipo:
		"bigodao":  # as pontas sobem
			for lado: float in [-1.0, 1.0]:
				m.cano(Rosto.frente(f, 0.0, labio, 0.006), Rosto.frente(f, 0.066 * lado, labio - 0.012, 0.008), 0.017, 0.015, pelo, 7)
				m.cano(Rosto.frente(f, 0.064 * lado, labio - 0.012, 0.008), Rosto.frente(f, 0.108 * lado, labio + 0.024, 0.018), 0.015, 0.003, pelo, 7)
		"cavanhaque":
			var fim := Rosto.frente(f, 0, Rosto.no_rosto(f, 0.03))
			m.bola(fim + Vector3(0, -0.012, -0.004), Vector3(0.034, 0.05, 0.026), pelo, 9, 6)
		"cheia", "comprida":
			m.bola(Vector3(0, 0.034, 0.02), Vector3(0.137 * f.get("rosto", 1.0), 0.088, 0.141), pelo, 16, 8)
			m.bola(Vector3(0, 0.0, 0.07), Vector3(0.088, 0.062, 0.086), pelo.lightened(0.03), 12, 7)
			for lado: float in [-1.0, 1.0]:
				m.bola(Vector3(0.136 * f.get("rosto", 1.0) * lado, 0.1, 0.02), Vector3(0.019, 0.062, 0.04), pelo, 8, 6)
			if tipo == "comprida":
				m.bola(Vector3(0, -0.07, 0.085), Vector3(0.095, 0.145, 0.065), pelo.lightened(0.08), 10, 7)
		"costeletas":
			for lado: float in [-1.0, 1.0]:
				m.bola(Vector3(0.13 * f.get("rosto", 1.0) * lado, 0.112, 0.036), Vector3(0.02, 0.056, 0.036), pelo, 8, 6)


# O que só se vê de perto: olhos, sobrancelhas, óculos e as marcas da vida. Some a 20 metros.
static func rosto(f: Dictionary) -> ArrayMesh:
	var m := Malha.new()
	Rosto.olhos(m, f)
	Rosto.sobrancelhas(m, f)
	Rosto.marcas(m, f)
	Rosto.sintomas(m, f)
	if f.get("oculos", false):
		for lado: float in [-1.0, 1.0]:
			var o := Rosto.olho(f, lado)
			var olho := Rosto.frente(f, o.x, o.y)
			var antes := Vector3.INF
			for i in 11:
				var volta := TAU * i / 10.0
				var p := olho + Vector3(0.041 * cos(volta), 0.039 * sin(volta), 0.027)
				if antes != Vector3.INF:
					m.cano(antes, p, 0.0035, 0.0035, METAL, 4)
				antes = p
			m.cano(olho + Vector3(0.041 * lado, 0, 0.027), Vector3(cranio(f).x * lado, 0.18, 0.0), 0.003, 0.003, METAL, 4)
		m.cano(Rosto.frente(f, -0.02, 0.19, 0.01), Rosto.frente(f, 0.02, 0.19, 0.01), 0.0035, 0.0035, METAL, 4)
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
		Rosto.touca(m, f, veu, 0.03, false, Rosto.VEU)
		descer(m)
		m.torno([[-0.2, r.x + 0.03, 0.15, -0.06], [-0.5, 0.22, 0.15, -0.09]], lisa(veu), 10, PI * 0.42, PI * 1.58)
		# A tira branca da testa.
		m.torno([[0.0, 0.142, 0.14, 0.0], [-0.045, 0.158, 0.156, 0.0]], lisa(BRANCO), 10, -1.1, 1.1)
		return m.fechar()
	if f.has("lenco") and not f.de_chapeu:
		var pano := Color(f.lenco)
		Rosto.touca(m, f, pano, 0.02, false, Rosto.LENCO)
		descer(m)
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
			cupula(m, 0.13, Vector2(0.187 * l, 0.192), cor)
			m.torno([[0.03, 0.182 * l, 0.187, 0.0], [0.015, 0.187 * l, 0.192, 0.0]], lisa(Color("d9b98a")), 14)
			for lado: float in [-1.0, 1.0]:
				m.cano(Vector3((r.x + 0.012) * lado, -0.03, 0.03), Vector3(0.0, -0.32, 0.12), 0.006, 0.006, Color("d9b98a"), 4)
		"coco":
			aba(m, cor, 0.245, 0.02, 0.03)
			cupula(m, 0.155, Vector2(0.183 * l, 0.188), cor)
			m.torno([[0.045, 0.181 * l, 0.186, 0.0], [0.004, 0.188 * l, 0.193, 0.0]], lisa(fita), 14)
		"cartola":
			aba(m, cor, 0.26, 0.02, 0.022)
			m.torno([[0.3, 0.01, 0.01, 0.0], [0.298, 0.172 * l, 0.176, 0.0], [0.14, 0.16 * l, 0.165, 0.0], [0.0, 0.181 * l, 0.187, 0.0]], lisa(cor), 14)
			m.torno([[0.05, 0.178 * l, 0.183, 0.0], [0.004, 0.187 * l, 0.192, 0.0]], lisa(fita), 14)
		"cangaceiro":  # o do vaqueiro, com a aba da frente quebrada. Estrela e moeda no chapéu são de uns 50 anos depois.
			aba(m, cor, 0.235, 0.018, 0.01)
			cupula(m, 0.13, Vector2(0.185 * l, 0.19), cor)
			m.meia_lua(0.205, 0.235, 0.115, cor.lightened(0.06))
			m.torno([[0.03, 0.18 * l, 0.185, 0.0], [0.015, 0.185 * l, 0.19, 0.0]], lisa(Color("b08a5c")), 14)
			for lado: float in [-1.0, 1.0]:
				m.cano(Vector3((r.x + 0.012) * lado, -0.03, 0.03), Vector3(0.0, -0.32, 0.12), 0.006, 0.006, Color("b08a5c"), 4)
		"quepe":  # o boné da farda
			m.torno([[0.12, 0.01, 0.01, 0.02], [0.125, 0.15 * l, 0.15, 0.02], [0.0, 0.18 * l, 0.186, 0.0], [-0.03, 0.182 * l, 0.188, 0.0]], lisa(cor), 14)
			m.torno([[0.015, 0.181 * l, 0.187, 0.0], [-0.03, 0.187 * l, 0.193, 0.0]], lisa(f.cor3), 14)
			m.bola(Vector3(0, -0.03, 0.2), Vector3(0.12, 0.012, 0.075), Color("14110f"), 12, 4)
			m.bola(Vector3(0, 0.06, 0.176), Vector3(0.025, 0.025, 0.01), METAL, 6, 4)
		"gorro":
			cupula(m, 0.105, Vector2(0.188 * l, 0.194), cor, -0.045)
			m.torno([[-0.01, 0.19 * l, 0.196, 0.0], [-0.05, 0.19 * l, 0.197, 0.0]], lisa(cor.darkened(0.2)), 14)
	# O chapéu assenta na testa: a cabeça esculpida é mais fina ali do que era a bola.
	for i in m.pontos.size():
		m.pontos[i] = Vector3(m.pontos[i].x * 0.9, m.pontos[i].y - 0.014, m.pontos[i].z * 0.9)
	return m.fechar()


# A copa redonda: só a metade de cima de uma bola.
static func cupula(m: Malha, alto: float, raios: Vector2, cor: Color, base := 0.0) -> void:
	var aneis := []
	for i in 7:
		var volta := maxf(0.04, PI / 2 * i / 6.0)
		aneis.append([base + alto * cos(volta), raios.x * sin(volta), raios.y * sin(volta), 0.0])
	m.torno(aneis, lisa(cor), 14)


# O que foi medido a partir do pescoço passa a contar a partir do nó do chapéu.
static func descer(m: Malha) -> void:
	for i in m.pontos.size():
		m.pontos[i] = m.pontos[i] - Vector3(0, 0.29, 0)


# A aba, por cima e por baixo. "cai" é quanto a beirada desce (ou sobe, se positivo).
static func aba(m: Malha, cor: Color, raio: float, grossa: float, cai: float) -> void:
	m.torno([[grossa, 0.12, 0.12, 0.0], [grossa / 2 + cai * 0.35, raio * 0.75, raio * 0.77, 0.0], [cai, raio, raio * 1.03, 0.0],
		[cai - grossa / 2, raio, raio * 1.03, 0.0], [-grossa / 2, 0.12, 0.12, 0.0]], lisa(cor), 18)
