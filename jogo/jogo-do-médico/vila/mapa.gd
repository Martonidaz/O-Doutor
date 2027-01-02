extends Node3D
# Tudo o que o mapa tem além da rua principal: ruas novas, estrada, porteiras e cidades.

const Cidades = preload("res://regras/cidades.gd")
const Materiais = preload("res://vila/materiais.gd")
const Casa = preload("res://vila/casa.tscn")
const Caatinga = preload("res://vila/caatinga.gd")
const Arredores = preload("res://vila/arredores.gd")
const Lugares = preload("res://regras/lugares.gd")
const Comercio = preload("res://regras/comercio.gd")
const Mesas = preload("res://regras/mesas.gd")
const Bichos = preload("res://regras/bichos.gd")
const Bicho = preload("res://vila/bicho.gd")
const ObjetoSolto = preload("res://vila/objeto_solto.gd")
const Pessoa = preload("res://vila/pessoa.tscn")
const Aparencia = preload("res://vila/aparencia.gd")
const Alem = preload("res://vila/alem.gd")
const Serras = preload("res://vila/serras.gd")

const PAREDES: Array[String] = ["e9d9b0", "d9a58a", "efe6d2", "a9c2c4", "e3c069", "d8c3a5", "c9b7a0", "e8cfc0"]
const DETALHES: Array[String] = ["8a4b32", "4d6b57", "3f6f8f", "7a4a2e", "5b7f58", "8a3f33", "2f5d50", "6b5a7a"]

const CASA_DE_JOAO := Vector3(-27, 0, 27.5)  # na ponta da rua do poente
const ACAMPAMENTO := Vector3(22, 0, 82)
const PEDACOS := 11  # quantas faixas de 59 metros cabem da cerca do norte até a praia
const LONGE := 110.0  # daqui para lá a névoa já esconde, e a placa de vídeo descansa
# Quantos pontos ocupa 1 metro visto a 1 metro, numa tela de 720 linhas: 720 / (2 x tan(65° / 2)).
const PONTOS_POR_METRO := 565.0

var vila: Node3D
var cancelas: Array[Node3D] = []  # uma por porteira, com a parede que fecha a passagem
var dado := RandomNumberGenerator.new()
var caatinga := Caatinga.new()
var arredores := Arredores.new()
var alem := Alem.new()
var serras := Serras.new()


func montar(dona: Node3D) -> void:
	vila = dona
	dado.seed = 1878  # o mapa sorteado é sempre o mesmo
	vila.get_node("Chao/Terra").material_override = Materiais.areia()
	vila.get_node("Chao/Terra").position.z = 150
	vila.get_node("Chao/Rua").material_override = Materiais.areia(Color("b8966f"))
	estrada(Vector3(0, 0.008, 307), Vector2(5, 580))
	ruas_de_tras()
	for i in range(1, Cidades.LISTA.size()):
		cidade(i)
	for i in Cidades.PORTEIRAS.size():
		porteira(i)
	limites()
	add_child(arredores)
	arredores.montar(self)
	add_child(alem)
	alem.montar(self)
	arredores.alem = alem
	add_child(serras)
	serras.montar()
	mato()
	bichos_do_mato()
	acampamento()
	soltos()
	for item: Array in Bichos.NO_MAPA:  # por último: o sorteio deles não muda o lugar do resto
		soltar_bicho(item[0], Color(item[1]), item[2], item[3], "%s_da_estrada" % item[0])
	casa(CASA_DE_JOAO, 1.0)  # a última: o número dela está em textos/moradas.json, e os das outras não mudam
	atualizar_porteiras()
	for nome: String in ["Casas", "Consultorio", "Poco", "Capela", "Soltos", "Bichos", "Moradores", "Pacientes", "Cavalo", "Mapa"]:
		so_de_perto(vila.get_node(nome))


# O jogo só desenha o que está perto. Cada peça some quando ficaria com menos de 4 pontos
# na tela, ou 6 no celular, que desenha dois terços dos pontos: 6 × 0,67 = 4. Então uma casa aparece de longe e um botão de camisa, só de perto.
func so_de_perto(raiz: Node) -> void:
	var pontos := 6.0 if OS.has_feature("mobile") else 4.0
	for no in raiz.find_children("*", "GeometryInstance3D", true, false):
		if no.visibility_range_end > 0 or no is Label3D:
			continue
		var tamanho: float = (no.get_aabb().size * no.global_basis.get_scale()).length()
		# A distância é medida até o meio da peça, então soma metade do tamanho dela.
		no.visibility_range_end = clampf(PONTOS_POR_METRO * tamanho / pontos, 20.0, LONGE) + tamanho / 2
		if tamanho < 0.5:
			no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# Troca as peças paradas de um lugar por uma só de cada material: 60 pedidos à placa viram uns 10.
