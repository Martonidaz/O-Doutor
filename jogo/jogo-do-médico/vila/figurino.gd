extends RefCounted
# Põe no boneco do Bento as peças do baú. São formas simples, presas ao tronco, ao pescoço ou ao braço:
# quando o corpo se mexe, elas vão junto.

const Materiais = preload("res://vila/materiais.gd")
const Aparencia = preload("res://vila/aparencia.gd")

const ROUPAS := {  # a cor de cima e a da calça
	"anselmo": [Color(0.204, 0.227, 0.275), Color(0.290, 0.251, 0.220)],
	"camisa": [Color("8a7050"), Color("4a4038")],
	"linho": [Color("ddd0b2"), Color("c9ba98")],
	"guarda_po": [Color("e8e2d4"), Color("4a4038")],
	"gibao": [Color("8a5730"), Color("6b4326")],
	"gibao_de_veado": [Color("a8743f"), Color("7a5230")],
	"casaca": [Color("1c1b20"), Color("2a282c")],
	"xadrez": [Color("b5382c"), Color("4f5f78")],
	"colete": [Color("ece4d2"), Color("3f3a38")],
	"poncho": [Color("8a7050"), Color("4a4038")],
	"fraque": [Color("18171b"), Color("5a5a62")],
	"vestido": [Color("7d3b46"), Color("4a4038")],
	"pijama": [Color("dfe3e0"), Color("dfe3e0")],
}
const PRETO := Color("1d1a1a")
const PELO := Color("1b1411")
const BRANCO := Color("efe9dc")
# O boneco é um só. Para ser ela, ele fica mais baixo e mais estreito de ombros, e a cabeça desfaz o aperto do tronco.
const TAMANHO_DELA := 0.95
const ALTURA_DO_BONECO := 1.79  # metros, na escala 1
const TRONCO_DELA := Vector3(0.88, 1.0, 0.92)


static func arrumar(boneco: Node3D, aparencia: Dictionary) -> void:
	for velha: Node in boneco.get_meta("figurino", []):
		velha.free()
	boneco.set_meta("figurino", [])
	var corpo: Dictionary = aparencia.get("corpo", {})
	dar_corpo(boneco, aparencia.get("ela", false), corpo)
	boneco.usa_saia = aparencia.roupa == "vestido"
	boneco.cor_roupa = ROUPAS[aparencia.roupa][0]
	boneco.cor_calca = ROUPAS[aparencia.roupa][1]
	por_barriga(boneco, corpo)
	boneco.usa_chapeu = aparencia.chapeu != "sem_chapeu"
	for parte: String in ["%Aba", "%Copa"]:
		boneco.get_node(parte).visible = aparencia.chapeu == "preto"
	vestir_roupa(boneco, aparencia.roupa)
	vestir_chapeu(boneco, aparencia.chapeu)
	crescer_barba(boneco, aparencia.barba)
	if aparencia.get("barba_por_fazer", false):
		# A sombra da barba: a pele do queixo misturada com a cor do pelo.
		por(boneco, "%Pescoco", bola(0.12), Materiais.pano(boneco.cor_pele.lerp(cor_do_pelo(boneco), 0.45)), Vector3(0, 0.062, 0.027), Vector3.ZERO, Vector3(1.03, 0.79, 1.0))
	if aparencia.get("cabelo_grande", false):
		por(boneco, "%Pescoco", bola(0.15), Materiais.pano(cor_do_pelo(boneco)), Vector3(0, 0.1, -0.055), Vector3.ZERO, Vector3(1.12, 0.95, 0.8))
	vestir_pescoco(boneco, aparencia.pescoco, aparencia.get("letra", "B"))
	vestir_lembranca(boneco, aparencia.lembranca)
	pentear(boneco, aparencia.cabelo)


