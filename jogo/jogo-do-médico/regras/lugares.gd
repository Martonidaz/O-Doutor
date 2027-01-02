extends RefCounted
# Os lugares abertos em volta das vilas. O mapa constrói, o minimapa desenha o
# ícone, e "textos/vila.json" conta o que você vê ao chegar.

# "raio" é o espaço que o mato deixa livre, em metros.
const LISTA := {
	"acude": {"centro": Vector3(-46, 0, -5), "raio": 12.0},
	"roca": {"centro": Vector3(-46, 0, 26), "raio": 10.0},
	"cemiterio": {"centro": Vector3(-46, 0, -32), "raio": 9.0},
	"feira": {"centro": Vector3(46, 0, 25), "raio": 12.0},
	"curral": {"centro": Vector3(46, 0, -9), "raio": 11.0},
	"lajedo": {"centro": Vector3(-22, 0, 130), "raio": 9.0},
	"arraial": {"centro": Vector3(34, 0, 215), "raio": 15.0},
	"mina": {"centro": Vector3(22, 0, 269), "raio": 9.0},
}
# Quem ou o que espera num ponto certo. O que cada um diz está em "textos/sertao.json".
const ACHADOS := {
	"aroeira": Vector3(28, 0, 35),
	"cumaru": Vector3(-29, 0, 37),
	"mamona": Vector3(-33, 0, 5),
	"trombeta": Vector3(-33, 0, -30),
	"quirino": Vector3(-14, 0, 126),
	"bernarda": Vector3(15, 0, 265),
	"anselmo": Vector3(29, 0, 217),
}
# Um pedaço de chão limpo para cada encontro no mato, na ordem: o toco da Caipora, o canto da Comadre,
# a moça da estrada, a mãe-da-lua, o corpo-seco e o Labatut.
const CLAREIRAS: Array[Vector3] = [Vector3(-22, 0, 45), Vector3(50, 0, -34),
	Vector3(3.6, 0, 64), Vector3(-24, 0, 138), Vector3(-9, 0, 200), Vector3(-30, 0, 282)]
# Quem conta causo longe da vila e só fica na rua de dia.
const CONTADORES := {
	"Zeferino": Vector3(-5, 0, 51),
	"Donana": Vector3(-5, 0, 133),
	"Zabele": Vector3(5, 0, 184),
	"Amalia": Vector3(-4.6, 0, 258),
}
# As casas de fé. Quem mora em cada uma e o que se conversa está em "textos/jornada.json".
# A Constituição de 1824 deixava crer em tudo, contanto que a casa não parecesse templo: por isso todas parecem casas.
const SAGRADOS := {
	"crentes": Vector3(30, 0, 118),
	"terreiro": Vector3(-40, 0, 258),
	"velas": Vector3(38, 0, 290),
	"aldeia": Vector3(-38, 0, 372),
	"mesa": Vector3(-38, 0, 552),
	"alufa": Vector3(38, 0, 580),
}
# O que há na capital além da rua, e o chão guardado para as lojas de lá e de Barra das Almas.
const CAPITAL := {
	"abarracamento": {"centro": Vector3(-40, 0, 516), "raio": 13.0},
	"passeio": {"centro": Vector3(38, 0, 548), "raio": 13.0},
	"junta": {"centro": Vector3(0, 0, 578), "raio": 12.0},
	"farol": {"centro": Vector3(44, 0, 604), "raio": 5.0},
}
const RESERVADOS := [[Vector3(24, 0, 512), 12.0], [Vector3(22, 0, 400), 10.0], [Vector3(-16, 0, 70), 5.0], [Vector3(-45, 0, 430), 4.0]]
const Trem = preload("res://regras/trem.gd")
const Andancas = preload("res://regras/andancas.gd")
const Passatempos = preload("res://regras/passatempos.gd")
# A roça do doutor, entre o açude e a roça velha: x, z, largura e comprimento.
const LAVOURA := Rect2(-54.5, 7.4, 15.0, 7.2)
# Por onde a boiada sai do curral. Um pé de pau ali seguraria a fila.
const CURRAL := Rect2(31.0, -18.0, 6.0, 21.0)
# A Câmara Municipal, a leste da vila, e o largo onde cada governo levanta a sua obra.
const PODER := {
	"camara": {"centro": Vector3(31, 0, -37), "raio": 10.0},
	"obra": {"centro": Vector3(43, 0, -38.5), "raio": 5.5},
}
# Onde moram os coronéis de fora. O giro é para onde a casa olha: sempre para a estrada.
const CASAS_GRANDES := {
	"Teodorico": {"centro": Vector3(24, 0, 142), "giro": -PI / 2},
	"Hermengarda": {"centro": Vector3(-24, 0, 274), "giro": PI / 2},
	"Florencio": {"centro": Vector3(-26, 0, 412), "giro": PI / 2},
}
const RIO := 357.0  # o rio corta a estrada antes de Barra das Almas
const MARGEM := 4.5  # metros do meio do rio até a beira
const TRILHA := 37.0  # a que distância da rua principal passam as trilhas
const TRAVESSAS: Array[float] = [-19.75, 14.5]  # as ruas que ligam a vila às trilhas


# O mapa já é sorteado há muitas versões. Tirar pontos do sorteio mudaria tudo de lugar;
# por isso o que caiu aqui continua sorteado, e só não é desenhado.
static func na_lavoura(ponto: Vector3) -> bool:
	return LAVOURA.has_point(Vector2(ponto.x, ponto.z))


# Onde o mato sorteado não é desenhado: a lavoura, os lugares para explorar e os passatempos de rua.
static func sem_mato(ponto: Vector3) -> bool:
	return na_lavoura(ponto) or Andancas.ocupa(ponto) or Passatempos.ocupa(ponto)


static func livre(ponto: Vector3) -> bool:
	for id: String in LISTA:
		if ponto.distance_to(LISTA[id].centro) < LISTA[id].raio:
			return false
	for onde: Vector3 in ACHADOS.values() + CONTADORES.values() + CLAREIRAS:
		if ponto.distance_to(onde) < 3.5:
			return false
	for onde: Vector3 in SAGRADOS.values():
		if ponto.distance_to(onde) < 9.0:
			return false
	for lugar: Dictionary in CAPITAL.values():
		if ponto.distance_to(lugar.centro) < lugar.raio:
			return false
	for item: Array in RESERVADOS:
		if ponto.distance_to(item[0]) < item[1]:
			return false
	for lugar: Dictionary in PODER.values():
		if ponto.distance_to(lugar.centro) < lugar.raio:
			return false
	for casa: Dictionary in CASAS_GRANDES.values():
		if ponto.distance_to(casa.centro) < 14.0:
			return false
	if CURRAL.has_point(Vector2(ponto.x, ponto.z)):
		return false
	if not Trem.livre(ponto):
		return false
	if absf(ponto.z - RIO) < MARGEM + 1.5 or ponto.z > 590:
		return false
	if ponto.z > 498 and absf(ponto.x) < 34:  # as ruas de Fortaleza
		return false
	if ponto.z > 32 or absf(ponto.x) > TRILHA + 2:
		return true
	return absf(absf(ponto.x) - TRILHA) > 2.2 and TRAVESSAS.all(func(z: float) -> bool: return absf(ponto.z - z) > 2.2)
