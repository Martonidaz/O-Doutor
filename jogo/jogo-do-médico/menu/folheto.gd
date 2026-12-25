extends Button
# Um botão do menu inicial em forma de folheto: papel, gravura, nome e prendedor.
# Continua sendo um botão, então o mouse, o dedo, o teclado e o controle funcionam sem mais nada.

const Varal = preload("res://varal/varal.gd")
const GRAVURAS = preload("res://menu/gravuras.svg")
const TINTA := Color("1d1512")

@export var gravura := 0  # qual das quatro figuras
@export var papel := Color("efe2c0")

var aviso := ""  # quando preenchido, toma o lugar da figura
var tempo := 0.0
var escolhido := false


func _ready() -> void:
	pivot_offset = Vector2(size.x / 2, 0)
	resized.connect(func() -> void: pivot_offset = Vector2(size.x / 2, 0))
	for sinal: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited]:
		sinal.connect(conferir)


# Quem acaba de ser escolhido balança, como se o dedo tivesse encostado no papel.
func conferir() -> void:
	var agora := has_focus() or is_hovered()
	if agora and not escolhido:
		tempo = 1.4
	escolhido = agora
	queue_redraw()


func _process(delta: float) -> void:
	if tempo <= 0:
		return
	tempo = maxf(0.0, tempo - delta)
	rotation = sin((1.4 - tempo) * 11.0) * 0.09 * tempo / 1.4


func _draw() -> void:
	var folha := Rect2(Vector2.ZERO, size)
	Varal.figura(self, "papel", Rect2(folha.position + Vector2(4, 5), size), Color(TINTA, 0.55))
	Varal.figura(self, "papel", folha, papel)
	if escolhido:
		draw_rect(folha.grow(1), TINTA, false, 6.0)
	if aviso != "":
		escrever(tr(aviso), 36, 16, 4)
	else:
		var casa := Vector2(GRAVURAS.get_width() / 4.0, GRAVURAS.get_height())
		var lado := size.x - 28
		draw_texture_rect_region(GRAVURAS, Rect2(14, 18, lado, lado), Rect2(Vector2(gravura * casa.x, 0), casa))
	escrever(tr(text), size.y - 24, 19, 1)
	Varal.figura(self, "prendedor", Rect2(size.x / 2 - 12, -14, 24, 28))


func escrever(texto: String, y: float, corpo: int, linhas: int) -> void:
	var largura := size.x - 28
	if linhas == 1:
		var ocupa := Varal.FONTE.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo).x
		corpo = mini(corpo, floori(corpo * largura / ocupa))
		draw_string(Varal.FONTE, Vector2(14, y), texto, HORIZONTAL_ALIGNMENT_CENTER, largura, corpo, TINTA)
	else:
		draw_multiline_string(Varal.FONTE, Vector2(14, y), texto, HORIZONTAL_ALIGNMENT_CENTER, largura, corpo, linhas, TINTA)
