extends RefCounted
# O que o doutor sabe fazer em casa para usar e vender: bebidas, sabão, vela, pomada.
# Os nomes estão em textos/propriedade.json. Tudo fica na despensa: os insumos e o que já está pronto.
#
# Para criar um produto: uma linha em PRODUTOS e o nome dele no arquivo de textos.

const Mercado = preload("res://regras/mercado.gd")

const INSUMOS: Array[String] = ["aguardente", "acucar", "fruta", "sebo"]

# "leva" é o que gasta (erva vem da mala), "rende" é quantos saem e "dias" é o descanso até ficar pronto.
# "preco" é o que a primeira unidade vale para quem compra. "efeito" é o que acontece com quem usa.
const PRODUTOS := {
	"refresco": {"leva": {"fruta": 2}, "rende": 2, "dias": 0, "preco": 2, "efeito": {"vida": 3, "sede": 45}},
	"alua": {"leva": {"fruta": 1, "acucar": 1}, "rende": 3, "dias": 1, "preco": 3, "efeito": {"vida": 5, "fome": 10, "sede": 40}},
	"licor": {"leva": {"aguardente": 1, "fruta": 1, "acucar": 1}, "rende": 3, "dias": 3, "preco": 5, "efeito": {"vida": 4, "embriaguez": 0.25}},
	"vinho_de_caju": {"leva": {"fruta": 3, "acucar": 1}, "rende": 3, "dias": 5, "preco": 6, "efeito": {"vida": 6, "sede": 10, "embriaguez": 0.2}},
	"raizada": {"leva": {"aguardente": 1, "ervas": 1}, "rende": 2, "dias": 2, "preco": 6, "efeito": {"vida": 8, "embriaguez": 0.35}},
	"xarope": {"leva": {"acucar": 2, "ervas": 1}, "rende": 2, "dias": 0, "preco": 5, "efeito": {"vida": 14}},
	"pomada": {"leva": {"sebo": 1, "ervas": 1}, "rende": 1, "dias": 0, "preco": 8, "efeito": {"vida": 35}},
	"sabao": {"leva": {"sebo": 2, "ervas": 1}, "rende": 4, "dias": 2, "preco": 3},
	"vela": {"leva": {"sebo": 2}, "rende": 2, "dias": 0, "preco": 2},
}
# O que sai da roça, da água e do mato, do jeito que vem. Não passa pelo tacho: come-se ou vende-se.
# De onde vem cada um está em regras/roca.gd, regras/pesca.gd, regras/caca.gd e regras/gado.gd.
const COLHEITAS := {
	"feijao": {"preco": 2, "efeito": {"vida": 2, "fome": 25}},
	"milho": {"preco": 2, "efeito": {"vida": 2, "fome": 20}},
	"mandioca": {"preco": 2, "efeito": {"vida": 2, "fome": 25}},
	"jerimum": {"preco": 2, "efeito": {"vida": 3, "fome": 20}},
	"gergelim": {"preco": 4, "efeito": {"vida": 4, "fome": 10}},
	"algodao": {"preco": 5},
	"peixe": {"preco": 3, "efeito": {"vida": 4, "fome": 30}},
	"caca": {"preco": 3, "efeito": {"vida": 4, "fome": 30}},
	"leite": {"preco": 2, "efeito": {"vida": 4, "fome": 15, "sede": 25}},
}
# O que fica dos bichos, por regras/despojos.gd. Quem compra é a feira, o engenho e o seleiro.
const DESPOJOS := {
	"escamas": {"preco": 1},
	"couro_miudo": {"preco": 1},
	"couro_de_teiu": {"preco": 2},
	"dente": {"preco": 2},
	"couro_de_cobra": {"preco": 3},
	"casco_de_tatu": {"preco": 3},
	"pele_de_raposa": {"preco": 4},
	"couro_de_caititu": {"preco": 5},
	"couro_de_veado": {"preco": 6},
	"couro_de_jacare": {"preco": 12},
	"pele_de_onca": {"preco": 15},
	"pele_de_pintada": {"preco": 30},
}
# O que se faz com eles. As colunas são as de PRODUTOS. "item" é o que fica com você para sempre, em vez de ir para
# a despensa: o nome é o de regras/comercio.gd. Couro precisa curtir na casca de angico: por isso descansa uns dias.
const OBRAS := {
	"correia": {"leva": {"couro_miudo": 2}, "rende": 1, "dias": 0, "preco": 3},
	"cola": {"leva": {"escamas": 4}, "rende": 1, "dias": 0, "preco": 5},
	"flor_de_escama": {"leva": {"escamas": 3}, "rende": 1, "dias": 0, "preco": 5},
	"bainha": {"leva": {"couro_de_teiu": 1}, "rende": 1, "dias": 1, "preco": 5},
	"cinto": {"leva": {"couro_de_cobra": 1}, "rende": 1, "dias": 1, "preco": 6},
	"cesta_de_tatu": {"leva": {"casco_de_tatu": 1}, "rende": 1, "dias": 1, "preco": 6},
	"gola": {"leva": {"pele_de_raposa": 1}, "rende": 1, "dias": 1, "preco": 8},
	"bolsa": {"leva": {"couro_de_jacare": 1, "cola": 1}, "rende": 1, "dias": 2, "preco": 24},
	"botas": {"leva": {"couro_de_caititu": 2, "cola": 1}, "rende": 1, "dias": 2, "item": "botas"},
	"alforje": {"leva": {"couro_de_veado": 1, "correia": 1}, "rende": 1, "dias": 2, "item": "alforje"},
	"sela": {"leva": {"couro_de_veado": 2, "correia": 2, "cola": 1}, "rende": 1, "dias": 3, "item": "sela"},
	"gibao_de_veado": {"leva": {"couro_de_veado": 2, "correia": 1}, "rende": 1, "dias": 3, "item": "gibao_de_veado"},
	"chapeu_de_couro": {"leva": {"couro_de_veado": 1, "couro_de_cobra": 1}, "rende": 1, "dias": 2, "item": "chapeu_de_couro"},
	"dente_no_cordao": {"leva": {"dente": 1, "correia": 1}, "rende": 1, "dias": 0, "item": "dente_no_cordao"},
}
const QUEDA := 0.85  # cada unidade vendida no mesmo dia baixa o preço da próxima
const COM_CARROCA := 1.25  # quem chega de carroça vende para a rua inteira
const SABAO_DADO := {"honra": 3, "fama": 1}  # uma vez por dia


