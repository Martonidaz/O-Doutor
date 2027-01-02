extends RefCounted
# A época do jogo: que notícia já chegou à vila, onde estão as coisas de 1878 e como se manda um telegrama.
# Só contas e listas. Os textos estão em textos/epoca.json, e quem põe tudo na rua é vila/epoca.gd.
# De onde veio cada fato: docs/passo-32-a-epoca-de-1878.md.

const Calendario = preload("res://regras/calendario.gd")

# As coisas para achar. "loja" fica na calçada de uma loja de regras/comercio.gd; "onde" é um ponto do mapa.
# "forma" é o desenho, em vila/epoca.gd.
const ACHADOS := {
	"moedas": {"loja": "bodega", "forma": "moedas"},
	"retrato": {"loja": "coletoria", "forma": "quadro"},
	"pesos": {"loja": "ferraria", "forma": "pesos"},
	"costura": {"loja": "armarinho", "forma": "costura"},
	"formulario": {"loja": "botica", "forma": "livro"},
	"tipos": {"loja": "livraria", "forma": "quadro"},
	"bendego": {"loja": "ourives", "forma": "pedra"},
	"querosene": {"loja": "armazem", "forma": "lampiao"},
	"ferro": {"loja": "drogaria", "forma": "vidros"},
	"ibiapina": {"onde": Vector3(3.9, 0, -25.4), "forma": "carta"},
	"selos": {"onde": Vector3(-4.6, 0, 1.6), "forma": "carta"},
	"telegrafo": {"onde": Vector3(23.5, 0, -28.5), "forma": "telegrafo"},
}
const NA_CALCADA := Vector3(-1.5, 0, 2.3)  # contado da loja: do lado do balcão, longe de quem atende
const JORNAL := Vector3(4.6, 0, -6)
const FAMA_DO_ALMANAQUE := 5  # quem achou as doze coisas vira assunto

# O alfabeto do telégrafo, só com as letras de PALAVRA. O ponto é um toque curto, e o traço, um comprido.
const MORSE := {"B": "-...", "R": ".-.", "A": ".-", "S": "...", "I": "..", "L": ".-.."}
const PALAVRA := "BRASIL"
const DESDE_O_FIO := "1882-04-01"  # quando o cabo do mar já chegava à capital
const PRECO_DO_TELEGRAMA := 2  # mil-réis
const FAMA_DO_TELEGRAMA := 2


# --- O jornal ----------------------------------------------------------------

# As notícias que já chegaram, da mais nova para a mais velha. "chega" é o dia em que o jornal alcança o sertão,
# semanas depois do fato. A data vem como ano-mês-dia, e nessa ordem comparar os textos é comparar os dias.
static func chegaram(edicoes: Array, data: int) -> Array:
	var hoje := em_texto(data)
	var lista := edicoes.filter(func(edicao: Dictionary) -> bool: return edicao.chega <= hoje)
	lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.chega > b.chega)
	return lista


static func em_texto(data: int) -> String:
	var dia := Calendario.partes(data)
	return "%04d-%02d-%02d" % [dia.year, dia.month, dia.day]


# --- As coisas de 1878 -------------------------------------------------------

static func marca(id: String) -> String:
	return "epoca_" + id


static func achados(marcas: Array) -> Array[String]:
	var lista: Array[String] = []
	for id: String in ACHADOS:
		if marca(id) in marcas:
			lista.append(id)
	return lista


# --- O telégrafo -------------------------------------------------------------

static func ha_fio(data: int) -> bool:
	return data >= Calendario.ler(DESDE_O_FIO)


# Três toques para escolher: o da letra e os de outras duas. A conta com "vez" muda a ordem sem usar sorteio,
# para os dois jogadores de uma mesma vila verem a mesma tela.
static func toques(letra: String, vez: int) -> Array[String]:
	var letras: Array = MORSE.keys()
	var onde := letras.find(letra)
	var lista: Array[String] = []
	for passo: int in [0, 1, 3]:
		lista.append(MORSE[letras[(onde + passo) % letras.size()]])
	for i in vez % 3:
		lista.push_back(lista.pop_front())
	return lista
