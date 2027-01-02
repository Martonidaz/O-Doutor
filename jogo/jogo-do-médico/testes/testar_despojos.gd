extends SceneTree
# Confere as contas das peles, das escamas e do banco de couro, sem abrir a vila.
#   godot --headless --path . --script res://testes/testar_despojos.gd

const Partida = preload("res://regras/partida.gd")
const Oficio = preload("res://regras/oficio.gd")
const Despojos = preload("res://regras/despojos.gd")
const Comercio = preload("res://regras/comercio.gd")
const Feras = preload("res://regras/feras.gd")
const Caca = preload("res://regras/caca.gd")
const Pesca = preload("res://regras/pesca.gd")
const GuardaRoupa = preload("res://regras/guarda_roupa.gd")

var falhas := 0


func _init() -> void:
	testar_tabelas()
	testar_bichos()
	testar_peixes()
	testar_banco()
	testar_venda()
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


func testar_tabelas() -> void:
	var quem_cai: Array = Feras.LISTA.keys() + Despojos.FOLEGO.keys() + Caca.BICHOS.keys()
	conferir("todo bicho que cai deixa alguma coisa", quem_cai.filter(func(b: String) -> bool: return not Despojos.DEIXA.has(b)), [])
	conferir("e nenhum sobra na tabela", Despojos.DEIXA.keys().filter(func(b: String) -> bool: return not b in quem_cai), [])
	var aceita: Array = Oficio.INSUMOS + Oficio.tudo()
	var perdidas: Array = []
	for bicho: String in Despojos.DEIXA:
		perdidas += Despojos.DEIXA[bicho].keys().filter(func(coisa: String) -> bool: return not coisa in aceita)
	conferir("tudo o que o bicho deixa se vende ou se usa", perdidas, [])
	var de_onde: Array = ["escamas"]
	for bicho: String in Despojos.DEIXA:
		de_onde += Despojos.DEIXA[bicho].keys()
	conferir("todo couro sai de algum bicho", Oficio.DESPOJOS.keys().filter(func(coisa: String) -> bool: return not coisa in de_onde), [])
	conferir("peixe de escama é peixe que existe", Despojos.COM_ESCAMA.filter(func(p: String) -> bool: return not Pesca.PEIXES.has(p)), [])
	conferir("o que é para sempre existe na loja, e é de uma vez só", Oficio.OBRAS.values().filter(func(obra: Dictionary) -> bool:
		return obra.has("item") and Comercio.ITENS.get(obra.item, {}).get("vez") != "uma"), [])


func testar_bichos() -> void:
	var partida := nova_partida()
	var dinheiro: int = partida.dinheiro
	Despojos.levar("jacare", partida)
	conferir("o jacaré deixa couro e carne, e nenhuma moeda", [partida.despensa, partida.dinheiro], [{"couro_de_jacare": 1, "caca": 2}, dinheiro])
	Caca.levar("cutia", partida)
	conferir("a cutia soma com o que já havia", partida.despensa, {"couro_de_jacare": 1, "caca": 4, "couro_miudo": 1, "sebo": 1})
	partida = nova_partida()
	for i in 4:
		conferir("quatro veados na semana, o mato deixa", Caca.contar(partida), false)
	conferir("o quinto fecha o mato", [Caca.contar(partida), Caca.fechado(partida)], [true, true])


func testar_peixes() -> void:
	var partida := nova_partida()
	var veio := Pesca.levar({"peixe": "curimata", "kg": 2.0, "forca": 1.0}, "rio", partida)
	conferir("dois quilos de curimatã: três postas e três escamas", [veio.postas, veio.escamas, partida.despensa], [3, 3, {"peixe": 3, "escamas": 3}])
	veio = Pesca.levar({"peixe": "jundia", "kg": 2.0, "forca": 1.0}, "rio", partida)
	conferir("jundiá é de couro liso", [veio.escamas, partida.despensa.escamas], [0, 3])
	veio = Pesca.levar({"peixe": Pesca.BOTA, "kg": 1.0, "forca": 0.6}, "rio", partida)
	conferir("bota não tem escama", [veio.escamas, partida.despensa.escamas], [0, 3])


