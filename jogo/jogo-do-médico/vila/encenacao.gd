extends Node3D
# As cenas da consulta. Cada escolha tem um roteiro: uma fila de gestos e falas.

const ARQUIVO_DE_TEXTOS := "res://textos/cenas.json"
const CAMERA_DA_CENA := Vector3(2.5, 1.5, -8.1)
const PASSO := 0.25  # metros que o médico avança para alcançar o paciente

# Cada pose do braço esquerdo: giro do ombro (três ângulos) e do cotovelo, em graus.
const POSES := {
	"solto": [Vector3(0, 0, 6), 0.0],
	"estender": [Vector3(-74, -7, -11), -11.0],
	"boca": [Vector3(-71, -22, -25), -90.0],
	"chapeu": [Vector3(-126, -6, -3), -77.0],
	"peito": [Vector3(-6, -23, -21), -94.0],
	"exibir": [Vector3(-108, -5, -5), -8.0],
	"receber": [Vector3(-92, -7, -11), -8.0],
}

var textos: Dictionary
var falas: Array
var ficha_da_cena: Dictionary
var roteiro: Tween
var medico: Node3D
var paciente: Node3D
var parente: Node3D

@onready var quinino: Node3D = $Quinino
@onready var tonico: Node3D = $Tonico
@onready var moeda: Node3D = $Moeda


func _ready() -> void:
	textos = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO_DE_TEXTOS))
	%Pular.text = textos.pular


# Toca a cena da ação inteira. Quem chama usa await para esperar o fim.
func encenar(acao: String, elenco: Array[Node3D], camera: Camera3D, ficha: Dictionary) -> void:
	medico = elenco[0]
	paciente = elenco[1]
	parente = elenco[2]
	ficha_da_cena = ficha
	falas = textos[acao].map(func(fala: String) -> String: return fala.format(ficha))
	for boneco in elenco:
		boneco.posando = true
	%Fala.text = ""
	$Interface.show()

	var lugar_da_camera := camera.position
	var chapeu: Node3D = medico.get_node("%Chapeu")
	var lugar_do_chapeu := chapeu.transform

	roteiro = create_tween().set_trans(Tween.TRANS_SINE)
	roteiro.tween_property(camera, "position", CAMERA_DA_CENA + position, 0.7)
	match acao:
		"tratar":
			roteiro_tratar()
		"admitir":
			roteiro_admitir(chapeu, lugar_do_chapeu)
		"tonico":
			roteiro_tonico()
	# Todos voltam à posição de descanso, e a câmera ao lugar da consulta.
	for boneco in elenco:
		for lado: String in ["E", "D"]:
			braco(boneco, lado, "solto", 0.4, true)
		cabeca(boneco, Vector3.ZERO, 0.4, true)
	roteiro.parallel().tween_property(camera, "position", lugar_da_camera, 0.4)
	await roteiro.finished

	roteiro = null
	for objeto: Node3D in [quinino, tonico, moeda]:
		objeto.reparent(self, false)
		objeto.hide()
	for boneco in elenco:
		boneco.posando = false
	$Interface.hide()


func _unhandled_input(evento: InputEvent) -> void:
	if roteiro == null:
		return
	if evento.is_action_pressed("falar") or evento.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		# Adianta o roteiro em um minuto: todos os gestos terminam de uma vez.
		roteiro.custom_step(60.0)


# --- Os três roteiros -------------------------------------------------------

func roteiro_tratar() -> void:
	dizer(0)
	braco(medico, "E", "peito", 0.5)
	pegar(quinino, medico, "E")
	pausa(1.2)
	entregar(quinino)
	beber(quinino)
	dizer(1)
	negar(paciente, 2)
	braco(paciente, "D", "solto", 0.5)
	dizer(2)
	cabeca(medico, Vector3(14, 0, 0), 0.4)
	cabeca(medico, Vector3.ZERO, 0.4)
	pausa(1.6)


func roteiro_admitir(chapeu: Node3D, lugar_do_chapeu: Transform3D) -> void:
	dizer(0)
	pausa(1.6)
	braco(medico, "E", "chapeu", 0.6)
	roteiro.tween_callback(func() -> void:
		chapeu.reparent(medico.get_node("%CotoveloE"))
		medico.get_node("%Cabelo").show())
	braco(medico, "E", "peito", 0.8)
	cabeca(medico, Vector3(22, 0, 0), 0.6, true)
	pausa(0.4)
	dizer(1)
	negar(medico, 2)
	pausa(1.6)
	dizer(2)
	cabeca(parente, Vector3(20, 0, 0), 0.5)
	cabeca(parente, Vector3.ZERO, 0.5)
	pausa(1.2)
	braco(medico, "E", "chapeu", 0.6)
	cabeca(medico, Vector3.ZERO, 0.6, true)
	roteiro.tween_callback(func() -> void:
		chapeu.reparent(medico.get_node("%Pescoco"), false)
		chapeu.transform = lugar_do_chapeu
		medico.get_node("%Cabelo").hide())


