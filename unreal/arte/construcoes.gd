extends RefCounted
# As casas, a capela e o poço da versão do Unreal. Entram no lugar das peças simples de vila/casa.tscn e vila/vila.tscn,
# com as mesmas medidas por fora: as paredes que barram o doutor continuam onde estavam.

const Materiais = preload("res://vila/materiais.gd")
const Plantas = preload("res://vila/plantas.gd")
const Molde = preload("molde.gd")
const VERSOES := 4

# Mais da metade das casas é só caiada. O resto leva terra na cal: ocre, barro rosado, e o azul do anil.
const PAREDES: Array[String] = ["efe9da", "e9e1cf", "f2ecdf", "e6dcc8", "ece4d4", "d8b273", "cf9f7e", "bccdd0"]
const DETALHES: Array[String] = ["3f617c", "6a4a32", "4d6450", "7c4033", "5b4330", "3d5a66"]
const BARRO := "a67f5e"

static var moldes := {}


# A terra do sertão pernambucano é rasa, pedregosa e puxa para o marrom avermelhado, e não para o amarelo de praia.
# A rua é a mesma terra, só mais pisada: sem isto ela parece um tapete estendido no chão.
static func pintar_a_terra(vila: Node3D) -> void:
	for chave: String in Materiais.prontos:
		if chave.begins_with("areia "):
			var cor: Color = Materiais.prontos[chave].albedo_color
			if Materiais.prontos[chave] == Materiais.areia():  # o chão de tudo: a chuva muda a cor dele, e por isso vale o material
				cor = Color("6a4836")
			elif cor.is_equal_approx(Color("b8966f")):
				cor = Color("70503e")
			elif cor.v > 0.75:  # a praia fica clara, e só perde o amarelo
				cor = cor.lerp(Color("cfc4b0"), 0.6)
			else:
				cor = cor * Color(0.8, 0.74, 0.76)
			Materiais.prontos[chave].albedo_color = cor
	# A pedra das serras é granito cinza, escurecido de líquen e de chuva. Ao sol ela clareia sozinha.
	var serras: Node3D = vila.get_node("Mapa").serras
	serras.pedra.albedo_color = Color("7f8088")
	for rocha: MeshInstance3D in vila.find_children("RochaBranca*", "MeshInstance3D", true, false):
		rocha.material_override = serras.pedra.duplicate()
		rocha.material_override.albedo_color = Color("c4c2c0")  # clara, mas ainda pedra
	serras.arbustos.albedo_color = Color("9a9c8c")
	serras.mata.albedo_color = Color("a9a894")


static func vestir(vila: Node3D) -> void:
	pintar_a_terra(vila)
	var casas := vila.find_children("*", "StaticBody3D", true, false).filter(func(no: Node) -> bool: return no.has_node("%Telhado") and no.has_node("%Parede"))
	for casa: Node3D in casas:
		vestir_casa(casa, hash(casa.global_position.snapped(Vector3.ONE * 0.5)))
	trocar(vila.get_node("Capela"), ["Nave", "Telhado", "Porta", "Oculo", "CruzV", "CruzH"], capela(), {
		"parede": Materiais.cal(Color("f1ecdf")), "barra": Materiais.cal(Color("4a6f8a")), "madeira": Materiais.madeira(Color("3f617c"))})
	for poco: Node3D in vila.find_children("Poco*", "StaticBody3D", true, false):
		trocar(poco, ["Pedra", "Esteio1", "Esteio2", "Trave"], poco_de_pedra(), {})
	print("arte do Unreal: %d casas" % casas.size())


static func vestir_casa(casa: Node3D, sorte: int) -> void:
	var pobre := absi(casa.global_position.x) > 20.0 and sorte % 3 == 0  # nas ruas de trás, uma em três é de taipa nua
	var parede := Color(PAREDES[sorte % PAREDES.size()])
	var detalhe := Color(DETALHES[(sorte / 8) % DETALHES.size()])
	if casa.get_parent().name == "Consultorio" or casa.get_parent().name.begins_with("Consultorio"):
		parede = Color("f2ecdf")
		detalhe = Color("2f5d50")  # a cor da porta do doutor é do jogo
	var tintas := {"parede": Materiais.cal(parede), "barra": Materiais.cal(detalhe), "madeira": Materiais.madeira(detalhe)}
	if pobre:
		tintas = {"parede": Materiais.superficie("taipa", Color(BARRO), 0.5, 1.0, 0.3), "barra": null, "madeira": Materiais.madeira(Color("6a4a32"))}
	trocar(casa, ["Parede", "Barra", "Telhado", "Vao", "Porta", "JanelaE", "JanelaD", "VaoE", "VaoD"], casa_de_porta_e_janela((sorte / 64) % VERSOES), tintas)


