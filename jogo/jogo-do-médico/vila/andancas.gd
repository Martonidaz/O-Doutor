extends Node3D
# As andanças em cena: a construção dos cinco lugares, o que se examina em cada um, as folhas de cordel no chão
# e o caderno de desenhar bichos. As posições e as contas estão em regras/andancas.gd, e a gruta por dentro, em vila/gruta.gd.

const Regras = preload("res://regras/andancas.gd")
const Materiais = preload("res://vila/materiais.gd")
const Gruta = preload("res://vila/gruta.gd")
const CADERNO := "caderno_de_campo"  # o item que Doutor Vogel dá
const DE_LONGE := 3.0  # metros além da beira do lugar: daí em diante ele está descoberto
const DEPOIS_DE_VISTO := 1.2  # o que já foi examinado dá a vez ao que é novo

var vila: Node3D
var mapa: Node3D
var textos: Dictionary
var marcas := {}  # o id do achado e onde ele está
var folhas: Array[Node3D] = []
var gruta: Node3D  # só existe enquanto o doutor está lá dentro
var boca := Marker3D.new()
var lampiao: OmniLight3D


func comecar(dona: Node3D) -> void:
	vila = dona
	mapa = vila.get_node("Mapa")
	textos = JSON.parse_string(FileAccess.get_file_as_string("res://textos/andancas.json"))
	for id: String in Regras.LUGARES:
		var lugar := Node3D.new()
		lugar.name = id
		lugar.position = Regras.LUGARES[id].centro
		add_child(lugar)
		call("erguer_" + id, lugar)
		mapa.so_de_perto(lugar)
		mapa.juntar(lugar)
	for achado: String in Regras.ACHADOS:
		if Regras.ACHADOS[achado].has("onde"):
			var marca := Marker3D.new()
			marca.position = Regras.ACHADOS[achado].onde
			add_child(marca)
			marcas[achado] = marca
	for i in Regras.FOLHAS.size():
		por_folha(i)


# --- A cada quadro -----------------------------------------------------------

func _process(_delta: float) -> void:
	if vila == null or vila.conversando or vila.cena.tocando:
		return
	var aqui: Vector3 = vila.jogador.global_position
	for id: String in Regras.LUGARES:
		if not id in Partida.andancas.lugares and aqui.distance_to(Regras.LUGARES[id].centro) < Regras.LUGARES[id].raio + DE_LONGE:
			Regras.achar(Partida, "lugares", id)
			Som.tocar("sino", null, 1.5, -8.0)
			vila.noticias.text = textos.chegou.format(textos.lugares[id])


# --- O que se faz ------------------------------------------------------------

func alvos() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	if gruta:
		for achado: String in gruta.marcas:
			lista.append(alvo_de(achado, gruta.marcas[achado]))
		lista.append({"no": gruta.saida, "dica": textos.sair, "acao": sair, "alcance": 1.9})
		return lista
	lista.append({"no": boca, "dica": textos.entrar, "acao": entrar, "alcance": 2.4})
	for achado: String in marcas:
		lista.append(alvo_de(achado, marcas[achado]))
	for i in folhas.size():
		if folhas[i].visible:
			lista.append({"no": folhas[i], "dica": textos.pegar_folha, "acao": apanhar.bind(i), "alcance": 1.9, "cede": 0.3})
	if CADERNO in Partida.itens:
		for bicho: Node3D in vila.get_node("Bichos").get_children():
			if bicho.tipo in Regras.BICHOS and not bicho.tipo in Partida.andancas.desenhos and bicho.visible and not bicho.brigando:
				lista.append({"no": bicho, "dica": textos.desenhar.format(textos.bichos[bicho.tipo]), "acao": desenhar.bind(bicho),
					"alcance": Regras.ALCANCE_DO_LAPIS, "cede": 5.0})
	return lista


func alvo_de(achado: String, no: Node3D) -> Dictionary:
	return {"no": no, "dica": textos.examinar.format(textos.achados[achado]), "acao": examinar.bind(achado, no), "alcance": 2.3,
		"cede": DEPOIS_DE_VISTO if achado in Partida.andancas.achados else 0.0}


