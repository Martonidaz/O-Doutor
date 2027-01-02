extends RefCounted
# Vender o que é seu e trocar uma coisa por outra. Na troca a sua coisa vale mais do que na venda:
# o lojista paga com mercadoria, que para ele custou menos. Na troca vale o preço cheio, sem pechincha.
# Os dois lados seguem o mercado do dia: se só um seguisse, daria para comprar na baixa e revender na hora com lucro.

const Comercio = preload("res://regras/comercio.gd")
const Casa = preload("res://regras/casa.gd")
const Veiculos = preload("res://regras/veiculos.gd")
const Oficio = preload("res://regras/oficio.gd")
const GuardaRoupa = preload("res://regras/guarda_roupa.gd")
const NA_VENDA := 0.5
const NA_TROCA := 0.7
const DA_MALA := {"ervas": 4, "doses": 5}  # quanto cada unidade custaria numa loja. Tônico ninguém aceita: lojista conhece lojista
const POSSE := "res://regras/posse.gd"  # os animais do doutor. Enquanto o arquivo não existe, não há o que vender

static var posse: Variant = null


static func animais() -> Variant:
	if posse == null and ResourceLoader.exists(POSSE):
		posse = load(POSSE)
	return posse


# Livro que já ensinou não volta para a loja: senão, comprar e vender o mesmo livro ensinaria sem parar.
static func se_vende(item: String) -> bool:
	return Comercio.ITENS.has(item) and Comercio.ITENS[item].vez == "uma" and not Comercio.ITENS[item].has("efeito")


# Tudo o que é seu e tem preço. Cada linha é {"tipo", "id", "preco"}, e animal traz também o nome.
static func bens(partida: Object) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for item: String in partida.itens:
		if se_vende(item):
			lista.append({"tipo": "item", "id": item, "preco": Comercio.cheio(item, partida)})
	for movel: String in Casa.MOVEIS:
		if Casa.tem(movel, partida):
			lista.append({"tipo": "movel", "id": movel, "preco": Casa.MOVEIS[movel].preco})
	for veiculo: String in partida.veiculos:
		lista.append({"tipo": "veiculo", "id": veiculo, "preco": Veiculos.LISTA[veiculo].preco})
	if animais():
		for animal: Dictionary in animais().meus(partida):
			lista.append({"tipo": "animal", "id": animal.id, "preco": animal.preco, "nome": animal.nome})
	return lista


# O que esta loja aceita: miudeza e item em qualquer uma, móvel com o marceneiro e animal com o seleiro.
static func aceitos(loja: String, partida: Object) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for coisa: String in DA_MALA:
		if partida.mala[coisa] > 0:
			lista.append({"tipo": "mala", "id": coisa, "preco": DA_MALA[coisa]})
	for produto: String in Oficio.tudo():
		if Oficio.quanto_tem(produto, partida) > 0:
			lista.append({"tipo": "produto", "id": produto, "preco": Oficio.cheio(produto, partida)})
	for bem: Dictionary in bens(partida):
		if bem.tipo == "item" or bem.tipo == "movel" and loja == "marcenaria" or bem.tipo in ["animal", "veiculo"] and loja == "selaria":
			lista.append(bem)
	return lista


static func na_venda(bem: Dictionary) -> int:
	return maxi(1, floori(bem.preco * NA_VENDA))


static func na_troca(bem: Dictionary) -> int:
	return maxi(1, floori(bem.preco * NA_TROCA))


static func tirar(bem: Dictionary, partida: Object) -> void:
	match bem.tipo:
		"mala":
			partida.mala[bem.id] -= 1
		"produto":
			Oficio.por(bem.id, -1, partida)
		"veiculo":
			partida.veiculos.erase(bem.id)
		"movel":
			Casa.perder(bem.id, partida)
		"animal":
			animais().vender(bem.id, partida)
		"item":
			partida.itens.erase(bem.id)
			# Quem vendeu a cartola não sai da loja com ela na cabeça.
			for lugar: String in GuardaRoupa.NO_COMECO:
				if not partida.aparencia[lugar] in GuardaRoupa.no_bau(lugar, partida):
					partida.aparencia[lugar] = GuardaRoupa.NO_COMECO[lugar]


static func vender(bem: Dictionary, partida: Object) -> void:
	tirar(bem, partida)
	partida.dinheiro += na_venda(bem)


static func soma(oferta: Array) -> int:
	return oferta.reduce(func(total: int, bem: Dictionary) -> int: return total + na_troca(bem), 0)


# O que falta em moedas para fechar a troca. O que sobra não volta: por isso vale escolher bem o que oferecer.
static func falta(item: String, oferta: Array, partida: Object) -> int:
	return maxi(0, Comercio.cheio(item, partida) - soma(oferta))


static func trocar(item: String, oferta: Array, partida: Object) -> bool:
	if oferta.is_empty() or Comercio.situacao(item, partida) != "" or partida.dinheiro < falta(item, oferta, partida):
		return false
	partida.dinheiro -= falta(item, oferta, partida)
	for bem: Dictionary in oferta:
		tirar(bem, partida)
	Comercio.entregar(item, partida)
	return true
