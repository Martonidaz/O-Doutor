extends Node3D
# O trem: os trilhos, as estações, a locomotiva que vai e volta e a viagem do médico.
# Horários, preços e contas estão em regras/trem.gd. Os textos, em textos/trem.json.

const Regras = preload("res://regras/trem.gd")
const Posse = preload("res://regras/posse.gd")
const Cidades = preload("res://regras/cidades.gd")
const Lugares = preload("res://regras/lugares.gd")
const Materiais = preload("res://vila/materiais.gd")
const Pessoa = preload("res://vila/pessoa.tscn")
const Aparencia = preload("res://vila/aparencia.gd")
const BANCO := Vector3(-0.55, 0.92, 0)  # o assento, a partir do meio do vagão aberto
const OUVE := 90.0  # metros
const NOS_TRILHOS := 1.5  # metros do meio da linha
const DANO := 45

var vila: Node3D
var textos: Dictionary
var chefes: Array[Node3D] = []  # um por estação. Nulo onde ainda não há trilho
var trem := Node3D.new()
var vagao := Node3D.new()  # o aberto, onde se viaja
var rodas: Array[Node3D] = []
var fumaca := CPUParticles3D.new()
var bufo := AudioStreamPlayer3D.new()
var de := 2
var para := 1
var andado := 0.0  # segundos desde que saiu
var parado := 0.0  # segundos que faltam na estação
var viajando := false
var atropelou := false


func comecar(dona: Node3D) -> void:
	vila = dona
	textos = JSON.parse_string(FileAccess.get_file_as_string("res://textos/trem.json"))
	trilhos()
	for i in Regras.ESTACOES.size():
		chefes.append(estacao(i) if Regras.funciona(i, Partida) else null)
	add_child(trem)
	locomotiva()
	tender()
	vagao_aberto()
	vila.get_node("Mapa").so_de_perto(self)
	bufo.stream = Som.carregar("trem_anda", true)
	bufo.bus = "Efeitos"
	bufo.unit_size = 14.0
	bufo.max_distance = OUVE
	trem.add_child(bufo)
	parado = Regras.PARADA
	trem.position = Vector3(Regras.TRILHO, 0, Regras.ESTACOES[de].z)


# --- Montar ------------------------------------------------------------------

func bloco(tamanho: Vector3, onde: Vector3, cor: Color, pai: Node3D, solido := false) -> MeshInstance3D:
	return vila.get_node("Mapa").bloco(tamanho, onde, Materiais.madeira(cor), solido, pai)


func ferro(cor := Color("26262a")) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = cor
	material.metallic = 0.5
	material.roughness = 0.45
	return material


func tubo(raio: float, comprido: float, onde: Vector3, pai: Node3D, material: Material, graus := Vector3.ZERO) -> MeshInstance3D:
	var forma := CylinderMesh.new()
	forma.top_radius = raio
	forma.bottom_radius = raio
	forma.height = comprido
	forma.radial_segments = 16
	forma.rings = 1
	var novo := MeshInstance3D.new()
	novo.mesh = forma
	novo.material_override = material
	novo.position = onde
	novo.rotation_degrees = graus
	pai.add_child(novo)
	return novo


func comeco_da_linha() -> float:
	return Regras.ESTACOES[0 if Regras.funciona(0, Partida) else 1].z - 8.0


