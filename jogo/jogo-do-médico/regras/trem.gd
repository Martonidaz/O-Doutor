extends RefCounted
# A estrada de ferro. A de verdade, de Fortaleza a Baturité, começou a rodar no começo da década de 1870 e chegou a Baturité em 1882.
# Aqui ela liga Fortaleza a Barra das Almas desde o começo, e chega a Serra Dourada em 1882.

const TRILHO := 53.5  # o x dos trilhos, em metros
const ESTACOES: Array[Dictionary] = [
	{"cidade": 2, "z": 246.0, "desde": 1882},
	{"cidade": 3, "z": 398.0, "desde": 0},
	{"cidade": 4, "z": 521.0, "desde": 0},
]
const PRECO := 2  # moedas por trecho
const VELOCIDADE := 14.0  # metros por segundo, no meio do caminho
const PARADA := 18.0  # segundos em cada estação


static func funciona(i: int, partida: Object) -> bool:
	return partida.ano >= ESTACOES[i].desde


# Para onde dá para ir: a estação existe e a porteira daquela cidade já abriu.
static func destinos(de: int, partida: Object) -> Array[int]:
	var lista: Array[int] = []
	for i in ESTACOES.size():
		if i != de and funciona(i, partida) and ESTACOES[i].cidade < partida.cidades_abertas:
			lista.append(i)
	return lista


static func preco(de: int, para: int) -> int:
	return PRECO * absi(de - para)


static func duracao(de: int, para: int) -> float:
	# O trem arranca e freia devagar: em média, anda a dois terços da velocidade do meio.
	return absf(ESTACOES[de].z - ESTACOES[para].z) / (VELOCIDADE * 2.0 / 3.0)


# Onde o trem está depois de uma parte "t" da viagem, de 0 a 1. A curva é 3t² - 2t³:
# sai parado, é mais rápida no meio (1,5 vez a média) e chega parada.
static func lugar(de: float, para: float, t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return lerpf(de, para, t * t * (3.0 - 2.0 * t))


static func livre(ponto: Vector3) -> bool:
	return absf(ponto.x - TRILHO) > 3.6 or ponto.z < 238.0 or ponto.z > 532.0
