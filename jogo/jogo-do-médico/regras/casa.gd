extends RefCounted
# A casa e o consultório do doutor: os móveis, a tinta e o papel que diz de quem é a casa.
# Os nomes estão em textos/casa.json. Quem desenha é vila/reforma.gd.

const ESCRITURA := 60
const CONFORTO_DO_DONO := 5  # quem dorme no que é seu dorme melhor
const TINTA := 5  # uma lata pinta uma parte
const POR_FAMA := 10  # pontos de capricho no consultório para cada ponto de fama por manhã

# "pontos": em casa são conforto, e cada um é 1 de vida a mais ao acordar. No consultório são capricho.
# A maca, o biombo e o armário também servem na consulta.
const MOVEIS := {
	"piano": {"onde": "casa", "preco": 30, "pontos": 6},
	"poltrona": {"onde": "casa", "preco": 18, "pontos": 4},
	"comoda": {"onde": "casa", "preco": 16, "pontos": 3},
	"estante": {"onde": "casa", "preco": 14, "pontos": 3},
	"oratorio": {"onde": "casa", "preco": 12, "pontos": 3},
	"filtro": {"onde": "casa", "preco": 8, "pontos": 2},
	"vaso": {"onde": "casa", "preco": 5, "pontos": 1},
	"maca": {"onde": "consultorio", "preco": 24, "pontos": 5},
	"armario": {"onde": "consultorio", "preco": 18, "pontos": 4},
	"placa": {"onde": "consultorio", "preco": 14, "pontos": 4},
	"biombo": {"onde": "consultorio", "preco": 12, "pontos": 3},
	"lavatorio": {"onde": "consultorio", "preco": 10, "pontos": 3},
	"jardineira": {"onde": "consultorio", "preco": 5, "pontos": 1},
}
# Os cantos livres da casa. Cada um recebe um móvel, então há mais móveis que lugar: é preciso escolher.
const CANTOS: Array[String] = ["fundo", "bau", "canto", "porta_esquerda", "porta_direita"]

const PARTES := {"dentro": "casa", "fora": "casa", "porta": "casa", "consultorio": "consultorio", "detalhe": "consultorio"}
const CORES := {"cal": "efe6d2", "amarelo": "e3c069", "rosa": "d99a96", "azul": "8fb3c4", "verde": "93b08a", "barro": "b5683f",
	"anil": "2f5f8f", "vinho": "7a2a36", "mata": "2f5a42"}


static func nova() -> Dictionary:
	return {"escritura": false, "moveis": {}, "cores": {}, "consultorio": {"maca": false, "biombo": false, "armario": false}}


static func e_dono(partida: Object) -> bool:
	return partida.casa.escritura


static func comprar_escritura(partida: Object) -> bool:
	if e_dono(partida) or partida.dinheiro < ESCRITURA:
		return false
	partida.dinheiro -= ESCRITURA
	partida.casa.escritura = true
	return true


static func tem(movel: String, partida: Object) -> bool:
	if MOVEIS[movel].onde == "casa":
		return partida.casa.moveis.has(movel)
	return partida.casa.consultorio.get(movel, false)


static func comprar(movel: String, preco: int, partida: Object) -> bool:
	if tem(movel, partida) or partida.dinheiro < preco:
		return false
	partida.dinheiro -= preco
	receber(movel, partida)
	return true


# Em casa, o móvel novo vai para o primeiro canto vazio. Se não há nenhum, fica guardado: canto "".
static func receber(movel: String, partida: Object) -> void:
	if MOVEIS[movel].onde == "casa":
		var livres := cantos_livres(partida)
		partida.casa.moveis[movel] = livres[0] if livres else ""
	else:
		partida.casa.consultorio[movel] = true


static func perder(movel: String, partida: Object) -> void:
	if MOVEIS[movel].onde == "casa":
		partida.casa.moveis.erase(movel)
	else:
		partida.casa.consultorio[movel] = false


static func cantos_livres(partida: Object) -> Array:
	return CANTOS.filter(func(canto: String) -> bool: return not canto in partida.casa.moveis.values())


# Leva o móvel para o próximo canto vazio. Depois do último ele é guardado, e aí a volta recomeça.
static func mudar_de_canto(movel: String, partida: Object) -> void:
	var agora: String = partida.casa.moveis[movel]
	for canto: String in CANTOS.slice(CANTOS.find(agora) + 1):
		if canto in cantos_livres(partida):
			partida.casa.moveis[movel] = canto
			return
	partida.casa.moveis[movel] = ""


# A casa só se pinta com a escritura na mão. O consultório é seu desde o começo.
static func pode_pintar(parte: String, partida: Object) -> bool:
	return PARTES[parte] == "consultorio" or e_dono(partida)


static func pintar(parte: String, cor: String, partida: Object) -> bool:
	if not pode_pintar(parte, partida) or partida.dinheiro < TINTA or partida.casa.cores.get(parte, "") == cor:
		return false
	partida.dinheiro -= TINTA
	partida.casa.cores[parte] = cor
	return true


# Móvel guardado não conforta ninguém.
static func conforto(partida: Object) -> int:
	var soma := CONFORTO_DO_DONO if e_dono(partida) else 0
	for movel: String in partida.casa.moveis:
		if partida.casa.moveis[movel] != "":
			soma += MOVEIS[movel].pontos
	return soma


static func capricho(partida: Object) -> int:
	var soma := 0
	for movel: String in partida.casa.consultorio:
		if partida.casa.consultorio[movel]:
			soma += MOVEIS[movel].pontos
	return soma


static func fama_por_dia(partida: Object) -> int:
	return floori(capricho(partida) / float(POR_FAMA))