# Esconde as peças simples e põe as novas no mesmo lugar.
static func trocar(dono: Node3D, antigas: Array, novas: Dictionary, tintas: Dictionary) -> void:
	for nome: String in antigas:
		dono.get_node(nome).hide()
	for nome: String in novas:
		var tinta: Material = tintas[nome] if tintas.has(nome) else tinta_de(nome)
		if tinta == null:
			continue
		var peca := MeshInstance3D.new()
		peca.mesh = novas[nome]
		peca.material_override = tinta
		peca.visibility_range_end = 45.0 if nome == "ferro" else 0.0
		dono.add_child(peca)


static func tinta_de(nome: String) -> Material:
	match nome:
		"telha":
			if not Materiais.prontos.has("telha_de_barro"):
				var barro := Plantas.tinta(Color.WHITE)
				barro.roughness = 0.88
				barro.uv1_triplanar = true
				barro.uv1_world_triplanar = true
				barro.uv1_scale = Vector3.ONE * 1.5
				barro.albedo_texture = Materiais.textura("barro", false, 0.3)
				barro.normal_enabled = true
				barro.normal_texture = Materiais.textura("barro", true, 0.3)
				barro.normal_scale = 0.6
				Materiais.prontos["telha_de_barro"] = barro
			return Materiais.prontos["telha_de_barro"]
		"madeira_crua":
			return Materiais.madeira(Color("6f5540"))
		"ferro":
			var ferro := Materiais.superficie("barro", Color("3a322d"), 4.0, 0.5, 0.3)
			ferro.metallic = 0.6
			ferro.roughness = 0.6
			return ferro
		"escuro":
			return Materiais.superficie("barro", Color("17120e"), 1.0, 0.2, 0.3)
		"corda":
			return Plantas.tinta(Color.WHITE)
	return Materiais.superficie("rocha", Color("a39a8e"), 0.9, 1.0, 0.3)


# --- Casa ---------------------------------------------------------------------

# Porta no meio e uma janela de cada lado, o cume correndo ao longo da rua e o beiral de telha: a casa de rua do sertão.
static func casa_de_porta_e_janela(versao: int) -> Dictionary:
	if moldes.has(versao):
		return moldes[versao]
	var m := Molde.new(1878 + versao)
	var porta := Rect2(2.0, 0.0, 1.0, 2.1)
	var janelas: Array[Rect2] = [Rect2(0.43, 1.12, 0.95, 1.05), Rect2(3.62, 1.12, 0.95, 1.05)]
	var vaos: Array[Rect2] = [porta]
	vaos.append_array(janelas)
	const X := Vector3.RIGHT
	const Y := Vector3.UP
	const Z := Vector3.BACK  # no Godot, +z vem para quem olha
	m.parede("parede", Vector3(-2.5, 0, 2), X, Y, Vector2(5, 3.24), vaos)
	m.parede("parede", Vector3(2.5, 0, -2), -X, Y, Vector2(5, 3.24))
	for lado: float in [-1.0, 1.0]:
		m.parede("parede", Vector3(2.5 * lado, 0, 2 * lado), -Z * lado, Y, Vector2(4, 3.24))
		oitao(m, 2.5 * lado)
	# A barra de cor no pé da parede esconde o respingo da chuva.
	for trecho: Array in [[-2.5, 2.0], [0.5, 2.0]]:
		m.parede("barra", Vector3(trecho[0], 0, 2.014), X, Y, Vector2(trecho[1], 0.5), [], 0.0, 0.006)
	m.parede("barra", Vector3(2.5, 0, -2.014), -X, Y, Vector2(5, 0.5), [], 0.0, 0.006)
	for lado: float in [-1.0, 1.0]:
		m.parede("barra", Vector3(2.514 * lado, 0, 2 * lado), -Z * lado, Y, Vector2(4, 0.5), [], 0.0, 0.006)
	m.caixa("escuro", Vector3(0, 1.5, 1.6), Vector3(4.6, 2.9, 0.05))  # lá dentro não entra sol
	m.portal(Vector3(0, 1.05, 1.99), Vector2(1.0, 2.1), true)
	if versao % 2:
		m.folha(Vector3(0, 1.05, 1.9), Vector2(0.92, 2.04), 5)
	else:  # porta de duas folhas
		for lado: float in [-1.0, 1.0]:
			m.folha(Vector3(0.23 * lado, 1.05, 1.9), Vector2(0.45, 2.04), 3)
	for i in 2:
		var meio := Vector3(janelas[i].get_center().x - 2.5, janelas[i].get_center().y, 1.99)
		m.portal(meio, Vector2(0.95, 1.05), true)
		for lado: float in [-1.0, 1.0]:
			if versao == 2 and i == 0:  # aberta, encostada na parede de fora
				m.folha(meio + Vector3(0.69 * lado, 0, 0.09), Vector2(0.42, 0.98), 3)
			else:
				m.folha(meio + Vector3(0.215 * lado, 0, -0.07), Vector2(0.42, 0.98), 3)
	m.telhado(2.72, 2.55, 3.0, 4.42)
	lajes(m, -2.5, 2.5, 2.42)
	moldes[versao] = m.prontas()
	return moldes[versao]