func examinar(achado: String, no: Node3D) -> void:
	vila.abrir_painel()
	if achado == "vista":
		await olhar_em_volta()
	elif no.has_meta("olho"):  # diante de uma pintura, o doutor sai da frente
		vila.jogador.boneco.hide()
		vila.gestos.filmar(no.get_meta("olho"), 1.3, 0.8)
		await vila.gestos.esperar(0.9)
	else:
		await vila.gestos.virar(vila.jogador.boneco, no.global_position)
		vila.gestos.enquadrar(vila.jogador.global_position, no.global_position + Vector3(0.05, 0, 0.05))
		await vila.gestos.abaixar(0.5, 0.35)
		await vila.gestos.abaixar(0.0, 0.35)
	var mudou := Regras.achar(Partida, "achados", achado)
	var texto: String = textos.achados[achado].texto
	if mudou.get("fama", 0) > 0:
		texto += "\n\n" + textos.lugar_fim
	mostrar(textos.achados[achado].titulo, texto, textos.seguir)
	Som.falar("Narrador", textos.achados[achado].texto)


func mostrar(titulo: String, texto: String, botao: String) -> void:
	var opcoes: Array[Dictionary] = [{"texto": botao, "acao": func() -> void:
		vila.jogador.boneco.show()
		vila.fechar_painel()}]
	vila.painel.mostrar(titulo, texto, opcoes)


# No mirante, a câmera sobe à altura da pedra e dá uma volta inteira devagar, em quatro quartos. Acaba virada para a vila.
func olhar_em_volta() -> void:
	var olho: Vector3 = Regras.LUGARES.mirante.centro + Vector3(0, 10.5, 0)
	for i in 5:
		var para := Vector3(0, -0.22, -1).rotated(Vector3.UP, -PI / 2 * i + PI / 2)
		vila.gestos.filmar(Transform3D(Basis.IDENTITY, olho - para * 2.0).looking_at(olho + para * 20.0), 0.0, 1.5)
		await vila.gestos.esperar(1.6)


# --- As folhas do cordel -----------------------------------------------------

func por_folha(i: int) -> void:
	var folha := Node3D.new()
	folha.name = "Folha%d" % i
	folha.position = Regras.FOLHAS[i]
	folha.rotation.y = i * 1.3
	add_child(folha)
	var papel: MeshInstance3D = mapa.bloco(Vector3(0.24, 0.008, 0.34), Vector3(0, 0.15, 0), Materiais.pano(Color("f4ead0")), false, folha)
	papel.rotation = Vector3(0.35, 0, 0.1)
	for linha in 5:
		mapa.bloco(Vector3(0.17, 0.004, 0.012), Vector3(0, 0.008, -0.1 + 0.045 * linha), Materiais.pano(Color("1d1512")), false, papel)
	mapa.alem.forma(mapa.alem.cilindro(0.16, 0.12, 0.1), Vector3(0, 0.05, 0.14), Materiais.cal(Color("9a8a78")), folha)  # a pedra que a segurou
	mapa.so_de_perto(folha)
	folhas.append(folha)
	folha.visible = not i in Partida.andancas.folhas


func apanhar(i: int) -> void:
	await vila.agir(func() -> void:
		await vila.gestos.abaixar(1.0, 0.45)
		Som.tocar("folhas")
		folhas[i].hide()
		await vila.gestos.abaixar(0.0, 0.4))
	var mudou := Regras.achar(Partida, "folhas", i)
	vila.abrir_painel()
	var texto: String = textos.folhas[i] + "\n\n" + textos.folhas_faltam.format({"n": Regras.quantos(Partida, "folhas"), "total": Regras.FOLHAS.size()})
	if mudou.get("fechou", false):
		texto += " " + textos.folhas_fim
	mostrar(textos.folha_titulo.format({"n": i + 1}), texto, textos.folha_seguir)
	Som.falar("Romão do Vento", textos.folhas[i])


# --- O caderno de desenhar ---------------------------------------------------

