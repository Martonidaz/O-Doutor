extends CharacterBody3D
# O médico: lê o teclado e o mouse, anda, e leva a câmera atrás dele.

const Movimento = preload("res://regras/movimento.gd")
const ANDAR := 3.0  # metros por segundo
const CORRER := 6.0
const ACELERACAO := 20.0  # metros por segundo, a cada segundo
const GRAVIDADE := 9.8
const CAVALO := 2.1  # quantas vezes o cavalo é mais rápido
const COM_FITA := 1.2  # a fita da Comadre Fulozinha
const FORCA := 260.0  # newtons: a força para empurrar objetos
const ALTURA_DA_CAMERA := 1.55
const MOUSE := 0.003  # radianos por ponto que o mouse anda
const GIRO_TECLADO := 2.0  # radianos por segundo
const CAMERA_BAIXO := -0.9  # limites para a câmera não dar cambalhota
const CAMERA_CIMA := 0.25

signal atacou

# Quando falso, o médico fica parado (durante a consulta).
var ativo := true
# Quando uma cena leva o médico andando sozinho, o lugar aonde ele vai.
var destino := Vector3.INF
var cavalo: Node3D  # quando montado, o cavalo que leva o médico
var tremida := 0.0
var tempo := 0.0

@onready var boneco: Node3D = $Boneco
@onready var braco: SpringArm3D = $BracoDaCamera


func _unhandled_input(evento: InputEvent) -> void:
	if not ativo:
		return
	if evento is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		girar_camera(-evento.relative.x * MOUSE, -evento.relative.y * MOUSE)
	elif evento is InputEventMouseButton and evento.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif evento.device != InputEvent.DEVICE_ID_EMULATION and evento.is_action_pressed("atacar") and cavalo == null:
		atacou.emit()


func _physics_process(delta: float) -> void:
	var entrada := Vector2.ZERO
	if ativo:
		entrada = Input.get_vector("esquerda", "direita", "frente", "tras")
		girar_camera(Input.get_axis("camera_direita", "camera_esquerda") * GIRO_TECLADO * delta, 0)

	var direcao: Vector3 = Movimento.direcao_no_chao(entrada, braco.rotation.y)
	var rapidez := CORRER if Input.is_action_pressed("correr") else ANDAR
	# Bêbado, o rumo balança: a direção gira para um lado e para o outro.
	var tonto: float = Partida.embriaguez
	tempo += delta
	if tonto > 0.1:
		direcao = direcao.rotated(Vector3.UP, sin(tempo * 1.7) * tonto * 0.9)
	braco.rotation.z = sin(tempo * 1.1) * tonto * 0.12
	braco.get_node("Camera").fov = 65.0 + sin(tempo * 1.9) * tonto * 7.0
	if destino != Vector3.INF:
		var falta := destino - global_position
		direcao = Vector3(falta.x, 0, falta.z).normalized()
		rapidez = ANDAR
	if cavalo:
		rapidez *= CAVALO * (COM_FITA if "fita" in Partida.itens else 1.0)
	var no_chao := Vector3(velocity.x, 0, velocity.z)
	no_chao = no_chao.move_toward(direcao * rapidez, (ACELERACAO if cavalo == null else 9.0) * delta)
	velocity = Vector3(no_chao.x, velocity.y - GRAVIDADE * delta, no_chao.z)
	move_and_slide()
	empurrar(delta)

	if direcao != Vector3.ZERO:
		boneco.rotation.y = lerp_angle(boneco.rotation.y,
			Movimento.giro_para(direcao), Movimento.suavizar(12.0 if cavalo == null else 5.0, delta))
	# get_real_velocity é o que ele andou de fato: contra a parede, dá zero.
	var real := get_real_velocity()
	var andou := Vector2(real.x, real.z).length()
	if cavalo:
		cavalo.rotation.y = boneco.rotation.y
		cavalo.animar(andou, delta)
		boneco.position.y = cavalo.GARUPA - 0.42 + cavalo.position.y
	else:
		var antes := floori(boneco.fase / PI)
		boneco.animar(andou, delta)
		if floori(boneco.fase / PI) != antes and is_on_floor():
			Som.tocar("passo%d" % randi_range(0, 3), null, 1.0, -9.0 if rapidez <= ANDAR else -5.0)
	tremida = move_toward(tremida, 0.0, delta)
	braco.position = Vector3(sin(tremida * 90.0), sin(tremida * 70.0), 0) * tremida * 0.2
	braco.position.y += ALTURA_DA_CAMERA + (0.9 if cavalo else 0.0)


# Força é massa vezes aceleração: com a mesma força, o caixote anda mais que o barril.
func empurrar(delta: float) -> void:
	for i in get_slide_collision_count():
		var batida := get_slide_collision(i)
		var corpo := batida.get_collider() as RigidBody3D
		if corpo:
			var contra := -batida.get_normal()
			contra.y = 0
			corpo.apply_impulse(contra * FORCA * delta, batida.get_position() - corpo.global_position)


func tremer() -> void:
	tremida = 0.4


func cair() -> void:
	boneco.posando = true
	var queda := create_tween().set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	queda.tween_property(boneco, "rotation:x", -PI / 2, 0.8)
	queda.parallel().tween_property(boneco, "position:y", 0.15, 0.8)


func montar(animal: Node3D) -> void:
	cavalo = animal
	animal.corpo.process_mode = PROCESS_MODE_DISABLED  # senão o cavalo empurra quem está em cima dele
	animal.reparent(self)
	animal.position = Vector3.ZERO
	boneco.posando = true
	# Sentado: as pernas vão para a frente e para os lados.
	boneco.get_node("%PernaE").rotation = Vector3(-0.75, 0, 0.55)
	boneco.get_node("%PernaD").rotation = Vector3(-0.75, 0, -0.55)
	boneco.get_node("%BracoE").rotation_degrees = Vector3(-42, -10, -6)


func apear() -> void:
	var animal := cavalo
	cavalo = null
	animal.corpo.process_mode = PROCESS_MODE_INHERIT
	animal.reparent(get_parent())
	animal.position.y = 0
	global_position += animal.global_basis.x * 0.9
	boneco.position.y = 0
	boneco.posando = false
	boneco.get_node("%PernaE").rotation = Vector3.ZERO
	boneco.get_node("%PernaD").rotation = Vector3.ZERO
	boneco.get_node("%BracoE").rotation_degrees = Vector3(0, 0, 6)


# Anda com as próprias pernas até o ponto. Desiste depois de dois segundos.
func caminhar_ate(ponto: Vector3) -> void:
	destino = ponto
	for i in 120:
		var falta := ponto - global_position
		if Vector2(falta.x, falta.z).length() < 0.15:
			break
		await get_tree().physics_frame
	destino = Vector3.INF
	velocity = Vector3.ZERO


# A velocidade e o sentido vêm das opções. Vale para o mouse, o dedo e o teclado.
func girar_camera(lados: float, altura: float) -> void:
	lados *= Preferencias.valores.camera
	altura *= Preferencias.valores.camera * (-1.0 if Preferencias.valores.inverter else 1.0)
	braco.rotation.y += lados
	braco.rotation.x = clampf(braco.rotation.x + altura, CAMERA_BAIXO, CAMERA_CIMA)