# Tudo o que se usa ou se vende: o que sai do tacho, o que vem da roça e o que vem dos bichos.
static func tudo() -> Array:
	return PRODUTOS.keys() + COLHEITAS.keys() + de_bicho()


# O que o seleiro compra: as peles e o que se faz com elas. O que é "item" nunca passa pela despensa.
static func de_bicho() -> Array:
	return DESPOJOS.keys() + OBRAS.keys().filter(func(obra: String) -> bool: return not OBRAS[obra].has("item"))


static func regra(coisa: String) -> Dictionary:
	if PRODUTOS.has(coisa):
		return PRODUTOS[coisa]
	if COLHEITAS.has(coisa):
		return COLHEITAS[coisa]
	return DESPOJOS[coisa] if DESPOJOS.has(coisa) else OBRAS[coisa]


# Ainda vira alguma coisa na bancada?
static func serve_de_insumo(coisa: String) -> bool:
	return OBRAS.values().any(func(obra: Dictionary) -> bool: return obra.leva.has(coisa))


static func quanto_tem(coisa: String, partida: Object) -> int:
	return partida.mala.ervas if coisa == "ervas" else int(partida.despensa.get(coisa, 0))


static func por(coisa: String, quanto: int, partida: Object) -> void:
	if coisa == "ervas":
		partida.mala.ervas += quanto
	else:
		partida.despensa[coisa] = quanto_tem(coisa, partida) + quanto


# Uma sela basta. Vale também para a que ainda está curtindo.
static func ja_tem(produto: String, partida: Object) -> bool:
	return regra(produto).has("item") and (regra(produto).item in partida.itens \
		or partida.descansando.any(func(tacho: Dictionary) -> bool: return tacho.produto == produto))


static func pode_fazer(produto: String, partida: Object) -> bool:
	if ja_tem(produto, partida):
		return false
	var leva: Dictionary = regra(produto).leva
	return leva.keys().all(func(coisa: String) -> bool: return quanto_tem(coisa, partida) >= leva[coisa])


# O que descansa só aparece na despensa na manhã certa.
static func fazer(produto: String, partida: Object) -> bool:
	if not pode_fazer(produto, partida):
		return false
	var receita: Dictionary = regra(produto)
	for coisa: String in receita.leva:
		por(coisa, -receita.leva[coisa], partida)
	if receita.dias == 0:
		entregar(produto, partida)
	else:
		partida.descansando.append({"produto": produto, "dia": partida.dia + receita.dias})
	return true


# O que tem "item" vai para você, e o resto vai para a despensa.
static func entregar(produto: String, partida: Object) -> void:
	if not regra(produto).has("item"):
		por(produto, regra(produto).rende, partida)
	elif not regra(produto).item in partida.itens:  # enquanto curtia, você pode ter comprado um
		partida.itens.append(regra(produto).item)


# Devolve o que ficou pronto nesta manhã.
static func amanhecer(partida: Object) -> Array[String]:
	var prontos: Array[String] = []
	for tacho: Dictionary in partida.descansando.duplicate():
		if tacho.dia <= partida.dia:
			entregar(tacho.produto, partida)
			partida.descansando.erase(tacho)
			prontos.append(tacho.produto)
	return prontos


static func usar(produto: String, partida: Object) -> bool:
	if quanto_tem(produto, partida) <= 0 or not regra(produto).has("efeito"):
		return false
	por(produto, -1, partida)
	partida.sentir_compra(regra(produto).efeito)
	return true


# O preço de um produto com o mercado do dia, antes de qualquer desconto.
static func cheio(produto: String, partida: Object) -> int:
	return maxi(1, roundi(Mercado.na_loja(produto, regra(produto).preco, partida)))


# A primeira vale o preço cheio do mercado de hoje. A segunda, 85% dele. A terceira, 85% de 85%.
static func preco(produto: String, partida: Object) -> int:
	var ja: int = partida.feito_hoje.count("vendeu_" + produto)
	var moedas: float = Mercado.na_loja(produto, regra(produto).preco, partida) * pow(QUEDA, ja)
	if "carroca" in partida.veiculos:
		moedas *= COM_CARROCA
	return maxi(1, roundi(moedas))


static func vender(produto: String, partida: Object) -> bool:
	if quanto_tem(produto, partida) <= 0:
		return false
	partida.dinheiro += preco(produto, partida)
	por(produto, -1, partida)
	partida.feito_hoje.append("vendeu_" + produto)
	return true


static func pode_dar_sabao(partida: Object) -> bool:
	return quanto_tem("sabao", partida) > 0 and not "deu_sabao" in partida.feito_hoje


static func dar_sabao(partida: Object) -> bool:
	if not pode_dar_sabao(partida):
		return false
	por("sabao", -1, partida)
	partida.feito_hoje.append("deu_sabao")
	partida.sentir_compra(SABAO_DADO)
	return true