func desenhar(bicho: Node3D) -> void:
	var tipo: String = bicho.tipo
	vila.noticias.text = textos.desenhando
	Som.tocar("folhas", null, 1.4, -8.0)
	var ficou := [true]
	await vila.agir(func() -> void:
		vila.gestos.virar(vila.jogador.boneco, bicho.global_position)
		var falta := Regras.TRACO
		while falta > 0.0 and ficou[0]:
			await get_tree().process_frame
			falta -= get_process_delta_time()
			# Três metros de folga: o bicho pode andar um pouco, mas não ir embora nem vir morder.
			ficou[0] = is_instance_valid(bicho) and not bicho.brigando and vila.distancia(bicho) < Regras.ALCANCE_DO_LAPIS + 3.0)
	if not ficou[0]:
		vila.noticias.text = textos.fugiu
		return
	vila.noticias.text = ""
	var mudou := Regras.achar(Partida, "desenhos", tipo)
	vila.abrir_painel()
	var texto: String = textos.bichos[tipo].texto + "\n\n" + (textos.desenhos_fim if mudou.get("fechou", false)
		else textos.desenhos_faltam.format({"n": Regras.quantos(Partida, "desenhos"), "total": Regras.BICHOS.size()}))
	mostrar(textos.bichos[tipo].nome, texto, textos.desenho_seguir)
	Som.falar("Narrador", textos.bichos[tipo].texto)


# --- Entrar e sair da gruta --------------------------------------------------

func entrar() -> void:
	gruta = Gruta.new()
	add_child(gruta)
	gruta.montar(mapa)
	await vila.levar_para(Regras.na_gruta(Regras.casa_da_gruta("E")), 0.0, func() -> void:
		lampiao = OmniLight3D.new()
		lampiao.light_color = Color("ffb060")
		lampiao.light_energy = 2.2
		lampiao.omni_range = 9.5
		lampiao.position = Vector3(0.45, 1.5, 0.35)
		vila.jogador.boneco.add_child(lampiao)
		vila.noticias.text = textos.no_escuro)


func sair() -> void:
	await vila.levar_para(boca.global_position + Vector3(0, 0, 0.8), PI, func() -> void:
		if is_instance_valid(lampiao):
			lampiao.queue_free()
		gruta.queue_free()
		gruta = null)


# --- A construção ------------------------------------------------------------

# Uma pedra de verdade não é uma bola: cada ponto da esfera é empurrado por um ruído, e as faces ficam retas.
# "corte" achata o alto, de 0 a 0.5: meio é a esfera inteira.
func pedra(lugar: Node3D, onde: Vector3, tamanho: Vector3, cor: Color, solida := true, corte := 0.5) -> void:
	var ruido := FastNoiseLite.new()
	ruido.seed = hash(onde)
	ruido.frequency = 1.1
	var voltas := 8 if tamanho.y < 2.0 else 16
	var andares := 5 if tamanho.y < 2.0 else 9
	var malha := SurfaceTool.new()
	malha.begin(Mesh.PRIMITIVE_TRIANGLES)
	malha.set_smooth_group(-1)
	for andar in andares:
		for volta in voltas:
			var pontos: Array[Vector3] = []
			for par: Array in [[0, 0], [1, 0], [1, 1], [0, 1]]:
				var desce: float = PI * (andar + par[1]) / andares
				var gira: float = TAU * ((volta + par[0]) % voltas) / voltas
				var largura := sin(desce) if desce < PI / 2 else 1.1  # da cintura para baixo ela não afina: assenta no chão
				var ponto := Vector3(largura * cos(gira), cos(desce), largura * sin(gira)) * 0.5
				ponto *= 1.0 + 0.3 * ruido.get_noise_3dv(ponto * 2.0)
				ponto.y = minf(ponto.y, corte)
				pontos.append(ponto)
			for k: int in [0, 2, 1, 0, 3, 2]:
				malha.add_vertex(pontos[k])
	malha.generate_normals()
	var rocha: MeshInstance3D = mapa.alem.forma(malha.commit(), onde, Materiais.cal(cor), lugar)
	rocha.scale = tamanho
	rocha.rotation.y = tamanho.x + onde.z
	if solida:
		mapa.parede(tamanho * 0.74, onde, lugar)


