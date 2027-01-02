extends RefCounted
# As lojas do sertão: onde fica cada uma, o que ela vende, por quanto e o que a coisa faz.
# Os nomes e as falas estão em textos/comercio.json. Quem constrói é vila/comercio.gd.
#
# Para criar uma loja: uma linha em LOJAS e as frases dela no arquivo de textos.
# Para criar uma mercadoria: uma linha em ITENS, o nome no arquivo de textos e o id na lista da loja.

const Cidades = preload("res://regras/cidades.gd")
const Mercado = preload("res://regras/mercado.gd")

# "onde" é o lugar no mapa e "giro" é para onde a porta olha, em quartos de volta:
# 0 para o sul, 1 para o leste, 2 para o norte e -1 para o oeste.
# Uma loja só abre se a cidade dela já existe em regras/cidades.gd.
const LOJAS := {
	"bodega": {"cidade": 0, "onde": Vector3(8.4, 0, 18.6), "giro": -1.0, "cor": "d9a58a", "fixo": {"usa_saia": true, "idade": "velho"},
		"itens": ["cuscuz", "carne_de_sol", "rapadura", "cafe", "cajuina", "rede"]},
	"ferraria": {"cidade": 0, "onde": Vector3(20, 0, -33), "giro": 0.0, "cor": "8a7a6a", "fixo": {"usa_saia": false, "idade": "adulto", "cor_roupa": "5a4a38"},
		"itens": ["almofariz", "balanca", "enxada", "martelo_de_reflexo", "pincas"], "armas": true},
	"feira": {"cidade": 0, "onde": Vector3(46, 0, 17.5), "giro": 0.0, "barraca": true, "fixo": {"usa_saia": true, "idade": "adulto"},
		"itens": ["caju", "melancia", "queijo", "mel", "ervas", "flor", "lenco_de_chita"], "compra_produtos": true},
	"selaria": {"cidade": 0, "onde": Vector3(45, 0, 5), "giro": -1.0, "cor": "c9a070", "fixo": {"usa_saia": false, "idade": "velho", "cor_roupa": "7a5230"},
		"itens": ["botas", "sela", "alforje", "poncho", "gibao_de_veado", "chapeu_de_couro"], "compra_couro": true, "animais": true, "veiculos": true},
	"botica": {"cidade": 1, "onde": Vector3(8.4, 0, 155), "giro": -1.0, "cor": "a9c2c4", "fixo": {"usa_saia": false, "idade": "velho", "cor_roupa": "e8e2d4"},
		"itens": ["dose", "unguento", "caderneta", "lupa", "pincas", "guia_de_plantas", "manual_de_quimica"], "compra_ervas": true},
	"armarinho": {"cidade": 1, "onde": Vector3(-8.4, 0, 155), "giro": 1.0, "cor": "c98aa0", "fixo": {"usa_saia": true, "idade": "adulto"},
		"itens": ["camisa_xadrez", "colete", "gravata", "panama", "boina", "agasalhos"]},
	"ourives": {"cidade": 2, "onde": Vector3(8.4, 0, 290), "giro": -1.0, "cor": "e3c069", "fixo": {"usa_saia": false, "idade": "adulto", "cor_roupa": "3a2f4a"},
		"itens": ["relogio", "monoculo", "lupa", "microscopio", "lampiao_de_exame", "alianca", "baralho_marcado", "dente_no_cordao"]},
	"livraria": {"cidade": 2, "onde": Vector3(-8.4, 0, 290), "giro": 1.0, "cor": "7f9a7a", "fixo": {"usa_saia": true, "idade": "velho"},
		"itens": ["livro_de_retorica", "livro_de_xadrez", "cartilhas"]},
	"armazem": {"cidade": 3, "onde": Vector3(22, 0, 400), "giro": -1.0, "cor": "9ab0a0", "fixo": {"usa_saia": false, "idade": "adulto"},
		"itens": ["peixe", "carne_de_sol", "cajuina", "unguento", "botas", "rede"]},
	"modista": {"cidade": 4, "onde": Vector3(28, 0, 507), "giro": -1.0, "cor": "d8b0c0", "fixo": {"usa_saia": true, "idade": "adulto"},
		"itens": ["fraque", "cartola", "panama", "gravata", "monoculo", "relogio", "agasalhos"]},
	"drogaria": {"cidade": 4, "onde": Vector3(28, 0, 517), "giro": -1.0, "cor": "efe6d2", "fixo": {"usa_saia": false, "idade": "velho", "cor_roupa": "e8e2d4"},
		"itens": ["termometro", "microscopio", "lampiao_de_exame", "martelo_de_reflexo", "dose", "unguento", "manual_de_quimica"]},
	"engenho": {"cidade": 0, "onde": Vector3(28, 0, 30), "giro": -1.0, "cor": "b9905a", "fixo": {"usa_saia": false, "idade": "velho", "cor_roupa": "d8cdb4"},
		"itens": ["aguardente", "acucar", "fruta", "sebo"], "compra_produtos": true},
	# Estas duas não têm balcão de mercadoria: o painel delas está em vila/propriedade.gd.
	"marcenaria": {"cidade": 0, "onde": Vector3(-9, 0, 33), "giro": 1.0, "cor": "a98a62", "painel": "marcenaria", "itens": [],
		"mostra": ["cadeira", "caixa", "banco", "cabide"], "fixo": {"usa_saia": false, "idade": "adulto", "cor_roupa": "6a7a4a"}},
	"coletoria": {"cidade": 0, "onde": Vector3(-9, 0, 38.6), "giro": 1.0, "cor": "d8d4c4", "painel": "coletoria", "itens": [],
		"mostra": ["papelada", "livro_caixa", "papelada", "carimbo"], "fixo": {"usa_saia": false, "idade": "velho", "cor_roupa": "2c2f3a"}},
	# Estas duas também têm painel próprio, em vila/bolsa.gd: a casa comissária e a praça do comércio da capital.
	"comissaria": {"cidade": 0, "onde": Vector3(9, 0, 38.6), "giro": -1.0, "cor": "b8a07a", "painel": "bolsa", "itens": [],
		"mostra": ["saca", "livro_caixa", "saca", "papelada"], "fixo": {"usa_saia": false, "idade": "velho", "cor_roupa": "4a3a2a"}},
	"praca": {"cidade": 4, "onde": Vector3(28, 0, 527), "giro": -1.0, "cor": "c4ccd0", "painel": "bolsa", "itens": [],
		"mostra": ["papelada", "saca", "livro_caixa", "carimbo"], "fixo": {"usa_saia": false, "idade": "adulto", "cor_roupa": "1f2430"}},
	# A barraca de comidas da festa junina: quem a constrói é vila/festa.gd, e só nas noites de festa.
	"festa": {"cidade": 0, "da_festa": true, "fixo": {"usa_saia": true, "idade": "velho"},
		"itens": ["milho_assado", "canjica", "pamonha", "pe_de_moleque", "bolo_de_milho", "quentao"]},
}

