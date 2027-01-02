extends Node3D
# O corpo do médico em ação: agachar, abrir portas, misturar, conversar.
# Cada função pode ser esperada com await. Quem trava e solta o controle é a vila.

const Movimento = preload("res://regras/movimento.gd")
const POSES = preload("res://vila/encenacao.gd").POSES
const Jeitos = preload("res://vila/jeitos.gd")
const Encenacao = preload("res://vila/encenacao.gd")

var jogador: CharacterBody3D
var camera := Camera3D.new()
var gesticulando: Dictionary = {}  # cada pessoa que está falando e a animação dela


func _ready() -> void:
	camera.fov = 50.0
	camera.far = 320.0
	add_child(camera)


# --- Peças pequenas ----------------------------------------------------------

func animacao() -> Tween:
	return create_tween().set_trans(Tween.TRANS_SINE)


func braco(quem: Node3D, lado: String, pose: String, tempo: float) -> void:
	var ombro: Vector3 = POSES[pose][0]
	if lado == "D":
		ombro = Vector3(ombro.x, -ombro.y, -ombro.z)
	var gesto := animacao().set_parallel()
	gesto.tween_property(quem.get_node("%Braco" + lado), "rotation_degrees", ombro, tempo)
	gesto.tween_property(quem.get_node("%Cotovelo" + lado), "rotation_degrees:x", POSES[pose][1], tempo)
	await gesto.finished


# Vira pelo lado mais curto até olhar para o ponto.
func virar(quem: Node3D, ponto: Vector3, tempo := 0.25) -> void:
	var de := quem.global_rotation.y
	var ate: float = Movimento.giro_para(ponto - quem.global_position)
	var giro := animacao()
	# Quem sumiu da rua no meio da volta não tem mais para onde virar.
	giro.tween_method(func(t: float) -> void:
		if is_instance_valid(quem):
			quem.global_rotation.y = lerp_angle(de, ate, t), 0.0, 1.0, tempo)
	await giro.finished


func esperar(tempo: float) -> void:
	await get_tree().create_timer(tempo).timeout


# Anda até ficar a uma certa distância do alvo e olha para ele.
func chegar(alvo: Vector3, distancia: float) -> void:
	var de_la := jogador.global_position - alvo
	de_la.y = 0
	await jogador.caminhar_ate(alvo + de_la.normalized() * distancia)
	await virar(jogador.boneco, alvo)


func abaixar(quanto: float, tempo: float) -> void:
	var gesto := animacao().set_parallel()
	gesto.tween_property(jogador.boneco, "agachado", quanto, tempo)
	gesto.tween_property(jogador.boneco, "curvatura", 0.75 * quanto, tempo)
	await gesto.finished


# --- Ervas e bichos ----------------------------------------------------------

func colher(planta: Node3D) -> void:
	var boneco: Node3D = jogador.boneco
	await chegar(planta.global_position, 0.75)
	boneco.posando = true
	braco(boneco, "E", "estender", 0.6)
	await abaixar(1.0, 0.6)
	# A raiz segura: balança duas vezes antes de soltar.
	var puxao := animacao()
	for graus: float in [14.0, -14.0, 10.0, 0.0]:
		puxao.tween_property(planta, "rotation_degrees:z", graus, 0.11)
	Som.tocar("folhas", planta)
	await puxao.finished
	planta.reparent(boneco.get_node("%CotoveloE"))
	var na_mao := animacao().set_parallel()
	na_mao.tween_property(planta, "position", Vector3(0, -0.36, 0.04), 0.2)
	na_mao.tween_property(planta, "scale", planta.scale * 0.45, 0.2)
	braco(boneco, "E", "peito", 0.6)
	await abaixar(0.0, 0.6)
	await esperar(0.35)  # olha e cheira antes de guardar
	planta.hide()
	await braco(boneco, "E", "solto", 0.3)
	boneco.posando = false


func afagar(bicho: Node3D) -> void:
	var boneco: Node3D = jogador.boneco
	bicho.receber_carinho(jogador)
	var alto: float = {"jumento": 0.0, "bode": 0.5, "ovelha": 0.6}.get(bicho.tipo, 1.0)  # para o jumento ninguém se abaixa
	await chegar(bicho.global_position, 1.8 - alto)
	boneco.posando = true
	braco(boneco, "E", "estender", 0.5)
	await abaixar(alto, 0.5)
	Som.tocar({"cachorro": "latido", "gato": "miado", "bode": "bode", "ovelha": "bode"}.get(bicho.tipo, "cavalo"), bicho)
	var carinho := animacao()
	for graus: float in [-18.0, 8.0, -18.0, 8.0, -7.0]:
		carinho.tween_property(boneco.get_node("%BracoE"), "rotation_degrees:y", graus, 0.25)
	await carinho.finished
	braco(boneco, "E", "solto", 0.5)
	await abaixar(0.0, 0.5)
	boneco.posando = false