func erguer_gruta(lugar: Node3D) -> void:
	var cor := Color("9a7a60")
	for item: Array in [[Vector3(-2.7, 1.2, -0.4), Vector3(3.6, 4.4, 4.2)], [Vector3(2.7, 1.1, -0.2), Vector3(3.6, 4.0, 4.2)],
			[Vector3(0, 3.1, -1.0), Vector3(5.8, 2.8, 4.4)], [Vector3(-0.3, 1.0, -3.0), Vector3(6.4, 5.4, 3.4)],
			[Vector3(-4.3, 0.3, 1.4), Vector3(1.8, 1.4, 1.6)], [Vector3(4.2, 0.2, 1.9), Vector3(1.5, 1.1, 1.4)], [Vector3(-2.2, 0.1, 2.6), Vector3(0.9, 0.6, 0.8)]]:
		pedra(lugar, item[0], item[1], cor)
	var breu := StandardMaterial3D.new()
	breu.albedo_color = Color("0c0807")
	breu.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var vao := SphereMesh.new()
	vao.radius = 1.0
	vao.height = 2.9
	var buraco: MeshInstance3D = mapa.alem.forma(vao, Vector3(0, 0.75, 0.75), breu, lugar)
	buraco.scale = Vector3(1.15, 1, 0.35)
	mapa.parede(Vector3(3, 3, 1.4), Vector3(0, 1.5, 0), lugar)
	boca.position = lugar.position + Vector3(0, 0, 2.2)
	add_child(boca)


func erguer_casa_de_farinha(lugar: Node3D) -> void:
	var madeira := Materiais.madeira(Color("6b4a30"))
	var barro := Materiais.cal(Color("b5764a"))
	for x: float in [-4.0, 0.0, 4.0]:
		for z: float in [-2.6, 2.6]:
			mapa.bloco(Vector3(0.18, 2.5, 0.18), Vector3(x, 1.25, z), madeira, true, lugar)
	mapa.alem.telhado(Vector3(9.4, 1.7, 6.6), Vector3(0, 3.35, 0), lugar, Materiais.pano(Color("a88a52")))
	mapa.bloco(Vector3(8.6, 0.02, 5.8), Vector3(0, 0.012, 0), Materiais.areia(Color("b08a5c")), false, lugar)
	mapa.bloco(Vector3(8.0, 1.0, 0.16), Vector3(0, 0.5, -2.6), barro, true, lugar)
	# A roda de ralar, em pé, com dois cabos.
	var roda := TorusMesh.new()
	roda.inner_radius = 0.72
	roda.outer_radius = 0.84
	roda.rings = 24
	roda.ring_segments = 6
	mapa.alem.forma(roda, Vector3(-3.0, 1.0, -1.2), madeira, lugar).rotation.z = PI / 2
	for k in 3:
		mapa.bloco(Vector3(0.06, 1.5, 0.08), Vector3(-3.0, 1.0, -1.2), madeira, false, lugar).rotation.x = k * PI / 3
	mapa.bloco(Vector3(0.9, 0.08, 0.08), Vector3(-3.0, 1.0, -1.2), madeira, false, lugar)
	mapa.bloco(Vector3(0.9, 0.7, 0.6), Vector3(-1.7, 0.35, -1.2), madeira, true, lugar)
	mapa.parede(Vector3(0.5, 1.6, 1.8), Vector3(-3.0, 0.8, -1.2), lugar)
	# O cocho, com a água amarela da mandioca, e a prensa por cima.
	mapa.bloco(Vector3(1.7, 0.4, 0.6), Vector3(0, 0.2, 0.2), madeira, true, lugar)
	var manipueira := StandardMaterial3D.new()
	manipueira.albedo_color = Color("d8c860")
	manipueira.roughness = 0.15
	mapa.bloco(Vector3(1.5, 0.02, 0.44), Vector3(0, 0.405, 0.2), manipueira, false, lugar)
	for x: float in [-0.75, 0.75]:
		mapa.bloco(Vector3(0.14, 2.0, 0.14), Vector3(x, 1.0, -0.35), madeira, false, lugar)
	mapa.bloco(Vector3(1.9, 0.2, 0.3), Vector3(0, 1.95, -0.35), madeira, false, lugar)
	mapa.alem.forma(mapa.alem.cilindro(0.07, 1.1), Vector3(0, 1.4, -0.35), madeira, lugar)
	mapa.alem.forma(mapa.alem.cilindro(0.34, 0.45), Vector3(0, 0.75, -0.35), Materiais.pano(Color("c8b078")), lugar)
	# O forno: um anel de barro, a chapa por cima e a farinha secando.
	mapa.alem.forma(mapa.alem.cilindro(1.15, 0.7, 1.05), Vector3(2.5, 0.35, -1.1), barro, lugar)
	mapa.alem.forma(mapa.alem.cilindro(1.0, 0.06), Vector3(2.5, 0.73, -1.1), Materiais.cal(Color("5a4a40")), lugar)
	mapa.alem.forma(mapa.alem.cilindro(0.8, 0.05, 0.6), Vector3(2.5, 0.78, -1.1), Materiais.areia(Color("f4ead0")), lugar)
	mapa.bloco(Vector3(0.5, 0.36, 0.1), Vector3(2.5, 0.2, 0.0), Materiais.cal(Color("1d1512")), false, lugar)
	mapa.parede(Vector3(2.0, 0.9, 2.0), Vector3(2.5, 0.45, -1.1), lugar)
	for i in 4:
		mapa.alem.forma(mapa.alem.cilindro(0.26, 0.55, 0.2), Vector3(3.4 - 0.1 * (i % 2), 0.27, 1.0 + 0.5 * i), Materiais.pano(Color("d8c8a0")), lugar)


