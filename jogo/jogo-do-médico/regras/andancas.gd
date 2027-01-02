extends RefCounted
# As andanças: o que há para fazer longe das missões. Cinco lugares para explorar, com achados em cada um,
# doze folhas de um cordel que o vento espalhou e doze bichos do mato para desenhar no caderno.
# Aqui só há posições e contas. Os textos estão em textos/andancas.json, e quem constrói é vila/andancas.gd.

# "raio" é o espaço que o mato deixa livre, em metros. "cidade" é a parte do mapa em que o lugar fica.
const LUGARES := {
	"gruta": {"centro": Vector3(-25.5, 0, -38.5), "raio": 5.5, "cidade": 0},
	"casa_de_farinha": {"centro": Vector3(19, 0, 37.5), "raio": 5.0, "cidade": 0},
	"engenho_velho": {"centro": Vector3(-44, 0, 74), "raio": 11.0, "cidade": 1},
	"mirante": {"centro": Vector3(40, 0, 248), "raio": 8.0, "cidade": 2},
	"navio": {"centro": Vector3(28, 0, 607), "raio": 6.5, "cidade": 4},
}

# --- A gruta por dentro ------------------------------------------------------

# Cada letra é um quadrado de 3 metros: "#" é pedra, "." é caminho e "E" é a entrada.
# V, R, M, O e C são o que há para ver: os veados, a roda, a mão, a arca do holandês e o dente.
const GRUTA: Array[String] = [
	"###########",
	"#V..#O..#R#",
	"#.#.#.#.#.#",
	"#.#...#...#",
	"#.#####.###",
	"#...#.....#",
	"###.#.###.#",
	"#C..E.#M..#",
	"###########",
]
const QUADRADO := 3.0
const LADOS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]  # os quatro vizinhos
# O canto da gruta, fora do mapa da vila, como as salas das casas: em x maior que 60 já é "dentro".
const CANTO := Vector3(94, 0, -88)


static func casa_da_gruta(letra: String) -> Vector2i:
	for linha in GRUTA.size():
		var coluna := GRUTA[linha].find(letra)
		if coluna >= 0:
			return Vector2i(coluna, linha)
	return Vector2i(-1, -1)


static func na_gruta(casa: Vector2i) -> Vector3:
	return CANTO + Vector3((casa.x + 0.5) * QUADRADO, 0, (casa.y + 0.5) * QUADRADO)


static func e_pedra(casa: Vector2i) -> bool:
	if casa.y < 0 or casa.y >= GRUTA.size() or casa.x < 0 or casa.x >= GRUTA[0].length():
		return true
	return GRUTA[casa.y][casa.x] == "#"


# Quantos quadrados há da entrada até lá, pelo caminho mais curto. É a busca em largura: visita primeiro todos
# os vizinhos, depois os vizinhos deles, como a água que se espalha. Devolve -1 se não há caminho.
static func passos_ate(letra: String) -> int:
	var destino := casa_da_gruta(letra)
	var fila: Array[Vector2i] = [casa_da_gruta("E")]
	var longe := {fila[0]: 0}
	while not fila.is_empty():
		var aqui: Vector2i = fila.pop_front()
		if aqui == destino:
			return longe[aqui]
		for lado: Vector2i in LADOS:
			if not e_pedra(aqui + lado) and not longe.has(aqui + lado):
				longe[aqui + lado] = longe[aqui] + 1
				fila.append(aqui + lado)
	return -1


# --- Os achados --------------------------------------------------------------

# O que se examina em cada lugar. Os de dentro da gruta apontam para a letra do desenho de cima.
const ACHADOS := {
	"veados": {"lugar": "gruta", "letra": "V"},
	"roda": {"lugar": "gruta", "letra": "R"},
	"mao": {"lugar": "gruta", "letra": "M"},
	"dente": {"lugar": "gruta", "letra": "C"},
	"arca": {"lugar": "gruta", "letra": "O"},
	"roda_de_ralar": {"lugar": "casa_de_farinha", "onde": Vector3(16.9, 0, 36.6)},
	"cocho": {"lugar": "casa_de_farinha", "onde": Vector3(19.0, 0, 38.6)},
	"forno": {"lugar": "casa_de_farinha", "onde": Vector3(21.3, 0, 37.0)},
	"moenda": {"lugar": "engenho_velho", "onde": Vector3(-44.5, 0, 72.0)},
	"bueiro": {"lugar": "engenho_velho", "onde": Vector3(-50.5, 0, 77.5)},
	"formas": {"lugar": "engenho_velho", "onde": Vector3(-37.8, 0, 78.0)},
	"vista": {"lugar": "mirante", "onde": Vector3(36.6, 0, 250.6)},
	"marco": {"lugar": "mirante", "onde": Vector3(43.8, 0, 244.6)},
	"ex_votos": {"lugar": "mirante", "onde": Vector3(37.0, 0, 242.0)},
	"casco": {"lugar": "navio", "onde": Vector3(25.2, 0, 605.4)},
	"porao": {"lugar": "navio", "onde": Vector3(28.6, 0, 603.8)},
	"figura": {"lugar": "navio", "onde": Vector3(32.8, 0, 605.6)},
}

