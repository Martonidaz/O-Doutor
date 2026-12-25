extends RefCounted
# Quanto cada animal corre e o que cada um aceita levar. Só contas: quem desenha é vila/cavalo.gd.

const Veiculos = preload("res://regras/veiculos.gd")

# "rapidez" multiplica o passo do médico, que é 3 m/s andando e 6 correndo.
const ANIMAIS := {
	"cavalo": {"rapidez": 2.1, "leva": ["pessoa", "carga"], "nivel": 1},
	"jumento": {"rapidez": 1.5, "leva": ["carga"], "nivel": 1},
	"mula": {"rapidez": 2.9, "leva": ["pessoa"], "nivel": 3},
	"carro_de_boi": {"rapidez": 1.05, "leva": ["pessoa", "carga"], "nivel": 1, "rodas": true},
	"jangada": {"rapidez": 1.8, "leva": ["pessoa", "carga"], "nivel": 1, "rodas": true},
}
const PESO := {"": 0.0, "pessoa": 0.2, "carga": 0.35}  # a parte da rapidez que se perde
const PESO_NO_JUMENTO := 0.1  # ele nasceu para isso
const POR_NIVEL := 0.05
const COM_SELA := 1.1
const COM_FITA := 1.2  # a fita da Comadre Fulozinha
const METROS_POR_PONTO := 60.0  # quanto se cavalga para aprender um ponto


# Quem ainda não tem a habilidade na partida monta como quem começa.
static func nivel(partida: Object) -> int:
	return partida.nivel("montaria") if partida.pontos.has("montaria") else 1


# Quantas vezes o animal é mais rápido que o médico a pé.
static func fator(tipo: String, nivel_dele: int, leva: String, itens: Array) -> float:
	var quanto: float = ANIMAIS[tipo].rapidez * (1.0 + POR_NIVEL * (nivel_dele - 1))
	if ANIMAIS[tipo].get("rodas", false):
		return quanto  # quem carrega o peso é a madeira, não o lombo
	if "fita" in itens:
		quanto *= COM_FITA
	if "sela" in itens and tipo == "cavalo":
		quanto *= COM_SELA
	var peso: float = PESO_NO_JUMENTO if tipo == "jumento" and leva == "carga" else PESO[leva]
	if leva == "carga" and "alforje" in itens:
		peso = 0.0
	# Cada nível tira um quinto do atraso: no nível 5 sobra só um quinto dele.
	return quanto * (1.0 - peso * (1.0 - 0.2 * (nivel_dele - 1)))


static func aceita(tipo: String, leva: String) -> bool:
	return leva in (ANIMAIS.get(tipo, Veiculos.LISTA.get(tipo, {"leva": []})).leva as Array)