# O oitão é o triângulo da parede, embaixo do cume.
static func oitao(m: Molde, x: float) -> void:
	var st := m.tecido("parede")
	st.set_smooth_group(-1)
	for i in 10:
		var de := -2.0 + 0.4 * i
		var ate := de + 0.4
		var alto := func(z: float) -> float: return 4.34 - 0.55 * absf(z)
		m.quadro(st, Vector3(x, 3.2, de), Vector3(x, 3.2, ate), Vector3(x, alto.call(ate), ate), Vector3(x, alto.call(de), de), Vector3(signf(x), 0, 0))


# A calçada é de pedra irregular, assentada sem régua.
static func lajes(m: Molde, de: float, ate: float, z: float) -> void:
	var x := de
	while x < ate - 0.15:
		var larga := minf(m.dado.randf_range(0.35, 0.8), ate - x)
		for fila in 2:
			m.caixa("pedra", Vector3(x + larga / 2, 0.012 + m.dado.randf_range(0, 0.014), z - 0.2 + 0.41 * fila), Vector3(larga - 0.035, 0.06, 0.385),
				Basis.from_euler(Vector3(m.dado.randf_range(-0.015, 0.015), m.dado.randf_range(-0.05, 0.05), m.dado.randf_range(-0.015, 0.015))))
		x += larga


# --- Capela -------------------------------------------------------------------

# A fachada sobe mais que o telhado e termina em curvas, com a sineira no alto. É o barroco que chegou pobre ao sertão.
static func perfil(x: float) -> float:
	var p := absf(x) / 3.15
	if p > 0.8:
		return 5.0
	if p > 0.34:
		return lerpf(7.1, 5.25, smoothstep(0.34, 0.8, p)) - 0.28 * sin(PI * (p - 0.34) / 0.46)
	return 7.1


