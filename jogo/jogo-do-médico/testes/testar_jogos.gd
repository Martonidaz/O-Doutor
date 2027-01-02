extends SceneTree
# Confere as regras do xadrez, da bisca, do dominó, das lojas e da festa, sem abrir a vila.
#   godot --headless --path . --script res://testes/testar_jogos.gd

const Xadrez = preload("res://regras/xadrez.gd")
const Bisca = preload("res://regras/bisca.gd")
const Domino = preload("res://regras/domino.gd")
const Comercio = preload("res://regras/comercio.gd")
const Mesas = preload("res://regras/mesas.gd")
const Festa = preload("res://regras/festa.gd")
const Calendario = preload("res://regras/calendario.gd")
const RegrasPartida = preload("res://regras/partida.gd")

var falhas := 0
var dado := RandomNumberGenerator.new()


func _init() -> void:
	dado.seed = 7
	testar_lances()
	testar_fins()
	testar_adversario()
	testar_bisca()
	testar_domino()
	testar_lojas()
	testar_efeitos()
	testar_mesas()
	testar_festa()
	testar_vozes()
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func conferir(nome: String, veio: Variant, esperado: Variant) -> void:
	if veio == esperado:
		print("ok      ", nome)
	else:
		falhas += 1
		print("FALHOU  %s: veio %s, esperado %s" % [nome, veio, esperado])


# Conta todas as partidas possíveis de tantos meio-lances. Os totais certos são conhecidos no
# mundo do xadrez (chamam-se "perft"): um lance ilegal ou esquecido muda o número.
func contar(jogo: RefCounted, fundo: int) -> int:
	var opcoes: Array = jogo.lances()
	if fundo == 1:
		return opcoes.size()
	var total := 0
	for lance: Array in opcoes:
		var depois: RefCounted = jogo.copia()
		depois.mover(lance)
		total += contar(depois, fundo - 1)
	return total


func testar_lances() -> void:
	conferir("do começo: 20 lances, 400 pares, 8902 trios", [contar(Xadrez.nova(), 1), contar(Xadrez.nova(), 2), contar(Xadrez.nova(), 3)], [20, 400, 8902])
	# Posições clássicas de teste, cheias de roque, promoção e tomada de passagem.
	for caso: Array in [
			["r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1", [48, 2039]],
			["8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - - 0 1", [14, 191, 2812]],
			["r3k2r/Pppp1ppp/1b3nbN/nP6/BBP1P3/q4N2/Pp1P2PP/R2Q1RK1 w kq - 0 1", [6, 264]],
			["rnbq1k1r/pp1Pbppp/2p5/8/2B5/8/PPP1NnPP/RNBQK2R w KQ - 1 8", [44, 1486]]]:
		var veio := []
		for n in caso[1].size():
			veio.append(contar(Xadrez.de_texto(caso[0]), n + 1))
		conferir("posição de teste " + caso[0].left(16), veio, caso[1])


func testar_fins() -> void:
	var pastor := Xadrez.nova()
	for lance: Array in [[52, 36], [12, 28], [59, 31], [1, 18], [61, 34], [6, 21], [31, 13]]:
		pastor.jogar(lance + [0])
	conferir("o mate do pastor é mate", [pastor.fim(), pastor.vez], ["mate", -1])
	conferir("rei afogado é empate", Xadrez.de_texto("7k/5Q2/6K1/8/8/8/8/8 b - - 0 1").fim(), "empate")
	conferir("rei contra rei é empate", Xadrez.de_texto("7k/8/6K1/8/8/8/8/8 w - - 0 1").fim(), "empate")
	var volta := Xadrez.nova()
	for i in 2:
		for lance: Array in [[62, 45], [6, 21], [45, 62], [21, 6]]:
			volta.jogar(lance + [0])
	conferir("a mesma posição três vezes é empate", volta.fim(), "empate")