func trilhos() -> void:
	var fim: float = Regras.ESTACOES[2].z + 9.0
	var comprido := fim - comeco_da_linha()
	var meio := (fim + comeco_da_linha()) / 2
	var trilho := ferro(Color("5a5550"))
	# Pedaços curtos: a placa de vídeo só desenha os que estão perto.
	for i in ceili(comprido / 20.0):
		var z := minf(comeco_da_linha() + 20.0 * i + 10.0, fim - 10.0)
		for lado: float in [-0.7, 0.7]:
			vila.get_node("Mapa").bloco(Vector3(0.08, 0.12, 20), Vector3(Regras.TRILHO + lado, 0.12, z), trilho, false, self)
	var dormente := BoxMesh.new()
	dormente.size = Vector3(2.2, 0.1, 0.26)
	var onde: Array[Transform3D] = []
	for i in floori(comprido / 1.1):
		onde.append(Transform3D(Basis.IDENTITY, Vector3(0, 0, comeco_da_linha() - meio + 1.1 * i)))
	var fila: MultiMeshInstance3D = vila.get_node("Mapa").alem.varias(dormente, Materiais.madeira(Color("4a3626")), onde, self)
	fila.position = Vector3(Regras.TRILHO, 0.05, meio)
	fila.visibility_range_end = 0.0  # é uma peça só, comprida: medida até o meio, ela sumiria na ponta
	bloco(Vector3(3.0, 0.1, Lugares.MARGEM * 2 + 3), Vector3(Regras.TRILHO, 0.02, Lugares.RIO), Color("6b4a30"), self)  # a ponte


# A plataforma, a casinha com o nome da cidade e o chefe da estação.
func estacao(i: int) -> Node3D:
	var ficha: Dictionary = Regras.ESTACOES[i]
	var lugar := Node3D.new()
	lugar.name = "Estacao%d" % i
	lugar.position = Vector3(Regras.TRILHO, 0, ficha.z)
	add_child(lugar)
	bloco(Vector3(2.6, 0.1, 13), Vector3(-2.7, 0.05, 0), Color("a08a68"), lugar)
	vila.get_node("Mapa").bloco(Vector3(3.0, 2.8, 4.4), Vector3(-5.6, 1.4, -2.2), Materiais.cal(Color("c98f5a")), true, lugar)
	bloco(Vector3(4.6, 0.12, 5.4), Vector3(-5.0, 2.9, -2.2), Color("7a3f2c"), lugar)
	for z: float in [-4.6, 0.2]:
		bloco(Vector3(0.12, 2.8, 0.12), Vector3(-2.9, 1.4, z), Color("4d6b57"), lugar)
	bloco(Vector3(0.08, 2.0, 0.9), Vector3(-4.08, 1.0, -1.4), Color("4d6b57"), lugar)
	bloco(Vector3(0.1, 0.6, 3.4), Vector3(-4.0, 2.45, -2.2), Color("f1e6cc"), lugar)
	var placa := Label3D.new()
	placa.text = Cidades.LISTA[ficha.cidade].nome
	placa.font_size = 64
	placa.pixel_size = 0.0055
	placa.modulate = Color("3a2a1e")
	placa.outline_size = 0
	placa.position = Vector3(-3.93, 2.45, -2.2)
	placa.rotation.y = PI / 2
	lugar.add_child(placa)
	var chefe := Pessoa.instantiate()
	Aparencia.vestir(chefe, "chefe da estação", {"usa_saia": false, "idade": "adulto", "cor_roupa": "2c3a4f", "cor_calca": "232a38", "usa_chapeu": true}, i)
	chefe.position = Vector3(-3.2, 0.1, 1.6)
	chefe.rotation.y = -PI / 2
	lugar.add_child(chefe)
	chefe.ficar_na_rua()
	return chefe


# Uma roda gira o que andou dividido pelo raio, como a da carroça.
func roda(raio: float, onde: Vector3, pai: Node3D) -> void:
	for lado: float in [-1.0, 1.0]:
		var eixo := Node3D.new()
		eixo.position = onde + Vector3(0.72 * lado, 0, 0)
		eixo.set_meta("raio", raio)
		pai.add_child(eixo)
		rodas.append(eixo)
		tubo(raio, 0.12, Vector3.ZERO, eixo, ferro(Color("7a2a22")), Vector3(0, 0, 90))
		tubo(raio * 0.28, 0.16, Vector3(0, raio * 0.5, 0), eixo, ferro(Color("c9b27a")), Vector3(0, 0, 90))


