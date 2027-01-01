extends Node3D
# O que a política constrói: a Câmara, as casas-grandes dos coronéis e o que cada governo levanta na vila.
# A Câmara e as casas ficam. O resto é desmontado e refeito quando a cadeira muda de dono.

const Lugares = preload("res://regras/lugares.gd")
const Materiais = preload("res://vila/materiais.gd")
const Plantas = preload("res://vila/plantas.gd")
const Cavalo = preload("res://vila/cavalo.gd")
const Pessoa = preload("res://vila/pessoa.tscn")
const Aparencia = preload("res://vila/aparencia.gd")
const PATIO := Vector3(31, 0, -31.5)  # a frente da Câmara
const CAIXOTE := Vector3(29.0, 0, -29.6)
const BRONZE := Color("7a5a30")

var vila: Node3D
var mapa: Node3D
var textos: Dictionary
var porta := Node3D.new()  # aonde ir para entrar na Câmara
var janela := Node3D.new()  # e de onde se escuta
var luz := MeshInstance3D.new()  # o vidro aceso das noites de reunião
var bandeira: MeshInstance3D
var obra: Node3D  # o que o governo de agora levantou
var campanha: Node3D  # cartazes, caixote e bode
var lampioes := StandardMaterial3D.new()


func comecar(dona: Node3D, frases: Dictionary) -> void:
	vila = dona
	mapa = vila.get_node("Mapa")
	textos = frases
	camara()
	for quem: String in Lugares.CASAS_GRANDES:
		casa_grande(quem)
	mudou_o_governo()
	mudou_a_campanha()


func lugar_novo(nome: String, onde: Vector3, giro := 0.0) -> Node3D:
	var lugar := Node3D.new()
	lugar.name = nome
	lugar.position = onde
	lugar.rotation.y = giro
	add_child(lugar)
	return lugar


# --- O que fica --------------------------------------------------------------

func camara() -> void:
	var lugar := lugar_novo("Camara", Lugares.PODER.camara.centro)
	var cal := Materiais.cal(Color("ece2c8"))
	var barra := Materiais.cal(Color("7a4030"))
	var madeira := Materiais.madeira(Color("3f5a4a"))
	mapa.bloco(Vector3(9, 4.4, 6), Vector3(0, 2.2, 0), cal, true, lugar)
	mapa.bloco(Vector3(9.12, 0.7, 6.12), Vector3(0, 0.35, 0), barra, false, lugar)
	mapa.bloco(Vector3(9.5, 0.22, 6.5), Vector3(0, 4.5, 0), barra, false, lugar)
	mapa.alem.telhado(Vector3(9.9, 1.5, 6.9), Vector3(0, 5.35, 0), lugar)
	# O alpendre: quatro colunas, porque três ficaria feio e cinco ficaria caro.
	mapa.bloco(Vector3(6.4, 0.18, 2.0), Vector3(0, 0.09, 3.9), barra, false, lugar)
	mapa.bloco(Vector3(6.6, 0.3, 2.1), Vector3(0, 3.5, 3.95), cal, false, lugar)
	for x: float in [-2.9, -1.2, 1.2, 2.9]:
		mapa.alem.forma(mapa.alem.cilindro(0.17, 3.3, 0.13), Vector3(x, 1.75, 4.7), cal, lugar)
		mapa.parede(Vector3(0.3, 3, 0.3), Vector3(x, 1.5, 4.7), lugar)
	mapa.bloco(Vector3(1.5, 2.6, 0.1), Vector3(0, 1.45, 3.03), madeira, false, lugar)
	for x: float in [-3.4, -2.0, 2.0, 3.4]:
		mapa.bloco(Vector3(0.95, 1.5, 0.08), Vector3(x, 2.1, 3.03), madeira, false, lugar)
	for z: float in [-1.6, 1.6]:
		mapa.bloco(Vector3(0.08, 1.5, 0.95), Vector3(-4.53, 2.1, z), madeira, false, lugar)
	mapa.bloco(Vector3(0.08, 1.7, 1.25), Vector3(4.52, 2.0, 0), madeira, false, lugar)
	mapa.bloco(Vector3(0.08, 4.4, 0.08), Vector3(3.6, 6.4, 2.6), Materiais.madeira(Color("6b4a30")), false, lugar)
	mapa.juntar(lugar)
	mapa.estrada(Vector3(-5, 0.007, 6.4), Vector2(15, 3.4), lugar)  # o caminho desde a rua de trás
	vila.comercio.placa(lugar, textos.camara.placa, Vector3(0, 3.5, 5.03), 1.25)
	bandeira = mapa.bloco(Vector3(0.03, 0.9, 1.4), Vector3(3.6, 8.0, 3.35), Materiais.pano(Color("d8c8a0")), false, lugar)
	luz = mapa.bloco(Vector3(0.05, 1.4, 0.95), Vector3(4.57, 2.0, 0), brilho(Color("ffc76a"), 2.2), false, lugar)
	luz.hide()
	porta.position = Vector3(0, 0, 3.9)
	janela.position = Vector3(5.3, 0, 0)
	lugar.add_child(porta)
	lugar.add_child(janela)
	mapa.so_de_perto(lugar)


