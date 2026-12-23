extends Control
# A capa do cordel, atrás do menu inicial: o sol gira, a estrada passa, o Bento e o bode andam.
# As figuras são entalhadas por ferramentas/gerar_capa.py.

const FUNDO = preload("res://menu/fundo.svg")
const CHAO = preload("res://menu/chao.svg")
const BONECOS = preload("res://menu/bonecos.svg")
const PAPEL := Color("e8ae3a")
const DESENHO := Vector2(1600, 720)  # o tamanho em que a capa foi entalhada
# Onde está cada parte na folha dos bonecos, e o ponto dela que fica parado quando ela gira.
const PARTES := {
	"raios": [Rect2(0, 0, 340, 340), Vector2(170, 170)],
	"rosto": [Rect2(340, 0, 170, 170), Vector2(85, 85)],
	"corpo": [Rect2(520, 0, 110, 290), Vector2(60, 236)],
	"perna": [Rect2(640, 0, 90, 180), Vector2(35, 18)],
	"braco": [Rect2(740, 0, 130, 206), Vector2(65, 14)],
	"bode": [Rect2(0, 350, 250, 210), Vector2(100, 172)],
	"pata": [Rect2(340, 180, 40, 90), Vector2(18, 14)],
}
const FOLHA_DOS_BONECOS := Vector2(880, 560)
const POSES_POR_SEGUNDO := 12.0  # como um teatro de papel, e não como um filme
const PASSO := 5.0  # quanto a passada avança por segundo, em radianos
const ESTRADA := 95.0  # pontos por segundo que o chão anda para trás

var tempo := 0.0
var pose := -1


func _process(delta: float) -> void:
	tempo += delta
	# Só desenha quando a pose muda: 12 vezes por segundo em vez de 60.
	if int(tempo * POSES_POR_SEGUNDO) != pose:
		pose = int(tempo * POSES_POR_SEGUNDO)
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), PAPEL)
	# Cobre a tela toda sem esticar: vale a maior das duas escalas. O que sobra é cortado à esquerda.
	var escala := maxf(size.x / DESENHO.x, size.y / DESENHO.y)
	var canto := size - DESENHO * escala
	var agora := pose / POSES_POR_SEGUNDO
	parte("raios", canto, escala, Vector2(1200, 196), 1.0, agora * 0.06)
	parte("rosto", canto, escala, Vector2(1200, 196), 1.0, 0.0)
	draw_set_transform(canto, 0, Vector2.ONE * escala)
	draw_texture_rect(FUNDO, Rect2(Vector2.ZERO, DESENHO), false)
	# O resto da divisão faz a estrada recomeçar. Duas cópias, lado a lado, cobrem a emenda.
	var andou := fposmod(agora * ESTRADA, DESENHO.x)
	for copia in 2:
		draw_texture_rect(CHAO, Rect2(Vector2(copia * DESENHO.x - andou, 0), DESENHO), false)
	bode(canto, escala, agora * PASSO * 1.25)
	bento(canto, escala, agora * PASSO)


func bento(canto: Vector2, escala: float, fase: float) -> void:
	# O corpo sobe um pouco cada vez que as pernas se cruzam.
	var quadril := Vector2(1010, 524 - 5 * absf(cos(fase)))
	parte("perna", canto, escala, quadril, 0.85, -sin(fase) * 0.42)
	parte("perna", canto, escala, quadril, 0.85, sin(fase) * 0.42)
	parte("corpo", canto, escala, quadril, 0.85, 0.03 * sin(fase * 2))
	parte("braco", canto, escala, quadril + Vector2(-3, -92), 0.85, sin(fase) * 0.16)


func bode(canto: Vector2, escala: float, fase: float) -> void:
	var meio := Vector2(800, 586 - 3 * absf(cos(fase)))
	for i in 4:
		# As patas trocam em pares cruzados, como no trote.
		var vai := sin(fase + (PI if i in [1, 2] else 0.0)) * 0.4
		parte("pata", canto, escala, meio + Vector2([-52, -36, 32, 46][i], 12), 0.85, vai)
	parte("bode", canto, escala, meio, 0.85, 0.025 * sin(fase * 2))


# Põe o ponto fixo da parte em "lugar" e gira em volta dele.
func parte(nome: String, canto: Vector2, escala: float, lugar: Vector2, tamanho: float, giro: float) -> void:
	var quadro: Rect2 = PARTES[nome][0]
	var fixo: Vector2 = PARTES[nome][1]
	var ampliada := BONECOS.get_size() / FOLHA_DOS_BONECOS  # a imagem é maior que o desenho, para sair nítida
	draw_set_transform(canto + lugar * escala, giro, Vector2.ONE * escala * tamanho)
	draw_texture_rect_region(BONECOS, Rect2(-fixo, quadro.size), Rect2(quadro.position * ampliada, quadro.size * ampliada))
