extends Node3D
# O que o doutor tem e o que ele deve: a marcenaria, a coletoria, a despensa, a troca, os animais e os veículos.
# As contas estão em regras/. Aqui ficam só os painéis. Quem desenha os móveis é vila/reforma.gd.

const Comercio = preload("res://regras/comercio.gd")
const Casa = preload("res://regras/casa.gd")
const Impostos = preload("res://regras/impostos.gd")
const Escambo = preload("res://regras/escambo.gd")
const Oficio = preload("res://regras/oficio.gd")
const Veiculos = preload("res://regras/veiculos.gd")
const Veiculo = preload("res://vila/veiculo.gd")
const Reforma = preload("res://vila/reforma.gd")
const Bolsa = preload("res://vila/bolsa.gd")
const POR_PAGINA := 7
const PARADAS: Array[Vector3] = [Vector3(3.9, 0, 39.0), Vector3(3.9, 0, 34.0), Vector3(3.9, 0, 29.0)]  # onde cada veículo amanhece: do lado de lá da rua fica a roda de capoeira

var vila: Node3D
var textos: Dictionary
var comercio: Node3D
var reforma := Reforma.new()
var bolsa := Bolsa.new()  # a Caixa Econômica, a casa comissária e a praça do comércio
var estacionados := {}  # o veículo e o nó dele na rua


func comecar(dona: Node3D) -> void:
	vila = dona
	comercio = vila.comercio
	textos = JSON.parse_string(FileAccess.get_file_as_string("res://textos/propriedade.json"))
	for lista: String in ["colheitas", "despojos", "obras"]:  # na despensa e na venda, é uma lista só
		textos.produtos.merge(textos[lista])
	add_child(reforma)
	reforma.comecar(vila)
	add_child(bolsa)
	bolsa.comecar(vila)
	for tipo: String in Partida.veiculos:
		estacionar(tipo)


func moedas(n: int) -> String:
	return comercio.em_moedas(n)


# --- As notícias da manhã ----------------------------------------------------

func noticia() -> String:
	var linhas := ""
	if Partida.prontos:
		linhas += "\n" + textos.oficio.prontos.format({"lista": lista_de(Partida.prontos.map(func(p: String) -> String: return textos.produtos[p]))})
	for recado: Dictionary in Partida.fisco.recados:
		var dados: Dictionary = recado.dados.duplicate()
		var levados: Array = dados.get("levados", [])
		dados.bens = textos.recados.bens.format({"lista": lista_de(levados.map(nome_curto))}) if levados else ""
		linhas += "\n" + textos.recados[recado.chave].format(dados)
	return linhas + bolsa.noticia()


func lista_de(nomes: Array) -> String:
	return ", ".join(nomes).to_lower()


# --- Marcenaria --------------------------------------------------------------

func mostrar(id: String, foco := 0) -> void:
	if Comercio.LOJAS[id].painel == "bolsa":
		bolsa.balcao(id, foco)
	elif id == "coletoria":
		coletoria(foco)
	else:
		marcenaria(foco)


func abrir(id: String, texto: String, opcoes: Array[Dictionary], foco := 0) -> void:
	vila.painel.mostrar(comercio.textos.lojas[id].placa, "\"%s\"\n\n%s" % [comercio.fala[id], texto], opcoes, 1, foco)


func marcenaria(foco := 0) -> void:
	var t: Dictionary = textos.marcenaria
	var opcoes: Array[Dictionary] = [
		{"texto": t.casa, "acao": moveis.bind("casa")},
		{"texto": t.consultorio, "acao": moveis.bind("consultorio")},
		{"texto": t.tintas, "acao": tintas},
		{"texto": t.arrumar, "ativa": not Partida.casa.moveis.is_empty(), "acao": arrumar},
	]
	opcoes.append_array(opcoes_da_loja("marcenaria"))
	opcoes.append_array(comercio.pechincha_e_saida("marcenaria"))
	abrir("marcenaria", t.texto.format({"conforto": Casa.conforto(Partida), "capricho": Casa.capricho(Partida), "dinheiro": Partida.dinheiro}), opcoes, foco)


