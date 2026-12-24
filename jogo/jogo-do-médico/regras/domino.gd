extends RefCounted
# O dominó de dois: 28 pedras, sete para cada um, e o resto no monte. Quem bate primeiro ganha.
# Uma pedra é um Vector2i com os dois lados. A menor ponta vem primeiro.

const NA_MAO := 7

var monte: Array[Vector2i] = []
var maos: Array = [[], []]
var mesa: Array[Vector2i] = []  # da esquerda para a direita, já viradas para encaixar
var vez := 0
var passes := 0  # quantos passaram seguidos: com dois, o jogo fechou


static func todas() -> Array[Vector2i]:
	var pedras: Array[Vector2i] = []
	for a in 7:
		for b in range(a, 7):
			pedras.append(Vector2i(a, b))
	return pedras


# Quem tem a maior dobrada começa. Sem nenhuma dobrada na mão, começa você.
static func nova(dado: RandomNumberGenerator) -> RefCounted:
	var jogo: RefCounted = new()
	jogo.monte = todas()
	for i in range(jogo.monte.size() - 1, 0, -1):
		var j := dado.randi_range(0, i)
		var guardada: Vector2i = jogo.monte[i]
		jogo.monte[i] = jogo.monte[j]
		jogo.monte[j] = guardada
	for n in NA_MAO:
		for quem in 2:
			jogo.maos[quem].append(jogo.monte.pop_back())
	var maior := -1
	for quem in 2:
		for pedra: Vector2i in jogo.maos[quem]:
			if pedra.x == pedra.y and pedra.x > maior:
				maior = pedra.x
				jogo.vez = quem
	return jogo


# As pontas abertas, ou (-1, -1) com a mesa vazia.
func pontas() -> Vector2i:
	return Vector2i(-1, -1) if mesa.is_empty() else Vector2i(mesa[0].x, mesa[-1].y)


# Em que lados a pedra encaixa: 0 é o esquerdo, 1 é o direito.
func lados(pedra: Vector2i) -> Array[int]:
	if mesa.is_empty():
		return [1]
	var abertos: Array[int] = []
	for lado in 2:
		if pontas()[lado] in [pedra.x, pedra.y]:
			abertos.append(lado)
	return abertos


func pode_jogar(quem: int) -> bool:
	return maos[quem].any(func(pedra: Vector2i) -> bool: return not lados(pedra).is_empty())


func jogar(pedra: Vector2i, lado: int) -> void:
	maos[vez].erase(pedra)
	var virada := Vector2i(pedra.y, pedra.x)
	if lado == 0:
		mesa.push_front(pedra if pedra.y == pontas().x else virada)
	elif mesa.is_empty() or pedra.x == pontas().y:
		mesa.append(pedra)
	else:
		mesa.append(virada)
	passes = 0
	vez = 1 - vez


func comprar() -> void:
	maos[vez].append(monte.pop_back())


func passar() -> void:
	passes += 1
	vez = 1 - vez


func soma(quem: int) -> int:
	return maos[quem].reduce(func(total: int, pedra: Vector2i) -> int: return total + pedra.x + pedra.y, 0)


func acabou() -> bool:
	return maos[0].is_empty() or maos[1].is_empty() or passes >= 2


# 1 se você ganhou, -1 se perdeu, 0 se empatou. Com o jogo fechado, ganha quem tem menos pontos na mão.
func resultado() -> int:
	return signi(soma(1) - soma(0))


# A jogada do outro: [pedra, lado], ou vazio se nada encaixa.
func escolher(descuido: float, dado: RandomNumberGenerator) -> Array:
	var jogadas := []
	for pedra: Vector2i in maos[vez]:
		for lado in lados(pedra):
			jogadas.append([pedra, lado])
	if jogadas.is_empty() or dado.randf() < descuido:
		return [] if jogadas.is_empty() else jogadas[dado.randi() % jogadas.size()]
	var melhor := []
	var maior := -INF
	for jogada: Array in jogadas:
		var pedra: Vector2i = jogada[0]
		# Larga as pesadas e as dobradas, e prefere deixar aberta uma ponta que ainda tem na mão.
		var nota := float(pedra.x + pedra.y) + (4.0 if pedra.x == pedra.y else 0.0)
		var aberta := pedra.y
		if not mesa.is_empty():
			aberta = pedra.y if pontas()[jogada[1]] == pedra.x else pedra.x
		for outra: Vector2i in maos[vez]:
			if outra != pedra and aberta in [outra.x, outra.y]:
				nota += 2.5
		if nota > maior:
			maior = nota
			melhor = jogada
	return melhor
