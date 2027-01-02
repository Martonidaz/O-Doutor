extends CanvasLayer
# O teclado na tela, para quem só tem o controle. Abre com o A em cima de qualquer lugar de escrever.
# Escreve direto no campo. Fecha com Menu, que aceita, ou com B, que devolve o que estava antes.

const FILEIRAS: Array[String] = ["1234567890", "qwertyuiop", "asdfghjklç", "zxcvbnm.-'", "áâãéêíóôõú"]
const LADO := 54.0  # pontos de cada tecla
const ESPERA := 0.4  # segundos segurando um botão até ele começar a repetir
const REPETE := 0.09
const PASSOS := {JOY_BUTTON_DPAD_LEFT: Vector2i(-1, 0), JOY_BUTTON_DPAD_RIGHT: Vector2i(1, 0), JOY_BUTTON_DPAD_UP: Vector2i(0, -1), JOY_BUTTON_DPAD_DOWN: Vector2i(0, 1)}

var campo: LineEdit
var antes := ""  # o que estava escrito quando abriu
var grandes := false  # maiúsculas
var teclas: Array[Array] = []  # os botões, fileira por fileira
var onde := Vector2i.ZERO  # coluna e fileira da tecla marcada
var alavanca := Vector2i.ZERO
var repetir := Callable()  # o que se repete enquanto o botão está apertado
var falta := 0.0
var escrito := Label.new()


func _init(alvo: LineEdit) -> void:
	campo = alvo
	antes = alvo.text
	layer = 11  # por cima dos controles de toque
	process_mode = PROCESS_MODE_ALWAYS  # no menu o jogo está parado


func _ready() -> void:
	var folha := PanelContainer.new()
	folha.theme = preload("res://menu/tema_cordel.tres")
	add_child(folha)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 5)
	folha.add_child(coluna)
	escrito.add_theme_font_size_override("font_size", 26)
	escrito.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # um nome não se traduz
	coluna.add_child(escrito)
	for letras in FILEIRAS:
		var fileira := nova_fileira(coluna)
		for letra in letras:
			nova_tecla(fileira, letra, func() -> void: escrever(letra.to_upper() if grandes else letra))
	var ultima := nova_fileira(coluna)
	nova_tecla(ultima, "Maiúsculas", mudar_tamanho)
	nova_tecla(ultima, "Espaço", escrever.bind(" "))
	nova_tecla(ultima, "Apagar", apagar)
	nova_tecla(ultima, "Pronto", fechar)
	var ajuda := Label.new()
	ajuda.text = Controle.no_aparelho(tr("A: escrever     X: apagar     Y: maiúsculas     Menu: pronto     B: desistir"))
	ajuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ajuda.add_theme_font_size_override("font_size", 16)
	coluna.add_child(ajuda)
	folha.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	folha.grow_horizontal = Control.GROW_DIRECTION_BOTH
	folha.grow_vertical = Control.GROW_DIRECTION_BOTH
	grandes = comeca_palavra()
	onde = Vector2i(0, 1)
	atualizar()


func nova_fileira(coluna: Container) -> HBoxContainer:
	var nova := HBoxContainer.new()
	nova.add_theme_constant_override("separation", 5)
	coluna.add_child(nova)
	teclas.append([])
	return nova


func nova_tecla(fileira: Container, texto: String, acao: Callable) -> void:
	var nova := Button.new()
	nova.text = texto
	nova.focus_mode = Control.FOCUS_NONE  # o foco continua no campo; quem marca a tecla é o "onde"
	nova.custom_minimum_size = Vector2(LADO, LADO - 6)
	nova.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nova.pressed.connect(acao)
	fileira.add_child(nova)
	teclas.back().append(nova)


# --- Os botões do controle ---------------------------------------------------

