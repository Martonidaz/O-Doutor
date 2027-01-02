extends SceneTree
# Confere as contas da roça, da pesca, da caça e do gado, sem abrir a vila.
#   godot --headless --path . --script res://testes/testar_campo.gd

const Partida = preload("res://regras/partida.gd")
const Roca = preload("res://regras/roca.gd")
const Pesca = preload("res://regras/pesca.gd")
const Caca = preload("res://regras/caca.gd")
const Gado = preload("res://regras/gado.gd")
const Mercado = preload("res://regras/mercado.gd")
const Oficio = preload("res://regras/oficio.gd")
const Escambo = preload("res://regras/escambo.gd")
const Lugares = preload("res://regras/lugares.gd")
const Convivio = preload("res://regras/convivio.gd")

var falhas := 0
var segundos := 0.0  # quanto duraram as brigas com os peixes


func _init() -> void:
	testar_canteiro()
	testar_noites()
	testar_sementes()
	testar_gado_na_roca()
	testar_venda_e_cesta()
	testar_peixes()
	testar_linha()
	testar_caca()
	testar_boiada()
	testar_guardar()
	testar_textos()
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func conferir(nome: String, valor: Variant, esperado: Variant) -> void:
	var passou: bool = valor == esperado
	print("ok     " if passou else "FALHOU ", nome, "" if passou else ": veio %s, devia ser %s" % [valor, esperado])
	if not passou:
		falhas += 1


func nova_partida() -> Node:
	var partida: Node = Partida.new()
	partida.dado.seed = 7
	partida.historia_ligada = false
	return partida


