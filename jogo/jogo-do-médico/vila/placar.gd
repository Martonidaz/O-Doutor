extends Control
# O placar da briga: a resistência de quem ataca, em cima da cabeça dele, e o fôlego do médico, embaixo.
# Só lê e desenha. Fora de uma briga não aparece.

const FONTE = preload("res://varal/alfa_slab_one.woff2")
const Briga = preload("res://regras/briga.gd")
const Capoeira = preload("res://regras/capoeira.gd")
const CASA := Vector2(132, 46)  # o tamanho de cada golpe na tela: cabe um dedo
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
	for i in golpes().size():
		desenhar_golpe(i)
	var ele: Node3D = briga.adversario()
	if ele == null:
		return
	var camera := get_viewport().get_camera_3d()
	var cabeca: Vector3 = ele.global_position + Vector3.UP * (2.05 if ele is CharacterBody3D else 1.3)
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


# Os golpes que dá para usar agora: numa briga, os que já sabe; na roda, só o que está treinando.
func golpes() -> Array:
	if briga == null or briga.vila == null or briga.vila.conversando or briga.vila.perigo.escolha.visible:
		return []
	var roda: Node3D = briga.vila.perigo.roda
	if roda.ligada:
		return [roda.ensinando] if roda.ensinando >= 0 else []
	return range(Partida.capoeira) if briga.adversario() else []


func lugar_do_golpe(i: int) -> Rect2:
	var todos := golpes().size()
	return Rect2(Vector2(size.x / 2 - todos * (CASA.x + 8) / 2 + i * (CASA.x + 8), size.y - (100 if briga.vila.perigo.roda.ligada else 200)), CASA)  # numa briga, acima da dica


# A tecla, o nome e uma barrinha que enche enquanto o golpe descansa.
func desenhar_golpe(i: int) -> void:
	var qual: int = golpes()[i]
	var onde := lugar_do_golpe(i)
	var cheio := Capoeira.pronto(qual, briga.descanso[qual])
	draw_rect(onde.grow(2), TINTA)
	draw_rect(onde, Color("5a3a1e") if cheio >= 1.0 else Color("33241a"))
	draw_rect(Rect2(onde.position + Vector2(0, CASA.y - 6), Vector2(CASA.x * cheio, 6)), Color("ffd257"))
	var frase: String = "%d  %s" % [qual + 1, Capoeira.GOLPES[qual].nome]
	draw_string(FONTE, onde.position + Vector2(0, 28), frase, HORIZONTAL_ALIGNMENT_CENTER, CASA.x, 16, PAPEL if cheio >= 1.0 else Color(PAPEL, 0.5))


# O dedo na tela: quem pergunta é toque/toque.gd.
func tocar(lugar: Vector2) -> bool:
	for i in golpes().size():
		if lugar_do_golpe(i).grow(6).has_point(lugar):
			briga.jogar_capoeira(golpes()[i])
			return true
	return false


func barra(onde: Rect2, parte: float, cor: Color) -> void:
	draw_rect(onde.grow(3), TINTA)
	draw_rect(onde, Color(PAPEL, 0.25))
	draw_rect(Rect2(onde.position, Vector2(onde.size.x * clampf(parte, 0.0, 1.0), onde.size.y)), cor)
