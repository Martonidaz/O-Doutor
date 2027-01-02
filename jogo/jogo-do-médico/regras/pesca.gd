extends RefCounted
# A pesca de vara: que peixe há em cada água, a sorte de quem morde e a briga na linha.
# Aqui só há contas. A vara, a boia e as teclas estão em vila/pesca.gd.
#
# Tilápia e tucunaré ficam de fora: chegaram aos açudes daqui no século XX.

const Despojos = preload("res://regras/despojos.gd")

# "vez" é o peso no sorteio, "kg" é o menor e o maior, "forca" é quanto ele puxa (1 é o normal)
# e "isca" é quantas vezes mais ele aparece com minhoca no anzol.
const PEIXES := {
	"piaba": {"onde": ["acude", "rio"], "vez": 30, "kg": [0.03, 0.12], "forca": 0.5, "isca": 1.0},
	"cangati": {"onde": ["acude", "rio"], "vez": 20, "kg": [0.1, 0.5], "forca": 0.7, "isca": 1.5},
	"piau": {"onde": ["acude", "rio"], "vez": 18, "kg": [0.3, 1.5], "forca": 1.0, "isca": 1.0},
	"traira": {"onde": ["acude", "rio"], "vez": 12, "kg": [0.5, 2.5], "forca": 1.3, "isca": 2.0},
	"curimata": {"onde": ["rio"], "vez": 16, "kg": [0.8, 3.5], "forca": 1.2, "isca": 0.7},
	"jundia": {"onde": ["rio"], "vez": 8, "kg": [1.0, 6.0], "forca": 1.5, "isca": 2.0},
	"agulha": {"onde": ["mar"], "vez": 28, "kg": [0.05, 0.2], "forca": 0.6, "isca": 1.0},
	"cioba": {"onde": ["mar"], "vez": 20, "kg": [0.8, 4.0], "forca": 1.2, "isca": 1.5},
	"cavala": {"onde": ["mar"], "vez": 12, "kg": [2.0, 9.0], "forca": 1.6, "isca": 1.2},
	"garoupa": {"onde": ["mar"], "vez": 6, "kg": [3.0, 15.0], "forca": 1.75, "isca": 2.0},
}
const BOTA := "bota"  # às vezes o que vem não é peixe
const CHANCE_DA_BOTA := 0.05
# Quantos cada água dá por dia. Na seca o açude é uma poça, e o mar nem sabe que há seca.
const POR_DIA := {"acude": 6, "rio": 7, "mar": 9}
const NA_SECA := {"acude": 2, "rio": 3, "mar": 9}
const PRECO_DA_VARA := 4

# A briga na linha. A tensão vai de 0 a 1: cada puxada soma, e o tempo alivia.
const LONGE := 7.0  # metros de linha no começo
const PUXADA := 0.22  # tensão de uma puxada num peixe de força 1
const NA_CORRIDA := 2.2  # puxar enquanto ele corre custa isto a mais
const ALIVIO := 0.38  # tensão que some por segundo
const RECOLHE := 0.75  # metros por puxada
const FOGE := 0.25  # metros por segundo que o peixe de força 1 toma de volta
const CORRE := 1.6  # quantas vezes mais ele toma durante a corrida
const ESCAPA := 12.0  # com tanta linha para fora, ele se solta


static func estoque(lugar: String, partida: Object) -> int:
	var tem: int = (NA_SECA if partida.ano < 1880 and not partida.chove() else POR_DIA)[lugar]
	return maxi(0, tem - partida.feito_hoje.count("pescou_" + lugar))


# Quanto cada peixe pesa no sorteio desta água, com ou sem isca.
static func pesos(lugar: String, isca: bool) -> Dictionary:
	var lista := {}
	for peixe: String in PEIXES:
		if lugar in PEIXES[peixe].onde:
			lista[peixe] = PEIXES[peixe].vez * (PEIXES[peixe].isca if isca else 1.0)
	return lista


# A chance de cada um: a parte dele dividida pelo todo.
static func chance(peixe: String, lugar: String, isca: bool) -> float:
	var lista := pesos(lugar, isca)
	var todo := 0.0
	for peso: float in lista.values():
		todo += peso
	return (1.0 - CHANCE_DA_BOTA) * lista.get(peixe, 0.0) / todo


# Imagine uma régua com um pedaço para cada peixe. O dado escolhe um ponto da régua.
static func sortear(lugar: String, isca: bool, dado: RandomNumberGenerator) -> Dictionary:
	if dado.randf() < CHANCE_DA_BOTA:
		return {"peixe": BOTA, "kg": 1.0, "forca": 0.6}
	var lista := pesos(lugar, isca)
	var todo := 0.0
	for peso: float in lista.values():
		todo += peso
	var ponto := dado.randf() * todo
	var qual: String = lista.keys()[-1]
	for peixe: String in lista:
		ponto -= lista[peixe]
		if ponto < 0:
			qual = peixe
			break
	var regra: Dictionary = PEIXES[qual]
	# O quadrado de um número entre 0 e 1 é menor que ele: por isso os grandes são raros.
	var kg: float = lerpf(regra.kg[0], regra.kg[1], pow(dado.randf(), 2.0))
	return {"peixe": qual, "kg": snappedf(kg, 0.01), "forca": regra.forca}


# Quantos segundos até a boia afundar. Com isca, a metade.
static func espera(isca: bool, dado: RandomNumberGenerator) -> float:
	return dado.randf_range(3.0, 8.0) * (0.5 if isca else 1.0)


# O tempo para reagir: peixe forte dá menos. Nunca menos de sete décimos de segundo.
static func janela(forca: float) -> float:
	return maxf(0.7, 1.7 - 0.45 * forca)


# Um pedaço de segundo da briga. "linha" é {"tensao", "metros"}, e a função muda os dois.
static func brigar(linha: Dictionary, forca: float, corre: bool, puxou: bool, delta: float) -> String:
	linha.tensao = maxf(0.0, linha.tensao - ALIVIO * delta)
	linha.metros += FOGE * forca * (CORRE if corre else 1.0) * delta
	if puxou:
		linha.tensao += PUXADA * forca * (NA_CORRIDA if corre else 1.0)
		linha.metros -= RECOLHE
	if linha.tensao >= 1.0:
		return "quebrou"
	if linha.metros >= ESCAPA:
		return "escapou"
	return "pegou" if linha.metros <= 0.8 else ""


# Quantas refeições dá um peixe: uma a cada 700 gramas, no mínimo uma e no máximo seis.
static func postas(kg: float) -> int:
	return clampi(ceili(kg / 0.7), 1, 6)


# Guarda o peixe. Devolve {"postas", "escamas", "recorde"}: recorde é o maior daquela espécie até hoje.
static func levar(pego: Dictionary, lugar: String, partida: Object) -> Dictionary:
	partida.feito_hoje.append("pescou_" + lugar)
	if pego.peixe == BOTA:
		return {"postas": 0, "escamas": 0, "recorde": false}
	var recordes: Dictionary = partida.campo.pesca.recordes
	var recorde: bool = recordes.has(pego.peixe) and pego.kg > recordes[pego.peixe]
	recordes[pego.peixe] = maxf(recordes.get(pego.peixe, 0.0), pego.kg)
	var quanto := postas(pego.kg)
	partida.Oficio.por("peixe", quanto, partida)
	var escamas := Despojos.escamas(pego.peixe, quanto)
	if escamas > 0:
		partida.Oficio.por("escamas", escamas, partida)
	return {"postas": quanto, "escamas": escamas, "recorde": recorde}