# "corpo" é o de quem o jogador criou, como em regras/criacao.gd. Vazio é o de Bento ou o de Teresa.
static func dar_corpo(boneco: Node3D, ela: bool, corpo := {}) -> void:
	var tronco := TRONCO_DELA if ela else Vector3.ONE
	var altura: float = TAMANHO_DELA if ela else 1.0
	var peso: float = corpo.get("peso", 0.0)
	if corpo:
		altura = corpo.altura / ALTURA_DO_BONECO
		tronco *= Vector3(1.0 + 0.16 * peso, 1.0, 1.0 + 0.2 * peso)
		boneco.cor_pele = Color(Aparencia.PELES[corpo.pele])
		boneco.set_meta("pelo", Color(corpo.cabelo))
	elif boneco.has_meta("pelo"):
		boneco.remove_meta("pelo")
	boneco.scale = Vector3.ONE * altura
	boneco.get_node("%Tronco").scale = tronco
	# A cabeça desfaz a largura do tronco, e a largura do rosto entra aqui: cabelo e chapéu vão junto.
	boneco.get_node("%Pescoco").scale = Vector3.ONE / tronco * (0.96 if ela else 1.0) * Vector3(corpo.get("rosto", 1.0), 1, 1)
	boneco.get_node("%Nariz").scale = Vector3(corpo.get("nariz", 1.0), 1, lerpf(1.0, corpo.get("nariz", 1.0), 0.4))
	for lado: String in ["E", "D"]:
		boneco.peca("Sobrancelha" + lado).scale = Vector3(0.9, 0.55, 1.0) if ela else Vector3.ONE
		tingir(boneco.peca("Sobrancelha" + lado), corpo.get("cabelo", ""))
		tingir(boneco.peca("Olho" + lado), corpo.get("olhos", ""))
		boneco.get_node("%Calca" + lado).scale = Vector3(1.0 + 0.22 * peso, 1.0, 1.0 + 0.22 * peso)
	var boca: MeshInstance3D = boneco.peca(&"Boca")
	if not boneco.has_meta("boca"):
		boneco.set_meta("boca", boca.material_override)
	boca.material_override = Materiais.pele(Color("a8504a")) if ela else boneco.get_meta("boca")
	if corpo:  # o lábio acompanha a pele: o rosado de sempre some numa pele escura
		boca.material_override = Materiais.pele(boneco.cor_pele.lerp(Color("8a3a36"), 0.55 if ela else 0.4))


# Troca a cor de uma peça do rosto e guarda a que ela tinha. Sem cor, a antiga volta.
static func tingir(peca: MeshInstance3D, cor: String) -> void:
	if not peca.has_meta("de_sempre"):
		peca.set_meta("de_sempre", peca.material_override)
	peca.material_override = Materiais.pano(Color(cor)) if cor else peca.get_meta("de_sempre")


# Quem pesa mais tem a barriga para fora do cinto. É da cor do pano, e some dentro do vestido e do poncho.
static func por_barriga(boneco: Node3D, corpo: Dictionary) -> void:
	var peso: float = corpo.get("peso", 0.0)
	if peso > 0:
		por(boneco, "%Tronco", bola(0.2), Materiais.pano(boneco.cor_roupa), Vector3(0, 0.17, 0.01 + 0.04 * peso), Vector3.ZERO, Vector3(1.1 + 0.05 * peso, 1.25, 0.86 + 0.12 * peso))


static func cor_do_pelo(boneco: Node3D) -> Color:
	return boneco.get_meta("pelo", PELO)


# Uma peça nova, guardada na lista para sair na próxima troca. "onde" é um nó do boneco, como "%Tronco".
static func por(boneco: Node3D, onde: String, forma: Mesh, material: Material, lugar: Vector3,
		graus := Vector3.ZERO, escala := Vector3.ONE) -> void:
	var peca := MeshInstance3D.new()
	peca.mesh = forma
	peca.material_override = material
	peca.position = lugar
	peca.rotation_degrees = graus
	peca.scale = escala
	# Miúda demais para fazer sombra: a do corpo já cobre.
	if forma.get_aabb().size.length() < 0.4:
		peca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	boneco.get_node(onde).add_child(peca)
	boneco.get_meta("figurino").append(peca)


