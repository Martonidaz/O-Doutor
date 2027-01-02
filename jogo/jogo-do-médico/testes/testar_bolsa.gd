extends SceneTree
# Confere as contas do mercado, da Caixa Econômica, do comissário e da praça, sem abrir a vila.
#   godot --headless --path . --script res://testes/testar_bolsa.gd

const RegrasPartida = preload("res://regras/partida.gd")
const Mercado = preload("res://regras/mercado.gd")
const Bolsa = preload("res://regras/bolsa.gd")
const Comercio = preload("res://regras/comercio.gd")
const Escambo = preload("res://regras/escambo.gd")
const Oficio = preload("res://regras/oficio.gd")
const Dinheiro = preload("res://regras/dinheiro.gd")

var falhas := 0


func _init() -> void:
	testar_dinheiro()
	testar_preco()
	testar_noticias()
	testar_lojas()
	testar_caixa()
	testar_juros()
	testar_praca()
	testar_crise()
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


func nova_partida(moedas := 1000, semente := 7) -> Node:
	var nova: Node = RegrasPartida.new()
	nova.arquivo = "user://teste_bolsa/partida.save"
	nova.acasos_ligados = false
	nova.comecar()
	nova.semente = semente
	nova.dinheiro = moedas
	nova.fisco.renda = 0
	return nova


func testar_dinheiro() -> void:
	conferir("o dinheiro se escreve como em 1878", [0, 12, 999, 1000, 1250, 12005, -3].map(Dinheiro.escrever),
		["0$000", "12$000", "999$000", "1:000$000", "1:250$000", "12:005$000", "-3$000"])


func testar_preco() -> void:
	var partida := nova_partida()
	var outra := nova_partida()
	var hoje := Mercado.LISTA.keys().map(func(qual: String) -> float: return Mercado.fator(qual, partida, 40))
	conferir("o mesmo dia dá sempre o mesmo preço", Mercado.LISTA.keys().map(func(qual: String) -> float: return Mercado.fator(qual, outra, 40)), hoje)
	outra.semente = 8
	conferir("e outra semente dá outro mercado", Mercado.LISTA.keys().map(func(qual: String) -> float: return Mercado.fator(qual, outra, 40)) == hoje, false)
	var antes := Mercado.fator("cafe", partida, 3)
	partida.dia += 1
	partida.data += 1
	conferir("o preço de ontem não muda quando o dia vira", is_equal_approx(Mercado.fator("cafe", partida, 3), antes), true)
	# A oscilação é sorte sem lado: em muitos dias a média dela fica perto de zero, e ela nunca foge.
	for qual: String in Mercado.LISTA:
		var soma := 0.0
		var quadrados := 0.0
		for dia in 1500:
			var agora := Mercado.oscilacao(qual, partida, dia)
			soma += agora
			quadrados += agora * agora
		var desvio := sqrt(quadrados / 1500)
		# A conta no papel: empurrão uniforme de -m a m tem desvio m/√3, e a memória o multiplica por 1/√(1 - 0,92²).
		var no_papel: float = Mercado.LISTA[qual].mexe / sqrt(3.0) / sqrt(1.0 - Mercado.MEMORIA * Mercado.MEMORIA)
		conferir("%s: média perto de zero (%.3f) e desvio perto do calculado (%.3f e %.3f)" % [qual, soma / 1500, desvio, no_papel],
			absf(soma / 1500) < no_papel * 0.4 and absf(desvio / no_papel - 1.0) < 0.25, true)
	conferir("a linha entre dois anos é reta", is_equal_approx(Mercado.tendencia("cafe", 1881.0), 0.9), true)
	conferir("antes do primeiro ano e depois do último vale a ponta", [Mercado.tendencia("cafe", 1870.0), Mercado.tendencia("cafe", 1900.0)], [1.0, 1.25])
	conferir("quem não tem história não muda com os anos", Mercado.tendencia("fumo", 1888.0), 1.0)
	conferir("o jogo começa em 1878", floori(Mercado.ano_de(partida.data)), 1878)