# As folhas do cordel, na ordem dos versos. Estão espalhadas do começo ao fim do mapa.
const FOLHAS: Array[Vector3] = [
	Vector3(-9.5, 0, -3.5), Vector3(-46, 0, -17), Vector3(50, 0, -30), Vector3(11, 0, 22),
	Vector3(-53, 0, 16), Vector3(24, 0, 72), Vector3(-34, 0, 112), Vector3(28, 0, 175),
	Vector3(-48, 0, 225), Vector3(-46, 0, 345), Vector3(33, 0, 392), Vector3(-30, 0, 596),
]

# Os bichos do mato que valem um desenho. Os de terreiro todo mundo já viu.
const BICHOS: Array[String] = ["calango", "asa_branca", "urubu", "caititu", "teiu", "raposa", "tatu", "cobra", "jacare", "veado", "onca", "pintada"]
const ALCANCE_DO_LAPIS := 9.0  # metros: dá para desenhar sem espantar
const TRACO := 3.0  # segundos parado, olhando


static func onde(achado: String) -> Vector3:
	var ficha: Dictionary = ACHADOS[achado]
	return na_gruta(casa_da_gruta(ficha.letra)) if ficha.has("letra") else ficha.onde


static func achados_de(lugar: String) -> Array:
	return ACHADOS.keys().filter(func(id: String) -> bool: return ACHADOS[id].lugar == lugar)


# --- O que fica guardado -----------------------------------------------------

const COLECOES: Array[String] = ["lugares", "achados", "folhas", "desenhos"]


static func nova() -> Dictionary:
	return {"lugares": [], "achados": [], "folhas": [], "desenhos": [], "adivinhas": []}


static func total(colecao: String) -> int:
	return {"lugares": LUGARES.size(), "achados": ACHADOS.size(), "folhas": FOLHAS.size(), "desenhos": BICHOS.size()}[colecao]


static func quantos(partida: Object, colecao: String) -> int:
	return partida.andancas[colecao].size()


# Guarda o que se achou e dá o prêmio. Devolve o que mudou: {} se já tinha, e "fechou" quando acabou a coleção.
static func achar(partida: Object, colecao: String, o_que: Variant) -> Dictionary:
	var lista: Array = partida.andancas[colecao]
	if o_que in lista:
		return {}
	lista.append(o_que)
	var premio := {"dinheiro": 0, "honra": 0, "fama": 0}
	match colecao:
		"lugares":
			premio.fama = 1
		"achados":
			# Quem examina tudo o que há num lugar tem o que contar na praça.
			if achados_de(ACHADOS[o_que].lugar).all(func(id: String) -> bool: return id in lista):
				premio.fama = 2
		"folhas":
			partida.praticar("oratoria", 1)
		"desenhos":
			partida.praticar("animais", 2)
	var fechou: bool = lista.size() == total(colecao)
	if fechou:
		premio.fama += 4
		premio.honra += 3
	partida.aplicar(premio)
	premio.fechou = fechou
	return premio


# Uma conta de missão: {"folhas": 6} pede seis folhas; {"achados": ["arca"]} pede aquele achado.
static func tem(partida: Object, pede: Dictionary) -> bool:
	for colecao: String in pede:
		var falta: bool = partida.andancas[colecao].size() < int(pede[colecao]) if pede[colecao] is float or pede[colecao] is int \
			else pede[colecao].any(func(id: String) -> bool: return not id in partida.andancas[colecao])
		if falta:
			return false
	return true


static func num_lugar(ponto: Vector3) -> bool:
	return LUGARES.values().any(func(lugar: Dictionary) -> bool: return ponto.distance_to(lugar.centro) < lugar.raio)


# Terreno onde o mato sorteado não é desenhado.
static func ocupa(ponto: Vector3) -> bool:
	return num_lugar(ponto) or FOLHAS.any(func(folha: Vector3) -> bool: return ponto.distance_to(folha) < 1.5)