func roteiro_tonico() -> void:
	dizer(0)
	braco(medico, "E", "peito", 0.4)
	pegar(tonico, medico, "E")
	braco(medico, "E", "exibir", 0.6)
	inclinar(medico, -0.14, 0.6)
	cabeca(paciente, Vector3(-18, 0, 0), 0.6, true)
	cabeca(parente, Vector3(-18, 0, 0), 0.6, true)
	# Exibe a garrafa de um lado para o outro.
	for angulo: float in [25.0, -25.0, -5.0]:
		roteiro.tween_property(medico.get_node("%BracoE"), "rotation_degrees:y", angulo, 0.45)
	pausa(0.6)
	dizer(1)
	cabeca(medico, Vector3(0, 0, 10), 0.4)
	pausa(1.2)
	inclinar(medico, 0.0, 0.3)
	entregar(tonico)
	beber(tonico)
	dizer(2)
	pausa(1.4)
	braco(paciente, "D", "solto", 0.5)
	dizer(3)
	pagar()
	pausa(0.8)


# --- Os gestos: cada um entra no fim da fila, ou junto com o anterior --------

func passo(junto: bool) -> Tween:
	return roteiro.parallel() if junto else roteiro


func braco(quem: Node3D, lado: String, pose: String, tempo: float, junto := false) -> void:
	var ombro: Vector3 = POSES[pose][0]
	if lado == "D":
		# O braço direito é o esquerdo no espelho: dois dos ângulos trocam de sinal.
		ombro = Vector3(ombro.x, -ombro.y, -ombro.z)
	passo(junto).tween_property(quem.get_node("%Braco" + lado), "rotation_degrees", ombro, tempo)
	roteiro.parallel().tween_property(
		quem.get_node("%Cotovelo" + lado), "rotation_degrees:x", POSES[pose][1], tempo)


func cabeca(quem: Node3D, graus: Vector3, tempo: float, junto := false) -> void:
	passo(junto).tween_property(quem.get_node("%Pescoco"), "rotation_degrees", graus, tempo)


func negar(quem: Node3D, vezes: int) -> void:
	var pescoco: Node3D = quem.get_node("%Pescoco")
	for i in vezes:
		for angulo: float in [22.0, -22.0]:
			roteiro.tween_property(pescoco, "rotation_degrees:y", angulo, 0.28)
	roteiro.tween_property(pescoco, "rotation_degrees:y", 0.0, 0.2)


func inclinar(quem: Node3D, quanto: float, tempo: float) -> void:
	roteiro.parallel().tween_property(quem, "curvatura", quanto, tempo)


func dizer(numero: int) -> void:
	roteiro.tween_callback(func() -> void:
		%Fala.text = falas[numero]
		# Lê sem o nome de quem fala, que vem antes dos dois-pontos.
		var dono: String = falas[numero].get_slice(": ", 0)
		get_node("/root/Som").falar(falas[numero].trim_prefix(dono + ": "), 0.9 if dono == "Você" else 1.05, dono != "Você" and quem_fala_e_mulher(dono)))


# As fichas dizem quem veste saia, e o jogo usa isso para escolher a voz.
func quem_fala_e_mulher(dono: String) -> bool:
	return ficha_da_cena.veste.saia if dono == ficha_da_cena.nome else ficha_da_cena.veste_parente.saia


func pausa(tempo: float) -> void:
	roteiro.tween_interval(tempo)


# Põe o objeto na mão. A partir daí ele acompanha o braço sozinho.
func pegar(objeto: Node3D, quem: Node3D, lado: String) -> void:
	roteiro.tween_callback(func() -> void:
		objeto.reparent(quem.get_node("%Cotovelo" + lado), false)
		objeto.position = Vector3(0, -0.31, 0.05)
		objeto.rotation_degrees = Vector3(90, 0, 0)
		objeto.show())


# O médico dá um passo, os dois estendem a mão, e o objeto troca de dono.
func entregar(objeto: Node3D) -> void:
	var antes := medico.position
	roteiro.tween_property(medico, "position", antes + medico.basis.z * PASSO, 0.6)
	braco(medico, "E", "estender", 0.6, true)
	braco(paciente, "D", "receber", 0.6, true)
	cabeca(paciente, Vector3.ZERO, 0.6, true)
	pausa(0.2)
	pegar(objeto, paciente, "D")
	pausa(0.2)
	roteiro.tween_property(medico, "position", antes, 0.5)
	braco(medico, "E", "solto", 0.5, true)


func beber(objeto: Node3D) -> void:
	braco(paciente, "D", "boca", 0.7)
	cabeca(paciente, Vector3(-24, 0, 0), 0.4)
	pausa(0.9)
	cabeca(paciente, Vector3.ZERO, 0.3)
	roteiro.tween_callback(objeto.hide)


# O parente joga a moeda, e ela faz um arco até a mão do médico.
func pagar() -> void:
	braco(parente, "D", "peito", 0.4)
	pegar(moeda, parente, "D")
	braco(medico, "E", "estender", 0.4)
	braco(parente, "D", "estender", 0.25, true)
	var de: Node3D = parente.get_node("%MaoD")
	var ate: Node3D = medico.get_node("%MaoE")
	roteiro.tween_method(func(t: float) -> void:
		var reta := de.global_position.lerp(ate.global_position, t)
		moeda.global_position = reta + Vector3.UP * altura_do_arco(t, 0.5),
		0.0, 1.0, 0.7).set_trans(Tween.TRANS_LINEAR)
	pegar(moeda, medico, "E")
	braco(medico, "E", "peito", 0.4)


# Uma parábola: 0 no começo, a altura máxima na metade, 0 no fim.
static func altura_do_arco(t: float, maxima: float) -> float:
	return 4.0 * maxima * t * (1.0 - t)
