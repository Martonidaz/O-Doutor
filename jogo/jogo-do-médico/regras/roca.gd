extends RefCounted
# A roça do doutor: o que se planta, quanto demora, o que a seca mata e quem traz cada semente.
# Aqui só há contas. O que fica guardado está em Partida.campo.roca, e o desenho, em vila/roca.gd.
#
# Para criar uma planta: uma linha em PLANTAS, uma em QUEM_TRAZ, os textos em textos/campo.json e o desenho em vila/lavoura.gd.

const Tempo = preload("res://regras/tempo.gd")
const Oficio = preload("res://regras/oficio.gd")

const CANTEIROS := 8
const SEDE := 3  # dias sem água, seguidos, que matam uma planta comum
const NO_SECO := 0.5  # quanto a planta rústica cresce num dia sem água
const CABACA := 4  # regas que cabem numa viagem até o açude
const SEMENTES := 4  # quantas vêm de presente quando a planta chega
const DE_VOLTA := 2  # cada colheita guarda semente para dois canteiros: o plantado e mais um
const PRECO_DA_CERCA := 25
const CHANCE_DO_GADO := 0.3  # por noite, sem cerca e com alguma coisa madura
const DIVIDA_DO_GADO := 6  # moedas que o vaqueiro oferece pelo estrago
const CESTA := 3  # quantas comidas enchem uma cesta
const CESTA_DADA := {"honra": 4, "fama": 1}  # uma vez por dia

# "dias" é quantos dias com água ela pede, "vira" é o que entra na despensa (ou na mala, se for erva)
# e "rende" é quanto. As rústicas aguentam a seca: crescem devagar em vez de morrer.
const PLANTAS := {
	"feijao": {"dias": 3, "rustica": false, "vira": "feijao", "rende": 3},
	"milho": {"dias": 4, "rustica": false, "vira": "milho", "rende": 4},
	"mandioca": {"dias": 5, "rustica": true, "vira": "mandioca", "rende": 4},
	"jerimum": {"dias": 4, "rustica": false, "vira": "jerimum", "rende": 3},
	"mastruz": {"dias": 3, "rustica": false, "vira": "ervas", "rende": 3},
	"capim_santo": {"dias": 3, "rustica": false, "vira": "ervas", "rende": 3},
	"babosa": {"dias": 5, "rustica": true, "vira": "ervas", "rende": 4},
	"gergelim": {"dias": 4, "rustica": true, "vira": "gergelim", "rende": 3},
	"melancia": {"dias": 4, "rustica": false, "vira": "fruta", "rende": 4},
	"cana": {"dias": 6, "rustica": false, "vira": "acucar", "rende": 5},
	"algodao": {"dias": 6, "rustica": true, "vira": "algodao", "rende": 4},
}
const NO_COMECO: Array[String] = ["feijao", "milho", "mandioca"]
# O que libera cada semente. Basta uma condição: "marca" é uma cena vivida, "nivel" é o de plantas,
# "amigo" é alguém que chegou a esse degrau de regras/convivio.gd e "cidades" é quantas estão abertas.
const QUEM_TRAZ := {
	"jerimum": {"marca": "cena_retirantes"},
	"mastruz": {"amigo": ["Zefa", "amigo"], "marca": "cena_meninos"},
	"capim_santo": {"nivel": 2},
	"babosa": {"nivel": 3, "marca": "cena_bexiga"},
	"gergelim": {"marca": "cena_damiao"},
	"melancia": {"marca": "cena_chuva_potes"},
	"cana": {"cidades": 2},
	"algodao": {"cidades": 3},
}


static func nova() -> Dictionary:
	var canteiros: Array[Dictionary] = []
	for i in CANTEIROS:
		canteiros.append(vazio())
	var sementes := {}
	for planta in NO_COMECO:
		sementes[planta] = SEMENTES
	return {"canteiros": canteiros, "sementes": sementes, "cerca": false, "deve": 0}


static func vazio() -> Dictionary:
	return {"planta": "", "cresceu": 0.0, "regado": false, "seco": 0}


# Um número de 0 a 1 que depende só do dia e do "sal". O mesmo dia dá sempre o mesmo número:
# fechar e abrir o jogo não muda a sorte, e os outros sorteios da partida continuam como eram.
static func sorte(dia: int, sal: int) -> float:
	var dado := RandomNumberGenerator.new()
	dado.seed = hash([dia, sal])
	return dado.randf()


# --- Plantar, regar e colher -------------------------------------------------

static func semear(roca: Dictionary, onde: int, planta: String, chove: bool) -> bool:
	if roca.canteiros[onde].planta != "" or int(roca.sementes.get(planta, 0)) <= 0:
		return false
	roca.sementes[planta] -= 1
	roca.canteiros[onde] = {"planta": planta, "cresceu": 0.0, "regado": chove, "seco": 0}
	return true


# De 0 (acabou de plantar) a 1 (madura).
static func tamanho(canteiro: Dictionary) -> float:
	return 0.0 if canteiro.planta == "" else minf(canteiro.cresceu / PLANTAS[canteiro.planta].dias, 1.0)


static func madura(canteiro: Dictionary) -> bool:
	return canteiro.planta != "" and tamanho(canteiro) >= 1.0


static func quer_agua(canteiro: Dictionary) -> bool:
	return canteiro.planta != "" and not canteiro.regado and not madura(canteiro)


# Quantos dias faltam se não faltar água. Arredonda para cima: meio dia ainda é uma noite de espera.
static func faltam(canteiro: Dictionary) -> int:
	return ceili(PLANTAS[canteiro.planta].dias - canteiro.cresceu)


