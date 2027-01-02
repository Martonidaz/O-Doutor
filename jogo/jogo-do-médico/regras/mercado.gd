extends RefCounted
# O preço das coisas no mercado, dia por dia. Aqui só há contas: o que o jogador tem está em regras/bolsa.gd,
# e as notícias e os nomes, em textos/mercado.json. A explicação linha a linha é docs/passo-31-banco-bolsa-e-mercado.md.
#
# Nada disto é guardado na partida. O preço sai da semente, do dia e da data, e por isso o mesmo dia dá sempre o
# mesmo preço: fechar e abrir o jogo não muda a sorte, e quem joga na mesma vila vê o mesmo mercado.
#
#     preço = base x tendência dos anos x (1 + oscilação + notícia)

const Calendario = preload("res://regras/calendario.gd")

# "base" é o preço de um lote em 1878, em mil-réis. São números do jogo, e não cotações de época.
# "mexe" é o maior empurrão de um dia só. "juro" é o que um título paga por semestre (no jogo, 7 noites),
# e "segue" diz de que gênero ele depende: a estrada de ferro vive do açúcar que carrega.
# Os que não têm base não se negociam na praça: só mudam o preço das lojas.
const LISTA := {
	"cafe": {"tipo": "genero", "base": 60, "mexe": 0.06},
	"acucar": {"tipo": "genero", "base": 40, "mexe": 0.07},
	"algodao": {"tipo": "genero", "base": 50, "mexe": 0.08},
	"borracha": {"tipo": "genero", "base": 70, "mexe": 0.1},
	"fumo": {"tipo": "genero", "base": 30, "mexe": 0.05},
	"couro": {"tipo": "genero", "base": 40, "mexe": 0.05},
	"apolice": {"tipo": "titulo", "base": 100, "mexe": 0.008, "juro": 3.0},
	"ferrovia": {"tipo": "titulo", "base": 70, "mexe": 0.02, "juro": 2.45, "segue": ["acucar", 0.3]},
	"banco": {"tipo": "titulo", "base": 80, "mexe": 0.035, "juro": 3.2},
	"navegacao": {"tipo": "titulo", "base": 50, "mexe": 0.06, "juro": 2.5, "segue": ["algodao", 0.3]},
	"mantimentos": {"tipo": "loja", "mexe": 0.06},
	"importados": {"tipo": "loja", "mexe": 0.04},
}
# A cada manhã, o que sobrou do empurrão de ontem é 92% dele. Depois de 40 dias sobram menos de 4%, e a conta para ali.
const MEMORIA := 0.92
const JANELA := 40
const PISO := 0.4
const TETO := 2.2

# Para onde cada preço foi ao longo dos anos: [ano, quantas vezes o de 1878]. Entre dois anos, o valor é uma linha reta.
# A direção é a da história: o café caiu em 1880, o açúcar em 1881 e o algodão em 1882, a borracha subiu, e a comida
# barateou com o fim da Grande Seca. O tamanho de cada mudança é escolha do jogo.
const ANOS := {
	"cafe": [[1878.0, 1.0], [1880.0, 1.05], [1882.0, 0.75], [1885.0, 0.8], [1887.0, 1.2], [1890.0, 1.25]],
	"acucar": [[1878.0, 1.0], [1881.0, 1.0], [1884.0, 0.75], [1890.0, 0.65]],
	"algodao": [[1878.0, 1.0], [1882.0, 1.0], [1885.0, 0.8], [1890.0, 0.75]],
	"borracha": [[1878.0, 1.0], [1884.0, 1.3], [1890.0, 1.5]],
	"mantimentos": [[1878.0, 1.0], [1879.5, 1.1], [1880.5, 0.8]],
}

