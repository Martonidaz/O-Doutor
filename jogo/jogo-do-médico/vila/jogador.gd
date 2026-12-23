extends CharacterBody3D
# O médico: lê o teclado e o mouse, anda, e leva a câmera atrás dele.

const Movimento = preload("res://regras/movimento.gd")
const ANDAR := 3.0  # metros por segundo
const CORRER := 6.0
const ACELERACAO := 20.0  # metros por segundo, a cada segundo
const GRAVIDADE := 9.8
const MOUSE := 0.003  # radianos por ponto que o mouse anda
const GIRO_TECLADO := 2.0  # radianos por segundo
const CAMERA_BAIXO := -0.9  # limites para a câmera não dar cambalhota
const CAMERA_CIMA := 0.25

# Quando falso, o médico fica parado (durante a consulta).
var ativo := true
# Quando uma cena leva o médico andando sozinho, o lugar aonde ele vai.
var destino := Vector3.INF

@onready var boneco: Node3D = $Boneco
@onready var braco: SpringArm3D = $BracoDaCamera


func _unhandled_input(evento: InputEvent) -> void:
	if not ativo:
		return
	if evento is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		girar_camera(-evento.relative.x * MOUSE, -evento.relative.y * MOUSE)
	elif evento is InputEventMouseButton and evento.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif evento.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _physics_process(delta: float) -> void:
	var entrada := Vector2.ZERO
	if ativo:
		entrada = Input.get_vector("esquerda", "direita", "frente", "tras")
		girar_camera(Input.get_axis("camera_direita", "camera_esquerda") * GIRO_TECLADO * delta, 0)

	var direcao: Vector3 = Movimento.direcao_no_chao(entrada, braco.rotation.y)
	var rapidez := CORRER if Input.is_action_pressed("correr") else ANDAR
	if destino != Vector3.INF:
		var falta := destino - global_position
		direcao = Vector3(falta.x, 0, falta.z).normalized()
		rapidez = ANDAR
	var no_chao := Vector3(velocity.x, 0, velocity.z)
	no_chao = no_chao.move_toward(direcao * rapidez, ACELERACAO * delta)
	velocity = Vector3(no_chao.x, velocity.y - GRAVIDADE * delta, no_chao.z)
	move_and_slide()

	if direcao != Vector3.ZERO:
		boneco.rotation.y = lerp_angle(boneco.rotation.y,
			Movimento.giro_para(direcao), Movimento.suavizar(12.0, delta))
	# get_real_velocity é o que ele andou de fato: contra a parede, dá zero.
	var real := get_real_velocity()
	boneco.animar(Vector2(real.x, real.z).length(), delta)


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


func girar_camera(lados: float, altura: float) -> void:
	braco.rotation.y += lados
	braco.rotation.x = clampf(braco.rotation.x + altura, CAMERA_BAIXO, CAMERA_CIMA)