# As miúdas ficam à parte, porque somem mais cedo. Só serve para o que nunca se mexe.
func juntar(lugar: Node3D) -> void:
	var grupos := {}
	for peca in lugar.get_children():
		if peca is MeshInstance3D and peca.get_child_count() == 0:
			var chave := [peca.material_override, peca.visibility_range_end < 60.0]
			if not grupos.has(chave):
				grupos[chave] = []
			grupos[chave].append(peca)
	for chave: Array in grupos:
		var pecas: Array = grupos[chave]
		if pecas.size() == 1:
			continue
		var malha := SurfaceTool.new()
		var unida := MeshInstance3D.new()
		unida.material_override = chave[0]
		unida.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for peca: MeshInstance3D in pecas:
			malha.append_from(peca.mesh, 0, peca.transform)
			unida.visibility_range_end = maxf(unida.visibility_range_end, peca.visibility_range_end)
			if peca.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				unida.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			peca.free()
		unida.mesh = malha.commit()
		lugar.add_child(unida)


func estrada(lugar: Vector3, tamanho: Vector2, pai: Node3D = self) -> void:
	var forma := PlaneMesh.new()
	forma.size = tamanho
	var faixa := MeshInstance3D.new()
	faixa.mesh = forma
	faixa.material_override = Materiais.areia(Color("b8966f"))
	faixa.position = lugar
	pai.add_child(faixa)


# "para" é o lado da frente: 1 olha para leste, -1 para oeste.
func casa(lugar: Vector3, para: float, tamanho := 1.0) -> void:
	var nova := Casa.instantiate()
	nova.position = lugar + Vector3(dado.randf_range(-0.4, 0.4), 0, dado.randf_range(-0.3, 0.3))
	nova.rotation.y = para * PI / 2 + dado.randf_range(-0.04, 0.04)
	nova.scale = Vector3.ONE * tamanho
	nova.cor_parede = Color(PAREDES[dado.randi() % PAREDES.size()])
	nova.cor_detalhe = Color(DETALHES[dado.randi() % DETALHES.size()])
	nova.name = "CasaNova"
	vila.get_node("Casas").add_child(nova, true)


# Duas ruas novas, uma de cada lado da principal.
func ruas_de_tras() -> void:
	for lado: float in [-1.0, 1.0]:
		estrada(Vector3(20 * lado, 0.006, -4), Vector2(5, 50))
		for z: float in [-24.0, -15.5, -7.0, 1.5, 10.0, 18.5]:
			casa(Vector3(27 * lado, 0, z), -lado, dado.randf_range(0.95, 1.1))
		for z: float in [-21.0, -13.0, -5.5, 4.5, 10.3, 19.0]:
			casa(Vector3(14 * lado, 0, z), lado, dado.randf_range(0.9, 1.05))
	for z: float in [-0.8, 14.5]:
		estrada(Vector3(0, 0.005, z), Vector2(44, 2.2))


# As outras cidades repetem o consultório e o poço, para o jogador saber aonde ir.
func cidade(i: int) -> void:
	var centro: Vector3 = Cidades.LISTA[i].centro
	for nome: String in ["Consultorio", "Poco"]:
		var copia: Node3D = vila.get_node(nome).duplicate()
		copia.position += centro
		add_child(copia)
	for z: float in [-20.0, -12.5, -5.0, 2.5, 10.0, 17.5] if Cidades.LISTA[i].id != "fortaleza" else []:  # lá são sobrados, em alem.gd
		casa(centro + Vector3(-8.2, 0, z), 1.0, dado.randf_range(1.0, 1.15))
		if absf(z + 8.0) > 5.0:
			casa(centro + Vector3(8.4, 0, z), -1.0, dado.randf_range(1.0, 1.15))
	arco(centro + Vector3(0, 0, -29), Cidades.LISTA[i].nome)
	for item: Array in [["galinha", Color("b5652f")], ["galinha", Color("e8e0cc")], ["cachorro", Color("4a3628")], ["gato", Color("d8c9a8")], ["calango", Color("66703a")], ["calango", Color("7a6a45")]]:
		soltar_bicho(item[0], item[1], centro, 0.0, "%s_%s" % [item[0], Cidades.LISTA[i].id])