func moveis(onde: String, foco := 0) -> void:
	var t: Dictionary = textos.marcenaria
	var opcoes: Array[Dictionary] = []
	for movel: String in Casa.MOVEIS:
		if Casa.MOVEIS[movel].onde != onde:
			continue
		var preco := Comercio.com_desconto(Casa.MOVEIS[movel].preco, "marcenaria", Partida)
		var tem := Casa.tem(movel, Partida)
		opcoes.append({"texto": t["movel" if onde == "casa" else "reforma"].format({"nome": textos.moveis[movel], "pontos": Casa.MOVEIS[movel].pontos,
			"preco": t.seu if tem else moedas(preco)}), "ativa": not tem and Partida.dinheiro >= preco,
			"acao": comprar_movel.bind(movel, preco, opcoes.size())})
	opcoes.append({"texto": textos.voltar, "acao": marcenaria})
	abrir("marcenaria", t.texto.format({"conforto": Casa.conforto(Partida), "capricho": Casa.capricho(Partida), "dinheiro": Partida.dinheiro}), opcoes, foco)


func comprar_movel(movel: String, preco: int, foco: int) -> void:
	if not Casa.comprar(movel, preco, Partida):
		return
	Som.tocar("moeda")
	reforma.arrumar()
	if not "movel_novo" in Partida.feito_hoje:  # ninguém quer ouvir a mesma frase seis vezes
		Partida.feito_hoje.append("movel_novo")
		comercio.dizer("marcenaria", textos.marcenaria.falas.movel)
	moveis(Casa.MOVEIS[movel].onde, foco)


func arrumar(foco := 0) -> void:
	var t: Dictionary = textos.marcenaria
	var opcoes: Array[Dictionary] = []
	for movel: String in Partida.casa.moveis:
		opcoes.append({"texto": t.arrumar_opcao.format({"nome": textos.moveis[movel], "canto": textos.cantos[Partida.casa.moveis[movel]]}),
			"acao": func(qual: int) -> void:
				Casa.mudar_de_canto(movel, Partida)
				reforma.arrumar()
				arrumar(qual)})
		opcoes[-1].acao = opcoes[-1].acao.bind(opcoes.size() - 1)
	opcoes.append({"texto": textos.voltar, "acao": marcenaria})
	abrir("marcenaria", t.arrumar_texto, opcoes, foco)


func tintas() -> void:
	var t: Dictionary = textos.marcenaria
	var opcoes: Array[Dictionary] = []
	for parte: String in Casa.PARTES:
		opcoes.append({"texto": textos.partes[parte], "ativa": Casa.pode_pintar(parte, Partida), "acao": cores.bind(parte)})
	opcoes.append({"texto": textos.voltar, "acao": marcenaria})
	abrir("marcenaria", t.tintas_texto if Casa.e_dono(Partida) else t.sem_escritura, opcoes)


func cores(parte: String, foco := 0) -> void:
	var opcoes: Array[Dictionary] = []
	for cor: String in Casa.CORES:
		var em_uso: bool = Partida.casa.cores.get(parte, "") == cor
		opcoes.append({"texto": textos.cores[cor] + ("     (%s)" % textos.marcenaria.cor_em_uso if em_uso else ""),
			"ativa": not em_uso and Partida.dinheiro >= Casa.TINTA, "acao": pintar.bind(parte, cor, opcoes.size())})
	opcoes.append({"texto": textos.voltar, "acao": tintas})
	vila.painel.mostrar(textos.partes[parte], comercio.textos.mala.format({"dinheiro": Partida.dinheiro}), opcoes, 1, foco)


func pintar(parte: String, cor: String, foco: int) -> void:
	if not Casa.pintar(parte, cor, Partida):
		return
	Som.tocar("moeda")
	reforma.arrumar()
	if not "tinta_nova" in Partida.feito_hoje:
		Partida.feito_hoje.append("tinta_nova")
		comercio.dizer("marcenaria", textos.marcenaria.falas.tinta)
	cores(parte, foco)


# --- Coletoria ---------------------------------------------------------------