static func vestir_roupa(boneco: Node3D, qual: String) -> void:
	var pano := Materiais.pano(ROUPAS[qual][0])
	var branco := Materiais.pano(BRANCO)
	match qual:
		"vestido":
			# Gola branca, botões até a cintura e uma faixa de pano.
			por(boneco, "%Tronco", anel(0.075, 0.12), branco, Vector3(0, 0.585, 0.005), Vector3(6, 0, 0), Vector3(1.15, 1.0, 1.1))
			for i in 4:
				por(boneco, "%Tronco", bola(0.012), branco, Vector3(0, 0.5 - 0.09 * i, 0.145 + 0.007 * i))
			por(boneco, "%Tronco", tubo(0.212, 0.216, 0.07), Materiais.pano(Color("4c2229")), Vector3(0, 0.03, 0), Vector3.ZERO, Vector3(1.16, 1, 0.83))
		"camisa":
			por(boneco, "%Tronco", caixa(0.012, 0.3, 0.01), Materiais.pano(Color("5f4b34")), Vector3(0, 0.42, 0.15), Vector3(-3, 0, 0))
		"linho":
			por(boneco, "%Tronco", caixa(0.1, 0.26, 0.012), branco, Vector3(0, 0.45, 0.143), Vector3(-3, 0, 0))
			for lado: float in [-1.0, 1.0]:
				por(boneco, "%Tronco", caixa(0.055, 0.28, 0.014), Materiais.pano(Color("c4b48e")), Vector3(0.052 * lado, 0.45, 0.15), Vector3(-3, 0, -13 * lado))
				por(boneco, "%Tronco", bola(0.012), Materiais.madeira(Color("6d4a2e")), Vector3(0, 0.17 + 0.05 * lado, 0.162))
			gravata(boneco, Color("7a2a26"))
		"guarda_po":
			por(boneco, "%Tronco", tubo(0.207, 0.28, 0.5), pano, Vector3(0, -0.24, 0), Vector3.ZERO, Vector3(1.16, 1, 0.88))
			for i in 4:
				por(boneco, "%Tronco", bola(0.012), Materiais.madeira(Color("8a7a60")), Vector3(0, 0.46 - 0.13 * i, 0.148 + 0.007 * i))
			por(boneco, "%Tronco", caixa(0.1, 0.09, 0.012), Materiais.pano(Color("d3cbb8")), Vector3(0.11, 0.38, 0.13), Vector3(-3, 38, 0))
		"gibao", "gibao_de_veado":
			var linha := Materiais.pano(Color("d9b98a"))
			por(boneco, "%Tronco", tubo(0.213, 0.235, 0.14), pano, Vector3(0, -0.07, 0), Vector3.ZERO, Vector3(1.16, 1, 0.84))
			por(boneco, "%Tronco", caixa(0.014, 0.5, 0.01), Materiais.pano(Color("4a2c18")), Vector3(0, 0.29, 0.154), Vector3(-3, 0, 0))
			for i in 4:
				por(boneco, "%Tronco", caixa(0.1, 0.012, 0.012), linha, Vector3(0, 0.46 - 0.1 * i, 0.149 + 0.005 * i))
			for lado: float in [-1.0, 1.0]:
				por(boneco, "%Tronco", caixa(0.012, 0.42, 0.01), linha, Vector3(0.1 * lado, 0.3, 0.136), Vector3(-3, 32 * lado, 0))
		"pijama":
			# Listras de alto a baixo e botões grandes.
			var listra := Materiais.pano(Color("6f8fae"))
			for i in 5:
				por(boneco, "%Tronco", caixa(0.014, 0.42, 0.01), listra, Vector3(-0.12 + 0.06 * i, 0.32, 0.15 - 0.012 * absi(i - 2)), Vector3(-3, 0, 0))
			for i in 3:
				por(boneco, "%Tronco", bola(0.015), Materiais.madeira(Color("8a5a30")), Vector3(0.025, 0.45 - 0.13 * i, 0.158 + 0.004 * i))
		"casaca":
			por(boneco, "%Tronco", caixa(0.15, 0.34, 0.012), Materiais.pano(Color("6b2330")), Vector3(0, 0.27, 0.153), Vector3(-3, 0, 0))
			por(boneco, "%Tronco", caixa(0.1, 0.16, 0.012), branco, Vector3(0, 0.51, 0.141), Vector3(-3, 0, 0))
			for lado: float in [-1.0, 1.0]:
				por(boneco, "%Tronco", caixa(0.06, 0.3, 0.014), pano, Vector3(0.066 * lado, 0.44, 0.147), Vector3(-3, 0, -12 * lado))
				por(boneco, "%Tronco", caixa(0.15, 0.5, 0.02), pano, Vector3(0.09 * lado, -0.2, -0.17), Vector3(5, 0, 3 * lado))
			gravata(boneco, PRETO)
		"xadrez":
			# As riscas do xadrez, e um remendo de festa em cada cotovelo do pano.
			for i in 4:
				por(boneco, "%Tronco", caixa(0.29, 0.022, 0.012), Materiais.pano(Color("f0d9a0")), Vector3(0, 0.5 - 0.11 * i, 0.143 + 0.005 * i), Vector3(-3, 0, 0))
			for x: float in [-0.1, 0.0, 0.1]:
				por(boneco, "%Tronco", caixa(0.02, 0.4, 0.012), Materiais.pano(Color("2f3f58")), Vector3(x, 0.34, 0.152 - absf(x) * 0.12), Vector3(-3, 0, 0))
			por(boneco, "%Tronco", caixa(0.075, 0.075, 0.012), Materiais.pano(Color("e3b23c")), Vector3(-0.075, 0.24, 0.158), Vector3(-3, 0, 12))

		"colete":
			var listra := Materiais.pano(Color("c9a24a"))
			por(boneco, "%Tronco", tubo(0.2, 0.216, 0.46), Materiais.pano(Color("3f4f70")), Vector3(0, 0.27, 0), Vector3.ZERO, Vector3(1.17, 1, 0.83))
			por(boneco, "%Tronco", caixa(0.09, 0.2, 0.012), branco, Vector3(0, 0.46, 0.158), Vector3(-3, 0, 0))
			for x: float in [-0.13, -0.08, 0.08, 0.13]:
				por(boneco, "%Tronco", caixa(0.01, 0.42, 0.01), listra, Vector3(x, 0.27, 0.181 - absf(x) * 0.28), Vector3(-3, 0, 0))
			for i in 3:
				por(boneco, "%Tronco", bola(0.012), metal(Color("d9b04a")), Vector3(0, 0.33 - 0.09 * i, 0.182))
		"poncho":
			# Um cone de lã aberto em cima, com três faixas. Os braços ficam embaixo dele.
			var la := Materiais.pano(Color("9a3a2a"))
			por(boneco, "%Tronco", tubo(0.13, 0.42, 0.52), la, Vector3(0, 0.36, 0), Vector3.ZERO, Vector3(1.12, 1, 0.86))
			for i in 3:
				var y := 0.2 + 0.11 * i
				var raio := 0.42 - (y - 0.1) / 0.52 * 0.29
				por(boneco, "%Tronco", tubo(raio, raio + 0.022, 0.04), Materiais.pano(Color(["e3b23c", "ece4d2", "2f5a5a"][i])), Vector3(0, y, 0), Vector3.ZERO, Vector3(1.13, 1, 0.87))
		"fraque":
			por(boneco, "%Tronco", caixa(0.13, 0.36, 0.012), branco, Vector3(0, 0.36, 0.152), Vector3(-3, 0, 0))
			for lado: float in [-1.0, 1.0]:
				por(boneco, "%Tronco", caixa(0.055, 0.36, 0.014), Materiais.pano(Color("35333c")), Vector3(0.075 * lado, 0.4, 0.152), Vector3(-3, 0, -9 * lado))
				por(boneco, "%Tronco", caixa(0.13, 0.66, 0.02), pano, Vector3(0.09 * lado, -0.28, -0.18), Vector3(6, 0, 4 * lado))
			for i in 3:
				por(boneco, "%Tronco", bola(0.01), Materiais.pano(PRETO), Vector3(0, 0.44 - 0.08 * i, 0.162))
			gravata(boneco, BRANCO)