func locomotiva() -> void:
	var frente := Node3D.new()
	frente.position.z = 4.6
	trem.add_child(frente)
	var preto := ferro()
	var latao := ferro(Color("b8923f"))
	tubo(0.62, 3.4, Vector3(0, 1.55, 0.9), frente, preto, Vector3(90, 0, 0))
	for z: float in [-0.3, 0.9, 2.1]:
		tubo(0.64, 0.08, Vector3(0, 1.55, z), frente, latao, Vector3(90, 0, 0))
	tubo(0.17, 1.0, Vector3(0, 2.55, 2.1), frente, preto)
	tubo(0.34, 0.32, Vector3(0, 3.1, 2.1), frente, preto)  # a chaminé em balão segura as fagulhas
	tubo(0.24, 0.42, Vector3(0, 2.3, 0.7), frente, latao)
	tubo(0.2, 0.2, Vector3(0, 2.2, 2.68), frente, latao, Vector3(90, 0, 0))
	vila.get_node("Mapa").bloco(Vector3(1.5, 0.2, 5.0), Vector3(0, 0.82, 0.3), preto, false, frente)
	vila.get_node("Mapa").bloco(Vector3(1.6, 1.0, 1.4), Vector3(0, 1.4, -1.5), ferro(Color("2f5d50")), false, frente)
	vila.get_node("Mapa").bloco(Vector3(1.9, 0.1, 1.8), Vector3(0, 2.95, -1.5), preto, false, frente)
	for x: float in [-0.74, 0.74]:
		for z: float in [-2.1, -0.9]:
			vila.get_node("Mapa").bloco(Vector3(0.08, 1.1, 0.08), Vector3(x, 2.4, z), preto, false, frente)
	var grade := PrismMesh.new()
	grade.size = Vector3(1.5, 0.6, 0.7)
	var limpa := MeshInstance3D.new()
	limpa.mesh = grade
	limpa.material_override = ferro(Color("7a2a22"))
	limpa.position = Vector3(0, 0.42, 2.95)
	frente.add_child(limpa)
	for z: float in [-1.4, 0.0]:
		roda(0.55, Vector3(0, 0.72, z), frente)
	roda(0.32, Vector3(0, 0.49, 1.9), frente)
	fumaca.position = Vector3(0, 3.3, 2.1)
	fumaca.amount = 28
	fumaca.lifetime = 2.6
	fumaca.local_coords = false
	fumaca.direction = Vector3.UP
	fumaca.spread = 14.0
	fumaca.initial_velocity_min = 1.4
	fumaca.initial_velocity_max = 2.4
	fumaca.gravity = Vector3(0, 0.3, 0)
	fumaca.scale_amount_min = 0.6
	fumaca.scale_amount_max = 1.5
	var nuvem := SphereMesh.new()
	nuvem.radius = 0.28
	nuvem.height = 0.56
	nuvem.radial_segments = 8
	nuvem.rings = 4
	var cinza := StandardMaterial3D.new()
	cinza.albedo_color = Color(0.85, 0.83, 0.8, 0.42)
	cinza.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cinza.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	nuvem.material = cinza
	fumaca.mesh = nuvem
	fumaca.visibility_aabb = AABB(Vector3(-6, -2, -30), Vector3(12, 14, 60))
	frente.add_child(fumaca)


func tender() -> void:
	var carro := Node3D.new()
	carro.position.z = 0.9
	trem.add_child(carro)
	vila.get_node("Mapa").bloco(Vector3(1.6, 0.9, 2.0), Vector3(0, 1.25, 0), ferro(Color("2f5d50")), false, carro)
	bloco(Vector3(1.3, 0.4, 1.6), Vector3(0, 1.8, 0), Color("4a3424"), carro)  # a lenha
	roda(0.35, Vector3(0, 0.52, 0.5), carro)
	roda(0.35, Vector3(0, 0.52, -0.5), carro)