func coletoria(foco := 0) -> void:
	var t: Dictionary = textos.coletoria
	var contas: Array = Partida.fisco.contas
	var opcoes: Array[Dictionary] = []
	var texto: String = t.texto_vazio.format({"dias": Impostos.dias_ate_a_conta(Partida.dia), "renda": Partida.fisco.renda, "dinheiro": Partida.dinheiro})
	if contas:
		texto = t.texto.format({"decima": t.decima if Casa.e_dono(Partida) else "", "dinheiro": Partida.dinheiro})
	for i in contas.size():
		var conta: Dictionary = contas[i]
		var custo := Impostos.hoje(conta, Partida.dia)
		var dias := Impostos.atraso(conta, Partida.dia)
		var prazo: String = t.prazo_hoje if conta.vence == Partida.dia else t.prazo.format(conta)
		if dias > 0:
			prazo = t.prazo_atraso.format({"dias": dias, "era": conta.valor})
		opcoes.append({"texto": t.conta.format({"chegou": conta.chegou, "valor": custo, "prazo": prazo}), "ativa": Partida.dinheiro >= custo,
			"acao": func() -> void:
				if Impostos.pagar(i, Partida):
					Som.tocar("moeda")
					responder("pagou" if dias == 0 else "pagou_tarde")})
	# As manobras valem para a conta mais antiga em que ainda cabem.
	for i in contas.size():
		if Impostos.pode_esconder(i, Partida):
			opcoes.append({"texto": t.esconder.format({"valor": Impostos.metade(contas[i])}), "acao": func() -> void:
				Impostos.esconder(i, Partida)
				Som.tocar("moeda")
				responder("metade")})
			break
	for i in contas.size():
		if Impostos.pode_pedir(contas[i]):
			opcoes.append({"texto": t.pedir.format({"chance": Partida.chance_de_convencer()}), "acao": func() -> void:
				responder("deu_prazo" if Impostos.pedir_prazo(i, Partida) else "negou_prazo")})
			break
	if Casa.e_dono(Partida):
		texto += "\n\n" + t.tem_escritura
	else:
		texto += "\n\n" + t.escritura_nota
		opcoes.append({"texto": t.escritura.format({"preco": Casa.ESCRITURA}), "ativa": Partida.dinheiro >= Casa.ESCRITURA, "acao": func() -> void:
			if Casa.comprar_escritura(Partida):
				Som.tocar("moeda")
				responder("escritura")})
	opcoes.append(bolsa.porta_da_caixa())
	opcoes.append_array(comercio.pechincha_e_saida("coletoria"))
	abrir("coletoria", texto, opcoes, foco)


func responder(fala: String) -> void:
	comercio.dizer("coletoria", textos.coletoria.falas[fala])
	coletoria()


# --- Vender e trocar ---------------------------------------------------------

func opcoes_da_loja(loja: String) -> Array[Dictionary]:
	var opcoes: Array[Dictionary] = []
	var dados: Dictionary = Comercio.LOJAS[loja]
	if dados.get("animais", false) and Escambo.animais():
		opcoes.append({"texto": textos.curral.animais, "acao": animais.bind(loja)})
	if dados.get("veiculos", false):
		opcoes.append({"texto": textos.curral.veiculos, "acao": veiculos.bind(loja)})
	if dados.get("compra_couro", false):
		opcoes.append({"texto": textos.oficio.vender_couro, "acao": vender_produtos.bind(loja)})
	if dados.get("compra_produtos", false):
		opcoes.append({"texto": textos.oficio.vender, "acao": vender_produtos.bind(loja)})
	if not dados.get("da_festa", false):
		opcoes.append({"texto": textos.escambo.abrir, "acao": escambo.bind(loja)})
	return opcoes


# Uma lista comprida vira páginas. "abrir_em" recebe a página e mostra o painel de novo.
func paginar(opcoes: Array[Dictionary], pagina: int, abrir_em: Callable) -> Array[Dictionary]:
	if opcoes.size() <= POR_PAGINA + 1:
		return opcoes
	var paginas := ceili(opcoes.size() / float(POR_PAGINA))
	var agora := opcoes.slice((pagina % paginas) * POR_PAGINA, (pagina % paginas + 1) * POR_PAGINA)
	agora.append({"texto": textos.mais, "acao": abrir_em.bind((pagina + 1) % paginas)})
	return agora


