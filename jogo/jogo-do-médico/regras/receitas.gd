extends RefCounted
# As receitas que o jogador inventa na bancada: o que cada ingrediente faz e o que sai da mistura.
# Tudo aqui é faz de conta. Não há dose, preparo nem planta tóxica com nome de uso: não serve de remédio.

const NO_CADERNO := 6  # quantas receitas cabem no caderno
const ALEM_DA_BASE := 2  # quantos ingredientes entram depois da base
const TAMANHO_DO_NOME := 28  # letras: o que cabe num rótulo e num botão
const FORCA := 3  # quantos pontos a mistura precisa juntar para valer como remédio
const PRECO_BASE := 8
const VENENO := "veneno"

# "moedas" e "ervas" são o custo. "pontos" diz para que remédio a coisa puxa. "aspecto" é o quanto ela
# faz a garrafa parecer coisa de doutor: só mexe no preço de quem vende promessa.
const INGREDIENTES := {
	"agua": {"base": true, "moedas": 0, "pontos": {"soro": 1}, "aspecto": 0},
	"cachaca": {"base": true, "moedas": 1, "pontos": {"soro": -1}, "aspecto": 1},
	"sal": {"moedas": 1, "pontos": {"soro": 1}, "aspecto": 0},
	"rapadura": {"moedas": 1, "pontos": {"soro": 1, "xarope": 1}, "aspecto": 1},
	"mel": {"moedas": 2, "pontos": {"xarope": 1}, "aspecto": 1},
	"limao": {"moedas": 1, "pontos": {"limao": 3}, "aspecto": 0},
	"quina": {"moedas": 3, "pontos": {"quinino": 3}, "aspecto": 1},
	"erva": {"moedas": 0, "ervas": 1, "pontos": {"xarope": 2}, "aspecto": 2},
	# As de baixo só aparecem para quem já achou a planta no sertão.
	"aroeira": {"moedas": 1, "planta": true, "pontos": {}, "aspecto": 2},
	"cumaru": {"moedas": 1, "planta": true, "pontos": {"xarope": 2}, "aspecto": 2},
	"mamona": {"moedas": 1, "planta": true, "veneno": true, "pontos": {}, "aspecto": 1},
	"trombeta": {"moedas": 1, "planta": true, "veneno": true, "pontos": {}, "aspecto": 1},
}


static func nova(nome: String, ingredientes: Array) -> Dictionary:
	return {"nome": nome, "ingredientes": ingredientes.duplicate(), "garrafas": 0,
		"usos": 0, "melhoras": 0, "sabida": false}


# Uma base e pelo menos mais uma coisa, sem repetir.
static func vale(ingredientes: Array) -> bool:
	var bases := ingredientes.filter(e_base).size()
	return bases == 1 and ingredientes.size() >= 2 and ingredientes.size() <= 1 + ALEM_DA_BASE


static func e_base(id: String) -> bool:
	return INGREDIENTES[id].get("base", false)


# Marca ou desmarca um ingrediente. A base nova toma o lugar da antiga; o resto só entra se couber.
static func mexer(ingredientes: Array, id: String) -> Array:
	var lista := ingredientes.duplicate()
	if id in lista:
		lista.erase(id)
	elif e_base(id):
		lista = lista.filter(func(outro: String) -> bool: return not e_base(outro))
		lista.push_front(id)
	elif lista.filter(func(outro: String) -> bool: return not e_base(outro)).size() < ALEM_DA_BASE:
		lista.append(id)
	return lista


static func custo(ingredientes: Array) -> Dictionary:
	var total := {"moedas": 0, "ervas": 0}
	for id: String in ingredientes:
		total.moedas += INGREDIENTES[id].moedas
		total.ervas += INGREDIENTES[id].get("ervas", 0)
	return total


# Soma os pontos de cada remédio. Devolve o remédio, "veneno" ou "" (não serve para nada).
static func efeito(ingredientes: Array) -> String:
	var soma := {}
	for id: String in ingredientes:
		if INGREDIENTES[id].get("veneno", false):
			return VENENO
		for remedio: String in INGREDIENTES[id].pontos:
			soma[remedio] = soma.get(remedio, 0) + INGREDIENTES[id].pontos[remedio]
	var fortes := soma.keys().filter(func(remedio: String) -> bool: return soma[remedio] >= FORCA)
	if fortes.size() == 1:
		return fortes[0]
	# Sem força, ou com duas forças que se atrapalham. Água ao menos mata a sede, e resfriado passa sozinho.
	return "repouso" if fortes.is_empty() and "agua" in ingredientes else ""


static func preco(ingredientes: Array) -> int:
	var aspecto := 0
	for id: String in ingredientes:
		aspecto += INGREDIENTES[id].aspecto
	return PRECO_BASE + 2 * aspecto


# Tira espaços das pontas e corta o que não cabe. Nome igual ao de outra receita ganha um número.
static func acertar_nome(nome: String, usados: Array) -> String:
	var limpo := nome.replace("\n", " ").strip_edges().left(TAMANHO_DO_NOME).strip_edges()
	if limpo == "" or not limpo in usados:
		return limpo
	var n := 2
	while "%s nº %d" % [limpo, n] in usados:
		n += 1
	return "%s nº %d" % [limpo, n]