func testar_banco() -> void:
	var partida := nova_partida()
	conferir("sem couro não se faz nada", Oficio.OBRAS.keys().any(func(obra: String) -> bool: return Oficio.fazer(obra, partida)), false)
	partida.despensa = {"escamas": 4, "couro_de_jacare": 1}
	conferir("quatro escamas dão uma cola, na hora", [Oficio.fazer("cola", partida), partida.despensa.cola, partida.despensa.escamas], [true, 1, 0])
	conferir("a bolsa leva couro e cola, e curte dois dias", [Oficio.fazer("bolsa", partida), partida.despensa.cola, partida.descansando], [true, 0, [{"produto": "bolsa", "dia": partida.dia + 2}]])
	partida.dia += 2
	conferir("no dia certo a bolsa está na despensa", [Oficio.amanhecer(partida), partida.despensa.bolsa], [["bolsa"] as Array[String], 1])
	# O que se veste não vai para a despensa: fica com você.
	partida.despensa = {"couro_de_veado": 4, "correia": 2}
	conferir("o gibão leva dois couros e uma correia", [Oficio.fazer("gibao_de_veado", partida), partida.despensa], [true, {"couro_de_veado": 2, "correia": 1}])
	conferir("enquanto um curte, não se começa outro", Oficio.fazer("gibao_de_veado", partida), false)
	conferir("e ele ainda não está no baú", "gibao_de_veado" in GuardaRoupa.no_bau("roupa", partida), false)
	partida.dia += 3
	Oficio.amanhecer(partida)
	conferir("depois de três dias ele está no baú, e não na despensa", ["gibao_de_veado" in GuardaRoupa.no_bau("roupa", partida), partida.despensa.has("gibao_de_veado")], [true, false])
	conferir("quem já tem um não faz outro", Oficio.pode_fazer("gibao_de_veado", partida), false)
	# Comprou as botas enquanto as de casa curtiam.
	partida.despensa = {"couro_de_caititu": 2, "cola": 1}
	Oficio.fazer("botas", partida)
	partida.itens.append("botas")
	partida.dia += 2
	Oficio.amanhecer(partida)
	conferir("ninguém fica com dois pares", partida.itens.count("botas"), 1)
	partida.despensa = {"dente": 1, "correia": 1}
	conferir("o cordão fica pronto na hora", [Oficio.fazer("dente_no_cordao", partida), "dente" in GuardaRoupa.no_bau("pescoco", partida)], [true, true])


func testar_venda() -> void:
	var partida := nova_partida()
	partida.dinheiro = 0
	partida.despensa = {"pele_de_onca": 2}
	Oficio.vender("pele_de_onca", partida)
	Oficio.vender("pele_de_onca", partida)
	conferir("a segunda pele do dia vale 85% da primeira", partida.dinheiro, 15 + 13)
	# Trabalhar tem que render mais que vender cru, e não pode render uma fortuna.
	var fora: Array = []
	for obra: String in Oficio.OBRAS:
		if Oficio.OBRAS[obra].has("item"):
			continue
		var cru := 0
		for coisa: String in Oficio.OBRAS[obra].leva:
			cru += Oficio.regra(coisa).preco * Oficio.OBRAS[obra].leva[coisa]
		if Oficio.OBRAS[obra].preco <= cru or Oficio.OBRAS[obra].preco > cru * 2.5:
			fora.append(obra)
	conferir("toda obra vale mais que o couro cru, e até duas vezes e meia", fora, [])
	conferir("o que é seu para sempre não aparece na venda", Oficio.tudo().filter(func(coisa: String) -> bool: return Oficio.regra(coisa).has("item") or not Oficio.regra(coisa).has("preco")), [])


func testar_textos() -> void:
	var t: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/propriedade.json"))
	conferir("couro e obra têm nome", [t.despojos.keys(), t.obras.keys()], [Oficio.DESPOJOS.keys(), Oficio.OBRAS.keys()])
	var usados: Array = []
	for bicho: String in Despojos.DEIXA:
		usados += Despojos.DEIXA[bicho].keys()
	for obra: Dictionary in Oficio.OBRAS.values():
		usados += obra.leva.keys()
	conferir("tudo o que aparece numa lista tem nome curto", usados.filter(func(coisa: String) -> bool: return not t.insumos.has(coisa)), [])
	var feras: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/feras.json"))
	conferir("todo bicho que cai tem nome", (Feras.LISTA.keys() + Despojos.FOLEGO.keys()).filter(func(b: String) -> bool: return not feras.nomes.has(b)), [])