# Entrou por último na árvore, então ouve antes de todos. Nada do controle passa para o jogo.
func _input(evento: InputEvent) -> void:
	if not Controle.e_meu(evento):
		return
	if evento is InputEventJoypadMotion:
		get_viewport().set_input_as_handled()
		inclinar(evento)
	elif evento is InputEventJoypadButton:
		get_viewport().set_input_as_handled()
		if not evento.pressed:
			repetir = Callable()
		elif evento.button_index in PASSOS:
			insistir(andar.bind(PASSOS[evento.button_index]))
		else:
			match evento.button_index:
				JOY_BUTTON_A:
					teclas[onde.y][onde.x].pressed.emit()
				JOY_BUTTON_X:
					insistir(apagar)
				JOY_BUTTON_Y:
					mudar_tamanho()
				JOY_BUTTON_START:
					fechar()
				JOY_BUTTON_B:
					trocar_texto(antes)
					fechar()


# A alavanca vale como o direcional: um passo cada vez que sai do meio.
func inclinar(evento: InputEventJoypadMotion) -> void:
	if evento.axis > JOY_AXIS_LEFT_Y:
		return
	var valor := signi(roundi(evento.axis_value))  # de -0,5 a 0,5 é o meio
	var nova := Vector2i(valor, 0) if evento.axis == JOY_AXIS_LEFT_X else Vector2i(0, valor)
	var eixo := 0 if evento.axis == JOY_AXIS_LEFT_X else 1
	if alavanca[eixo] == valor:
		return
	alavanca[eixo] = valor
	if valor == 0:
		repetir = Callable()
	else:
		insistir(andar.bind(nova))


func insistir(acao: Callable) -> void:
	acao.call()
	repetir = acao
	falta = ESPERA


func _process(delta: float) -> void:
	# A tela de baixo fechou sozinha, ou outro botão tirou o campo dali.
	if not is_instance_valid(campo) or not campo.is_visible_in_tree():
		queue_free()
		return
	if repetir.is_valid():
		falta -= delta
		if falta <= 0.0:
			falta = REPETE
			repetir.call()
	escrito.text = campo.text + "_"


# Nas pontas, dá a volta. A última fileira tem só quatro teclas largas: a conta acha a que está embaixo do dedo.
func andar(passo: Vector2i) -> void:
	var quantas := teclas[onde.y].size()
	onde.x = posmod(onde.x + passo.x, quantas)
	if passo.y != 0:
		var meio := (onde.x + 0.5) / quantas
		onde.y = posmod(onde.y + passo.y, teclas.size())
		onde.x = int(meio * teclas[onde.y].size())
	atualizar()


# --- O texto -----------------------------------------------------------------

func escrever(letra: String) -> void:
	if campo.max_length > 0 and campo.text.length() >= campo.max_length:
		return
	trocar_texto(campo.text + letra)
	grandes = comeca_palavra()
	atualizar()


func apagar() -> void:
	trocar_texto(campo.text.left(-1))
	grandes = comeca_palavra()
	atualizar()


# Mudar o texto pelo código não avisa ninguém, e há quem guarde o nome a cada letra.
func trocar_texto(novo: String) -> void:
	if novo == campo.text:
		return
	campo.text = novo
	campo.caret_column = novo.length()
	campo.text_changed.emit(novo)


# Nome próprio: a primeira letra de cada palavra já vem grande.
func comeca_palavra() -> bool:
	return campo.text == "" or campo.text.ends_with(" ")


func mudar_tamanho() -> void:
	grandes = not grandes
	atualizar()


func atualizar() -> void:
	for y in teclas.size():
		for x in teclas[y].size():
			var tecla: Button = teclas[y][x]
			if y < FILEIRAS.size():
				tecla.text = FILEIRAS[y][x].to_upper() if grandes else FILEIRAS[y][x]
			if Vector2i(x, y) == onde:
				tecla.add_theme_stylebox_override("normal", tecla.get_theme_stylebox("pressed"))
				tecla.add_theme_color_override("font_color", tecla.get_theme_color("font_pressed_color"))
			else:
				tecla.remove_theme_stylebox_override("normal")
				tecla.remove_theme_color_override("font_color")


func fechar() -> void:
	campo.grab_focus()
	queue_free()
