extends "res://telas/jogo_de_mesa.gd"
# O badoque: dez bolinhas de barro e cinco cabaças penduradas que balançam. A bolinha demora a chegar e cai no caminho.
# A mira anda com o mouse, com o dedo, com as setas ou com a alavanca. As contas estão em regras/passatempos.gd.

const Regras = preload("res://regras/passatempos.gd")
const LARGO := 0.42  # a mira vai de -0,42 a 0,42 metro por metro
const DE_BAIXO := -0.08
const DE_CIMA := 0.34
const DEDO := 0.32  # quanto a mira anda por segundo com as setas
const SEGUNDOS := 60.0

var mira := Vector2(0, 0.06)
var tempo := 0.0
var restam := Regras.PELOTAS
var pontos := 0
var dele := 0
var quebradas: Array = []
var voando := {}  # a bolinha no ar: a mira de quando saiu, quando saiu e o que ela vai acertar
var cacos: Array[Dictionary] = []


func comecar() -> void:
	area.clip_contents = true  # as moitas da beirada não passam da moldura
	# O rival já atirou antes de você chegar. Cada tiro certo dele vale a média das cabaças.
	dele = roundi(Regras.acertos(Regras.PELOTAS, 0.35 + descuido, dado) * 1.6)
	area.draw.connect(desenhar)
	area.gui_input.connect(apontar)
	recado.text = textos.comeca.format({"rival": rival, "dele": dele})
	var atirar_de := botao(textos.atirar, atirar)
	atirar_de.grab_focus()
	# As setas movem a mira, e não o foco: daqui só se sai com Tab ou com o dedo.
	for lado: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		atirar_de.set_focus_neighbor(lado, atirar_de.get_path_to(atirar_de))
	tempo = 0.001
	contar()


func contar() -> void:
	placar.text = textos.placar.format({"restam": restam, "segundos": ceili(maxf(SEGUNDOS - tempo, 0.0)), "pontos": pontos, "rival": rival, "dele": dele})


func apontar(evento: InputEvent) -> void:
	if evento is InputEventMouse:
		mira = da_tela(evento.position)
		if evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT:
			atirar()


func na_tela(direcao: Vector2) -> Vector2:
	return Vector2(area.size.x * (0.5 + direcao.x / (LARGO * 2)), area.size.y * (DE_CIMA - direcao.y) / (DE_CIMA - DE_BAIXO))


func da_tela(ponto: Vector2) -> Vector2:
	return presa(Vector2((ponto.x / area.size.x - 0.5) * LARGO * 2, DE_CIMA - ponto.y / area.size.y * (DE_CIMA - DE_BAIXO)))


func presa(direcao: Vector2) -> Vector2:
	return direcao.clamp(Vector2(-LARGO, DE_BAIXO), Vector2(LARGO, DE_CIMA))


func atirar() -> void:
	if tempo == 0.0 or acabou or restam == 0 or not voando.is_empty():
		return
	restam -= 1
	var qual := Regras.acertou(mira, tempo, quebradas)
	var longe: float = Regras.CABACAS[qual].longe if qual >= 0 else 22.0
	voando = {"mira": mira, "saiu": tempo, "qual": qual, "longe": longe}
	Som.tocar("golpe", null, 1.9, -10.0)
	contar()


func _process(delta: float) -> void:
	if tempo == 0.0 or acabou:
		return
	var antes := ceili(SEGUNDOS - tempo)
	tempo += delta
	var dedo := Input.get_vector("esquerda", "direita", "tras", "frente")
	if dedo == Vector2.ZERO:
		dedo = Input.get_vector("ui_left", "ui_right", "ui_down", "ui_up")
	mira = presa(mira + dedo * DEDO * delta)
	if not voando.is_empty() and tempo - voando.saiu >= Regras.tempo_de_voo(voando.longe):
		chegou()
	if ceili(SEGUNDOS - tempo) != antes:
		contar()
	if voando.is_empty() and (restam == 0 or tempo >= SEGUNDOS or quebradas.size() == Regras.CABACAS.size()):
		var como := Regras.quem_ganhou(pontos, dele)
		encerrar(como, ({1: textos.ganhou, -1: textos.perdeu, 0: textos.empatou}[como]).format({"pontos": pontos, "rival": rival, "dele": dele}))
	area.queue_redraw()


