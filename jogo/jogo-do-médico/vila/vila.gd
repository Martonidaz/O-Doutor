extends Node3D
# A vila: percebe quando o médico chega perto do Tonho e abre a consulta.

const TelaConsulta = preload("res://telas/consulta.tscn")
const ARQUIVO_DE_TEXTOS := "res://textos/vila.json"
const ARQUIVO_DA_CONSULTA := "res://textos/consulta.json"
const ALCANCE := 2.6  # metros: a que distância dá para conversar

var textos: Dictionary
var textos_da_consulta: Dictionary
var ficha: Dictionary  # o paciente de hoje
var conversando := false

@onready var jogador: CharacterBody3D = $Jogador
@onready var pacientes: Node3D = $Pacientes
@onready var tonho: Node3D = $Pacientes/Tonho
@onready var lugar_do_medico: Marker3D = $LugarDoMedico
@onready var camera_da_conversa: Camera3D = $CameraDaConversa
@onready var objetivo: Label = %Objetivo
@onready var noticias: Label = %Noticias
@onready var dica: Label = %Dica
@onready var controles: Label = %Controles
@onready var lugar_da_consulta: Control = %LugarDaConsulta
@onready var cortina: ColorRect = %Cortina


func _ready() -> void:
	textos = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO_DE_TEXTOS))
	textos_da_consulta = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO_DA_CONSULTA))
	controles.text = textos.controles
	$Moradores/Juca.preparar(textos.moradores.Juca, faixa(Partida.fama, 40, 60), jogador)
	$Moradores/Zefa.preparar(textos.moradores.Zefa, faixa(Partida.honra, -15, 15), jogador)
	noticias.text = "\n".join(Partida.noticias.map(contar))
	if Partida.tem_paciente():
		receber_paciente()
	else:
		pacientes.queue_free()
		objetivo.text = textos.fim if Partida.semana_acabou() else textos.sem_paciente.format({"dia": Partida.dia})
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func receber_paciente() -> void:
	var fichas: Array = textos_da_consulta.pacientes
	ficha = fichas[(Partida.dia - 1) % fichas.size()]
	vestir(tonho, ficha.veste)
	vestir($Pacientes/Filha, ficha.veste_parente)
	objetivo.text = textos.objetivo.format({"dia": Partida.dia, "nome": ficha.nome})
	dica.text = textos.falar.format(ficha)


func vestir(boneco: Node3D, veste: Dictionary) -> void:
	boneco.cor_roupa = Color(veste.roupa)
	if veste.saia:
		boneco.cor_calca = Color(veste.roupa)
	boneco.usa_chapeu = veste.chapeu
	boneco.usa_saia = veste.saia


# Transforma um caso guardado pela Partida na frase que a vila conta.
func contar(caso: Dictionary) -> String:
	var quem: Dictionary = {}
	for candidato: Dictionary in textos_da_consulta.pacientes:
		if candidato.id == caso.paciente:
			quem = candidato
	var frases: Dictionary = textos_da_consulta.noticias
	var frase: String = frases[caso.acao + ("_doente" if caso.doente else "_outra")].format(quem)
	return frase + " " + frases.descoberto if caso.descoberto else frase


# Troca um número por uma de três faixas, que é o que as pessoas percebem.
static func faixa(valor: int, limite_baixo: int, limite_alto: int) -> String:
	if valor <= limite_baixo:
		return "baixa"
	return "alta" if valor >= limite_alto else "media"


func _process(_delta: float) -> void:
	dica.visible = pode_falar()


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("falar") and pode_falar():
		abrir_consulta()
	elif evento.is_action_pressed("novo_dia") and not Partida.tem_paciente() and not conversando:
		if Partida.semana_acabou():
			Partida.nova_semana()
		else:
			Partida.dormir()
		get_tree().reload_current_scene()


func pode_falar() -> bool:
	if conversando or not Partida.tem_paciente():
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
	noticias.hide()
	controles.hide()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var tela := TelaConsulta.instantiate()
	tela.na_vila = true
	tela.encenar = encenar
	tela.terminou.connect(fechar_consulta.bind(tela))
	lugar_da_consulta.add_child(tela)
	await escurecer(0.0)


func encenar(acao: String) -> void:
	var elenco: Array[Node3D] = [jogador.boneco, tonho, $Pacientes/Filha]
	await $Encenacao.encenar(acao, elenco, camera_da_conversa, ficha)


func fechar_consulta(tela: Control) -> void:
	await escurecer(1.0)
	tela.queue_free()
	pacientes.queue_free()
	conversando = false
	jogador.get_node("BracoDaCamera/Camera").make_current()
	objetivo.text = textos.depois.format(ficha)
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
