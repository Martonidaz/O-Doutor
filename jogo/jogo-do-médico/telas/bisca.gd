extends "res://telas/jogo_de_mesa.gd"
# A tela da bisca: em cima as cartas do rival, no meio a vaza e o trunfo, embaixo as suas.

const Bisca = preload("res://regras/bisca.gd")
const CARTA := Vector2(118, 172)

var marcado := false  # o baralho marcado mostra as cartas do rival
var jogo: RefCounted
var minhas: Array[Button] = []
var ocupado := false
var primeira_da_vaza := 0  # quem saiu


func comecar() -> void:
	jogo = Bisca.nova(dado, dado.randi() % 2)
	area.draw.connect(desenhar_mesa)
	for i in Bisca.NA_MAO:
		var nova := casa(CARTA, desenhar_minha.bind(i), tocar.bind(i))
		nova.position = Vector2(area.size.x / 2 + (i - 1) * (CARTA.x + 16) - CARTA.x / 2, area.size.y - CARTA.y - 6)
		minhas.append(nova)
		area.add_child(nova)
	minhas[1].grab_focus()
	recado.text = textos.comeca.format({"trunfo": Bisca.NAIPES[Bisca.naipe(jogo.trunfo)]})
	atualizar()
	if jogo.vez == 1:
		await vez_do_rival()


func atualizar() -> void:
	placar.text = textos.placar.format({"rival": rival, "meus": jogo.pontos[0], "dele": jogo.pontos[1], "monte": jogo.monte.size()})
	for i in minhas.size():
		minhas[i].visible = i < jogo.maos[0].size()
		minhas[i].queue_redraw()
	area.queue_redraw()


func desenhar_minha(i: int) -> void:
	if i >= jogo.maos[0].size():
		return
	var no := minhas[i]
	carta(no, jogo.maos[0][i], Rect2(Vector2(0, -8) if no.is_hovered() and not ocupado else Vector2.ZERO, CARTA))


func desenhar_mesa() -> void:
	var meio := area.size / 2
	var de_cima := CARTA * 0.72
	for i: int in jogo.maos[1].size():
		var lugar := Rect2(Vector2(meio.x + (i - 1) * (de_cima.x + 12) - de_cima.x / 2, 4), de_cima)
		if marcado:
			carta(area, jogo.maos[1][i], lugar)
		else:
			costas(area, lugar)
	# O trunfo fica deitado embaixo do monte, à esquerda. Quando o monte acaba, sobra só o naipe.
	var canto := Vector2(24, meio.y - CARTA.y * 0.55)
	if not jogo.monte.is_empty():
		carta(area, jogo.trunfo, Rect2(canto + Vector2(44, 0), CARTA * 0.8))
		if jogo.monte.size() > 1:
			costas(area, Rect2(canto, CARTA * 0.8))
	else:
		figura(area, 12 + Bisca.naipe(jogo.trunfo), Rect2(canto + Vector2(30, 30), Vector2.ONE * 70))
	for i: int in jogo.mesa.size():
		var de_quem := primeira_da_vaza if i == 0 else 1 - primeira_da_vaza
		carta(area, jogo.mesa[i], Rect2(meio + Vector2(-20 + 74 * i, -CARTA.y * (0.36 if de_quem == 0 else 0.62)), CARTA))


static func carta(onde: CanvasItem, qual: int, lugar: Rect2) -> void:
	onde.draw_rect(Rect2(lugar.position + Vector2(3, 4), lugar.size), Color(0, 0, 0, 0.3))
	onde.draw_rect(lugar, PAPEL)
	onde.draw_rect(lugar.grow(-3), TINTA, false, 2.0)
	var naipe := Bisca.naipe(qual)
	var fonte: Font = TEMA.get_font("font", "Button")
	var letra := int(lugar.size.y * 0.2)
	var cor := VERMELHO if naipe < 2 else TINTA
	onde.draw_string(fonte, lugar.position + Vector2(10, letra + 6), Bisca.FIGURAS[Bisca.forca(qual)], HORIZONTAL_ALIGNMENT_LEFT, -1, letra, cor)
	var lado := lugar.size.x * 0.56
	figura(onde, 12 + naipe, Rect2(lugar.get_center() - Vector2.ONE * lado / 2 + Vector2(0, letra * 0.2), Vector2.ONE * lado))
	var pontos := Bisca.vale(qual)
	if pontos > 0:
		onde.draw_string(ThemeDB.fallback_font, lugar.position + Vector2(0, lugar.size.y - 10), "%d" % pontos, HORIZONTAL_ALIGNMENT_RIGHT, lugar.size.x - 10, int(letra * 0.6), Color(TINTA, 0.6))


static func costas(onde: CanvasItem, lugar: Rect2) -> void:
	onde.draw_rect(Rect2(lugar.position + Vector2(3, 4), lugar.size), Color(0, 0, 0, 0.3))
	onde.draw_rect(lugar, PAPEL)
	onde.draw_rect(lugar.grow(-6), VERMELHO)
	# Losangos, como nas costas dos baralhos antigos.
	for x in 3:
		for y in 5:
			var meio := lugar.position + lugar.size * Vector2((x + 0.5) / 3.0, (y + 0.5) / 5.0) * 0.86 + lugar.size * 0.07
			var r := lugar.size.x * 0.1
			onde.draw_colored_polygon(PackedVector2Array([meio + Vector2(0, -r), meio + Vector2(r, 0), meio + Vector2(0, r), meio + Vector2(-r, 0)]), PAPEL)


func tocar(i: int) -> void:
	if ocupado or acabou or jogo.vez != 0 or i >= jogo.maos[0].size():
		return
	await por_na_mesa(jogo.maos[0][i])


func vez_do_rival() -> void:
	ocupado = true
	await esperar(0.7)
	await por_na_mesa(jogo.escolher(descuido, dado))


func por_na_mesa(carta_jogada: int) -> void:
	ocupado = true
	if jogo.mesa.is_empty():
		primeira_da_vaza = jogo.vez
	jogo.jogar(carta_jogada)
	Som.tocar("folhas", null, 1.6, -4.0)
	atualizar()
	if not jogo.mesa_cheia():
		if jogo.vez == 1:
			await vez_do_rival()
		else:
			ocupado = false
			recado.text = textos.sua_vez.format({"rival": rival, "carta": Bisca.nome(jogo.mesa[0])})
		return
	await esperar(1.1)  # tempo de ver as duas cartas antes de recolher
	var valia: int = Bisca.vale(jogo.mesa[0]) + Bisca.vale(jogo.mesa[1])
	var quem: int = jogo.recolher()
	atualizar()
	if jogo.acabou():
		var fim: int = jogo.resultado()
		var frase: String = {1: textos.ganhou, -1: textos.perdeu, 0: textos.empatou}[fim]
		encerrar(fim, frase.format({"rival": rival, "meus": jogo.pontos[0], "dele": jogo.pontos[1]}))
		return
	recado.text = (textos.vaza_sua if quem == 0 else textos.vaza_dele).format({"rival": rival, "pontos": valia})
	if quem == 1:
		await vez_do_rival()
	else:
		ocupado = false
