extends Control
# O menu inicial: a capa de um cordel, com as escolhas penduradas no varal.

const VILA := "res://vila/vila.tscn"
const ABERTURA := "res://abertura/abertura.tscn"

@onready var opcoes: PanelContainer = %Opcoes


func _ready() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Som.musica("menu")
	Som.fundo("ambiente_dia", -10.0)
	%Continuar.visible = Partida.tem_guardada()
	%Continuar.pressed.connect(continuar)
	%Novo.pressed.connect(novo_jogo)
	%Novo.focus_exited.connect(avisar.bind(""))
	%AbrirOpcoes.pressed.connect(func() -> void:
		%Coluna.hide()
		opcoes.abrir())
	opcoes.fechou.connect(func() -> void:
		%Coluna.show()
		%AbrirOpcoes.grab_focus())
	%AbrirJunto.pressed.connect(func() -> void:
		%Coluna.hide()
		%Junto.abrir())
	%Junto.fechou.connect(func() -> void:
		%Coluna.show()
		%AbrirJunto.grab_focus())
	%Sair.pressed.connect(get_tree().quit)
	%Barbante.draw.connect(desenhar_barbante)
	(%Continuar if %Continuar.visible else %Novo).grab_focus()


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("ui_cancel") and opcoes.visible:
		opcoes.fechar()
		get_viewport().set_input_as_handled()
	elif evento.is_action_pressed("ui_cancel") and %Junto.visible:
		%Junto.fechar()
		get_viewport().set_input_as_handled()


# O cordão que segura os folhetos cede no meio, em parábola.
func desenhar_barbante() -> void:
	var pontos := PackedVector2Array()
	var largura: float = %Botoes.size.x
	for i in 25:
		var t := i / 12.0 - 1.0  # de -1 a 1
		pontos.append(Vector2(largura / 2 + t * (largura / 2 + 34), 2.0 - 12.0 * t * t))
	%Barbante.draw_polyline(pontos, Color("1d1512"), 3.0, true)


func continuar() -> void:
	if Partida.carregar():
		get_tree().change_scene_to_file(VILA)
		return
	# O arquivo existe, mas está estragado. O folheto diz isso, em vez de não fazer nada.
	%Continuar.aviso = "Esta partida não abre mais"
	%Continuar.disabled = true
	%Continuar.focus_mode = FOCUS_NONE
	%Continuar.queue_redraw()
	%Novo.grab_focus()


# Um jogo guardado só é apagado no segundo clique.
func novo_jogo() -> void:
	if Partida.tem_guardada() and %Novo.aviso == "":
		avisar("Apagar a partida guardada?")
		return
	Partida.comecar()
	get_tree().change_scene_to_file(ABERTURA)


func avisar(texto: String) -> void:
	%Novo.aviso = texto
	%Novo.text = "Apagar" if texto != "" else "Novo jogo"
	%Novo.queue_redraw()