# "cercado" é até onde ele se afasta do centro, em metros. Com zero, ele anda pela rua da cidade.
func soltar_bicho(tipo: String, cor: Color, centro: Vector3, cercado: float, nome: String) -> void:
	var bicho := Bicho.new()
	bicho.name = nome
	bicho.tipo = tipo
	bicho.cor = cor
	bicho.centro = centro
	bicho.cercado = cercado
	var longe := Vector2(3, 12) if cercado == 0 else Vector2.ONE * cercado * 0.7
	bicho.position = centro + Vector3(dado.randf_range(-longe.x, longe.x), 0, dado.randf_range(-longe.y, longe.y))
	vila.get_node("Bichos").add_child(bicho, true)


# Os que moram fora da rua: [tipo, cor, onde, cercado].
func bichos_do_mato() -> void:
	for item: Array in [
			["galinha", "b5652f", Vector3(-8.5, 0, 17), 2.0], ["galinha", "3a3230", Vector3(-8.5, 0, 17), 2.0],
			["galinha", "e8e0cc", Vector3(34, 0, 212), 4.0], ["galinha", "b5652f", Vector3(34, 0, 212), 4.0],
			["jumento", "8a8078", Vector3(46, 0, 32.5), 3.0], ["jumento", "6b5a4a", Vector3(36, 0, 220), 3.0],
			["caititu", "4a423a", Vector3(-26, 0, 64), 7.0], ["caititu", "5a5046", Vector3(-26, 0, 64), 7.0],
			["asa_branca", "9aa0a8", Vector3(-35.5, 0, -8), 2.5], ["asa_branca", "8d949c", Vector3(-35.5, 0, -8), 2.5],
			["asa_branca", "a4a9b0", Vector3(-35.5, 0, -8), 2.5],
			["urubu", "1d1a1a", Vector3(-46, 0, -32), 9.0], ["urubu", "1d1a1a", Vector3(-46, 0, -32), 6.0]]:
		soltar_bicho(item[0], Color(item[1]), item[2], item[3], "%s_do_mato" % item[0])


func bloco(tamanho: Vector3, lugar: Vector3, material: Material, solido := false, pai: Node3D = self) -> MeshInstance3D:
	var forma := BoxMesh.new()
	forma.size = tamanho
	var novo := MeshInstance3D.new()
	novo.mesh = forma
	novo.material_override = material
	novo.position = lugar
	pai.add_child(novo)
	if solido:
		parede(tamanho, lugar, pai)
	return novo


func parede(tamanho: Vector3, lugar: Vector3, pai: Node3D = self) -> StaticBody3D:
	var corpo := StaticBody3D.new()
	var colisao := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = tamanho
	colisao.shape = forma
	corpo.add_child(colisao)
	corpo.position = lugar
	pai.add_child(corpo)
	return corpo


func letreiro(texto: String, lugar: Vector3, tamanho := 72) -> void:
	for lado: float in [0.0, PI]:
		var placa := Label3D.new()
		placa.text = texto
		placa.font_size = tamanho
		placa.pixel_size = 0.006
		placa.outline_size = 0
		placa.modulate = Color("f3dfb4")
		placa.position = lugar + Vector3(0, 0, 0.09 if lado == 0.0 else -0.09)
		placa.rotation.y = lado
		add_child(placa)


# O portal com o nome, na entrada de cada cidade.
func arco(lugar: Vector3, nome: String) -> void:
	var madeira := Materiais.madeira(Color("6b4a30"))
	for x: float in [-3.4, 3.4]:
		bloco(Vector3(0.3, 4.4, 0.3), lugar + Vector3(x, 2.2, 0), madeira, true)
	bloco(Vector3(7.4, 0.8, 0.14), lugar + Vector3(0, 4.1, 0), madeira)
	letreiro(nome, lugar + Vector3(0, 4.1, 0), 96)


