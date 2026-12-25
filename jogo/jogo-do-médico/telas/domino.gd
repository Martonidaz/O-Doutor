extends "res://telas/jogo_de_mesa.gd"
# A tela do dominó: a fila de pedras no meio, em ziguezague, e a sua mão embaixo.

const Domino = preload("res://regras/domino.gd")
const PEDRA := Vector2(46, 92)  # em pé, na mão
const DEITADA := Vector2(84, 42)  # na mesa
const FURO := Color("1d1512")
# Onde ficam os pontos de cada número, num quadrado de -1 a 1.
const PINTAS := {0: [], 1: [Vector2.ZERO], 2: [Vector2(-1, -1), Vector2(1, 1)], 3: [Vector2(-1, -1), Vector2.ZERO, Vector2(1, 1)],
	4: [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)],
	5: [Vector2(-1, -1), Vector2(1, -1), Vector2.ZERO, Vector2(-1, 1), Vector2(1, 1)],
	6: [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(-1, 1), Vector2(1, 1)]}

var jogo: RefCounted
var minhas: Array[Button] = []
var ocupado := false
var pega: Button
var pontas: Array[Button] = []  # quando a pedra encaixa dos dois lados, você escolhe


func comecar() -> void:
	jogo = Domino.nova(dado)
	area.draw.connect(desenhar_mesa)
	pega = botao(textos.comprar, comprar)
	recado.text = textos.comeca
	atualizar()
	if jogo.vez == 1:
		await vez_do_rival()
	elif not minhas.is_empty():
		minhas[0].grab_focus()


func atualizar() -> void:
	placar.text = textos.placar.format({"rival": rival, "minhas": jogo.maos[0].size(), "dele": jogo.maos[1].size(), "monte": jogo.monte.size()})
	for no in minhas:
		no.hide()  # até o fim do quadro ela ainda se desenharia, com a mão nova
		no.queue_free()
	minhas.clear()
	var mao: Array = jogo.maos[0]
	var na_fila := maxi(1, floori(area.size.x / (PEDRA.x + 10)))
	for i in mao.size():
		var nova := casa(PEDRA, desenhar_minha.bind(i), tocar.bind(i))
		nova.position = Vector2(i % na_fila * (PEDRA.x + 10) + 5, area.size.y - PEDRA.y * (1 + i / na_fila) - 6 - 8 * (i / na_fila))
		minhas.append(nova)
		area.add_child(nova)
	# Só compra quem não tem jogada. Sem monte, o botão vira "Passar".
	pega.disabled = ocupado or jogo.vez != 0 or jogo.pode_jogar(0)
	pega.text = textos.comprar if not jogo.monte.is_empty() else textos.passar
	area.queue_redraw()


func desenhar_minha(i: int) -> void:
	var valor: Vector2i = jogo.maos[0][i]
	var serve: bool = jogo.vez == 0 and not ocupado and not jogo.lados(valor).is_empty()
	var no := minhas[i]
	pedra(no, valor, Rect2(Vector2(0, -6) if no.is_hovered() and serve else Vector2.ZERO, PEDRA), true)
	if not serve:
		no.draw_rect(Rect2(Vector2.ZERO, PEDRA), Color("2a1a11", 0.45))


# A fila anda para a direita e, na borda, desce e volta. As pedras do rival aparecem de costas, em cima.
func desenhar_mesa() -> void:
	for i: int in jogo.maos[1].size():
		area.draw_rect(Rect2(6 + i * 30, 4, 24, 44), PAPEL)
		area.draw_rect(Rect2(9 + i * 30, 7, 18, 38), TABUA)
	var por_fila := maxi(2, floori((area.size.x - 20) / (DEITADA.x + 4)))
	for i: int in jogo.mesa.size():
		var linha := i / por_fila
		var coluna := i % por_fila
		var valor: Vector2i = jogo.mesa[i]
		if linha % 2 == 1:
			coluna = por_fila - 1 - coluna
			valor = Vector2i(valor.y, valor.x)
		pedra(area, valor, Rect2(Vector2(10 + coluna * (DEITADA.x + 4), 130 + linha * (DEITADA.y + 16)), DEITADA), false)


