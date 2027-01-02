extends RefCounted
# A caça miúda: onde há rastro hoje, quando o bicho se assusta e o que a arapuca pega de noite.
# Aqui só há contas. O bicho e as pegadas estão em vila/caca.gd.

const Despojos = preload("res://regras/despojos.gd")
const Habilidades = preload("res://regras/habilidades.gd")
const Lugares = preload("res://regras/lugares.gd")
const Roca = preload("res://regras/roca.gd")

# "medo" é a distância, em metros, em que ele percebe quem se mexe. O que ele deixa está em regras/despojos.gd.
const BICHOS := {
	"prea": {"medo": 9.0, "correr": 6.5, "cor": "7a6248", "tamanho": 0.75},
	"moco": {"medo": 11.0, "correr": 7.5, "cor": "6d6a66", "tamanho": 1.0},
	"cutia": {"medo": 13.0, "correr": 8.5, "cor": "9a5a2e", "tamanho": 1.35},
}
# Onde um rastro pode começar: beira de caminho, em chão que Lugares.livre deixa livre. Cada dia tem dois.
const RASTROS: Array[Vector3] = [Vector3(-32, 0, -8), Vector3(34, 0, 8), Vector3(-47, 0, 40), Vector3(34, 0, 48),
	Vector3(-14, 0, 52), Vector3(16, 0, 56), Vector3(-16, 0, 78), Vector3(14, 0, 100), Vector3(-14, 0, 176), Vector3(16, 0, 192)]
const POR_DIA := 2
const PEGADAS := 9
const COMPRIMENTO := 16.0  # metros do começo do rastro até o bicho
const MAO := 1.7  # metros: a que distância dá para agarrar
const TIRO := 14.0  # metros: o alcance da garrucha no bicho parado
const QUIETO := 0.4  # metros por segundo: mais devagar que isto é estar parado
const CORRENDO := 3.6  # quem corre se ouve até com o bicho comendo
const COM_CRIA := 0.3  # a chance de ser uma fêmea com filhote
const NA_SEMANA := 4  # daqui para cima é demais, e o mato se fecha
const FECHADO := 3  # por quantos dias
const DA_ARAPUCA := 50  # por cento, no nível 1 de bichos


# Dois lugares diferentes por dia, sempre os mesmos para o mesmo dia.
static func rastros_de(dia: int) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var primeiro := floori(Roca.sorte(dia, 10) * RASTROS.size())
	# O segundo pula de 1 a 9 casas para a frente: nunca cai no mesmo lugar.
	var pulo := 1 + floori(Roca.sorte(dia, 11) * (RASTROS.size() - 1))
	for i in POR_DIA:
		var bichos: Array = BICHOS.keys()
		lista.append({"onde": RASTROS[(primeiro + pulo * i) % RASTROS.size()],
			"bicho": bichos[floori(Roca.sorte(dia, 12 + i) * bichos.size())],
			"cria": Roca.sorte(dia, 14 + i) < COM_CRIA, "id": "rastro%d" % i})
	return lista


# Pegada pode atravessar uma trilha. Casa e água, não.
static func passa(ponto: Vector3) -> bool:
	# Na primeira vila as casas vão até x = 32. Nas outras, a rua tem uma casa de cada lado.
	var na_vila := absf(ponto.x) < (32.0 if ponto.z < 34 else 5.0 if ponto.z < 115 else 13.0)
	return not na_vila and absf(ponto.x) < 53 and ponto.z > -42 and ponto.distance_to(Lugares.LISTA.acude.centro) > 12.0 and not Lugares.na_lavoura(ponto) and not Lugares.Andancas.num_lugar(ponto)


# Oito direções; a primeira livre serve. A do dia vem na frente. Onde o bicho come, não pode haver nada.
static func direcao(rastro: Dictionary, dia: int) -> Vector3:
	for i in 8:
		var rumo := Vector3.RIGHT.rotated(Vector3.UP, TAU * ((dia + i * 3) % 8) / 8)
		if [4.0, 8.0, 12.0].all(func(metros: float) -> bool: return passa(rastro.onde + rumo * metros)) \
				and [COMPRIMENTO, COMPRIMENTO + 4.0].all(func(metros: float) -> bool: return passa(rastro.onde + rumo * metros) and Lugares.livre(rastro.onde + rumo * metros)):
			return rumo
	return Vector3.ZERO


static func fechado(partida: Object) -> bool:
	return partida.dia < partida.campo.caca.fechado


# Ele percebe quem se mexe enquanto olha em volta. Comendo, só percebe quem corre.
static func assusta(metros: float, rapidez: float, atento: bool, bicho: String, animais: int) -> bool:
	if metros > Habilidades.distancia_do_medo(BICHOS[bicho].medo, animais):
		return false
	return rapidez > (QUIETO if atento else CORRENDO)


# Quantos foram pegos nos últimos sete dias. O de hoje já conta.
static func na_semana(partida: Object) -> int:
	return partida.campo.caca.dias.filter(func(dia: int) -> bool: return dia > partida.dia - 7).size()


# Devolve verdadeiro quando passou da conta: o mato se fecha por uns dias.
static func levar(bicho: String, partida: Object) -> bool:
	Despojos.levar(bicho, partida)
	return contar(partida)


# Mais um bicho manso do mato que não volta. Veado, raposa e tatu, de vila/feras.gd, contam junto com a caça miúda.
static func contar(partida: Object) -> bool:
	partida.praticar("animais", partida.PONTOS_POR_USO)
	partida.campo.caca.dias.append(partida.dia)
	partida.campo.caca.dias = partida.campo.caca.dias.filter(func(dia: int) -> bool: return dia > partida.dia - 7)
	if na_semana(partida) <= NA_SEMANA:
		return false
	partida.campo.caca.fechado = partida.dia + FECHADO + 1
	partida.campo.caca.dias = []
	return true


static func soltar(cria: bool, partida: Object) -> void:
	partida.aplicar({"dinheiro": 0, "honra": 3 if cria else 1, "fama": 0})
	partida.praticar("animais", partida.PONTOS_POR_USO)


# --- Arapuca -----------------------------------------------------------------

static func chance_da_arapuca(animais: int) -> int:
	return mini(DA_ARAPUCA + 8 * (animais - 1), 90)


static func armar(rastro: Dictionary, partida: Object) -> bool:
	if partida.campo.caca.arapuca:
		return false
	partida.campo.caca.arapuca = {"onde": rastro.onde, "bicho": rastro.bicho, "cria": rastro.cria, "dia": partida.dia, "pegou": false}
	return true


# De noite o bicho passa, ou não passa. A sorte é a do dia, e a chance é a do nível.
static func amanhecer(partida: Object) -> Array[String]:
	var arapuca: Dictionary = partida.campo.caca.arapuca
	if not arapuca or arapuca.pegou:
		return []
	arapuca.pegou = Roca.sorte(partida.dia, 20) * 100 < chance_da_arapuca(partida.nivel("animais"))
	return []