func nome_curto(id: String) -> String:
	if textos.moveis.has(id):
		return textos.moveis[id]
	if textos.veiculos.has(id):
		return textos.veiculos[id]
	if Escambo.animais() and Escambo.animais().LISTA.has(id):
		return Escambo.animais().LISTA[id].nome
	if comercio.textos.itens.has(id):
		return comercio.textos.itens[id].split(":")[0].split(",")[0]
	return id


func nome(bem: Dictionary) -> String:
	match bem.tipo:
		"mala":
			return textos.escambo.mala[bem.id]
		"produto":
			return textos.produtos[bem.id]
		"animal":
			return vila.montarias.titulo(bem.nome)
	return nome_curto(bem.id)


func escambo(loja: String) -> void:
	var t: Dictionary = textos.escambo
	var tem := not Escambo.aceitos(loja, Partida).is_empty()
	var opcoes: Array[Dictionary] = [
		{"texto": t.vender, "ativa": tem, "acao": vender.bind(loja, 0)},
		{"texto": t.trocar, "ativa": tem and not Comercio.a_venda(loja).is_empty(), "acao": querer.bind(loja)},
		{"texto": textos.voltar, "acao": comercio.mostrar.bind(loja)},
	]
	vila.painel.mostrar(t.titulo, t.texto if tem else t.nada, opcoes)


# Erva e produto têm quem compre com preço próprio: aqui só se vende o que é da casa ou do corpo.
func vender(loja: String, pagina: int) -> void:
	var t: Dictionary = textos.escambo
	var opcoes: Array[Dictionary] = []
	for bem: Dictionary in Escambo.aceitos(loja, Partida):
		if bem.tipo in ["mala", "produto"]:
			continue
		opcoes.append({"texto": t.vender_opcao.format({"nome": nome(bem), "valor": moedas(Escambo.na_venda(bem))}), "acao": func() -> void:
			Escambo.vender(bem, Partida)
			Som.tocar("moeda")
			mudou_de_dono()
			vender(loja, pagina)})
	var texto: String = t.vender_texto if opcoes else t.nada
	opcoes = paginar(opcoes, pagina, func(outra: int) -> void: vender(loja, outra))
	opcoes.append({"texto": textos.voltar, "acao": escambo.bind(loja)})
	vila.painel.mostrar(t.titulo, texto, opcoes)


# O que saiu da mão sai também do corpo, da casa e da rua.
func mudou_de_dono() -> void:
	vila.bau.arrumar()
	reforma.arrumar()
	for tipo: String in estacionados.keys():
		if not tipo in Partida.veiculos:
			if vila.jogador.cavalo == estacionados[tipo]:
				vila.jogador.apear()
			var levava: bool = estacionados[tipo].leva != ""
			estacionados[tipo].queue_free()
			estacionados.erase(tipo)
			if levava:  # quem ia em cima volta a esperar no lugar onde subiu
				Partida.levando.animal = ""
				vila.montarias.quem_espera()
	# O animal vendido volta para o pasto do dono na mesma hora, e não fica na fila atrás do Alazão.
	for bicho: Node3D in vila.montarias.animais:
		var lista: Dictionary = Escambo.animais().LISTA
		if lista.has(bicho.id) and lista[bicho.id].preco > 0 and bicho != vila.jogador.cavalo and not Escambo.animais().pode_usar(bicho.id, Partida):
			bicho.global_position = lista[bicho.id].pasto


func querer(loja: String) -> void:
	var t: Dictionary = textos.escambo
	var opcoes: Array[Dictionary] = []
	for item: String in Comercio.a_venda(loja):
		opcoes.append({"texto": t.querer_opcao.format({"nome": comercio.textos.itens[item], "preco": moedas(Comercio.cheio(item, Partida))}),
			"ativa": Comercio.situacao(item, Partida) == "", "acao": oferecer.bind(loja, item, [], 0)})
	opcoes.append({"texto": textos.voltar, "acao": escambo.bind(loja)})
	vila.painel.mostrar(t.trocar, t.querer_texto, opcoes)