# A cancela gira para cima quando a fama chega.
func porteira(i: int) -> void:
	var z: float = Cidades.PORTEIRAS[i]
	var madeira := Materiais.madeira(Color("6b4a30"))
	for x: float in [-2.8, 2.8]:
		bloco(Vector3(0.28, 1.6, 0.28), Vector3(x, 0.8, z), madeira, true)
	var eixo := Node3D.new()
	eixo.position = Vector3(-2.8, 1.1, z)
	add_child(eixo)
	bloco(Vector3(5.6, 0.14, 0.14), Vector3(2.8, 0, 0), madeira, false, eixo)
	bloco(Vector3(5.6, 0.1, 0.1), Vector3(2.8, -0.45, 0), madeira, false, eixo)
	eixo.set_meta("parede", parede(Vector3(5.6, 6, 0.4), Vector3(0, 3, z)))
	cancelas.append(eixo)
	var guarda := Pessoa.instantiate()
	Aparencia.vestir(guarda, "o guarda", {}, 50 + i)
	guarda.position = Vector3(-3.5, 0, z - 0.7)
	guarda.rotation.y = PI
	add_child(guarda)
	guarda.ficar_na_rua("o guarda")
	cerca(Vector3(-Cidades.LARGURA, 0, z), Vector3(-2.9, 0, z))
	cerca(Vector3(2.9, 0, z), Vector3(Cidades.LARGURA, 0, z))


func atualizar_porteiras() -> void:
	for i in cancelas.size():
		var aberta: bool = Partida.cidades_abertas > i + 1
		cancelas[i].rotation.z = 1.35 if aberta else 0.0
		cancelas[i].get_meta("parede").process_mode = PROCESS_MODE_DISABLED if aberta else PROCESS_MODE_INHERIT


# Uma cerca de varas. As estacas são uma forma só, desenhada muitas vezes de uma vez.
func cerca(de: Vector3, ate: Vector3) -> void:
	var comprimento := de.distance_to(ate)
	var estaca := BoxMesh.new()
	estaca.size = Vector3(0.09, 1.2, 0.09)
	estaca.material = Materiais.madeira(Color("6b4a30"))
	var varas := MultiMesh.new()
	varas.transform_format = MultiMesh.TRANSFORM_3D
	varas.mesh = estaca
	varas.instance_count = int(comprimento / 0.8) + 1
	for n in varas.instance_count:
		var torta := Basis(Vector3.FORWARD, dado.randf_range(-0.09, 0.09)).scaled(Vector3(1, dado.randf_range(0.85, 1.1), 1))
		varas.set_instance_transform(n, Transform3D(torta, de.lerp(ate, 0.8 * n / comprimento) + Vector3.UP * 0.55))
	var todas := MultiMeshInstance3D.new()
	todas.multimesh = varas
	add_child(todas)
	var meio := (de + ate) / 2
	var direcao := ate - de
	var tamanho := Vector3(absf(direcao.x) + 0.2, 6, absf(direcao.z) + 0.2)
	parede(tamanho, meio + Vector3.UP * 3)
	for altura: float in [0.45, 0.9]:
		bloco(Vector3(maxf(tamanho.x - 0.1, 0.06), 0.06, maxf(tamanho.z - 0.1, 0.06)), meio + Vector3.UP * altura, estaca.material)


func limites() -> void:
	var norte := -44.0
	for lado: float in [-1.0, 1.0]:
		# Em pedaços de 59 metros, para o que está longe poder sumir. A cerca acaba onde começa a areia da praia.
		for i in PEDACOS:
			cerca(Vector3(Cidades.LARGURA * lado, 0, norte + 59 * i), Vector3(Cidades.LARGURA * lado, 0, norte + 59 * (i + 1)))
		var fim := norte + 59 * PEDACOS
		parede(Vector3(0.2, 6, Cidades.FIM_DO_MUNDO - fim), Vector3(Cidades.LARGURA * lado, 3, (Cidades.FIM_DO_MUNDO + fim) / 2))
	cerca(Vector3(-Cidades.LARGURA, 0, norte), Vector3(Cidades.LARGURA, 0, norte))
	parede(Vector3(Cidades.LARGURA * 2, 6, 0.4), Vector3(0, 3, Cidades.FIM_DO_MUNDO))


