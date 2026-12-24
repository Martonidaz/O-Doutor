extends RefCounted
# Põe no boneco do Bento as peças do baú. São formas simples, presas ao tronco, ao pescoço ou ao braço:
# quando o corpo se mexe, elas vão junto.

const Materiais = preload("res://vila/materiais.gd")

const ROUPAS := {  # a cor de cima e a da calça
	"anselmo": [Color(0.204, 0.227, 0.275), Color(0.290, 0.251, 0.220)],
	"camisa": [Color("8a7050"), Color("4a4038")],
	"linho": [Color("ddd0b2"), Color("c9ba98")],
	"guarda_po": [Color("e8e2d4"), Color("4a4038")],
	"gibao": [Color("8a5730"), Color("6b4326")],
	"casaca": [Color("1c1b20"), Color("2a282c")],
	"pijama": [Color("dfe3e0"), Color("dfe3e0")],
}
const PRETO := Color("1d1a1a")
const PELO := Color("1b1411")
const BRANCO := Color("efe9dc")


static func arrumar(boneco: Node3D, aparencia: Dictionary) -> void:
	for velha: Node in boneco.get_meta("figurino", []):
		velha.free()
	boneco.set_meta("figurino", [])
	boneco.cor_roupa = ROUPAS[aparencia.roupa][0]
	boneco.cor_calca = ROUPAS[aparencia.roupa][1]
	boneco.usa_chapeu = aparencia.chapeu != "sem_chapeu"
	for parte: String in ["%Aba", "%Copa"]:
		boneco.get_node(parte).visible = aparencia.chapeu == "preto"
	vestir_roupa(boneco, aparencia.roupa)
	vestir_chapeu(boneco, aparencia.chapeu)
	crescer_barba(boneco, aparencia.barba)
	if aparencia.get("barba_por_fazer", false):
		# A sombra da barba: a pele do queixo misturada com a cor do pelo.
		por(boneco, "%Pescoco", bola(0.12), Materiais.pano(boneco.cor_pele.lerp(PELO, 0.45)), Vector3(0, 0.062, 0.027), Vector3.ZERO, Vector3(1.03, 0.79, 1.0))
	if aparencia.get("cabelo_grande", false):
		por(boneco, "%Pescoco", bola(0.15), Materiais.pano(PELO), Vector3(0, 0.1, -0.055), Vector3.ZERO, Vector3(1.12, 0.95, 0.8))
	vestir_pescoco(boneco, aparencia.pescoco)
	vestir_lembranca(boneco, aparencia.lembranca)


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
		"gibao":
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


static func gravata(boneco: Node3D, cor: Color) -> void:
	for lado: float in [-1.0, 1.0]:
		por(boneco, "%Tronco", caixa(0.045, 0.035, 0.018), Materiais.pano(cor), Vector3(0.024 * lado, 0.575, 0.142), Vector3(0, 0, 14 * lado))


static func vestir_chapeu(boneco: Node3D, qual: String) -> void:
	match qual:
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
		"couro":
			var couro := Materiais.pano(Color("7d4c28"))
			var linha := Materiais.pano(Color("d9b98a"))
			por(boneco, "%Chapeu", tubo(0.27, 0.3, 0.03), couro, Vector3.ZERO)
			por(boneco, "%Chapeu", cupula(0.186, 0.15), couro, Vector3.ZERO)
			por(boneco, "%Chapeu", tubo(0.187, 0.19, 0.012), linha, Vector3(0, 0.025, 0))
			# O barbicacho: o cordão que passa debaixo do queixo.
			for lado: float in [-1.0, 1.0]:
				por(boneco, "%Pescoco", caixa(0.01, 0.29, 0.01), linha, Vector3(0.115 * lado, 0.13, 0.115), Vector3(0, 0, -19 * lado))


static func crescer_barba(boneco: Node3D, qual: String) -> void:
	if qual == "limpo":
		return
	var pelo := Materiais.pano(PELO)
	for lado: float in [-1.0, 1.0]:
		por(boneco, "%Pescoco", capsula(0.015, 0.085), pelo, Vector3(0.032 * lado, 0.108, 0.168), Vector3(0, 14 * lado, 90 - 16 * lado))
	if qual == "cavanhaque":
		por(boneco, "%Pescoco", bola(0.05), pelo, Vector3(0, 0.022, 0.122), Vector3.ZERO, Vector3(0.9, 1.1, 0.8))
	elif qual in ["cheia", "comprida"]:
		por(boneco, "%Pescoco", bola(0.15), pelo, Vector3(0, 0.055, 0.022), Vector3.ZERO, Vector3(1.12, 0.72, 1.0))
	if qual == "comprida":
		# A ponta embranquece primeiro.
		por(boneco, "%Pescoco", bola(0.1), Materiais.pano(Color("6e665f")), Vector3(0, -0.055, 0.095), Vector3(-12, 0, 0), Vector3(1.05, 1.5, 0.75))


static func vestir_pescoco(boneco: Node3D, qual: String) -> void:
	match qual:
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
			letra.text = "B"
			letra.font_size = 9
			letra.depth = 0.004
			por(boneco, "%Tronco", letra, Materiais.pano(Color("a02c28")), Vector3(0, 0.515, 0.168), Vector3(-3, 0, 9))
		"saquinho":
			cordao(boneco, Color("6d5a40"))
			por(boneco, "%Tronco", bola(0.034), Materiais.pano(Color("b8a27a")), Vector3(0, 0.31, 0.172), Vector3.ZERO, Vector3(1, 1.2, 0.6))
			por(boneco, "%Tronco", tubo(0.02, 0.012, 0.025), Materiais.pano(Color("b8a27a")), Vector3(0, 0.355, 0.168))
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
		"luto":
			por(boneco, "%BracoE", tubo(0.073, 0.073, 0.065), Materiais.pano(Color("0c0b0d")), Vector3(0, -0.13, 0))
		"oculos":
			var aro := metal(Color("b8924a"))
			for lado: float in [-1.0, 1.0]:
				por(boneco, "%Pescoco", anel(0.036, 0.042), aro, Vector3(0.063 * lado, 0.188, 0.185), Vector3(90, 0, 0))
				por(boneco, "%Pescoco", caixa(0.006, 0.006, 0.185), aro, Vector3(0.138 * lado, 0.192, 0.098), Vector3(0, -20 * lado, 0))
			por(boneco, "%Pescoco", caixa(0.05, 0.006, 0.006), aro, Vector3(0, 0.196, 0.187))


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