static func gravata(boneco: Node3D, cor: Color) -> void:
	for lado: float in [-1.0, 1.0]:
		por(boneco, "%Tronco", caixa(0.045, 0.035, 0.018), Materiais.pano(cor), Vector3(0.024 * lado, 0.575, 0.142), Vector3(0, 0, 14 * lado))


static func vestir_chapeu(boneco: Node3D, qual: String) -> void:
	match qual:
		"cartola":
			cartola(boneco)
		"panama":
			var claro := Materiais.pano(Color("ece0be"))
			por(boneco, "%Chapeu", tubo(0.29, 0.3, 0.02), claro, Vector3.ZERO)
			por(boneco, "%Chapeu", tubo(0.15, 0.187, 0.15), claro, Vector3(0, 0.08, 0))
			por(boneco, "%Chapeu", tubo(0.183, 0.19, 0.045), Materiais.pano(PRETO), Vector3(0, 0.032, 0))
		"boina":
			var feltro := Materiais.pano(Color("4a4a44"))
			por(boneco, "%Chapeu", tubo(0.19, 0.187, 0.05), feltro, Vector3(0, 0.01, 0))
			por(boneco, "%Chapeu", bola(0.23), feltro, Vector3(0.03, 0.06, -0.01), Vector3(6, 0, -8), Vector3(1, 0.32, 1))
			por(boneco, "%Chapeu", caixa(0.2, 0.014, 0.1), feltro, Vector3(0, 0.0, 0.21), Vector3(12, 0, 0))
		"coco":
			var feltro := Materiais.pano(Color("5a4632"))
			# A aba tem uma mordida: nesse pedaço do círculo o raio é menor.
			var volta := PackedVector2Array()
			for i in 40:
				var mordida := i in range(29, 36)
				volta.append(Vector2.from_angle(TAU * i / 40.0) * (0.17 + 0.02 * (i % 2) if mordida else 0.265))
			por(boneco, "%Chapeu", leque(volta), dos_dois_lados(Color("5a4632")), Vector3(0, 0.012, 0), Vector3(-78, 0, 0))  # caída na testa, para a mordida aparecer
			por(boneco, "%Chapeu", cupula(0.185, 0.18), feltro, Vector3.ZERO)
			por(boneco, "%Chapeu", tubo(0.187, 0.189, 0.035), Materiais.pano(PRETO), Vector3(0, 0.025, 0))
		"touca":
			# A touca de dormir cai para o lado, com um pompom na ponta.
			var pano := Materiais.pano(Color("dfe3e0"))
			por(boneco, "%Chapeu", tubo(0.188, 0.192, 0.05), Materiais.pano(Color("6f8fae")), Vector3(0, 0.0, 0))
			por(boneco, "%Chapeu", cupula(0.186, 0.17), pano, Vector3.ZERO)
			por(boneco, "%Chapeu", tubo(0.02, 0.11, 0.26), pano, Vector3(0.14, 0.13, 0), Vector3(0, 0, -100))
			por(boneco, "%Chapeu", bola(0.045), Materiais.pano(Color("b5382c")), Vector3(0.29, 0.1, 0))
		"palha":
			var palha := Materiais.pano(Color("d8b768"))
			por(boneco, "%Chapeu", tubo(0.34, 0.4, 0.035), palha, Vector3(0, -0.005, 0))
			por(boneco, "%Chapeu", tubo(0.13, 0.182, 0.16), palha, Vector3(0, 0.085, 0))
			por(boneco, "%Chapeu", tubo(0.176, 0.188, 0.035), Materiais.pano(Color("8f3b2a")), Vector3(0, 0.03, 0))
		"couro", "cascavel":
			var couro := Materiais.pano(Color("7d4c28" if qual == "couro" else "9a6a3a"))
			var linha := Materiais.pano(Color("d9b98a"))
			por(boneco, "%Chapeu", tubo(0.27, 0.3, 0.03), couro, Vector3.ZERO)
			por(boneco, "%Chapeu", cupula(0.186, 0.15), couro, Vector3.ZERO)
			por(boneco, "%Chapeu", tubo(0.187, 0.19, 0.012), linha, Vector3(0, 0.025, 0))
			# O barbicacho: o cordão que passa debaixo do queixo.
			for lado: float in [-1.0, 1.0]:
				por(boneco, "%Pescoco", caixa(0.01, 0.29, 0.01), linha, Vector3(0.115 * lado, 0.13, 0.115), Vector3(0, 0, -19 * lado))
			if qual == "cascavel":  # a fita é o couro da cobra, com os losangos dela
				por(boneco, "%Chapeu", tubo(0.19, 0.193, 0.04), Materiais.pano(Color("7a6238")), Vector3(0, 0.035, 0))
				for i in 12:
					var giro := TAU * i / 12.0
					por(boneco, "%Chapeu", caixa(0.026, 0.026, 0.008), Materiais.pano(Color("2e2618")), Vector3(sin(giro) * 0.192, 0.035, cos(giro) * 0.192), Vector3(0, rad_to_deg(giro), 45))