func testar_adversario() -> void:
	var torre := Xadrez.de_texto("6k1/5ppp/8/8/8/8/8/R5K1 w - - 0 1")
	conferir("vê o mate em um", torre.pensar(2, 0.0, dado), [56, 0, 0])
	var em_dois := Xadrez.de_texto("7k/8/8/8/8/8/R7/1R4K1 w - - 0 1")
	for i in 3:
		em_dois.jogar(em_dois.pensar(3, 0.0, dado))
		if em_dois.fim() == "mate":
			break
	conferir("com duas torres, dá mate em dois", em_dois.fim(), "mate")
	var isca := Xadrez.de_texto("4k3/8/2p5/3p4/8/8/8/3QK3 w - - 0 1")
	conferir("não troca a dama por um peão defendido", isca.pensar(1, 0.0, dado) == [59, 27, 0], false)
	var antes := Time.get_ticks_msec()
	Xadrez.nova().pensar(3, 0.0, dado, 2500)
	print("        três lances adiante, em %d ms" % (Time.get_ticks_msec() - antes))
	# Uma partida inteira entre os dois níveis: o que pensa mais tem de ganhar do que joga à toa.
	var jogo := Xadrez.nova()
	var lances := 0
	while jogo.fim() == "" and lances < 160:
		jogo.jogar(jogo.pensar(2, 0.0 if jogo.vez == 1 else 1.0, dado))
		lances += 1
	conferir("quem calcula ganha de quem joga à toa (%d lances)" % lances, [jogo.fim(), jogo.vez], ["mate", -1])


func testar_bisca() -> void:
	conferir("o baralho tem 120 pontos", range(40).reduce(func(soma: int, carta: int) -> int: return soma + Bisca.vale(carta), 0), Bisca.TOTAL)
	conferir("no mesmo naipe ganha a mais forte", [Bisca.ganha(9, 8, 3), Bisca.ganha(0, 1, 3)], [true, false])
	conferir("o trunfo corta, e outro naipe não", [Bisca.ganha(30, 9, 3), Bisca.ganha(19, 0, 3)], [true, false])
	var vitorias := 0
	var certas := true
	for n in 200:
		var jogo := Bisca.nova(dado, n % 2)
		var vazas := 0
		while not jogo.acabou():
			jogo.jogar(jogo.escolher(1.0 if jogo.vez == 0 else 0.0, dado))
			if jogo.mesa_cheia():
				jogo.recolher()
				vazas += 1
		certas = certas and vazas == 20 and jogo.pontos[0] + jogo.pontos[1] == Bisca.TOTAL and jogo.monte.is_empty()
		vitorias += 1 if jogo.resultado() < 0 else 0
	conferir("200 partidas: sempre 20 vazas e 120 pontos", certas, true)
	conferir("quem pensa ganha de quem joga à toa na maioria (%d de 200)" % vitorias, vitorias > 130, true)


func testar_domino() -> void:
	conferir("são 28 pedras", Domino.todas().size(), 28)
	var vitorias := 0
	var certas := true
	for n in 200:
		var jogo := Domino.nova(dado)
		while not jogo.acabou():
			while not jogo.pode_jogar(jogo.vez) and not jogo.monte.is_empty():
				jogo.comprar()
			var jogada: Array = jogo.escolher(1.0 if jogo.vez == 0 else 0.0, dado)
			if jogada.is_empty():
				jogo.passar()
			else:
				jogo.jogar(jogada[0], jogada[1])
		for i in range(1, jogo.mesa.size()):
			certas = certas and jogo.mesa[i - 1].y == jogo.mesa[i].x
		certas = certas and jogo.mesa.size() + jogo.monte.size() + jogo.maos[0].size() + jogo.maos[1].size() == 28
		vitorias += 1 if jogo.resultado() < 0 else 0
	conferir("200 partidas: toda pedra encaixa e nenhuma some", certas, true)
	conferir("quem pensa ganha mais vezes (%d de 200)" % vitorias, vitorias > 105, true)


