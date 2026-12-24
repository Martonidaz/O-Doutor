extends RefCounted
# A bisca de dois: quarenta cartas, um trunfo e 120 pontos na mesa. Ganha quem passa de 60.
# Uma carta é um número de 0 a 39. O naipe é a carta dividida por 10; a força é o resto.

const NAIPES: Array[String] = ["copas", "ouros", "espadas", "paus"]
# Da mais fraca à mais forte. Na bisca, o sete (a bisca) só perde para o ás.
const FIGURAS: Array[String] = ["2", "3", "4", "5", "6", "Q", "J", "K", "7", "A"]
const PONTOS: Array[int] = [0, 0, 0, 0, 0, 2, 3, 4, 10, 11]
const NA_MAO := 3
const TOTAL := 120

var monte: Array[int] = []
var maos: Array = [[], []]  # a sua e a do outro
var trunfo: int  # a carta virada, que é também a última do monte
var mesa: Array[int] = []  # a carta de quem saiu e a de quem respondeu
var vez := 0  # quem joga agora: 0 é você
var pontos: Array[int] = [0, 0]


static func nova(dado: RandomNumberGenerator, comeca := 0) -> RefCounted:
	var jogo: RefCounted = new()
	var baralho: Array[int] = []
	baralho.assign(range(40))
	for i in range(39, 0, -1):
		var j := dado.randi_range(0, i)
		var guardada := baralho[i]
		baralho[i] = baralho[j]
		baralho[j] = guardada
	jogo.monte = baralho
	for n in NA_MAO:
		for quem in 2:
			jogo.maos[quem].append(jogo.monte.pop_back())
	jogo.trunfo = jogo.monte[0]  # fica embaixo: é a última a ser comprada
	jogo.vez = comeca
	return jogo


static func naipe(carta: int) -> int:
	return carta / 10


static func forca(carta: int) -> int:
	return carta % 10


static func vale(carta: int) -> int:
	return PONTOS[forca(carta)]


# A segunda carta só ganha com mais força no mesmo naipe, ou com trunfo sobre quem não é.
static func ganha(segunda: int, primeira: int, do_trunfo: int) -> bool:
	if naipe(segunda) == naipe(primeira):
		return forca(segunda) > forca(primeira)
	return naipe(segunda) == do_trunfo


func jogar(carta: int) -> void:
	maos[vez].erase(carta)
	mesa.append(carta)
	vez = 1 - vez


func mesa_cheia() -> bool:
	return mesa.size() == 2


# Recolhe as duas cartas. Quem ganhou compra primeiro e sai na próxima. Devolve quem ganhou.
func recolher() -> int:
	# Depois de duas cartas, a vez voltou a ser de quem saiu.
	var vencedor := 1 - vez if ganha(mesa[1], mesa[0], naipe(trunfo)) else vez
	pontos[vencedor] += vale(mesa[0]) + vale(mesa[1])
	mesa.clear()
	for quem: int in [vencedor, 1 - vencedor]:
		if not monte.is_empty():
			maos[quem].append(monte.pop_back())
	vez = vencedor
	return vencedor


func acabou() -> bool:
	return maos[0].is_empty() and maos[1].is_empty() and mesa.is_empty()


# 1 se você ganhou, -1 se perdeu, 0 com 60 a 60.
func resultado() -> int:
	return signi(pontos[0] - pontos[1])


# Escolhe a carta do adversário. "descuido" é a chance de jogar qualquer uma.
func escolher(descuido: float, dado: RandomNumberGenerator) -> int:
	var mao: Array = maos[vez]
	if dado.randf() < descuido:
		return mao[dado.randi() % mao.size()]
	var do_trunfo := naipe(trunfo)
	# O que custa perder uma carta: os pontos dela, e mais um tanto se for trunfo.
	var custo := func(carta: int) -> int: return vale(carta) * 2 + forca(carta) + (12 if naipe(carta) == do_trunfo else 0)
	var barata: int = mao.reduce(func(a: int, b: int) -> int: return a if custo.call(a) <= custo.call(b) else b)
	if mesa.is_empty():
		return barata
	var ganham := mao.filter(func(carta: int) -> bool: return ganha(carta, mesa[0], do_trunfo))
	if ganham.is_empty():
		return barata
	var sem_trunfo := ganham.filter(func(carta: int) -> bool: return naipe(carta) != do_trunfo)
	if not sem_trunfo.is_empty():
		# Ganhar com a carta mais valiosa do mesmo naipe põe os pontos dela no seu monte.
		return sem_trunfo.reduce(func(a: int, b: int) -> int: return a if vale(a) >= vale(b) else b)
	var menor: int = ganham.reduce(func(a: int, b: int) -> int: return a if forca(a) <= forca(b) else b)
	# Trunfo só sai para buscar pontos, ou quando qualquer outra carta custaria mais.
	return menor if vale(mesa[0]) >= 10 or vale(mesa[0]) >= 2 and forca(menor) < 5 or custo.call(menor) <= custo.call(barata) else barata


static func nome(carta: int) -> String:
	return FIGURAS[forca(carta)] + " de " + NAIPES[naipe(carta)]
