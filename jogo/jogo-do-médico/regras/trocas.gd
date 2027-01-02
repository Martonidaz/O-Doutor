extends RefCounted
# O que um doutor pode passar para a mão do outro: dinheiro, o que está na mala, chumbo, o que há na despensa e os itens.
# Um bem é {"tipo", "id", "n"}: {"tipo": "mala", "id": "ervas", "n": 3}. Vazio quer dizer "nada em troca".
# O que chega de fora passa por serve() antes de qualquer conta.

const Oficio = preload("res://regras/oficio.gd")
const Escambo = preload("res://regras/escambo.gd")
const TIPOS: Array[String] = ["dinheiro", "mala", "chumbo", "produto", "item"]
const MAIOR := 100000


static func serve(bem: Variant) -> bool:
	return bem is Dictionary and bem.size() == 3 and bem.get("tipo") is String and bem.tipo in TIPOS \
		and bem.get("id") is String and bem.id.length() <= 40 and bem.get("n") is int and bem.n > 0 and bem.n <= MAIOR \
		and (bem.tipo != "item" or bem.n == 1) and (bem.tipo != "produto" or bem.id in Oficio.tudo())


# Tudo o que este doutor tem para dar, cada linha com a quantidade inteira.
static func bens(partida: Object) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	if partida.dinheiro > 0:
		lista.append({"tipo": "dinheiro", "id": "", "n": partida.dinheiro})
	for coisa: String in partida.mala:
		if quanto({"tipo": "mala", "id": coisa}, partida) > 0:
			lista.append({"tipo": "mala", "id": coisa, "n": partida.mala[coisa]})
	if partida.chumbo > 0:
		lista.append({"tipo": "chumbo", "id": "", "n": partida.chumbo})
	for produto: String in Oficio.tudo():
		if Oficio.quanto_tem(produto, partida) > 0:
			lista.append({"tipo": "produto", "id": produto, "n": Oficio.quanto_tem(produto, partida)})
	for item: String in partida.itens:
		lista.append({"tipo": "item", "id": item, "n": 1})
	return lista


static func quanto(bem: Dictionary, partida: Object) -> int:
	match bem.tipo:
		"dinheiro":
			return partida.dinheiro
		"mala":
			return partida.mala[bem.id] if partida.mala.get(bem.id) is int else 0
		"chumbo":
			return partida.chumbo
		"produto":
			return Oficio.quanto_tem(bem.id, partida)
		"item":
			return int(bem.id in partida.itens)
	return 0


static func tem(bem: Dictionary, partida: Object) -> bool:
	return bem.is_empty() or quanto(bem, partida) >= bem.n


# Item é um de cada: quem já tem uma sela não recebe outra. O resto sempre cabe.
static func cabe(bem: Dictionary, partida: Object) -> bool:
	return bem.is_empty() or bem.tipo != "item" and (bem.tipo != "mala" or partida.mala.has(bem.id)) or bem.tipo == "item" and not bem.id in partida.itens


static func tirar(bem: Dictionary, partida: Object) -> void:
	if bem.is_empty():
		return
	match bem.tipo:
		"dinheiro":
			partida.dinheiro -= bem.n
		"mala":
			partida.mala[bem.id] -= bem.n
		"chumbo":
			partida.chumbo -= bem.n
		"produto":
			Oficio.por(bem.id, -bem.n, partida)
		"item":
			Escambo.tirar(bem, partida)  # tira também do corpo
			if partida.arma == bem.id:
				partida.arma = ""


static func por(bem: Dictionary, partida: Object) -> void:
	if bem.is_empty():
		return
	match bem.tipo:
		"dinheiro":
			partida.dinheiro += bem.n
			partida.fisco.renda -= bem.n  # presente de amigo não é renda: o fiscal não cobra
		"mala":
			partida.mala[bem.id] += bem.n
		"chumbo":
			partida.chumbo += bem.n
		"produto":
			Oficio.por(bem.id, bem.n, partida)
		"item":
			if not bem.id in partida.itens:
				partida.itens.append(bem.id)


# As quantidades que o painel oferece: 1, 5, 10, 50, a metade e tudo, sem repetir.
static func quantias(quanto_ha: int) -> Array[int]:
	var lista: Array[int] = []
	for n: int in [1, 5, 10, 50, floori(quanto_ha / 2.0), quanto_ha]:
		if n > 0 and n <= quanto_ha and not n in lista:
			lista.append(n)
	lista.sort()
	return lista