static func cartola(boneco: Node3D) -> void:
	var seda := Materiais.pano(Color("18161a"))
	por(boneco, "%Chapeu", tubo(0.27, 0.28, 0.02), seda, Vector3.ZERO)
	por(boneco, "%Chapeu", tubo(0.196, 0.178, 0.3), seda, Vector3(0, 0.15, 0))
	por(boneco, "%Chapeu", tubo(0.182, 0.182, 0.045), Materiais.pano(Color("7a2a26")), Vector3(0, 0.035, 0))


static func crescer_barba(boneco: Node3D, qual: String) -> void:
	if qual == "limpo":
		return
	var pelo := Materiais.pano(cor_do_pelo(boneco))
	for lado: float in [-1.0, 1.0]:
		por(boneco, "%Pescoco", capsula(0.015, 0.085), pelo, Vector3(0.032 * lado, 0.108, 0.168), Vector3(0, 14 * lado, 90 - 16 * lado))
	if qual == "cavanhaque":
		por(boneco, "%Pescoco", bola(0.05), pelo, Vector3(0, 0.022, 0.122), Vector3.ZERO, Vector3(0.9, 1.1, 0.8))
	elif qual in ["cheia", "comprida"]:
		por(boneco, "%Pescoco", bola(0.15), pelo, Vector3(0, 0.055, 0.022), Vector3.ZERO, Vector3(1.12, 0.72, 1.0))
	if qual == "comprida":
		# A ponta embranquece primeiro.
		por(boneco, "%Pescoco", bola(0.1), Materiais.pano(Color("6e665f")), Vector3(0, -0.055, 0.095), Vector3(-12, 0, 0), Vector3(1.05, 1.5, 0.75))