# Sem janela e sem parede: um carro de segunda classe com teto, para ver a paisagem.
func vagao_aberto() -> void:
	vagao.position.z = -3.4
	trem.add_child(vagao)
	bloco(Vector3(1.9, 0.12, 5.2), Vector3(0, 0.86, 0), Color("6b4a30"), vagao)
	bloco(Vector3(2.2, 0.08, 5.6), Vector3(0, 3.1, 0), Color("7a3f2c"), vagao)
	for x: float in [-0.9, 0.9]:
		bloco(Vector3(0.06, 0.3, 5.2), Vector3(x, 1.15, 0), Color("a86a3a"), vagao)
		for z: float in [-2.5, 0.0, 2.5]:
			bloco(Vector3(0.08, 2.2, 0.08), Vector3(x, 2.0, z), Color("4d6b57"), vagao)
	for z: float in [-1.7, 0.0, 1.7]:
		for x: float in [-0.55, 0.55]:
			bloco(Vector3(0.7, 0.08, 0.45), Vector3(x, 1.35, z), Color("8a6236"), vagao)
			bloco(Vector3(0.7, 0.5, 0.06), Vector3(x, 1.6, z - 0.24), Color("8a6236"), vagao)
	for z: float in [-1.6, 1.6]:
		roda(0.35, Vector3(0, 0.52, z), vagao)
	for item: Array in [[0.55, 1.7, "Uma passageira"], [0.55, -1.7, "Um passageiro"]]:
		var alguem := Pessoa.instantiate()
		Aparencia.vestir(alguem, item[2], {"usa_saia": item[1] > 0})
		alguem.posando = true
		alguem.position = Vector3(item[0], BANCO.y - 0.42, item[1])
		vagao.add_child(alguem)
		sentar(alguem)
		if item[1] > 0:
			alguem.get_node("%Saia").hide.call_deferred()


func sentar(alguem: Node3D) -> void:
	for perna: String in ["%PernaE", "%PernaD"]:
		alguem.get_node(perna).rotation = Vector3(-1.45, 0, 0)


# --- Andar -------------------------------------------------------------------

func _process(delta: float) -> void:
	if vila == null:
		return
	if parado > 0.0:
		parado -= delta
		fumaca.speed_scale = 0.35
		bufo.stream_paused = true
		if parado <= 0.0 and not viajando:
			partir(proxima())
		return
	var antes := trem.position.z
	andado += delta
	var t := andado / Regras.duracao(de, para)
	trem.position.z = Regras.lugar(Regras.ESTACOES[de].z, Regras.ESTACOES[para].z, t)
	var passo := trem.position.z - antes
	for eixo in rodas:
		eixo.rotation.x += passo / float(eixo.get_meta("raio"))
	fumaca.speed_scale = 1.0
	bufo.stream_paused = false
	if not bufo.playing:
		bufo.play()
	bufo.pitch_scale = clampf(absf(passo) / maxf(delta, 0.001) / 10.0, 0.45, 1.5)
	atropelar()
	if viajando:
		vila.jogador.global_position = vagao.global_position + BANCO - Vector3(0, 0.42, 0)
	if t >= 1.0:
		de = para
		parado = Regras.PARADA


# Vai até a ponta da linha e volta.
func proxima() -> int:
	var primeira := 0 if Regras.funciona(0, Partida) else 1
	var sobe := para >= de
	if de >= Regras.ESTACOES.size() - 1:
		sobe = false
	elif de <= primeira:
		sobe = true
	return de + (1 if sobe else -1)


func partir(destino: int) -> void:
	para = destino
	andado = 0.0
	parado = 0.0
	atropelou = false
	if vila.jogador.global_position.distance_to(trem.global_position) < OUVE:
		Som.tocar("trem_apito", trem)


