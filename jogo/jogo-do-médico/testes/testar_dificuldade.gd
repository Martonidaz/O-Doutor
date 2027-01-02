extends SceneTree
# Confere a dificuldade de cada pessoa e de cada bicho, sem abrir a vila.
#   godot --headless --path . --script res://testes/testar_dificuldade.gd
# No fim, escreve uma tabela com quem é mais fácil e mais difícil em cada coisa.

const Partida = preload("res://regras/partida.gd")
const Dificuldade = preload("res://regras/dificuldade.gd")
const Briga = preload("res://regras/briga.gd")
const Feras = preload("res://regras/feras.gd")
const Despojos = preload("res://regras/despojos.gd")
const Oficio = preload("res://regras/oficio.gd")

var falhas := 0


func _init() -> void:
	testar_lista()
	testar_estilos()
	testar_estranhos()
	testar_conversa()
	testar_bolso()
	testar_portes()
	testar_bicho_que_ouve()
	testar_textos()
	tabela()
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


func testar_lista() -> void:
	var errados: Array = []
	for id: String in Dificuldade.GENTE:
		var ficha: Dictionary = Dificuldade.GENTE[id]
		if not ficha.has_all(["luta", "forca", "bolso"] + Dificuldade.JEITOS) or not Dificuldade.ESTILOS.has(ficha.luta) \
				or Dificuldade.JEITOS.any(func(jeito: String) -> bool: return absi(ficha[jeito]) > 25) \
				or ficha.bolso.x < 0 or ficha.bolso.x > ficha.bolso.y:
			errados.append(id)
	conferir("toda ficha está inteira, e ninguém resiste mais que 25 pontos", errados, [])
	# O nome inteiro de cada id, para achar um id escrito errado e quem ficou sem ficha.
	var aparencias := ler("aparencias")
	var nomes: Array = Dificuldade.GENTE.keys().map(func(id: String) -> String: return aparencias.apelidos.get(id, id))
	conferir("toda pessoa com cara própria tem dificuldade própria", aparencias.pessoas.keys().filter(func(nome: String) -> bool: return not nome in nomes), [])
	var outros: Array = ler("acasos").bebados.keys() + ler("rixas").valentes.lista.map(func(v: Dictionary) -> String: return v.id) + ler("rixas").gente.keys()
	conferir("e também os bêbados, os valentes e quem tem fala de briga", outros.filter(func(id: String) -> bool: return not Dificuldade.GENTE.has(id)), [])
	# O estilo da animação e o dos números têm de ser o mesmo.
	if FileAccess.file_exists("res://textos/tracos.json"):
		var tracos := ler("tracos")
		conferir("quem se mexe como touro bate como touro", Dificuldade.GENTE.keys().filter(func(id: String) -> bool:
			var nome: String = aparencias.apelidos.get(id, id)
			return tracos.has(nome) and tracos[nome].get("luta", "") != Dificuldade.GENTE[id].luta), [])
	# Ninguém é igual a ninguém: o estilo, a força, os quatro jeitos e o bolso, juntos.
	var vistas := {}
	for id: String in Dificuldade.GENTE:
		var tudo := str(Dificuldade.GENTE[id])
		vistas[tudo] = vistas.get(tudo, []) + [id]
	conferir("só se repete quem é a mesma pessoa ou a mesma idade", vistas.values().filter(func(quem: Array) -> bool: return quem.size() > 1),
		[["Teresa, aos doze anos", "Bento, aos doze anos"]])


