extends PanelContainer
# "Como avançar": o que fazer agora e como o jogo anda.

signal fechou
signal rever  # a pessoa quer ver a casa e o consultório outra vez

const LETRA_GROSSA = preload("res://varal/alfa_slab_one.woff2")
const TAMANHO := Vector2(820, 400)
const DESCE := 60  # pontos a cada seta

var textos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/guia.json"))
var rolo := ScrollContainer.new()
var agora := Label.new()
var ver := Button.new()
var voltar := Button.new()


func _ready() -> void:
	theme = preload("res://menu/tema_cordel.tres")
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 12)
	add_child(coluna)
	coluna.add_child(escrito(textos.titulo, 28, true))
	rolo.custom_minimum_size = TAMANHO
	rolo.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	coluna.add_child(rolo)
	var lista := VBoxContainer.new()
	lista.size_flags_horizontal = SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", 8)
	rolo.add_child(lista)
	quebrar(agora, 20)
	lista.add_child(agora)
	for parte: Dictionary in textos.partes:
		lista.add_child(escrito(parte.titulo, 20, true))
		lista.add_child(escrito(parte.texto, 18, false))
	var botoes := HBoxContainer.new()
	botoes.add_theme_constant_override("separation", 10)
	coluna.add_child(botoes)
	for botao: Button in [voltar, ver]:
		botao.size_flags_horizontal = SIZE_EXPAND_FILL
		botoes.add_child(botao)
	voltar.text = textos.voltar
	voltar.pressed.connect(fechar)
	ver.text = textos.rever
	ver.pressed.connect(rever.emit)


func quebrar(texto: Label, corpo: int) -> void:
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.size_flags_horizontal = SIZE_EXPAND_FILL
	texto.mouse_filter = MOUSE_FILTER_PASS
	texto.add_theme_font_size_override("font_size", corpo)


func escrito(texto: String, corpo: int, grosso: bool) -> Label:
	var novo := Label.new()
	quebrar(novo, corpo)
	novo.text = texto
	if grosso:
		novo.add_theme_font_override("font", LETRA_GROSSA)
	return novo


func abrir() -> void:
	var vila := get_tree().current_scene
	agora.text = tr(textos.agora) + tr(vila.proximo_passo()) if vila.has_method("proximo_passo") else ""
	ver.disabled = not vila.has_method("pode_passear") or not vila.pode_passear()
	show()
	rolo.scroll_vertical = 0
	voltar.grab_focus()


# As setas rolam a página, sem precisar do mouse.
func _input(evento: InputEvent) -> void:
	if visible and (evento.is_action_pressed("ui_down", true) or evento.is_action_pressed("ui_up", true)):
		rolo.scroll_vertical += DESCE if evento.is_action("ui_down") else -DESCE
		get_viewport().set_input_as_handled()


func fechar() -> void:
	hide()
	fechou.emit()