# "vez": "uma" fica com você para sempre; "dia" é uma por dia; "sempre" não tem limite.
# "efeito" acontece na hora da compra. O que uma coisa guardada faz está escrito ao lado dela.
const ITENS := {
	# Comida e bebida. "fome" e "sede" são quantos pontos aliviam.
	"cuscuz": {"preco": 3, "vez": "sempre", "efeito": {"vida": 12, "fome": 45}},
	"carne_de_sol": {"preco": 5, "vez": "sempre", "efeito": {"vida": 20, "fome": 70, "sede": -10}},
	"rapadura": {"preco": 2, "vez": "sempre", "efeito": {"vida": 8, "fome": 20}},
	"cafe": {"preco": 1, "vez": "sempre", "efeito": {"vida": 2, "sede": 10, "embriaguez": -0.3}},
	"cajuina": {"preco": 2, "vez": "sempre", "efeito": {"vida": 4, "sede": 50}},
	"caju": {"preco": 1, "vez": "sempre", "efeito": {"vida": 4, "fome": 8, "sede": 15}},
	"melancia": {"preco": 2, "vez": "sempre", "efeito": {"vida": 6, "fome": 10, "sede": 40}},
	"queijo": {"preco": 3, "vez": "sempre", "efeito": {"vida": 12, "fome": 35}},
	"mel": {"preco": 4, "vez": "sempre", "efeito": {"vida": 22, "fome": 10}},
	"peixe": {"preco": 4, "vez": "sempre", "efeito": {"vida": 18, "fome": 60}},
	"milho_assado": {"preco": 1, "vez": "sempre", "efeito": {"vida": 5, "fome": 20}},
	"canjica": {"preco": 2, "vez": "sempre", "efeito": {"vida": 8, "fome": 30}},
	"pamonha": {"preco": 2, "vez": "sempre", "efeito": {"vida": 8, "fome": 35}},
	"pe_de_moleque": {"preco": 1, "vez": "sempre", "efeito": {"vida": 5, "fome": 12}},
	"bolo_de_milho": {"preco": 2, "vez": "sempre", "efeito": {"vida": 8, "fome": 30}},
	"quentao": {"preco": 1, "vez": "sempre", "efeito": {"vida": 3, "sede": 10, "embriaguez": 0.2}},
	# Para o trabalho.
	"ervas": {"preco": 4, "vez": "sempre", "efeito": {"ervas": 1}},
	"dose": {"preco": 5, "vez": "sempre", "efeito": {"doses": 1}},
	"unguento": {"preco": 6, "vez": "sempre", "efeito": {"vida": 40}},
	"almofariz": {"preco": 18, "vez": "uma"},  # uma dose caseira a mais em cada preparo
	"balanca": {"preco": 22, "vez": "uma"},  # todo remédio comprado custa 1 moeda a menos, e no mínimo 1
	"caderneta": {"preco": 15, "vez": "uma"},  # uma pergunta a mais por consulta
	"termometro": {"preco": 35, "vez": "uma"},  # outra pergunta a mais
	# Para examinar melhor. O que cada um mostra na consulta está em regras/doencas.gd.
	"lupa": {"preco": 14, "vez": "uma"},
	"martelo_de_reflexo": {"preco": 12, "vez": "uma"},
	"pincas": {"preco": 10, "vez": "uma"},
	"lampiao_de_exame": {"preco": 20, "vez": "uma"},
	"microscopio": {"preco": 60, "vez": "uma"},
	# Para a despensa de casa, em regras/oficio.gd.
	"aguardente": {"preco": 3, "vez": "sempre", "efeito": {"despensa": "aguardente"}},
	"acucar": {"preco": 1, "vez": "sempre", "efeito": {"despensa": "acucar"}},
	"fruta": {"preco": 1, "vez": "sempre", "efeito": {"despensa": "fruta"}},
	"sebo": {"preco": 1, "vez": "sempre", "efeito": {"despensa": "sebo"}},
	"guia_de_plantas": {"preco": 18, "vez": "uma", "efeito": {"pratica": "plantas", "pontos": 10}},
	"manual_de_quimica": {"preco": 18, "vez": "uma", "efeito": {"pratica": "alquimia", "pontos": 10}},
	"livro_de_retorica": {"preco": 18, "vez": "uma", "efeito": {"pratica": "oratoria", "pontos": 10}},
	# Para o corpo e para a rua.
	"rede": {"preco": 16, "vez": "uma"},  # a noite devolve 25 de vida a mais
	"botas": {"preco": 24, "vez": "uma"},  # anda e corre 10% mais depressa
	"sela": {"preco": 25, "vez": "uma"},  # o efeito mora na frente da montaria
	"alforje": {"preco": 15, "vez": "uma"},
	"relogio": {"preco": 30, "vez": "uma"},  # 5 pontos a mais na chance de convencer
	"camisa_xadrez": {"preco": 8, "vez": "uma"},  # daqui até o fraque, vai para o baú de roupas
	"gravata": {"preco": 12, "vez": "uma"},
	"cartola": {"preco": 20, "vez": "uma"},
	"colete": {"preco": 10, "vez": "uma"},
	"panama": {"preco": 14, "vez": "uma"},
	"boina": {"preco": 6, "vez": "uma"},
	"flor": {"preco": 2, "vez": "uma"},
	"lenco_de_chita": {"preco": 4, "vez": "uma"},
	"poncho": {"preco": 14, "vez": "uma"},
	"monoculo": {"preco": 16, "vez": "uma"},
	"gibao_de_veado": {"preco": 26, "vez": "uma"},  # estes três também se fazem em casa, em regras/oficio.gd
	"chapeu_de_couro": {"preco": 16, "vez": "uma"},
	"dente_no_cordao": {"preco": 12, "vez": "uma"},
	"fraque": {"preco": 35, "vez": "uma"},
	# Para o jogo e para a festa.
	"livro_de_xadrez": {"preco": 8, "vez": "uma"},  # dá para pedir conselho durante a partida
	"baralho_marcado": {"preco": 10, "vez": "uma"},  # mostra as cartas do outro, e pode ser descoberto
	"alianca": {"preco": 12, "vez": "uma"},  # serve no casamento da festa
	# Para os outros.
	"enxada": {"preco": 6, "vez": "dia", "efeito": {"honra": 3, "fama": 1}},
	"agasalhos": {"preco": 8, "vez": "dia", "efeito": {"honra": 4, "fama": 1}},
	"cartilhas": {"preco": 6, "vez": "dia", "efeito": {"honra": 3, "fama": 1}},
}
const DESCONTO := 0.2  # o que se ganha pechinchando
const ERVA_VENDIDA := 2  # o que o boticário paga por uma erva sua


