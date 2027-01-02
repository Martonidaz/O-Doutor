extends SceneTree
# Confere as contas da casa, do consultório, dos impostos, da troca, da despensa e dos veículos, sem abrir a vila.
#   godot --headless --path . --script res://testes/testar_posses.gd

const Casa = preload("res://regras/casa.gd")
const Comercio = preload("res://regras/comercio.gd")
const Escambo = preload("res://regras/escambo.gd")
const GuardaRoupa = preload("res://regras/guarda_roupa.gd")
const Impostos = preload("res://regras/impostos.gd")
const Mercado = preload("res://regras/mercado.gd")
const Oficio = preload("res://regras/oficio.gd")
const Veiculos = preload("res://regras/veiculos.gd")
const RegrasPartida = preload("res://regras/partida.gd")

var falhas := 0


func _init() -> void:
	testar_casa()
	testar_contas()
	testar_atraso()
	testar_metade()
	testar_escambo()
	testar_oficio()
	testar_veiculos()
	testar_guardar()
	testar_textos()
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func conferir(nome: String, veio: Variant, esperado: Variant) -> void:
	if veio == esperado:
		print("ok      ", nome)
	else:
		falhas += 1
		print("FALHOU  %s: veio %s, esperado %s" % [nome, veio, esperado])


func nova_partida(moedas := 200) -> Node:
	var nova: Node = RegrasPartida.new()
	nova.arquivo = "user://teste_posses/partida.save"
	nova.dado.seed = 5
	nova.semente = 1  # o mercado também: sem isto, a cartola e a rede valeriam outra coisa a cada vez
	nova.dinheiro = moedas
	nova.fisco.renda = 0
	return nova


func conta(valor: int, vence: int) -> Dictionary:
	return {"valor": valor, "renda": 0, "dono": false, "chegou": vence - Impostos.PRAZO, "vence": vence, "na_porta": false, "pediu": false}


func testar_casa() -> void:
	var partida := nova_partida()
	conferir("sem móvel não há conforto", [Casa.conforto(partida), Casa.capricho(partida)], [0, 0])
	Casa.comprar("piano", 30, partida)
	conferir("o piano custa 30, dá 6 e vai para o primeiro canto", [partida.dinheiro, Casa.conforto(partida), partida.casa.moveis.piano], [170, 6, "fundo"])
	conferir("não se compra o mesmo móvel duas vezes", Casa.comprar("piano", 30, partida), false)
	for movel: String in ["poltrona", "comoda", "estante", "oratorio", "filtro"]:
		Casa.comprar(movel, 1, partida)
	conferir("o sexto móvel não tem canto", partida.casa.moveis.filtro, "")
	conferir("e guardado não conforta", Casa.conforto(partida), 6 + 4 + 3 + 3 + 3)
	Casa.mudar_de_canto("oratorio", partida)
	conferir("quem não acha canto vazio adiante vai para o depósito", partida.casa.moveis.oratorio, "")
	Casa.mudar_de_canto("filtro", partida)
	conferir("e o canto que sobrou é do próximo", partida.casa.moveis.filtro, "porta_direita")
	conferir("dois móveis nunca dividem um canto", Casa.cantos_livres(partida), [])
	conferir("sem escritura não se pinta a casa", [Casa.pintar("fora", "anil", partida), Casa.pintar("consultorio", "anil", partida)], [false, true])
	Casa.comprar_escritura(partida)
	conferir("com ela, sim", [Casa.pintar("fora", "anil", partida), partida.casa.cores.fora], [true, "anil"])
	conferir("a mesma cor duas vezes não gasta tinta", Casa.pintar("fora", "anil", partida), false)
	for peca: String in ["maca", "armario", "biombo"]:
		Casa.comprar(peca, 1, partida)
	conferir("12 de capricho dão 1 de fama por manhã", [Casa.capricho(partida), Casa.fama_por_dia(partida)], [12, 1])
	conferir("a consulta acha a maca, o biombo e o armário", partida.casa.consultorio, {"maca": true, "biombo": true, "armario": true})
	var sem := nova_partida()
	for uma: Node in [partida, sem]:
		uma.vida = 10
		uma.dormir()
	conferir("dormir com conforto cura mais, na conta exata", partida.vida - sem.vida, Casa.conforto(partida))
	conferir("e a fama sobe 1", partida.fama - sem.fama, 1)
	partida.free()
	sem.free()