static func capela() -> Dictionary:
	var m := Molde.new(77)
	const X := Vector3.RIGHT
	const Y := Vector3.UP
	const Z := Vector3.BACK
	const FRENTE := 4.12
	var st := m.tecido("parede")
	m.parede("parede", Vector3(-3.15, 0, FRENTE), X, Y, Vector2(6.3, 5.0), [Rect2(2.4, 0, 1.5, 2.7), Rect2(1.05, 3.3, 0.7, 1.0), Rect2(4.55, 3.3, 0.7, 1.0)], 0.3)
	st.set_smooth_group(900)
	for i in 63:
		var a := -3.15 + 0.1 * i
		var b := a + 0.1
		if absf((a + b) / 2) < 0.4:  # o arco do sino
			arco_do_sino(m, a, b, FRENTE)
			continue
		m.quadro(st, Vector3(a, 5.0, FRENTE), Vector3(b, 5.0, FRENTE), Vector3(b, perfil(b), FRENTE), Vector3(a, perfil(a), FRENTE), Z)
		m.quadro(st, Vector3(a, 5.0, FRENTE - 0.45), Vector3(b, 5.0, FRENTE - 0.45), Vector3(b, perfil(b), FRENTE - 0.45), Vector3(a, perfil(a), FRENTE - 0.45), -Z)
	for i in 63:  # o friso azul que acompanha a curva
		var a := -3.15 + 0.1 * i
		var b := a + 0.1
		var rumo := Vector3(b - a, perfil(b) - perfil(a), 0)
		m.caixa("barra", Vector3((a + b) / 2, (perfil(a) + perfil(b)) / 2 + 0.03, FRENTE - 0.2), Vector3(rumo.length() + 0.03, 0.1, 0.62), Basis(Vector3.BACK, atan2(rumo.y, rumo.x)))
	for lado: float in [-1.0, 1.0]:
		m.parede("parede", Vector3(3.0 * lado, 0, 4.0 * lado), -Z * lado, Y, Vector2(8, 4.6), [Rect2(1.6, 2.5, 0.6, 1.1), Rect2(5.6, 2.5, 0.6, 1.1)], 0.3)
		m.caixa("barra", Vector3(2.99 * lado, 2.5, FRENTE - 0.08), Vector3(0.42, 5.0, 0.3))  # os cunhais
		m.caixa("parede", Vector3(3.0 * lado, 5.35, FRENTE - 0.15), Vector3(0.3, 0.6, 0.3))
		m.caixa("barra", Vector3(3.0 * lado, 5.75, FRENTE - 0.15), Vector3(0.2, 0.3, 0.2), Basis(Vector3.UP, PI / 4))  # o coruchéu
		for z: float in [-1.9, 2.1]:
			m.caixa("escuro", Vector3(2.75 * lado, 3.05, z * -1.0), Vector3(0.05, 1.2, 0.8))
	m.parede("parede", Vector3(3, 0, -4), -X, Y, Vector2(6, 4.6))
	for i in 12:  # o oitão dos fundos
		var a := -3.0 + 0.5 * i
		m.quadro(st, Vector3(a, 4.55, -4), Vector3(a + 0.5, 4.55, -4), Vector3(a + 0.5, 6.5 - 0.62 * absf(a + 0.5), -4), Vector3(a, 6.5 - 0.62 * absf(a), -4), -Z)
	m.caixa("barra", Vector3(0, 4.95, FRENTE + 0.03), Vector3(6.5, 0.16, 0.2))  # a cimalha
	for lado: float in [-1.0, 1.0]:
		m.caixa("barra", Vector3(1.95 * lado, 0.28, FRENTE + 0.005), Vector3(2.35, 0.56, 0.05))
		m.caixa("pedra", Vector3(0.82 * lado, 1.35, FRENTE), Vector3(0.18, 2.7, 0.16))  # a porta tem moldura de pedra
		m.folha(Vector3(0.375 * lado, 1.35, FRENTE - 0.16), Vector2(0.74, 2.68), 4)
		m.caixa("madeira", Vector3(1.75 * lado, 3.8, FRENTE - 0.14), Vector3(0.66, 0.96, 0.04))  # as janelas do coro
		for n in 2:
			m.caixa("parede", Vector3(1.75 * lado, 3.8, FRENTE - 0.1), Vector3(0.05, 0.96, 0.03) if n == 0 else Vector3(0.66, 0.05, 0.03))
	m.caixa("pedra", Vector3(0, 2.8, FRENTE), Vector3(2.0, 0.22, 0.2))
	var giros := 20
	for i in giros:  # o óculo: um anel de pedra em volta do vidro azul
		var angulo := TAU * i / giros
		m.caixa("pedra", Vector3(cos(angulo) * 0.44, 3.75 + sin(angulo) * 0.44, FRENTE + 0.01), Vector3(0.12, 0.15, 0.1), Basis(Vector3.BACK, angulo))
		m.quadro(m.tecido("madeira"), Vector3(0, 3.75, FRENTE + 0.02), Vector3(0, 3.75, FRENTE + 0.02), Vector3(cos(angulo) * 0.4, 3.75 + sin(angulo) * 0.4, FRENTE + 0.02),
			Vector3(cos(angulo + TAU / giros) * 0.4, 3.75 + sin(angulo + TAU / giros) * 0.4, FRENTE + 0.02), Z)
	m.telhado(3.95, 3.35, 4.45, 6.55, Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0, 0, -0.25)))
	for i in 3:  # os degraus
		m.caixa("pedra", Vector3(0, 0.05 + 0.05 * i, FRENTE + 0.75 - 0.28 * i), Vector3(3.2 - 0.3 * i, 0.1, 0.5))
	m.caixa("madeira_crua", Vector3(0, 7.72, FRENTE - 0.2), Vector3(0.1, 1.2, 0.1))
	m.caixa("madeira_crua", Vector3(0, 7.95, FRENTE - 0.2), Vector3(0.66, 0.1, 0.1))
	return m.prontas()


