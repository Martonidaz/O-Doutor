extends CharacterBody3D
# O médico: lê o teclado e o mouse, anda, e leva a câmera atrás dele.

const Movimento = preload("res://regras/movimento.gd")
const ANDAR := 3.0  # metros por segundo
const CORRER := 6.0
const ACELERACAO := 20.0  # metros por segundo, a cada segundo
const COM_XALE := 1.1  # o xale da moça da estrada
const FORCA := 260.0  # newtons: a força para empurrar objetos
const ALTURA_DA_CAMERA := 1.55
const PERTO_DEMAIS := 0.8  # metros: com a câmera mais perto que isto, só se vê a cabeça dele por dentro
const NADAR := 1.7
const FUNDO := 0.95  # metros de água: daqui para baixo o pé não alcança
const MOUSE := 0.003  # radianos por ponto que o mouse anda
const GIRO_TECLADO := 2.0  # radianos por segundo
const GIRO_ALTURA := 1.2  # a alavanca direita do controle, para cima e para baixo
const ESQUIVA := 0.3  # segundos: enquanto dura, golpe nenhum pega
const PULO := 8.5  # metros por segundo, no salto da esquiva
const DESCANSO_DA_ESQUIVA := 0.55
const EM_GUARDA := 1.5  # com os braços levantados se anda devagar
const CAMERA_BAIXO := -0.9  # limites para a câmera não dar cambalhota
const CAMERA_CIMA := 0.25
# A primeira pessoa. Os olhos ficam na cabeça do boneco e vão com ela: quando ele se abaixa, nada ou monta, a vista vai junto.
const OLHOS := Vector3(0, 0.19, 0)  # metros acima do pescoço
const TESTA := 0.1  # metros à frente do meio da cabeça
const SOBRA := 0.22  # metros do meio do corpo: a cápsula tem 30 cm, e passar dela poria o olho dentro da parede
const OLHAR_BAIXO := -1.3
const OLHAR_CIMA := 1.2
const DA_CABECA := 1 << 19  # a camada 20: só a câmera da primeira pessoa deixa de ver

signal atacou
signal levantou_a_guarda
signal esquivou
signal cansou  # correu até perder o fôlego

# Quando falso, o médico fica parado (durante a consulta).
var ativo := true
# Quando uma cena leva o médico andando sozinho, o lugar aonde ele vai.
var destino := Vector3.INF
var cavalo: Node3D  # quando montado, o cavalo que leva o médico
var guarda_ha := -1.0  # há quantos segundos a guarda está levantada; negativo é abaixada
var esquiva := -DESCANSO_DA_ESQUIVA  # segundos que faltam do salto; negativo é o descanso depois dele
var rumo_da_esquiva := Vector3.ZERO
var tremida := 0.0
var carga := 1.0  # da velocidade: menos de 1 é quem leva alguém nas costas
var na_frente := false  # encostado na parede, ele some para não tapar a câmera
var arredores: Node3D  # quem sabe onde há água
var nadando := false
var exausto := false  # sem fôlego: só volta a correr depois de recuperar um terço
var fase_do_nado := 0.0
var tempo := 0.0
var primeira := false  # em primeira pessoa; quem guarda a escolha é Preferencias.valores.visao
var longe := 0.0  # a distância da câmera em terceira pessoa, a da cena jogador.tscn
var olhos := Vector3.ZERO  # onde estão, a partir dos pés
var maletas: Array[Node]  # as peças da maleta que ele leva na mão
var trocou_em := -1  # o quadro da última troca

@onready var boneco: Node3D = $Boneco
@onready var braco: SpringArm3D = $BracoDaCamera


func _ready() -> void:
	axis_lock_linear_y = true  # nenhuma batida empurra para cima
	longe = braco.spring_length
	maletas = boneco.get_node("%Maleta").find_children("*", "VisualInstance3D", true, false)
	if boneco.get_node("%Maleta") is VisualInstance3D:
		maletas.append(boneco.get_node("%Maleta"))
	separar_a_cabeca(boneco.get_node("%Garganta"))
	for onde: String in ["%Pescoco", "%Chapeu"]:
		var parte := boneco.get_node(onde)
		separar_a_cabeca(parte)
		parte.child_entered_tree.connect(separar_a_cabeca)  # chapéu, barba e óculos novos
	Preferencias.mudou.connect(func(nome: String) -> void:
		if nome == "visao":
			arrumar_a_visao())
	arrumar_a_visao()