func testar_noticias() -> void:
	conferir("a força sobe em três dias e acaba", [Mercado.forca(-1), Mercado.forca(2), Mercado.forca(13)], [0.0, 1.0, 0.0])
	conferir("e depois do pico só desce", range(3, 13).all(func(ha: int) -> bool: return Mercado.forca(ha) < Mercado.forca(ha - 1) and Mercado.forca(ha) > 0.0), true)
	var partida := nova_partida()
	var vistas := {}
	var demais := 0
	for dia in range(1, 1201):
		partida.dia = dia
		var saiu := Mercado.noticia(partida)
		if saiu:
			vistas[saiu] = int(vistas.get(saiu, 0)) + 1
		if Mercado.noticias(partida, dia).size() > 2:
			demais += 1
	var total: int = vistas.values().reduce(func(soma: int, n: int) -> int: return soma + n, 0)
	conferir("em 1200 dias saem perto de 75 notícias (%d)" % total, total > 60 and total < 90, true)
	conferir("todas saem um dia", Mercado.NOTICIAS.keys().filter(func(id: String) -> bool: return not vistas.has(id)), [])
	conferir("nunca há três ao mesmo tempo", demais, 0)
	partida.ano = 1881
	var de_seca := 0
	for dia in 1200:
		partida.dia = dia
		de_seca += int(Mercado.noticia(partida) == "gado_morrendo")
	conferir("depois da seca, o gado não morre mais de sede na notícia", de_seca, 0)
	conferir("toda notícia fala de um gênero que existe", Mercado.NOTICIAS.values().all(func(efeito: Dictionary) -> bool:
		return efeito.keys().all(func(qual: String) -> bool: return qual == "ate" or Mercado.LISTA.has(qual))), true)


func testar_lojas() -> void:
	conferir("tudo o que pesa se vende em algum lugar", Mercado.PESA.keys().filter(func(coisa: String) -> bool:
		return not (Comercio.ITENS.has(coisa) or coisa in Oficio.tudo())), [])
	conferir("e pesa de um gênero que existe, em parte de 0 a 1", Mercado.PESA.values().all(func(pesa: Array) -> bool:
		return Mercado.LISTA.has(pesa[0]) and pesa[1] > 0.0 and pesa[1] <= 1.0), true)
	var partida := nova_partida()
	var certos := 0
	var precos := {}
	for dia in range(1, 200):
		partida.dia = dia
		var agora := Mercado.fator("algodao", partida, dia)
		certos += int(Comercio.preco("rede", "bodega", partida) == maxi(1, partida.preco_para(roundi(16 * (1.0 + 0.6 * (agora - 1.0))))))
		certos += int(Oficio.preco("algodao", partida) == maxi(1, roundi(5 * agora)))
		precos[Comercio.preco("rede", "bodega", partida)] = true
	conferir("a rede e o algodão da roça seguem o mercado do algodão", certos, 398)
	conferir("e a rede teve mais de cinco preços no semestre", precos.size() > 5, true)
	conferir("o que não pesa não muda", Mercado.na_loja("livro_de_xadrez", 8, partida), 8.0)
	var ruins := 0
	for dia in range(1, 200):
		partida.dia = dia
		ruins += Comercio.ITENS.keys().filter(func(item: String) -> bool: return Comercio.preco(item, "bodega", partida) < 1).size()
	conferir("nada sai de graça", ruins, 0)
	# Sem isto, na baixa daria para comprar a rede por 9 e revender na hora pela metade do preço de 1878.
	partida.honra = 100
	partida.fama = 100
	partida.pontos.carisma = 100000
	partida.feito_hoje.append("pechincha_sim_ourives")
	var lucros := 0
	for dia in range(1, 400):
		partida.dia = dia
		for item: String in Comercio.ITENS:
			if Escambo.se_vende(item):
				partida.itens = [item] as Array[String]
				lucros += int(Escambo.na_venda(Escambo.bens(partida)[0]) > Comercio.preco(item, "ourives", partida))
	conferir("em dia nenhum se ganha comprando e vendendo a mesma coisa", lucros, 0)