func testar_contas() -> void:
	conferir("10% de 50 são 5", Impostos.valor_da_conta(50, false), 5)
	conferir("arredonda para cima: 10% de 51 são 6", Impostos.valor_da_conta(51, false), 6)
	conferir("quem não ganhou paga o mínimo, e o dono paga a décima", [Impostos.valor_da_conta(0, false), Impostos.valor_da_conta(0, true)], [2, 5])
	var partida := nova_partida(0)
	partida.dinheiro += 40
	partida.dinheiro -= 25
	partida.dinheiro += 10
	conferir("renda é o que entra, sem descontar o que sai", partida.fisco.renda, 50)
	partida.dia = 7
	partida.fieis = [] as Array[String]
	partida.dormir()
	conferir("no dia 8 chega a conta de 5", [partida.fisco.contas.size(), partida.fisco.contas[0].valor, partida.fisco.contas[0].vence], [1, 5, 12])
	conferir("e a semana recomeça do zero", partida.fisco.renda, 0)
	conferir("há recado de manhã", partida.fisco.recados[0].chave, "chegou")
	partida.dormir()
	conferir("no dia 9 não chega outra", partida.fisco.contas.size(), 1)
	conferir("faltam 6 dias para a próxima", Impostos.dias_ate_a_conta(partida.dia), 6)
	var honra: int = partida.honra
	conferir("pagar em dia custa o valor e dá honra", [Impostos.pagar(0, partida), partida.dinheiro, partida.honra - honra, partida.fisco.contas], [true, 20, 2, []])
	partida.free()


func testar_atraso() -> void:
	var uma := conta(100, 10)
	conferir("no prazo não cresce", [Impostos.hoje(uma, 6), Impostos.hoje(uma, 10)], [100, 100])
	# 100 com multa são 110. Cada dia multiplica por 1,05: 115,5 depois 121,275 depois 127,33875.
	conferir("multa de 10% e juros de 5% ao dia", [Impostos.hoje(uma, 11), Impostos.hoje(uma, 12), Impostos.hoje(uma, 13)], [116, 122, 128])
	var partida := nova_partida(1000)
	partida.fisco.contas = [conta(20, 1)]
	partida.dia = 6
	Impostos.amanhecer(partida)
	conferir("com 5 dias, o nome vai para a porta, uma vez só", [partida.fisco.contas[0].na_porta, partida.honra, partida.suspeita], [true, -4, 15])
	Impostos.amanhecer(partida)
	conferir("na manhã seguinte não castiga de novo", [partida.honra, partida.suspeita, partida.fisco.recados[0].chave], [-4, 15, "atrasada"])
	conferir("e quem está na porta não pede prazo", Impostos.pode_pedir(partida.fisco.contas[0]), false)
	partida.dia = 11
	var devia := Impostos.hoje(partida.fisco.contas[0], 11)
	Impostos.amanhecer(partida)
	conferir("com 10 dias, a penhora leva o que se deve", [partida.dinheiro, partida.fisco.contas], [1000 - devia, []])
	partida.dinheiro = 5
	partida.suspeita = 0
	partida.itens = ["cartola", "relogio", "rede"] as Array[String]
	partida.fisco.contas = [conta(20, 1)]
	Impostos.amanhecer(partida)  # deve 36: leva 5 moedas, o relógio por 15, a cartola por 10 e a rede por 8, que juntos dão 38
	conferir("sem dinheiro, vão os bens, do mais caro ao mais barato", partida.fisco.recados[0].dados.levados, ["relogio", "cartola", "rede"])
	conferir("e se bastou, a polícia não vem", partida.suspeita, 0)
	partida.fisco.contas = [conta(20, 1)]
	Impostos.amanhecer(partida)
	conferir("sem nada para levar, vira caso de polícia", [partida.suspeita, partida.dinheiro], [40, 0])
	partida.free()