func erguer_engenho_velho(lugar: Node3D) -> void:
	var cal := Materiais.cal(Color("c9b79a"))
	var tijolo := Materiais.cal(Color("a8654a"))
	var ferro := Materiais.cal(Color("5a4438"))
	# As paredes que sobraram: cada pedaço tem uma altura, e a fileira de tijolo aparece onde o reboco caiu.
	for item: Array in [[-6.5, -5.5, 3.2, 2.6], [-3.6, -5.5, 2.2, 1.5], [3.4, -5.5, 3.0, 2.9], [6.3, -5.5, 2.4, 1.1]]:
		mapa.bloco(Vector3(item[2], item[3], 0.5), Vector3(item[0], item[3] / 2, item[1]), cal, true, lugar)
		mapa.bloco(Vector3(item[2] * 0.7, 0.24, 0.5), Vector3(item[0] + 0.2, item[3] + 0.1, item[1]), tijolo, false, lugar)
	for item: Array in [[7.4, -3.6, 3.2, 2.4], [7.4, 0.2, 2.6, 1.3], [-8.2, -3.8, 2.8, 1.9]]:
		mapa.bloco(Vector3(0.5, item[3], item[2]), Vector3(item[0], item[3] / 2, item[1]), cal, true, lugar)
		mapa.bloco(Vector3(0.5, 0.24, item[2] * 0.6), Vector3(item[0], item[3] + 0.1, item[1] - 0.3), tijolo, false, lugar)
	# A moenda: três tambores em pé numa armação.
	for i in 3:
		mapa.alem.forma(mapa.alem.cilindro(0.36, 1.3), Vector3(-1.25 + 0.76 * i, 0.95, -3.2), ferro, lugar)
		mapa.alem.forma(mapa.alem.cilindro(0.1, 0.9 if i == 1 else 0.2), Vector3(-1.25 + 0.76 * i, 1.8, -3.2), ferro, lugar)
	for y: float in [0.25, 1.66]:
		mapa.bloco(Vector3(2.9, 0.16, 0.9), Vector3(-0.5, y, -3.2), Materiais.madeira(Color("5a3f2a")), false, lugar)
	mapa.parede(Vector3(2.9, 1.7, 0.9), Vector3(-0.5, 0.85, -3.2), lugar)
	# O bueiro, com a ponta que o raio levou.
	mapa.bloco(Vector3(2.4, 1.6, 2.4), Vector3(-8.0, 0.8, 5.0), tijolo, true, lugar)
	mapa.alem.forma(mapa.alem.cilindro(0.95, 6.6, 0.68), Vector3(-8.0, 4.9, 5.0), tijolo, lugar)
	mapa.bloco(Vector3(0.5, 0.8, 0.4), Vector3(-8.35, 8.4, 5.0), tijolo, false, lugar)
	mapa.bloco(Vector3(0.9, 0.8, 0.06), Vector3(-6.78, 0.5, 5.0), Materiais.cal(Color("1d1512")), false, lugar).rotation.y = PI / 2
	# A casa de purgar: as formas de barro de boca para cima, em fila.
	for i in 9:
		var onde := Vector3(4.2 + 0.72 * (i % 3), 0.3, 4.4 + 0.7 * floorf(i / 3.0))
		mapa.alem.forma(mapa.alem.cilindro(0.08, 0.6, 0.26), onde, Materiais.cal(Color("b5623d")), lugar)
	mapa.bloco(Vector3(2.5, 0.12, 2.4), Vector3(4.9, 0.14, 5.1), Materiais.madeira(Color("6b4a30")), false, lugar)
	mapa.parede(Vector3(2.3, 0.7, 2.1), Vector3(4.9, 0.35, 5.1), lugar)
	for onde: Vector3 in [Vector3(-3.5, 0.25, -1.0), Vector3(2.0, 0.2, 1.4), Vector3(-5.6, 0.2, 1.8), Vector3(0.6, 0.15, 5.8)]:
		mapa.bloco(Vector3(0.9, 0.4, 0.6), onde, tijolo, false, lugar).rotation = Vector3(0.2, onde.x, 0.15)


