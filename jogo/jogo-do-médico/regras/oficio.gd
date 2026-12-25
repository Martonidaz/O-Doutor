extends RefCounted
# O que o doutor sabe fazer em casa para usar e vender: bebidas, sabão, vela, pomada.
# Os nomes estão em textos/propriedade.json. Tudo fica na despensa: os insumos e o que já está pronto.
#
# Para criar um produto: uma linha em PRODUTOS e o nome dele no arquivo de textos.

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
const QUEDA := 0.85  # cada unidade vendida no mesmo dia baixa o preço da próxima
const COM_CARROCA := 1.25  # quem chega de carroça vende para a rua inteira
const SABAO_DADO := {"honra": 3, "fama": 1}  # uma vez por dia


# Tudo o que se usa ou se vende: primeiro o que sai do tacho, depois o que vem da roça.
static func tudo() -> Array:
	return PRODUTOS.keys() + COLHEITAS.keys()


static func regra(coisa: String) -> Dictionary:
	return PRODUTOS[coisa] if PRODUTOS.has(coisa) else COLHEITAS[coisa]


static func quanto_tem(coisa: String, partida: Object) -> int:
	return partida.mala.ervas if coisa == "ervas" else int(partida.despensa.get(coisa, 0))


static func por(coisa: String, quanto: int, partida: Object) -> void:
	if coisa == "ervas":
		partida.mala.ervas += quanto
	else:
		partida.despensa[coisa] = quanto_tem(coisa, partida) + quanto


static func pode_fazer(produto: String, partida: Object) -> bool:
	var leva: Dictionary = PRODUTOS[produto].leva
	return leva.keys().all(func(coisa: String) -> bool: return quanto_tem(coisa, partida) >= leva[coisa])


# O que descansa só aparece na despensa na manhã certa.
static func fazer(produto: String, partida: Object) -> bool:
	if not pode_fazer(produto, partida):
		return false
	var receita: Dictionary = PRODUTOS[produto]
	for coisa: String in receita.leva:
		por(coisa, -receita.leva[coisa], partida)
	if receita.dias == 0:
		por(produto, receita.rende, partida)
	else:
		partida.descansando.append({"produto": produto, "dia": partida.dia + receita.dias})
	return true


# Devolve o que ficou pronto nesta manhã.
static func amanhecer(partida: Object) -> Array[String]:
	var prontos: Array[String] = []
	for tacho: Dictionary in partida.descansando.duplicate():
		if tacho.dia <= partida.dia:
			por(tacho.produto, PRODUTOS[tacho.produto].rende, partida)
			partida.descansando.erase(tacho)
			prontos.append(tacho.produto)
	return prontos


static func usar(produto: String, partida: Object) -> bool:
	if quanto_tem(produto, partida) <= 0 or not regra(produto).has("efeito"):
		return false
	por(produto, -1, partida)
	partida.sentir_compra(regra(produto).efeito)
	return true


# A primeira vale o preço cheio. A segunda, 85% dele. A terceira, 85% de 85%.
static func preco(produto: String, partida: Object) -> int:
	var ja: int = partida.feito_hoje.count("vendeu_" + produto)
	var moedas: float = regra(produto).preco * pow(QUEDA, ja)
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