func testar_metade() -> void:
	var pegos := 0
	for i in 400:
		var partida := nova_partida()
		partida.dado.seed = i
		partida.fisco.contas = [conta(21, 5)]
		Impostos.esconder(0, partida)
		if i == 0:
			conferir("declarar a metade de 21 custa 11", [partida.dinheiro, partida.fisco.malha], [189, 10])
		Impostos.conferir_livros(partida)
		if partida.fisco.contas:
			pegos += 1
			if pegos == 1:
				conferir("quem é pego paga o triplo do que escondeu", partida.fisco.contas[0].valor, 30)
		partida.free()
	# De 400 com 30% de chance, espera-se 120. O desvio-padrão é a raiz de 400 x 0,3 x 0,7, uns 9.
	conferir("perto de 30 em cem são pegos (%d de 400)" % pegos, pegos > 90 and pegos < 150, true)


func testar_escambo() -> void:
	var partida := nova_partida(10)
	partida.itens = ["cartola", "guia_de_plantas", "relogio"] as Array[String]
	partida.aparencia.chapeu = "cartola"
	conferir("livro lido e coisa que não é de loja não se vendem", Escambo.bens(partida).map(func(bem: Dictionary) -> String: return bem.id), ["cartola", "relogio"])
	var cartola: Dictionary = Escambo.bens(partida)[0]
	# O mercado muda os preços de um dia para o outro, e por isso o esperado sai do preço de hoje.
	var vale: int = Comercio.cheio("cartola", partida)
	var faltam: int = Comercio.cheio("rede", partida) - floori(vale * 0.7)
	conferir("vender dá metade, trocar dá 70%", [Escambo.na_venda(cartola), Escambo.na_troca(cartola)], [floori(vale * 0.5), floori(vale * 0.7)])
	conferir("e a troca ainda pede um pouco em moeda", faltam > 0 and faltam <= 10, true)
	conferir("falta a diferença entre a rede e os 70%% da cartola: %d" % faltam, Escambo.falta("rede", [cartola], partida), faltam)
	conferir("a troca se fecha", Escambo.trocar("rede", [cartola], partida), true)
	conferir("com a rede na mão, a diferença paga e a cabeça descoberta da cartola", [partida.itens, partida.dinheiro, partida.aparencia.chapeu], [["guia_de_plantas", "relogio", "rede"], 10 - faltam, "preto"])
	partida.dinheiro = 0
	conferir("sem moeda para completar, não há troca", Escambo.trocar("sela", [Escambo.bens(partida)[1]], partida), false)
	conferir("o que sobra não volta", [Escambo.falta("boina", [Escambo.bens(partida)[0]], partida), partida.dinheiro], [0, 0])
	Casa.receber("piano", partida)
	conferir("móvel só com o marceneiro", [Escambo.aceitos("bodega", partida).any(e_piano), Escambo.aceitos("marcenaria", partida).any(e_piano)], [false, true])
	# Comprar pelo menor preço possível e vender na hora nunca pode dar lucro.
	partida.honra = 100
	partida.fama = 100
	partida.pontos.carisma = 100000
	partida.feito_hoje.append("pechincha_sim_ourives")
	var lucro: Array = Comercio.ITENS.keys().filter(func(item: String) -> bool:
		return Escambo.se_vende(item) and Escambo.na_venda({"preco": Comercio.cheio(item, partida)}) > Comercio.preco(item, "ourives", partida))
	conferir("ninguém enriquece comprando e vendendo a mesma coisa", lucro, [])
	partida.feito_hoje.append("pechincha_sim_selaria")
	conferir("nem com animal", Escambo.animais().a_venda(partida).filter(func(um: Dictionary) -> bool:
		return Escambo.na_venda(um) > Comercio.com_desconto(um.preco, "selaria", partida)), [])
	var notas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/propriedade.json")).curral.notas
	conferir("tudo o que o seleiro vende tem descrição", Escambo.animais().a_venda(partida).filter(func(um: Dictionary) -> bool: return not notas.has(um.id)), [])
	partida.free()


func e_piano(bem: Dictionary) -> bool:
	return bem.id == "piano"


