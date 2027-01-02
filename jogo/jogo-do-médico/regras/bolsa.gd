extends RefCounted
# O dinheiro que trabalha longe do bolso: a caderneta da Caixa Econômica, a conta com o comissário e os lotes e
# títulos da praça. Os preços vêm de regras/mercado.gd. O que o jogador tem fica em Partida.cofre, e é só dele.
#
# As regras da Caixa são as do decreto 5.594, de 1874: até 50 mil-réis por semana, juro de 6% ao ano somado a cada
# semestre, só até 4 contos, e aviso antes de retirar mais de 100. No jogo, um semestre passa em 7 noites.

const Mercado = preload("res://regras/mercado.gd")

const SEMESTRE := 7  # noites
const POR_SEMANA := 50
const JURO_DA_CAIXA := 0.03  # metade de 6% ao ano
const RENDE_ATE := 4000
const SEM_AVISO := 100  # mais do que isto, só na manhã seguinte
const JURO_DA_CONTA := 0.04  # o comissário paga mais, porque nada garante que ele pague
const CORRIDA := 2  # dias entre a notícia da crise e a manhã em que a casa pode fechar as portas
const CHANCE_DE_QUEBRAR := 1.0 / 3.0
const SOBRA := 0.5  # do que estava na conta
const COMISSAO := {"comissaria": 0.03, "praca": 0.01}  # quem vai até a capital paga menos gente no caminho
const LIMITE := 20  # de cada coisa


static func novo() -> Dictionary:
	return {
		"caixa": 0, "conta": 0,
		"depositou": 0,  # na Caixa, nesta semana
		"aviso": 0,  # o que já foi pedido e chega amanhã
		"tem": {}, "custo": {},  # quantos lotes ou títulos de cada um, e quanto se pagou por eles
		"rende": {"caixa": 0.0, "conta": 0.0, "titulos": 0.0},  # o juro que já correu e ainda não foi pago
		"noites": 0,
		"recados": [],
	}


# O que volta para a mão já era do doutor: não é renda, e não paga imposto. Só o ganho paga.
static func devolver(partida: Object, era_dele: int, total: int) -> void:
	partida.dinheiro += total
	partida.fisco.renda -= mini(era_dele, total)


# --- A Caixa Econômica -------------------------------------------------------

static func cabe_na_caixa(partida: Object) -> int:
	return mini(partida.dinheiro, POR_SEMANA - int(partida.cofre.depositou))


static func depositar(quanto: int, partida: Object) -> bool:
	if quanto <= 0 or quanto > cabe_na_caixa(partida):
		return false
	partida.dinheiro -= quanto
	partida.cofre.caixa += quanto
	partida.cofre.depositou += quanto
	return true


# Devolve "agora", "amanha" ou "" se não dá. Acima do limite, o dinheiro já sai da caderneta e chega de manhã.
static func retirar(quanto: int, partida: Object) -> String:
	if quanto <= 0 or quanto > partida.cofre.caixa:
		return ""
	partida.cofre.caixa -= quanto
	if quanto > SEM_AVISO:
		partida.cofre.aviso += quanto
		return "amanha"
	devolver(partida, quanto, quanto)
	return "agora"


# --- A conta com o comissário ------------------------------------------------

static func confiar(quanto: int, partida: Object) -> bool:
	if quanto <= 0 or quanto > partida.dinheiro:
		return false
	partida.dinheiro -= quanto
	partida.cofre.conta += quanto
	return true


static func cobrar(quanto: int, partida: Object) -> bool:
	if quanto <= 0 or quanto > partida.cofre.conta:
		return false
	partida.cofre.conta -= quanto
	devolver(partida, quanto, quanto)
	return true


# --- A praça -----------------------------------------------------------------

static func quantos(qual: String, partida: Object) -> int:
	return int(partida.cofre.tem.get(qual, 0))


# Quem compra paga a comissão por cima, e quem vende a deixa no balcão. O arredondamento é sempre da casa.
static func para_comprar(qual: String, n: int, casa: String, partida: Object) -> int:
	return ceili(Mercado.preco(qual, partida, partida.dia) * n * (1.0 + COMISSAO[casa]) - 0.0001)


static func para_vender(qual: String, n: int, casa: String, partida: Object) -> int:
	return floori(Mercado.preco(qual, partida, partida.dia) * n * (1.0 - COMISSAO[casa]) + 0.0001)


