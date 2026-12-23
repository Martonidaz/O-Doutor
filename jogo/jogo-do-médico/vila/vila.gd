extends Node3D
# A vila: percebe quando o médico chega perto do Tonho e abre a consulta.

const TelaConsulta = preload("res://telas/consulta.tscn")
const ARQUIVO_DE_TEXTOS := "res://textos/vila.json"
const ALCANCE := 2.6  # metros: a que distância dá para conversar

var textos: Dictionary
var conversando := false
var atendido := false

@onready var jogador: CharacterBody3D = $Jogador
@onready var pacientes: Node3D = $Pacientes
@onready var tonho: Node3D = $Pacientes/Tonho
@onready var lugar_do_medico: Marker3D = $LugarDoMedico
@onready var camera_da_conversa: Camera3D = $CameraDaConversa
@onready var objetivo: Label = %Objetivo
@onready var dica: Label = %Dica
@onready var controles: Label = %Controles
@onready var lugar_da_consulta: Control = %LugarDaConsulta
@onready var cortina: ColorRect = %Cortina


func _ready() -> void:
	textos = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO_DE_TEXTOS))
	objetivo.text = textos.objetivo
	dica.text = textos.falar
	controles.text = textos.controles
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(_delta: float) -> void:
	dica.visible = pode_falar()


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("falar") and pode_falar():
		abrir_consulta()
	elif evento.is_action_pressed("novo_dia") and atendido and not conversando:
		get_tree().reload_current_scene()


func pode_falar() -> bool:
	if conversando or atendido:
		return false
	return jogador.global_position.distance_to(tonho.global_position) <= ALCANCE


func abrir_consulta() -> void:
	conversando = true
	jogador.ativo = false
	await escurecer(1.0)
	# Com a tela preta, põe cada um no seu lugar e troca de câmera.
	jogador.global_position = lugar_do_medico.global_position
	jogador.velocity = Vector3.ZERO
	jogador.boneco.rotation.y = lugar_do_medico.global_rotation.y
	camera_da_conversa.make_current()
	objetivo.hide()
	controles.hide()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var tela := TelaConsulta.instantiate()
	tela.na_vila = true
	tela.terminou.connect(fechar_consulta.bind(tela))
	lugar_da_consulta.add_child(tela)
	await escurecer(0.0)


func fechar_consulta(tela: Control) -> void:
	await escurecer(1.0)
	tela.queue_free()
	pacientes.queue_free()
	atendido = true
	conversando = false
	jogador.get_node("BracoDaCamera/Camera").make_current()
	objetivo.text = textos.depois
	objetivo.show()
	controles.show()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	jogador.ativo = true
	await escurecer(0.0)


# Leva a cortina preta até a opacidade pedida: 1 cobre tudo, 0 some.
func escurecer(opacidade: float) -> void:
	var animacao := create_tween()
	animacao.tween_property(cortina, "modulate:a", opacidade, 0.3)
	await animacao.finished