func _unhandled_input(evento: InputEvent) -> void:
	if not ativo:
		return
	if evento is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		girar_camera(-evento.relative.x * MOUSE, -evento.relative.y * MOUSE)
	elif evento is InputEventMouseButton and evento.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif evento.is_action_pressed("visao"):
		# O gatilho do controle avisa várias vezes enquanto desce. Só vale a primeira.
		if Input.is_action_just_pressed("visao") and trocou_em != Engine.get_process_frames():
			trocou_em = Engine.get_process_frames()
			Preferencias.proximo("visao")
			Preferencias.guardar()
	elif evento.is_action_pressed("esquivar"):
		esquivar()
	elif evento.device != InputEvent.DEVICE_ID_EMULATION and evento.is_action_pressed("atacar") and cavalo == null:
		atacou.emit()


func _physics_process(delta: float) -> void:
	var entrada := Vector2.ZERO
	if ativo:
		entrada = Input.get_vector("esquerda", "direita", "frente", "tras")
		girar_camera(Input.get_axis("camera_direita", "camera_esquerda") * GIRO_TECLADO * delta,
			Input.get_axis("camera_baixo", "camera_cima") * GIRO_ALTURA * delta)

	var defende: bool = ativo and cavalo == null and not nadando and Input.is_action_pressed("defender")
	if defende and guarda_ha < 0:
		levantou_a_guarda.emit()
	guarda_ha = maxf(guarda_ha, 0.0) + delta if defende else -1.0

	var direcao: Vector3 = Movimento.direcao_no_chao(entrada, braco.rotation.y)
	var rapidez := EM_GUARDA if defende else correndo(direcao != Vector3.ZERO, delta)
	# Bêbado, o rumo balança: a direção gira para um lado e para o outro.
	var tonto: float = Partida.embriaguez
	tempo += delta
	if tonto > 0.1:
		direcao = direcao.rotated(Vector3.UP, sin(tempo * 1.7) * tonto * 0.9)
	braco.rotation.z = sin(tempo * 1.1) * tonto * 0.12
	braco.get_node("Camera").fov = 65.0 + sin(tempo * 1.9) * tonto * 7.0
	esquiva = maxf(esquiva - delta, -DESCANSO_DA_ESQUIVA)
	if esquiva > 0:
		direcao = rumo_da_esquiva
		rapidez = PULO
	if destino != Vector3.INF:
		var falta := destino - global_position
		direcao = Vector3(falta.x, 0, falta.z).normalized()
		rapidez = ANDAR
	if "botas" in Partida.itens and cavalo == null:
		rapidez *= 1.1  # botas de couro, da selaria
	rapidez *= carga
	if cavalo:
		rapidez *= cavalo.fator()
	elif "xale" in Partida.itens:
		rapidez *= COM_XALE
	var agua: float = arredores.fundura(global_position) if arredores else 0.0
	if cavalo and cavalo.flutua:
		agua = 0.0
	# A água pela cintura já pesa: cada metro tira metade da pressa.
	rapidez *= 1.0 - 0.5 * minf(agua, 1.0)
	# Entra a nado com 95 cm e só volta a pisar com 80: sem a folga, ele ficaria trocando toda hora.
	if (agua > (FUNDO - 0.15 if nadando else FUNDO)) != nadando and cavalo == null:
		mergulhar(not nadando)
	if nadando:
		rapidez = NADAR * (1.5 if Input.is_action_pressed("correr") else 1.0)
	var no_chao := Vector3(velocity.x, 0, velocity.z)
	no_chao = no_chao.move_toward(direcao * rapidez, (ACELERACAO if cavalo == null else 9.0) * (5.0 if esquiva > 0 else 1.0) * delta)
	# O chão do jogo é todo plano, na altura zero. A cápsula é redonda embaixo e em cima, e bater correndo
	# numa pessoa, num barril ou na quina de uma casa a fazia escorregar para cima, até o telhado.
	global_position.y = 0.0
	velocity = no_chao
	move_and_slide()
	empurrar(delta)

	if primeira and ativo and cavalo == null and destino == Vector3.INF:
		boneco.rotation.y = braco.rotation.y + PI  # o corpo vai com o olhar: o soco sai para onde se olha
	elif direcao != Vector3.ZERO and esquiva <= 0:  # quem esquiva não tira os olhos do outro
		boneco.rotation.y = lerp_angle(boneco.rotation.y,
			Movimento.giro_para(direcao), Movimento.suavizar(12.0 if cavalo == null else 5.0, delta))
	# get_real_velocity é o que ele andou de fato: contra a parede, dá zero.
	var real := get_real_velocity()
	var andou := Vector2(real.x, real.z).length()
	if cavalo:
		cavalo.rotation.y = boneco.rotation.y
		cavalo.animar(andou, delta)
		cavalo.position.y -= minf(agua, 0.7)
		boneco.position.y = cavalo.altura_da_sela() - 0.42 + cavalo.position.y
	elif nadando:
		nadar(andou, delta)
	else:
		if agua > 0.0 or boneco.position.y < 0.0:
			boneco.position.y = -agua
		var antes := floori(boneco.fase / PI)
		boneco.animar(andou, delta)
		if floori(boneco.fase / PI) != antes:
			Som.tocar("passo%d" % randi_range(0, 3), null, 1.0, -9.0 if rapidez <= ANDAR else -5.0)
	tremida = move_toward(tremida, 0.0, delta)
	braco.position = Vector3(sin(tremida * 90.0), sin(tremida * 70.0), 0) * tremida * 0.2
	if primeira:
		olhos = olhos.lerp(lugar_dos_olhos(), Movimento.suavizar(10.0, delta))  # a passada balança menos que a cabeça
		braco.position += olhos
	else:
		braco.position.y += ALTURA_DA_CAMERA + (0.9 if cavalo else 0.0)
	esconder_a_cabeca()
	# Só volta a aparecer com 20 cm de folga: sem ela, ele piscaria bem no limite.
	var tapa := ativo and not primeira and braco.get_hit_length() < PERTO_DEMAIS + (0.2 if na_frente else 0.0)
	if tapa != na_frente:
		na_frente = tapa
		boneco.visible = not tapa


