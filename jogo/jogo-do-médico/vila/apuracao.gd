extends Control
# A contagem dos votos: cada papel que sai da caixa vira um risco na lousa, em grupos de cinco.

signal acabou

const FONTE = preload("res://varal/alfa_slab_one.woff2")
const LOUSA := Color("22302a")
const GIZ := Color("f1ead6")
const POR_SEGUNDO := 4.0
const LARGURA := 13.0  # entre um risco e outro, em pontos

var textos: Dictionary  # a parte "apuracao" e os candidatos de textos/politica.json
var candidatos: Dictionary
var conta := {}
var contados := 0.0
var fim := false


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	hide()


func mostrar(resultado: Dictionary) -> void:
	conta = resultado
	contados = 0.0
	fim = false
	show()


func _process(delta: float) -> void:
	if not visible or fim:
		return
	var antes := int(contados)
	# Os cinco últimos saem devagar: é quando todo mundo para de conversar.
	contados += delta * (POR_SEGUNDO if conta.total - contados > 5 else POR_SEGUNDO / 2.5)
	if int(contados) != antes:
		Som.tocar("folhas", null, 1.3, -10.0)
	if contados >= conta.total:
		terminar()
	queue_redraw()


func terminar() -> void:
	contados = conta.total
	fim = true
	Som.tocar("sino", null, 1.2, -8.0)
	queue_redraw()


# O primeiro toque conta o que falta, e o segundo segue.
func _input(evento: InputEvent) -> void:
	if not visible or get_tree().paused:
		return
	var tocou: bool = (evento is InputEventMouseButton or evento is InputEventScreenTouch) and evento.pressed and evento.device != InputEvent.DEVICE_ID_EMULATION
	if tocou or evento.is_action_pressed("falar") or evento.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		if fim:
			hide()
			acabou.emit()
		else:
			terminar()


func ate_agora(quem: String) -> int:
	return conta.papeis.slice(0, int(contados)).count(quem)


func escrever(texto: String, onde: Vector2, corpo: int, cor := GIZ) -> void:
	draw_string(FONTE, onde, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo, cor)


func _draw() -> void:
	if conta.is_empty():
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("4a3222"))
	draw_rect(Rect2(22, 22, size.x - 44, size.y - 44), LOUSA)
	escrever(tr(textos.titulo), Vector2(56, 84), 36)
	var altura := minf((size.y - 190) / conta.votos.size(), 96.0)
	var i := 0
	for quem: String in conta.votos:
		var y := 118 + altura * i + altura / 2
		var cor := Color(candidatos[quem].cor).lightened(0.35)
		var ganhou: bool = fim and quem == conta.vencedor
		draw_rect(Rect2(56, y - 22, 10, 34), cor)
		escrever(tr(candidatos[quem].curto), Vector2(80, y + 6), 26, cor if ganhou else GIZ)
		riscar(ate_agora(quem), Vector2(300, y - 18), cor)
		escrever(str(ate_agora(quem)), Vector2(size.x - 120, y + 10), 32, cor if ganhou else GIZ)
		if ganhou:
			draw_rect(Rect2(46, y - 34, size.x - 92, 58), cor, false, 3.0)
		i += 1
	var embaixo := tr(textos.ajuda)
	if fim:
		embaixo = tr(textos.ganhou).format({"nome": tr(candidatos[conta.vencedor].nome), "votos": conta.votos[conta.vencedor], "total": conta.total})
	escrever(embaixo, Vector2(56, size.y - 48), 20)


# Quatro riscos em pé e um atravessado: assim o olho conta de cinco em cinco.
func riscar(quantos: int, onde: Vector2, cor: Color) -> void:
	for n in quantos:
		var grupo := n / 5
		var x := onde.x + grupo * (LARGURA * 5 + 8)
		if n % 5 == 4:
			draw_line(Vector2(x - 6, onde.y + 26), Vector2(x + LARGURA * 3 + 6, onde.y + 4), cor, 3.0, true)
		else:
			draw_line(Vector2(x + LARGURA * (n % 5), onde.y), Vector2(x + LARGURA * (n % 5) - 1, onde.y + 30), cor, 3.0, true)