# Quem fica nos trilhos leva um tranco e sai de lado.
func atropelar() -> void:
	var ele: Vector3 = vila.jogador.global_position
	if viajando or atropelou or absf(ele.x - Regras.TRILHO) > NOS_TRILHOS or absf(ele.z - trem.position.z) > 7.6:
		return
	atropelou = true
	vila.jogador.global_position.x = Regras.TRILHO - 2.6
	vila.noticias.text = textos.atropelou
	Som.tocar("trem_apito", trem)
	vila.perigo.sofrer(DANO)


# --- Viajar ------------------------------------------------------------------

func alvos() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for i in chefes.size():
		if chefes[i]:
			lista.append({"no": chefes[i], "dica": textos.dica, "alcance": 3.0, "acao": abrir.bind(i)})
	return lista


func abrir(i: int) -> void:
	vila.abrir_painel()
	vila.gestos.virar(chefes[i], vila.jogador.global_position)
	vila.gestos.virar(vila.jogador.boneco, chefes[i].global_position)
	var opcoes: Array[Dictionary] = []
	var destinos := Regras.destinos(i, Partida)
	for para_la in destinos:
		opcoes.append({"texto": textos.bilhete.format({"cidade": nome_da(para_la), "preco": Regras.preco(i, para_la)}),
			"ativa": Partida.dinheiro >= Regras.preco(i, para_la), "acao": viajar.bind(i, para_la)})
	opcoes.append({"texto": textos.ficar, "acao": vila.fechar_painel})
	var fala: String = textos.fala if destinos else textos.sem_destino
	Som.falar("Chefe da estação", fala)
	var texto: String = fala + ("\n\n" + textos.cavalo if destinos else "")
	if not Regras.funciona(0, Partida):
		texto += "\n\n" + textos.obra
	vila.painel.mostrar(textos.titulo.format({"cidade": nome_da(i)}), texto, opcoes)


func nome_da(i: int) -> String:
	return Cidades.LISTA[Regras.ESTACOES[i].cidade].nome


func viajar(daqui: int, para_la: int) -> void:
	if viajando or Partida.dinheiro < Regras.preco(daqui, para_la):
		return
	viajando = true
	Partida.dinheiro -= Regras.preco(daqui, para_la)
	Som.tocar("moeda")
	vila.fechar_painel()
	var jogador: CharacterBody3D = vila.jogador
	vila.conversando = true
	jogador.ativo = false
	await vila.escurecer(1.0)
	# O animal do médico viaja no vagão de carga, se estiver perto da estação.
	var juntos: Array = vila.montarias.todos().filter(func(animal: Node3D) -> bool:
		return (Posse.pode_usar(animal.id, Partida) or animal.id in Partida.veiculos) and not animal.flutua and animal.global_position.distance_to(jogador.global_position) < 25.0)
	de = daqui
	trem.position.z = Regras.ESTACOES[daqui].z
	jogador.set_physics_process(false)
	jogador.boneco.posando = true
	sentar(jogador.boneco)
	jogador.boneco.rotation.y = 0.0
	jogador.braco.rotation.y = PI * 0.8
	partir(para_la)
	Som.tocar("trem_apito")
	await vila.escurecer(0.0)
	vila.noticias.text = textos.paisagem.pick_random()
	while parado <= 0.0:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	Som.tocar("sino", trem)
	await vila.escurecer(1.0)
	jogador.boneco.posando = false
	for perna: String in ["%PernaE", "%PernaD"]:
		jogador.boneco.get_node(perna).rotation = Vector3.ZERO
	jogador.set_physics_process(true)
	viajando = false
	var chegada := Vector3(Regras.TRILHO - 2.4, 0.15, Regras.ESTACOES[para_la].z + 3.0)
	for i in juntos.size():
		juntos[i].global_position = chegada + Vector3(-3.0 - 2.4 * i, -0.15, 5.0)
	await vila.levar_para(chegada, PI / 2)