static func vestir_pescoco(boneco: Node3D, qual: String, inicial: String) -> void:
	match qual:
		"gravata":
			gravata(boneco, Color("2f6f5a"))
			por(boneco, "%Tronco", caixa(0.05, 0.24, 0.014), Materiais.pano(Color("2f6f5a")), Vector3(0, 0.44, 0.158), Vector3(-3, 0, 0))
		"chita":
			var chita := Materiais.pano(Color("d0486a"))
			por(boneco, "%Tronco", anel(0.065, 0.112), chita, Vector3(0, 0.6, 0.005), Vector3(6, 0, 0), Vector3(1.15, 1.4, 1.15))
			var bico := PrismMesh.new()
			bico.size = Vector3(0.22, 0.18, 0.02)
			por(boneco, "%Tronco", bico, chita, Vector3(0, 0.485, 0.157), Vector3(3, 0, 180))
			for flor: Vector2 in [Vector2(-0.05, 0.53), Vector2(0.045, 0.52), Vector2(0, 0.455)]:
				por(boneco, "%Tronco", bola(0.016), Materiais.pano(Color("f0d060")), Vector3(flor.x, flor.y, 0.168), Vector3.ZERO, Vector3(1, 1, 0.4))
		"rabiola":
			var vermelho := Materiais.pano(Color("b5382c"))
			por(boneco, "%Tronco", anel(0.07, 0.115), vermelho, Vector3(0, 0.6, 0.005), Vector3(6, 0, 0), Vector3(1.15, 1.5, 1.15))
			# Os lacinhos da rabiola, um de cada cor.
			for i in 3:
				var cor: Color = [Color("e0a92e"), Color("2f6f8a"), Color("b5382c")][i]
				for lado: float in [-1.0, 1.0]:
					por(boneco, "%Tronco", caixa(0.055, 0.032, 0.01), Materiais.pano(cor), Vector3(0.05 + 0.028 * lado, 0.47 - 0.1 * i, 0.158 + 0.005 * i), Vector3(0, 0, 24 * lado))
			por(boneco, "%Tronco", caixa(0.014, 0.33, 0.01), vermelho, Vector3(0.05, 0.42, 0.155), Vector3(-3, 0, 0))
		"lenco":
			var pano := Materiais.pano(BRANCO)
			por(boneco, "%Tronco", anel(0.065, 0.11), pano, Vector3(0, 0.6, 0.005), Vector3(6, 0, 0), Vector3(1.15, 1.4, 1.15))
			var ponta := PrismMesh.new()
			ponta.size = Vector3(0.2, 0.17, 0.02)
			por(boneco, "%Tronco", ponta, pano, Vector3(0, 0.49, 0.155), Vector3(3, 0, 180))
			var letra := TextMesh.new()
			letra.text = inicial
			letra.font_size = 9
			letra.depth = 0.004
			por(boneco, "%Tronco", letra, Materiais.pano(Color("a02c28")), Vector3(0, 0.515, 0.168), Vector3(-3, 0, 9))
		"saquinho":
			cordao(boneco, Color("6d5a40"))
			por(boneco, "%Tronco", bola(0.034), Materiais.pano(Color("b8a27a")), Vector3(0, 0.31, 0.172), Vector3.ZERO, Vector3(1, 1.2, 0.6))
			por(boneco, "%Tronco", tubo(0.02, 0.012, 0.025), Materiais.pano(Color("b8a27a")), Vector3(0, 0.355, 0.168))
		"dente":
			cordao(boneco, Color("4a3220"))
			var presa := CylinderMesh.new()  # a ponta para baixo
			presa.top_radius = 0.014
			presa.bottom_radius = 0.0
			presa.height = 0.07
			presa.radial_segments = 8
			por(boneco, "%Tronco", presa, Materiais.pano(Color("efe6cf")), Vector3(0, 0.315, 0.17), Vector3(6, 0, 8))
		"rosario":
			cordao(boneco, Color("3a2016"), true)
			for tamanho: Vector2 in [Vector2(0.012, 0.075), Vector2(0.045, 0.012)]:
				por(boneco, "%Tronco", caixa(tamanho.x, tamanho.y, 0.012), Materiais.madeira(Color("8a5a30")), Vector3(0, 0.3 + (0.012 if tamanho.x > 0.02 else 0.0), 0.172))