# Quem estudou plantas perde menos na colheita: uma unidade a mais no nível 3 e outra no 5.
static func rende(planta: String, nivel: int) -> int:
	return PLANTAS[planta].rende + floori((nivel - 1) / 2.0)


# Devolve {"coisa", "quanto"}, ou vazio se ainda não é hora.
static func colher(partida: Object, onde: int) -> Dictionary:
	var roca: Dictionary = partida.campo.roca
	var canteiro: Dictionary = roca.canteiros[onde]
	if not madura(canteiro):
		return {}
	var planta: String = canteiro.planta
	var quanto := rende(planta, partida.nivel("plantas"))
	Oficio.por(PLANTAS[planta].vira, quanto, partida)
	roca.sementes[planta] = int(roca.sementes.get(planta, 0)) + DE_VOLTA
	roca.canteiros[onde] = vazio()
	partida.praticar("plantas", partida.PONTOS_POR_USO)
	return {"coisa": PLANTAS[planta].vira, "quanto": quanto}


# --- A noite -----------------------------------------------------------------

# Uma noite na vida de um canteiro. Devolve "" ou "morreu".
static func anoitecer(canteiro: Dictionary) -> String:
	if canteiro.planta == "":
		return ""
	var regra: Dictionary = PLANTAS[canteiro.planta]
	if canteiro.regado:
		canteiro.cresceu = minf(canteiro.cresceu + 1.0, regra.dias)
		canteiro.seco = 0
	elif not madura(canteiro):
		canteiro.seco += 1
		if regra.rustica:
			canteiro.cresceu = minf(canteiro.cresceu + NO_SECO, regra.dias)
		elif canteiro.seco >= SEDE:
			canteiro.merge(vazio(), true)
			return "morreu"
	return ""


# Roda em Partida.dormir(), com o dia já virado. Os avisos são chaves de textos/campo.json.
static func amanhecer(partida: Object) -> Array[String]:
	var roca: Dictionary = partida.campo.roca
	var avisos: Array[String] = []
	var mortas := 0
	var estavam_verdes: Array = roca.canteiros.filter(func(um: Dictionary) -> bool: return not madura(um))
	for canteiro: Dictionary in roca.canteiros:
		mortas += int(anoitecer(canteiro) == "morreu")
		canteiro.regado = canteiro.planta != "" and partida.chove()  # se amanhece chovendo, hoje ninguém rega
	if mortas > 0:
		avisos.append("roca_secou")
	if comeram(partida):
		avisos.append("roca_gado")
	if estavam_verdes.any(madura):
		avisos.append("roca_madura")
	avisos.append_array(liberar(partida))
	repor(roca)
	return avisos


# No sertão de 1878 quem se cercava era a roça, e o gado andava solto. Sem cerca, um dia ele acha a sua.
static func comeram(partida: Object) -> bool:
	var roca: Dictionary = partida.campo.roca
	if roca.cerca or sorte(partida.dia, 1) >= CHANCE_DO_GADO:
		return false
	for canteiro: Dictionary in roca.canteiros:
		if madura(canteiro):
			canteiro.merge(vazio(), true)
			roca.deve += DIVIDA_DO_GADO
			return true
	return false


# Ninguém fica sem semente: um vizinho sempre guardou um punhado da que você perdeu.
static func repor(roca: Dictionary) -> void:
	for planta: String in roca.sementes:
		if roca.sementes[planta] <= 0 and not roca.canteiros.any(func(um: Dictionary) -> bool: return um.planta == planta):
			roca.sementes[planta] = 1


# --- Sementes ----------------------------------------------------------------

static func chegou(planta: String, partida: Object) -> bool:
	var pede: Dictionary = QUEM_TRAZ.get(planta, {})
	return pede.is_empty() or pede.has("marca") and pede.marca in partida.marcas \
		or pede.has("nivel") and partida.nivel("plantas") >= pede.nivel \
		or pede.has("cidades") and partida.cidades_abertas >= pede.cidades \
		or pede.has("amigo") and partida.tem_afinidade(pede.amigo[0], pede.amigo[1])


# Uma semente nova por manhã, para cada chegada ter a sua notícia.
static func liberar(partida: Object) -> Array[String]:
	for planta: String in PLANTAS:
		if not partida.campo.roca.sementes.has(planta) and chegou(planta, partida):
			partida.campo.roca.sementes[planta] = SEMENTES
			return ["semente_" + planta]
	return []


# --- Cerca e cesta -----------------------------------------------------------

static func cercar(partida: Object) -> bool:
	if partida.campo.roca.cerca or partida.dinheiro < PRECO_DA_CERCA:
		return false
	partida.dinheiro -= PRECO_DA_CERCA
	partida.campo.roca.cerca = true
	return true


static func comidas(partida: Object) -> int:
	var tudo := 0
	for coisa: String in Oficio.COLHEITAS:
		if Oficio.COLHEITAS[coisa].has("efeito"):
			tudo += Oficio.quanto_tem(coisa, partida)
	return tudo


static func pode_dar_cesta(partida: Object) -> bool:
	return comidas(partida) >= CESTA and not "deu_cesta" in partida.feito_hoje


# Tira sempre da comida que há mais, uma por uma: a cesta sai variada e nada acaba de repente.
static func dar_cesta(partida: Object) -> bool:
	if not pode_dar_cesta(partida):
		return false
	for i in CESTA:
		var maior := ""
		for coisa: String in Oficio.COLHEITAS:
			if Oficio.COLHEITAS[coisa].has("efeito") and (maior == "" or Oficio.quanto_tem(coisa, partida) > Oficio.quanto_tem(maior, partida)):
				maior = coisa
		Oficio.por(maior, -1, partida)
	partida.feito_hoje.append("deu_cesta")
	partida.sentir_compra(CESTA_DADA)
	return true