static func brilho(cor: Color, forca: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = cor
	material.emission_enabled = true
	material.emission = cor
	material.emission_energy_multiplier = forca
	return material


# Cada casa conta quem mora nela antes de a porta abrir.
func casa_grande(quem: String) -> void:
	var ficha: Dictionary = Lugares.CASAS_GRANDES[quem]
	var lugar := lugar_novo("Casa" + quem, ficha.centro, ficha.giro)
	var cor := Color(textos.candidatos[quem].cor)
	var cal := Materiais.cal(Color("eee6d2"))
	var madeira := Materiais.madeira(cor.darkened(0.2))
	mapa.bloco(Vector3(10, 3.8, 6), Vector3(0, 1.9, 0), cal, true, lugar)
	mapa.bloco(Vector3(10.1, 0.6, 6.1), Vector3(0, 0.3, 0), madeira, false, lugar)
	mapa.alem.telhado(Vector3(11.2, 2.0, 7.4), Vector3(0, 4.8, 0), lugar)
	mapa.bloco(Vector3(10.4, 0.16, 2.6), Vector3(0, 0.08, 4.2), Materiais.madeira(Color("7a5638")), false, lugar)
	var aba: MeshInstance3D = mapa.bloco(Vector3(10.8, 0.12, 2.9), Vector3(0, 3.1, 4.3), Materiais.telha(), false, lugar)
	aba.rotation.x = 0.2
	for x: float in [-4.8, -2.4, 2.4, 4.8]:
		mapa.bloco(Vector3(0.2, 2.9, 0.2), Vector3(x, 1.45, 5.3), madeira, true, lugar)
	mapa.bloco(Vector3(1.3, 2.4, 0.1), Vector3(0, 1.3, 3.03), madeira, false, lugar)
	for x: float in [-3.6, -2.0, 2.0, 3.6]:
		mapa.bloco(Vector3(0.9, 1.2, 0.08), Vector3(x, 1.9, 3.03), madeira, false, lugar)
	match quem:
		"Teodorico":  # flores demais
			var flores: Array[Transform3D] = []
			for i in 44:
				flores.append(mapa.alem.reto(-4.9 + 0.44 * (i % 22) + (0.25 if i >= 22 else 0.0), 0.45, 6.2 + 0.35 * (i / 22), i))
			mapa.bloco(Vector3(10, 0.3, 1.1), Vector3(0, 0.15, 6.4), Materiais.areia(Color("5a4030")), false, lugar)
			var flor := SphereMesh.new()
			flor.radius = 0.11
			flor.height = 0.2
			flor.radial_segments = 7
			flor.rings = 4
			mapa.alem.varias(flor, Materiais.pano(Color("f4eee6")), flores, lugar)
		"Hermengarda":  # a cadeira do finado, de frente para a estrada, e as velas
			mapa.bloco(Vector3(0.7, 0.1, 0.7), Vector3(-3.4, 0.65, 4.4), madeira, false, lugar)
			mapa.bloco(Vector3(0.7, 1.1, 0.1), Vector3(-3.4, 1.2, 4.1), madeira, false, lugar)
			mapa.bloco(Vector3(0.6, 0.5, 0.6), Vector3(-3.4, 0.4, 4.4), madeira, false, lugar)
			for i in 5:
				mapa.bloco(Vector3(0.07, 0.24, 0.07), Vector3(-4.2 + 0.4 * i, 0.3, 5.1), brilho(Color("fff0c0"), 0.9), false, lugar)
		"Florencio":  # o lampião e a ponta de uma ponte que ainda não atravessa nada
			mapa.alem.forma(mapa.alem.cilindro(0.09, 3.0, 0.05), Vector3(-6.2, 1.5, 5.4), madeira, lugar)
			mapa.bloco(Vector3(0.36, 0.5, 0.36), Vector3(-6.2, 3.2, 5.4), brilho(Color("ffe2a0"), 1.2), false, lugar)
			for i in 6:
				mapa.bloco(Vector3(2.0, 0.12, 0.42), Vector3(6.8, 0.5 + 0.16 * i, 5.4 - 0.5 * i), Materiais.madeira(Color("8a643f")), false, lugar)
	mapa.juntar(lugar)
	vila.comercio.placa(lugar, textos.candidatos[quem].curto.to_upper(), Vector3(0, 2.75, 5.8), 0.8)
	mapa.so_de_perto(lugar)


# --- O que muda com o governo ------------------------------------------------

func mudou_o_governo() -> void:
	if obra:
		obra.queue_free()
	var quem: String = Partida.politica.governo
	obra = lugar_novo("Obra", Vector3.ZERO)
	bandeira.visible = quem != ""
	if quem == "":
		return
	var cor := Color(textos.candidatos[quem].cor)
	bandeira.material_override = Materiais.pano(cor)
	var largo := Node3D.new()
	largo.position = Lugares.PODER.obra.centro
	obra.add_child(largo)
	match quem:
		"Honorio": posto(largo)
		"Teodorico": gado(largo)
		"Hermengarda": estatua(largo)
		"Florencio": coreto(largo)
		"Barao": chafariz(largo)
		"Bento": posto_de_saude(largo)
	mapa.so_de_perto(obra)
	varal(-9.0, cor, obra)


func guarda(onde: Vector3, giro: float, semente: int, pai: Node3D) -> void:
	var novo := Pessoa.instantiate()
	Aparencia.vestir(novo, "o guarda", {}, semente)
	novo.position = onde
	novo.rotation.y = giro
	pai.add_child(novo)
	novo.ficar_na_rua("o guarda")


func posto(largo: Node3D) -> void:
	mapa.alem.casinha(largo, Vector3(0, 0, -1.0), 0.0, Color("d8cbb0"), Color("7a1f24"), Vector3(4, 2.7, 3))
	for i in 5:  # as grades
		mapa.bloco(Vector3(0.05, 1.0, 0.05), Vector3(1.1 + 0.16 * i, 1.6, 0.6), Materiais.cal(Color("2a2a2e")), false, largo)
	guarda(Vector3(1.9, 0, 1.6), 0.0, 81, largo)
	# O guarda do poço, a cadeira que ele ganhou e a tábua com o preço da água.
	var poco: Vector3 = vila.get_node("Poco").global_position
	guarda(poco + Vector3(-1.5, 0, 0.9), PI / 2, 82, obra)
	mapa.bloco(Vector3(0.42, 0.45, 0.42), poco + Vector3(-1.9, 0.22, 0.2), Materiais.madeira(Color("7a4a2e")), false, obra)
	mapa.bloco(Vector3(0.08, 1.5, 0.08), poco + Vector3(-1.2, 0.75, -1.1), Materiais.madeira(Color("6b4a30")), false, obra)
	vila.comercio.placa(obra, textos.placas.agua, poco + Vector3(-1.2, 1.6, -1.05), 0.42)


func gado(largo: Node3D) -> void:
	var madeira := Materiais.madeira(Color("6b4a30"))
	for lado: float in [-1.0, 1.0]:
		for y: float in [0.5, 1.0]:
			mapa.bloco(Vector3(7, 0.09, 0.09), Vector3(0, y, 2.6 * lado), madeira, false, largo)
			mapa.bloco(Vector3(0.09, 0.09, 5.2), Vector3(3.5 * lado, y, 0), madeira, false, largo)
		mapa.parede(Vector3(7, 2, 0.2), Vector3(0, 1, 2.6 * lado), largo)
		mapa.parede(Vector3(0.2, 2, 5.2), Vector3(3.5 * lado, 1, 0), largo)
		for x: float in [-3.5, -1.2, 1.2, 3.5]:
			mapa.bloco(Vector3(0.14, 1.3, 0.14), Vector3(x, 0.65, 2.6 * lado), madeira, false, largo)
	mapa.juntar(largo)
	var pelos: Array[String] = ["c9b79a", "8a5f42", "e8dcc4", "5a4030"]
	for i in 4:
		var boi := Cavalo.bode(Color(pelos[i]))
		boi.scale = Vector3(1.05, 0.9, 0.95)
		boi.position = Vector3(-2.2 + 1.5 * i, 0, 0.7 if i % 2 else -0.6)
		boi.rotation.y = 0.7 * i - 1.0
		largo.add_child(boi)
		boi.pescoco.scale = Vector3(1.4, 0.7, 0.95)


# Um boneco da vila, duas vezes e meia maior, com uma tinta só.
func estatua(largo: Node3D) -> void:
	var pedra := Materiais.cal(Color("b8b0a0"))
	mapa.bloco(Vector3(3.4, 0.4, 3.4), Vector3(0, 0.2, 0), pedra, true, largo)
	mapa.bloco(Vector3(2.0, 1.6, 2.0), Vector3(0, 1.2, 0), pedra, true, largo)
	var finado := Pessoa.instantiate()
	Aparencia.vestir(finado, "o finado", {"usa_chapeu": true, "chapeu": "feltro", "bigode": true, "porte": 1.2, "usa_saia": false, "idade": "velho", "pecas": ["paleto", "gravata"]}, 1867)
	finado.position = Vector3(0, 2.0, 0)
	finado.scale = Vector3.ONE * 1.9
	largo.add_child(finado)
	finado.process_mode = Node.PROCESS_MODE_DISABLED
	finado.get_node("%BracoD").rotation_degrees = Vector3(-88, 0, 0)  # aponta para a mina, isto é, para o lado errado
	var bronze := StandardMaterial3D.new()
	bronze.albedo_color = BRONZE
	bronze.metallic = 0.6
	bronze.roughness = 0.45
	banhar.call_deferred(finado, bronze)  # o corpo só fica pronto no fim do quadro
	vila.comercio.placa(largo, textos.placas.finado, Vector3(0, 1.3, 1.03), 0.52)
	for i in 6:
		mapa.bloco(Vector3(0.08, 0.26, 0.08), Vector3(-1.4 + 0.56 * i, 0.53, 1.5), brilho(Color("fff0c0"), 1.0), false, largo)


func banhar(finado: Node3D, bronze: Material) -> void:
	for parte: MeshInstance3D in finado.find_children("*", "MeshInstance3D", true, false):
		parte.material_override = bronze


func coreto(largo: Node3D) -> void:
	var ferro := Materiais.cal(Color("2f5a60"))
	mapa.alem.forma(mapa.alem.cilindro(2.6, 0.7), Vector3(0, 0.35, 0), Materiais.cal(Color("e6dcc2")), largo)
	mapa.parede(Vector3(3.8, 0.7, 3.8), Vector3(0, 0.35, 0), largo)
	for i in 8:
		var a := TAU * i / 8
		mapa.alem.forma(mapa.alem.cilindro(0.07, 2.6), Vector3(cos(a) * 2.3, 2.0, sin(a) * 2.3), ferro, largo)
	mapa.alem.forma(mapa.alem.cilindro(2.9, 1.3, 0.12), Vector3(0, 3.9, 0), Materiais.telha(), largo)
	mapa.juntar(largo)
	# Seis lampiões na rua principal. O vidro só acende de noite, em vila/politica.gd.
	var hastes: Array[Transform3D] = []
	var vidros: Array[Transform3D] = []
	for z: float in [-19.0, -4.6, 9.0]:
		for lado: float in [-1.0, 1.0]:
			hastes.append(mapa.alem.reto(4.7 * lado, 1.5, z))
			vidros.append(mapa.alem.reto(4.7 * lado, 3.2, z))
	mapa.alem.varias(mapa.alem.cilindro(0.08, 3.0, 0.05), ferro, hastes, obra)
	lampioes.albedo_color = Color("f4e6c0")
	lampioes.emission_enabled = true
	lampioes.emission = Color("ffcf86")
	mapa.alem.varias(mapa.alem.caixa(Vector3(0.32, 0.46, 0.32)), lampioes, vidros, obra)
	for z: float in [-19.0, 9.0]:  # só duas luzes de verdade: o resto é o brilho do vidro
		var clara := OmniLight3D.new()
		clara.name = "Lampiao"
		clara.position = Vector3(0, 3.6, z)
		clara.light_color = Color("ffcf86")
		clara.omni_range = 12.0
		clara.distance_fade_enabled = true
		clara.distance_fade_begin = 40.0
		clara.add_to_group("lampioes")
		clara.hide()
		obra.add_child(clara)


func chafariz(largo: Node3D) -> void:
	var pedra := Materiais.cal(Color("cfc6b2"))
	mapa.alem.forma(mapa.alem.cilindro(2.2, 0.6), Vector3(0, 0.3, 0), pedra, largo)
	mapa.parede(Vector3(3.6, 1.0, 3.6), Vector3(0, 0.5, 0), largo)
	mapa.alem.forma(mapa.alem.cilindro(1.95, 0.05), Vector3(0, 0.62, 0), mapa.alem.agua(Color("5f9fa8")), largo)
	mapa.alem.forma(mapa.alem.cilindro(0.22, 1.7, 0.16), Vector3(0, 0.95, 0), pedra, largo)
	mapa.alem.forma(mapa.alem.cilindro(0.3, 0.25, 0.8), Vector3(0, 1.85, 0), pedra, largo)
	var jorro := CPUParticles3D.new()
	jorro.amount = 40
	jorro.lifetime = 0.9
	jorro.direction = Vector3.UP
	jorro.spread = 28.0
	jorro.initial_velocity_min = 2.0
	jorro.initial_velocity_max = 2.8
	var gota := BoxMesh.new()
	gota.size = Vector3(0.05, 0.05, 0.05)
	gota.material = brilho(Color("cfeaf0"), 0.3)
	jorro.mesh = gota
	jorro.position.y = 2.0
	jorro.visibility_range_end = 45.0
	largo.add_child(jorro)
	bode(Vector3(2.9, 0, 1.4), -0.8, largo)


# Uma casa branca com a cruz vermelha, um banco comprido e quem espera nele.
func posto_de_saude(largo: Node3D) -> void:
	var vermelho := Materiais.cal(Color("b3322c"))
	var madeira := Materiais.madeira(Color("7a5638"))
	mapa.alem.casinha(largo, Vector3(0, 0, -1.0), 0.0, Color("f2ecdc"), Color("b3322c"), Vector3(4.6, 2.8, 3))
	mapa.bloco(Vector3(0.24, 0.8, 0.06), Vector3(1.6, 1.9, 0.56), vermelho, false, largo)
	mapa.bloco(Vector3(0.8, 0.24, 0.06), Vector3(1.6, 1.9, 0.56), vermelho, false, largo)
	mapa.bloco(Vector3(2.2, 0.08, 0.4), Vector3(-1.9, 0.45, 1.6), madeira, true, largo)
	for x: float in [-2.8, -1.0]:
		mapa.bloco(Vector3(0.1, 0.45, 0.34), Vector3(x, 0.22, 1.6), madeira, false, largo)
	vila.comercio.placa(largo, textos.placas.saude, Vector3(0, 2.75, 0.75), 0.6)
	for i in 2:
		var alguem := Pessoa.instantiate()
		Aparencia.vestir(alguem, "quem espera %d" % i, {"usa_saia": i == 0}, 740 + i)
		alguem.position = Vector3(1.0 + 0.9 * i, 0, 1.9)
		alguem.rotation.y = PI - 0.4 * i
		largo.add_child(alguem)
		alguem.ficar_na_rua()


func bode(onde: Vector3, giro: float, pai: Node3D) -> void:
	var barao := Cavalo.bode(Color("e4dccb"))
	barao.position = onde
	barao.rotation.y = giro
	pai.add_child(barao)


# --- A campanha --------------------------------------------------------------

func mudou_a_campanha() -> void:
	if campanha:
		campanha.queue_free()
	campanha = lugar_novo("Campanha", Vector3.ZERO)
	if not Partida.Politica.em_campanha(Partida):
		return
	var madeira := Materiais.madeira(Color("8a643f"))
	mapa.bloco(Vector3(1.1, 0.4, 0.9), CAIXOTE + Vector3(0, 0.2, 0), madeira, true, campanha)
	var lista: Array[String] = Partida.Politica.candidatos(Partida)
	if Partida.politica.apoio:  # o cartaz do seu candidato fica na sua porta
		cartaz(Partida.politica.apoio, Vector3(1.9, 0, -18.3), -PI / 2)
	for i in lista.size():
		cartaz(lista[i], Vector3([23.0, 25.0, 37.2, 39.1, 41.0, 42.9][i], 0, -28.6), 0.0)
		if i == 5:
			continue  # na rua, o sexto cartaz cairia em cima do livro da vila
		cartaz(lista[i], Vector3(4.9 if i % 2 else -4.9, 0, 13.0 - 7.5 * i), -PI / 2 if i % 2 else PI / 2)
	if Partida.politica.bode:
		bode(Vector3(26.6, 0, -30.6), 0.6, campanha)
	varal(3.0, Color(textos.candidatos[Partida.politica.apoio].cor) if Partida.politica.apoio else Color("d8c8a0"), campanha)
	mapa.so_de_perto(campanha)


func cartaz(quem: String, onde: Vector3, giro: float) -> void:
	var lugar := Node3D.new()
	lugar.position = onde
	lugar.rotation.y = giro
	campanha.add_child(lugar)
	mapa.bloco(Vector3(0.09, 1.9, 0.09), Vector3(0, 0.95, -0.04), Materiais.madeira(Color("6b4a30")), false, lugar)
	mapa.bloco(Vector3(1.1, 1.3, 0.04), Vector3(0, 1.5, 0.02), Materiais.pano(Color("efe2c0")), false, lugar)
	mapa.bloco(Vector3(1.1, 0.34, 0.05), Vector3(0, 1.98, 0.03), Materiais.pano(Color(textos.candidatos[quem].cor)), false, lugar)
	for linha: Array in [[textos.candidatos[quem].curto, 1.98, 46, Color("f7ecd2")], [textos.candidatos[quem].lema, 1.45, 30, Color("2a1f17")]]:
		var letra := Label3D.new()
		letra.text = linha[0]
		letra.font_size = linha[2]
		letra.pixel_size = 0.004
		letra.outline_size = 0
		letra.modulate = linha[3]
		letra.autowrap_mode = TextServer.AUTOWRAP_WORD
		letra.width = 250
		letra.position = Vector3(0, linha[1], 0.065)
		letra.visibility_range_end = 25.0
		lugar.add_child(letra)


# Um fio de bandeirinhas atravessado na rua. Todas são uma forma só: um pedido à placa de vídeo.
func varal(z: float, cor: Color, pai: Node3D) -> void:
	var forma := PrismMesh.new()
	forma.size = Vector3(0.2, 0.24, 0.01)
	var todas := MultiMesh.new()
	todas.transform_format = MultiMesh.TRANSFORM_3D
	todas.use_colors = true
	todas.mesh = forma
	todas.instance_count = 26
	for i in todas.instance_count:
		var t := i / float(todas.instance_count - 1)
		# A barriga do fio: uma parábola, funda no meio e zero nas pontas.
		var y := 4.3 - 0.7 * (1.0 - pow(2.0 * t - 1.0, 2.0))
		todas.set_instance_transform(i, Transform3D(Basis(Vector3.BACK, PI), Vector3(lerpf(-5.2, 5.2, t), y, z)))
		todas.set_instance_color(i, cor if i % 2 else Color("efe2c0"))
	var fio := MultiMeshInstance3D.new()
	fio.multimesh = todas
	fio.material_override = Plantas.tinta(Color.WHITE)
	fio.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fio.visibility_range_end = 70.0
	pai.add_child(fio)


# De noite acendem os lampiões e, se há reunião, a janela da Câmara.
func iluminar(noite: bool, reuniao: bool) -> void:
	luz.visible = noite and reuniao
	lampioes.emission_energy_multiplier = 2.4 if noite else 0.0
	for clara: OmniLight3D in get_tree().get_nodes_in_group("lampioes"):
		clara.visible = noite