func erguer_mirante(lugar: Node3D) -> void:
	var cor := Color("a89a8a")
	pedra(lugar, Vector3(0, 2.4, 0), Vector3(8.5, 9.0, 7.5), cor, true, 0.42)
	for item: Array in [[Vector3(-2.6, 0.8, 2.0), Vector3(4.4, 4.0, 3.6)], [Vector3(2.8, 1.0, -2.0), Vector3(4.2, 4.6, 3.8)],
			[Vector3(3.0, 0.4, 2.6), Vector3(2.6, 2.0, 2.4)], [Vector3(-4.6, 0.2, -2.4), Vector3(1.6, 1.2, 1.4)]]:
		pedra(lugar, item[0], item[1], cor)
	var madeira := Materiais.madeira(Color("4a3322"))
	mapa.bloco(Vector3(0.18, 2.6, 0.18), Vector3(0, 7.4, 0), madeira, false, lugar)
	mapa.bloco(Vector3(1.4, 0.18, 0.18), Vector3(0, 7.9, 0), madeira, false, lugar)
	# Os degraus que os romeiros cavaram, o marco dos engenheiros e as promessas pagas.
	# Os degraus sobem em volta da pedra. Numa altura h, a elipse tem raio R * raiz(1 - (h / H)²).
	for i in 15:
		var alto := 0.15 + 0.4 * i
		var raio := sqrt(1.0 - pow(maxf(0.0, alto - 2.4) / 4.5, 2))
		var gira := 2.7 - 0.2 * i
		var degrau: MeshInstance3D = mapa.bloco(Vector3(1.3, 0.18, 0.75), Vector3(cos(gira) * 4.25 * raio, alto, sin(gira) * 3.9 * raio), Materiais.cal(Color("d0c4ae")), false, lugar)
		degrau.rotation.y = -gira
	mapa.bloco(Vector3(0.36, 1.0, 0.36), Vector3(4.6, 0.5, -3.9), Materiais.cal(Color("e8e0cc")), true, lugar)
	mapa.bloco(Vector3(0.06, 0.34, 0.02), Vector3(4.6, 0.7, -4.09), Materiais.cal(Color("a3271b")), false, lugar).rotation.z = 0.35
	mapa.bloco(Vector3(0.2, 0.06, 0.02), Vector3(4.54, 0.86, -4.09), Materiais.cal(Color("a3271b")), false, lugar)
	var pau := Materiais.madeira(Color("b08a5c"))
	for i in 7:
		var x := -3.9 + 0.3 * i
		if i % 3 == 0:
			var cabeca := SphereMesh.new()
			cabeca.radius = 0.09
			cabeca.height = 0.24
			mapa.alem.forma(cabeca, Vector3(x, 0.26, -5.0), pau, lugar)
			mapa.alem.forma(mapa.alem.cilindro(0.05, 0.16), Vector3(x, 0.08, -5.0), pau, lugar)
		else:
			mapa.bloco(Vector3(0.08, 0.42, 0.08), Vector3(x, 0.21, -5.0), pau, false, lugar).rotation.z = 0.12 * (i - 3)
			mapa.bloco(Vector3(0.09, 0.06, 0.2), Vector3(x, 0.03, -5.06), pau, false, lugar)