# Capim seco no chão. As plantas grandes ficam em caatinga.gd.
func mato() -> void:
	var folha := PrismMesh.new()
	folha.size = Vector3(0.05, 0.42, 0.02)
	folha.material = Materiais.planta(Color("b59a55"))
	# Faixas de 59 metros: a placa pula as que estão fora da tela ou longe.
	for faixa in PEDACOS:
		capim(folha, -44.0 + 59 * faixa)
	add_child(caatinga)
	caatinga.plantar(ponto_na_faixa, dado)
	# Os cactos que já estavam na vila viram mandacarus e coroas-de-frade.
	for i in vila.get_node("Plantas").get_child_count():
		var antigo: Node3D = vila.get_node("Plantas").get_child(i)
		if antigo.name.begins_with("Cacto"):
			antigo.hide()
			caatinga.plantar_uma(["mandacaru", "xiquexique", "coroa"][i % 3], antigo.global_position)
	for i in Cidades.LISTA.size():
		caatinga.plantar_uma("juazeiro", Cidades.LISTA[i].centro + Vector3(-5.6, 0, 11.6), 0.9)


func capim(folha: Mesh, de: float) -> void:
	var moitas := MultiMesh.new()
	moitas.transform_format = MultiMesh.TRANSFORM_3D
	moitas.mesh = folha
	moitas.instance_count = 560
	var n := 0
	while n < moitas.instance_count:
		var moita := ponto_na_faixa(de, de + 59)
		if moita == Vector3.INF:
			moita = Vector3(50, 0, de + 50)
		if Lugares.na_lavoura(moita):
			moita.y = -20.0
		for k in 8:
			var inclinada := Basis(Vector3(dado.randf_range(-1, 1), 0, dado.randf_range(-1, 1)).normalized(), dado.randf_range(0.1, 0.55))
			var lugar := moita + Vector3(dado.randf_range(-0.16, 0.16), 0.17, dado.randf_range(-0.16, 0.16))
			moitas.set_instance_transform(n, Transform3D(inclinada, lugar))
			n += 1
	var todo := MultiMeshInstance3D.new()
	todo.multimesh = moitas
	todo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	todo.visibility_range_end = LONGE + 30
	add_child(todo)


# O pouso dos cangaceiros, escondido no mato entre a primeira porteira e Pedra Branca.
func acampamento() -> void:
	vila.fogueira(self, ACAMPAMENTO + Vector3(0, 0, -2.6))
	var couro := Materiais.pano(Color("8a6a45"))
	for item: Array in [[-4.6, -4.4, 0.5], [0.4, -6.8, 0.0], [4.9, -4.2, -0.5]]:
		var barraca := Node3D.new()
		barraca.position = ACAMPAMENTO + Vector3(item[0], 0, item[1])
		barraca.rotation.y = item[2]
		add_child(barraca)
		for lado: float in [-1.0, 1.0]:
			var pano := bloco(Vector3(0.05, 2.3, 2.6), Vector3(0.72 * lado, 0.85, 0), couro, false, barraca)
			pano.rotation.z = 0.68 * lado
		bloco(Vector3(0.08, 0.08, 2.9), Vector3(0, 1.72, 0), Materiais.madeira(Color("5a3f2a")), false, barraca)
	for x: float in [-2.6, 2.6]:
		bloco(Vector3(1.5, 0.3, 0.32), ACAMPAMENTO + Vector3(x, 0.15, -1.9), Materiais.madeira(Color("6b4a30")), true)


# Objetos da física, encostados nas casas. Os de barro quebram.
func soltos() -> void:
	for i in Cidades.LISTA.size():
		for item: Array in [["barril", -4.9, 6.6], ["barril", -4.6, 7.4], ["caixote", 4.6, 5.9], ["caixote", 4.6, 6.5], ["pote", 4.2, 7.3],
				["pote", 3.9, 7.7], ["pote", -4.7, -0.6], ["pote", -4.4, -8.0], ["pedra", 1.2, 3.2], ["pedra", -2.6, -11.0], ["caixote", -4.6, -15.6], ["pote", -4.6, -15.0]]:
			var solto := ObjetoSolto.new()
			solto.tipo = item[0]
			var altura: float = ObjetoSolto.TIPOS[item[0]].altura / 2
			solto.position = Cidades.LISTA[i].centro + Vector3(item[1], altura + 0.01, item[2])
			vila.get_node("Soltos").add_child(solto)
		# Um caixote em cima dos outros dois: empurre e veja cair.
		var de_cima := ObjetoSolto.new()
		de_cima.tipo = "caixote"
		de_cima.position = Cidades.LISTA[i].centro + Vector3(4.6, 0.77, 6.2)
		vila.get_node("Soltos").add_child(de_cima)