func ler(nome: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://textos/%s.json" % nome))


func testar_canteiro() -> void:
	var partida := nova_partida()
	var roca: Dictionary = partida.campo.roca
	conferir("começa com oito canteiros e três sementes", [roca.canteiros.size(), roca.sementes.keys()], [8, ["feijao", "milho", "mandioca"]])
	conferir("semear gasta uma semente", [Roca.semear(roca, 0, "feijao", false), roca.sementes.feijao], [true, 3])
	conferir("canteiro ocupado não aceita outra", Roca.semear(roca, 0, "milho", false), false)
	conferir("semente que não se tem não se planta", Roca.semear(roca, 1, "cana", false), false)
	for i in 3:
		conferir("no dia %d ainda não está madura" % i, Roca.madura(roca.canteiros[0]), false)
		conferir("e pede água", Roca.quer_agua(roca.canteiros[0]), true)
		roca.canteiros[0].regado = true
		conferir("regada, não pede mais", Roca.quer_agua(roca.canteiros[0]), false)
		Roca.anoitecer(roca.canteiros[0])
		roca.canteiros[0].regado = false
	conferir("três dias com água amadurecem o feijão", Roca.madura(roca.canteiros[0]), true)
	conferir("colher dá três, devolve duas sementes e ensina", [Roca.colher(partida, 0), Oficio.quanto_tem("feijao", partida), roca.sementes.feijao, partida.pontos.plantas],
		[{"coisa": "feijao", "quanto": 3}, 3, 5, 2])
	conferir("o canteiro fica livre", [roca.canteiros[0].planta, Roca.colher(partida, 0)], ["", {}])
	conferir("quem estudou colhe mais", [Roca.rende("milho", 1), Roca.rende("milho", 3), Roca.rende("milho", 5)], [4, 5, 6])


func testar_noites() -> void:
	var feijao := {"planta": "feijao", "cresceu": 0.0, "regado": false, "seco": 0}
	conferir("dois dias sem água não matam", [Roca.anoitecer(feijao), Roca.anoitecer(feijao), feijao.planta], ["", "", "feijao"])
	conferir("o terceiro mata", [Roca.anoitecer(feijao), feijao.planta], ["morreu", ""])
	var mandioca := {"planta": "mandioca", "cresceu": 0.0, "regado": false, "seco": 0}
	for i in 10:
		Roca.anoitecer(mandioca)
	conferir("a mandioca sem água leva o dobro, mas chega", Roca.madura(mandioca), true)
	var maduro := {"planta": "feijao", "cresceu": 3.0, "regado": false, "seco": 0}
	for i in 9:
		Roca.anoitecer(maduro)
	conferir("planta madura espera por você", Roca.madura(maduro), true)
	var partida := nova_partida()
	partida.dia = 5  # a noite de 5 para 6 traz a trovoada da semana
	Roca.semear(partida.campo.roca, 0, "milho", false)
	partida.dormir()
	conferir("se amanhece chovendo, a chuva rega", [partida.chove(), partida.campo.roca.canteiros[0].regado], [true, true])
	partida.dormir()
	conferir("e no outro dia ela cresceu um", partida.campo.roca.canteiros[0].cresceu, 1.0)


func testar_sementes() -> void:
	var partida := nova_partida()
	conferir("sem história não chega semente", Roca.liberar(partida), [] as Array[String])
	var como := {"jerimum": func(p: Node) -> void: p.marcas.append("cena_retirantes"),
		"mastruz": func(p: Node) -> void: p.intimidade["Zefa"] = 100,
		"capim_santo": func(p: Node) -> void: p.pontos.plantas = 10,
		"babosa": func(p: Node) -> void: p.marcas.append("cena_bexiga"),
		"gergelim": func(p: Node) -> void: p.marcas.append("cena_damiao"),
		"melancia": func(p: Node) -> void: p.marcas.append("cena_chuva_potes"),
		"cana": func(p: Node) -> void: p.cidades_abertas = 2,
		"algodao": func(p: Node) -> void: p.cidades_abertas = 3}
	conferir("toda semente que falta tem quem a traga", Roca.QUEM_TRAZ.keys(), como.keys())
	for planta: String in como:
		var outra := nova_partida()
		como[planta].call(outra)
		if planta == "algodao":
			outra.campo.roca.sementes["cana"] = 1  # chega uma por manhã, e a cana vem antes
		conferir("%s chega" % planta, [Roca.liberar(outra), outra.campo.roca.sementes.get(planta)], [["semente_" + planta] as Array[String], 4])
	var cenas: Array = ler("historia").cenas.map(func(cena: Dictionary) -> String: return "cena_" + cena.id)
	for planta: String in Roca.QUEM_TRAZ:
		if Roca.QUEM_TRAZ[planta].has("marca"):
			conferir("a cena que traz %s existe" % planta, Roca.QUEM_TRAZ[planta].marca in cenas, true)
	partida.campo.roca.sementes.milho = 0
	Roca.repor(partida.campo.roca)
	conferir("o vizinho repõe a semente perdida", partida.campo.roca.sementes.milho, 1)
	conferir("o mesmo dia dá sempre a mesma sorte", [Roca.sorte(9, 1) == Roca.sorte(9, 1), Roca.sorte(9, 1) == Roca.sorte(10, 1)], [true, false])


func testar_gado_na_roca() -> void:
	var noites := 2000
	var comidos := 0
	for dia in noites:
		var partida := nova_partida()
		partida.dia = dia
		partida.campo.roca.canteiros[0] = {"planta": "milho", "cresceu": 4.0, "regado": false, "seco": 0}
		comidos += int(Roca.comeram(partida))
		partida.free()
	# O desvio de uma proporção é a raiz de p(1-p)/n: aqui, 1%. Três desvios cobrem 99,7% dos casos.
	conferir("sem cerca, o gado come em três de cada dez noites (%d em %d)" % [comidos, noites], absf(float(comidos) / noites - 0.3) < 0.031, true)
	var partida := nova_partida()
	conferir("sem 25 moedas não há cerca", Roca.cercar(partida), false)
	partida.dinheiro = 30
	conferir("a cerca custa 25, uma vez só", [Roca.cercar(partida), partida.dinheiro, Roca.cercar(partida)], [true, 5, false])
	partida.campo.roca.canteiros[0] = {"planta": "milho", "cresceu": 4.0, "regado": false, "seco": 0}
	conferir("com cerca, nunca", range(200).any(func(dia: int) -> bool:
		partida.dia = dia
		return Roca.comeram(partida)), false)
	partida.campo.roca.deve = 6
	Gado.acertar(false, partida)
	conferir("receber paga e zera a dívida", [partida.dinheiro, partida.honra, partida.campo.roca.deve], [11, 0, 0])
	partida.campo.roca.deve = 6
	Gado.acertar(true, partida)
	conferir("perdoar vale honra", [partida.dinheiro, partida.honra, partida.campo.roca.deve], [11, 3, 0])


func testar_venda_e_cesta() -> void:
	var partida := nova_partida()
	Oficio.por("peixe", 2, partida)
	Oficio.por("algodao", 1, partida)
	# O preço segue o mercado, que muda de partida para partida: o esperado sai do preço de hoje.
	var peixe: float = Mercado.na_loja("peixe", Oficio.regra("peixe").preco, partida)
	conferir("peixe se vende como qualquer produto", [Oficio.vender("peixe", partida), partida.dinheiro, Oficio.preco("peixe", partida)], [true, 10 + roundi(peixe), roundi(peixe * 0.85)])
	conferir("algodão não se come", Oficio.usar("algodao", partida), false)
	partida.fome = 50
	conferir("peixe mata a fome", [Oficio.usar("peixe", partida), partida.fome, Oficio.quanto_tem("peixe", partida)], [true, 20, 0])
	conferir("o lojista aceita algodão na troca", Escambo.aceitos("bodega", partida).any(func(bem: Dictionary) -> bool: return bem.id == "algodao"), true)
	conferir("algodão não enche cesta", Roca.pode_dar_cesta(partida), false)
	Oficio.por("feijao", 2, partida)
	Oficio.por("milho", 2, partida)
	conferir("a cesta leva três comidas, das que há mais", [Roca.dar_cesta(partida), Oficio.quanto_tem("feijao", partida) + Oficio.quanto_tem("milho", partida), partida.honra], [true, 1, 4])
	Oficio.por("milho", 5, partida)
	conferir("uma cesta por dia", Roca.dar_cesta(partida), false)


func testar_peixes() -> void:
	var partida := nova_partida()
	for lugar: String in Pesca.POR_DIA:
		for isca: bool in [false, true]:
			var soma := 0.0
			for peixe: String in Pesca.PEIXES:
				soma += Pesca.chance(peixe, lugar, isca)
			conferir("no %s, as chances e a bota somam 1" % lugar, is_equal_approx(soma + Pesca.CHANCE_DA_BOTA, 1.0), true)
	conferir("com minhoca, a traíra aparece mais", Pesca.chance("traira", "acude", true) > Pesca.chance("traira", "acude", false) * 1.4, true)
	var dado := RandomNumberGenerator.new()
	dado.seed = 3
	var vezes := {}
	var certos := true
	var pesados := 0
	for i in 5000:
		var pego := Pesca.sortear("rio", false, dado)
		vezes[pego.peixe] = vezes.get(pego.peixe, 0) + 1
		if pego.peixe != Pesca.BOTA:
			var kg: Array = Pesca.PEIXES[pego.peixe].kg
			certos = certos and pego.kg >= kg[0] and pego.kg <= kg[1] and "rio" in Pesca.PEIXES[pego.peixe].onde
			pesados += int(pego.kg > (kg[0] + kg[1]) / 2)
	conferir("o peso fica dentro da espécie, e cada água tem os seus", certos, true)
	conferir("piau sai na proporção da tabela", absf(vezes.piau / 5000.0 - Pesca.chance("piau", "rio", false)) < 0.02, true)
	# Peso acima do meio pede dado^2 > 0,5, ou seja, dado > 0,707: 29% dos peixes.
	conferir("menos de um terço passa do peso do meio (%d%%)" % roundi(pesados / 50.0), absf(pesados / 5000.0 / 0.95 - 0.293) < 0.025, true)
	partida.dia = 3
	conferir("na seca o açude dá dois", Pesca.estoque("acude", partida), 2)
	conferir("levar um peixe de 2 quilos dá três refeições", Pesca.levar({"peixe": "traira", "kg": 2.0, "forca": 1.3}, "acude", partida), {"postas": 3, "escamas": 3, "recorde": false})
	conferir("o maior de todos é recorde", Pesca.levar({"peixe": "traira", "kg": 2.4, "forca": 1.3}, "acude", partida).recorde, true)
	conferir("e o açude acabou por hoje", [Pesca.estoque("acude", partida), Pesca.estoque("rio", partida)], [0, 3])
	partida.ano = 1880
	conferir("com chuva há mais", Pesca.estoque("acude", partida), 4)


# Joga a briga com uma regra simples: puxa quando a linha aguenta mais uma puxada, e nunca durante a corrida.
func lutar(forca: float, afobado: bool, dado: RandomNumberGenerator) -> String:
	var linha := {"tensao": 0.0, "metros": Pesca.LONGE}
	var corre := false
	var falta := 1.2
	var passo := 0.05
	var descanso := 0.0
	for i in 3000:
		falta -= passo
		descanso -= passo
		if falta <= 0:
			corre = not corre
			falta = dado.randf_range(0.8, 1.5) if corre else dado.randf_range(1.4, 2.6) / forca
		var puxa: bool = descanso <= 0 and (afobado or not corre and linha.tensao + Pesca.PUXADA * forca < 0.9)
		if puxa:
			descanso = 0.18  # ninguém aperta mais depressa que isto
		var fim := Pesca.brigar(linha, forca, corre, puxa, passo)
		if fim:
			segundos += i * passo
			return fim
	return "nunca acabou"


func testar_linha() -> void:
	var dado := RandomNumberGenerator.new()
	dado.seed = 11
	for peixe: String in Pesca.PEIXES:
		var forca: float = Pesca.PEIXES[peixe].forca
		var com_calma := 0
		var com_pressa := 0
		segundos = 0.0
		for i in 200:
			com_calma += int(lutar(forca, false, dado) == "pegou")
		var media := segundos / 200
		for i in 200:
			com_pressa += int(lutar(forca, true, dado) == "pegou")
		conferir("%s: com calma se pega (%d de 200), com pressa menos (%d), em %d segundos" % [peixe, com_calma, com_pressa, roundi(media)],
			com_calma >= 190 and media < 45 and (com_pressa <= 20 or forca <= 0.75), true)
	var linha := {"tensao": 0.0, "metros": Pesca.LONGE}
	var fim := ""
	for i in 2000:
		if fim == "":
			fim = Pesca.brigar(linha, 1.0, false, false, 0.05)
	conferir("quem não puxa perde o peixe", fim, "escapou")


func testar_caca() -> void:
	conferir("todo rastro começa em chão livre", Caca.RASTROS.filter(func(onde: Vector3) -> bool: return not Lugares.livre(onde)), [] as Array[Vector3])
	var iguais := 0
	var sem_saida := 0
	for dia in range(1, 400):
		var lista := Caca.rastros_de(dia)
		iguais += int(lista[0].onde == lista[1].onde)
		for rastro in lista:
			if Caca.direcao(rastro, dia) == Vector3.ZERO:
				sem_saida += 1
				print("sem saída: ", dia, " ", rastro.onde)
	conferir("os dois rastros do dia nunca são o mesmo", iguais, 0)
	conferir("todo rastro tem para onde ir", sem_saida, 0)
	conferir("parado, ele não se assusta nem olhando", Caca.assusta(3.0, 0.0, true, "prea", 1), false)
	conferir("andando enquanto ele olha, sim", Caca.assusta(3.0, 3.0, true, "prea", 1), true)
	conferir("andando enquanto ele come, não", Caca.assusta(3.0, 3.0, false, "prea", 1), false)
	conferir("correndo, sempre", Caca.assusta(8.0, 6.0, false, "prea", 1), true)
	conferir("quem entende de bicho chega mais perto", [Caca.assusta(8.0, 3.0, true, "prea", 1), Caca.assusta(8.0, 3.0, true, "prea", 3)], [true, false])
	var partida := nova_partida()
	partida.dia = 10
	for i in 4:
		conferir("até quatro na semana, o mato deixa", Caca.levar("moco", partida), false)
	conferir("o quinto fecha o mato", [Caca.levar("moco", partida), Caca.fechado(partida), Oficio.quanto_tem("caca", partida)], [true, true, 10])
	partida.dia = 14
	conferir("três dias depois ele abre", Caca.fechado(partida), false)
	var rastro := Caca.rastros_de(14)[0]
	conferir("uma arapuca por vez", [Caca.armar(rastro, partida), Caca.armar(rastro, partida)], [true, false])
	var pegou := 0
	for dia in 1000:
		partida.dia = dia
		partida.campo.caca.arapuca.pegou = false
		Caca.amanhecer(partida)
		pegou += int(partida.campo.caca.arapuca.pegou)
	# Os cinco mocós ensinaram: no nível 2 a chance é 58%. O desvio é a raiz de 1000 x 0,58 x 0,42, uns 16.
	conferir("ela pega 58% das noites no nível 2 ("+str(pegou)+" em 1000)", [partida.nivel("animais"), absi(pegou - 580) < 48], [2, true])


func testar_boiada() -> void:
	conferir("o caminho começa no curral e acaba no açude", [Gado.ponto(0), Gado.ponto(Gado.comprimento()).distance_to(Gado.CAMINHO[-1]) < 0.01], [Gado.CAMINHO[0], true])
	var salto := 0.0
	for i in 1200:
		salto = maxf(salto, Gado.ponto(i * 0.1).distance_to(Gado.ponto((i + 1) * 0.1)))
	conferir("andar dez centímetros nunca pula", salto < 0.11, true)
	conferir("de manhã vão, ao meio-dia bebem, à tarde voltam e de noite dormem",
		[7.5, 12.4, 16.0, 20.0, 3.0].map(func(hora: float) -> String: return Gado.rumo(hora).faz), ["indo", "bebendo", "voltando", "dormindo", "dormindo"])
	conferir("o bezerro nunca some dentro do caminho nem da água", Gado.SUMIDOUROS.all(func(onde: Vector3) -> bool: return Lugares.LISTA.acude.centro.distance_to(onde) > 12.0), true)
	var partida := nova_partida()
	partida.dia = 8
	conferir("no dia 8 some um bezerro", Gado.acaso(partida), "bezerro")
	Gado.trazer_bezerro(partida)
	conferir("quem traz ganha cinco moedas e honra, e o caso acaba", [partida.dinheiro, partida.honra, Gado.acaso(partida)], [15, 3, ""])
	partida.dia = 11
	partida.mala.ervas = 1
	Gado.tratar_vaca("erva", partida)
	conferir("o chá gasta a erva", [partida.mala.ervas, partida.campo.gado.vaca], [0, "erva"])
	conferir("com sorte ela sara, e o coronel paga", [Gado.amanhecer(partida, 0.1), partida.dinheiro, partida.campo.gado.vaca], [["vaca_sarou"] as Array[String], 21, ""])
	partida.campo.gado.vaca = "erva"
	conferir("sem sorte, não", Gado.amanhecer(partida, 0.9), ["vaca_piorou"] as Array[String])
	partida.feito_hoje.clear()
	Gado.tratar_vaca("tonico", partida)
	conferir("tônico não cura vaca nem com sorte", [partida.mala.garrafas, Gado.amanhecer(partida, 0.0)], [1, ["vaca_tonico"] as Array[String]])


func testar_guardar() -> void:
	var partida := nova_partida()
	partida.arquivo = "user://teste_campo/partida.save"
	Roca.semear(partida.campo.roca, 2, "milho", false)
	partida.campo.pesca.vara = true
	Caca.armar(Caca.rastros_de(1)[0], partida)
	partida.guardar()
	var outra := nova_partida()
	outra.arquivo = partida.arquivo
	conferir("guardar e abrir traz a roça, a vara e a arapuca de volta", [outra.carregar(), outra.campo], [true, partida.campo])
	# Uma partida guardada antes desta versão não tem o campo "campo".
	var antiga := FileAccess.open(partida.arquivo, FileAccess.WRITE)
	antiga.store_var({"dia": 9, "dinheiro": 3})
	antiga.close()
	conferir("partida antiga ganha uma roça nova", [outra.carregar(), outra.dia, outra.campo], [true, 9, Partida.campo_novo()])


func testar_textos() -> void:
	var campo := ler("campo")
	conferir("toda planta tem nome", campo.plantas.keys(), Roca.PLANTAS.keys())
	conferir("e quem falta tem uma pista", Roca.QUEM_TRAZ.keys().filter(func(id: String) -> bool: return not campo.plantas[id].has("falta") or not campo.avisos.has("semente_" + id)), [])
	conferir("todo peixe tem nome", campo.pesca.peixes.keys(), Pesca.PEIXES.keys())
	conferir("todo bicho tem nome", campo.caca.bichos.keys(), Caca.BICHOS.keys())
	conferir("todo sumidouro tem descrição", campo.gado.onde.size(), Gado.SUMIDOUROS.size())
	var propriedade := ler("propriedade")
	conferir("tudo o que se colhe tem nome na despensa", propriedade.colheitas.keys(), Oficio.COLHEITAS.keys())
	conferir("o que a roça dá existe na despensa", Roca.PLANTAS.values().filter(func(regra: Dictionary) -> bool:
		return not (regra.vira == "ervas" or regra.vira in Oficio.INSUMOS or Oficio.COLHEITAS.has(regra.vira))), [])
	conferir("o degrau de amizade existe", Roca.QUEM_TRAZ.mastruz.amigo[1] in Convivio.DEGRAUS, true)