# Ajoelha, abre a mala e faz pressão na ferida.
func socorrer(lugar: Vector3) -> void:
	var boneco: Node3D = jogador.boneco
	await chegar(lugar, 0.8)
	boneco.posando = true
	braco(boneco, "E", "estender", 0.3)
	braco(boneco, "D", "estender", 0.3)
	await abaixar(1.0, 0.35)
	for i in 4:
		await abaixar(0.85, 0.22)
		await abaixar(1.0, 0.22)
	braco(boneco, "E", "solto", 0.3)
	braco(boneco, "D", "solto", 0.3)
	await abaixar(0.0, 0.35)
	boneco.posando = false


# Vira o copo de uma vez.
func beber(companheiro: Vector3) -> void:
	var boneco: Node3D = jogador.boneco
	await virar(boneco, companheiro)
	boneco.posando = true
	Som.tocar("vidro")
	await braco(boneco, "E", "peito", 0.35)
	var gole := animacao().set_parallel()
	gole.tween_property(boneco.get_node("%CotoveloE"), "rotation_degrees:x", -140.0, 0.25)
	gole.tween_property(boneco.get_node("%Pescoco"), "rotation_degrees:x", -28.0, 0.25)
	Som.tocar("liquido", null, 1.4)
	await esperar(0.6)
	animacao().tween_property(boneco.get_node("%Pescoco"), "rotation_degrees:x", 0.0, 0.3)
	await braco(boneco, "E", "solto", 0.35)
	boneco.posando = false


# Dois para lá, dois para cá, oito vezes. Com um par, ele acompanha de frente e espelhado.
func dancar(meio: Vector3, par: Node3D = null) -> void:
	var boneco: Node3D = jogador.boneco
	if par:
		await chegar(meio, 0.75)
		virar(par, jogador.global_position)
		par.posando = true
		braco(par, "E", "peito", 0.3)
		braco(par, "D", "peito", 0.3)
	await virar(boneco, meio)
	boneco.posando = true
	braco(boneco, "E", "peito", 0.3)
	braco(boneco, "D", "peito", 0.3)
	var de := boneco.position
	var giro := boneco.rotation.y
	var danca := create_tween()
	danca.tween_method(func(t: float) -> void:
		boneco.position = de + boneco.basis.x * 0.3 * sin(PI * t) + Vector3.UP * 0.03 * absf(sin(TAU * t))
		boneco.rotation.y = giro + TAU * t / 8.0
		boneco.get_node("%PernaE").rotation.x = 0.35 * sin(TAU * t)
		boneco.get_node("%PernaD").rotation.x = -0.35 * sin(TAU * t)
		if par:
			par.global_position = boneco.global_position + boneco.global_basis.z.normalized() * 0.6
			par.global_rotation.y = boneco.global_rotation.y + PI
			par.get_node("%PernaE").rotation.x = -0.35 * sin(TAU * t)
			par.get_node("%PernaD").rotation.x = 0.35 * sin(TAU * t), 0.0, 8.0, 6.0)
	await danca.finished
	boneco.position = de
	if par:
		par.global_position = meio
		braco(par, "E", "solto", 0.3)
		braco(par, "D", "solto", 0.3)
		par.posando = false
	braco(boneco, "E", "solto", 0.3)
	await braco(boneco, "D", "solto", 0.3)
	boneco.posando = false


# Um objeto leve vai para a mão. "congelado" para, enquanto isso, de obedecer à física.
func pegar(objeto: RigidBody3D) -> void:
	var boneco: Node3D = jogador.boneco
	await chegar(objeto.global_position, 0.7)
	boneco.posando = true
	braco(boneco, "E", "estender", 0.35)
	await abaixar(1.0, 0.35)
	if is_instance_valid(objeto):  # um pote pode quebrar antes de a mão chegar
		objeto.freeze = true
		objeto.collision_layer = 0
		objeto.collision_mask = 0
		objeto.reparent(boneco.get_node("%CotoveloE"))
		create_tween().tween_property(objeto, "position", Vector3(0, -0.4, 0.06), 0.15)
		braco(boneco, "E", "peito", 0.35)
	else:
		braco(boneco, "E", "solto", 0.35)
	await abaixar(0.0, 0.35)
	boneco.posando = false