func ler(nome: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://textos/%s.json" % nome))


func nova_partida(moedas := 100) -> Node:
	var partida: Node = RegrasPartida.new()
	partida.dinheiro = moedas
	partida.dado.seed = 5
	return partida


func testar_lojas() -> void:
	var textos := ler("comercio")
	conferir("toda loja tem nome e fala", textos.lojas.keys(), textos.lojas.keys().filter(func(id: String) -> bool: return Comercio.LOJAS.has(id)))
	conferir("e nenhuma ficou sem texto", Comercio.LOJAS.keys().filter(func(id: String) -> bool: return not textos.lojas.has(id)), [])
	conferir("toda mercadoria tem nome", Comercio.ITENS.keys().filter(func(item: String) -> bool: return not textos.itens.has(item)), [])
	var a_venda: Array = []
	for loja: Dictionary in Comercio.LOJAS.values():
		a_venda += loja.itens
	conferir("toda mercadoria está em alguma loja, e toda loja vende o que existe", [
		Comercio.ITENS.keys().filter(func(item: String) -> bool: return not item in a_venda),
		a_venda.filter(func(item: String) -> bool: return not Comercio.ITENS.has(item))], [[], []])
	var partida := nova_partida(3)
	conferir("sem dinheiro não se compra", Comercio.comprar("almofariz", "ferraria", partida), false)
	partida.dinheiro = 40
	conferir("o almofariz custa 18", [Comercio.comprar("almofariz", "ferraria", partida), partida.dinheiro], [true, 22])
	conferir("e não se compra duas vezes", Comercio.comprar("almofariz", "ferraria", partida), false)
	Comercio.comprar("enxada", "ferraria", partida)
	conferir("a enxada é uma por dia, e vale honra", [partida.honra, Comercio.situacao("enxada", partida)], [3, "hoje"])
	partida.vida = 50
	Comercio.comprar("cuscuz", "bodega", partida)
	conferir("o cuscuz devolve 12 de vida", partida.vida, 62)
	partida.feito_hoje.append("pechincha_sim_bodega")
	var carne: int = Comercio.cheio("carne_de_sol", partida)
	conferir("quem pechincha paga 20% a menos, e nunca zero", [Comercio.preco("carne_de_sol", "bodega", partida), Comercio.preco("cafe", "bodega", partida)], [floori(carne * 0.8), 1])
	conferir("a pechincha vale numa loja só", Comercio.preco("carne_de_sol", "armazem", partida), carne)
	partida.mala.ervas = 1
	conferir("vender a erva rende 2", [Comercio.vender_erva(partida), Comercio.vender_erva(partida), partida.mala.ervas], [true, false, 0])
	partida.free()


# O que cada compra muda nas contas do jogo, comparado com quem não tem nada.
func testar_efeitos() -> void:
	var sem := nova_partida()
	var com := nova_partida()
	com.itens.append_array(["almofariz", "balanca", "caderneta", "rede", "relogio"] as Array[String])
	conferir("a balança tira 1 moeda do remédio", sem.custo_do_remedio("quinino") - com.custo_do_remedio("quinino"), 1)
	conferir("a caderneta dá uma pergunta a mais", com.perguntas_por_consulta() - sem.perguntas_por_consulta(), 1)
	conferir("o relógio convence 5 a mais", com.chance_de_convencer() - sem.chance_de_convencer(), 5)
	for partida: Node in [sem, com]:
		partida.mala.ervas = 5
		partida.preparar("dose")
	conferir("o almofariz rende uma dose a mais", com.mala.doses - sem.mala.doses, 1)
	sem.free()
	com.free()


func testar_mesas() -> void:
	var partida := nova_partida()
	conferir("ganhar paga a aposta e corre a vila", [Mesas.fechar_a_conta("praca", 1, 5, false, partida), partida.dinheiro, partida.jogos.praca.ganhas], ["ganhou", 105, 1])
	conferir("perder cobra", [Mesas.fechar_a_conta("praca", -1, 5, false, partida), partida.dinheiro], ["perdeu", 100])
	conferir("depois de duas apostas, só por amizade", Mesas.aposta_hoje("praca", partida), false)
	conferir("o rival aprende com quem ganha dele", Mesas.descuido("praca", partida) < Mesas.LISTA.praca.descuido, true)
	# Muitas vezes com o baralho marcado: perto de 25 em cada 100 são descobertas.
	var apanhado := 0
	for n in 4000:
		partida.itens.append("baralho_marcado")
		partida.feito_hoje.clear()
		apanhado += int(Mesas.fechar_a_conta("bodega", 1, 0, true, partida) == "apanhado")
	conferir("a trapaça é descoberta uma vez em quatro (%d de 4000)" % apanhado, absi(apanhado - 1000) < 110, true)
	var textos := ler("jogos")
	conferir("toda mesa tem fala", Mesas.LISTA.keys().filter(func(id: String) -> bool: return not textos.mesas.has(id)), [])
	partida.free()


func testar_festa() -> void:
	var fora_de_junho := Calendario.ler("1878-03-10")
	conferir("fora de junho, de seis em seis dias", range(1, 20).filter(func(dia: int) -> bool: return Festa.e_noite(dia, fora_de_junho, "seca", false)), [4, 10, 16])
	conferir("com chuva ou com peste não há festa", [Festa.e_noite(4, fora_de_junho, "chuva", false), Festa.e_noite(4, fora_de_junho, "seca", true)], [false, false])
	conferir("em junho, do dia 12 ao 29", [11, 12, 24, 29, 30].map(func(dia: int) -> bool: return Festa.e_noite(1, Calendario.ler("1885-06-%02d" % dia), "verde", false)), [false, true, true, true, false])
	conferir("cada noite tem o seu santo", [13, 24, 29, 20].map(func(dia: int) -> String: return Festa.santo(Calendario.ler("1885-06-%02d" % dia))), ["antonio", "joao", "pedro", "junho"])
	conferir("cada tombo deixa o pau mais fácil, até 75%", [Festa.chance_no_pau(0), Festa.chance_no_pau(3), Festa.chance_no_pau(50)], [12, 39, 75])
	var textos := ler("festa")
	for casamento: Dictionary in textos.casamentos:
		for passo: Dictionary in casamento.passos:
			for resposta: Dictionary in passo.respostas:
				var quem: String = resposta.get("quem", passo.quem)
				if not textos.elenco.has(quem) or resposta.fim == "":
					conferir("toda resposta do casamento tem quem fale", resposta.texto, "")
	conferir("duas festas seguidas têm casamentos diferentes", Festa.roteiro(textos, 4).titulo != Festa.roteiro(textos, 10).titulo, true)


func testar_vozes() -> void:
	var mudos: Array = []
	var ouvir := func(quem: String, frase: String) -> void:
		if not ResourceLoader.exists("res://som/falas/%s.ogg" % (quem + "|" + frase).md5_text()):
			mudos.append(quem + ": " + frase)
	for loja: Dictionary in ler("comercio").lojas.values():
		for frase: String in loja.falas + loja.levou + ([loja.sim, loja.nao] if loja.sim else []):
			ouvir.call(loja.dono, frase)
	for loja: String in ["marcenaria", "coletoria"]:
		for frase: String in ler("propriedade")[loja].falas.values():
			ouvir.call(ler("comercio").lojas[loja].dono, frase)
	for mesa: Dictionary in ler("jogos").mesas.values():
		for frase: String in mesa.falas + mesa.conversa + [mesa.ganhou, mesa.perdeu, mesa.empatou]:
			ouvir.call(mesa.rival, frase)
	var festa := ler("festa")
	for grito: String in festa.quadrilha:
		ouvir.call(festa.marcador, grito)
	for casamento: Dictionary in festa.casamentos:
		for passo: Dictionary in casamento.passos:
			ouvir.call(festa.elenco[passo.quem].nome, passo.fala)
			for resposta: Dictionary in passo.respostas:
				ouvir.call(festa.elenco[resposta.get("quem", passo.quem)].nome, resposta.fim)
	conferir("quem vende, joga e casa tem voz gravada", mudos, [])