# O balcão da troca: cada toque põe ou tira uma coisa sua, e a conta aparece em cima.
func oferecer(loja: String, item: String, oferta: Array, pagina: int, foco := 0) -> void:
	var t: Dictionary = textos.escambo
	var opcoes: Array[Dictionary] = []
	for i in oferta.size():
		opcoes.append({"texto": t.tirar.format({"nome": nome(oferta[i]), "valor": Escambo.na_troca(oferta[i])}), "acao": func() -> void:
			var menos := oferta.duplicate()
			menos.remove_at(i)
			oferecer(loja, item, menos, pagina)})
	for bem: Dictionary in Escambo.aceitos(loja, Partida):
		if bem.tipo in ["mala", "produto"]:
			var no_balcao := oferta.count(bem)
			if no_balcao >= (Partida.mala[bem.id] if bem.tipo == "mala" else Oficio.quanto_tem(bem.id, Partida)):
				continue
		elif bem in oferta:
			continue
		opcoes.append({"texto": t.por.format({"nome": nome(bem), "valor": Escambo.na_troca(bem)}), "acao": func() -> void:
			oferecer(loja, item, oferta + [bem], pagina)})
	opcoes = paginar(opcoes, pagina, func(outra: int) -> void: oferecer(loja, item, oferta, outra))
	var preco: int = Comercio.cheio(item, Partida)
	var falta := Escambo.falta(item, oferta, Partida)
	var passou := Escambo.soma(oferta) - preco
	var conta: String = t.falta.format({"n": falta}) if falta > 0 else t.certo if passou == 0 else t.sobra.format({"n": passou})
	opcoes.append({"texto": t.fechar_com.format({"n": falta}) if falta > 0 else t.fechar, "ativa": not oferta.is_empty() and Partida.dinheiro >= falta,
		"acao": func() -> void:
			if Escambo.trocar(item, oferta, Partida):
				Som.tocar("moeda")
				mudou_de_dono()
				comercio.vestir(item)
				comercio.mostrar(loja)})
	opcoes.append({"texto": textos.voltar, "acao": querer.bind(loja)})
	vila.painel.mostrar(t.trocar, t.oferta_texto.format({"nome": comercio.textos.itens[item], "preco": moedas(preco), "soma": moedas(Escambo.soma(oferta)), "falta": conta}), opcoes, 1, foco)


# --- Animais e veículos ------------------------------------------------------

func animais(loja: String) -> void:
	var opcoes := de_posse("animal", loja, animais)
	opcoes.append({"texto": textos.voltar, "acao": comercio.mostrar.bind(loja)})
	vila.painel.mostrar(textos.curral.animais, textos.curral.animais_texto.format({"dinheiro": Partida.dinheiro}), opcoes)


# O que regras/posse.gd tem à venda de uma espécie, "animal" ou "veiculo". Depois da compra, "abrir_em" mostra a lista de novo.
func de_posse(especie: String, loja: String, abrir_em: Callable) -> Array[Dictionary]:
	var opcoes: Array[Dictionary] = []
	for bem: Dictionary in Escambo.animais().a_venda(Partida):
		if bem.especie != especie:
			continue
		var preco := Comercio.com_desconto(bem.preco, loja, Partida)
		opcoes.append({"texto": comercio.textos.opcao.format({"nome": textos.curral.notas[bem.id], "preco": moedas(preco)}), "ativa": Partida.dinheiro >= preco, "acao": func() -> void:
			if Escambo.animais().comprar(bem.id, Partida):
				Partida.dinheiro -= preco
				Som.tocar("moeda")
			abrir_em.call(loja)})
	return opcoes


