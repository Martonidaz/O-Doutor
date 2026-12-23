extends Control
# O mapa redondo do canto. O médico fica no meio e o que ele vê na frente fica em cima.

const RAIO := 78.0  # pontos na tela
const METROS := 38.0  # quantos metros cabem do meio até a borda

var vila: Node3D


func _ready() -> void:
	custom_minimum_size = Vector2.ONE * RAIO * 2


func _process(_delta: float) -> void:
	queue_redraw()


# Do chão da vila para a tela: tira a posição do médico e gira junto com a câmera.
func na_tela(lugar: Vector3) -> Vector2:
	var reta: Vector3 = (lugar - vila.jogador.global_position).rotated(Vector3.UP, -vila.jogador.braco.rotation.y)
	return Vector2(reta.x, reta.z) * RAIO / METROS


func ponto(lugar: Vector3, cor: Color, raio: float, prende := false) -> void:
	var onde := na_tela(lugar)
	if onde.length() > RAIO - 5:
		if not prende:
			return
		onde = onde.normalized() * (RAIO - 5)  # o que importa fica preso na borda
	draw_circle(Vector2.ONE * RAIO + onde, raio, cor)


func _draw() -> void:
	if vila == null or vila.jogador.global_position.x > 60:
		return
	var meio := Vector2.ONE * RAIO
	draw_circle(meio, RAIO, Color(0.55, 0.42, 0.28, 0.75))
	for casa: Node3D in vila.get_node("Casas").get_children():
		var onde := na_tela(casa.global_position)
		if onde.length() < RAIO - 9:
			var canto: float = 2.3 * RAIO / METROS
			draw_set_transform(meio + onde, vila.jogador.braco.rotation.y - casa.global_rotation.y)
			draw_rect(Rect2(-canto, -canto * 0.8, canto * 2, canto * 1.6), Color(0.32, 0.2, 0.14, 0.9))
			draw_set_transform(Vector2.ZERO)
	for erva: Node3D in vila.get_node("Ervas").get_children():
		if erva.visible:
			ponto(erva.global_position, Color("7fc05a"), 2.5)
	ponto(vila.get_node("PortaDoBento").global_position, Color("6fb4e0"), 4.0, true)
	if Partida.tem_paciente():
		ponto(vila.tonho.global_position, Color("ffd76a"), 4.5, true)
	if vila.cultura.entrega:
		ponto(vila.cultura.destino.global_position, Color("8fe0ff"), 5.5, true)
	if vila.cena.espera_na_rua():
		ponto(vila.cena.palco.global_position, Color("ff9a3c"), 5.5, true)
	if vila.cavalo.get_parent() == vila:
		ponto(vila.cavalo.global_position, Color("d9a066"), 3.5, true)
	for alguem in vila.get_node("Gente").get_children():
		match alguem.papel:
			"soldado":
				ponto(alguem.global_position, Color("ff5040"), 4.0, true)
			"capanga":
				ponto(alguem.global_position, Color("b03cff"), 4.0, true)
			"devoto":
				ponto(alguem.global_position, Color.WHITE, 2.5)
	draw_arc(meio, RAIO, 0, TAU, 48, Color(0.15, 0.1, 0.07, 0.9), 3.0, true)
	var seta := PackedVector2Array([meio + Vector2(0, -8), meio + Vector2(5.5, 6), meio + Vector2(0, 3), meio + Vector2(-5.5, 6)])
	var giro: float = vila.jogador.braco.rotation.y - vila.jogador.boneco.rotation.y + PI
	for i in seta.size():
		seta[i] = (seta[i] - meio).rotated(giro) + meio
	draw_colored_polygon(seta, Color.WHITE)