static func arco_do_sino(m: Molde, a: float, b: float, frente: float) -> void:
	var st := m.tecido("parede")
	var arco := func(x: float) -> float: return 5.95 + sqrt(maxf(0.16 - x * x, 0.0))
	for z: float in [frente, frente - 0.45]:
		var para := Vector3(0, 0, 1.0 if z == frente else -1.0)
		m.quadro(st, Vector3(a, arco.call(a), z), Vector3(b, arco.call(b), z), Vector3(b, 7.1, z), Vector3(a, 7.1, z), para)
		m.quadro(st, Vector3(a, 5.0, z), Vector3(b, 5.0, z), Vector3(b, 5.3, z), Vector3(a, 5.3, z), para)
	m.quadro(st, Vector3(a, arco.call(a), frente), Vector3(b, arco.call(b), frente), Vector3(b, arco.call(b), frente - 0.45), Vector3(a, arco.call(a), frente - 0.45), Vector3.DOWN)
	m.quadro(st, Vector3(a, 5.3, frente), Vector3(b, 5.3, frente), Vector3(b, 5.3, frente - 0.45), Vector3(a, 5.3, frente - 0.45), Vector3.UP)
	if absf(a + 0.05) < 0.01:  # o sino, uma vez só: uma curva girada em volta do eixo
		var ferro := m.tecido("ferro")
		ferro.set_smooth_group(901)
		var raios := [0.05, 0.13, 0.15, 0.17, 0.24]
		for n in 4:
			for k in 12:
				var canto := func(anel: int, qual: int) -> Vector3: return Vector3(cos(TAU * qual / 12) * raios[anel], 6.12 - 0.11 * anel, frente - 0.22 + sin(TAU * qual / 12) * raios[anel])
				m.quadro(ferro, canto.call(n, k), canto.call(n, k + 1), canto.call(n + 1, k + 1), canto.call(n + 1, k), Vector3(cos(TAU * k / 12), 0.3, sin(TAU * k / 12)))
		m.caixa("madeira_crua", Vector3(0, 6.2, frente - 0.22), Vector3(0.8, 0.08, 0.08))


# --- Poço ---------------------------------------------------------------------

static func poco_de_pedra() -> Dictionary:
	if moldes.has("poco"):
		return moldes.poco
	var m := Molde.new(15)
	for fila in 4:
		for i in 15:
			var angulo := TAU * (i + 0.5 * (fila % 2)) / 15 + m.dado.randf_range(-0.03, 0.03)
			m.caixa("pedra", Vector3(cos(angulo), 0, sin(angulo)) * 0.82 + Vector3.UP * (0.11 + 0.215 * fila), Vector3(0.24 + m.dado.randf_range(-0.03, 0.05), 0.2, 0.345),
				Basis.from_euler(Vector3(m.dado.randf_range(-0.05, 0.05), -angulo, m.dado.randf_range(-0.05, 0.05))))
	for lado: float in [-1.0, 1.0]:  # duas forquilhas seguram a trave
		m.caixa("madeira_crua", Vector3(0.84 * lado, 0.95, 0), Vector3(0.13, 1.9, 0.13), Basis(Vector3.BACK, 0.03 * lado))
	m.caixa("madeira_crua", Vector3(0, 1.86, 0), Vector3(2.1, 0.12, 0.12), Basis(Vector3.RIGHT, 0.6))
	m.caixa("madeira_crua", Vector3(1.1, 1.72, 0.0), Vector3(0.05, 0.4, 0.06))
	Plantas.tubo(m.tecido("corda"), [Vector3(0.1, 1.84, 0.07), Vector3(0.1, 1.4, 0.09), Vector3(0.1, 1.12, 0.08)], [0.012, 0.012, 0.012], Color("b09a6c"))
	for i in 9:  # o balde de tábua
		var angulo := TAU * i / 9
		m.caixa("madeira_crua", Vector3(0.1 + cos(angulo) * 0.13, 0.98, 0.08 + sin(angulo) * 0.13), Vector3(0.02, 0.27, 0.1), Basis(Vector3.UP, -angulo))
	moldes.poco = m.prontas()
	return moldes.poco