func testar_caixa() -> void:
	var partida := nova_partida(300)
	conferir("cabem 50 por semana", [Bolsa.depositar(51, partida), Bolsa.depositar(50, partida), Bolsa.depositar(1, partida)], [false, true, false])
	conferir("e saem do bolso", [partida.dinheiro, partida.cofre.caixa], [250, 50])
	conferir("nada negativo entra nem sai", [Bolsa.depositar(-5, partida), Bolsa.retirar(-5, partida), Bolsa.confiar(-5, partida), Bolsa.cobrar(-5, partida)], [false, "", false, false])
	conferir("tirar 20 é na hora", [Bolsa.retirar(20, partida), partida.dinheiro, partida.cofre.caixa], ["agora", 270, 30])
	conferir("e o que volta não paga imposto", partida.fisco.renda, 0)
	partida.cofre.caixa = 400
	conferir("tirar 101 é só amanhã", [Bolsa.retirar(101, partida), partida.dinheiro, partida.cofre.caixa], ["amanha", 270, 299])
	conferir("mas continua sendo seu", Bolsa.guardado(partida), 400)
	Bolsa.amanhecer(partida)
	conferir("amanhã chega", [partida.dinheiro, partida.cofre.aviso, partida.cofre.recados], [371, 0, [{"chave": "aviso", "valor": 101}]])
	conferir("e também não é renda", partida.fisco.renda, 0)
	var presa := nova_partida(100)
	Bolsa.depositar(50, presa)
	presa.foi_preso()
	conferir("a cadeia leva metade do bolso e nada da Caixa", [presa.dinheiro, presa.cofre.caixa], [25, 50])


func testar_juros() -> void:
	var partida := nova_partida()
	partida.cofre.caixa = 1000
	for noite in 6:
		Bolsa.amanhecer(partida)
	conferir("antes da sétima noite o juro só corre", partida.cofre.caixa, 1000)
	Bolsa.amanhecer(partida)
	conferir("na sétima, 1000 rendem 30", partida.cofre.caixa, 1030)
	for noite in 7:
		Bolsa.amanhecer(partida)
	conferir("e na outra rende juro sobre juro: 30,9 viram 30 e sobra um pedaço", partida.cofre.caixa, 1060)
	conferir("o pedaço é 0,9", is_equal_approx(partida.cofre.rende.caixa, 0.9), true)
	var rica := nova_partida()
	rica.cofre.caixa = 5000
	for noite in 7:
		Bolsa.amanhecer(rica)
	conferir("acima de 4 contos não rende mais", rica.cofre.caixa, 5120)
	var esperta := nova_partida()
	for noite in 6:
		Bolsa.amanhecer(esperta)
	esperta.cofre.caixa = 700
	Bolsa.amanhecer(esperta)
	conferir("quem põe na véspera recebe um dia só", esperta.cofre.caixa, 703)
	var dona := nova_partida(0)
	dona.cofre.tem = {"apolice": 10, "cafe": 5}
	dona.cofre.custo = {"apolice": 1000, "cafe": 300}
	for noite in 7:
		Bolsa.amanhecer(dona)
	conferir("dez apólices pagam 30, café não paga nada, e isso é renda", [dona.dinheiro, dona.fisco.renda], [30, 30])


func testar_praca() -> void:
	var partida := nova_partida(5000)
	var preco := Mercado.preco("cafe", partida, partida.dia)
	conferir("a comissão é para os dois lados", [Bolsa.para_comprar("cafe", 10, "comissaria", partida), Bolsa.para_vender("cafe", 10, "comissaria", partida)],
		[ceili(preco * 10.3 - 0.0001), floori(preco * 9.7 + 0.0001)])
	conferir("na capital ela é menor", Bolsa.para_comprar("cafe", 10, "praca", partida) < Bolsa.para_comprar("cafe", 10, "comissaria", partida), true)
	Bolsa.comprar("cafe", 10, "praca", partida)
	var custo: int = partida.cofre.custo.cafe
	conferir("comprar tira do bolso o que se guarda como custo", partida.dinheiro, 5000 - custo)
	conferir("cabem vinte de cada", [Bolsa.comprar("cafe", 11, "praca", partida), Bolsa.quantos("cafe", partida)], [false, 10])
	conferir("não se vende o que não se tem", [Bolsa.vender("cafe", 11, "praca", partida), Bolsa.vender("couro", 1, "praca", partida)], [false, false])
	Bolsa.vender("cafe", 4, "praca", partida)
	conferir("vender quatro leva quatro décimos do custo", partida.cofre.custo.cafe, custo - roundi(custo * 0.4))
	Bolsa.vender("cafe", 6, "praca", partida)
	conferir("vendeu tudo, não sobra linha", [partida.cofre.tem, partida.cofre.custo], [{}, {}])
	conferir("comprar e vender no mesmo dia perde, e perda não é renda", [partida.dinheiro < 5000, partida.fisco.renda], [true, 0])
	# Um ganho de verdade: acha um dia barato e um dia caro.
	var barato := 1
	var caro := 1
	for dia in range(1, 120):
		if Mercado.preco("borracha", partida, dia) < Mercado.preco("borracha", partida, barato):
			barato = dia
		if Mercado.preco("borracha", partida, dia) > Mercado.preco("borracha", partida, caro):
			caro = dia
	var feliz := nova_partida(5000)
	feliz.data += barato - feliz.dia
	feliz.dia = barato
	Bolsa.comprar("borracha", 5, "praca", feliz)
	feliz.data += caro - feliz.dia
	feliz.dia = caro
	Bolsa.vender("borracha", 5, "praca", feliz)
	conferir("quem compra barato e vende caro ganha, e só o ganho é renda", [feliz.dinheiro > 5000, feliz.fisco.renda], [true, feliz.dinheiro - 5000])