func chegou() -> void:
	if voando.qual >= 0:
		var vale: int = Regras.CABACAS[voando.qual].vale
		pontos += vale
		quebradas.append(voando.qual)
		cacos.append({"onde": Regras.cabaca(voando.qual, tempo), "longe": voando.longe, "quando": tempo})
		recado.text = textos.quebrou.format({"vale": vale, "metros": int(voando.longe)})
		Som.tocar("quebra", null, 1.2, -4.0)
	else:
		recado.text = textos.errou
	voando = {}
	contar()


# Da altura dos olhos, uma coisa a "longe" metros aparece na direção (x / longe, y / longe).
func vista(ponto: Vector2, longe: float) -> Vector2:
	return na_tela((ponto - Vector2(0, 1.5)) / longe)


func desenhar() -> void:
	var chao := na_tela(Vector2.ZERO).y
	area.draw_rect(Rect2(0, 0, area.size.x, chao), Color("a9c2c4"))
	area.draw_rect(Rect2(0, chao, area.size.x, area.size.y - chao), Color("c79a63"))
	for i in 7:  # a mata ao fundo
		area.draw_circle(Vector2(area.size.x * (i + 0.3) / 6.6, chao), 46 + 17 * (i * 5 % 3), Color("7f8a5a"))
	area.draw_rect(Rect2(0, chao, area.size.x, area.size.y - chao), Color("c79a63"))
	for i in range(Regras.CABACAS.size() - 1, -1, -1):  # as de longe primeiro, para as de perto ficarem na frente
		var c: Dictionary = Regras.CABACAS[i]
		var por_metro: float = area.size.x / (LARGO * 2) / c.longe
		var galho := vista(Vector2(c.x, 4.4), c.longe)
		area.draw_line(galho - Vector2(c.balanca + 0.7, 0) * por_metro, galho + Vector2(c.balanca + 0.7, 0) * por_metro, Color("6b4a30"), maxf(0.1 * por_metro, 3))
		if i in quebradas:
			continue
		var onde := vista(Regras.cabaca(i, tempo), c.longe)
		area.draw_line(Vector2(onde.x, galho.y), onde, TINTA, 2.0)
		var raio: float = c.raio * por_metro
		area.draw_circle(onde - Vector2(0, raio * 0.75), raio * 0.55, Color("c9a04a"))
		area.draw_circle(onde, raio, Color("d8b25a"))
		area.draw_string(TEMA.get_font("font", "Button"), onde + Vector2(-raio, raio * 0.4), str(c.vale), HORIZONTAL_ALIGNMENT_CENTER, raio * 2, int(maxf(raio, 13)), TINTA)
	for caco in cacos:
		var idade: float = tempo - caco.quando
		if idade < 0.8:
			for k in 6:
				var para := Vector2.from_angle(TAU * k / 6) * idade * 1.6 - Vector2(0, Regras.G * idade * idade / 2)
				area.draw_circle(vista(caco.onde + para, caco.longe), 5, Color("a8762e"))
	if not voando.is_empty():
		var metros: float = clampf((tempo - voando.saiu) * Regras.PELOTA, 0.8, voando.longe)
		var ponto: Vector2 = Vector2(0, 1.5) + voando.mira * metros - Vector2(0, Regras.queda(metros))
		area.draw_circle(vista(ponto, metros), clampf(60.0 / metros, 3.0, 16.0), Color("7a3a22"))
	var onde_mira := na_tela(mira)
	area.draw_arc(onde_mira, 17, 0, TAU, 24, VERMELHO, 3.0)
	for lado: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		area.draw_line(onde_mira + lado * 9, onde_mira + lado * 25, VERMELHO, 3.0)