func testar_oficio() -> void:
	var partida := nova_partida(100)
	conferir("sem insumo não se faz nada", Oficio.fazer("licor", partida), false)
	for item: String in ["aguardente", "acucar", "fruta"]:
		Comercio.comprar(item, "engenho", partida)
	conferir("o que se compra no engenho vai para a despensa", partida.despensa, {"aguardente": 1, "acucar": 1, "fruta": 1})
	conferir("o licor gasta os três e descansa", [Oficio.fazer("licor", partida), partida.despensa.values(), Oficio.quanto_tem("licor", partida)], [true, [0, 0, 0], 0])
	partida.dormir()
	partida.dormir()
	conferir("com dois dias ainda não está pronto", partida.prontos, [] as Array[String])
	partida.dormir()
	conferir("com três, são três garrafas", [partida.prontos, Oficio.quanto_tem("licor", partida), partida.descansando.size()], [["licor"] as Array[String], 3, 0])
	var ganhos: Array = []
	var licor: float = Mercado.na_loja("licor", Oficio.regra("licor").preco, partida)
	for i in 3:
		var antes: int = partida.dinheiro
		Oficio.vender("licor", partida)
		ganhos.append(partida.dinheiro - antes)
	conferir("cada uma vendida no dia vale 85% da anterior", ganhos, [roundi(licor), roundi(licor * 0.85), roundi(licor * 0.85 * 0.85)])
	partida.veiculos.append("carroca")
	partida.dormir()
	conferir("no outro dia o preço volta, e de carroça vale 25% a mais", Oficio.preco("licor", partida), roundi(Mercado.na_loja("licor", Oficio.regra("licor").preco, partida) * 1.25))
	partida.despensa = {"sabao": 2, "pomada": 1}
	partida.vida = 40
	conferir("a pomada cura 35", [Oficio.usar("pomada", partida), partida.vida], [true, 75])
	conferir("sabão se dá uma vez por dia", [Oficio.dar_sabao(partida), Oficio.dar_sabao(partida), Oficio.quanto_tem("sabao", partida)], [true, false, 1])
	conferir("sabão não se bebe", Oficio.usar("sabao", partida), false)
	partida.free()


func testar_veiculos() -> void:
	var partida := nova_partida(100)
	conferir("a carroça custa 40", [Veiculos.comprar("carroca", 40, partida), partida.dinheiro, partida.veiculos], [true, 60, ["carroca"] as Array[String]])
	conferir("e só se tem uma", Veiculos.comprar("carroca", 40, partida), false)
	conferir("o velocípede voa na estrada e empaca no mato", [Veiculos.fator("velocipede", 0.0), Veiculos.fator("velocipede", 12.0)], [2.0, 1.0])
	partida.free()


func testar_guardar() -> void:
	var partida := nova_partida(300)
	Casa.comprar_escritura(partida)
	Casa.comprar("vaso", 5, partida)
	partida.despensa = {"licor": 2}
	partida.veiculos.append("charrete")
	partida.descansando.append({"produto": "alua", "dia": 9})
	partida.fisco.renda = 33
	partida.fisco.contas = [conta(9, 12)]
	partida.guardar()
	var outra := nova_partida()
	conferir("a partida volta do arquivo", outra.carregar(), true)
	conferir("com casa, despensa, veículo, tacho e dívida", [outra.casa, outra.despensa, outra.veiculos, outra.descansando, outra.fisco], [partida.casa, partida.despensa, partida.veiculos, partida.descansando, partida.fisco])
	# Uma partida de antes desta versão: sem casa, sem cabelo e sem fisco.
	partida.aparencia.erase("cabelo")
	var velha := {"dia": 6, "dinheiro": 500, "vagas": 3, "aparencia": partida.aparencia}
	var saida := FileAccess.open(partida.arquivo, FileAccess.WRITE)
	saida.store_var(velha)
	saida.close()
	outra.carregar()
	conferir("a antiga abre com cabelo, sem dívida e sem renda inventada", [outra.aparencia.cabelo, outra.fisco, outra.casa], ["curto", Impostos.nova(), Casa.nova()])
	partida.free()
	outra.free()


func testar_textos() -> void:
	var t: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/propriedade.json"))
	conferir("móveis, tintas, veículos e produtos têm nome", [t.moveis.keys().size(), t.cores.keys(), t.partes.keys(), t.veiculos.keys(), t.veiculos_notas.keys(), t.produtos.keys()],
		[Casa.MOVEIS.size(), Casa.CORES.keys(), Casa.PARTES.keys(), Veiculos.LISTA.keys(), Veiculos.LISTA.keys(), Oficio.PRODUTOS.keys()])
	conferir("todo móvel do texto existe", t.moveis.keys().filter(func(m: String) -> bool: return not Casa.MOVEIS.has(m)), [])
	conferir("todo canto tem nome", Casa.CANTOS.filter(func(c: String) -> bool: return not t.cantos.has(c)), [])