static func existe(loja: String) -> bool:
	return LOJAS[loja].cidade < Cidades.LISTA.size()


# A sela e o alforje chegam junto com as estradas novas: antes disso não teriam efeito nenhum.
static func a_venda(loja: String) -> Array:
	return LOJAS[loja].itens.filter(func(item: String) -> bool:
		return not item in ["sela", "alforje"] or Cidades.LISTA.size() > 3)


# "sim" ou "nao" se hoje já se pechinchou ali, ou "" se ainda não.
static func pechincha(loja: String, partida: Object) -> String:
	for como: String in ["sim", "nao"]:
		if "pechincha_%s_%s" % [como, loja] in partida.feito_hoje:
			return como
	return ""


# O preço de etiqueta com o mercado do dia, sem desconto nenhum. É também o que vale na troca.
static func cheio(item: String, partida: Object) -> int:
	return maxi(1, roundi(Mercado.na_loja(item, ITENS[item].preco, partida)))


# Primeiro o mercado do dia, depois o carisma, se o jogo já tem carisma, e depois a pechincha. Nada sai de graça.
static func preco(item: String, loja: String, partida: Object) -> int:
	return com_desconto(cheio(item, partida), loja, partida)


static func com_desconto(moedas: int, loja: String, partida: Object) -> int:
	if partida.has_method("preco_para"):
		moedas = partida.preco_para(moedas)
	if pechincha(loja, partida) == "sim":
		moedas = floori(moedas * (1.0 - DESCONTO))
	return maxi(1, moedas)