# A casa comissária só fecha numa crise, e nem sempre.
func testar_crise() -> void:
	var fechou := 0
	var crises := 0
	for semente in 400:
		var partida := nova_partida(0, semente)
		for dia in range(1, 60):
			partida.dia = dia
			if Mercado.noticia(partida) != "crise_na_praca":
				continue
			crises += 1
			partida.dia = dia + Bolsa.CORRIDA
			partida.cofre = Bolsa.novo()
			partida.cofre.conta = 100
			partida.cofre.caixa = 100
			Bolsa.amanhecer(partida)
			if partida.cofre.conta == 50:
				fechou += 1
				if fechou == 1:
					conferir("a crise leva metade da conta, avisa e não toca na Caixa", [partida.cofre.caixa, partida.cofre.recados], [100, [{"chave": "quebrou", "valor": 50}]])
			break
		partida.free()
	conferir("a casa fecha em um terço das crises (%d de %d)" % [fechou, crises], absf(fechou / float(crises) - 1.0 / 3.0) < 0.12, true)
	var sem := nova_partida(0)
	sem.cofre.conta = 100
	var perdeu := 0
	for dia in range(1, 1200):
		sem.dia = dia
		var havia_crise := Mercado.noticias(sem, dia).any(func(uma: Dictionary) -> bool: return uma.id == "crise_na_praca")
		perdeu += int(Bolsa.quebrou(sem) and not havia_crise)
	conferir("sem crise ela nunca fecha", perdeu, 0)


func testar_guardar() -> void:
	var partida := nova_partida(2000)
	Bolsa.depositar(40, partida)
	Bolsa.confiar(100, partida)
	Bolsa.comprar("acucar", 3, "comissaria", partida)
	partida.fisco.renda = 11
	partida.guardar()
	var volta: Node = RegrasPartida.new()
	volta.arquivo = partida.arquivo
	conferir("a partida guardada traz o cofre, e a renda da semana não muda", [volta.carregar(), volta.cofre, volta.fisco.renda], [true, partida.cofre, 11])
	conferir("e o mercado é o mesmo", Mercado.preco("acucar", volta, volta.dia), Mercado.preco("acucar", partida, partida.dia))
	var antiga: Dictionary = {}
	for nome: String in partida.GUARDADOS:
		if nome != "cofre":
			antiga[nome] = partida.get(nome)
	var saida := FileAccess.open(partida.arquivo, FileAccess.WRITE)
	saida.store_var(antiga)
	saida.close()
	conferir("partida de antes da praça abre com o cofre vazio", [volta.carregar(), volta.cofre], [true, Bolsa.novo()])
	volta.dormir()
	conferir("e dorme sem erro", volta.cofre.noites, 1)


func testar_textos() -> void:
	var textos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/mercado.json"))
	var da_praca := Mercado.LISTA.keys().filter(func(qual: String) -> bool: return Mercado.LISTA[qual].tipo != "loja")
	conferir("todo gênero e título tem nome e explicação", da_praca.filter(func(qual: String) -> bool: return not (textos.nomes.has(qual) and textos.sobre.has(qual))), [])
	conferir("toda notícia tem texto, e nenhum texto sobra", textos.noticias.keys().all(func(id: String) -> bool: return Mercado.NOTICIAS.has(id)) and textos.noticias.size() == Mercado.NOTICIAS.size(), true)
	var pesados := {}
	for pesa: Array in Mercado.PESA.values():
		pesados[pesa[0]] = true
	conferir("a loja sabe dizer caro e barato de tudo o que pesa", pesados.keys().filter(func(qual: String) -> bool: return not (textos.caro.has(qual) and textos.barato.has(qual))), [])