# O braço vai atrás e volta. Na metade da volta, a mão solta o objeto.
func arremessar(objeto: RigidBody3D, rua: Node3D, frente: Vector3) -> void:
	var boneco: Node3D = jogador.boneco
	boneco.posando = true
	var gesto := animacao()
	gesto.tween_property(boneco.get_node("%BracoE"), "rotation_degrees:x", -190.0, 0.18)
	gesto.tween_property(boneco.get_node("%BracoE"), "rotation_degrees:x", -80.0, 0.09)
	await gesto.finished
	objeto.reparent(rua)
	objeto.add_collision_exception_with(jogador)
	objeto.collision_layer = 1
	objeto.collision_mask = 5
	objeto.freeze = false
	objeto.arremessado = true
	# Um pouco para cima: o objeto faz uma parábola, como todo corpo solto no ar.
	objeto.linear_velocity = frente * 11.0 + Vector3.UP * 2.6 + jogador.velocity
	objeto.angular_velocity = Vector3(6, 2, 3)
	Som.tocar("folhas", null, 0.6)
	await braco(boneco, "E", "solto", 0.25)
	boneco.posando = false


# --- Portas ------------------------------------------------------------------

# "frente" é o lugar no chão diante da porta.
func mexer_na_porta(porta: Node3D, frente: Vector3, abrir: bool) -> void:
	var boneco: Node3D = jogador.boneco
	await jogador.caminhar_ate(frente)
	await virar(boneco, porta.global_position)
	boneco.posando = true
	await braco(boneco, "E", "estender", 0.3)
	Som.tocar("porta_abre" if abrir else "porta_fecha", porta)
	if abrir:
		await porta.mover(porta.ABERTA)
	else:
		await porta.mover(0.0)
	await braco(boneco, "E", "solto", 0.25)
	boneco.posando = false


# --- Conversa ----------------------------------------------------------------

# Os dois se olham, e a câmera desce para perto deles.
# A câmera sai já para onde os dois vão estar, enquanto o médico ainda anda. Ninguém espera ninguém.
# "deslocamento" é quanto a câmera foge do painel: zero quando ele fica embaixo.
func aproximar(outro: Node3D, deslocamento := 1.55) -> void:
	var de_la := jogador.global_position - outro.global_position
	de_la.y = 0
	var parada := outro.global_position + de_la.normalized() * 1.25
	virar(outro, parada)
	enquadrar(parada, outro.global_position, deslocamento)
	await chegar(outro.global_position, 1.25)


# Põe a câmera de lado, um pouco atrás do médico. O painel cobre a direita,
# então h_offset empurra os dois para a parte livre da tela.
func enquadrar(medico: Vector3, outro: Vector3, deslocamento := 1.55) -> void:
	var meio := (medico + outro) / 2 + Vector3.UP * 1.3
	var frente := (outro - medico).normalized()
	var lado := frente.cross(Vector3.UP)
	var espaco := get_world_3d().direct_space_state
	var ponto := meio
	for sinal: float in [1.0, -1.0]:
		var longe := meio + lado * sinal * 3.2 - frente * 0.7 + Vector3.UP * 0.2
		var raio := PhysicsRayQueryParameters3D.create(meio, longe, 1)
		var batida := espaco.intersect_ray(raio)
		if batida.is_empty():
			ponto = longe
			break  # nenhuma parede no caminho: este lado serve
		# Numa sala pequena, os dois lados têm parede: fica com o mais folgado, um palmo antes dela.
		var antes: Vector3 = batida.position + (meio - longe).normalized() * 0.3
		if meio.distance_to(antes) > meio.distance_to(ponto):
			ponto = antes
	var fim := Transform3D(Basis.IDENTITY, ponto).looking_at(meio)
	camera.h_offset = 0.0
	filmar(fim, deslocamento)


# Sai de onde está a câmera atual, sem corte.
func filmar(fim: Transform3D, deslocamento: float, tempo := 0.45) -> void:
	if tempo <= 0.0:
		camera.global_transform = fim
		camera.h_offset = deslocamento
		camera.make_current()
		return
	camera.global_transform = get_viewport().get_camera_3d().global_transform
	camera.make_current()
	var viagem := animacao().set_parallel()
	viagem.tween_property(camera, "global_transform", fim, tempo)
	viagem.tween_property(camera, "h_offset", deslocamento, tempo)