static func pode_comprar(qual: String, n: int, casa: String, partida: Object) -> bool:
	return n > 0 and quantos(qual, partida) + n <= LIMITE and partida.dinheiro >= para_comprar(qual, n, casa, partida)


static func comprar(qual: String, n: int, casa: String, partida: Object) -> bool:
	if not pode_comprar(qual, n, casa, partida):
		return false
	var custo := para_comprar(qual, n, casa, partida)
	partida.dinheiro -= custo
	partida.cofre.tem[qual] = quantos(qual, partida) + n
	partida.cofre.custo[qual] = int(partida.cofre.custo.get(qual, 0)) + custo
	return true


# Quanto custaram, em média, estes "n". É o que se desconta do ganho.
static func custo_de(qual: String, n: int, partida: Object) -> int:
	var tem := quantos(qual, partida)
	return 0 if tem == 0 else roundi(int(partida.cofre.custo[qual]) * n / float(tem))


static func vender(qual: String, n: int, casa: String, partida: Object) -> bool:
	if n <= 0 or quantos(qual, partida) < n:
		return false
	var custo := custo_de(qual, n, partida)
	devolver(partida, custo, para_vender(qual, n, casa, partida))
	partida.cofre.tem[qual] -= n
	partida.cofre.custo[qual] -= custo
	if partida.cofre.tem[qual] == 0:
		partida.cofre.tem.erase(qual)
		partida.cofre.custo.erase(qual)
	return true


# Tudo o que está fora do bolso, pelo preço de hoje.
static func guardado(partida: Object) -> int:
	var soma: int = partida.cofre.caixa + partida.cofre.conta + partida.cofre.aviso
	for qual: String in partida.cofre.tem:
		soma += quantos(qual, partida) * Mercado.preco(qual, partida, partida.dia)
	return soma


# --- A noite -----------------------------------------------------------------

# Roda quando o dia já virou, antes dos impostos. Os recados são chaves de textos/mercado.json.
static func amanhecer(partida: Object) -> void:
	var cofre: Dictionary = partida.cofre
	cofre.recados = []
	cofre.noites += 1
	if cofre.aviso > 0:
		var chegou: int = cofre.aviso
		cofre.aviso = 0
		devolver(partida, chegou, chegou)
		recado("aviso", chegou, partida)
	correr_juros(cofre)
	if cofre.noites % SEMESTRE == 0:
		cofre.depositou = 0
		pagar_juros(partida)
	if quebrou(partida):
		var havia: int = cofre.conta
		cofre.conta = floori(havia * SOBRA)
		recado("quebrou", havia - int(cofre.conta), partida)


# O juro corre todo dia, um sétimo por noite. Assim não adianta pôr o dinheiro na véspera e tirar no dia seguinte.
static func correr_juros(cofre: Dictionary) -> void:
	cofre.rende.caixa += mini(cofre.caixa, RENDE_ATE) * JURO_DA_CAIXA / SEMESTRE
	cofre.rende.conta += cofre.conta * JURO_DA_CONTA / SEMESTRE
	for qual: String in cofre.tem:
		if Mercado.LISTA[qual].has("juro"):
			cofre.rende.titulos += int(cofre.tem[qual]) * float(Mercado.LISTA[qual].juro) / SEMESTRE


# Só se paga mil-réis inteiro. O pedaço que falta fica correndo até o outro semestre.
static func pagar_juros(partida: Object) -> void:
	var cofre: Dictionary = partida.cofre
	for onde: String in ["caixa", "conta", "titulos"]:
		var inteiro := floori(cofre.rende[onde] + 0.0001)  # sem isto, 2,9999999 viraria 2
		if inteiro <= 0:
			continue
		cofre.rende[onde] = maxf(0.0, cofre.rende[onde] - inteiro)
		if onde == "titulos":
			partida.dinheiro += inteiro
		else:
			cofre[onde] += inteiro
		recado("juro_" + onde, inteiro, partida)


# Na crise, todos correm a tirar o dinheiro da casa no mesmo dia, e ela não tem o de todos.
static func quebrou(partida: Object) -> bool:
	if partida.cofre.conta <= 0:
		return false
	for uma: Dictionary in Mercado.noticias(partida, partida.dia):
		if uma.id == "crise_na_praca" and partida.dia - int(uma.dia) == CORRIDA:
			return (Mercado.sorte(partida, partida.dia, 4) + 1.0) / 2.0 < CHANCE_DE_QUEBRAR
	return false


static func recado(chave: String, valor: int, partida: Object) -> void:
	partida.cofre.recados.append({"chave": chave, "valor": valor})
