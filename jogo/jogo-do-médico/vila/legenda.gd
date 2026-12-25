extends Label
# A legenda de uma fala. Ganha um fundo escuro ou some quando a voz já diz tudo, conforme as opções.
# Quem escreve em "text" não precisa saber de nada disso.

const OPACIDADE := {"nenhum": 0.0, "claro": 0.55, "escuro": 0.85}
const FOLGA := Vector2(14, 6)

var fundo := Control.new()


func _ready() -> void:
	fundo.show_behind_parent = true
	fundo.mouse_filter = MOUSE_FILTER_IGNORE
	fundo.draw.connect(desenhar_fundo)
	add_child(fundo)
	draw.connect(fundo.queue_redraw)  # o texto mudou: o fundo muda junto


func _process(_delta: float) -> void:
	# self_modulate esconde só as letras. O modulate fica livre para as cenas que fazem a legenda sumir aos poucos.
	self_modulate.a = 0.0 if Preferencias.ja_se_ouve(text) else 1.0
	fundo.visible = self_modulate.a > 0.0 and text != "" and OPACIDADE[Preferencias.valores.fundo] > 0.0


func desenhar_fundo() -> void:
	fundo.draw_rect(area_do_texto().grow_individual(FOLGA.x, FOLGA.y, FOLGA.x, FOLGA.y), Color(0.05, 0.03, 0.02, OPACIDADE[Preferencias.valores.fundo]))


# O retângulo em volta das linhas, e não o do Label inteiro, que é bem mais largo.
func area_do_texto() -> Rect2:
	var letra := get_theme_font("font")
	var corpo := get_theme_font_size("font_size")
	var medida := letra.get_multiline_string_size(atr(text), HORIZONTAL_ALIGNMENT_CENTER, size.x, corpo)
	var altura := float(get_line_count() * get_line_height())
	var topo := 0.0
	if vertical_alignment == VERTICAL_ALIGNMENT_BOTTOM:
		topo = size.y - altura
	elif vertical_alignment == VERTICAL_ALIGNMENT_CENTER:
		topo = (size.y - altura) / 2
	return Rect2((size.x - medida.x) / 2, topo, medida.x, altura)