# Sorteia até achar um ponto longe da estrada e das casas. Depois de 200 tentativas desiste, e quem chamou recebe INF.
func ponto_na_faixa(de: float, ate: float) -> Vector3:
	for tentativa in 200:
		var ponto := Vector3(dado.randf_range(2 - Cidades.LARGURA, Cidades.LARGURA - 2), 0, dado.randf_range(de, ate))
		var cidade_perto: Vector3 = Cidades.LISTA[Cidades.onde_estou(ponto.z)].centro
		var perto_de_casa := absf(ponto.z - cidade_perto.z + 3) < 28 and absf(ponto.x) < (31.0 if cidade_perto == Vector3.ZERO else 12.0)
		var no_palco := ponto.distance_to(ACAMPAMENTO) < 9 or ponto.distance_to(Vector3(-14, 0, -34)) < 8 or ponto.distance_to(Vector3(0, 0, 30)) < 6 or ponto.distance_to(Vector3(13, 0, 30)) < 9 or ponto.distance_to(Vector3(-14, 0, 28)) < 9
		if absf(ponto.x) > 4 and not perto_de_casa and not no_palco and Lugares.livre(ponto) and Comercio.livre(ponto) and Mesas.livre(ponto):
			return ponto
	return Vector3.INF


# --- O que cada cidade tem de seu ------------------------------------------

func pedra_branca(lugar: Vector3) -> void:
	for item: Array in [[Vector3(0, 1, 0), Vector3(9, 13, 8)], [Vector3(5, 0, 5), Vector3(5, 6, 5)], [Vector3(-3, 0, -6), Vector3(6, 7, 6)]]:
		var forma := SphereMesh.new()
		forma.radius = 0.5
		forma.height = 1.0
		forma.radial_segments = 9
		forma.rings = 5
		var rocha := MeshInstance3D.new()
		rocha.mesh = forma
		rocha.material_override = Materiais.cal(Color("ece8df"))
		rocha.name = "RochaBranca%d" % int(item[1].y)
		rocha.position = lugar + item[0]
		rocha.scale = item[1]
		if Serras.detalhe > 1:
			rocha.mesh = pedregulho(item[1].y)
			rocha.scale = Vector3.ONE
			rocha.position.y = 0.0
		rocha.rotation.y = item[1].x
		add_child(rocha)
		parede(item[1] * 0.75, rocha.position)


# Um bloco de granito no lugar da bola: a mesma conta das serras, em tamanho de casa.
func pedregulho(alto: float) -> ArrayMesh:
	var ruido := FastNoiseLite.new()
	ruido.seed = int(alto)
	ruido.frequency = 0.07
	ruido.fractal_octaves = 3
	return serras.malha([Vector3.ZERO, Vector2(alto * 0.5, alto * 0.45), alto * 0.62, 3.4, 1.0], ruido)


func mina(lugar: Vector3) -> void:
	var madeira := Materiais.madeira(Color("5a3f2a"))
	for x: float in [-1.6, 1.6]:
		for z: float in [-1.6, 1.6]:
			bloco(Vector3(0.24, 8, 0.24), lugar + Vector3(x, 4, z), madeira, true)
	for y: float in [2.5, 5.0, 7.8]:
		bloco(Vector3(3.6, 0.16, 0.16), lugar + Vector3(0, y, 1.6), madeira)
		bloco(Vector3(3.6, 0.16, 0.16), lugar + Vector3(0, y, -1.6), madeira)
	var roda := CylinderMesh.new()
	roda.top_radius = 1.0
	roda.bottom_radius = 1.0
	roda.height = 0.2
	var no_alto := MeshInstance3D.new()
	no_alto.mesh = roda
	no_alto.material_override = Materiais.madeira(Color("3a3430"))
	no_alto.position = lugar + Vector3(0, 8.4, 0)
	no_alto.rotation.x = PI / 2
	add_child(no_alto)
	for i in 3:
		var monte := SphereMesh.new()
		monte.radius = 2.2 - 0.4 * i
		monte.height = 2.4 - 0.4 * i
		var terra := MeshInstance3D.new()
		terra.mesh = monte
		terra.material_override = Materiais.areia(Color("d8a03c"))
		terra.position = lugar + Vector3(-4, 0, 5.0 - 4 * i)
		add_child(terra)
