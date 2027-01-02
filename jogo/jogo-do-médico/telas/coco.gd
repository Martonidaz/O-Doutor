extends "res://telas/jogo_de_mesa.gd"
# A roda de coco: as batidas descem por dois trilhos, a pisada à esquerda e a palma à direita, e pedem o tempo certo.
# A toada e o valor de cada batida estão em regras/passatempos.gd.

const Regras = preload("res://regras/passatempos.gd")
const DESCE := 1.6  # segundos que a batida leva do alto até a linha
const LADOS: Array[String] = ["pisada", "palma"]

var notas: Array[Dictionary] = []
var tempo := 0.0
var feito := 0.0  # a soma do que as batidas valeram
var seguidas := 0
var maior := 0
var brilho := {"pisada": 0.0, "palma": 0.0}
var tambor := 0  # quantas batidas o atabaque já deu


func comecar() -> void:
	notas = Regras.toada(dado, descuido < 0.2)
	area.draw.connect(desenhar)
	area.gui_input.connect(tocar)
	recado.text = textos.comeca
	botao(textos.pisada, bater.bind("pisada")).grab_focus()
	botao(textos.palma, bater.bind("palma"))
	contar()


func contar() -> void:
	placar.text = textos.placar.format({"seguidas": seguidas, "maior": maior, "quanto": por_cento()})


func por_cento() -> int:
	return roundi(100.0 * feito / maxi(notas.size(), 1))


# A metade esquerda da mesa é o pé, e a direita é a mão: no celular se joga com os dois polegares.
func tocar(evento: InputEvent) -> void:
	if evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT:
		bater("pisada" if evento.position.x < area.size.x / 2 else "palma")


func _input(evento: InputEvent) -> void:
	if acabou or notas.is_empty() or evento.is_echo():
		return
	for par: Array in [["esquerda", "pisada"], ["ui_left", "pisada"], ["direita", "palma"], ["ui_right", "palma"]]:
		if evento.is_action_pressed(par[0]):
			bater(par[1])
			get_viewport().set_input_as_handled()
			return


# Vale a batida daquele trilho que estiver mais perto da linha agora.
func bater(lado: String) -> void:
	if acabou:
		return
	brilho[lado] = 0.18
	Som.tocar("passo1" if lado == "pisada" else "madeira", null, 0.8 if lado == "pisada" else 1.7, -4.0)
	var melhor := {}
	for nota in notas:
		if nota.lado == lado and not nota.has("valeu") and absf(nota.quando - tempo) <= Regras.QUASE:
			if melhor.is_empty() or absf(nota.quando - tempo) < absf(melhor.quando - tempo):
				melhor = nota
	if melhor.is_empty():
		seguidas = 0
		recado.text = textos.fora
	else:
		melhor.valeu = Regras.valor_da_batida(melhor.quando - tempo)
		feito += melhor.valeu
		seguidas += 1
		maior = maxi(maior, seguidas)
		recado.text = textos.cheia if melhor.valeu == 1.0 else (textos.adiantou if melhor.quando > tempo else textos.atrasou)
	contar()


func _process(delta: float) -> void:
	if notas.is_empty() or acabou:
		return
	tempo += delta
	if tempo >= tambor * Regras.BATIDA:
		Som.tocar("atabaque", null, 1.0 if tambor % 4 == 0 else 1.35, -6.0 if tambor % 4 == 0 else -12.0)
		tambor += 1
	for lado: String in LADOS:
		brilho[lado] = maxf(brilho[lado] - delta, 0.0)
	for nota in notas:
		if not nota.has("valeu") and tempo - nota.quando > Regras.QUASE:
			nota.valeu = 0.0
			seguidas = 0
			recado.text = textos.passou
			contar()
	if tempo > notas[-1].quando + 1.0:
		var dele := roundi(100.0 * (1.0 - descuido) + dado.randf_range(-8, 4))
		var como := Regras.quem_ganhou(por_cento(), dele)
		encerrar(como, ({1: textos.ganhou, -1: textos.perdeu, 0: textos.empatou}[como]).format({"quanto": por_cento(), "rival": rival, "dele": dele}))
	area.queue_redraw()


func desenhar() -> void:
	area.draw_rect(Rect2(Vector2.ZERO, area.size), Color("3a2418"))
	var linha := area.size.y * 0.82
	for i in 2:
		var x := area.size.x * (0.32 + 0.36 * i)
		var cor := Color("d9813c") if i == 0 else Color("e8d3a4")
		area.draw_rect(Rect2(x - 62, 0, 124, area.size.y), Color(cor, 0.1 + 0.9 * brilho[LADOS[i]]))
		area.draw_arc(Vector2(x, linha), 46, 0, TAU, 36, cor, 6.0)
		simbolo(i, Vector2(x, linha), 30, Color(cor, 0.35))
		area.draw_string(TEMA.get_font("font", "Button"), Vector2(x - 90, area.size.y - 14), tr(textos[LADOS[i]]), HORIZONTAL_ALIGNMENT_CENTER, 180, 22, cor)
	area.draw_line(Vector2(0, linha), Vector2(area.size.x, linha), Color(1, 1, 1, 0.25), 3.0)
	for nota in notas:
		var falta: float = nota.quando - tempo
		if falta > DESCE or falta < -0.4 or nota.get("valeu", 0.0) > 0.0:
			continue
		var i := LADOS.find(nota.lado)
		var cor := Color("d9813c") if i == 0 else Color("e8d3a4")
		if nota.has("valeu"):
			cor = Color(0.4, 0.35, 0.3)
		var onde := Vector2(area.size.x * (0.32 + 0.36 * i), linha * (1.0 - falta / DESCE))
		area.draw_circle(onde, 38, TINTA)
		simbolo(i, onde, 32, cor)


# A pisada é uma sola de pé e a palma são duas mãos: quem não separa as cores separa o desenho.
func simbolo(qual: int, onde: Vector2, raio: float, cor: Color) -> void:
	if qual == 0:
		area.draw_circle(onde + Vector2(0, raio * 0.35), raio * 0.42, cor)
		area.draw_circle(onde + Vector2(-raio * 0.05, -raio * 0.3), raio * 0.5, cor)
		for k in 4:
			area.draw_circle(onde + Vector2(-0.42 + 0.27 * k, -0.86 + 0.07 * k) * raio, raio * 0.13, cor)
	else:
		for lado: float in [-1.0, 1.0]:
			area.draw_line(onde + Vector2(0.5 * lado, 0.6) * raio, onde + Vector2(0.12 * lado, -0.1) * raio, cor, raio * 0.5)
			area.draw_line(onde + Vector2(0.12 * lado, -0.1) * raio, onde + Vector2(0.1 * lado, -0.8) * raio, cor, raio * 0.26)