# Um V do pescoço até o meio do peito: um fio ou, no rosário, dez contas.
static func cordao(boneco: Node3D, cor: Color, contas := false) -> void:
	for lado: float in [-1.0, 1.0]:
		if not contas:
			por(boneco, "%Tronco", caixa(0.008, 0.25, 0.008), Materiais.pano(cor), Vector3(0.04 * lado, 0.47, 0.156), Vector3(-3, 0, -18 * lado))
			continue
		for i in 5:
			por(boneco, "%Tronco", bola(0.012), Materiais.madeira(cor), Vector3(0.016 * (i + 0.5) * lado, 0.36 + 0.048 * i, 0.163 - 0.003 * i))


static func vestir_lembranca(boneco: Node3D, qual: String) -> void:
	match qual:
		"estrela":
			var pontas := PackedVector2Array()
			for i in 10:  # cinco pontas para fora e cinco para dentro
				pontas.append(Vector2.from_angle(PI / 2 + TAU * i / 10.0) * (0.045 if i % 2 == 0 else 0.019))
			por(boneco, "%Tronco", leque(pontas), metal(Color("c3c7cc")), Vector3(0.115, 0.42, 0.137), Vector3(-3, 30, 0))
		"corrente":
			# Pendurada por dois pontos, a corrente faz uma curva: o meio desce mais que as pontas.
			for i in 9:
				var t := i / 4.0 - 1.0  # de -1 a 1
				por(boneco, "%Tronco", bola(0.0095), metal(Color("e0b040")), Vector3(0.065 + 0.062 * t, 0.2 + 0.05 * t * t, 0.166 - 0.02 * maxf(t, 0.0)))
		"flor":
			for i in 6:
				var volta := Vector2.from_angle(TAU * i / 6.0) * 0.024
				por(boneco, "%Tronco", bola(0.017), Materiais.pano(Color("f4ecf4")), Vector3(0.12 + volta.x, 0.46 + volta.y, 0.14), Vector3.ZERO, Vector3(1, 1, 0.5))
			por(boneco, "%Tronco", bola(0.014), Materiais.pano(Color("e3b23c")), Vector3(0.12, 0.46, 0.152))
			por(boneco, "%Tronco", caixa(0.008, 0.07, 0.008), Materiais.pano(Color("4f7a45")), Vector3(0.118, 0.41, 0.146))
		"monoculo":
			var ouro := metal(Color("d8b450"))
			por(boneco, "%Pescoco", anel(0.036, 0.044), ouro, Vector3(0.063, 0.188, 0.185), Vector3(90, 0, 0))
			por(boneco, "%Pescoco", caixa(0.005, 0.26, 0.005), ouro, Vector3(0.1, 0.05, 0.165), Vector3(8, 0, -8))
		"luto":
			por(boneco, "%BracoE", tubo(0.073, 0.073, 0.065), Materiais.pano(Color("0c0b0d")), Vector3(0, -0.13, 0))
		"oculos":
			var aro := metal(Color("b8924a"))
			for lado: float in [-1.0, 1.0]:
				por(boneco, "%Pescoco", anel(0.036, 0.042), aro, Vector3(0.063 * lado, 0.188, 0.185), Vector3(90, 0, 0))
				por(boneco, "%Pescoco", caixa(0.006, 0.006, 0.185), aro, Vector3(0.138 * lado, 0.192, 0.098), Vector3(0, -20 * lado, 0))
			por(boneco, "%Pescoco", caixa(0.05, 0.006, 0.006), aro, Vector3(0, 0.196, 0.187))


