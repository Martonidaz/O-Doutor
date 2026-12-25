extends Control
# O placar da briga: a resistência de quem ataca, em cima da cabeça dele, e o fôlego do médico, embaixo.
# Só lê e desenha. Fora de uma briga não aparece.

const FONTE = preload("res://varal/alfa_slab_one.woff2")
const Briga = preload("res://regras/briga.gd")
const PAPEL := Color("efe2c0")
const TINTA := Color("1d1512")
const SANGUE := Color("c8402c")
const FOLEGO := Color("6fa35a")

var briga: Node3D


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if briga == null or briga.vila == null or briga.vila.conversando:
		return
	var ele: CharacterBody3D = briga.adversario()
	if ele == null:
		return
	var camera := get_viewport().get_camera_3d()
	var cabeca: Vector3 = ele.global_position + Vector3.UP * 2.05
	if not camera.is_position_behind(cabeca):
		var total: int = maxi(ele.vida, ele.get_meta("vida_cheia", ele.vida))
		ele.set_meta("vida_cheia", total)
		var largura := 22.0 * total
		var canto := camera.unproject_position(cabeca) - Vector2(largura / 2, 8)
		for i in total:
			var casa := Rect2(canto + Vector2(22 * i, 0), Vector2(19, 11))
			draw_rect(casa.grow(2), TINTA)
			draw_rect(casa, SANGUE if i < ele.vida else Color(PAPEL, 0.25))
	var meio := Vector2(size.x / 2, size.y - 66)
	barra(Rect2(meio - Vector2(110, 0), Vector2(220, 12)), Partida.folego, FOLEGO if Partida.folego > 0.2 else SANGUE)
	var nome: String = Briga.ARMAS[Partida.arma].nome if Partida.arma else "Mãos limpas"
	if Partida.arma == "garrucha":
		nome += "  (%d)" % Partida.chumbo
	var frase := tr("Fôlego   ·   " + nome)
	draw_string_outline(FONTE, meio + Vector2(-200, -8), frase, HORIZONTAL_ALIGNMENT_CENTER, 400, 16, 6, TINTA)
	draw_string(FONTE, meio + Vector2(-200, -8), frase, HORIZONTAL_ALIGNMENT_CENTER, 400, 16, PAPEL)


func barra(onde: Rect2, parte: float, cor: Color) -> void:
	draw_rect(onde.grow(3), TINTA)
	draw_rect(onde, Color(PAPEL, 0.25))
	draw_rect(Rect2(onde.position, Vector2(onde.size.x * clampf(parte, 0.0, 1.0), onde.size.y)), cor)