# A velocidade de quem anda ou corre. A cavalo quem se cansa é o cavalo, e a nado o ritmo é outro.
func correndo(anda: bool, delta: float) -> float:
	var quer := Input.is_action_pressed("correr")
	if cavalo or nadando:
		Partida.descansar(delta)
		return CORRER if quer else ANDAR
	if quer and anda and ativo and not exausto:
		if not Partida.correr(delta):
			exausto = true
			cansou.emit()
		return CORRER * Partida.Habilidades.pressa(Partida.nivel("vigor"))
	Partida.descansar(delta)
	if Partida.folego > 0.33:
		exausto = false
	return ANDAR


# Força é massa vezes aceleração: com a mesma força, o caixote anda mais que o barril.
func empurrar(delta: float) -> void:
	for i in get_slide_collision_count():
		var batida := get_slide_collision(i)
		var corpo := batida.get_collider() as RigidBody3D
		if corpo:
			var contra := -batida.get_normal()
			contra.y = 0
			corpo.apply_impulse(contra * FORCA * delta, batida.get_position() - corpo.global_position)


# O chão continua plano: quem desce é o boneco. A água não é transparente e esconde o resto.
func mergulhar(entra: bool) -> void:
	nadando = entra
	boneco.posando = entra
	boneco.curvatura = 0.0
	boneco.rotation.z = 0.0
	for nome: String in ["PernaE", "PernaD", "BracoE", "BracoD"]:
		boneco.get_node("%" + nome).rotation = Vector3.ZERO
	Som.tocar("liquido", null, 0.7)


# Nado de peito aberto: um braço puxa a água enquanto o outro vai buscar mais à frente.
func nadar(andou: float, delta: float) -> void:
	fase_do_nado += delta * (2.2 + andou * 1.6)
	var anda := clampf(andou / NADAR, 0.0, 1.0)
	boneco.position.y = lerpf(-1.25, -0.78, anda) + 0.05 * sin(fase_do_nado * 2.0)  # parado, ele boia em pé
	boneco.curvatura = lerpf(0.1, 1.25, anda)
	boneco.get_node("%PernaE").rotation.x = 1.3 * anda + 0.3 * sin(fase_do_nado * 3.0)
	boneco.get_node("%PernaD").rotation.x = 1.3 * anda - 0.3 * sin(fase_do_nado * 3.0)
	boneco.get_node("%BracoE").rotation.x = lerpf(-1.2 + 0.4 * sin(fase_do_nado * 2.0), -fase_do_nado * 2.0, anda)
	boneco.get_node("%BracoD").rotation.x = lerpf(-1.2 - 0.4 * sin(fase_do_nado * 2.0), -fase_do_nado * 2.0 + PI, anda)
	# Água fria cura bebedeira mais depressa que café.
	Partida.embriaguez = move_toward(Partida.embriaguez, 0.0, delta * 0.08)