func veiculos(loja: String) -> void:
	var opcoes: Array[Dictionary] = []
	for tipo: String in Veiculos.LISTA:
		var preco := Comercio.com_desconto(Veiculos.LISTA[tipo].preco, loja, Partida)
		var tem: bool = tipo in Partida.veiculos
		opcoes.append({"texto": comercio.textos.opcao.format({"nome": textos.veiculos_notas[tipo], "preco": textos.curral.seu if tem else moedas(preco)}),
			"ativa": not tem and Partida.dinheiro >= preco, "acao": func() -> void:
				if Veiculos.comprar(tipo, preco, Partida):
					Som.tocar("moeda")
					estacionar(tipo)
				veiculos(loja)})
	opcoes.append_array(de_posse("veiculo", loja, veiculos))
	opcoes.append({"texto": textos.voltar, "acao": comercio.mostrar.bind(loja)})
	vila.painel.mostrar(textos.curral.veiculos, textos.curral.veiculos_texto.format({"dinheiro": Partida.dinheiro}), opcoes)


func estacionar(tipo: String) -> void:
	var novo := Veiculo.new()
	novo.tipo = tipo
	novo.position = PARADAS[Veiculos.LISTA.keys().find(tipo)]
	vila.add_child(novo)
	vila.get_node("Mapa").so_de_perto(novo)
	estacionados[tipo] = novo


func alvos() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for tipo: String in estacionados:
		lista.append({"no": estacionados[tipo], "dica": textos.subir[tipo], "acao": vila.jogador.montar.bind(estacionados[tipo])})
	return lista


# --- A despensa e o tacho ----------------------------------------------------

# Entram no painel da bancada, em vila.gd.
func opcoes_da_bancada() -> Array[Dictionary]:
	return [{"texto": textos.oficio.abrir, "acao": tacho.bind(0)},
		{"texto": textos.oficio.abrir_couro, "acao": couro.bind(0)}, {"texto": textos.oficio.usar, "acao": despensa}]


func quanto(coisa: String, n: int) -> String:
	return "%s %d" % [textos.insumos[coisa], n]


# "couro de jacaré 1, carne de caça 2"
func coisas(lista: Dictionary) -> String:
	return ", ".join(lista.keys().map(func(coisa: String) -> String: return quanto(coisa, lista[coisa])))


func tacho(foco := 0) -> void:
	oficina(Oficio.PRODUTOS, textos.oficio.titulo, textos.oficio.texto, Oficio.INSUMOS + ["ervas"], foco)


# O banco de couro: peles, escamas e dentes viram coisa de usar ou de vender.
func couro(foco := 0) -> void:
	var tem: Array = (Oficio.DESPOJOS.keys() + ["correia", "cola"]).filter(func(coisa: String) -> bool: return Oficio.quanto_tem(coisa, Partida) > 0)
	oficina(Oficio.OBRAS, textos.oficio.titulo_couro, textos.oficio.texto_couro if tem else textos.oficio.sem_couro, tem, foco)


# As receitas de uma bancada. "insumos" é o que se conta no alto do painel.
func oficina(receitas: Dictionary, titulo: String, texto: String, insumos: Array, foco: int) -> void:
	var t: Dictionary = textos.oficio
	var opcoes: Array[Dictionary] = []
	for produto: String in receitas:
		var regra: Dictionary = receitas[produto]
		var espera: String = "" if regra.dias == 0 else t.espera_um if regra.dias == 1 else t.espera.format(regra)
		if receitas == Oficio.OBRAS:  # aqui tudo rende um só: basta dizer quando
			espera = espera.trim_prefix(", ") if espera else t.na_hora
		opcoes.append({"texto": (t.opcao_couro if receitas == Oficio.OBRAS else t.opcao).format({"nome": textos.produtos[produto], "rende": regra.rende, "espera": espera,
			"leva": coisas(regra.leva)}) if not Oficio.ja_tem(produto, Partida) else t.ja_tem.format({"nome": textos.produtos[produto]}),
			"ativa": Oficio.pode_fazer(produto, Partida), "acao": fazer.bind(produto, opcoes.size())})
	opcoes.append({"texto": textos.voltar, "acao": vila.abrir_bancada})
	var tachos := Partida.descansando.map(func(um: Dictionary) -> String: return t.tacho.format({"nome": textos.produtos[um.produto], "dia": um.dia}))
	vila.painel.mostrar(titulo, texto.format({
		"insumos": ", ".join(insumos.map(func(coisa: String) -> String: return quanto(coisa, Oficio.quanto_tem(coisa, Partida)))),
		"descansando": t.descansando.format({"lista": ", ".join(tachos)}) if tachos else ""}), opcoes, 1, foco)