# Mãos e cabeça de quem fala. Repete até alguém chamar calar().
func falar(quem: Node3D) -> void:
	calar(quem)
	quem.posando = true
	var gesto := animacao().set_loops()
	if not quem.medida.is_empty():  # cada um fala com as mãos do seu jeito
		Jeitos.falar(quem, gesto)
		gesticulando[quem] = gesto
		return
	var ombro: Node3D = quem.get_node("%BracoE")
	var cotovelo: Node3D = quem.get_node("%CotoveloE")
	var pescoco: Node3D = quem.get_node("%Pescoco")
	gesto.tween_property(ombro, "rotation_degrees", Vector3(-30, -10, -8), 0.45)
	gesto.parallel().tween_property(cotovelo, "rotation_degrees:x", -75.0, 0.45)
	gesto.parallel().tween_property(pescoco, "rotation_degrees:x", 8.0, 0.3)
	gesto.tween_property(cotovelo, "rotation_degrees:x", -45.0, 0.3)
	gesto.parallel().tween_property(pescoco, "rotation_degrees:x", -4.0, 0.3)
	gesto.tween_property(cotovelo, "rotation_degrees:x", -80.0, 0.35)
	gesto.tween_interval(0.5)
	gesto.tween_property(ombro, "rotation_degrees", POSES.solto[0], 0.5)
	gesto.parallel().tween_property(cotovelo, "rotation_degrees:x", 0.0, 0.5)
	gesto.tween_interval(0.7)
	gesticulando[quem] = gesto


func calar(quem: Node3D) -> void:
	if not gesticulando.has(quem):
		return
	gesticulando[quem].kill()
	gesticulando.erase(quem)
	braco(quem, "E", "solto", 0.3)
	if not quem.medida.is_empty():
		braco(quem, "D", "solto", 0.3)
	animacao().tween_property(quem.get_node("%Pescoco"), "rotation_degrees", Vector3.ZERO, 0.3)
	quem.posando = false


func soltar_camera() -> void:
	for quem: Variant in gesticulando.keys():
		if is_instance_valid(quem):
			calar(quem)
		else:  # quem falava já foi embora da rua
			gesticulando[quem].kill()
			gesticulando.erase(quem)
	camera.v_offset = 0.0
	jogador.get_node("BracoDaCamera/Camera").make_current()


# --- Bancada -----------------------------------------------------------------

# Enche a garrafa, põe a erva se a receita pedir, sacode e guarda na mesa.
func misturar(garrafa: Node3D, erva: Node3D, com_erva: bool) -> void:
	var boneco: Node3D = jogador.boneco
	boneco.posando = true
	boneco.tem_maleta = false
	garrafa.reparent(boneco.get_node("%CotoveloE"), false)
	garrafa.position = Vector3(0, -0.31, 0.05)
	garrafa.rotation_degrees = Vector3(90, 0, 0)
	garrafa.show()
	Som.tocar("vidro")
	await braco(boneco, "E", "peito", 0.4)
	Som.tocar("liquido")
	if com_erva:
		erva.reparent(boneco.get_node("%CotoveloD"), false)
		erva.position = Vector3(0, -0.34, 0.03)
		erva.show()
		await braco(boneco, "D", "peito", 0.5)
		erva.reparent(self)
		var de := erva.global_position
		var queda := animacao().set_trans(Tween.TRANS_LINEAR)
		queda.tween_method(func(t: float) -> void:
			erva.global_position = de.lerp(garrafa.global_position, t) + Vector3.UP * Encenacao.altura_do_arco(t, 0.12),
			0.0, 1.0, 0.35)
		await queda.finished
		erva.hide()
	# Tampa com a outra mão e sacode.
	await braco(boneco, "D", "peito", 0.25)
	Som.tocar("liquido", null, 1.3)
	var sacudir := animacao()
	for i in 4:
		sacudir.tween_property(boneco.get_node("%CotoveloE"), "rotation_degrees:x", -118.0, 0.1)
		sacudir.tween_property(boneco.get_node("%CotoveloE"), "rotation_degrees:x", -84.0, 0.1)
	await sacudir.finished
	braco(boneco, "D", "solto", 0.3)
	await braco(boneco, "E", "estender", 0.4)
	garrafa.hide()
	await braco(boneco, "E", "solto", 0.3)
	boneco.tem_maleta = Partida.com_maleta()
	boneco.posando = false