static func pedra(onde: CanvasItem, valor: Vector2i, lugar: Rect2, em_pe: bool) -> void:
	onde.draw_rect(Rect2(lugar.position + Vector2(2, 3), lugar.size), Color(0, 0, 0, 0.35))
	onde.draw_rect(lugar, PAPEL)
	onde.draw_rect(lugar.grow(-1), FURO, false, 1.5)
	var metade := lugar.size * (Vector2(1, 0.5) if em_pe else Vector2(0.5, 1))
	for n in 2:
		var meio := lugar.position + metade / 2 + (Vector2(0, metade.y) if em_pe else Vector2(metade.x, 0)) * n
		for pinta: Vector2 in PINTAS[valor[n]]:
			onde.draw_circle(meio + pinta * metade.x * 0.27, metade.x * 0.1, FURO)
	var corte := lugar.position + (Vector2(4, metade.y) if em_pe else Vector2(metade.x, 4))
	onde.draw_line(corte, corte + (Vector2(lugar.size.x - 8, 0) if em_pe else Vector2(0, lugar.size.y - 8)), VERMELHO, 2.0)


func tocar(i: int) -> void:
	if ocupado or acabou or jogo.vez != 0 or not pontas.is_empty():
		return
	var valor: Vector2i = jogo.maos[0][i]
	var abertos: Array = jogo.lados(valor)
	if abertos.is_empty():
		recado.text = textos.nao_encaixa
	elif abertos.size() == 2 and jogo.pontas().x != jogo.pontas().y and jogo.mesa.size() > 0:
		recado.text = textos.qual_ponta
		for lado: int in abertos:
			pontas.append(botao(textos.pontas[lado].format({"numero": jogo.pontas()[lado]}), func() -> void:
				for no in pontas:
					no.queue_free()
				pontas.clear()
				por_na_mesa(valor, lado)))
		pontas[0].grab_focus()
	else:
		por_na_mesa(valor, abertos[0])


func comprar() -> void:
	if ocupado or acabou or jogo.vez != 0 or jogo.pode_jogar(0):
		return
	if jogo.monte.is_empty():
		jogo.passar()
		if not conferir_fim():
			await vez_do_rival()
		return
	jogo.comprar()
	Som.tocar("madeira", null, 1.7, -8.0)
	recado.text = textos.comprou
	atualizar()


func por_na_mesa(valor: Vector2i, lado: int) -> void:
	jogo.jogar(valor, lado)
	Som.tocar("madeira", null, 1.4, -2.0)
	if not conferir_fim():
		await vez_do_rival()


func vez_do_rival() -> void:
	ocupado = true
	recado.text = textos.pensando.format({"rival": rival})
	atualizar()
	await esperar(0.7)
	var pegou := 0
	while not jogo.pode_jogar(1) and not jogo.monte.is_empty():
		jogo.comprar()
		pegou += 1
	var jogada: Array = jogo.escolher(descuido, dado)
	if jogada.is_empty():
		jogo.passar()
	else:
		jogo.jogar(jogada[0], jogada[1])
	Som.tocar("madeira", null, 1.3, -2.0)
	ocupado = false
	if conferir_fim():
		return
	var frase: String = textos.passou if jogada.is_empty() else textos.comprou_ele if pegou else textos.sua_vez
	recado.text = frase.format({"rival": rival, "quantas": pegou})
	for no in minhas:
		if not jogo.lados(jogo.maos[0][minhas.find(no)]).is_empty():
			no.grab_focus()
			return
	pega.grab_focus()


func conferir_fim() -> bool:
	if not jogo.acabou():
		atualizar()
		return false
	ocupado = true
	atualizar()
	var fim: int = jogo.resultado()
	var frase: String = {1: textos.ganhou, -1: textos.perdeu, 0: textos.empatou}[fim]
	encerrar(fim, frase.format({"rival": rival, "minha": jogo.soma(0), "dele": jogo.soma(1)}))
	return true