# Um salto curto para o lado em que se anda, ou para trás. Só quem ouve "esquivou" sabe se ele tem fôlego.
func esquivar() -> void:
	if esquiva > -DESCANSO_DA_ESQUIVA or cavalo or nadando or not ativo:
		return
	var entrada := Input.get_vector("esquerda", "direita", "frente", "tras")
	rumo_da_esquiva = Movimento.direcao_no_chao(entrada, braco.rotation.y).normalized() if entrada != Vector2.ZERO \
		else -boneco.global_basis.z.normalized()
	esquiva = ESQUIVA
	esquivou.emit()


func tremer() -> void:
	tremida = 0.4


func cair() -> void:
	boneco.posando = true
	var queda := create_tween().set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	queda.tween_property(boneco, "rotation:x", -PI / 2, 0.8)
	queda.parallel().tween_property(boneco, "position:y", 0.15, 0.8)


func montar(animal: Node3D) -> void:
	if nadando:
		mergulhar(false)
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
	# Desce pela esquerda, como todo cavaleiro. Se houver parede ali, desce pela direita.
	var para_o_lado: Vector3 = animal.global_basis.x.normalized() * animal.largura
	move_and_collide(-para_o_lado if test_move(global_transform, para_o_lado) else para_o_lado)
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
		if destino != ponto:
			return  # a conversa foi encerrada antes de ele chegar: o passo já é do jogador
	destino = Vector3.INF
	velocity = Vector3.ZERO


# A velocidade e o sentido vêm das opções. Vale para o mouse, o dedo e o teclado.
func girar_camera(lados: float, altura: float) -> void:
	lados *= Preferencias.valores.camera
	altura *= Preferencias.valores.camera * (-1.0 if Preferencias.valores.inverter else 1.0)
	braco.rotation.y += lados
	braco.rotation.x = clampf(braco.rotation.x + altura, OLHAR_BAIXO if primeira else CAMERA_BAIXO, OLHAR_CIMA if primeira else CAMERA_CIMA)


# --- Primeira e terceira pessoa ----------------------------------------------

# Deixa a câmera como a escolha pede. Vale ao nascer, na tecla e nas opções.
func arrumar_a_visao() -> void:
	primeira = Preferencias.valores.visao == "primeira"
	braco.spring_length = 0.0 if primeira else longe
	braco.get_node("Camera").h_offset = 0.0
	girar_camera(0.0, 0.0)  # cada visão tem os seus limites para cima e para baixo
	olhos = lugar_dos_olhos()
	esconder_a_cabeca()


# A cabeça vai para uma camada só dela. Assim a sombra e as outras câmeras continuam a mostrá-la.
func separar_a_cabeca(no: Node) -> void:
	if no is VisualInstance3D:
		no.layers = DA_CABECA
	for peca: VisualInstance3D in no.find_children("*", "VisualInstance3D", true, false):
		peca.layers = DA_CABECA


# Na troca de protagonista a câmera sobe até o céu, e de lá a cabeça precisa aparecer.
func esconder_a_cabeca() -> void:
	var camera: Camera3D = braco.get_node("Camera")
	camera.set_cull_mask_value(20, not (primeira and braco.spring_length < 0.5))
	# De guarda, a mão da maleta fica na frente do rosto, e ela taparia o adversário.
	for peca: VisualInstance3D in maletas:
		peca.layers = DA_CABECA if boneco.luta > 0 else 1


func lugar_dos_olhos() -> Vector3:
	var lugar := to_local(boneco.get_node("%Pescoco").to_global(OLHOS))
	lugar -= Vector3.BACK.rotated(Vector3.UP, braco.rotation.y) * TESTA
	if nadando:
		return lugar  # deitado na água, a cabeça vai bem à frente do corpo
	var no_chao := Vector2(lugar.x, lugar.z).limit_length(SOBRA)
	return Vector3(no_chao.x, lugar.y, no_chao.y)