func testar_estilos() -> void:
	var touro := Dificuldade.briga({"luta": "touro", "forca": 0})
	var galo := Dificuldade.briga({"luta": "galo", "forca": 0})
	conferir("o touro bate mais forte e mais devagar que o galo", [touro.dano > galo.dano, touro.espera > galo.espera, touro.vida > galo.vida], [true, true, true])
	conferir("a força soma na vida e no dano", [Dificuldade.briga({"luta": "murro", "forca": 3}).vida, snappedf(Dificuldade.briga({"luta": "murro", "forca": 3}).dano, 0.01)], [3, 1.3])
	conferir("quem está doente luta pior", [Dificuldade.briga({"luta": "murro", "forca": 0}, 1.0).vida, snappedf(Dificuldade.briga({"luta": "murro", "forca": 0}, 1.0).dano, 0.01)], [-2, 0.6])
	conferir("ninguém cai com um golpe só", Dificuldade.vida(3, {"luta": "moleque", "forca": -1}, 1.0), 2)
	conferir("sempre dá tempo de levantar a guarda", Dificuldade.ESTILOS.values().all(func(e: Dictionary) -> bool: return e.preparo > Briga.APARAR), true)
	# O médico corre a 6 metros por segundo, e sempre pode fugir de quem é mais forte.
	conferir("ninguém corre mais que o médico", Dificuldade.ESTILOS.values().all(func(e: Dictionary) -> bool: return 4.4 * e.passo < 6.0), true)


func testar_estranhos() -> void:
	conferir("o mesmo nome tem sempre a mesma ficha", Dificuldade.de("Seu Fulano de Tal"), Dificuldade.de("Seu Fulano de Tal"))
	conferir("sem nome, a conta não muda", Dificuldade.resiste(Dificuldade.de(""), "intimidar"), 0)
	var soma := 0.0
	var fichas := {}
	for i in 1000:
		var ficha := Dificuldade.de_estranho(i)
		soma += ficha.intimidar
		fichas[str(ficha)] = true
		if absi(ficha.intimidar) > Dificuldade.ESTRANHO or ficha.forca < -1 or ficha.forca > 2:
			conferir("estranho %d" % i, ficha, {})
	conferir("mil estranhos são diferentes (%d fichas)" % fichas.size(), fichas.size() > 950, true)
	# Números de -10 a 10, todos com a mesma sorte: a média de mil fica perto de zero (desvio de 6,06 ÷ √1000 = 0,19).
	conferir("e, na média, nem fáceis nem difíceis (%.2f)" % (soma / 1000), absf(soma / 1000) < 0.8, true)
	conferir("jagunço não briga feito menino", range(200).all(func(i: int) -> bool: return Dificuldade.de_estranho(i, "frio").luta in Dificuldade.ESTILOS_DO_HUMOR.frio), true)


func testar_conversa() -> void:
	var partida := nova_partida()
	conferir("sem nome, a chance é a de antes", [partida.chance_de_convencer(), partida.chance_de_intimidar()], [45, 25])
	conferir("Florêncio cede, Hermengarda não", [partida.chance_do_jeito("convencer", "Florencio"), partida.chance_do_jeito("convencer", "Hermengarda")], [57, 27])
	conferir("os dois também são diferentes no medo", [partida.chance_do_jeito("intimidar", "Florencio"), partida.chance_do_jeito("intimidar", "Hermengarda")], [39, 5])
	conferir("o botão mostra a chance que vale", partida.chance_escrita({}, "Florencio"), "     (convencer: 57%)")
	conferir("no meio da briga, cada um pesa o seu", [partida.chance_na_briga("persuadir", "bravo", false, Dificuldade.de("Juca")), partida.chance_na_briga("persuadir", "bravo", false, Dificuldade.de("canhao"))], [40, 12])
	conferir("pedir desculpa é um modo de persuadir", Dificuldade.resiste(Dificuldade.de("Elias"), "desculpar"), Dificuldade.resiste(Dificuldade.de("Elias"), "persuadir"))
	# Mil tentativas com cada um: a frequência tem de ficar perto da chance escrita.
	for id: String in ["Florencio", "Hermengarda"]:
		var deu := 0
		for i in 1000:
			partida.pontos.oratoria = 0
			deu += int(partida.convencer(id))
		partida.pontos.oratoria = 0
		conferir("%s: a chance do botão é a que vale (%d de 1000)" % [id, deu], absi(deu - 10 * partida.chance_de_convencer(id)) < 60, true)
	partida.free()