func erguer_navio(lugar: Node3D) -> void:
	var madeira := Materiais.madeira(Color("5a4634"))
	var velha := Materiais.madeira(Color("7a6650"))
	# As cavernas: pares de costelas curvas que diminuem para a proa. Cada uma é feita de três pedaços.
	for i in 8:
		var x := -4.9 + 1.25 * i
		var largo := 2.1 * sqrt(maxf(1.0 - pow((x + 0.6) / 6.4, 2), 0.05))  # a planta de um casco é quase uma elipse
		var alto := 2.3 if i % 3 != 1 else 1.5
		for lado: float in [-1.0, 1.0]:
			for pedaco: Array in [[0.45, 0.35, 0.9], [0.86, 1.1, 0.35], [1.0, 1.95, 0.05]]:
				if pedaco[1] < alto:
					mapa.bloco(Vector3(0.16, 0.95, 0.16), Vector3(x, pedaco[1], largo * pedaco[0] * lado), madeira, false, lugar).rotation.x = pedaco[2] * lado
	mapa.bloco(Vector3(11.2, 0.3, 0.3), Vector3(-0.2, 0.15, 0), madeira, false, lugar)
	# O costado que ainda resiste, do lado do mar.
	for i in 5:
		mapa.bloco(Vector3(7.6 - 0.9 * i, 0.3, 0.07), Vector3(-0.8 + 0.25 * i, 0.3 + 0.36 * i, 1.4 + 0.17 * i), velha, false, lugar).rotation.y = 0.04 * (i % 2)
	mapa.parede(Vector3(8.0, 2.0, 0.6), Vector3(-0.6, 1.0, 1.7), lugar)
	mapa.parede(Vector3(10.6, 0.8, 1.6), Vector3(-0.2, 0.4, 0.2), lugar)
	# O mastro caído, com um resto de pano.
	var mastro: MeshInstance3D = mapa.alem.forma(mapa.alem.cilindro(0.17, 7.4, 0.1), Vector3(-2.3, 1.5, -1.4), velha, lugar)
	mastro.rotation = Vector3(0.25, 0, 1.2)
	mapa.bloco(Vector3(1.7, 0.02, 1.3), Vector3(-4.2, 0.9, -1.9), Materiais.pano(Color("d8ccb0")), false, lugar).rotation = Vector3(0.7, 0.3, 0.3)
	# As caixas de louça e a moça da proa.
	for item: Array in [[0.3, -1.7, 0.2], [1.1, -2.0, 0.9], [0.5, -2.5, 1.4]]:
		mapa.bloco(Vector3(0.66, 0.44, 0.5), Vector3(item[0], 0.22, item[1]), velha, false, lugar).rotation.y = item[2]
	for i in 4:
		mapa.alem.forma(mapa.alem.cilindro(0.12, 0.02), Vector3(0.45 + 0.02 * i, 0.46 + 0.022 * i, -1.7), Materiais.cal(Color("8fb0d8")), lugar)
	var azul := Materiais.cal(Color("3f6f9a"))
	mapa.alem.forma(mapa.alem.cilindro(0.34, 1.3, 0.2), Vector3(5.0, 0.95, -0.5), azul, lugar).rotation.z = -0.3
	mapa.alem.forma(mapa.alem.cilindro(0.2, 0.5, 0.24), Vector3(5.28, 1.75, -0.5), azul, lugar).rotation.z = -0.3
	var rosto := SphereMesh.new()
	rosto.radius = 0.17
	rosto.height = 0.4
	mapa.alem.forma(rosto, Vector3(5.42, 2.18, -0.5), Materiais.cal(Color("e0b898")), lugar)
	var cabelo := SphereMesh.new()
	cabelo.radius = 0.2
	cabelo.height = 0.44
	mapa.alem.forma(cabelo, Vector3(5.35, 2.24, -0.5), Materiais.madeira(Color("6b3a22")), lugar)
	mapa.parede(Vector3(1.0, 2.0, 1.0), Vector3(5.0, 1.0, -0.5), lugar)


# --- Os mapas e o menu -------------------------------------------------------

# O minimapa e o mapa grande perguntam. Só aparece o que já foi descoberto.
func no_mapa() -> Array:
	return Partida.andancas.lugares.map(func(id: String) -> Array: return [id, Regras.LUGARES[id].centro])


func para_o_menu() -> String:
	var a: Dictionary = Partida.andancas
	if a.lugares.is_empty() and a.folhas.is_empty() and a.desenhos.is_empty():
		return ""
	return "\n\n" + textos.caderno.resumo.format({"lugares": a.lugares.size(), "tl": Regras.LUGARES.size(), "folhas": a.folhas.size(),
		"tf": Regras.FOLHAS.size(), "desenhos": a.desenhos.size(), "td": Regras.BICHOS.size()})