# As notícias que mexem no mercado, e quanto cada uma empurra no dia mais forte. Os textos estão em textos/mercado.json.
# "ate" é o último ano em que ela pode sair.
const NOTICIAS := {
	"ferrugem_na_asia": {"cafe": 0.25},
	"safra_de_cafe": {"cafe": -0.2},
	"beterraba": {"acucar": -0.22, "ferrovia": -0.05},
	"pedido_de_acucar": {"acucar": 0.22},
	"algodao_americano": {"algodao": -0.22},
	"fabricas_inglesas": {"algodao": 0.22},
	"borracha_procurada": {"borracha": 0.28},
	"fumo_molhado": {"fumo": 0.2},
	"gado_morrendo": {"couro": -0.2, "mantimentos": 0.15, "ate": 1879},
	"navio_de_farinha": {"mantimentos": -0.2},
	"atravessadores": {"mantimentos": 0.25},
	"cambio_caiu": {"cafe": 0.1, "acucar": 0.1, "algodao": 0.1, "borracha": 0.1, "fumo": 0.1, "couro": 0.1, "importados": 0.22},
	"cambio_subiu": {"cafe": -0.08, "acucar": -0.08, "algodao": -0.08, "borracha": -0.08, "fumo": -0.08, "couro": -0.08, "importados": -0.18},
	"crise_na_praca": {"banco": -0.3, "navegacao": -0.2, "ferrovia": -0.1, "apolice": -0.03},
}
const BLOCO := 12  # dias: em cada bloco sai uma notícia, ou nenhuma
const ATRASO := 6  # ela sai num dos seis primeiros dias do bloco
const CHANCE := 0.75
const SOBE_EM := 3  # dias até a notícia pesar inteira
const ACABA_EM := 13  # e dias até ninguém mais falar dela

# O que cada mercadoria de loja ou de despensa tem de cada gênero, e que parte do preço dela isso é.
# O que não está aqui tem preço fixo, como sempre teve.
const PESA := {
	"cafe": ["cafe", 1.0],
	"rapadura": ["acucar", 1.0], "acucar": ["acucar", 1.0], "aguardente": ["acucar", 0.8], "licor": ["acucar", 0.5], "alua": ["acucar", 0.5],
	"rede": ["algodao", 0.6], "camisa_xadrez": ["algodao", 0.6], "lenco_de_chita": ["algodao", 0.6], "agasalhos": ["algodao", 0.6], "algodao": ["algodao", 1.0],
	"botas": ["couro", 0.6], "sela": ["couro", 0.6], "alforje": ["couro", 0.6], "gibao_de_veado": ["couro", 0.6], "chapeu_de_couro": ["couro", 0.6],
	"couro_de_caititu": ["couro", 1.0], "couro_de_veado": ["couro", 1.0], "couro_de_jacare": ["couro", 1.0], "couro_de_cobra": ["couro", 1.0],
	"cuscuz": ["mantimentos", 1.0], "carne_de_sol": ["mantimentos", 1.0], "queijo": ["mantimentos", 1.0], "peixe": ["mantimentos", 1.0],
	"feijao": ["mantimentos", 1.0], "milho": ["mantimentos", 1.0], "mandioca": ["mantimentos", 1.0], "jerimum": ["mantimentos", 1.0],
	"gergelim": ["mantimentos", 1.0], "caca": ["mantimentos", 1.0], "leite": ["mantimentos", 1.0],
	"termometro": ["importados", 1.0], "microscopio": ["importados", 1.0], "lampiao_de_exame": ["importados", 1.0], "lupa": ["importados", 1.0],
	"relogio": ["importados", 1.0], "monoculo": ["importados", 1.0], "fraque": ["importados", 0.6], "cartola": ["importados", 0.6], "gravata": ["importados", 0.6],
}
const CARO := 1.1  # daqui para cima a loja comenta, e de 0,9 para baixo também
const BARATO := 0.9


# --- A conta do preço --------------------------------------------------------

# Um número de -1 a 1 que depende só da semente da partida, do dia e do "sal", que separa um sorteio do outro.
static func sorte(partida: Object, dia: int, sal: int) -> float:
	var dado := RandomNumberGenerator.new()
	dado.seed = hash([partida.semente, dia, sal])
	return dado.randf() * 2.0 - 1.0


# A soma dos empurrões dos últimos dias, cada um mais fraco quanto mais velho.
static func oscilacao(qual: String, partida: Object, dia: int) -> float:
	var sal := 100 + LISTA.keys().find(qual)
	var soma := 0.0
	var peso := 1.0
	for ha in JANELA:
		soma += peso * sorte(partida, dia - ha, sal)
		peso *= MEMORIA
	return soma * LISTA[qual].mexe


# O ano com vírgula: 1878,5 é o meio de 1878. Sem data na partida, vale 1878.
static func ano_de(data: int) -> float:
	return 1878.0 if data == Calendario.SEM_DATA else 1970.0 + data / 365.25


static func tendencia(qual: String, ano: float) -> float:
	if not ANOS.has(qual):
		return 1.0
	var pontos: Array = ANOS[qual]
	if ano <= pontos[0][0]:
		return pontos[0][1]
	for i in range(1, pontos.size()):
		if ano <= pontos[i][0]:
			var parte: float = (ano - pontos[i - 1][0]) / (pontos[i][0] - pontos[i - 1][0])
			return lerpf(pontos[i - 1][1], pontos[i][1], parte)
	return pontos[pontos.size() - 1][1]