func testar_bolso() -> void:
	var partida := nova_partida()
	var aceita: Array = Oficio.INSUMOS + Oficio.tudo() + ["ervas"]
	conferir("tudo o que se leva no bolso se usa ou se vende", Dificuldade.GENTE.keys().filter(func(id: String) -> bool:
		return not Dificuldade.GENTE[id].get("leva", {}).keys().all(func(coisa: String) -> bool: return coisa in aceita)), [])
	partida.dinheiro = 0
	var achou := Dificuldade.esvaziar(Dificuldade.de("Hermengarda"), partida)
	conferir("o bolso de Hermengarda é fundo", [partida.dinheiro >= 14, partida.dinheiro <= 28, achou.moedas == partida.dinheiro], [true, true, true])
	var ervas: int = partida.mala.ervas
	Dificuldade.esvaziar(Dificuldade.de("Zefa"), partida)
	conferir("o de Zefa tem erva", partida.mala.ervas, ervas + 2)
	conferir("antes do roubo há o que levar", Dificuldade.tem_no_bolso("Zefa", partida), true)
	partida.cometer("roubo", "Zefa", false)
	conferir("depois, não", Dificuldade.tem_no_bolso("Zefa", partida), false)
	partida.dia += partida.Crimes.DIAS_ENTRE_ROUBOS
	conferir("em dez dias ela junta outra vez", Dificuldade.tem_no_bolso("Zefa", partida), true)
	partida.free()


func testar_portes() -> void:
	conferir("o porte sai do nome, e não muda", Feras.porte_de("onca_do_mato"), Feras.porte_de("onca_do_mato"))
	var quantos := {}
	for i in 600:
		var porte := Feras.porte_de("bicho_%d" % i)
		quantos[porte] = quantos.get(porte, 0) + 1
	conferir("metade comum, um terço mirrado e um sexto grande %s" % quantos, [absi(quantos.comum - 300) < 60, absi(quantos.mirrado - 200) < 60, absi(quantos.grande - 100) < 50], [true, true, true])
	for tipo: String in Feras.LISTA:
		var vidas: Array = ["mirrado", "comum", "grande"].map(func(porte: String) -> int: return Feras.ficha(tipo, porte).vida)
		conferir("%s: o grande aguenta mais, e o mirrado, menos %s" % [tipo, vidas], vidas[0] < vidas[1] and vidas[1] < vidas[2] and vidas[0] > 0, true)
		conferir("%s: ninguém desiste antes de apanhar" % tipo, Feras.PORTES.keys().all(func(porte: String) -> bool: return Feras.ficha(tipo, porte).larga < Feras.ficha(tipo, porte).vida), true)
	conferir("a pintada grande morde com 33, e a mirrada, com 20", ["grande", "mirrado"].map(func(porte: String) -> int: return Feras.dano(26, porte)), [33, 20])
	conferir("porte nenhum tira mais do que o bicho tem", Despojos.PORTE.values().all(func(porte: Dictionary) -> bool:
		return porte.keys().all(func(bicho: String) -> bool:
			return porte[bicho].keys().all(func(coisa: String) -> bool: return porte[bicho][coisa] + int(Despojos.DEIXA[bicho].get(coisa, 0)) >= 0))), true)
	conferir("o caititu, pelos três portes", ["mirrado", "comum", "grande"].map(func(porte: String) -> Dictionary: return Despojos.de("caititu", porte)),
		[{"couro_de_caititu": 1, "caca": 1}, {"couro_de_caititu": 1, "caca": 2}, {"couro_de_caititu": 1, "caca": 4}])
	conferir("onça mirrada não tem dente que preste", Despojos.de("onca", "mirrado"), {"pele_de_onca": 1})


