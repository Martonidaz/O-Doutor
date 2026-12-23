extends Node3D
# O menu inicial. Ao fundo, Bento anda sozinho pela estrada, sem nunca chegar.

const VILA := "res://vila/vila.tscn"
const ABERTURA := "res://abertura/abertura.tscn"

var bento: Node3D
var camera := Camera3D.new()
var vai_apagar := false

@onready var palco: Node3D = $Palco
@onready var opcoes: PanelContainer = %Opcoes


func _ready() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	bento = palco.pessoa(Vector3.ZERO, PI, palco.BENTO)
	camera.fov = 45.0
	add_child(camera)
	camera.make_current()
	Som.musica("menu")
	Som.fundo("ambiente_dia", -10.0)
	%Continuar.visible = Partida.tem_guardada()
	%Continuar.pressed.connect(continuar)
	%Novo.pressed.connect(novo_jogo)
	%AbrirOpcoes.pressed.connect(func() -> void:
		%Botoes.hide()
		opcoes.abrir())
	opcoes.fechou.connect(func() -> void:
		%Botoes.show()
		%AbrirOpcoes.grab_focus())
	%Sair.pressed.connect(get_tree().quit)
	(%Continuar if %Continuar.visible else %Novo).grab_focus()


func _process(delta: float) -> void:
	bento.animar(1.6, delta)
	# A paisagem se repete a cada 24 metros. Voltar para trás nessa hora não se nota.
	bento.position.z = fposmod(bento.position.z - 1.6 * delta, palco.VOLTA)
	camera.position = bento.position + Vector3(2.6, 1.25, 3.6)
	camera.look_at(bento.position + Vector3(-1.5, 1.2, 0))


func continuar() -> void:
	if Partida.carregar():
		get_tree().change_scene_to_file(VILA)


# Um jogo guardado só é apagado no segundo clique.
func novo_jogo() -> void:
	if Partida.tem_guardada() and not vai_apagar:
		vai_apagar = true
		%Novo.text = "Apagar a partida guardada e começar"
		return
	Partida.comecar()
	get_tree().change_scene_to_file(ABERTURA)
