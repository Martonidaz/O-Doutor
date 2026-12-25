extends PanelContainer
# "O que você mudou": o que o doutor fez e o que aconteceu dias depois por causa disso, do mais novo ao mais antigo.

signal fechou

const LETRA_GROSSA = preload("res://varal/alfa_slab_one.woff2")
const TAMANHO := Vector2(820, 400)

var textos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/borboleta.json")).rua
var rolo := ScrollContainer.new()
var fios := Label.new()
var voltar := Button.new()


func _ready() -> void:
	theme = preload("res://menu/tema_cordel.tres")
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 12)
	add_child(coluna)
	var titulo := Label.new()
	titulo.text = textos.carta
	titulo.add_theme_font_override("font", LETRA_GROSSA)
	titulo.add_theme_font_size_override("font_size", 28)
	coluna.add_child(titulo)
	rolo.custom_minimum_size = TAMANHO
	rolo.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	coluna.add_child(rolo)
	fios.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fios.size_flags_horizontal = SIZE_EXPAND_FILL
	fios.mouse_filter = MOUSE_FILTER_PASS
	fios.add_theme_font_size_override("font_size", 18)
	rolo.add_child(fios)
	voltar.text = textos.carta_voltar
	voltar.pressed.connect(fechar)
	coluna.add_child(voltar)


func abrir() -> void:
	show()
	var linhas: Array = Partida.teia.duplicate()
	linhas.reverse()
	fios.text = "\n\n".join(linhas.map(func(fio: Dictionary) -> String: return textos.carta_fio.format(fio))) if linhas else textos.carta_vazia
	rolo.scroll_vertical = 0
	voltar.grab_focus()


# As setas rolam a lista, sem precisar do mouse.
func _input(evento: InputEvent) -> void:
	if visible and (evento.is_action_pressed("ui_down", true) or evento.is_action_pressed("ui_up", true)):
		rolo.scroll_vertical += 60 if evento.is_action("ui_down") else -60
		get_viewport().set_input_as_handled()


func fechar() -> void:
	hide()
	fechou.emit()