func testar_bicho_que_ouve() -> void:
	conferir("todo bicho que briga tem um jeito sem briga", Feras.LISTA.keys().filter(func(tipo: String) -> bool: return not Feras.CONVERSA.has(tipo)), [])
	conferir("cobra não escuta grito", [Feras.entende("cobra", "espantar"), Feras.chance("espantar", "cobra", "comum", 5)], [false, 0])
	conferir("o teiú corre de grito, a pintada não", [Feras.chance("espantar", "teiu", "comum", 1), Feras.chance("espantar", "pintada", "comum", 1)], [70, 20])
	# 50 da onça-parda + 8 × 2 níveis - 12 do porte + 30 ÷ 2 da garrucha + 20 do ferimento = 89.
	conferir("a soma inteira", Feras.chance("espantar", "onca", "grande", 3, 30, true), 89)
	conferir("arma não acalma ninguém", Feras.chance("acalmar", "onca", "comum", 1, 30), Feras.chance("acalmar", "onca", "comum", 1))
	conferir("nada é certo nem impossível", [Feras.chance("acalmar", "pintada", "grande", 1), Feras.chance("espantar", "teiu", "mirrado", 5, 30, true)], [5, 95])


func testar_textos() -> void:
	var briga: Dictionary = ler("perigo").briga
	conferir("todo estilo tem a sua dica", briga.estilos.keys(), Dificuldade.ESTILOS.keys())
	conferir("dar as costas continua sendo a última escolha", briga.depois[-1].texto, "Dar as costas e ir embora")
	var feras := ler("feras")
	conferir("todo porte tem nome", [feras.porte.keys(), feras.do_porte.keys()], [Feras.PORTES.keys(), Feras.PORTES.keys()])
	conferir("todo jeito tem o que dizer", [feras.conversa.jeitos.keys(), feras.conversa.sim.keys(), feras.conversa.nao.keys(), feras.conversa.nao_entende.keys()],
		[["espantar", "acalmar", "distrair"], ["espantar", "acalmar", "distrair"], ["espantar", "acalmar", "distrair"], ["espantar", "acalmar", "distrair"]])


# Quanto do médico cada um tira por segundo, em média: os golpes que dá vezes o que cada um dói, sem defesa nenhuma.
func por_segundo(ficha: Dictionary) -> float:
	var e := Dificuldade.briga(ficha)
	# Em média, cada golpe puxa "emenda" golpe a mais, que custa só 0,12 segundo de espera.
	var golpes: float = 1.0 + e.emenda + e.emenda * e.emenda
	return 11.0 * e.dano * golpes / (1.05 * e.espera + 0.12 * (golpes - 1.0) + e.preparo * golpes)


func tabela() -> void:
	var ids: Array = Dificuldade.GENTE.keys()
	print("\nBriga, do mais fácil ao mais difícil (vida e dano por segundo, sem defesa):")
	var nota := func(id: String) -> float: return Dificuldade.vida(4, Dificuldade.de(id)) * por_segundo(Dificuldade.de(id))
	ids.sort_custom(func(a: String, b: String) -> bool: return nota.call(a) < nota.call(b))
	for id: String in ids.slice(0, 4) + ids.slice(-4):
		print("  %-16s %-9s vida %d  dano %.1f" % [id, Dificuldade.de(id).luta, Dificuldade.vida(4, Dificuldade.de(id)), por_segundo(Dificuldade.de(id))])
	for jeito: String in Dificuldade.JEITOS:
		ids.sort_custom(func(a: String, b: String) -> bool: return Dificuldade.de(a)[jeito] < Dificuldade.de(b)[jeito])
		print("%-10s mais fácil: %s. Mais difícil: %s." % [jeito, ", ".join(ids.slice(0, 3)), ", ".join(ids.slice(-3))])
		var media: float = ids.reduce(func(soma: float, id: String) -> float: return soma + Dificuldade.de(id)[jeito], 0.0) / ids.size()
		print("           média da vila: %.1f" % media)