# "seu" se já foi comprado, "hoje" se só amanhã, "" se dá para levar.
static func situacao(item: String, partida: Object) -> String:
	if item in partida.itens:
		return "seu"
	return "hoje" if "comprou_" + item in partida.feito_hoje else ""


static func pode(item: String, loja: String, partida: Object) -> bool:
	return situacao(item, partida) == "" and partida.dinheiro >= preco(item, loja, partida)


static func comprar(item: String, loja: String, partida: Object) -> bool:
	if not pode(item, loja, partida):
		return false
	partida.dinheiro -= preco(item, loja, partida)
	entregar(item, partida)
	return true


# A coisa muda de mão, tenha sido paga com moeda ou com outra coisa.
static func entregar(item: String, partida: Object) -> void:
	match ITENS[item].vez:
		"uma":
			partida.itens.append(item)
		"dia":
			partida.feito_hoje.append("comprou_" + item)
	sentir(ITENS[item].get("efeito", {}), partida)


# Uma tentativa por loja, por dia. Quem convence leva tudo com 20% de desconto até amanhã.
static func pechinchar(loja: String, partida: Object) -> bool:
	var conseguiu: bool = partida.convencer()
	partida.feito_hoje.append("pechincha_%s_%s" % ["sim" if conseguiu else "nao", loja])
	return conseguiu


static func vender_erva(partida: Object) -> bool:
	if partida.mala.ervas <= 0:
		return false
	partida.mala.ervas -= 1
	partida.dinheiro += ERVA_VENDIDA
	return true


# Tudo o que uma compra, um jogo ou uma escolha da festa pode mudar.
static func sentir(efeito: Dictionary, partida: Object) -> void:
	partida.aplicar({"dinheiro": int(efeito.get("dinheiro", 0)), "honra": int(efeito.get("honra", 0)), "fama": int(efeito.get("fama", 0))})
	partida.levantar_suspeita(int(efeito.get("suspeita", 0)))
	partida.vida = clampi(partida.vida + int(efeito.get("vida", 0)), 0, 100)
	partida.embriaguez = maxf(0.0, partida.embriaguez + float(efeito.get("embriaguez", 0.0)))
	for coisa: String in ["ervas", "doses"]:
		partida.mala[coisa] += int(efeito.get(coisa, 0))
	if efeito.has("pratica") and partida.pontos.has(efeito.pratica):
		partida.praticar(efeito.pratica, int(efeito.get("pontos", partida.PONTOS_POR_USO)))
	if (efeito.has("fome") or efeito.has("sede")) and partida.has_method("alimentar"):
		partida.alimentar(int(efeito.get("fome", 0)), int(efeito.get("sede", 0)))
	if efeito.has("despensa"):
		partida.despensa[efeito.despensa] = int(partida.despensa.get(efeito.despensa, 0)) + 1
	if efeito.has("marca") and not efeito.marca in partida.marcas:
		partida.marcas.append(efeito.marca)


# O chão que as lojas e a festa ocupam: ali não nasce mato.
static func livre(ponto: Vector3) -> bool:
	for loja: Dictionary in LOJAS.values():
		if loja.has("onde") and ponto.distance_to(loja.onde) < 4.5:
			return false
	return true
