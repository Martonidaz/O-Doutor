extends RefCounted
# As contas de uma briga: armas, humores, chances e o que a vila diz depois.
# Só números e listas, para dar para testar sem abrir o jogo.

# "dano" é quantos pontos de resistência o golpe tira. Quem ataca na rua tem de 3 a 5.
# "medo" soma na chance de intimidar. "suspeita" é o que a polícia pensa de quem usa a arma.
const ARMAS := {
	"cacete": {"nome": "Cacete de jucá", "preco": 8, "dano": 2, "alcance": 1.9, "folego": 16, "medo": 8, "suspeita": 5},
	"relho": {"nome": "Relho de couro cru", "preco": 12, "dano": 1, "alcance": 2.7, "folego": 14, "medo": 10, "suspeita": 5, "desarma": true},
	"facao": {"nome": "Facão de mato", "preco": 22, "dano": 3, "alcance": 1.8, "folego": 18, "medo": 20, "suspeita": 15},
	"garrucha": {"nome": "Garrucha de um tiro", "preco": 45, "dano": 4, "alcance": 14.0, "folego": 10, "medo": 30, "suspeita": 30, "tiro": true},
}
const PRECO_DO_CHUMBO := 4
const TIROS_POR_COMPRA := 3

# De mão vazia, três golpes em sequência. Quem demora mais que ESPERA recomeça do primeiro.
const SEQUENCIA: Array[Dictionary] = [
	{"gesto": "soco", "dano": 1, "folego": 8, "empurra": 2.5},
	{"gesto": "maletada", "dano": 1, "folego": 10, "empurra": 3.0},
	{"gesto": "chute", "dano": 2, "folego": 16, "empurra": 5.0},
]
const ESPERA := 1.3  # segundos
const ALCANCE_DA_MAO := 1.5

# Como a pessoa está muda o que dá para fazer com ela. "fecha" são os jeitos que nem adianta tentar.
# Os números somam na chance de cada jeito, em pontos de cem.
const HUMORES := {
	"bebado": {"fecha": ["persuadir"], "intimidar": 0, "desculpar": 25, "pagar": 20, "guarda": 0.08, "vida": 4, "rende": 1},
	"bravo": {"fecha": ["pagar"], "persuadir": -15, "intimidar": 5, "desculpar": 0, "guarda": 0.2, "vida": 4, "rende": 0},
	"medroso": {"fecha": [], "persuadir": 15, "intimidar": 30, "desculpar": 20, "pagar": 20, "guarda": 0.3, "vida": 3, "rende": 2},
	"frio": {"fecha": ["intimidar", "desculpar"], "persuadir": -10, "pagar": 20, "guarda": 0.35, "vida": 5, "rende": 0},
}

# O que cada fim de briga muda. "comecou" é somado quando foi o doutor quem deu o primeiro golpe.
const FINS := {
	"venceu": {"honra": 0, "fama": 4},
	"conversou": {"honra": 3, "fama": 2},
	"intimidou": {"honra": -3, "fama": 3},
	"pagou": {"honra": 0, "fama": -1},
	"fugiu": {"honra": 0, "fama": -2},
	"perdeu": {"honra": 0, "fama": -3},
	"comecou": {"honra": -5, "fama": -4},
}
const VIDA_DO_MEDO := 25  # quem já apanhou ouve melhor

const FOLEGO := 60.0  # o de quem tem vigor 1. Cada golpe gasta uma parte
const FOLEGO_POR_VIGOR := 15.0
const APARAR := 0.28  # segundos: guarda levantada em cima da hora devolve o golpe
const NA_GUARDA := 0.25  # a parte do golpe que passa pela guarda


static func folego_total(vigor: int, fraco := false) -> float:
	return (FOLEGO + FOLEGO_POR_VIGOR * (vigor - 1)) * (0.6 if fraco else 1.0)


# Quanto dói no médico: inteiro, um quarto com a guarda levantada, nada se aparou em cima da hora.
static func dano_que_passa(dano: int, guarda_ha: float) -> int:
	if guarda_ha < 0.0:
		return dano
	return 0 if guarda_ha <= APARAR else ceili(dano * NA_GUARDA)


static func fechado(humor: String, jeito: String, machucado := false) -> bool:
	# Depois de apanhar bastante, até o bravo escuta.
	return jeito in HUMORES[humor].fecha and not (machucado and humor == "bravo")


# "base" é a chance que a habilidade dá, de 0 a 100. "medo" é o da arma na mão. "vitorias" é a sua história na rua.
# "resiste" é o quanto esta pessoa é difícil para este jeito: vem de regras/dificuldade.gd.
static func chance(jeito: String, humor: String, base: int, medo := 0, vitorias := 0, machucado := false, resiste := 0) -> int:
	var soma: int = base + int(HUMORES[humor].get(jeito, 0))
	if jeito == "intimidar":
		soma += medo + 2 * mini(vitorias, 5)
	if machucado:
		soma += VIDA_DO_MEDO
	return clampi(soma - resiste, 5, 95)


# Soma o fim da briga com o preço de ter começado e o de ter usado arma contra quem não tinha.
static func fim(como: String, comecou := false, arma := "", ele_tinha_arma := false) -> Dictionary:
	var soma: Dictionary = {"dinheiro": 0, "honra": FINS[como].honra, "fama": FINS[como].fama, "suspeita": 0}
	if comecou:
		soma.honra += FINS.comecou.honra
		soma.fama += FINS.comecou.fama
		soma.suspeita += 20
	if como == "venceu" and arma != "":
		soma.suspeita += ARMAS[arma].suspeita if not ele_tinha_arma else 0
		soma.honra -= 0 if ele_tinha_arma else 3
	return soma


# De quantos em quantos dias aparece alguém procurando briga. O primeiro vem sempre, a partir do segundo dia.
static func vem_alguem(dia: int, ja_brigou: bool, honra: int, sorte: float) -> bool:
	if dia < 2:
		return false
	return not ja_brigou or sorte < (0.65 if honra <= -20 else 0.45)


# As frases foram escritas para "ele". Quando quem briga é ela, troca só as palavras inteiras.
const DELA := {"ele": "ela", "Ele": "Ela", "dele": "dela", "nele": "nela", "parado": "parada", "atacado": "atacada"}


static func no_feminino(texto: String) -> String:
	var procura := RegEx.create_from_string("\\p{L}+")
	var pronto := ""
	var ate := 0
	for palavra in procura.search_all(texto):
		pronto += texto.substr(ate, palavra.get_start() - ate) + DELA.get(palavra.get_string(), palavra.get_string())
		ate = palavra.get_end()
	return pronto + texto.substr(ate)
