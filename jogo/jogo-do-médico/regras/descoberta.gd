extends RefCounted
# O que o jogador já viu do mundo. O mapa é uma grade de quadrados de 10 metros,
# e cada quadrado guarda um número: 0 é escuro, 1 é visto.

const Cidades = preload("res://regras/cidades.gd")
const LADO := 10.0  # metros de cada quadrado
const NORTE := -44.0
const COLUNAS := 12  # 116 metros de largura, arredondados para cima
const LINHAS := 69  # 684 metros de comprimento
const VISTA := 24.0  # metros: até onde ele enxerga bem o bastante para desenhar


static func novo() -> PackedByteArray:
	var grade := PackedByteArray()
	grade.resize(COLUNAS * LINHAS)  # resize enche de zeros
	return grade


# A tabela é guardada numa lista só, linha depois de linha: o quadrado (coluna, linha)
# fica na posição linha x 12 + coluna.
static func posicao(coluna: int, linha: int) -> int:
	return linha * COLUNAS + coluna


static func meio(coluna: int, linha: int) -> Vector3:
	return Vector3((coluna + 0.5 - COLUNAS / 2.0) * LADO, 0, NORTE + (linha + 0.5) * LADO)


# Clareia os quadrados cujo meio está dentro do raio. Devolve verdadeiro se algum era escuro.
static func ver(grade: PackedByteArray, ponto: Vector3, raio := VISTA) -> bool:
	var mudou := false
	var de := maxi(0, floori((ponto.z - raio - NORTE) / LADO))
	var ate := mini(LINHAS - 1, floori((ponto.z + raio - NORTE) / LADO))
	for linha in range(de, ate + 1):
		for coluna in COLUNAS:
			var i := posicao(coluna, linha)
			if grade[i] == 0 and Vector2(meio(coluna, linha).x - ponto.x, meio(coluna, linha).z - ponto.z).length() <= raio:
				grade[i] = 1
				mudou = true
	return mudou


static func visto(grade: PackedByteArray, ponto: Vector3) -> bool:
	var coluna := floori(ponto.x / LADO + COLUNAS / 2.0)
	var linha := floori((ponto.z - NORTE) / LADO)
	if coluna < 0 or coluna >= COLUNAS or linha < 0 or linha >= LINHAS:
		return false
	return grade[posicao(coluna, linha)] == 1


# Quantos de cada cem quadrados já foram vistos.
static func por_cento(grade: PackedByteArray) -> int:
	return roundi(100.0 * grade.count(1) / grade.size())