func fazer(produto: String, foco: int) -> void:
	if not Oficio.pode_fazer(produto, Partida):
		return
	await vila.misturar_na_mesa(Oficio.regra(produto).leva.has("ervas"))
	Oficio.fazer(produto, Partida)
	if not Oficio.OBRAS.has(produto):
		tacho(foco)
		return
	if Oficio.OBRAS[produto].has("item") and Oficio.OBRAS[produto].item in Partida.itens:
		comercio.vestir(Oficio.OBRAS[produto].item)  # ficou pronto na hora: já sai no corpo
	couro(foco)


func efeito(produto: String) -> String:
	var regra: Dictionary = Oficio.regra(produto).get("efeito", {})
	var partes: Array = []
	for coisa: String in regra:
		if textos.oficio.efeitos.has(coisa) and (coisa in ["vida", "embriaguez"] or Partida.has_method("alimentar")):
			partes.append(textos.oficio.efeitos[coisa] if coisa == "embriaguez" else "%s %s%d" % [textos.oficio.efeitos[coisa], "+" if coisa == "vida" else "-", regra[coisa]])
	return ", ".join(partes) if partes else textos.oficio.vender_ou_usar if Oficio.serve_de_insumo(produto) else textos.oficio.so_vender


func despensa(foco := 0) -> void:
	var t: Dictionary = textos.oficio
	var opcoes: Array[Dictionary] = []
	for produto: String in Oficio.tudo():
		var tem := Oficio.quanto_tem(produto, Partida)
		if tem > 0:
			opcoes.append({"texto": t.consumir.format({"nome": textos.produtos[produto], "n": tem, "efeito": efeito(produto)}),
				"ativa": Oficio.regra(produto).has("efeito"), "acao": func(qual: int) -> void:
					Oficio.usar(produto, Partida)
					Som.tocar("liquido", null, 1.2)
					despensa(qual)})
			opcoes[-1].acao = opcoes[-1].acao.bind(opcoes.size() - 1)
	var texto: String = t.despensa_texto if opcoes else t.despensa_vazia
	if Oficio.pode_dar_sabao(Partida):
		opcoes.append({"texto": t.dar_sabao, "acao": func() -> void:
			Oficio.dar_sabao(Partida)
			vila.noticias.text = t.sabao
			despensa()})
	opcoes.append({"texto": textos.voltar, "acao": vila.abrir_bancada})
	vila.painel.mostrar(t.despensa_titulo, texto, opcoes, 1, foco)


func vender_produtos(loja: String, foco := 0) -> void:
	var t: Dictionary = textos.oficio
	var opcoes: Array[Dictionary] = []
	var so_couro: bool = Comercio.LOJAS[loja].get("compra_couro", false)
	for produto: String in Oficio.de_bicho() if so_couro else Oficio.tudo():
		var tem := Oficio.quanto_tem(produto, Partida)
		if tem > 0:
			opcoes.append({"texto": t.vender_opcao.format({"nome": textos.produtos[produto], "n": tem, "valor": moedas(Oficio.preco(produto, Partida))}),
				"acao": func(qual: int) -> void:
					Oficio.vender(produto, Partida)
					Som.tocar("moeda")
					vender_produtos(loja, qual)})
			opcoes[-1].acao = opcoes[-1].acao.bind(opcoes.size() - 1)
	var texto: String = t.vender_texto if opcoes else t.nada_de_couro if so_couro else t.nada
	opcoes.append({"texto": textos.voltar, "acao": comercio.mostrar.bind(loja)})
	vila.painel.mostrar(t.vender_couro if so_couro else t.vender, texto, opcoes, 1, foco)