# Quantas vezes o preço de 1878 a coisa vale neste dia.
static func fator(qual: String, partida: Object, dia: int) -> float:
	var data: int = partida.data
	if data != Calendario.SEM_DATA:
		data += dia - int(partida.dia)
	var mudou := oscilacao(qual, partida, dia) + abalo(qual, partida, dia)
	if LISTA[qual].has("segue"):
		var outro: String = LISTA[qual].segue[0]
		mudou += LISTA[qual].segue[1] * (oscilacao(outro, partida, dia) + abalo(outro, partida, dia))
	return clampf(tendencia(qual, ano_de(data)) * (1.0 + mudou), PISO, TETO)


static func preco(qual: String, partida: Object, dia: int) -> int:
	return roundi(LISTA[qual].base * fator(qual, partida, dia))


# A média dos últimos trinta dias: serve para saber se hoje está caro ou barato.
static func media(qual: String, partida: Object) -> int:
	var soma := 0
	for ha in 30:
		soma += preco(qual, partida, partida.dia - ha)
	return roundi(soma / 30.0)


# --- As notícias -------------------------------------------------------------

# A notícia de um bloco de dias: {"id", "dia"}, ou vazio se nada aconteceu.
static func noticia_do_bloco(bloco: int, partida: Object) -> Dictionary:
	if (sorte(partida, bloco, 1) + 1.0) / 2.0 >= CHANCE:
		return {}
	var ids: Array = NOTICIAS.keys()
	var id: String = ids[mini(floori((sorte(partida, bloco, 2) + 1.0) / 2.0 * ids.size()), ids.size() - 1)]
	if NOTICIAS[id].has("ate") and partida.ano > NOTICIAS[id].ate:
		return {}
	return {"id": id, "dia": bloco * BLOCO + floori((sorte(partida, bloco, 3) + 1.0) / 2.0 * ATRASO)}


# Uma notícia sai num bloco e ainda pesa no seguinte: por isso se olham dois. A mais nova vem primeiro.
static func noticias(partida: Object, dia: int) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var bloco := floori(dia / float(BLOCO))
	for qual: int in [bloco, bloco - 1]:
		var uma := noticia_do_bloco(qual, partida)
		if not uma.is_empty() and forca(dia - int(uma.dia)) > 0.0:
			lista.append(uma)
	return lista


# De 0 a 1. Sobe em três dias e desce em dez: quem lê a notícia no primeiro dia ainda compra antes dos outros.
static func forca(ha: int) -> float:
	if ha < 0 or ha >= ACABA_EM:
		return 0.0
	if ha < SOBE_EM:
		return (ha + 1.0) / SOBE_EM
	return 1.0 - (ha - SOBE_EM + 1.0) / (ACABA_EM - SOBE_EM + 1.0)


static func abalo(qual: String, partida: Object, dia: int) -> float:
	var soma := 0.0
	for uma: Dictionary in noticias(partida, dia):
		if NOTICIAS[uma.id].has(qual):
			soma += NOTICIAS[uma.id][qual] * forca(dia - int(uma.dia))
	return soma


# A notícia que sai hoje, ou "". Serve para a manhã, para o jornal e para o telégrafo.
static func noticia(partida: Object) -> String:
	for uma: Dictionary in noticias(partida, partida.dia):
		if uma.dia == partida.dia:
			return uma.id
	return ""


# --- As lojas ----------------------------------------------------------------

# O preço de uma mercadoria com o mercado de hoje. Se só 60% dela é algodão, só 60% da alta do algodão aparece.
static func na_loja(coisa: String, moedas: float, partida: Object) -> float:
	if not PESA.has(coisa):
		return moedas
	return moedas * (1.0 + PESA[coisa][1] * (fator(PESA[coisa][0], partida, partida.dia) - 1.0))


# Os gêneros destas mercadorias que hoje estão longe do preço de costume: {"acucar": "caro"}.
static func comentario(coisas: Array, partida: Object) -> Dictionary:
	var falados := {}
	for coisa: String in coisas:
		if not PESA.has(coisa) or falados.has(PESA[coisa][0]):
			continue
		var hoje := fator(PESA[coisa][0], partida, partida.dia)
		if hoje >= CARO:
			falados[PESA[coisa][0]] = "caro"
		elif hoje <= BARATO:
			falados[PESA[coisa][0]] = "barato"
	return falados