# O cabelo de baixo do boneco continua lá. Aqui ele some, muda de cor ou ganha volume.
static func pentear(boneco: Node3D, qual: String) -> void:
	var base: MeshInstance3D = boneco.get_node("%Cabelo")
	if not boneco.has_meta("cabelo"):
		boneco.set_meta("cabelo", base.material_override)
	base.material_override = Materiais.pano(cor_do_pelo(boneco)) if boneco.has_meta("pelo") else boneco.get_meta("cabelo")
	base.scale = Vector3.ONE
	var pelo := Materiais.pano(cor_do_pelo(boneco))
	match qual:
		"raspado":
			base.scale = Vector3.ONE * 0.94
			base.material_override = Materiais.pele(boneco.cor_pele.darkened(0.25))
		"cheio":
			for i in 11:
				# Uma volta de cachos atrás e dos lados: na frente fica a testa.
				var angulo := deg_to_rad(-20.0 - 14.0 * i)
				por(boneco, "%Pescoco", bola(0.085), pelo, Vector3(cos(angulo) * 0.185, 0.17 + 0.03 * (i % 2), sin(angulo) * 0.17 - 0.02))
			if not boneco.usa_chapeu:
				por(boneco, "%Pescoco", bola(0.22), pelo, Vector3(0, 0.3, -0.05), Vector3.ZERO, Vector3(1.05, 0.72, 0.95))
		"trancas":
			for i in 7:
				var x := -0.12 + 0.04 * i
				var z := -0.2 + absf(x) * 0.5
				for n in 6:
					por(boneco, "%Pescoco", bola(0.021), pelo, Vector3(x, 0.17 - 0.034 * n, z - 0.006 * n))
				if not boneco.usa_chapeu:
					# Rente ao couro: as contas seguem a curva da cabeça, da testa até a nuca.
					for n in 9:
						var volta := deg_to_rad(38.0 + 15.0 * n)
						var raio := sqrt(0.187 * 0.187 - x * x)
						por(boneco, "%Pescoco", bola(0.02), pelo, Vector3(x, 0.21 + sin(volta) * raio, -0.035 + cos(volta) * raio))
				por(boneco, "%Pescoco", bola(0.012), metal(Color("d9b04a")), Vector3(x, -0.03, z - 0.04))
		"rabo":
			por(boneco, "%Pescoco", bola(0.05), Materiais.pano(Color("7d3b46")), Vector3(0, 0.15, -0.2), Vector3.ZERO, Vector3(1, 0.7, 1))
			por(boneco, "%Pescoco", capsula(0.05, 0.36), pelo, Vector3(0, 0.0, -0.235), Vector3(8, 0, 0))
		"coque":
			por(boneco, "%Pescoco", bola(0.09), pelo, Vector3(0, 0.15, -0.225), Vector3.ZERO, Vector3(1.1, 0.95, 0.8))
			por(boneco, "%Pescoco", caixa(0.24, 0.01, 0.01), Materiais.madeira(Color("8a5a30")), Vector3(0, 0.16, -0.25), Vector3(0, 0, 24))
		"comprido":
			por(boneco, "%Pescoco", bola(0.18), pelo, Vector3(0, 0.03, -0.09), Vector3.ZERO, Vector3(1.05, 1.55, 0.65))
			for lado: float in [-1.0, 1.0]:
				por(boneco, "%Pescoco", capsula(0.045, 0.34), pelo, Vector3(0.155 * lado, 0.07, -0.02), Vector3(4, 0, 4 * lado))
		"grisalho":
			base.material_override = Materiais.pano(Color("8d8680"))


# --- Formas ------------------------------------------------------------------

static func caixa(x: float, y: float, z: float) -> BoxMesh:
	var forma := BoxMesh.new()
	forma.size = Vector3(x, y, z)
	return forma


static func bola(raio: float) -> SphereMesh:
	var forma := SphereMesh.new()
	forma.radius = raio
	forma.height = raio * 2
	forma.radial_segments = 16 if raio > 0.03 else 8
	forma.rings = 8 if raio > 0.03 else 4
	return forma


static func cupula(raio: float, altura: float) -> SphereMesh:
	var forma := bola(raio)
	forma.is_hemisphere = true
	forma.height = altura
	return forma


static func tubo(em_cima: float, embaixo: float, altura: float) -> CylinderMesh:
	var forma := CylinderMesh.new()
	forma.top_radius = em_cima
	forma.bottom_radius = embaixo
	forma.height = altura
	forma.radial_segments = 20
	forma.rings = 1
	return forma


static func capsula(raio: float, altura: float) -> CapsuleMesh:
	var forma := CapsuleMesh.new()
	forma.radius = raio
	forma.height = altura
	forma.radial_segments = 8
	forma.rings = 3
	return forma


static func anel(dentro: float, fora: float) -> TorusMesh:
	var forma := TorusMesh.new()
	forma.inner_radius = dentro
	forma.outer_radius = fora
	forma.rings = 16
	forma.ring_segments = 6
	return forma


# Uma chapa fina de qualquer contorno: um triângulo do centro até cada par de pontos vizinhos.
static func leque(contorno: PackedVector2Array) -> ArrayMesh:
	var chapa := SurfaceTool.new()
	chapa.begin(Mesh.PRIMITIVE_TRIANGLES)
	chapa.set_normal(Vector3.BACK)
	for i in contorno.size():
		var a := contorno[i]
		var b := contorno[(i + 1) % contorno.size()]
		for ponto: Vector2 in [Vector2.ZERO, b, a]:
			chapa.add_vertex(Vector3(ponto.x, ponto.y, 0))
	return chapa.commit()


static func dos_dois_lados(cor: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = cor
	material.roughness = 0.9
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


static func metal(cor: Color) -> StandardMaterial3D:
	var material := dos_dois_lados(cor)
	material.metallic = 0.5
	material.roughness = 0.35
	return material
