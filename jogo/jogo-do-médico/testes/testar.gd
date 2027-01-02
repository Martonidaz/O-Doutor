extends SceneTree
# Roda todos os testes sem abrir janela:
#   godot --headless --path . --script res://testes/testar.gd
# Sai com código 0 se tudo passou e 1 se algo falhou.

const Folclore = preload("res://regras/folclore.gd")
const Assombros = preload("res://regras/assombros.gd")
const Convivio = preload("res://regras/convivio.gd")
const Prosa = preload("res://regras/prosa.gd")
const Doencas = preload("res://regras/doencas.gd")
const Movimento = preload("res://regras/movimento.gd")
const Encenacao = preload("res://vila/encenacao.gd")
const Diario = preload("res://registro/diario.gd")
const RegrasPartida = preload("res://regras/partida.gd")
const Tempo = preload("res://regras/tempo.gd")
const Vista = preload("res://regras/vista.gd")
const Historia = preload("res://regras/historia.gd")
const Som = preload("res://som/som.gd")
const Trilha = preload("res://regras/trilha.gd")
const Calendario = preload("res://regras/calendario.gd")
const Aparencia = preload("res://vila/aparencia.gd")
const Passada = preload("res://regras/passada.gd")
const GuardaRoupa = preload("res://regras/guarda_roupa.gd")
const Estado = preload("res://regras/estado.gd")
const Habilidades = preload("res://regras/habilidades.gd")
const Briga = preload("res://regras/briga.gd")
const Reputacao = preload("res://regras/reputacao.gd")
const Cidades = preload("res://regras/cidades.gd")
const Lugares = preload("res://regras/lugares.gd")
const Mapa = preload("res://regras/descoberta.gd")
const Montaria = preload("res://regras/montaria.gd")
const Jornada = preload("res://regras/jornada.gd")
const Casos = preload("res://regras/casos.gd")
const Posse = preload("res://regras/posse.gd")
const Bichos = preload("res://regras/bichos.gd")
const Trem = preload("res://regras/trem.gd")
const Ritos = preload("res://regras/ritos.gd")
const Borboleta = preload("res://regras/borboleta.gd")
const Missoes = preload("res://regras/missoes.gd")
const Segredo = preload("res://regras/segredo.gd")
const Crimes = preload("res://regras/crimes.gd")
const Vida = preload("res://regras/vida.gd")
const Contador = preload("res://regras/contador.gd")
const Politica = preload("res://regras/politica.gd")
const Caminhos = preload("res://regras/caminhos.gd")
const PASTA_TESTE := "user://teste_diario"

var falhas := 0


func _init() -> void:
	testar_bayes()
	testar_sorteio()
	testar_convivio()
	testar_afinidade()
	testar_jeitos()
	testar_amizade()
	testar_sentimentos()
	testar_moradas()
	testar_vida()
	testar_quem_se_foi()
	testar_anos_da_vila()
	testar_movimento()
	testar_consequencias()
	testar_niveis()
	testar_compras_e_bancada()
	testar_receitas()
	testar_conversas()
	testar_dialogos()
	testar_seu_joao()
	testar_textos()
	testar_falas()
	testar_nome()
	testar_trilha()
	testar_pratica()
	testar_descoberta()
	testar_evento()
	testar_gravacao()
	testar_rua()
	testar_crimes()
	testar_suborno()
	testar_maus_tratos()
	testar_milagre()
	testar_tempo()
	testar_calendario()
	testar_saudacao()
	testar_vista()
	testar_historia()
	testar_finais()
	testar_peste()
	testar_tardes()
	testar_partida_guardada()
	testar_vagas()
	testar_folclore()
	testar_casos()
	testar_feridas()
	testar_doenca_que_anda()
	testar_prontuario()
	testar_pedidos()
	testar_assombros()
	testar_textos_do_folclore()
	testar_guarda_roupa()
	testar_chuva()
	testar_habilidades()
	testar_receitar()
	testar_corpo()
	testar_estado()
	testar_reputacao()
	testar_sertao()
	testar_fichas()
	testar_vizinhanca()
	testar_passada()
	testar_missoes()
	testar_textos_das_missoes()
	testar_segredo()
	testar_briga()
	testar_mapa_visto()
	testar_montaria()
	testar_jornada()
	testar_capoeira()
	testar_sina()
	testar_posse()
	testar_trem_e_ritos()
	testar_cronica()
	testar_ondas()
	testar_obras()
	testar_pedradas()
	testar_acasos()
	testar_votos()
	testar_campanha()
	testar_governos()
	testar_complo()
	testar_textos_da_politica()
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func conferir(nome: String, obtido: Variant, esperado: Variant) -> void:
	# typeof primeiro: em GDScript, comparar tipos incompatíveis com == é erro.
	if typeof(obtido) == typeof(esperado) and obtido == esperado:
		print("ok     ", nome)
	else:
		falhas += 1
		print("FALHOU ", nome, " | obtido: ", obtido, " | esperado: ", esperado)


func testar_convivio() -> void:
	for par: Array in [[7.5, "manha"], [11.0, "tarde"], [18.2, "tarde"], [19.2, "noite"], [21.5, "madrugada"], [23.6, "madrugada"]]:
		conferir("período das %.1f" % par[0], Convivio.periodo(par[0]), par[1])
	conferir("a terceira visita da noite já é de madrugada", [Convivio.periodo(Convivio.hora_do_serao(2)), Convivio.periodo(Convivio.hora_do_serao(3))], ["noite", "madrugada"])
	conferir("o serão tem fim", Convivio.hora_do_serao(50), Convivio.FIM_DO_SERAO)
	for par: Array in [[-16, "inimigo"], [-15, "estranho"], [14, "estranho"], [15, "conhecido"], [44, "conhecido"], [45, "amigo"], [74, "amigo"], [75, "compadre"], [100, "compadre"], [-100, "inimigo"]]:
		conferir("nível com %d" % par[0], Convivio.nivel(par[0]), par[1])
	# As contas do docs/passo-15: 20 + 10 + 8 + 3 = 41, e de madrugada 41 - 45 = -4.
	conferir("a soma da porta", Convivio.acolhida(20, 10, 70, 30, "tarde"), 41)
	conferir("a mesma soma de madrugada", Convivio.acolhida(20, 10, 70, 30, "madrugada"), -4)
	conferir("a cachaça pesa", Convivio.acolhida(20, 10, 70, 30, "tarde") + Estado.soma(["bebado"] as Array[String], "porta"), 21)
	conferir("os três jeitos de receber", [30, 29, 0, -1].map(Convivio.reacao), ["convida", "porta", "porta", "frio"])
	var vezes := 0
	for dia in 2000:
		vezes += int(Convivio.ocupado("Juca", dia, "tarde"))
	conferir("perto de 22 em cada 100 vezes ninguém escuta (%d em 2000)" % vezes, absi(vezes - 440) < 75, true)

	var partida := nova_partida()
	partida.vida = 12
	partida.conviver("Juca", {"vida": -50, "intimidade": -300, "honra": 3})
	conferir("uma visita não derruba, e a intimidade tem limite", [partida.vida, partida.intimidade.Juca, partida.honra], [10, -100, 3])
	partida.vida = 5
	partida.conviver("Zefa", {"marca": "joana_entregue"})
	conferir("o que se faz dentro de uma casa também fica na história", "joana_entregue" in partida.marcas, true)
	partida.conviver("Juca", {"vida": -8})
	conferir("e apanhar não cura", partida.vida, 5)
	partida.dinheiro = 2
	conferir("sem dinheiro, a escolha fica apagada", [partida.pode_viver({"dinheiro": -3}), partida.pode_viver({"dinheiro": -2})], [false, true])
	conferir("a falha também cobra", partida.pode_viver({"falha": {"dinheiro": -3}}), false)
	partida.free()


func testar_afinidade() -> void:
	var partida := nova_partida()
	var mudancas: Array = []
	partida.afinidade_mudou.connect(func(quem: String, antes: String, agora: String) -> void: mudancas.append([quem, antes, agora]))
	conferir("quem você nunca viu é um estranho", [partida.afinidade("Ze"), partida.nivel_de_afinidade("Ze")], [0, "estranho"])
	partida.aproximar("Ze", 50)
	partida.aproximar("Ze", 5)
	partida.aproximar("Juca", 80)
	partida.aproximar("Honorio", -40)
	conferir("o aviso só sai quando o degrau muda", mudancas, [["Ze", "estranho", "amigo"], ["Juca", "estranho", "compadre"], ["Honorio", "estranho", "inimigo"]])
	conferir("compadre também é amigo", [partida.tem_afinidade("Juca", "amigo"), partida.tem_afinidade("Ze", "compadre")], [true, false])
	conferir("quem compra a sua briga, do mais próximo ao menos", partida.aliados(), ["Juca", "Ze"] as Array[String])
	conferir("e quem compra briga com você", partida.desafetos(), ["Honorio"] as Array[String])
	partida.free()


func testar_jeitos() -> void:
	# As contas do docs/passo-19: 45 + 50 ÷ 5 = 55, 45 + 50 ÷ 10 = 50 e 25 - 50 ÷ 5 = 15.
	conferir("o mesmo pedido a um amigo", ["convencer", "mentir", "intimidar", "ignorar"].map(Prosa.chance.bind(45, 25, 50)), [55, 50, 15, 100])
	conferir("e a quem não gosta de você", ["convencer", "mentir", "intimidar"].map(Prosa.chance.bind(45, 25, -50)), [35, 40, 25])
	conferir("nada é certo nem impossível", [Prosa.chance("convencer", 200, 0, 0), Prosa.chance("intimidar", 0, 0, 100)], [95, 5])
	conferir("amigo espera mais", Prosa.paciencia("Então, doutor?", 80) > Prosa.paciencia("Então, doutor?", -80), true)
	var partida := nova_partida()
	partida.dado.seed = 7
	var colaram := 0
	for i in 1000:
		partida.intimidade.Juca = 0
		partida.pontos.oratoria = 0
		colaram += int(partida.tentar_jeito("mentir", "Juca"))
	conferir("a chance do botão é a que vale (%d de 1000)" % colaram, absi(colaram - 10 * partida.chance_do_jeito("mentir", "Zefa")) < 60, true)
	conferir("só fica guardada a mentira que colou", partida.mentiras.size(), colaram)
	partida.pontos.oratoria = 0
	partida.intimidade.Juca = 100
	partida.mentiras.assign(partida.mentiras.slice(0, 200))
	partida.dia = 50
	partida.cobrar_mentiras()
	conferir("de cada 100, umas 20 aparecem (%d de 200)" % partida.avisos.size(), absi(partida.avisos.size() - 40) < 18, true)
	conferir("e cada uma se cobra uma vez só", [partida.mentiras.size(), partida.afinidade("Juca")], [0, -100])
	partida.free()


func testar_amizade() -> void:
	var tudo := ler_json("prosas")
	var nomes := ler_json("vila").nomes as Dictionary
	conferir("os nove da rua, os coronéis e o resto da vila têm o que dizer", tudo.gente.keys(), ["Juca", "Zefa", "Inacia", "Elias", "Honorio", "Nicolau", "Celeste", "Salustiano", "Joao",
		"Teodorico", "Hermengarda", "Florencio", "Tiburcio", "qualquer"])
	conferir("e os nomes são os da vila", nomes.has_all(tudo.gente.keys().slice(0, 8)), true)
	var partida := nova_partida()
	const PEDIDO := ["texto", "fim", "dinheiro", "honra", "fama", "suspeita", "vida", "ervas", "garrafas", "especiais", "doses", "pratica", "pontos"]
	for id: String in tudo.gente:
		var quem: Dictionary = tudo.gente[id]
		for degrau: String in ["amigo", "compadre"]:
			var pedido: Dictionary = quem.pedidos[degrau]
			if pedido.size() < 3 or not pedido.keys().all(func(chave: String) -> bool: return chave in PEDIDO) or pedido.has("pratica") != pedido.has("pontos") or not pedido.get("pratica", "medicina") in partida.pontos:
				conferir("pedido de %s a %s" % [degrau, id], pedido, {})
		for jeito: String in ["convencer", "mentir", "intimidar"]:
			if not quem[jeito].has_all(["sim", "nao"]):
				conferir("%s com %s" % [jeito, id], quem[jeito], {})
	partida.dia = 3
	partida.pedir_a("Zefa", "amigo", tudo.gente.Zefa.pedidos.amigo)
	conferir("Zefa dá três ervas, e de novo só em cinco dias", [partida.mala.ervas, partida.dias_para_pedir("Zefa", "amigo"), partida.dias_para_pedir("Juca", "amigo")], [3, 5, 0])
	partida.dia = 8
	conferir("cinco dias depois, pode", partida.dias_para_pedir("Zefa", "amigo"), 0)
	partida.vida = 5
	partida.pedir_a("Celeste", "compadre", {"vida": -10})
	conferir("ajudar cansa, mas não derruba", partida.vida, 5)
	partida.ignorar("Juca")
	conferir("calar gasta o assunto e esfria a amizade", [partida.proxima_conversa("Juca", [{}, {"fala": "a"}]), partida.conversas.Juca, partida.afinidade("Juca")], [{}, 1, -4])
	partida.dinheiro = 0
	partida.dado.seed = 3
	while not partida.falar_solto("intimidar", "Honorio"):
		partida.dinheiro = 0
	conferir("quem intimida leva as moedas e perde a amizade", [partida.dinheiro, partida.nivel_de_afinidade("Honorio") == "estranho" or partida.nivel_de_afinidade("Honorio") == "inimigo"], [5, true])
	partida.arquivo = "user://teste_amizade.save"
	partida.mentiras.append({"quem": "Juca", "dia": 99})
	partida.guardar()
	partida.comecar()
	conferir("mentiras e pedidos ficam guardados", [partida.carregar(), partida.mentiras.size(), partida.pedidos.size()], [true, 1, 2])
	DirAccess.remove_absolute(partida.arquivo)
	partida.free()


func testar_sentimentos() -> void:
	const Sentimentos = preload("res://regras/sentimentos.gd")
	# id, afinidade, honra, fama, dinheiro e o que a pessoa sente
	for caso: Array in [
		["Zefa", 0, 0, 50, 10, "ignora"], ["Zefa", 14, 0, 50, 10, "ignora"], ["Zefa", 15, 0, 50, 10, "gosta"],
		["Zefa", 15, 30, 50, 10, "admira"], ["Zefa", 14, 90, 50, 10, "ignora"],
		["Zefa", -15, 0, 50, 10, "ignora"], ["Zefa", -16, 0, 50, 10, "raiva"], ["Zefa", -45, 0, 50, 10, "odeia"],
		["Zefa", -100, 0, 50, 10, "odeia"], ["Firmino", -74, 0, 50, 10, "odeia"], ["Firmino", -75, 0, 50, 10, "quer_matar"],
		["Salustiano", 0, 0, 69, 10, "ignora"], ["Salustiano", 0, 0, 70, 10, "inveja"], ["Salustiano", 20, 90, 50, 80, "inveja"],
		["Salustiano", 45, 0, 100, 10, "gosta"], ["Salustiano", -16, 0, 100, 10, "raiva"], ["Zefa", 0, 0, 100, 500, "ignora"]]:
		conferir("%s com %d de afinidade, %d de honra, %d de fama e %d moedas" % caso.slice(0, 5),
			Sentimentos.sentimento(caso[0], caso[1], caso[2], caso[3], caso[4]), caso[5])
	conferir("a gorjeta cresce com a honra", [0, 24, 25, 60, 100].map(Sentimentos.gorjeta), [2, 2, 3, 4, 6])
	var tudo := ler_json("sentimentos")
	var casas: Dictionary = ler_json("moradas").moradores
	var da_rua: Dictionary = ler_json("vila").nomes  # os coronéis de fora não têm porta na vila, mas têm nome
	conferir("invejosos e vingativos são gente conhecida", casas.merged(da_rua).has_all(Sentimentos.INVEJOSOS + Sentimentos.VINGATIVOS), true)
	conferir("há o que fazer por cada sentimento", tudo.atos.keys(), ["gosta", "admira", "inveja", "raiva", "odeia"])
	const ATO := ["fala", "conta", "fome", "sede", "ervas", "fama", "suspeita", "vida", "gorjeta"]
	for sente: String in tudo.atos:
		for ato: Dictionary in tudo.atos[sente]:
			if ato.size() != 3 or not ato.keys().all(func(chave: String) -> bool: return chave in ATO):
				conferir("ato de quem %s" % sente, ato, {})
		var usados := {}
		for id: String in casas:
			usados[Sentimentos.costume(id, tudo.atos[sente].size())] = true
		conferir("todo ato de quem %s é de alguém" % sente, usados.size(), tudo.atos[sente].size())

	var partida := nova_partida()
	partida.fama = 50
	partida.intimidade = {"Zefa": 20, "Juca": 60, "Rita": 5, "Neves": -50, "Firmino": -80, "Chico": 90}
	partida.fieis = ["Chico"] as Array[String]
	conferir("vem primeiro quem sente mais, e o devoto já anda atrás", partida.quem_quer_vir(), ["Juca", "Neves", "Zefa"])
	partida.fome = 50
	partida.demonstrar("Juca", {"fome": 30})
	conferir("a comida mata a fome, e uma vez por dia", [partida.fome, partida.quem_quer_vir()], [20, ["Neves", "Zefa"]])
	partida.honra = 50
	var moedas: int = partida.dinheiro
	conferir("com 50 de honra, a gorjeta é de quatro", [partida.demonstrar("Zefa", {"gorjeta": true}), partida.dinheiro - moedas], [4, 4])
	partida.demonstrar("Rita", {})
	conferir("três por dia bastam", partida.quem_quer_vir(), [])
	partida.dormir()
	conferir("Firmino jura de morte e manda alguém", ["Firmino" in partida.inimigos, "jurou:Firmino" in partida.avisos], [true, true])
	partida.dormir()
	conferir("uma vez só", [partida.inimigos.count("Firmino"), "jurou:Firmino" in partida.avisos], [1, false])
	partida.resolver_encontro({"perdoa": true}, "Firmino")
	partida.dormir()
	conferir("feitas as pazes, sobra a raiva", [partida.inimigos, partida.sentimento("Firmino")], [[], "raiva"])
	partida.intimidade.Osorio = -100
	partida.dormir()
	partida.apanhou()
	conferir("quem mandou bater se dá por satisfeito", [partida.inimigos, partida.afinidade("Osorio")], [[], Sentimentos.PAZES])
	partida.free()


# Um nome errado no arquivo de textos só apareceria quando alguém batesse naquela porta.
func testar_moradas() -> void:
	var tudo: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/moradas.json"))
	var gente: Array = tudo.moradores.keys()
	var casas: Array = tudo.moradores.values().map(func(ficha: Dictionary) -> int: return int(ficha.casa))
	conferir("cada morador tem a sua casa", gente.all(func(id: String) -> bool: return casas.count(int(tudo.moradores[id].casa)) == 1), true)
	conferir("e ninguém mora na casa do Bento", 6 in casas, false)
	for ficha: Dictionary in tudo.moradores.values() + tudo.vizinhos:
		if not ficha.falas.has_all(["convida", "porta", "frio", "sono"]) or ficha.cafe.size() != 2:
			conferir("falas completas: %s" % [ficha], false, true)
	var ids := {}
	var respostas: Array = tudo.textos.flagra.respostas + tudo.textos.briga.respostas
	for cena: Dictionary in tudo.cenas:
		ids[cena.id] = true
		respostas += cena.respostas
		if not cena.como in ["convidado", "invadiu", "vazia"] or not cena.get("quem", "Juca") in gente or cena.respostas.size() < 2:
			conferir("cena %s" % cena.id, false, true)
	conferir("nenhuma cena com id repetido", ids.size(), tudo.cenas.size())
	for objeto: Dictionary in tudo.objetos:
		respostas += objeto.respostas
	for favor: Dictionary in tudo.favores:
		respostas += favor.respostas
		if not favor.quem in gente or not (favor.leva_a == null or favor.leva_a in gente) or not favor.recusar.has_all(["texto", "fim"]) \
				or (favor.leva_a != null and not favor.dica.begins_with("E   ")):
			conferir("favor %s" % favor.id, false, true)
	var partida := nova_partida()
	var habilidades: Array = partida.pontos.keys()
	partida.free()
	const EFEITOS := ["texto", "fim", "intimidade", "intimidade_la", "honra", "fama", "dinheiro", "vida", "suspeita", "ervas", "garrafas", "custo", "pratica", "convencer", "jeito", "falha", "depois", "marca", "crime"]
	var ruins := respostas.filter(func(resposta: Dictionary) -> bool:
		var falha: Dictionary = resposta.get("falha", {"fim": ""})
		return not (resposta.keys() + falha.keys()).all(func(chave: String) -> bool: return chave in EFEITOS) \
			or not resposta.has_all(["texto", "fim"]) or not falha.has("fim") \
			or (resposta.has("convencer") or resposta.has("jeito")) != resposta.has("falha") \
			or not resposta.get("jeito", "mentir") in ["convencer", "mentir", "intimidar"] \
			or not resposta.get("depois", "sai") in ["sai", "briga"] or not falha.get("depois", "sai") in ["sai", "briga"] \
			or not resposta.get("pratica", "oratoria") in habilidades)
	conferir("as %d respostas estão bem escritas" % respostas.size(), ruins, [])


func testar_bayes() -> void:
	var soma := 0.0
	for doenca: String in Doencas.DOENCAS:
		soma += Doencas.DOENCAS[doenca].chance
	conferir("as chances iniciais somam 100%", is_equal_approx(soma, 1.0), true)
	# 0,225 / (0,225 + 0,07 + 0,027 + 0,042 + 0,005) = 0,6098
	var com_calafrio: Dictionary = Doencas.chances({"calafrio": true})
	conferir("com calafrio, maleita sobe de 25% para 61%", roundi(com_calafrio.maleita * 100), 61)
	var com_os_dois: Dictionary = Doencas.chances({"calafrio": true, "baco": true})
	conferir("com calafrio e baço inchado, 95%", roundi(com_os_dois.maleita * 100), 95)


func testar_sorteio() -> void:
	# Semente fixa: os "acasos" saem iguais em toda execução do teste.
	var dado := RandomNumberGenerator.new()
	dado.seed = 42
	var total := 20000
	var maleitas := 0
	var com_calafrio := 0
	var maleitas_com_calafrio := 0
	for i in total:
		var paciente: Dictionary = Doencas.sortear(dado)
		maleitas += int(paciente.doenca == "maleita")
		if paciente.sinais.calafrio:
			com_calafrio += 1
			maleitas_com_calafrio += int(paciente.doenca == "maleita")
	conferir("cerca de 25% dos sorteados têm maleita",
		absf(float(maleitas) / total - 0.25) < 0.02, true)
	conferir("a simulação confirma o resultado de Bayes",
		absf(float(maleitas_com_calafrio) / com_calafrio - 0.6098) < 0.02, true)


func testar_movimento() -> void:
	var frente := Vector2(0, -1)
	conferir("com a câmera reta, frente é -Z",
		Movimento.direcao_no_chao(frente, 0).is_equal_approx(Vector3(0, 0, -1)), true)
	conferir("com a câmera girada 90 graus à esquerda, frente é -X",
		Movimento.direcao_no_chao(frente, PI / 2).is_equal_approx(Vector3(-1, 0, 0)), true)
	conferir("girar a câmera não muda a velocidade",
		is_equal_approx(Movimento.direcao_no_chao(Vector2(0.6, -0.8), 0.7).length(), 1.0), true)
	conferir("olhar para +X é girar 90 graus",
		is_equal_approx(Movimento.giro_para(Vector3(1, 0, 0)), PI / 2), true)
	# Dois quadros de 1/60 precisam andar o mesmo que um de 1/30.
	var falta_a_60 := pow(1.0 - Movimento.suavizar(12.0, 1.0 / 60), 2)
	var falta_a_30 := 1.0 - Movimento.suavizar(12.0, 1.0 / 30)
	conferir("a suavização não depende dos quadros por segundo",
		is_equal_approx(falta_a_60, falta_a_30), true)


func testar_consequencias() -> void:
	var partida := nova_partida()
	var efeito: Dictionary = partida.atender("Tonho", "tratar", "maleita", "quinino")
	conferir("na hora só o quinino é gasto", [partida.dinheiro, partida.honra, partida.fama], [6, 0, 50])
	conferir("o diário recebe o total", [efeito.acertou, efeito.dinheiro, efeito.honra], [true, 6, 10])
	conferir("ainda há um segundo paciente", partida.tem_paciente(), true)
	partida.atendidos_hoje = 2
	conferir("dois pacientes por dia", partida.tem_paciente(), false)
	var chegaram := 0
	for noite in 3:
		partida.dormir()
		chegaram += partida.noticias.size()
	conferir("em até três noites a consequência chega, uma vez só", chegaram, 1)
	conferir("a cura rende dinheiro, honra e fama", [partida.dinheiro, partida.honra, partida.fama], [16, 10, 55])

	partida.comecar()
	efeito = partida.atender("Tonho", "tratar", "pneumonia", "quinino")
	conferir("remédio errado", [efeito.acertou, efeito.dinheiro, efeito.honra], [false, -4, -5])
	efeito = partida.atender("Rita", "admitir", "maleita")
	conferir("admitir não acerta nem erra", [efeito.acertou, efeito.dinheiro, efeito.honra], [null, 0, 3])
	efeito = partida.atender("Chico", "tonico", "maleita")
	conferir("tônico para doente grave", [efeito.acertou, efeito.dinheiro, efeito.honra], [false, 12, -20])
	efeito = partida.atender("Luzia", "tonico", "resfriado")
	conferir("tônico para quem ia sarar sozinho", [efeito.acertou, efeito.dinheiro, efeito.honra], [false, 12, -10])
	conferir("as garrafas acabam", partida.tem_tonico(), false)

	partida.comecar()
	partida.fama = 81
	partida.dado.seed = 1  # sorte fixa: um milagre salvaria o caso e mudaria a conta
	partida.pendentes = [{"dia": 2, "paciente": "Tonho", "acao": "tonico", "doenca": "maleita", "desfecho": "doente", "descoberto": true, "visitado": false}]
	partida.dormir()
	conferir("ser descoberto corta a fama pela metade", partida.fama, 40)
	partida.aplicar({"dinheiro": 0, "honra": -500, "fama": 500})
	conferir("honra e fama param nos limites", [partida.honra, partida.fama], [-100, 100])

	partida.comecar()
	var vistos := {}
	for i in RegrasPartida.TOTAL_DE_FICHAS:
		vistos[partida.fila[0]] = true
		partida.atender("x", "admitir", "maleita")
	conferir("os 20 pacientes aparecem antes de alguém repetir", [vistos.size(), partida.fila.size()], [20, 20])
	partida.free()


func testar_niveis() -> void:
	var totais: Array = [1, 2, 3, 4, 5].map(RegrasPartida.total_para)
	conferir("pontos para cada nível", totais, [0, 10, 30, 60, 100])
	var niveis: Array = [0, 9, 10, 29, 30, 100, 999].map(RegrasPartida.nivel_para)
	conferir("nível a partir dos pontos", niveis, [1, 1, 2, 2, 3, 5, 5])


func testar_pratica() -> void:
	var partida := nova_partida()
	partida.atender("Tonho", "tonico", "resfriado", "", true)
	conferir("examinar e mentir ensina as duas coisas", [partida.pontos.medicina, partida.pontos.oratoria], [2, 2])
	partida.atender("Rita", "tratar", "maleita", "quinino", true)
	conferir("cada habilidade conta uma vez por paciente", partida.pontos.medicina, 4)
	var caso: Dictionary = partida.pendentes[1]
	partida.visitar(caso)
	partida.visitar(caso)
	conferir("voltar ensina 3 pontos, uma vez só", partida.pontos.medicina, 7)
	partida.colher()
	conferir("colher dá uma erva e ensina plantas", [partida.mala.ervas, partida.pontos.plantas], [1, 2])
	conferir("duas perguntas no começo", partida.perguntas_por_consulta(), 2)
	partida.pontos.medicina = 30
	conferir("medicina 3 faz as quatro perguntas e apalpa o baço",
		[partida.perguntas_por_consulta(), "baco" in partida.exames_disponiveis()], [4, true])
	partida.free()


func testar_assombros() -> void:
	conferir("a chance: sóbrio, bebendo, fraco e os dois", [Assombros.chance([], false, false), Assombros.chance([], true, false),
		Assombros.chance([], false, true), Assombros.chance([], true, true)], [40, 60, 55, 75])
	var viveu: Array = Assombros.IDS.map(func(id: String) -> String: return Assombros.marca(id, "viveu"))
	var explicou: Array = Assombros.IDS.map(func(id: String) -> String: return Assombros.marca(id, "explicou"))
	conferir("quem acredita vê mais, quem explica vê menos", [Assombros.chance(viveu.slice(0, 3), false, false), Assombros.chance(explicou.slice(0, 3), false, false)], [55, 25])
	conferir("a sorte da noite não muda ao abrir de novo", Assombros.sorte("poco", 7), Assombros.sorte("poco", 7))
	# 4.000 noites com chance de 40%: o desvio padrão é raiz de 0,4 x 0,6 / 4.000, uns 0,8%. A folga é de 3%.
	for id: String in Assombros.IDS:
		var noites := range(4000).filter(func(i: int) -> bool: return Assombros.sorte(id, -33000 + i) < 40).size()
		conferir("%s: perto de 40 noites em cem" % id, absf(noites / 4000.0 - 0.4) < 0.03, true)
	conferir("o que já se resolveu não volta", range(200).any(func(i: int) -> bool: return "poco" in Assombros.da_noite(i, ["assombro_poco_viveu"], 100)), false)
	conferir("o sino e a procissão não se cruzam", Assombros.da_noite(1, [], 100), ["sino", "poco", "tropel", "rede", "pegadas"])
	conferir("doze metros de poço dão 7 centésimos de eco", snappedf(Assombros.eco(12.0), 0.01), 0.07)
	conferir("a corda do sino leva 3,1 segundos", snappedf(Assombros.vaivem(2.4), 0.1), 3.1)
	conferir("os três fechos", [Assombros.fecho(viveu), Assombros.fecho(explicou), Assombros.fecho(viveu.slice(0, 3) + explicou.slice(3)), Assombros.fecho([])], ["crente", "cetico", "meio", ""])
	var textos := ler_json("assombros")
	conferir("as seis têm texto", textos.assombros.keys(), Assombros.IDS)
	var ditas: Array = [["Narrador", textos.foi]]
	for nome: String in ["crente", "cetico", "meio"]:
		ditas.append(["Narrador", textos.fechos[nome]])
	for ficha: Dictionary in textos.assombros.values():
		ditas += [[ficha.voz, ficha.encontro], [ficha.voz, ficha.viveu.fim], [ficha.voz, ficha.explicou.fim]]
	conferir("as assombrações têm voz", ditas.filter(func(dita: Array) -> bool:
		return not ResourceLoader.exists(Som.arquivo_da_fala(dita[0], dita[1]))), [])


func testar_folclore() -> void:
	# As luas cheias vêm de uma efeméride: 17 de abril de 1878 e 26 de março de 1880.
	conferir("a conta da lua acerta 1878 e 1880", ["1878-04-17", "1880-03-26", "1878-04-03"].map(func(texto: String) -> bool:
		return Folclore.lua_cheia(Calendario.ler(texto))), [true, true, false])
	conferir("21 de março de 1878 foi quinta-feira", Folclore.dia_da_semana(Calendario.ler("1878-03-21")), Folclore.QUINTA)
	conferir("longe o assobio é forte, perto é fraco", [Folclore.volume_do_assobio(60), Folclore.volume_do_assobio(6)], [0.0, -26.0])
	var quinta := Calendario.ler("1878-03-21")
	var calmo := {"hora": 12.0, "noite": false, "tempo": "estio", "dia": 5, "data": quinta, "ervas": 0, "cavalo": false, "festa": false, "marcas": []}
	var quem := func(muda: Dictionary) -> Array:
		var agora := calmo.duplicate()
		agora.merge(muda, true)
		return Folclore.IDS.slice(0, 8).filter(func(id: String) -> bool: return Folclore.aparece(id, agora))
	var longe := func(muda: Dictionary) -> Array:
		var agora := calmo.duplicate()
		agora.merge(muda, true)
		return Folclore.IDS.slice(8).filter(func(id: String) -> bool: return Folclore.aparece(id, agora))
	conferir("ao meio-dia, só o Saci", quem.call({}), ["saci"])
	conferir("na chuva, nem ele", quem.call({"tempo": "chuva"}), [])
	conferir("quem colhe demais encontra a Caipora", quem.call({"hora": 8.0, "ervas": 3}), ["caipora"])
	conferir("a cavalo, a Comadre", quem.call({"hora": 8.0, "cavalo": true}), ["fulozinha"])
	conferir("quinta de noite, a mula e o fogo", quem.call({"hora": 19.2, "noite": true}), ["mula", "fogo"])
	conferir("no forró, a mula não vem", quem.call({"hora": 19.2, "noite": true, "festa": true}), ["fogo"])
	conferir("sexta de noite, o lobisomem", quem.call({"hora": 19.2, "noite": true, "data": quinta + 1}), ["lobisomem", "fogo"])
	conferir("com o açude cheio, a mãe-d'água", quem.call({"hora": 19.2, "noite": true, "tempo": "verde", "data": quinta + 3}), ["fogo", "mae_dagua"])
	conferir("a botija só depois do sonho", quem.call({"hora": 19.2, "noite": true, "data": quinta + 3, "marcas": ["viu_fogo", "sonhou_botija"]}), ["botija"])
	conferir("quem já foi visto não volta", quem.call({"marcas": ["viu_saci"]}), [])

	# 17 de abril de 1878 teve lua cheia, e 3 de abril, quase nova.
	var cheia := Calendario.ler("1878-04-17")
	var escura := Calendario.ler("1878-04-03")
	conferir("a lua cheia está quase toda acesa, e a nova, quase apagada", [Folclore.luz_da_lua(cheia) > 0.97, Folclore.luz_da_lua(escura) < 0.03], [true, true])
	var claras := range(3000).filter(func(i: int) -> bool: return Folclore.lua_clara(cheia + i)).size()
	conferir("metade das noites tem lua clara", absf(claras / 3000.0 - 0.5) < 0.01, true)
	conferir("longe da vila, ao meio-dia, ninguém", longe.call({}), [])
	conferir("no fim da tarde, o corpo-seco", longe.call({"hora": 16.5}), ["corpo_seco"])
	conferir("noite de lua clara", longe.call({"hora": 19.2, "noite": true, "data": cheia}), ["papa_figo", "mae_da_lua", "cabriola", "corpo_seco", "labatut"])
	conferir("noite escura, com o cavalo", longe.call({"hora": 19.2, "noite": true, "cavalo": true, "data": escura}), ["moca", "papa_figo", "cabriola", "corpo_seco", "mae_do_ouro", "labatut"])
	conferir("na chuva, três se escondem", longe.call({"hora": 19.2, "noite": true, "cavalo": true, "tempo": "chuva", "data": escura}), ["moca", "cabriola", "corpo_seco", "labatut"])
	var pontos: Array = [0.0, 0.25, 0.5, 1.0].map(func(parte: float) -> Vector3: return Folclore.voo(Vector3.ZERO, Vector3(8, 0, 0), parte, 9.0))
	conferir("a mãe do ouro voa em parábola", pontos, [Vector3.ZERO, Vector3(2, 6.75, 0), Vector3(4, 9, 0), Vector3(8, 0, 0)])

	var partida := nova_partida()
	partida.colher("Erva1")
	partida.levar_golpe(30)
	partida.suspeita = 50
	partida.dormir()
	conferir("sem tesouro: 1 erva, vida e suspeita de sempre", [partida.mala.ervas, partida.vida, partida.suspeita], [1, 100, 40])
	partida.itens.append_array(Folclore.TESOUROS.values())
	partida.vida = 40
	partida.levar_golpe(30)
	conferir("com o freio, 30 de golpe viram 20", partida.vida, 20)
	partida.colher("Erva1")
	partida.dormir()
	conferir("com tesouros: 2 ervas a mais, vida cheia, suspeita -20", [partida.mala.ervas, partida.vida, partida.suspeita], [3, 100, 20])
	partida.dinheiro = 4
	Folclore.viver(partida, "mae_dagua", {"marca": "mae_mergulho", "dinheiro": -10, "vida": -200, "fim": ""})
	conferir("um encontro não deixa dívida nem mata", [partida.dinheiro, partida.vida], [0, 10])
	partida.free()
	testar_tesouros_de_longe()


# A mesma conta, sem e com cada item.
func testar_tesouros_de_longe() -> void:
	var contas := func(itens: Array[String]) -> Array:
		var partida := nova_partida()
		partida.itens = itens
		partida.mala.ervas = 1
		var antes: int = partida.mala.doses
		partida.preparar("dose")
		var doses: int = partida.mala.doses - antes
		var fala: int = partida.pontos.oratoria
		partida.praticar("oratoria", 2)
		fala = partida.pontos.oratoria - fala
		partida.levantar_suspeita(20)
		var suspeita: int = partida.suspeita
		partida.fama = 60
		partida.dinheiro = 0
		partida.pendentes.assign([{"dia": partida.dia + 1, "desfecho": "certo", "acao": "tratar", "descoberto": false, "paciente": "Tonho"}])
		partida.dormir()
		var pago: int = partida.dinheiro
		partida.fama = 60
		partida.pendentes.assign([{"dia": partida.dia + 1, "desfecho": "outra", "acao": "admitir", "descoberto": true, "paciente": "Tonho"}])
		partida.dormir()
		var fama: int = partida.fama
		partida.free()
		return [doses, fala, suspeita, pago, fama]
	conferir("sem os itens de longe, as contas de sempre", contas.call([] as Array[String]), [1, 2, 20, 10, 30])
	conferir("saco, chocalho, botão, peso e terra mudam uma conta cada", contas.call(["saco", "chocalho", "botao", "peso", "terra"] as Array[String]), [2, 3, 15, 11, 40])
	# Mil casos perdidos, com e sem a pena. O esperado é a chance vezes mil.
	var milagres := func(itens: Array[String]) -> int:
		var partida := nova_partida()
		partida.itens = itens
		var casos: Array[Dictionary] = []
		for i in 1000:
			casos.append({"dia": partida.dia + 1, "desfecho": "errado", "acao": "tratar", "descoberto": false, "paciente": "Tonho"})
		partida.pendentes = casos
		partida.dormir()
		var quantos: int = casos.filter(func(caso: Dictionary) -> bool: return caso.desfecho == "milagre").size()
		partida.free()
		return quantos
	conferir("sem a pena, perto de 80 milagres em mil", absi(milagres.call([] as Array[String]) - 80) < 30, true)
	conferir("com ela, perto de 160", absi(milagres.call(["pena"] as Array[String]) - 160) < 40, true)


# Um texto que falta só apareceria no meio do jogo, então o teste passa por todos.
func testar_textos_do_folclore() -> void:
	var textos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/folclore.json"))
	var estrofes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/cultura.json")).cordel.estrofes
	var nomes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/vila.json")).nomes
	nomes.merge(textos.nomes)
	conferir("as quinze lendas têm texto", textos.seres.keys(), Folclore.IDS)
	var narradores := {}
	for id: String in textos.seres:
		var ficha: Dictionary = textos.seres[id]
		narradores[ficha.conta] = true
		var decisivas: Array = ficha.respostas.filter(func(resposta: Dictionary) -> bool: return resposta.has("marca"))
		conferir("%s: cada escolha tem o que contar depois" % id, decisivas.map(func(resposta: Dictionary) -> String: return resposta.marca), ficha.conto.keys())
		conferir("%s: um bom trato dá o tesouro certo" % id, decisivas.filter(func(resposta: Dictionary) -> bool:
			return resposta.has("tesouro")).map(func(resposta: Dictionary) -> String: return resposta.tesouro), [Folclore.TESOUROS[id]])
		conferir("%s: há saída sem precisar de nada" % id, ficha.respostas.any(func(resposta: Dictionary) -> bool: return not resposta.has("precisa")), true)
		conferir("%s: tem estrofe de seis versos" % id, estrofes["viu_" + id].split("\n").size(), 6)
	conferir("cada morador conta a sua", narradores.size() == Folclore.IDS.size() and nomes.has_all(narradores.keys()), true)


func testar_compras_e_bancada() -> void:
	var partida := nova_partida()
	partida.mala.ervas = 2
	partida.preparar("dose")
	partida.preparar("especial")
	conferir("as ervas viram remédio ou tônico", [partida.mala.ervas, partida.mala.doses, partida.mala.especiais, partida.dinheiro], [0, 1, 1, 8])
	partida.preparar("especial")
	conferir("sem erva não prepara", partida.mala.especiais, 1)
	conferir("o especial vende mais caro", partida.preco_do_tonico(), 16)
	conferir("a dose caseira sai de graça", [partida.usar_remedio("quinino"), partida.mala.doses], [0, 0])
	partida.dinheiro = 0
	conferir("sem moeda, só o que é de graça", [partida.pode_usar("quinino"), partida.pode_usar("repouso")], [false, true])
	partida.comprar("alambique")
	conferir("sem dinheiro não compra", partida.itens.size(), 0)
	partida.dinheiro = 200
	for item: String in RegrasPartida.LOJA:
		partida.comprar(item)
		partida.comprar(item)
	conferir("cada coisa é cobrada uma vez: 200 - 123", partida.dinheiro, 77)
	conferir("o livro ensina, a comida dá honra, o alambique rende",
		[partida.pontos.medicina, partida.honra, partida.rendimento()], [10, 4, 2])
	partida.free()


func testar_receitas() -> void:
	const Receitas = preload("res://regras/receitas.gd")
	var textos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/receitas.json"))
	conferir("todo ingrediente tem nome e dica", textos.ingredientes.keys(), Receitas.INGREDIENTES.keys())
	# Toda mistura possível cai num efeito que tem texto, e cada doença tem ao menos uma receita que ajuda.
	var ids := Receitas.INGREDIENTES.keys()
	var efeitos := {}
	for a: String in ids:
		for b: String in ids:
			for c: String in ids:
				var mistura := Receitas.mexer(Receitas.mexer([a], b), c)
				if Receitas.vale(mistura):
					efeitos[Receitas.efeito(mistura)] = true
	conferir("todo efeito tem explicação", efeitos.keys().all(func(e: String) -> bool: return textos.efeitos.has(e if e else "nada")), true)
	for doenca: String in Doencas.DOENCAS:
		conferir("dá para inventar algo que ajude em " + doenca, efeitos.has(Doencas.DOENCAS[doenca].remedio), true)
	conferir("cachaça com rapadura não cura nada", Receitas.efeito(["cachaca", "rapadura"]), "")
	conferir("dois remédios fortes se atrapalham", Receitas.efeito(["cachaca", "limao", "quina"]), "")
	conferir("a base troca, e a terceira coisa não entra",
		[Receitas.mexer(["agua", "sal"], "cachaca"), Receitas.mexer(["agua", "sal", "mel"], "limao")], [["cachaca", "sal"], ["agua", "sal", "mel"]])
	conferir("nome em branco, comprido e repetido",
		[Receitas.acertar_nome("  ", []), Receitas.acertar_nome("a".repeat(99), []).length(), Receitas.acertar_nome("Elixir", ["Elixir"])],
		["", Receitas.TAMANHO_DO_NOME, "Elixir nº 2"])
	for nome: String in textos.sugestoes:
		conferir("a sugestão cabe no rótulo: " + nome, nome.length() <= Receitas.TAMANHO_DO_NOME, true)

	var partida := nova_partida()
	partida.dado.seed = 1
	conferir("planta que não foi achada não aparece", "cumaru" in partida.ingredientes_a_mao(), false)
	partida.conversas["cumaru"] = 1
	conferir("depois de achada, aparece", "cumaru" in partida.ingredientes_a_mao(), true)
	var falsa := partida.criar_receita("Milagre", ["cachaca", "rapadura"])
	partida.preparar_receita(falsa)
	conferir("preparar cobra e enche a garrafa", [partida.dinheiro, falsa.garrafas, partida.pontos.alquimia], [8, 1, 2])
	conferir("a cachaça com rapadura vale o mesmo que o tônico de sempre", partida.preco_da_receita(falsa), partida.preco_do_tonico())
	var quina := partida.criar_receita("Amargo", ["agua", "quina"])
	quina.garrafas = 2
	# A mesma garrafa, duas intenções.
	var dada: Dictionary = partida.atender("Tonho", "tratar", "maleita", "", false, quina)
	var vendida: Dictionary = partida.atender("Rita", "tonico", "maleita", "", false, quina)
	conferir("dada, a honra sobe; vendida como milagre, o dinheiro vem e a honra cai",
		[dada.agora, dada.honra, vendida.agora, vendida.honra, quina.garrafas], [0, 10, 10, -10, 0])
	conferir("as duas curam", partida.pendentes.map(func(caso: Dictionary) -> String: return caso.desfecho), ["certo", "serviu"])
	conferir("antes de ver o resultado, Bento não sabe o que ela faz", partida.conhece(quina), false)
	for i in 3:
		partida.dormir()
	conferir("o caderno conta quem tomou e quem melhorou", [quina.usos, quina.melhoras, quina.sabida], [2, 2, true])
	var ruim := partida.criar_receita("Flor", ["agua", "trombeta"])
	ruim.garrafas = 1
	partida.suspeita = 0
	partida.atender("Firmino", "tratar", "resfriado", "", false, ruim)
	partida.pendentes[0].dia = partida.dia + 1
	partida.dormir()
	conferir("veneno faz mal, levanta suspeita e cria inimigo",
		[partida.noticias[0].desfecho, partida.suspeita, "Firmino" in partida.inimigos, ruim.melhoras], ["veneno", 30, true, 0])
	partida.arquivo = "user://teste_receitas.save"
	partida.guardar()
	partida.comecar()
	conferir("partida nova começa com o caderno em branco", partida.receitas.size(), 0)
	conferir("o caderno volta com a partida guardada", [partida.carregar(), partida.receitas.size(), partida.receitas[1].nome], [true, 3, "Amargo"])
	while partida.receitas.size() < Receitas.NO_CADERNO:
		partida.criar_receita("Mais uma", ["agua", "mel"])
	conferir("caderno cheio não aceita outra", partida.criar_receita("Demais", ["agua", "mel"]), {})
	DirAccess.remove_absolute(partida.arquivo)
	partida.free()


func testar_conversas() -> void:
	var partida := nova_partida()
	conferir("chance de convencer: 35 + 0 + 10", partida.chance_de_convencer(), 45)
	partida.itens.append("paleto")
	conferir("o paletó soma 10", partida.chance_de_convencer(), 55)
	var lista := [{"fala": "a"}, {"fala": "b", "depois_de": "cena_bode"}, {"fala": "c"}]
	partida.responder("Juca", {"fim": "", "honra": 4.0, "dinheiro": -5.0})
	conferir("a resposta muda honra e dinheiro", [partida.honra, partida.dinheiro], [4, 5])
	partida.responder("Juca", {"fim": "", "honra": 1.0})
	conferir("duas rodadas são uma conversa só, e um passo só de amizade", [partida.conversas.Juca, partida.intimidade.Juca], [1, 6])
	partida.responder("Juca", {"fim": "", "honra": -1.0})
	conferir("mas a ofensa sempre pesa", partida.intimidade.Juca, 0)
	conferir("uma conversa por dia com cada um", partida.proxima_conversa("Juca", lista), {})
	partida.dormir()
	conferir("a que espera a história ainda não abre", partida.proxima_conversa("Juca", lista), {})
	partida.marcas.append("cena_bode")
	conferir("depois da cena, abre", partida.proxima_conversa("Juca", lista), lista[1])
	conferir("até as conversas acabarem", partida.proxima_conversa("Juca", [{"fala": "a"}]), {})
	partida.free()


# Entra em todas as rodadas e junta o que cada um diz, as marcas pedidas e a maior profundidade.
func percorrer(quem: String, respostas: Array, tudo: Dictionary, fundo := 1) -> void:
	for resposta: Dictionary in respostas:
		tudo.fundo = maxi(tudo.fundo, fundo)
		tudo.pedidas.append_array([resposta.get("se", ""), resposta.get("se_nao", "")])
		tudo.nascem.append_array([resposta.get("marca", ""), resposta.get("falha", {}).get("marca", "")])
		for fim: Dictionary in [resposta, resposta.get("falha", {})]:
			if fim.has("fim"):
				tudo.ditas.append([quem, fim.fim])
			percorrer(quem, fim.get("respostas", []), tudo, fundo + 1)


func testar_dialogos() -> void:
	var conversas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/conversas.json"))
	var historia: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/historia.json"))
	var vila: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/vila.json"))
	var ordem: Array = historia.cenas.map(func(cena: Dictionary) -> String: return "cena_" + cena.id)
	var so_num_caminho: Array = historia.cenas.filter(func(cena: Dictionary) -> bool: return cena.has("se")).map(func(cena: Dictionary) -> String: return "cena_" + cena.id)
	var texto_da_historia := FileAccess.get_file_as_string("res://textos/historia.json") + FileAccess.get_file_as_string("res://regras/historia.gd")
	var tudo := {"ditas": [], "pedidas": [], "nascem": [], "fundo": 0}
	var fora_de_ordem: Array = []
	for quem: String in conversas:
		var nome: String = vila.nomes.get(quem, quem)
		var ultima := -1
		for conversa: Dictionary in conversas[quem]:
			for comeco: Dictionary in [conversa] + conversa.get("lembra", []):
				tudo.ditas.append([nome, comeco.fala])
				tudo.pedidas.append(comeco.get("se", ""))
			percorrer(nome, conversa.respostas, tudo)
			# Uma cena que nem todo jogador vê trancaria todas as conversas seguintes.
			var agora: int = ordem.find(conversa.depois_de) if conversa.has("depois_de") else ultima
			if agora < ultima or conversa.get("depois_de", "") in so_num_caminho or (conversa.has("depois_de") and agora < 0):
				fora_de_ordem.append([quem, conversa.depois_de])
			ultima = agora
	conferir("as conversas esperam cenas que todos veem, na ordem da história", fora_de_ordem, [])
	conferir("toda marca lembrada existe", tudo.pedidas.filter(func(marca: String) -> bool:
		return marca != "" and not marca in tudo.nascem and not "\"%s\"" % marca in texto_da_historia), [])
	conferir("há conversa de três rodadas", tudo.fundo, 3)
	conferir("as %d falas das conversas têm voz" % tudo.ditas.size(), tudo.ditas.filter(func(dita: Array) -> bool:
		return not ResourceLoader.exists(Som.arquivo_da_fala(dita[0], dita[1]))), [])


# Seu João: o que pesa acreditar, por quanto tempo ele se cala e quem chega ao fim da história.
func testar_seu_joao() -> void:
	var historias: Array = ler_json("conversas").Joao
	conferir("Seu João tem onze histórias", historias.size(), 11)
	var textos := ler_json("contador")
	var da_rua: Array = historias.map(func(conversa: Dictionary) -> String: return conversa.gancho)
	da_rua += textos.magoado + textos.chegou.values() + textos.cronicas.values() + [textos.curou]
	conferir("tudo o que Seu João diz na rua tem voz", da_rua.filter(func(texto: String) -> bool:
		return not ResourceLoader.exists(Som.arquivo_da_fala("Seu João", texto))), [])
	var cenas: Array = ler_json("historia").cenas.map(func(cena: Dictionary) -> String: return "cena_" + cena.id)
	conferir("as crônicas comentam cenas que existem", textos.cronicas.keys().filter(func(marca: String) -> bool: return not marca in cenas), [])
	# Toda história dá para acreditar, e toda história dá para desmascarar.
	for conversa: Dictionary in historias:
		var jeitos: Array = []
		juntar_contos(conversa.respostas, jeitos)
		conferir("em \"%s\" há os dois lados" % conversa.gancho.left(30), "acreditou" in jeitos and "desmascarou" in jeitos, true)
		conferir("e nenhum jeito desconhecido", jeitos.filter(func(jeito: String) -> bool: return not Contador.PESA.has(jeito)), [])

	conferir("a mágoa dobra até o teto", range(5).map(Contador.silencio), [0, 2, 4, 8, 8])

	# Quem acredita em tudo vira compadre. A última história só abre para um amigo.
	var partida := nova_partida()
	partida.marcas.append_array(cenas.slice(0, cenas.find("cena_sao_joao") + 1))
	for i in 10:
		partida.feito_hoje.clear()
		partida.responder("Joao", {"fim": ""})
		partida.responder("Joao", {"fim": "", "conto": "acreditou"})
	conferir("dez histórias ouvidas até o fim: 100 de afinidade", [partida.afinidade("Joao"), partida.nivel_de_afinidade("Joao")], [100, "compadre"])
	partida.feito_hoje.clear()
	conferir("e ele conta a verdade", partida.proxima_conversa("Joao", historias).get("amizade", ""), "amigo")
	partida.intimidade.Joao = 44
	conferir("a quem não é amigo, não conta", partida.proxima_conversa("Joao", historias), {})
	partida.free()

	# Quem desmascara perde a companhia dele, e a pergunta conserta.
	partida = nova_partida()
	partida.marcas.append("cena_defunto")  # abre a terceira história
	partida.responder("Joao", {"fim": "", "conto": "desmascarou"})
	conferir("desmascarar esfria", partida.afinidade("Joao"), -14)
	var calado: Array = []
	for dia in range(2, 6):
		partida.dia = dia
		partida.feito_hoje.clear()
		calado.append(partida.proxima_conversa("Joao", historias).is_empty())
	conferir("dois dias sem história, e no terceiro ele volta", calado, [true, true, false, false])
	partida.responder("Joao", {"fim": "", "conto": "desmascarou"})
	partida.dia += 1
	partida.feito_hoje.clear()
	partida.ouvir_conto("perguntou")
	conferir("perguntar o resto não traz a história no mesmo dia", partida.proxima_conversa("Joao", historias).is_empty(), true)
	partida.dia += 1
	conferir("mas traz no outro", partida.proxima_conversa("Joao", historias).is_empty(), false)
	partida.ouvir_conto("desmascarou")
	conferir("na terceira vez ele desiste", "joao_mudo" in partida.marcas, true)
	partida.ouvir_conto("acreditou")
	conferir("e quem acredita traz de volta", "joao_mudo" in partida.marcas, false)
	for i in 3:
		partida.ouvir_conto("aumentou")
	conferir("quem aumenta três vezes aprende a contar", partida.marcas.count("joao_aprendiz"), 1)
	partida.free()

	# O fim da história.
	partida = nova_partida()
	var tardes: Array = ler_json("historia").tardes
	partida.atendidos_hoje = partida.vagas
	partida.marcas.append_array(["cena_capela", "joao_rosa"] as Array[String])
	conferir("sem ser compadre, o fim não vem", Historia.tarde(tardes, partida).id, "tarde_jangada")
	partida.intimidade.Joao = 75
	conferir("para o compadre, vem antes de tudo", Historia.tarde(tardes, partida).id, "tarde_joao")
	partida.marcas.erase("joao_rosa")
	conferir("mas não para quem não soube de Rosa", Historia.tarde(tardes, partida).id, "tarde_jangada")
	partida.marcas.append("joao_morreu")
	conferir("quem morreu sai das listas", ["Joao" in partida.gente_com("amigo"), "Joao" in partida.quem_quer_vir()], [false, false])
	partida.free()


func juntar_contos(respostas: Array, jeitos: Array) -> void:
	for resposta: Dictionary in respostas:
		if resposta.has("conto"):
			jeitos.append(resposta.conto)
		juntar_contos(resposta.get("respostas", []), jeitos)


# Os textos e as regras precisam falar dos mesmos nomes.
# O jogo e o gerador precisam fazer a mesma conta para o nome do arquivo.
func testar_falas() -> void:
	var abertura: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/abertura.json"))
	var falas: Array = abertura.estrada + abertura.fogueira + abertura.cova + abertura.vila
	conferir("toda fala da abertura tem gravação", falas.filter(func(texto: String) -> bool:
		return not ResourceLoader.exists(Som.arquivo_da_fala("Narrador", texto))), [])
	var consulta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/consulta.json"))
	var mudos: Array = []
	for ficha: Dictionary in consulta.pacientes:
		var ditas: Array = [["Narrador", ficha.chegada + "\n\n" + consulta.pergunta.format(ficha)]]
		for sinal: Dictionary in consulta.sinais.values():
			for texto: String in [sinal.sim, sinal.nao]:
				ditas.append([ficha.nome if texto.begins_with("\"") else "Narrador", texto])
		mudos += ditas.filter(func(dita: Array) -> bool:
			return not ResourceLoader.exists(Som.arquivo_da_fala(dita[0], dita[1])))
	conferir("todo paciente tem voz na consulta", mudos, [])
	var vila: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/vila.json"))
	var na_rua: Array = [["soldado", vila.gritos.soldado], ["devoto", vila.gritos.devoto]]
	for quem: String in vila.moradores:
		for frase: String in vila.moradores[quem].values():
			if not frase.begins_with("("):
				na_rua += [[vila.nomes[quem], frase], [vila.nomes[quem], Tempo.saudar(frase, 22.0)]]
	for frases: Array in vila.passantes.values():
		for frase: String in frases:
			for i in [1, 2, 3]:
				na_rua += [["passante homem %d" % i, frase], ["passante mulher %d" % i, Tempo.saudar(frase, 22.0)]]
	var conversas: Dictionary = vila.prosa.duplicate()
	for quem: String in vila.chamar_para_dancar:
		var convite: Dictionary = vila.chamar_para_dancar[quem]
		conversas[quem] = convite.aceita + convite.recusa + convite.bebado
	for quem: String in conversas:
		for frase: String in conversas[quem]:
			na_rua.append([vila.nomes.get(quem, quem), frase])
	conferir("todo mundo na rua tem voz, de dia e de noite", na_rua.filter(func(dita: Array) -> bool:
		return not ResourceLoader.exists(Som.arquivo_da_fala(dita[0], dita[1]))), [])
	var lendas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/folclore.json"))
	var contadas: Array = [["um menino", lendas.papa_figo]]
	for ser: Dictionary in lendas.seres.values():
		for texto: String in [ser.causo.fala] + ser.conto.values() + ser.causo.respostas.map(func(r: Dictionary) -> String: return r.fim):
			contadas.append([lendas.nomes.get(ser.conta, vila.nomes.get(ser.conta)), texto])
		contadas += [[ser.voz, ser.encontro], ["passante homem 1", ser.boato], ["passante mulher 3", ser.boato]]
		for resposta: Dictionary in ser.respostas:
			contadas.append([ser.voz, resposta.fim])
			if resposta.has("falha"):
				contadas.append([ser.voz, resposta.falha.fim])
	for quem: String in lendas.contadores:
		for frase: String in lendas.contadores[quem]:
			contadas.append([lendas.nomes[quem], frase])
	conferir("as lendas e quem conta têm voz", contadas.filter(func(dita: Array) -> bool:
		return not ResourceLoader.exists(Som.arquivo_da_fala(dita[0], dita[1]))), [])
	conferir("duas pessoas com o mesmo texto têm arquivos diferentes",
		Som.arquivo_da_fala("Seu Juca", "Bom dia") != Som.arquivo_da_fala("Dona Zefa", "Bom dia"), true)


# Bayes com a chuva: a mesma pergunta, com outro ponto de partida.
func testar_chuva() -> void:
	var soma := 0.0
	for parte: float in Doencas.de_saida(true).values():
		soma += parte
	conferir("na chuva as chances ainda somam 1", is_equal_approx(soma, 1.0), true)
	# Pesos na chuva: maleita 0,50 e as outras 0,75. Então 0,50 / 1,25 = 0,40.
	conferir("na chuva a maleita sobe de 25% para 40%",
		[is_equal_approx(Doencas.chances({}).maleita, 0.25), is_equal_approx(Doencas.chances({}, true).maleita, 0.4)], [true, true])
	var dado := RandomNumberGenerator.new()
	dado.seed = 7
	var com_maleita := 0
	for i in 4000:
		com_maleita += int(Doencas.sortear(dado, true).doenca == "maleita")
	conferir("em 4 mil doentes da chuva, perto de 40% têm maleita", absf(com_maleita / 4000.0 - 0.4) < 0.03, true)
	conferir("na Grande Seca chove um dia por semana", range(1, 29).filter(func(dia: int) -> bool:
		return Tempo.tempo_do_dia(dia, 1878) == "chuva"), [6, 13, 20, 27])


func testar_sertao() -> void:
	const Lugares = preload("res://regras/lugares.gd")
	const Plantas = preload("res://vila/plantas.gd")
	var sertao: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/sertao.json"))
	conferir("cada achado tem lugar e texto", sertao.achados.keys(), Lugares.ACHADOS.keys())
	var sabidos := ["texto", "fim", "dinheiro", "honra", "fama", "ervas", "doses", "especiais", "vida", "suspeita", "plantas"]
	for id: String in sertao.achados:
		var achado: Dictionary = sertao.achados[id]
		conferir("%s dá três caminhos, com efeitos que a Partida entende" % id, achado.respostas.size() == 3
			and achado.respostas.all(func(resposta: Dictionary) -> bool:
				return resposta.keys().all(func(chave: String) -> bool: return chave in sabidos)), true)
		if not achado.has("veste"):
			conferir("%s tem forma, e a dúvida não entrega o nome" % id, Plantas.especie(id, 0).corpo.get_surface_count() > 0
				and not achado.duvida.to_lower().contains(id), true)
	var partida := nova_partida()
	partida.vida = 50
	partida.responder("aroeira", {"fim": "ok", "vida": 15, "plantas": 2, "doses": 1, "suspeita": 12})
	conferir("a escolha mexe em vida, saber, mala e suspeita",
		[partida.vida, partida.pontos.plantas, partida.mala.doses, partida.suspeita], [65, 2, 1, 12])
	partida.free()


func testar_textos() -> void:
	var consulta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/consulta.json"))
	conferir("20 fichas de paciente", consulta.pacientes.size(), RegrasPartida.TOTAL_DE_FICHAS)
	conferir("todo sinal tem texto", consulta.sinais.has_all(Doencas.SINAIS.keys()), true)
	for doenca: String in Doencas.DOENCAS:
		conferir("há remédio para " + doenca, consulta.remedios.has(Doencas.DOENCAS[doenca].remedio), true)
	for acao: String in RegrasPartida.EFEITOS:
		for desfecho: String in RegrasPartida.EFEITOS[acao]:
			if desfecho not in ["habilidade", "agora"]:
				conferir("há notícia para %s_%s" % [acao, desfecho], consulta.noticias.has(acao + "_" + desfecho), true)


func testar_descoberta() -> void:
	conferir("a oratória reduz o risco de 20% para 8%",
		[roundi(RegrasPartida.risco_de_descoberta(1) * 100), roundi(RegrasPartida.risco_de_descoberta(5) * 100)], [20, 8])
	# Cinco mentiras com risco de 20%: 1 - 0,8 elevado a 5 = 67%.
	var partida := nova_partida()
	partida.dado.seed = 42
	var semanas := 5000
	var descobertas := 0
	for i in semanas:
		partida.comecar()
		partida.mala.garrafas = 5
		for vez in 5:
			partida.pontos.oratoria = 0  # mantém o nível 1
			partida.atender("Tonho", "tonico", "resfriado")
		if partida.pendentes.any(func(caso: Dictionary) -> bool: return caso.descoberto):
			descobertas += 1
	conferir("a simulação confirma os 67%", absf(float(descobertas) / semanas - 0.672) < 0.02, true)
	partida.free()
	conferir("a moeda sai da mão, sobe e chega na outra mão",
		[0.0, 0.5, 1.0].map(func(t: float) -> float: return Encenacao.altura_do_arco(t, 0.5)), [0.0, 0.5, 0.0])


func testar_evento() -> void:
	var resultado := {"acertou": null, "dinheiro": 12, "honra": -10}
	var a: Dictionary = Diario.criar_evento(1, "Tonho", "tonico", resultado)
	var b: Dictionary = Diario.criar_evento(1, "Tonho", "tonico", resultado)
	conferir("campos do evento, na ordem combinada", a.keys(),
		["id_evento", "dia", "paciente", "acao", "acertou", "dinheiro", "honra", "doenca", "remedio"])
	conferir("dois eventos iguais recebem ids diferentes",
		a.get("id_evento") != b.get("id_evento"), true)


func testar_gravacao() -> void:
	var arquivo := PASTA_TESTE + "/bronze/consultas.jsonl"
	DirAccess.remove_absolute(arquivo)

	conferir("grava criando a pasta que falta", Diario.gravar({"dia": 1, "acertou": null}, arquivo), OK)
	conferir("inteiro sai sem .0 e null continua null",
		FileAccess.get_file_as_string(arquivo), '{"dia":1,"acertou":null}\n')

	# Arquivo de outra pessoa, sem quebra de linha no final.
	var f := FileAccess.open(arquivo, FileAccess.WRITE)
	if f:
		f.store_string('{"dia":1}')
		f.close()
	Diario.gravar({"dia": 2}, arquivo)
	conferir("acrescenta sem apagar nem grudar na linha anterior",
		FileAccess.get_file_as_string(arquivo), '{"dia":1}\n{"dia":2}\n')

	conferir("o destino é dados/bronze na raiz do repositório",
		Diario.caminho_padrao().ends_with("/dados/bronze/consultas.jsonl")
		and FileAccess.file_exists(Diario.caminho_padrao().trim_suffix("dados/bronze/consultas.jsonl") + "requirements.txt"), true)

	# "" é o que o jogo exportado recebe: ele não tem pasta de projeto.
	conferir("fora do repositório, o destino é a pasta de dados do jogador",
		Diario.caminho_a_partir_de(""), Diario.DIARIO_DO_JOGADOR)
	conferir("pasta sem .git acima também usa a pasta do jogador",
		Diario.caminho_a_partir_de("/pasta/que/nao/existe"), Diario.DIARIO_DO_JOGADOR)


func nova_partida() -> RegrasPartida:
	var partida: RegrasPartida = RegrasPartida.new()
	partida.arquivo = "user://teste_partida.save"
	partida.dado.seed = 7
	partida.acaso.seed = 7
	partida.semente = 7
	partida.acasos_ligados = false
	partida.vida_ligada = false  # os testes antigos contam avisos, e a vida dá outros
	return partida


# Cada crime é uma acusação à parte, e é ela que o soldado lê.
func testar_crimes() -> void:
	var partida := nova_partida()
	conferir("sem crime, sem acusação", Crimes.principal(partida.acusacoes), "queixa")
	for crime: String in Crimes.LISTA:
		partida = nova_partida()
		var ficha: Dictionary = Crimes.LISTA[crime]
		partida.cometer(crime)
		conferir("%s visto pesa na polícia, na honra e na fama" % crime, [partida.suspeita, partida.honra, partida.fama],
			[ficha.suspeita, ficha.honra, 50 + ficha.fama])
		conferir("%s vira acusação" % crime, Crimes.principal(partida.acusacoes), crime)
	partida = nova_partida()
	partida.cometer("maus_tratos", "", false)
	conferir("sem ninguém por perto, só a honra sabe", [partida.suspeita, partida.honra, partida.fama, partida.acusacoes], [0, Crimes.LISTA.maus_tratos.honra, 50, {}])
	partida.cometer("roubo", "Rita", false)
	conferir("quem é roubado dá pela falta, mesmo sem ver", partida.suspeita, floori(Crimes.LISTA.roubo.suspeita / 3.0))
	conferir("e o jogo lembra de quem", partida.aconteceu("cometeu_roubo", "Rita"), 1)
	partida = nova_partida()
	partida.agredir()
	conferir("bater em alguém custa o mesmo de antes", [partida.suspeita, partida.honra, partida.fama, Crimes.principal(partida.acusacoes)], [30, -5, 47, "briga"])
	partida.cometer("roubo")
	partida.cometer("roubo")
	conferir("a acusação maior vem primeiro", Crimes.nomes(partida.acusacoes), ["roubo", "briga"] as Array[String])
	partida.levantar_suspeita(-100)
	conferir("sem suspeita, as acusações caducam", partida.acusacoes, {})
	partida.levantar_suspeita(30, "imposto")
	partida.guardar()
	partida.comecar()
	partida.carregar()
	conferir("a acusação vai para o arquivo", Crimes.nomes(partida.acusacoes), ["imposto"] as Array[String])
	partida.foi_preso()
	conferir("quem cumpriu a noite não deve mais nada", [partida.suspeita, partida.acusacoes], [0, {}])
	var perigo: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/perigo.json"))
	conferir("toda acusação tem nome e fala do soldado", Crimes.TODOS.filter(func(crime: String) -> bool:
		return not perigo.crimes.nomes.has(crime) or not perigo.encontros.soldado.acusa.has(crime)), [])


func testar_suborno() -> void:
	conferir("quem é mais procurado paga mais", Crimes.PRECO[1] < Crimes.PRECO[2] and Crimes.PRECO[2] < Crimes.PRECO[3], true)
	conferir("e é mais difícil de aceitar", Crimes.chance_de_suborno(1, 0, 1) > Crimes.chance_de_suborno(3, 0, 1), true)
	conferir("quem já pagou muito paga mais", Crimes.preco_do_suborno(1, 2) > Crimes.preco_do_suborno(1, 0), true)
	var partida := nova_partida()
	partida.levantar_suspeita(60, "roubo")
	partida.dinheiro = 5
	conferir("sem moedas não há conversa", [partida.subornar(), partida.dinheiro, partida.suspeita], ["", 5, 60])
	partida.dinheiro = 100
	var custo: int = partida.preco_do_suborno()
	partida.dado.seed = semente_que_da(partida, true)
	conferir("ele aceita, esquece tudo e leva as moedas", [partida.subornar(), partida.dinheiro, partida.suspeita, partida.acusacoes], ["aceitou", 100 - custo, 0, {}])
	conferir("e da próxima vez custa mais", Crimes.preco_do_suborno(2, 1) > custo, true)
	partida.levantar_suspeita(60, "roubo")
	partida.dado.seed = semente_que_da(partida, false)
	var tinha: int = partida.dinheiro
	conferir("ele recusa: as moedas ficam, e há mais uma acusação", [partida.subornar(), partida.dinheiro, partida.suspeita, partida.acusacoes.has("suborno")], ["recusou", tinha, 60 + Crimes.LISTA.suborno.suspeita, true])


# Uma semente em que o próximo sorteio fica de um lado ou do outro da chance.
func semente_que_da(partida: RegrasPartida, sim: bool) -> int:
	var teste := RandomNumberGenerator.new()
	for i in 1000:
		teste.seed = i
		if (teste.randf() * 100 < partida.chance_de_suborno()) == sim:
			return i
	return 0


func testar_maus_tratos() -> void:
	var partida := nova_partida()
	conferir("bicho de casa é manso", ["cachorro", "gato", "galinha", "jumento", "cabra", "bode", "ovelha", "porco", "cavalo"].all(Bichos.manso), true)
	conferir("onça, cobra e veado não são", ["onca", "cobra", "caititu", "raposa", "tatu", "veado", "calango", "asa_branca", "urubu"].any(Bichos.manso), false)
	partida.amigos.append("Baleia")
	partida.bichos.Baleia = {"amizade": 30, "fome": 0}
	Bichos.maltratar(partida, "Baleia", true)
	conferir("bater na Baleia custa a amizade dela, honra e uma queixa", [Bichos.amizade(partida, "Baleia") < 0, "Baleia" in partida.amigos, partida.honra, partida.suspeita],
		[true, false, Crimes.LISTA.maus_tratos.honra, Crimes.LISTA.maus_tratos.suspeita])


func testar_rua() -> void:
	var partida := nova_partida()
	conferir("sem suspeita, nenhuma estrela", partida.procurado(), 0)
	for par: Array in [[24, 0], [25, 1], [49, 1], [50, 2], [75, 3], [100, 3]]:
		partida.suspeita = par[0]
		conferir("suspeita %d vale %d estrelas" % par, partida.procurado(), par[1])
	partida.levantar_suspeita(500)
	conferir("a suspeita para em 100", partida.suspeita, 100)
	partida.dinheiro = 31
	partida.foi_preso()
	conferir("a prisão leva metade do dinheiro e zera a suspeita", [partida.dinheiro, partida.suspeita, partida.dia], [15, 0, 2])
	partida.inimigos.append("Firmino")
	partida.apanhou()
	conferir("quem apanhou perde os inimigos e as garrafas", [partida.inimigos.size(), partida.mala.garrafas], [0, 0])

	partida = nova_partida()
	partida.promessa = "verdade"
	partida.atendidos_hoje = 2
	partida.dormir()
	conferir("um dia sem vender tônico cumpre a promessa da freira", partida.avisos, ["verdade_sim"] as Array[String])
	partida.promessa = "venda"
	partida.vendas_hoje = 1
	partida.dormir()
	conferir("uma venda só não cumpre o trato do charlatão", partida.avisos, ["venda_nao"] as Array[String])


func testar_milagre() -> void:
	# Cinco mil remédios errados numa noite só: uns 8% devem sarar.
	var partida := nova_partida()
	for i in 5000:
		partida.pendentes.append({"paciente": "Tonho", "acao": "tratar", "desfecho": "errado",
			"descoberto": false, "dia": 1, "cidade": 0, "visitado": false})
	partida.dormir()
	var milagres := partida.noticias.filter(func(caso: Dictionary) -> bool: return caso.desfecho == "milagre")
	conferir("perto de 8%% dos casos perdidos saram (%d de 5000)" % milagres.size(),
		absf(milagres.size() / 5000.0 - RegrasPartida.CHANCE_DE_MILAGRE) < 0.015, true)
	partida.free()


func testar_tempo() -> void:
	conferir("o dia começa às 7h30 e acaba às 17h24",
		[Tempo.hora_do_dia(0, 2), Tempo.hora_do_dia(2, 2)], [7.5, 17.4])
	conferir("às 10h o sol está no meio do caminho entre 40 e 72 graus", is_equal_approx(Tempo.ceu(10.0).altura, 56.0), true)
	conferir("24 horas é igual a zero hora", Tempo.ceu(24.0).alto, Tempo.ceu(0.0).alto)
	conferir("na seca não chove, e em 1880 chove",
		[Tempo.tempo_do_dia(8, 1878), Tempo.tempo_do_dia(5, 1880)], ["seca", "chuva"])


func testar_calendario() -> void:
	conferir("a história começa em 20/03/1878", Calendario.escrever(Calendario.INICIO), "20/03/1878")
	conferir("ler e escrever dão a mesma data", Calendario.escrever(Calendario.ler("1880-06-23")), "23/06/1880")
	conferir("12 dias depois já é abril", Calendario.escrever(Calendario.INICIO + 12), "01/04/1878")
	conferir("1880 é bissexto", Calendario.escrever(Calendario.ler("1880-02-28") + 1), "29/02/1880")
	conferir("7,5 horas são 07:30", Calendario.escrever_hora(7.5), "07:30")
	conferir("meia-noite é 00:00", Calendario.escrever_hora(24.0), "00:00")
	var partida := nova_partida()
	partida.dormir()
	conferir("dormir vira a folhinha", Calendario.escrever(partida.data), "21/03/1878")
	partida.data = Calendario.ler("1878-12-31")
	partida.dormir()
	conferir("e o ano vira junto", partida.ano, 1879)
	partida.free()
	var cenas: Array = JSON.parse_string(FileAccess.get_file_as_string("res://textos/historia.json")).cenas
	conferir("partida antiga, antes da chuva", Calendario.escrever(Calendario.recontar(cenas, [], 5)), "24/03/1878")
	conferir("partida antiga, depois da chuva", Calendario.escrever(Calendario.recontar(cenas, ["cena_chuva"], 21)), "21/03/1880")
	var antes := Calendario.INICIO
	var em_ordem := true
	for cena: Dictionary in cenas:
		if cena.has("data"):
			em_ordem = em_ordem and Calendario.ler(cena.data) >= antes and (not cena.has("ano") or Calendario.partes(Calendario.ler(cena.data)).year == int(cena.ano))
			antes = Calendario.ler(cena.data)
	conferir("as datas das cenas andam para a frente e batem com o ano", em_ordem, true)


func testar_saudacao() -> void:
	conferir("de noite, bom dia vira boa noite",
		[Tempo.saudar("Bom dia, doutor!", 9.0), Tempo.saudar("Bom dia, doutor!", 20.0), Tempo.saudar("Dia, doutor.", 20.0)],
		["Bom dia, doutor!", "Boa noite, doutor!", "Noite, doutor."])


func testar_vista() -> void:
	var frente := Vector3(0, 0, -1)
	conferir("vê quem está na frente", Vista.no_cone(Vector3(0, 0, -5), frente, 10, 60), true)
	conferir("não vê quem está atrás", Vista.no_cone(Vector3(0, 0, 5), frente, 10, 60), false)
	conferir("não vê quem está longe", Vista.no_cone(Vector3(0, 0, -11), frente, 10, 60), false)
	conferir("não vê quem está a 90 graus", Vista.no_cone(Vector3(5, 0, 0), frente, 10, 60), false)


func testar_historia() -> void:
	var partida := nova_partida()
	var historia: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/historia.json"))
	conferir("no primeiro dia não há cena", Historia.proxima(historia.cenas, partida), {})
	partida.dia = 40
	partida.marcas.append_array(["salvou_menino", "cravina_nome"] as Array[String])
	var ordem: Array[String] = []
	while ordem.size() < 99:
		var cena: Dictionary = Historia.proxima(historia.cenas, partida)
		if cena.is_empty():
			break
		ordem.append(cena.id)
		partida.viver(cena, {"efeitos": {}})
		if ordem.size() == 1:
			conferir("só uma cena por dia", Historia.proxima(historia.cenas, partida), {})
		partida.dia += 1
	var esperadas: Array = Historia.filtrar(historia.cenas, partida.marcas)
	conferir("as %d cenas deste caminho saem na ordem, sem repetir" % esperadas.size(), ordem,
		esperadas.map(func(cena: Dictionary) -> String: return cena.id))
	conferir("uma partida antiga não volta a 1878", Historia.primeira(historia.cenas, ["cena_eleicao"]).id, "capela")
	conferir("uma fala com condição só vale com a marca",
		[Historia.vale({"se": "x"}, []), Historia.vale({"se": "x"}, ["x"]), Historia.vale({}, [])], [false, true, true])
	partida.free()


func testar_finais() -> void:
	var historia: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/historia.json"))
	var cenas := {}
	for cena: Dictionary in historia.cenas:
		cenas[cena.id] = cena
	var textos := {}
	for escolha: Dictionary in cenas.porta.escolhas:
		for dentro: String in historia.casa:
			textos[escolha.epilogo[dentro]] = true
	conferir("são nove finais, todos diferentes", textos.size(), 9)
	conferir("a última consulta emenda na mesma febre",
		Historia.emenda(historia.cenas, ["salvou_menino", "cena_fim_leoncio"], "fim_leoncio").id, "porta")
	conferir("sem a dança, o São João espera a noite", Historia.emenda(historia.cenas, ["cena_iria"], "iria"), {})
	# Toda marca pedida num "se" tem de nascer em alguma escolha.
	var nascem: Array = ["vila_ri", "vila_pedra", "vila_cala", "vila_descre", "herdou_tratar", "herdou_admitir", "herdou_tonico",
		"peste_salva", "peste_ferida", "peste_morta", "mao_certa", "mao_errada"]
	var ditas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/conversas.json"))
	for quem: String in ditas:
		for fala: Dictionary in ditas[quem]:
			var ramos := {"ditas": [], "pedidas": [], "nascem": [], "fundo": 0}
			percorrer(quem, fala.respostas, ramos)
			nascem.append_array(ramos.nascem)
	nascem.append_array(["viveu_so", "bento_casou"] + Caminhos.LISTA.keys().map(func(qual: String) -> String: return "caminho_" + qual))  # de regras/caminhos.gd e namoro.gd
	nascem.append_array(Contador.marcas({"aumentou": Contador.APRENDE_COM, "desistiu": true}))
	var pedidas: Array = historia.epilogos.keys()
	for vem: Dictionary in ler_json("borboleta").ondas:
		nascem.append(vem.efeito.get("marca", ""))
	for caso: Dictionary in ler_json("borboleta").acasos:
		for resposta: Dictionary in caso.get("respostas", []):
			nascem.append(resposta.get("efeito", {}).get("marca", ""))
	for quem: String in Politica.GOVERNOS:
		nascem.append("governo_" + quem)  # estas nascem em regras/politica.gd
	nascem.append_array(["complo_desfeito", "complo_venceu"])
	nascem.append("seis_portas")  # nasce em vila/jornada.gd, na sexta casa de fé
	for m: Dictionary in ler_json("jornada").missoes:
		pedidas.append_array(m.get("se", []))
		for etapa: Dictionary in m.etapas:
			for resposta: Dictionary in etapa.respostas:
				nascem.append_array(resposta.get("marcas", []) + resposta.get("falha", {}).get("marcas", []))
				pedidas.append_array(resposta.get("provas", []) + resposta.get("se", []) + resposta.get("se_nao", []))
	conferir("toda conversa de fim de tarde abre depois de uma cena que existe",
		historia.tardes.all(func(conversa: Dictionary) -> bool: return cenas.has(String(conversa.depois_de).trim_prefix("cena_"))), true)
	for cena: Dictionary in historia.cenas + historia.tardes:
		pedidas.append(cena.get("se", ""))
		for parte: Dictionary in cena.elenco + cena.passos + cena.objetos + cena.escolhas + cena.get("recados", []):
			pedidas.append_array([parte.get("se", ""), parte.get("se_nao", "")])
		for escolha: Dictionary in cena.escolhas:
			for resultado: Dictionary in [escolha, escolha.get("falha", {})]:
				nascem.append_array([resultado.get("marca", ""), resultado.get("marca2", "")])
				for passo: Dictionary in resultado.get("passos", []):
					pedidas.append_array([passo.get("se", ""), passo.get("se_nao", "")])
	conferir("nenhuma fala espera uma marca que não existe",
		pedidas.filter(func(marca: String) -> bool: return not marca in nascem), [])
	# Um nome trocado em "entram", "saem" ou "faz" não quebra a cena: a pessoa só não se mexe.
	var perdidos: Array[String] = []
	for cena: Dictionary in historia.cenas + historia.tardes:
		var elenco: Array = cena.elenco.map(func(ator: Dictionary) -> String: return ator.id)
		for passo: Dictionary in cena.passos:
			for campo: String in ["entram", "saem", "faz"]:
				for id: String in passo.get(campo, {}):
					if id not in elenco:
						perdidos.append("%s: %s" % [cena.id, id])
	conferir("quem entra, sai ou reage está no elenco da cena", perdidos, [] as Array[String])
	var conta := {"tratar": 12, "admitir": 5, "tonico": 3}
	conferir("Inácia herda na proporção do que você fez: 60%, 25% e 15%",
		[Historia.heranca(conta, 0.59), Historia.heranca(conta, 0.61), Historia.heranca(conta, 0.84), Historia.heranca(conta, 0.86)],
		["herdou_tratar", "herdou_admitir", "herdou_admitir", "herdou_tonico"])
	conferir("a vila recebe a verdade de quatro jeitos",
		[Historia.humor(90, 90), Historia.humor(20, 50), Historia.humor(-20, 50), Historia.humor(0, 50)],
		["vila_descre", "vila_ri", "vila_pedra", "vila_cala"])



# Vive a peste com uma escolha por cena e diz quantos ficaram protegidos e o que foi da vila.
func viver_a_peste(escolhas: Array, oratoria := 0) -> Array:
	var historia: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/historia.json"))
	var partida := nova_partida()
	partida.pontos.oratoria = oratoria
	for cena: Dictionary in historia.cenas:
		var i := ["peste_portas", "peste_doses", "peste_braco"].find(cena.id)
		if i >= 0:
			partida.viver(cena, cena.escolhas[escolhas[i]])
	var fim: Array = [partida.protegidos, partida.marcas.filter(func(marca: String) -> bool: return marca in ["peste_salva", "peste_ferida", "peste_morta"])]
	partida.free()
	return fim


func testar_peste() -> void:
	conferir("de 400 pessoas, 267 precisam estar protegidas", Historia.precisa_proteger(), 267)
	conferir("com 266 a vila ainda perde gente", [Historia.vila_depois(266), Historia.vila_depois(150), Historia.vila_depois(149)], ["peste_ferida", "peste_ferida", "peste_morta"])
	conferir("fazer tudo certo e falar mal: faltam 7", viver_a_peste([0, 0, 0]), [260, ["peste_ferida"]])
	conferir("fazer tudo certo e falar bem salva a vila", viver_a_peste([0, 0, 0], 100), [290, ["peste_salva"]])
	conferir("a bênção também salva", viver_a_peste([0, 0, 1]), [290, ["peste_salva"]])
	conferir("quem vendeu água não protege ninguém no braço do povo", viver_a_peste([0, 2, 1], 100), [130, ["peste_morta"]])
	conferir("passe, água e soldados: só os 40 que já eram imunes", viver_a_peste([2, 2, 2]), [40, ["peste_morta"]])


func testar_tardes() -> void:
	var historia: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/historia.json"))
	var partida := nova_partida()
	conferir("ninguém chama antes de a história andar", Historia.tarde(historia.tardes, partida), {})
	partida.marcas.append("cena_damiao")
	conferir("com doente esperando, ninguém chama", Historia.tarde(historia.tardes, partida), {})
	partida.atendidos_hoje = partida.vagas
	conferir("no fim da tarde, Luzia chama", Historia.tarde(historia.tardes, partida).id, "tarde_mala")
	partida.marcas.append_array(["cena_tarde_mala", "mala_outra"] as Array[String])
	conferir("a conversa não se repete", Historia.tarde(historia.tardes, partida), {})
	conferir("e a resposta fica no caderno de Inácia", Historia.anotadas(historia.tardes, partida.marcas), ["É outra. Só que ninguém avisou."])
	partida.marcas.append("cena_capela")
	conferir("Joana volta em 1885", Historia.tarde(historia.tardes, partida).id, "tarde_jangada")
	partida.marcas.append("cena_porta")
	conferir("e não volta depois da última consulta", Historia.tarde(historia.tardes, partida), {})
	# Quem é cativo em 1878 não pode aparecer assim em 1885: a conversa tem prazo.
	var abre := {"tarde_preco": ["retirantes", "dose"], "tarde_conta": ["peste_terra", "capela"], "tarde_livro": ["iria", "capela"],
		"tarde_remo": ["irma", "capela"], "tarde_dragao": ["capela", "porta"], "tarde_carta": ["capela", "porta"]}
	for id: String in abre:
		var so_ela: Array = historia.tardes.filter(func(conversa: Dictionary) -> bool: return conversa.id == id)
		partida.marcas.assign(["cena_" + abre[id][0]])
		conferir("%s abre depois de %s" % [id, abre[id][0]], Historia.tarde(so_ela, partida).get("id", ""), id)
		partida.marcas.append("cena_" + abre[id][1])
		conferir("%s fecha com %s" % [id, abre[id][1]], Historia.tarde(so_ela, partida), {})
	# Há cenas que só um dos caminhos vê, e a conversa que espera uma delas some no outro.
	var de_um_caminho: Array = historia.cenas.filter(func(cena: Dictionary) -> bool: return cena.has("se")).map(func(cena: Dictionary) -> String: return "cena_" + cena.id)
	conferir("nenhuma conversa de fim de tarde some num dos caminhos",
		historia.tardes.filter(func(conversa: Dictionary) -> bool: return conversa.depois_de in de_um_caminho), [])
	conferir("a conta de Sabino: 6 anos e meio, 52 semanas, 2 mil-réis", int(6.5 * 52 * 2), 676)
	for conversa: Dictionary in historia.tardes:
		for joana: Array in [[], ["joana_entregue"]]:
			var quantas := Historia.filtrar(conversa.escolhas, joana).size()
			conferir("%s tem resposta com ou sem Joana" % conversa.id, quantas in [2, 3], true)
	partida.free()


func testar_partida_guardada() -> void:
	var partida := nova_partida()
	partida.dia = 9
	partida.suspeita = 33
	partida.marcas.append("salvou_menino")
	partida.fieis.append("Filo")
	partida.guardar()
	var outra := nova_partida()
	conferir("a partida guardada abre", outra.carregar(), true)
	conferir("e volta igual", RegrasPartida.GUARDADOS.map(func(campo: String) -> Variant: return outra.get(campo)),
		RegrasPartida.GUARDADOS.map(func(campo: String) -> Variant: return partida.get(campo)))
	DirAccess.remove_absolute(partida.arquivo)
	conferir("sem arquivo, não abre", outra.carregar(), false)
	partida.free()
	outra.free()


func testar_trilha() -> void:
	var musicas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/musicas.json"))
	var historia: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/historia.json"))
	var cenas: Array = historia.cenas + historia.tardes
	conferir("toda cena da história tem música escolhida, ou silêncio de propósito", cenas.filter(func(cena: Dictionary) -> bool:
		return not musicas.cenas.has(cena.id) or (musicas.cenas[cena.id] == "") != cena.get("forro", false)), [])
	conferir("e o lugar dela existe", musicas.cenas.values().filter(func(lugar: String) -> bool:
		return lugar != "" and not musicas.lugares.has(lugar)), [])
	var com_tema: Array = musicas.lugares.keys().filter(func(lugar: String) -> bool: return "tema" in musicas.lugares[lugar])
	conferir("o tema só toca no menu", com_tema, ["menu"])
	var sem_arquivo: Array = []
	for lista: Array in musicas.lugares.values():
		sem_arquivo += lista.filter(func(nome: String) -> bool: return not ResourceLoader.exists("res://som/arquivos/musica_%s.ogg" % nome))
	conferir("todas as músicas existem", sem_arquivo, [])
	var dia := {"consulta": false, "perseguido": false, "em_casa": false, "forro": false, "roda": false, "noite": false, "tempo": "estio", "cidade": 0}
	for caso: Array in [[{}, "olho_dagua"], [{"cidade": 1}, "pedra_branca"], [{"cidade": 2}, "serra_dourada"], [{"tempo": "verde"}, "verde"],
			[{"noite": true}, "noite"], [{"noite": true, "forro": true}, ""], [{"forro": true, "perseguido": true}, "perseguicao"], [{"roda": true}, ""], [{"roda": true, "perseguido": true}, "perseguicao"],
			[{"em_casa": true, "forro": true}, "casa"], [{"consulta": true}, "consulta"]]:
		var agora := dia.merged(caso[0], true)
		conferir("trilha com %s" % [caso[0]], Trilha.do_momento(agora), caso[1])
		conferir("há música para esse momento", caso[1] == "" or musicas.lugares.has(caso[1]), true)
	for i in 20:
		if Trilha.sortear(["a", "b", "c"], "a") == "a":
			conferir("a música não repete em seguida", false, true)
	conferir("lista de uma só repete", Trilha.sortear(["a"], "a"), "a")


# A fama que abre uma cidade depois do último doente não pode trazer outro no meio da noite.
func testar_vagas() -> void:
	var partida := nova_partida()
	partida.fama = 64
	partida.atendidos_hoje = 2
	partida.aplicar({"dinheiro": 0, "honra": 0, "fama": 1})
	conferir("a cidade abre à noite, mas o doente só vem de manhã", [partida.cidades_abertas, partida.tem_paciente()], [2, false])
	partida.dormir()
	conferir("no outro dia vêm três", partida.vagas, 3)

	partida.vida = 0
	partida.guardar()
	conferir("guardar não deixa arquivo pela metade", FileAccess.file_exists(partida.arquivo + ".novo"), false)
	partida.guardar()
	var outra := nova_partida()
	conferir("guardar por cima da partida antiga funciona", outra.carregar(), true)
	conferir("quem fechou o jogo caído volta de pé", outra.vida, 10)

	# Uma partida da versão anterior, sem o campo novo.
	var antiga := {"dia": 5, "cidades_abertas": 3}
	var arquivo := FileAccess.open(partida.arquivo, FileAccess.WRITE)
	arquivo.store_var(antiga)
	arquivo.close()
	outra.carregar()
	conferir("partida antiga recebe a conta de doentes certa", outra.vagas, 4)
	conferir("e a roupa do começo", outra.aparencia, GuardaRoupa.NO_COMECO)
	DirAccess.remove_absolute(partida.arquivo)
	partida.free()
	outra.free()


func testar_guarda_roupa() -> void:
	var textos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/guarda_roupa.json"))
	var vila: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/vila.json"))
	var historia: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/historia.json"))
	# Toda marca que dá uma peça precisa existir mesmo na história: um erro de letra daria uma peça impossível.
	var marcas: Array = historia.cenas.map(func(cena: Dictionary) -> String: return "cena_" + cena.id)
	for cena: Dictionary in historia.cenas:
		for escolha: Dictionary in cena.escolhas:
			for resultado: Dictionary in [escolha, escolha.get("falha", {})]:
				marcas += [resultado.get("marca", ""), resultado.get("marca2", "")]
	var pecas: Array = []
	var marcas_erradas: Array = []
	for lugar: String in GuardaRoupa.PECAS:
		conferir("o baú sabe o nome de " + lugar, textos.lugares.has(lugar), true)
		for peca: String in GuardaRoupa.PECAS[lugar]:
			pecas.append(peca)
			marcas_erradas += GuardaRoupa.PECAS[lugar][peca].get("marcas", []).filter(func(marca: String) -> bool: return not marca in marcas)
	conferir("toda marca do baú existe na história", marcas_erradas, [])
	conferir("cada peça tem o seu texto, e nenhum texto sobra", textos.pecas.keys(), pecas)
	conferir("as cenas do paletó existem", GuardaRoupa.CENAS_DO_PALETO.all(func(id: String) -> bool: return "cena_" + id in marcas), true)
	var mudos: Array = []
	for peca: String in textos.comentarios:
		conferir("há comentário só sobre peça que existe: " + peca, peca in pecas, true)
		for quem: String in textos.comentarios[peca]:
			if not ResourceLoader.exists(Som.arquivo_da_fala(vila.nomes[quem], textos.comentarios[peca][quem])):
				mudos.append([quem, peca])
	conferir("todo comentário sobre roupa tem gravação", mudos, [])

	var partida := nova_partida()
	conferir("no primeiro dia há dois chapéus: com e sem", GuardaRoupa.no_bau("chapeu", partida), ["preto", "sem_chapeu"])
	conferir("o que já era seu não vira notícia", GuardaRoupa.novas(partida), [])
	GuardaRoupa.usar("roupa", "gibao", partida)
	conferir("não dá para vestir o que não ganhou", partida.aparencia.roupa, "anselmo")
	partida.dia = 11
	partida.marcas.append("sereno_vive")
	conferir("uma escolha e o tempo trazem peças", GuardaRoupa.novas(partida), ["gibao", "bigode", "cavanhaque", "cheia", "cheio", "trancas"])
	conferir("cada uma é anunciada uma vez só", GuardaRoupa.novas(partida), [])
	GuardaRoupa.usar("roupa", "gibao", partida)
	conferir("agora veste", partida.aparencia.roupa, "gibao")
	conferir("na cena que fala do paletó, vai de paletó", GuardaRoupa.para_a_cena(partida.aparencia, "porta").roupa, "anselmo")
	conferir("e nas outras, com a roupa do dia", GuardaRoupa.para_a_cena(partida.aparencia, "bando").roupa, "gibao")
	conferir("sem mudar a escolha do jogador", partida.aparencia.roupa, "gibao")
	partida.guardar()
	var outra := nova_partida()
	outra.carregar()
	conferir("a roupa fica guardada com a partida", [outra.aparencia, outra.pecas_vistas], [partida.aparencia, partida.pecas_vistas])
	DirAccess.remove_absolute(partida.arquivo)
	partida.free()
	outra.free()


func ler_json(nome: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://textos/%s.json" % nome))


# Todo nome que aparece no jogo leva a uma ficha, e nenhuma ficha é igual a outra.
func testar_fichas() -> void:
	var dados: Dictionary = Aparencia.ler()
	var nomes: Array = ler_json("vila").moradores.keys()
	for paciente: Dictionary in ler_json("consulta").pacientes:
		nomes.append(paciente.nome)
		nomes.append("parente de " + paciente.nome)
	for achado: Dictionary in ler_json("sertao").achados.values():
		if achado.has("veste"):
			nomes.append(achado.nome)
	nomes.append_array(ler_json("folclore").nomes.values())
	for cena: Dictionary in ler_json("historia").cenas + ler_json("historia").tardes:
		for ator: Dictionary in cena.get("elenco", []):
			nomes.append(Aparencia.na_cena(cena.id, ator.nome))
	var sem_ficha := nomes.filter(func(nome: String) -> bool:
		return not (Aparencia.tem(nome) or dados.papeis.has(nome) or dados.parentes.has(nome.trim_prefix("parente de "))))
	conferir("os %d nomes do jogo têm ficha" % nomes.size(), sem_ficha, [])

	# Um erro de digitação ("bigodde") não quebra o jogo, só some com o bigode. Por isso o teste procura a palavra no código.
	var codigo := FileAccess.get_file_as_string("res://vila/corpo.gd") + FileAccess.get_file_as_string("res://vila/rosto.gd")
	var errados: Array[String] = []
	var vistos := {}
	var repetidos: Array[String] = []
	for nome: String in dados.pessoas:
		var ficha: Dictionary = dados.pessoas[nome]
		for campo: String in ["cabelo", "barba", "chapeu", "estampa", "manga", "calca", "pe"]:
			if ficha.has(campo) and not "\"%s\"" % ficha[campo] in codigo:
				errados.append("%s: %s" % [nome, ficha[campo]])
		for item: String in ficha.get("pecas", []):
			if not "\"%s\"" % item in codigo:
				errados.append("%s: %s" % [nome, item])
		if not Passada.JEITOS.has(ficha.get("andar", "comum")):
			errados.append("%s: %s" % [nome, ficha.andar])
		for campo: String in ficha:
			if campo.begins_with("cor") and ficha[campo] is String and campo != "corpo" and not Color.html_is_valid(ficha[campo]):
				errados.append("%s: %s" % [nome, ficha[campo]])
		var retrato := str([ficha.get("altura"), ficha.get("porte"), ficha.cor_pele, ficha.get("cabelo"), ficha.get("cor_cabelo"), ficha.get("andar")])
		if vistos.has(retrato):
			repetidos.append("%s = %s" % [nome, vistos[retrato]])
		vistos[retrato] = nome
	conferir("toda palavra das fichas existe no código", errados, [] as Array[String])
	conferir("ninguém tem o mesmo corpo de outro", repetidos, [] as Array[String])


# Quem passa na rua é sorteado, mas o vizinho de ontem é o vizinho de hoje.
func testar_vizinhanca() -> void:
	conferir("a mesma semente dá a mesma pessoa", Aparencia.sortear(7, 3), Aparencia.sortear(7, 3))
	var ontem := Aparencia.sortear(7, 3)
	var hoje := Aparencia.sortear(7, 4)
	conferir("no outro dia o corpo é o mesmo", [hoje.altura, hoje.cor_pele, hoje.cabelo, hoje.andar], [ontem.altura, ontem.cor_pele, ontem.cabelo, ontem.andar])
	conferir("e a roupa muda", [hoje.cor_roupa, hoje.cor2, hoje.cor3] != [ontem.cor_roupa, ontem.cor2, ontem.cor3], true)

	# O baralho: dez vizinhos seguidos tiram os dez tons. Cada um fica a menos de meio tom da sua carta.
	var tons := {}
	for semente in range(20, 30):
		var pele := Color(Aparencia.sortear(semente).cor_pele)
		var perto := 0
		for i in Aparencia.PELES.size():
			if longe(pele, Color(Aparencia.PELES[i])) < longe(pele, Color(Aparencia.PELES[perto])):
				perto = i
		tons[perto] = true
	conferir("dez vizinhos seguidos cobrem os dez tons de pele", tons.size(), 10)

	# Média: 1,67 menos os 4 cm que 23% de velhos perdem = 1,661. O erro da média é 7 cm / raiz de 2000 = 0,16 cm.
	var soma := 0.0
	for semente in 2000:
		soma += Aparencia.sortear(semente, 0, {"usa_saia": false}).altura
	conferir("a média de altura dos homens fica a menos de 1 cm de 1,66", absf(soma / 2000 - 1.661) < 0.01, true)


func longe(a: Color, b: Color) -> float:
	return Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length()


# Meio ciclo é um passo. O corpo tem de avançar o mesmo que a abertura do compasso, senão o pé escorrega.
func testar_passada() -> void:
	var escorregam: Array[String] = []
	for nome: String in Passada.JEITOS:
		for perna: float in [0.5, 0.82, 0.9]:
			for velocidade: float in [0.8, 1.4, 3.0]:
				var abre := Passada.abertura(Passada.JEITOS[nome], velocidade)
				var avanco := PI / Passada.cadencia(perna, abre)
				var frente := perna * sin(abre)
				if absf(avanco - 2 * frente) > 0.01:
					escorregam.append("%s a %.1f m/s" % [nome, velocidade])
	conferir("em nenhum jeito de andar o pé escorrega", escorregam, [] as Array[String])
	conferir("perna de criança dá mais passos por metro", Passada.cadencia(0.5, 0.4) > Passada.cadencia(0.82, 0.4), true)
	conferir("de pernas fechadas o quadril não desce", Passada.queda(0.82, 0.0), 0.0)


# --- Habilidades com ramos ---------------------------------------------------

func testar_habilidades() -> void:
	var partida: Node = nova_partida()
	var da_arvore := Habilidades.todas()
	var guardadas: Array = partida.pontos.keys()
	da_arvore.sort()
	guardadas.sort()
	conferir("todo ramo da árvore tem pontos na partida", da_arvore, guardadas)
	partida.praticar("persuasao", 10)
	conferir("persuasão e oratória são o mesmo ramo", [partida.nivel("oratoria"), partida.nivel("persuasao")], [2, 2])
	conferir("e praticar um não mexe nos outros", partida.nivel("intimidacao"), 1)

	conferir("intimidar no nível 1", Habilidades.chance_de_intimidar(1, 1, 50), 25)
	conferir("músculo e má fama assustam mais", Habilidades.chance_de_intimidar(3, 2, -50), 58)
	conferir("ninguém assusta sempre", Habilidades.chance_de_intimidar(5, 5, -100), 95)
	var honra: int = partida.honra
	var antes: int = partida.chance_de_intimidar()
	partida.intimidar()
	conferir("meter medo custa honra e ensina", [antes, partida.honra - honra, partida.pontos.intimidacao], [25, -3, 2])

	conferir("sem carisma, o preço é o da etiqueta", partida.preco_para(20), 20)
	partida.pontos.carisma = 100
	conferir("com carisma 5, 12% a menos, e nunca de graça", [partida.preco_para(20), partida.preco_para(1), partida.preco_para(0)], [18, 1, 0])
	partida.aproximar("Juca", 10)
	partida.aproximar("Zefa", -10)
	conferir("carisma aumenta a simpatia, não a antipatia", [partida.intimidade.Juca, partida.intimidade.Zefa], [14, -10])

	conferir("veneno pede alquimia 2", [partida.sabe_preparar("dose"), partida.sabe_preparar("veneno")], [true, false])
	partida.pontos.alquimia = 10
	partida.mala.ervas = 1
	partida.preparar("veneno")
	conferir("dois vidros no nível 2", partida.mala.venenos, 2)
	var moedas: int = partida.dinheiro
	partida.vender_veneno()
	conferir("Nicolau paga e leva um", [partida.dinheiro - moedas, partida.mala.venenos], [RegrasPartida.VENENO_DE_RATO, 1])

	conferir("bicho manso aceita carinho de qualquer um", partida.chance_de_carinho(0, 0), 100)
	conferir("o arisco, com jeito e amizade", [Habilidades.chance_de_carinho(1, 0, 70), Habilidades.chance_de_carinho(3, 40, 70)], [30, 80])
	conferir("o bravo avança menos em quem ele conhece", [Habilidades.chance_de_ataque(1, 0, 60), Habilidades.chance_de_ataque(3, 40, 60), Habilidades.chance_de_ataque(5, 100, 60)], [60, 20, 0])
	conferir("lidar com animais 3 vale um degrau de montaria", [Habilidades.aceita_sela(2, 2, 3), Habilidades.aceita_sela(2, 3, 3)], [false, true])
	conferir("e o bicho se assusta mais tarde", [Habilidades.distancia_do_medo(6.0, 1), snappedf(Habilidades.distancia_do_medo(6.0, 3), 0.01)], [6.0, 4.2])
	for i in 3:
		partida.aprender_com_bicho("Rex")
	partida.aprender_com_bicho("Mimi")
	conferir("cada bicho ensina uma vez por dia", partida.pontos.animais, 2 * RegrasPartida.PONTOS_POR_USO)

	# Uma partida antiga não conhece os ramos novos nem o veneno.
	partida.arquivo = "user://teste_antiga/partida.save"
	partida.pontos = {"medicina": 12, "oratoria": 0, "plantas": 0, "alquimia": 0}
	partida.mala = {"ervas": 3, "garrafas": 0, "especiais": 0, "doses": 0}
	partida.guardar()
	conferir("a partida antiga abre", partida.carregar(), true)
	conferir("com os ramos novos no começo", [partida.nivel("medicina"), partida.nivel("vigor"), partida.mala.ervas, partida.mala.venenos], [2, 1, 3, 0])
	partida.free()


func testar_receitar() -> void:
	var paga := {"dinheiro": 10, "honra": 10, "fama": 5}
	var perde := {"dinheiro": 0, "honra": -5, "fama": -3}
	conferir("do jeito simples, no nível 1, nada muda", Habilidades.efeito_da_receita(paga, "certo", "simples", 1), paga)
	conferir("cada nível rende uma moeda", Habilidades.efeito_da_receita(paga, "certo", "simples", 3).dinheiro, 12)
	conferir("cobrar caro dobra", Habilidades.efeito_da_receita(paga, "certo", "caro", 3).dinheiro, 24)
	conferir("de graça é de graça", Habilidades.efeito_da_receita(paga, "certo", "graca", 5).dinheiro, 0)
	conferir("quem pagou caro e não sarou cobra o dobro", Habilidades.efeito_da_receita(perde, "errado", "caro", 3).honra, -10)
	conferir("os jeitos abrem com o nível", [1, 2, 3].map(func(n: int) -> int: return Habilidades.jeitos_para(n).size()), [2, 3, 4])
	conferir("o olho treinado", [1, 3, 4, 5].map(Habilidades.sinais_de_vista), [0, 0, 1, 2])
	var partida: Node = nova_partida()
	var fez: Dictionary = partida.atender("Tonho", "tratar", "maleita", "quinino", false, {}, "graca")
	conferir("de graça: honra na hora e na cura, e moeda só a do remédio", [fez.honra, fez.dinheiro], [14, -4])
	conferir("receitar de graça ensina carisma", [partida.pontos.prescrever, partida.pontos.carisma], [2, 2])
	partida.free()


func testar_corpo() -> void:
	var partida: Node = nova_partida()
	partida.alimentar(-200, 5)
	conferir("fome e sede ficam entre 0 e 100", [partida.fome, partida.sede], [100, 15])
	conferir("com fome, fica fraco", partida.fraco(), true)
	partida.vida = 50
	partida.dormir()
	conferir("fome demais tira vida de noite", partida.vida, 45)
	conferir("e a manhã avisa", "fome" in partida.avisos, true)
	partida.comecar()
	partida.vida = 50
	partida.dormir()
	conferir("alimentado, a noite cura o de sempre", partida.vida, 100)

	partida.doente = "pneumonia"
	partida.cama = 4
	partida.dormir()
	conferir("doente, não passa de 60 de vida", [partida.vida, partida.cama], [60, 3])
	partida.dinheiro = 10
	partida.tratar_de_si()
	conferir("o xarope cura e custa duas moedas", [partida.doente, partida.dinheiro, partida.pontos.saude], ["", 8, 7])
	partida.doente = "resfriado"
	conferir("para resfriado não há remédio", partida.pode_se_tratar(), false)
	partida.sarar()
	conferir("ninguém adoece com risco zero", partida.arriscar("maleita", 0.0), false)
	conferir("quem tem saúde arrisca menos", Habilidades.chance_de_adoecer(0.1, 5, false) < Habilidades.chance_de_adoecer(0.1, 1, false), true)

	partida.comecar()
	var segundos := 0
	while partida.correr(1.0):
		segundos += 1
	conferir("no nível 1 corre uns 14 segundos", segundos in [13, 14], true)
	conferir("correr até o fim ensina vigor", partida.pontos.vigor, 1)
	partida.descansar(3.0)
	conferir("três segundos devolvem metade", is_equal_approx(partida.folego, 0.5), true)
	conferir("vigor segura o golpe", [Habilidades.dano_sofrido(20, 1), Habilidades.dano_sofrido(20, 5)], [20, 15])
	partida.free()


func testar_capoeira() -> void:
	const Capoeira = preload("res://regras/capoeira.gd")
	const Luta = preload("res://vila/luta.gd")
	conferir("três certas ensinam, três erradas mandam para casa", [Capoeira.aula(2, 2), Capoeira.aula(3, 2), Capoeira.aula(2, 3)], ["seguir", "aprendeu", "amanha"])
	conferir("por que o mestre recusa", [Capoeira.recusa(0, -21, false, 100), Capoeira.recusa(0, 0, true, 100), Capoeira.recusa(0, 0, false, 19), Capoeira.recusa(3, 0, false, 100), Capoeira.recusa(0, 0, false, 100)],
		["honra", "amanha", "vida", "sabe_tudo", ""])
	conferir("a lei é de 1890", [Capoeira.suspeita(1889), Capoeira.suspeita(1890)], [0, Capoeira.SUSPEITA])
	conferir("o descanso enche de 0 a 1", [Capoeira.pronto(0, 4.0), Capoeira.pronto(0, 2.0), Capoeira.pronto(0, 0.0)], [0.0, 0.5, 1.0])
	conferir("todo golpe tem animação", Capoeira.GOLPES.all(func(golpe: Dictionary) -> bool: return Luta.GOLPES.has(golpe.gesto) and golpe.gesto in Luta.PERNAS), true)
	var falas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/capoeira.json"))
	conferir("e uma frase do mestre", falas.aprendeu.size(), Capoeira.GOLPES.size())


# A promessa mais importante: ninguém morre sem um dia inteiro de aviso.
func testar_sina() -> void:
	const Sina = preload("res://regras/sina.gd")
	var partida: Node = load("res://regras/partida.gd").new()
	conferir("o motivo sai do que foi feito", [Sina.motivo("povo", true, true), Sina.motivo("x", true, true), Sina.motivo("x", false, true), Sina.motivo("x", false, false)], ["povo", "veneno", "odio", "engano"])
	conferir("vem primeiro quem jurou primeiro", [Sina.quem_vem({"a": {"dia": 5}, "b": {"dia": 4}}, 6), Sina.quem_vem({"a": {"dia": 5}}, 4)], ["b", ""])
	partida.inimigos.append("Osorio")
	partida.dormir()
	partida.dormir()
	conferir("dois recados sem resposta ainda são recados", [partida.juras.size(), "Osorio" in partida.inimigos], [0, true])
	partida.dormir()
	conferir("no terceiro, a jura, e o aviso de manhã", [partida.juras.Osorio.motivo, "jura:Osorio" in partida.avisos, partida.inimigos], ["engano", true, []])
	conferir("no dia do aviso ninguém vem", partida.quem_manda_matar(), "")
	partida.dormir()
	conferir("no dia seguinte, vem", partida.quem_manda_matar(), "Osorio")
	partida.adiar_a_jura("Osorio")
	conferir("quem foge ganha um dia", partida.quem_manda_matar(), "")
	partida.aproximar("Osorio", 100)
	conferir("quem volta a gostar desiste", partida.juras.size(), 0)
	partida.honra = -100
	for i in 60:
		if partida.juras.is_empty():
			partida.contar_as_cobrancas()
	conferir("a vila também se junta contra quem não presta", partida.juras.get("povo", {}).get("motivo", ""), "povo")
	partida.honra = 0
	partida.contar_as_cobrancas()
	conferir("e perdoa quem muda", partida.juras.size(), 0)
	partida.inimigos.clear()
	partida.intimidade = {"Firmino": -90}
	partida.obitos.append("Firmino")
	partida.jurar_de_morte()
	conferir("morto não jura ninguém", partida.inimigos, [])
	partida.obitos.append("Salustiano")
	partida.fama = 100
	conferir("nem sai da cova por inveja", "Salustiano" in partida.quem_quer_vir(), false)
	partida.obitos.clear()
	conferir("mas o invejoso vivo vem", "Salustiano" in partida.quem_quer_vir(), true)
	partida.jurar_de_morte()
	conferir("e o mesmo homem vivo jura", partida.inimigos, ["Firmino"])
	conferir("ao enterro vai quem gostava, na ordem", Sina.quem_chora({"Zefa": 80, "Juca": 95, "Tonho": 10}), ["Juca", "Zefa"])
	var falas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/sina.json"))
	conferir("cada motivo tem aviso, fala, matador e fim", ["veneno", "odio", "engano", "povo"].all(func(motivo: String) -> bool:
		return falas.avisos.has(motivo) and falas.falas.has(motivo) and falas.matador.has(motivo) and falas.morto.has(motivo)), true)
	partida.free()


func testar_briga() -> void:
	conferir("guarda: abaixada, em cima da hora e levantada antes", [-1.0, 0.1, 0.8].map(func(ha: float) -> int: return Briga.dano_que_passa(25, ha)), [25, 0, 7])
	conferir("com o bêbado não adianta conversa", [Briga.fechado("bebado", "persuadir"), Briga.fechado("bebado", "intimidar")], [true, false])
	conferir("o bravo só escuta depois de apanhar", [Briga.fechado("bravo", "pagar"), Briga.fechado("bravo", "pagar", true)], [true, false])
	# As contas do docs/passo-18: 25 + 30 do medroso + 20 do facão + 2 vitórias = 79.
	conferir("a soma do medo", Briga.chance("intimidar", "medroso", 25, 20, 2), 79)
	conferir("nunca é certo nem impossível", [Briga.chance("intimidar", "medroso", 90, 30, 5, true), Briga.chance("persuadir", "bravo", 0)], [95, 5])
	conferir("se defender rende fama", Briga.fim("venceu"), {"dinheiro": 0, "honra": 0, "fama": 4, "suspeita": 0})
	conferir("começar a briga gasta tudo o que ela rendeu", Briga.fim("venceu", true), {"dinheiro": 0, "honra": -5, "fama": 0, "suspeita": 20})
	conferir("facão contra mão vazia pesa", Briga.fim("venceu", false, "facao"), {"dinheiro": 0, "honra": -3, "fama": 4, "suspeita": 15})
	conferir("contra outro armado, não", Briga.fim("venceu", false, "facao", true).suspeita, 0)
	conferir("ninguém vem nos dois primeiros dias, e o primeiro vem com certeza",
		[Briga.vem_alguem(1, false, 0, 0.0), Briga.vem_alguem(2, false, 0, 0.99), Briga.vem_alguem(4, true, 0, 0.5), Briga.vem_alguem(4, true, -20, 0.5)], [false, true, false, true])
	var perigo: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/perigo.json"))
	var t: Dictionary = perigo.briga
	for humor: String in Briga.HUMORES:
		conferir("o %s tem nome, grito, fala e motivos" % humor, t.nomes.has(humor) and t.gritos.has(humor) and t.falas.has(humor)
			and t.fechado[humor].has_all(Briga.HUMORES[humor].fecha), true)
	conferir("toda arma tem texto na venda", t.arsenal.has_all(Briga.ARMAS.keys()), true)
	conferir("todo fim de briga tem frase", t.fins.has_all(Briga.FINS.keys().filter(func(como: String) -> bool: return como != "comecou")), true)
	conferir("todo jeito de conversar é conhecido", (t.respostas + perigo.encontros.capanga.respostas).all(func(r: Dictionary) -> bool:
		return r.jeito in ["persuadir", "intimidar", "desculpar", "pagar"]), true)
	var partida := nova_partida()
	partida.dinheiro = 50
	conferir("sem garrucha não se compra chumbo", partida.comprar_arma("chumbo"), false)
	conferir("a garrucha já vem carregada", [partida.comprar_arma("garrucha"), partida.arma, partida.chumbo, partida.dinheiro], [true, "garrucha", 1, 5])
	conferir("e o chumbo vem de três em três", [partida.comprar_arma("chumbo"), partida.chumbo, partida.dinheiro], [true, 4, 1])
	partida.trocar_de_arma()
	conferir("depois da última arma vem a mão vazia", partida.arma, "")
	conferir("o fôlego acaba depois de alguns golpes", range(6).map(func(_i: int) -> bool: return partida.gastar_folego(16)), [true, true, true, false, false, false])
	partida.fama = 50
	partida.acabar_briga("venceu")
	partida.acabar_briga("fugiu")
	conferir("a vila conta as brigas", [partida.fama, partida.brigas], [52, {"venceu": 1, "fugiu": 1}])
	partida.free()


func testar_reputacao() -> void:
	conferir("o nome na vila", [[0, 50], [30, 80], [-30, 80], [0, 80], [30, 40], [-30, 40], [0, 20]].map(func(par: Array) -> String:
		return Reputacao.nome(par[0], par[1])), ["comum", "respeitado", "charlatao", "famoso", "discreto", "malvisto", "malvisto"])
	conferir("o preço para quem é comum, querido e desonrado", [Reputacao.preco(20, 0, 50), Reputacao.preco(20, 0, 70), Reputacao.preco(20, -30, 50)], [20, 19, 23])
	conferir("e nada custa zero", [Reputacao.preco(1, 0, 100), Reputacao.preco(0, -100, 0)], [1, 0])
	conferir("uma pergunta é depressa, quatro com exame é devagar", [Reputacao.ritmo(Reputacao.minutos(1, 0)),
		Reputacao.ritmo(Reputacao.minutos(3, 0)), Reputacao.ritmo(Reputacao.minutos(4, 1))], ["depressa", "normal", "devagar"])
	conferir("quem julga precisa de cinco casos", [Reputacao.mao(4, 4), Reputacao.mao(4, 5), Reputacao.mao(2, 5), Reputacao.mao(3, 5)],
		["", "mao_certa", "mao_errada", ""])

	var partida: Node = nova_partida()
	var pressa: Dictionary = partida.atender("Tonho", "tratar", "maleita", "limao", false, {}, "simples", 0)
	conferir("errar depressa custa 3 de honra a mais", pressa.honra, -8)
	partida.pendentes[0].dia = 2
	partida.dormir()
	conferir("e entra na conta dos tratamentos", [partida.tratados, partida.acertos], [1, 0])
	partida.fama = 90
	conferir("a fama traz mais um doente", partida.doentes_por_dia(), 3)
	partida.fama = 10
	conferir("e a falta dela leva um embora", partida.doentes_por_dia(), 1)

	partida.comecar()
	conferir("faltam 15 de fama: 30 pontos a menos na porteira", partida.chance_na_porteira(1, false), partida.chance_de_convencer() - 30)
	conferir("a cidade de depois ainda não abre", partida.tentar_porteira(2, false), false)
	partida.pontos.oratoria = 100
	partida.fama = 64
	var abriu := false
	for i in 40:
		partida.feito_hoje.clear()
		abriu = abriu or partida.tentar_porteira(1, false)
	conferir("de tanto pedir, a porteira abre uma vez só", [abriu, partida.cidades_abertas], [true, 2])
	partida.free()


# O nome do jogo mudou, mas a pasta das partidas guardadas não pode mudar junto.
func testar_nome() -> void:
	conferir("o jogo se chama O Doutor", ProjectSettings.get_setting("application/config/name"), "O Doutor")
	conferir("a partida continua na pasta de sempre", OS.get_user_data_dir().ends_with("/Godot/app_userdata/O Doutor da Vila"), true)


# --- A viagem até a capital --------------------------------------------------

func testar_mapa_visto() -> void:
	var grade := Mapa.novo()
	conferir("o mapa começa escuro", [grade.size(), Mapa.por_cento(grade)], [Mapa.COLUNAS * Mapa.LINHAS, 0])
	conferir("olhar em volta clareia", [Mapa.ver(grade, Vector3.ZERO), Mapa.visto(grade, Vector3(3, 0, 3)), Mapa.visto(grade, Vector3(0, 0, 80))], [true, true, false])
	conferir("olhar de novo não muda nada", Mapa.ver(grade, Vector3.ZERO), false)
	conferir("fora do mundo não há o que ver", [Mapa.ver(grade, Vector3(0, 0, 9000)), Mapa.visto(grade, Vector3(900, 0, 0))], [false, false])
	for linha in Mapa.LINHAS:
		for coluna in Mapa.COLUNAS:
			Mapa.ver(grade, Mapa.meio(coluna, linha), 1.0)
	conferir("quem anda tudo chega a 100", Mapa.por_cento(grade), 100)


func testar_montaria() -> void:
	conferir("quem começa, a cavalo, anda 2,1 vezes mais", Montaria.fator("cavalo", 1, "", []), 2.1)
	conferir("com carga vai mais devagar, e o jumento sente menos",
		[Montaria.fator("cavalo", 1, "carga", []) / 2.1 < Montaria.fator("jumento", 1, "carga", []) / 1.5, Montaria.fator("jumento", 1, "carga", []) < 1.5], [true, true])
	conferir("quem monta bem quase não sente o peso", Montaria.fator("cavalo", 5, "pessoa", []) > Montaria.fator("cavalo", 1, "", []), true)
	conferir("com alforje a carga não pesa", Montaria.fator("cavalo", 1, "carga", ["alforje"]), 2.1)
	conferir("gente não vai no jumento, nem carga na mula", [Montaria.aceita("jumento", "pessoa"), Montaria.aceita("mula", "carga"), Montaria.aceita("mula", "pessoa")], [false, false, true])


func testar_posse() -> void:
	var partida := nova_partida()
	conferir("Bento começa só com o Alazão", [Posse.pode_usar("alazao", partida), Posse.pode_usar("canela", partida)], [true, false])
	conferir("o Alazão não se vende", [Posse.vender("alazao", partida), Posse.meus(partida).size()], [false, 0])
	conferir("comprar uma vez, e não duas", [Posse.comprar("canela", partida), Posse.comprar("canela", partida), Posse.meus(partida)[0].preco], [true, false, 12])
	conferir("o que é seu sai da lista da loja", Posse.a_venda(partida).any(func(um: Dictionary) -> bool: return um.id == "canela"), false)
	partida.levando = {"missao": "agua", "tipo": "carga", "nome": "", "animal": "jumento", "id": "canela"}
	conferir("animal carregado não se vende, nem aparece para vender", [Posse.vender("canela", partida), Posse.meus(partida).size()], [false, 0])
	partida.levando = {}
	conferir("vender devolve ao dono", [Posse.vender("canela", partida), Posse.e_seu("canela", partida)], [true, false])
	partida.dinheiro = 1
	conferir("sem moedas não há aluguel", [Posse.alugar("mansinha", partida), Posse.alugar("sereno", partida), partida.dinheiro], [false, true, 0])
	# As contas do docs/passo-22: 20 de fome no começo e 20 por noite.
	partida.ano = 1878
	for noite in 3:
		Bichos.passar_a_noite(partida, "alazao", "cavalo")
	conferir("três noites sem comida: 80, e ele enfraquece", [Bichos.fome(partida, "alazao"), Bichos.pressa(partida, "alazao")], [80, 0.7])
	Bichos.passar_a_noite(partida, "alazao", "cavalo")
	conferir("na quarta ele se magoa", [Bichos.fome(partida, "alazao"), Bichos.amizade(partida, "alazao")], [100, 25])
	partida.ano = 1881
	partida.bichos.alazao.fome = 0
	Bichos.passar_a_noite(partida, "alazao", "cavalo")
	conferir("depois da seca ele pasta sozinho, e a fome cresce a metade", Bichos.fome(partida, "alazao"), 10)
	Posse.comprar("mansinha", partida)
	partida.bichos.mansinha = {"amizade": -40, "fome": 100}
	Posse.passar_a_noite(partida)
	conferir("maltratado demais, foge", [Posse.e_seu("mansinha", partida), "bicho_fugiu" in partida.avisos], [false, true])
	conferir("a charrete leva gente e não leva carga, e o velocípede não leva nada",
		[Montaria.aceita("charrete", "pessoa"), Montaria.aceita("charrete", "carga"), Montaria.aceita("carroca", "carga"), Montaria.aceita("velocipede", "pessoa")], [true, false, true, false])
	var textos := ler_json("animais")
	conferir("todo animal e veículo tem dica", Posse.LISTA.values().all(func(um: Dictionary) -> bool: return textos.dicas.montar.has(um.tipo)), true)
	partida.free()


func testar_trem_e_ritos() -> void:
	conferir("o trem sai e chega parado, e no meio está no meio", [Trem.lugar(0, 100, 0.0), Trem.lugar(0, 100, 0.5), Trem.lugar(0, 100, 1.0)], [0.0, 50.0, 100.0])
	conferir("no primeiro décimo da viagem anda só 2,8% do caminho", is_equal_approx(Trem.lugar(0, 100, 0.1), 2.8), true)
	conferir("nada nasce em cima dos trilhos", [Lugares.livre(Vector3(Trem.TRILHO, 0, 420)), Lugares.livre(Vector3(46, 0, 470))], [false, true])
	var textos := ler_json("ritos")
	conferir("todo rito tem os textos de que precisa", Ritos.LISTA.keys().all(func(id: String) -> bool:
		return textos.ritos[id].has_all(["titulo", "hora", "quem", "texto", "bem", "vexame", "olhou"]) and textos.ritos[id].has("batida") == Ritos.LISTA[id].has("batida_policial")), true)
	conferir("toda casa de fé tem a sua reunião", Lugares.SAGRADOS.keys().all(func(casa: String) -> bool:
		return Ritos.LISTA.values().any(func(rito: Dictionary) -> bool: return rito.casa == casa)), true)
	conferir("a polícia bate em uma noite de cada cinco", [Ritos.como_foi("toque", 0.0, 0.19), Ritos.como_foi("toque", 0.0, 0.21), Ritos.como_foi("missa", 0.0, 0.0)], ["batida", "bem", "bem"])


func testar_jornada() -> void:
	conferir("fama 100 sem carta não abre a capital", Cidades.abertas_com(100, 1), 4)
	conferir("com a carta, abre", Cidades.abertas_com(90, 4, ["carta_da_capital"]), 5)
	conferir("a carta não pula as outras cidades", Cidades.abertas_com(70, 1, ["carta_da_capital"]), 2)
	var insistente := nova_partida()
	insistente.cidades_abertas = 4
	insistente.fama = 100
	conferir("lábia nenhuma abre a capital sem carta", [insistente.tentar_porteira(4, false), insistente.cidades_abertas, insistente.feito_hoje], [false, 4, [] as Array[String]])
	insistente.free()
	conferir("há uma porteira entre cada duas cidades", range(Cidades.PORTEIRAS.size()).all(func(i: int) -> bool:
		return Cidades.PORTEIRAS[i] > Cidades.LISTA[i].centro.z and Cidades.PORTEIRAS[i] < Cidades.LISTA[i + 1].centro.z), true)
	var textos := ler_json("jornada")
	var ids := {}
	var erros: Array[String] = []
	for m: Dictionary in textos.missoes:
		ids[m.id] = true
	for m: Dictionary in textos.missoes:
		for antes: String in m.get("depois_de", []):
			if not ids.has(antes):
				erros.append("%s depende de %s" % [m.id, antes])
		if m.get("fe", false) and not Lugares.SAGRADOS.has(m.id):
			erros.append("%s não tem casa" % m.id)
		for i in m.etapas.size():
			var etapa: Dictionary = m.etapas[i]
			if i > 0 and etapa.diario == "":
				erros.append("%s, etapa %d sem diário" % [m.id, i])
			for resposta: Dictionary in etapa.respostas:
				for fim: Dictionary in [resposta] + ([resposta.falha] if resposta.has("falha") else []):
					if fim.get("vai", 1) >= m.etapas.size() and m.etapas.size() > 1 or fim.fim == "":
						erros.append("%s, etapa %d: %s" % [m.id, i, resposta.texto])
					# Quem pega gente ou carga tem de achar, na etapa seguinte, quem recebe.
					if fim.has("leva") and not m.etapas[int(fim.vai)].get("espera_carga", false):
						erros.append("%s: ninguém recebe a carga" % m.id)
					if fim.has("final") and not textos.finais.has(fim.final):
						erros.append("%s: final sem texto" % m.id)
			# Sempre há uma saída que não pede moeda, prova nem marca.
			if not etapa.respostas.any(func(r: Dictionary) -> bool: return not (r.has("provas") or r.has("se") or r.get("dinheiro", 0) < 0)):
				erros.append("%s, etapa %d: pode ficar sem saída" % [m.id, i])
	conferir("as %d missões estão bem amarradas" % ids.size(), erros, [] as Array[String])
	var partida := nova_partida()
	var passageira: Dictionary = textos.missoes.filter(func(m: Dictionary) -> bool: return m.id == "passageira")[0]
	conferir("em 1878 a passageira espera", Jornada.aberta(partida, passageira), true)
	partida.ano = 1885
	conferir("depois da abolição no Ceará, não há de quem fugir", Jornada.aberta(partida, passageira), false)
	partida.jornada.passageira = 1
	conferir("mas quem começou pode acabar", Jornada.aberta(partida, passageira), true)
	partida.free()


# --- Efeito borboleta --------------------------------------------------------

func testar_cronica() -> void:
	var p := nova_partida()
	p.anotar("curou", "Rita")
	p.dia += 4
	p.anotar("curou", "Chico")
	conferir("a crônica conta com qualquer um", p.aconteceu("curou"), 2)
	conferir("ou com uma pessoa só", [p.aconteceu("curou", "Rita"), p.aconteceu("curou", "Tonho")], [1, 0])
	conferir("ou só nos últimos dias", [p.aconteceu("curou", "", 4), p.aconteceu("curou", "", 5)], [1, 2])
	p.anotar("plantou", "Zefa")
	conferir("um nome que ninguém cadastrou também vale", p.aconteceu("plantou", "Zefa"), 1)
	for i in Borboleta.LEMBRA + 20:
		p.anotar("passeou")
	conferir("a crônica não cresce para sempre", p.cronica.size(), Borboleta.LEMBRA)
	p.free()


func testar_ondas() -> void:
	var p := nova_partida()
	p.anotar("curou", "Firmino")
	conferir("curar o ferreiro deixa uma onda a caminho", p.ondas.map(func(o: Dictionary) -> String: return o.id), ["ferramentas"])
	conferir("ela não chega no mesmo dia", [p.ondas[0].dia > p.dia, p.mudancas], [true, [] as Array[String]])
	p.anotar("curou", "Firmino")
	conferir("e só vem uma vez por pessoa", p.ondas.size(), 1)
	for i in 4:
		p.dia += 1
		Borboleta.passar_a_noite(p)
	conferir("dias depois, a vila tem ferramentas", [p.mudancas, p.ondas.size()], [["ferramentas"] as Array[String], 0])
	conferir("e o menu sabe a causa e o efeito", [p.teia.size(), p.teia[0].causa, p.teia[0].de], [1, "Você curou Mestre Firmino.", 1])
	p.free()
	# A falta de ação também conta.
	p = nova_partida()
	p.noticias.append({"dia": 1, "paciente": "Rita", "acao": "tratar", "desfecho": "errado", "descoberto": false, "visitado": false})
	Borboleta.passar_a_noite(p)
	p.dia += 1
	var de_ontem: Array = p.noticias.duplicate()
	p.noticias.clear()
	Borboleta.passar_a_noite(p, de_ontem)
	conferir("quem piorou e não teve visita fica anotado", [p.aconteceu("piorou", "Rita"), p.aconteceu("nao_visitou", "Rita")], [1, 1])
	p.free()
	# As que pedem várias vezes só passam na conta certa.
	p = nova_partida()
	for i in 4:
		p.anotar("curou", "vizinho_%d" % i)
	var antes: int = p.ondas.size()
	p.anotar("curou", "vizinho_9")
	conferir("a quinta cura traz as fitas da capela", [antes, p.ondas.size()], [0, 1])
	p.free()
	var erros: Array[String] = []
	var ids := {}
	var acontecimentos: Array = Borboleta.DESFECHOS.values() + ["enganou", "nao_visitou", "bateu", "foi_preso", "bebeu_ate_cair", "deu_comida", "pedrada",
		"ateou_fogo", "apagou_fogo", "ignorou_fogo", "ajudou_na_obra", "perdeu_a_casa", "perdeu_a_loja", "reergueu", "ignorou", "morreu"]
	for caso: Dictionary in ler_json("borboleta").acasos:
		for resposta: Dictionary in caso.get("respostas", []):
			acontecimentos.append(resposta.anota)
		if not caso.get("fogo", false) and caso.id != "vendaval" and not caso.respostas.any(func(r: Dictionary) -> bool: return int(r.get("efeito", {}).get("dinheiro", 0)) >= 0):
			erros.append("%s pode ficar sem saída" % caso.id)
	for onda: Dictionary in ler_json("borboleta").ondas:
		acontecimentos.append(onda.efeito.get("anota", ""))
	for onda: Dictionary in ler_json("borboleta").ondas:
		if ids.has(onda.id):
			erros.append("%s repetida" % onda.id)
		ids[onda.id] = true
		if not onda.quando in acontecimentos:
			erros.append("%s espera %s, que ninguém anota" % [onda.id, onda.quando])
		if onda.has("quem") and Borboleta.lugar_de(onda.quem) == "" and Borboleta.acaso(onda.quem).is_empty():
			erros.append("%s fala de %s, que não existe" % [onda.id, onda.quem])
		for id: String in onda.efeito.get("sente", {}):
			if id != "ele" and Borboleta.lugar_de(id) == "":
				erros.append("%s aproxima %s, que não existe" % [onda.id, id])
	conferir("as %d ondas estão bem amarradas" % ids.size(), erros, [] as Array[String])


func testar_obras() -> void:
	var p := nova_partida()
	p.dia = 1  # dia sem chuva
	conferir("um chamuscado não vira obra", [Borboleta.danificar(p, "casa:8", "fogo", 0.1, "Rita"), p.obras.size()], [false, 0])
	Borboleta.danificar(p, "janela:8", "pedra", 1.0, "Rita")
	Borboleta.danificar(p, "loja:bodega", "boi", 1.0)
	Borboleta.danificar(p, "casa:8", "fogo", 0.5, "Rita")
	Borboleta.danificar(p, "casa:9", "fogo", 1.0, "Firmino")
	for lugar: String in p.obras:
		p.obras[lugar].vai = true
	conferir("meia casa queimada é meia obra", [p.obras["casa:8"].feito, p.obras["casa:9"].feito], [4.0, 0.0])
	conferir("cada coisa leva o seu tempo", ["janela:8", "loja:bodega", "casa:8", "casa:9"].map(func(l: String) -> int: return Borboleta.dias_que_faltam(p, p.obras[l])), [1, 6, 4, 8])
	p.mudancas.append("ferramentas")
	conferir("com as ferramentas do ferreiro, 8 dias viram 6", Borboleta.dias_que_faltam(p, p.obras["casa:9"]), 6)
	var antes: float = p.obras["casa:9"].feito
	Borboleta.ajudar(p, "casa:9", false)
	conferir("ajudar adianta meio dia e cria amizade", [p.obras["casa:9"].feito - antes, p.intimidade.Firmino > 0], [Borboleta.POR_AJUDA, true])
	p.obras["casa:9"].vai = false
	conferir("obra parada não anda", Borboleta.ritmo(p, p.obras["casa:9"]), 0.0)
	Borboleta.trabalhar(p)
	conferir("a janela fica pronta na primeira noite", p.obras.has("janela:8"), false)
	for i in 8:
		p.dia += 1
		Borboleta.trabalhar(p)
	conferir("e as que andam acabam", [p.obras.has("casa:8"), p.obras.has("loja:bodega"), p.aconteceu("reergueu", "Rita")], [false, false, 2])
	p.honra = -100
	p.mudancas.clear()
	var malvisto := Borboleta.chance_de_recomecar(p, "Rita")
	p.honra = 100
	conferir("quem é respeitado dá ânimo a quem perdeu tudo", [malvisto, Borboleta.chance_de_recomecar(p, "Rita")].map(func(x: float) -> bool: return x > 0.6), [false, true])
	p.free()


func testar_pedradas() -> void:
	var rita := {"em_casa": true, "briga": false, "santo": false, "jeito": 14, "intimidade": 0, "pedradas": 1}
	var bravo := rita.merged({"briga": true}, true)
	conferir("a mesma pedra, em horas diferentes",
		["tarde", "noite", "madrugada"].map(func(hora: String) -> String: return Borboleta.resposta_da_casa(rita, hora, 0.9)), ["reclama", "chama_o_soldado", "chama_o_soldado"])
	conferir("na casa de quem briga",
		["tarde", "noite", "madrugada"].map(func(hora: String) -> String: return Borboleta.resposta_da_casa(bravo, hora, 0.9)), ["reclama", "sai_para_brigar", "tiro"])
	conferir("amigo ri da primeira e não da terceira",
		[1, 2, 3].map(func(n: int) -> String: return Borboleta.resposta_da_casa(rita.merged({"intimidade": 60, "pedradas": n}, true), "tarde", 0.9)), ["ri", "reclama", "chama_o_soldado"])
	conferir("quem reza, reza", Borboleta.resposta_da_casa(rita.merged({"santo": true}, true), "manha", 0.9), "reza")
	conferir("casa vazia tem testemunha de dia e não tem de madrugada",
		[Borboleta.resposta_da_casa(rita.merged({"em_casa": false}, true), "tarde", 0.1), Borboleta.resposta_da_casa(rita.merged({"em_casa": false}, true), "madrugada", 0.1)], ["alguem_viu", "ninguem"])
	conferir("toda resposta tem preço e texto", Borboleta.CUSTO_DA_PEDRA.keys(), ler_json("borboleta").pedrada.keys())


func testar_acasos() -> void:
	var p := nova_partida()
	p.semente = 7
	var dias := []
	for vez in 2:
		p.acasos_vistos = {}
		p.obras = {}
		p.ondas = []
		dias.append([])
		for dia in range(2, 40):
			p.dia = dia
			p.acaso.seed = hash([p.semente, dia])
			Borboleta.sortear(p)
			dias[vez].append(p.acaso_de_hoje.get("id", ""))
	conferir("a mesma semente traz os mesmos acasos", dias[0], dias[1])
	var quantos: int = dias[0].filter(func(id: String) -> bool: return id != "").size()
	conferir("há dias com acaso e dias sem", quantos > 8 and quantos < 30, true)
	Borboleta.comecar_acaso(p, "boi")
	Borboleta.passar_a_noite(p)
	conferir("passar reto também é uma escolha", p.aconteceu("ignorou", "boi"), 1)
	p.dinheiro = 20
	Borboleta.comecar_acaso(p, "retratista")
	Borboleta.responder(p, Borboleta.acaso("retratista").respostas[0])
	conferir("responder cobra, anota e encerra", [p.dinheiro, p.aconteceu("ajudou", "retratista"), p.acaso_de_hoje.aberto], [16, 1, false])
	p.free()


# --- Missões secundárias -----------------------------------------------------

func testar_missoes() -> void:
	var partida := nova_partida()
	partida.comecar()
	var agora := Missoes.retrato(partida, "tarde", "seca")
	conferir("sem exigência, a missão se oferece", Missoes.pode({}, agora), true)
	conferir("dia 1 não basta para quem pede o dia 3", Missoes.pode({"dia": 3}, agora), false)
	conferir("honra é uma faixa, e as pontas entram", [Missoes.pode({"honra": [0, 10]}, agora), Missoes.pode({"honra": [1, 10]}, agora)], [true, false])
	conferir("a hora do dia conta", Missoes.pode({"periodo": ["noite"]}, agora), false)
	partida.sabem.Zefa = "ataca"
	conferir("a emboscada pede que alguém ataque", Missoes.pode({"alguem_ataca": true}, Missoes.retrato(partida, "noite", "seca")), true)

	var lista: Array = ler_json("missoes").missoes
	partida.dia = 9
	agora = Missoes.retrato(partida, "tarde", "seca")
	var hoje := Missoes.ofertas(lista, agora).map(func(m: Dictionary) -> String: return m.id)
	conferir("o dia inteiro oferece as mesmas", Missoes.ofertas(lista, agora).map(func(m: Dictionary) -> String: return m.id), hoje)
	var vistas := {}
	var demais := 0
	for dia in range(9, 39):
		agora.dia = dia
		var destas := Missoes.ofertas(lista, agora)
		demais += int(destas.filter(func(m: Dictionary) -> bool: return m.tipo == "estranho").size() > Missoes.ESTRANHOS_POR_DIA)
		for m: Dictionary in destas:
			vistas[m.id] = true
	conferir("nunca mais que dois estranhos por dia", demais, 0)
	var podem := lista.filter(func(m: Dictionary) -> bool: return m.tipo in ["estranho", "pedido"] and Missoes.pode(m.quando, agora))
	conferir("em trinta dias, todos os que podem aparecem", podem.filter(func(m: Dictionary) -> bool: return not vistas.has(m.id)), [])

	Missoes.ir_para(partida, "farinha", "seguir")
	conferir("começada, está andando", [Missoes.andando(partida.missoes, "farinha"), Missoes.acabou(partida.missoes, "farinha")], [true, false])
	Missoes.ir_para(partida, "farinha", "", "justica")
	conferir("sem passo, acabou", Missoes.acabou(partida.missoes, "farinha"), true)
	conferir("esperar dois dias são dois dias", [Missoes.esperou({"tipo": "esperar", "dias": 2}, {"dia": 5}, 6), Missoes.esperou({"tipo": "esperar", "dias": 2}, {"dia": 5}, 7)], [false, true])

	partida.dinheiro = 5
	conferir("sem dinheiro para a resposta, ela fica fechada", Missoes.pode_escolher(partida, {"dinheiro": -6}), false)
	partida.vida = 12
	Missoes.aplicar(partida, {"dinheiro": -9, "vida": -40, "boato": 130, "sabe": {"Luzia": "ajuda"}})
	conferir("ninguém deve moeda, cai ou passa de cem por causa de uma missão", [partida.dinheiro, partida.vida, partida.boato, partida.sabem.Luzia], [0, 10, 100, "ajuda"])
	conferir("mentir: 50 + 40/5 - 20/4", Missoes.chance_de_mentir(50, 40, 20), 53)
	conferir("intimidar: 30 + 50/2,5 + 20/5", Missoes.chance_de_intimidar(-50, 20), 54)
	var fins := [{"minimo": 5}, {"minimo": 3}, {"minimo": 0}]
	conferir("a soma dos pontos escolhe o fim", [Missoes.resultado(fins, 6).minimo, Missoes.resultado(fins, 4).minimo, Missoes.resultado(fins, 0).minimo], [5, 3, 0])

	conferir("a 3 m/s o barro não racha", Missoes.rachar(0.2, 3.0, 1.0), 0.2)
	conferir("a 6 m/s racha 0,55 por segundo", is_equal_approx(Missoes.rachar(0.2, 6.0, 1.0), 0.75), true)
	conferir("um segundo e um quarto à vista e ele vê você", Missoes.desconfiar(0.0, true, 1.25), 1.0)
	conferir("fora da vista ele esquece", is_equal_approx(Missoes.desconfiar(0.5, false, 1.0), 0.3), true)
	partida.free()


# Um nome errado no texto deixaria uma missão sem fim. Aqui se anda por todos os caminhos.
func testar_textos_das_missoes() -> void:
	var tudo := ler_json("missoes")
	var agora := Missoes.retrato(nova_partida_descartavel(), "tarde", "seca")
	var moradores: Dictionary = ler_json("moradas").moradores
	var soltos: Array[String] = []
	var ilhas: Array[String] = []
	for missao: Dictionary in tudo.missoes:
		Missoes.pode(missao.quando, agora)  # uma exigência desconhecida vira erro na tela
		var chegam := {"inicio": true}
		for nome: String in missao.passos:
			var passo: Dictionary = missao.passos[nome]
			var onde := "%s/%s" % [missao.id, nome]
			var destinos: Array = ["vai", "falhou", "venceu", "fugiu", "perdeu", "sim", "nao"].filter(func(k: String) -> bool: return passo.has(k)).map(func(k: String) -> String: return passo[k])
			for resposta: Dictionary in passo.get("respostas", []) + passo.get("resultados", []):
				for fim: Dictionary in [resposta, resposta.falha] if resposta.has("falha") else [resposta]:
					if int(fim.has("vai")) + int(fim.has("acaba")) + int(fim.has("fica")) != 1:
						soltos.append(onde + ": uma resposta sem destino, ou com dois")
					if fim.has("vai"):
						destinos.append(fim.vai)
			for destino: String in destinos:
				chegam[destino] = true
				if destino != "" and not missao.passos.has(destino):
					soltos.append(onde + " vai para " + destino)
			for quem: String in [passo.get("com", ""), passo.get("chega", ""), passo.get("leva", ""), passo.get("quem", "")]:
				if quem != "" and not passo.has("gente") and not moradores.has(quem) and not tudo.gente.has(quem):
					soltos.append(onde + " fala de " + quem)
		ilhas.append_array(missao.passos.keys().filter(func(nome: String) -> bool: return not chegam.has(nome)).map(func(nome: String) -> String: return missao.id + "/" + nome))
	conferir("todo caminho das %d missões leva a algum lugar" % tudo.missoes.size(), soltos, [] as Array[String])
	conferir("e todo passo tem quem chegue nele", ilhas, [] as Array[String])


func nova_partida_descartavel() -> RegrasPartida:
	var partida := nova_partida()
	partida.comecar()
	partida.queue_free()
	return partida


func testar_segredo() -> void:
	conferir("a soma: 20 + 50/5 + 0 = 30, ajuda", Segredo.postura(20, 50, 0), "ajuda")
	conferir("os degraus: cala, cobra, ataca", [Segredo.postura(0, 0, 0), Segredo.postura(-1, 0, 0), Segredo.postura(-36, 0, 0)], ["cala", "cobra", "ataca"])
	conferir("sem boato, não nasce boato", Segredo.boato_amanha(0, 0), 0)
	conferir("de 50, 0,45 x 0,5 x 0,5 x 100 = 11,25 e esfria 4", Segredo.boato_amanha(50, 0), 57)
	conferir("com três defensores ele encolhe", Segredo.boato_amanha(50, 3), 49)
	var fim_do_boato := func(boato: int, defensores: int) -> int:
		for noite in 200:
			boato = Segredo.boato_amanha(boato, defensores)
		return boato
	conferir("boato de 8 morre sozinho", fim_do_boato.call(8, 0), 0)
	conferir("o de 12 pega, e para perto de 90", absi(fim_do_boato.call(12, 0) - 90) <= 2, true)
	conferir("três defensores acabam com qualquer um", fim_do_boato.call(100, 3), 0)
	conferir("sem rival, ninguém cresce", Segredo.rival_amanha(-1, 10), -1)
	conferir("fama baixa alimenta o rival, e alta o encolhe", [Segredo.rival_amanha(40, 30), Segredo.rival_amanha(40, 84)], [45, 36])
	conferir("rival mais famoso leva um doente, mas nunca o último", [Segredo.doentes_que_sobram(3, 60, 50), Segredo.doentes_que_sobram(1, 60, 50), Segredo.doentes_que_sobram(3, 50, 50)], [2, 1, 3])

	var partida := nova_partida()
	partida.comecar()
	partida.marcas.append("cena_mapa")
	partida.missoes = {"farinha": {"passo": "seguir", "dia": 4, "fim": ""}}
	partida.rival = 40
	partida.dormir()
	conferir("o coronel descobre pela história", partida.sabem.has("Honorio"), true)
	partida.guardar()
	var outra := nova_partida()
	outra.comecar()
	outra.carregar()
	conferir("missões, segredo e rival voltam do arquivo", [outra.missoes.farinha.passo, outra.sabem, outra.rival], ["seguir", partida.sabem, partida.rival])
	DirAccess.remove_absolute(partida.arquivo)
	partida.free()
	outra.free()


func testar_estado() -> void:
	var partida := nova_partida()
	conferir("no primeiro dia nada pesa", partida.estados(), [] as Array[String])
	conferir("uma dose solta a língua, muitas enrolam", ["", "alegre", "tonto", "bebado"], [0.0, 0.3, 0.4, 0.6].map(Estado.de_bebida))
	var chance: int = partida.chance_de_convencer()
	partida.embriaguez = 0.6
	partida.de_pijama = true
	conferir("bêbado e de pijama: 25 pontos a menos", chance - partida.chance_de_convencer(), 25)
	conferir("e uma pergunta a menos", partida.perguntas_por_consulta(), 1)
	var antes := [partida.honra, partida.fama]
	partida.atender("Rita", "admitir", "resfriado")
	var custou := [partida.honra - antes[0], partida.fama - antes[1]]
	var sobrio := nova_partida()
	antes = [sobrio.honra, sobrio.fama]
	sobrio.atender("Rita", "admitir", "resfriado")
	conferir("atender assim custa 3 de honra e 6 de fama a mais", [sobrio.honra - antes[0] - custou[0], sobrio.fama - antes[1] - custou[1]], [3, 6])
	partida.dormir()
	conferir("dorme bêbado, acorda de ressaca e de pijama", partida.estados(), ["ressaca", "pijama"] as Array[String])
	partida.alimentar(0, 80)
	conferir("água cura a ressaca", partida.ressaca, false)
	partida.de_pijama = false
	for i in 2:
		partida.dormir()
		partida.de_pijama = false
	conferir("com quatro noites sem banho a manhã avisa", [partida.asseio.banho, "falta_banho" in partida.avisos], [4, true])
	conferir("sujo, o risco de adoecer cresce", snappedf(Estado.vezes(partida.estados(), "risco"), 0.01), 1.3)
	partida.guardar()
	var outra := nova_partida()
	outra.carregar()
	conferir("o estado fica guardado", [outra.asseio, outra.de_pijama], [partida.asseio, partida.de_pijama])
	partida.foi_preso()
	conferir("a cadeia suja três noites de uma vez e não dá pijama", [partida.asseio.banho, partida.de_pijama], [7, false])
	partida.cuidar_de_si("banho")
	partida.fome = 0
	partida.sede = 0
	partida.asseio.barba = 0
	conferir("de banho tomado e alimentado, fica bem", partida.estados(), ["bem"] as Array[String])
	conferir("e convence 5 pontos mais", partida.chance_de_convencer(), 40 + roundi(0.2 * partida.fama) + RegrasPartida.Reputacao.palavra(partida.honra))
	DirAccess.remove_absolute(partida.arquivo)
	for uma: Node in [partida, sobrio, outra]:
		uma.free()
	var textos := ler_json("asseio")
	conferir("todo estado que se vê tem nome no menu", Estado.PESOS.keys().filter(func(estado: String) -> bool: return not textos.estados.has(estado)), ["doente"])
	conferir("o soldado tem voz para o pijama", ResourceLoader.exists(Som.arquivo_da_fala("soldado", ler_json("perigo").encontros.soldado.acusa.pijama)), true)


# --- Os tipos de atendimento -------------------------------------------------

func testar_casos() -> void:
	var textos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/atendimentos.json"))
	var consulta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/consulta.json"))
	var remedios: Dictionary = textos.remedios.merged(consulta.remedios)
	var ids: Array = []
	for tipo: String in Casos.TIPOS:
		var tabela: Dictionary = Casos.TIPOS[tipo]
		ids.append_array(tabela.doencas.keys())
		conferir("%s: todo remédio certo está na lista, com nome e fala" % tipo, tabela.doencas.values().all(func(d: Dictionary) -> bool:
			return d.remedio in tabela.remedios) and tabela.remedios.all(func(r: String) -> bool: return remedios.has(r)), true)
		conferir("%s: todo sinal tem texto e um número para cada doença" % tipo, tabela.sinais.keys().all(func(sinal: String) -> bool:
			return textos.sinais.merged(consulta.sinais).has(sinal) and tabela.sinais[sinal].has_all(tabela.doencas.keys())), true)
		if tabela.sinais:
			var soma := 0.0
			for doenca: Dictionary in tabela.doencas.values():
				soma += doenca.chance
			conferir("%s: as chances somam 100%%" % tipo, is_equal_approx(soma, 1.0), true)
		if tipo != "doente" and tipo != "pedido":
			conferir("%s: há objetivo e fim de consulta" % tipo, textos.objetivo.has(tipo) and textos.agora.tratar.has(tipo), true)
	var unicos := {}
	for id: String in ids:
		unicos[id] = true
	conferir("nenhuma doença tem o nome de outra", unicos.size(), ids.size())
	# 0,38 x 0,92 = 0,3496; barriga 0,24 x 0,45 = 0,108; beribéri 0,06; Lázaro 0,01; engasgo 0,028. Total 0,5556.
	var tabela: Dictionary = Casos.TIPOS.demorado
	conferir("pálido: o amarelão sobe de 38% para 63%", roundi(Doencas.chances({"palidez": true}, false, tabela.doencas, tabela.sinais).amarelao * 100), 63)
	# Riscada a maleita, sobram 0,75. O resfriado passa de 0,35 para 0,35 / 0,75 = 47%.
	var sem_maleita: Dictionary = Doencas.chances({}, false, Doencas.DOENCAS, Doencas.SINAIS, ["maleita"])
	conferir("o remédio que falhou risca a doença", [sem_maleita.maleita, roundi(sem_maleita.resfriado * 100)], [0.0, 47])
	conferir("no primeiro dia só há o doente comum", Casos.pesos_dos_tipos(1).keys(), ["doente"])
	conferir("o mesmo tipo especial não vem duas vezes seguidas", Casos.pesos_dos_tipos(5, "bicho").has("bicho"), false)
	conferir("o doente comum pode repetir", Casos.pesos_dos_tipos(5, "doente").has("doente"), true)
	var sorteios := {}
	for i in 1000:
		var tipo := Casos.sortear_por_peso(Casos.pesos_dos_tipos(5), i / 1000.0)
		sorteios[tipo] = sorteios.get(tipo, 0) + 1
	conferir("os pesos viram frequências", absf(sorteios.doente / 1000.0 - 48.0 / 121.0) < 0.01, true)


func testar_feridas() -> void:
	var textos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/atendimentos.json"))
	for ferida: String in Casos.TIPOS.ferida.doencas:
		var ficha: Dictionary = Casos.ficha_da(ferida)
		conferir("%s: chegada e passos têm texto" % ferida, textos.chegada_ferida.has(ferida) and textos.ferida.passos.has_all(ficha.passos.keys()), true)
	var bem := ["apertar", "pinca", "limpar", "costurar"]
	# -20 + 15 + 25 + 15 + 5 = 40, mais 10 por nível de examinar.
	conferir("o tiro: 40% no nível 1 e 80% no nível 5", [Casos.chance_da_ferida("bala", bem, 1, [], false), Casos.chance_da_ferida("bala", bem, 5, [], false)], [40, 80])
	conferir("pinças somam 10 e maca soma 5", Casos.chance_da_ferida("bala", bem, 5, ["pincas"], true), 95)
	conferir("costurar antes de limpar tira 15", Casos.chance_da_ferida("bala", ["apertar", "pinca", "costurar", "limpar"], 1, [], false), 25)
	conferir("sem fazer nada, o tiro quase sempre mata", Casos.chance_da_ferida("bala", [], 1, [], false), 5)
	var parte := func(medicina: int) -> float:
		var pesos := Casos.pesos_das_feridas(medicina)
		return pesos.bala / float(pesos.values().reduce(func(a: int, b: int) -> int: return a + b))
	conferir("no começo, 4% das feridas são tiro; no nível 5, 18%", [roundi(parte.call(1) * 100), roundi(parte.call(5) * 100)], [4, 18])
	var partida := nova_partida()
	var salvos := 0
	for i in 4000:
		salvos += int(partida.operar("corte", ["apertar", "limpar", "costurar"], 1) == "curativo")
	conferir("a tela diz 80%, e perto de 80% se salvam", absf(salvos / 4000.0 - 0.8) < 0.02, true)
	partida.free()


func testar_doenca_que_anda() -> void:
	var caso := {"acao": "tratar", "desfecho": "certo", "doenca": "maleita", "fase": 1, "prescrever": 1}
	conferir("na primeira fase o remédio certo sempre cura", Casos.depois(caso, 0.999), "")
	conferir("na segunda, 80%", [Casos.depois(caso.merged({"fase": 2}, true), 0.79), Casos.depois(caso.merged({"fase": 2}, true), 0.81)], ["", "morre"])
	conferir("errar piora, e na terceira fase mata", [Casos.depois(caso.merged({"desfecho": "errado"}, true), 0.0),
		Casos.depois(caso.merged({"desfecho": "errado", "fase": 3}, true), 0.0)], ["piora", "morre"])
	conferir("resfriado e tristeza não matam", ["resfriado", "luto", "bebedeira", "espinho"].map(Casos.grave), [false, false, false, false])
	conferir("delírio de maleita, sim", Casos.grave("delirio"), true)

	var partida := nova_partida()
	partida.clinica.seed = 5
	partida.dado.seed = 1
	var rita: int = 1
	partida.fila.erase(rita)
	partida.fila.push_front(rita)
	for fase in [1, 2, 3]:
		conferir("fase %d: é ela que está na frente da fila" % fase, [partida.fila[0], partida.atendimento().fase], [rita, fase])
		partida.atender("Rita", "tratar", "pneumonia", "soro", false, {}, "simples", 30,
			{"tipo": "doente", "fase": fase, "riscadas": partida.atendimento().riscadas, "paga": 1.0})
		partida.pendentes[0].dia = partida.dia + 1
		partida.dado.seed = 1  # sem milagre
		partida.dormir()
	conferir("três erros matam", [partida.vivo("Rita"), partida.resultado_de("Rita"), partida.obitos], [false, "morreu", ["Rita"]])
	conferir("e ela não volta à fila", rita in partida.fila, false)
	conferir("o prontuário tem as três consultas", partida.prontuario.Rita.casos.map(func(c: Dictionary) -> String: return c.desfecho), ["errado", "errado", "morreu"])
	partida.fila.assign([5])
	partida.andar_a_fila()
	conferir("nem quando a fila recomeça", [partida.fila.size(), rita in partida.fila], [19, false])

	partida.comecar()
	partida.atender("Tonho", "tratar", "maleita", "soro", false, {}, "simples", 30, {"tipo": "doente", "fase": 3, "riscadas": []})
	partida.pendentes[0].dia = 2
	partida.dado.seed = 1
	partida.dormir()
	conferir("quem tem papel na história é levado, e não morre", [partida.vivo("Tonho"), partida.noticias[0].evoluiu], [true, "levado"])

	partida.comecar()
	partida.atender("Tonho", "tratar", "maleita", "soro")
	partida.pendentes[0].dia = 2
	partida.dado.seed = 1
	partida.dormir()
	conferir("o soro que falhou risca a disenteria", partida.atendimento().riscadas, ["disenteria"])
	partida.arquivo = "user://teste_diario/casos.save"
	partida.guardar()
	var outra := RegrasPartida.new()
	outra.arquivo = partida.arquivo
	outra.carregar()
	conferir("quem piorou continua na fila depois de fechar o jogo", [outra.fila[0], outra.atendimento().fase, outra.atendimento().volta], [0, 2, true])
	partida.free()
	outra.free()


func testar_prontuario() -> void:
	conferir("quem saiu bom paga mais", Casos.paga(Casos.lembranca({"acao": "tratar", "desfecho": "certo"})), 1.2)
	conferir("quem foi enganado desconfia", Casos.lembranca({"acao": "tonico", "desfecho": "outra", "descoberto": true}), "enganado")
	conferir("admitir deixa lembrança de franqueza", Casos.lembranca({"acao": "admitir", "desfecho": "doente"}), "franca")
	conferir("enquanto a notícia não chega, não há lembrança", Casos.lembranca({}), "")
	conferir("pechincha: 15% de quem é novo, 5% de quem saiu bom, 50% de quem saiu mal", ["", "boa", "ma"].map(func(l: String) -> int:
		return roundi(Casos.chance_de_pechincha(l, 0) * 100)), [15, 5, 50])
	var partida := nova_partida()
	partida.atender("Tonho", "tratar", "maleita", "quinino", false, {}, "simples", 30, {"tipo": "doente", "fase": 1, "riscadas": [], "paga": 1.2})
	conferir("antes da notícia, o resultado é vazio", partida.resultado_de("Tonho"), "")
	partida.pendentes[0].dia = 2
	partida.dormir()
	conferir("10 moedas viram 12 para quem lembra bem", partida.dinheiro, 6 + 12)
	conferir("e o prontuário guarda", [partida.resultado_de("Tonho"), partida.lembranca_de("Tonho")], ["certo", "boa"])
	var ervas: int = partida.mala.ervas
	conferir("trocar por ervas não rende moeda", [partida.pechinchar("Tonho", "ervas").paga, partida.mala.ervas], [0.0, ervas + 2])
	partida.casos_ligados = false
	partida.dia = 9
	conferir("desligado, só vem o doente comum", partida.atendimento().tipo, "doente")
	partida.free()


func testar_pedidos() -> void:
	var textos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/atendimentos.json"))
	var sabidos := ["id", "texto", "fim", "falha", "dinheiro", "honra", "fama", "suspeita", "intimidade", "fome", "sede", "ervas", "garrafas", "pratica", "veneno", "dose", "recado"]
	for pedido: Dictionary in textos.pedidos:
		conferir("%s: efeitos conhecidos, e sempre há uma saída de graça" % pedido.id, pedido.respostas.all(func(r: Dictionary) -> bool:
			return r.has_all(["id", "texto", "fim"]) and r.keys().all(func(chave: String) -> bool: return chave in sabidos))
			and pedido.respostas.any(func(r: Dictionary) -> bool: return not r.has("veneno") and not r.has("dose") and not r.has("garrafas") and r.get("ervas", 0) >= 0), true)
	var partida := nova_partida()
	partida.mala.venenos = 1
	var vender: Dictionary = textos.pedidos[0].respostas[0]
	partida.atender_pedido("Rita", "vidro", vender)
	conferir("vender veneno gasta o vidro, suja a honra e chama a polícia", [partida.mala.venenos, partida.dinheiro, partida.honra, partida.suspeita], [0, 22, -12, 20])
	conferir("e conta como atendimento", [partida.atendidos_hoje, partida.prontuario.Rita.pedidos.size()], [1, 1])
	partida.dormir()
	conferir("de manhã a vila conta o que houve", vender.recado in partida.avisos, true)
	partida.free()


# --- A vida dos moradores ----------------------------------------------------

func testar_vida() -> void:
	# As contas, com os números da lei de Gompertz feitos à mão.
	conferir("aos 30 anos o risco é de 4 em mil", is_equal_approx(Vida.risco_por_ano(30), 0.004), true)
	conferir("aos 70 é de 8 em cem", absf(Vida.risco_por_ano(70) - 0.0803) < 0.0001, true)
	conferir("o risco dobra em 9 anos", absf(Vida.risco_por_ano(60) / Vida.risco_por_ano(51) - 2.0) < 0.05, true)
	conferir("24 quinzenas juntas dão o risco do ano", is_equal_approx(1.0 - pow(1.0 - Vida.risco_por_quinzena(70), 24), Vida.risco_por_ano(70)), true)
	conferir("cabelo: preto aos 35, meio branco aos 55, branco aos 75", [Vida.brancura(35), Vida.brancura(55), Vida.brancura(75)], [0.0, 0.5, 1.0])
	conferir("criança cresce de 85 cm a 1,55 m", [Vida.altura_de_crianca(2), Vida.altura_de_crianca(14)].map(func(m: float) -> float: return snappedf(m, 0.01)), [0.85, 1.55])

	var p := nova_partida()
	conferir("os moradores do começo", p.povo.gente.size(), Vida.ler().gente.size())
	var gente: Array = Vida.moradores(p)
	var tortos: Array = []
	for a: String in gente:
		for b: String in gente:
			if a != b and (Vida.laco(p, a, b) != Vida.laco(p, b, a) or absf(Vida.afinidade_de_ideias(a, b)) > 60.001):
				tortos.append([a, b])
	conferir("o laço é o mesmo dos dois lados e não passa do teto", tortos, [])

	# Uma gravidez inteira.
	p.povo.gente.Rita.merge({"estado": "casado", "com": "Juca", "gravida": Vida.GRAVIDEZ}, true)
	p.povo.gente.Juca.merge({"estado": "casado", "com": "Rita"}, true)
	for i in Vida.GRAVIDEZ - 1:
		Vida.viver_quinzena(p, "Rita", false)
	conferir("dezessete noites depois ainda não nasceu", [p.povo.gente.Rita.gravida, p.povo.gente.Rita.filhos.size()], [1, 0])
	Vida.viver_quinzena(p, "Rita", false)
	conferir("na décima oitava nasce, e é filho dos dois", [p.povo.gente.Rita.filhos.size(), p.povo.gente.Juca.filhos.size()], [1, 1])

	# Casar muda de casa, e a casa de quem saiu fica vaga.
	p = nova_partida()
	Vida.casar(p, "Juca", "Rita")
	var muda: String = "Juca" if p.povo.gente.Juca.mora != "" else "Rita"
	conferir("um dos dois muda para a casa do outro", [p.povo.gente.Juca.com, p.povo.gente.Rita.com, Vida.casa_de(p, muda)], ["Rita", "Juca", -1])
	conferir("e a casa antiga fica vaga", p.povo.vagas.keys(), [str(int(Vida.casas_do_comeco()[muda]))])
	conferir("quem casou não pede mais o bilhete", Vida.favor_vale(p, {"id": "bilhete_do_juca", "quem": "Juca", "leva_a": "Rita"}), false)

	# Morte: viúvo, luto, fila do consultório e cena.
	Vida.sair(p, muda, "morreu", true)
	var fica: String = "Rita" if muda == "Juca" else "Juca"
	conferir("quem fica é viúvo e de luto", [p.povo.gente[fica].estado, p.povo.gente[fica].com, p.povo.gente[fica].luto], ["viuvo", "", Vida.LUTO])
	conferir("quem morreu não mora mais aqui", [Vida.mora(p, muda), Vida.posicao_na_fila(muda) in p.fichas_da_vila()], [false, false])
	conferir("e há um velório", p.povo.cenas.map(func(cena: Dictionary) -> String: return cena.tipo), ["velorio"])

	# Alguém chega numa casa vaga, e pedir para ficar segura quem ia.
	p = nova_partida()
	p.povo.vagas["30"] = Vida.DESCANSO_DA_CASA
	while p.povo.gente.size() == Vida.ler().gente.size():
		Vida.chegar(p, true)
	var novo: String = p.povo.gente.keys()[-1]
	conferir("o morador novo fica com a casa vaga", [Vida.casa_de(p, novo), p.povo.vagas.size(), Vida.mora(p, novo)], [30, 0, true])
	p.povo.cenas = [{"tipo": "partida", "quem": novo}]
	Vida.ficar(p, novo)
	Vida.fechar_cenas(p)
	conferir("convencido, ele fica", [p.povo.cenas, Vida.mora(p, novo)], [[], true])
	p.povo.cenas = [{"tipo": "partida", "quem": novo}]
	Vida.fechar_cenas(p)
	conferir("sem o doutor, ele vai", [Vida.mora(p, novo), p.povo.vagas.keys()], [false, ["30"]])

	# Uma partida de antes deste sistema.
	p.povo = {}
	p.vida_ligada = true
	p.dormir()
	conferir("partida antiga ganha a sua gente", p.povo.gente.size() >= Vida.ler().gente.size(), true)

	# O envelhecer do corpo soma, nunca troca a ficha.
	var antes: Dictionary = {"porte": 1.0, "altura": 1.7, "cor_cabelo": "000000"}
	var depois := Aparencia.envelhecer(antes, {"porte": 0.1, "barriga": 0.03, "altura": -0.02, "postura": 0.1, "rugas": true, "luto": false, "branco": 1.0})
	conferir("o corpo muda e a ficha não", [antes.porte, snappedf(depois.porte, 0.01), depois.cor_cabelo, depois.rugas], [1.0, 1.1, "e4e0d8", true])

	# Toda fala que eles podem dizer tem gravação, para qualquer par que se encontre.
	var mudas := {}
	gente = Vida.ler().gente.keys() + Vida.ler().vindos.keys()
	gente = gente.filter(func(id: String) -> bool: return id != "vizinho_30")
	for a: String in gente:
		for b: String in gente:
			if a == b:
				continue
			var falas: Array = Vida.conversa(a, b)
			for i in falas.size():
				gravada(mudas, a if i % 2 == 0 else b, falas[i])
			gravada(mudas, a, Vida.costume(a, Vida.ler().replicas.ataca))
			gravada(mudas, a, Vida.costume(a, Vida.ler().replicas.revida))
			gravada(mudas, a, Vida.costume(a, Vida.ler().replicas.pazes))
		gravada(mudas, a, Vida.ficha(a).dor)
	for id: String in Vida.ler().vindos:
		var ficha: Dictionary = Vida.ler().vindos[id]
		for fala: String in ficha.cafe + ficha.falas.values() + [ficha.chega, ficha.grato]:
			gravada(mudas, id, fala)
	conferir("toda fala da vida deles tem voz", mudas.keys(), [])


# Morrer nas mãos do doutor e morrer de velho são a mesma coisa para a vila inteira.
func testar_quem_se_foi() -> void:
	var p := nova_partida()
	p.casos_ligados = true
	p.sabem = {"Chico": "ataca", "Rita": "cala"}
	p.missoes = {"carta_do_chico": {"passo": "divida", "dia": 1, "fim": ""}}
	conferir("quem espera carta não vai embora", Vida.ocupado(p, "Chico"), true)
	p.anotar("curou", "Chico")
	conferir("a horta de Chico já vem", p.ondas.size(), 1)
	var casa := Vida.casa_de(p, "Chico")
	p.fila.erase(Vida.posicao_na_fila("Chico"))
	p.fila.push_front(Vida.posicao_na_fila("Chico"))
	p.atender("Chico", "tratar", "pneumonia", "soro", false, {}, "simples", 30, {"tipo": "doente", "fase": 3, "riscadas": []})
	p.pendentes[0].dia = 2
	p.dado.seed = 1  # sem milagre
	p.vida_ligada = true
	p.destino.seed = 3
	p.dormir()
	conferir("morreu para a medicina e para a vila", [p.vivo("Chico"), "Chico" in p.obitos, p.povo.foram.get("Chico", {}).get("como")], [false, true, "morreu"])
	conferir("há um velório nessa manhã", p.povo.cenas.any(func(cena: Dictionary) -> bool: return cena.tipo == "velorio" and cena.quem == "Chico"), true)
	conferir("a casa ficou vazia", [Borboleta.dono_da(p, casa), p.povo.vagas.has(str(casa))], ["", true])
	conferir("o segredo foi com ele, e a carta também", [p.sabem.keys(), p.missoes.carta_do_chico.passo], [["Rita"], ""])
	conferir("e a missão dele não se oferece mais", Missoes.ha_gente(p, "carta_do_chico"), false)
	for i in 6:
		p.dormir()
	conferir("ninguém planta horta depois de morto", "horta" in p.mudancas, false)
	conferir("mas o sino toca", p.teia.any(func(fio: Dictionary) -> bool: return "sino" in fio.efeito and "Chico" in fio.efeito), true)
	conferir("e o velório passa", p.povo.cenas.any(func(cena: Dictionary) -> bool: return cena.quem == "Chico"), false)
	p.free()

	p = nova_partida()
	p.vida_ligada = true
	p.anotar("curou", "Filo")
	var casada := false
	for i in 14:
		p.dormir()
		if p.teia.any(func(fio: Dictionary) -> bool: return "Filó casou" in fio.efeito):
			casada = p.povo.gente.Filo.estado == "casado"
			break
	conferir("a notícia do casamento de Filó só sai depois do casamento", casada, true)
	p.free()


func gravada(mudas: Dictionary, id: String, fala: String) -> void:
	var quem: String = ler_json("vila").nomes.get(id, Vida.nome(id))  # a voz de Nicolau é a de "Nicolau, o mascate"
	if not ResourceLoader.exists(Som.arquivo_da_fala(quem, fala)):
		mudas["%s: %s" % [id, fala]] = true


# Dez vilas diferentes, cento e sessenta noites cada uma, com os pulos de ano da história. Nenhuma pode quebrar.
func testar_anos_da_vila() -> void:
	var soma := {}
	var problemas: Array = []
	for semente in 10:
		var p := nova_partida()
		p.destino.seed = semente
		p.corpo.seed = semente
		for noite in 160:
			Vida.amanhecer(p)
			p.data += 1 if noite % 40 != 39 else 500
			for cena: Dictionary in p.povo.cenas:
				soma[cena.tipo] = soma.get(cena.tipo, 0) + 1
			problemas.append_array(vila_torta(p, semente, noite))
		for nova: Dictionary in p.povo.novidades:
			soma["(livro) " + nova.tipo] = soma.get("(livro) " + nova.tipo, 0) + 1
		soma.gente = soma.get("gente", 0) + Vida.moradores(p).size()
		soma.foram = soma.get("foram", 0) + p.povo.foram.size()
	print("dez vilas: ", soma)
	conferir("nenhuma vila ficou torta", problemas.slice(0, 5), [])
	for tipo: String in ["casamento", "velorio", "partida", "chegada", "briga"]:
		conferir("%s acontece" % tipo, soma.get(tipo, 0) > 0, true)
	conferir("a vila não se esvazia", soma.gente / 10.0 > 22.0, true)


# O que tem de valer sempre, aconteça o que acontecer.
func vila_torta(p: RegrasPartida, semente: int, noite: int) -> Array:
	var ruins: Array = []
	var casas := {}
	for id: String in Vida.moradores(p):
		var dele: Dictionary = p.povo.gente[id]
		var casa := Vida.casa_de(p, id)
		if casa < 0 and dele.mora == "":
			continue  # Zé dorme onde dá
		if casa >= 0 and (casas.has(casa) or p.povo.vagas.has(str(casa))):
			ruins.append([semente, noite, "casa com dois donos", id, casa, casas.get(casa, "vaga")])
		casas[casa] = id
		if dele.mora != "" and not Vida.mora(p, dele.mora):
			ruins.append([semente, noite, "mora com quem não está", id])
		if dele.com != "" and (not Vida.mora(p, dele.com) or p.povo.gente[dele.com].com != id):
			ruins.append([semente, noite, "casado com quem não está", id])
	for id: String in Vida.NAO_SAEM:
		if not Vida.mora(p, id):
			ruins.append([semente, noite, "a história perdeu alguém", id])
	if p.fila.is_empty() or p.fila.any(func(i: int) -> bool: return not i in p.fichas_da_vila()):
		ruins.append([semente, noite, "fila", p.fila])
	return ruins


# --- Eleições e coronéis -----------------------------------------------------

func testar_votos() -> void:
	var partida := nova_partida()
	conferir("41 votos antes da lei", Politica.total_de_votos(partida), 41)
	partida.ano = 1881
	conferir("e 7 depois, três deles de mortos", [Politica.total_de_votos(partida), Politica.votos_de("mortos", partida)], [7, 3])
	partida.ano = 1878
	Politica.abrir_campanha(partida)
	for bloco: String in Politica.BLOCOS:
		var soma := 0.0
		for parte: float in Politica.partes(bloco, partida).values():
			soma += parte
		conferir("as partes de %s somam 1" % bloco, is_equal_approx(soma, 1.0), true)
	# As contas do docs/passo-25: e^1,4 = 4,055 contra três e^0 = 1. 4,055 / 7,055 = 57%.
	conferir("Honório leva 57% dos devedores", roundi(Politica.partes("Juca", partida).Honorio * 100), 57)
	Politica.mudar("Zefa", "Florencio", 18, partida)
	var partes := Politica.partes("Zefa", partida)
	conferir("dez pontos a mais valem 2,7 vezes", roundi(partes.Florencio / partes.Teodorico * 10), 27)
	conferir("a roleta para na fatia certa", [0.0, 0.59, 0.61, 0.99, 1.0].map(func(s: float) -> String:
		return Politica.sortear({"a": 0.6, "b": 0.4}, s)), ["a", "a", "b", "b", "b"])
	# A amostra: em mil pesquisas, a média chega perto da parte de verdade entre os vivos.
	partida.dinheiro = 100000
	var de_verdade := 0.0
	for bloco in Politica.JURADOS:
		de_verdade += Politica.partes(bloco, partida).Honorio * Politica.votos_de(bloco, partida) / 35.0
	var media := 0.0
	var longe := 0
	for i in 1000:
		var n: int = Politica.pesquisar(partida).Honorio
		media += n / 1000.0
		longe += int(absf(n - de_verdade * 10) > 3.0)
	conferir("a pesquisa acerta na média (%.2f de %.2f)" % [media, de_verdade * 10], absf(media - de_verdade * 10) < 0.15, true)
	conferir("e quase nunca erra por mais de três (%d em mil)" % longe, longe < 80, true)
	partida.free()


func testar_campanha() -> void:
	var partida := nova_partida()
	conferir("no começo ninguém governa", [partida.politica.governo, Politica.fase(partida)], ["", "fechada"])
	while partida.dia < 5:
		partida.dormir()
	conferir("a campanha abre cinco dias antes", [Politica.fase(partida), Politica.dias_ate(partida), partida.politica.recados[0].chave], ["campanha", 5, "abriu"])
	conferir("sem candidato, não se pede voto", Politica.pedir("Juca", "convencer", partida), false)
	conferir("a palavra é uma só", [Politica.apoiar("Florencio", partida), Politica.apoiar("Honorio", partida)], [true, false])
	conferir("e os outros coronéis reparam", [partida.afinidade("Florencio"), partida.afinidade("Honorio"), partida.afinidade("Hermengarda")], [10, -6, -6])
	partida.dinheiro = 100
	conferir("comprar os nove devedores custa 18", [Politica.pedir("Juca", "comprar", partida), partida.dinheiro, partida.honra, partida.suspeita], [true, 82, -6, 8])
	conferir("uma vez por dia", Politica.pedir("Juca", "comprar", partida), false)
	var honra: int = partida.honra
	Politica.pedir("Zefa", "livrar", partida)
	partida.feito_hoje.clear()
	Politica.pedir("Zefa", "livrar", partida)
	conferir("soltar duas vezes a mesma turma não é honra em dobro", partida.honra, honra + 3)
	conferir("solta, a turma fica dividida", Politica.como_esta("Zefa", partida), "dividido")
	Politica.riscar_mortos(partida)
	conferir("morto riscado não vota", Politica.total_de_votos(partida), 35)
	partida.arquivo = "user://teste_politica.save"
	partida.guardar()
	var antes := str(partida.politica)
	partida.comecar()
	conferir("a campanha fica guardada", [partida.carregar(), str(partida.politica) == antes], [true, true])
	DirAccess.remove_absolute(partida.arquivo)
	while partida.dia < 10:
		partida.dormir()
	conferir("no décimo dia se vota", Politica.fase(partida), "votacao")
	var conta := Politica.apurar(partida, "Florencio")
	conferir("36 papéis: 35 vivos e o seu", [conta.total, conta.papeis.size(), conta.votos.values().reduce(func(a: int, b: int) -> int: return a + b)], [36, 36, 36])
	conferir("quem ganhou governa, e só há um governo", [partida.politica.governo, partida.marcas.filter(func(m: String) -> bool: return m.begins_with("governo_")).size()], [conta.vencedor, 1])
	conferir("a próxima é daqui a 14 dias", [Politica.dias_ate(partida), Politica.fase(partida)], [14, "governa"])
	partida.free()

	# Quem não vai à urna acorda com o resultado.
	partida = nova_partida()
	partida.casos_ligados = false
	while partida.dia < 11:
		partida.dormir()
	conferir("a eleição passa sem o doutor", [partida.politica.governo != "", partida.politica.recados.any(func(r: Dictionary) -> bool: return r.chave == "sem_voce")], [true, true])
	partida.free()

	# Uma partida antiga, já no dia 40, entra numa campanha nova.
	partida = nova_partida()
	partida.dia = 40
	partida.dormir()
	conferir("partida antiga começa uma campanha inteira", [Politica.fase(partida), Politica.dias_ate(partida)], ["campanha", 5])
	# Durante os saltos da história, a Câmara fica quieta. Em 1880 o coronel volta.
	partida.marcas.append("cena_lembranca")
	partida.dormir()
	conferir("a história cala a campanha", [Politica.fase(partida), partida.politica.pontos.is_empty()], ["calada", true])
	partida.marcas.append("cena_eleicao")
	partida.dormir()
	conferir("em 1880 Honório volta", partida.politica.governo, "Honorio")
	partida.marcas.append_array(["politica_denunciou", "cena_capela"])
	partida.aproximar("Hermengarda", 30)
	partida.dormir()
	conferir("em 1885 perde para quem o doutor mais ajudou", partida.politica.governo, "Hermengarda")
	partida.free()

	# O doutor influencia? A mesma eleição mil vezes, com e sem ele.
	var vitorias := {"parado": 0, "um_pouco": 0, "trabalhando": 0, "bode": 0}
	for modo: String in vitorias:
		for i in 300:
			partida = nova_partida()
			partida.urna.seed = i
			partida.dado.seed = i
			partida.dia = 5
			partida.dinheiro = 200
			var quem := "Barao" if modo == "bode" else "Florencio"
			Politica.abrir_campanha(partida)
			if modo != "parado":
				Politica.registrar_bode(partida)
				Politica.apoiar(quem, partida)
				for d in 1 if modo == "um_pouco" else 5:
					partida.feito_hoje.clear()
					Politica.discursar("agua" if d % 2 else "progresso", partida)
					for bloco in Politica.JURADOS:
						Politica.pedir(bloco, "convencer", partida)
					Politica.pedir_dos_outros(partida)
			vitorias[modo] += int(Politica.apurar(partida).vencedor == quem)
			partida.free()
	print("       vitórias em 300: ", vitorias)
	conferir("sozinho o candidato raramente ganha, e com o doutor quase sempre", vitorias.parado < 60 and vitorias.trabalhando > 200 and vitorias.bode > 100, true)


func testar_governos() -> void:
	var partida := nova_partida()
	conferir("sem governo nada muda", [partida.preco_para(20), partida.doentes_por_dia(), Politica.imposto(10, partida)], [20, 2, 10])
	var esperado := {"Honorio": [22, 2, 10], "Teodorico": [20, 3, 10], "Hermengarda": [20, 3, 10], "Florencio": [23, 2, 15], "Barao": [18, 2, 0], "Bento": [20, 3, 5]}
	for quem: String in Politica.GOVERNOS:
		Politica.empossar(quem, partida)
		conferir("preço, doentes e imposto com " + quem, [partida.preco_para(20), partida.doentes_por_dia(), Politica.imposto(10, partida)], esperado[quem])
	conferir("um governo por vez nas marcas", partida.marcas, ["governo_Barao"])
	partida.itens.append("sineta")
	conferir("a sineta desconta mais um pouco", partida.preco_para(100), 85)
	var antes: int = partida.chance_de_intimidar()
	partida.itens.append("patente")
	conferir("patente assusta", partida.chance_de_intimidar(), antes + 10)
	partida.itens.append("bengala_do_finado")
	partida.levantar_suspeita(50)
	conferir("bengala de finado desvia a suspeita", partida.suspeita, 40)
	partida.free()
	const Acasos = preload("res://regras/acasos.gd")
	conferir("com guarda não há ladrão, com Teodorico há mais assalto",
		[Acasos.pesos(5, true, 50, 0, 0, 0, 1).roubo, Acasos.pesos(5, true, 50, 0, 0, 1, 2).assalto], [0, 12])
	conferir("todo governo tem presente, menos o do próprio doutor", Politica.PRESENTES.keys(), Politica.GOVERNOS.keys().filter(func(quem: String) -> bool: return quem != Politica.BENTO))
	conferir("quem é malquisto leva mais encontrão", Acasos.pesos(5, false, 0, -60, 0).encontrao > Acasos.pesos(5, false, 0, 0, 0).encontrao, true)
	conferir("no mato aparece fera; de dia, na rua, não", [Acasos.pesos(5, false, 0, 0, 0, 1, 1, true).fera, Acasos.pesos(5, false, 0, 0, 0).fera], [7, 0])
	testar_rixas()


func testar_rixas() -> void:
	const Rixas = preload("res://regras/rixas.gd")
	const Feras = preload("res://regras/feras.gd")
	const Quebraveis = preload("res://regras/quebraveis.gd")
	const DosBichos = preload("res://regras/bichos.gd")
	conferir("a raiva vira chance de vir cobrar", [Rixas.chance_de_cobrar(0), Rixas.chance_de_cobrar(-14), Rixas.chance_de_cobrar(-15), Rixas.chance_de_cobrar(-40), Rixas.chance_de_cobrar(-100)], [0, 0, 25, 50, 85])
	conferir("a mão nua quebra pela metade", [Rixas.estrago(3, false), Rixas.estrago(1, false), Rixas.estrago(3, true)], [1, 1, 3])
	conferir("na água vem jacaré, e no primeiro dia só bicho pequeno", [Feras.quem_vem(9, true, true, 0.5), Feras.quem_vem(1, true, false, 0.1), Feras.quem_vem(1, true, false, 0.9)], ["jacare", "teiu", "caititu"])
	conferir("a pintada espera uma semana", [Feras.quem_vem(6, true, false, 0.999), Feras.quem_vem(7, true, false, 0.999)], ["teiu", "pintada"])
	conferir("uma em cada cinco tem moeda", [Quebraveis.achado(0.0), Quebraveis.achado(0.19), Quebraveis.achado(0.2)], [1, 3, 0])
	var das_feras: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/feras.json"))
	var dos_animais: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/animais.json")).bicho
	for tipo: String in Feras.LISTA:
		conferir("%s tem gênio, distância e frases" % tipo, DosBichos.JEITO.has(tipo) and DosBichos.GUARDA.has(tipo) and das_feras.vem.has(tipo) and das_feras.nomes.has(tipo) and dos_animais.mordeu.has(tipo), true)
	var das_rixas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/rixas.json"))
	var sem_nome: Array = Quebraveis.TIPOS.keys().filter(func(tipo: String) -> bool: return not das_rixas.destruiu.nomes.has(tipo))
	conferir("toda coisa que quebra tem nome", sem_nome, [])
	conferir("um valente para cada lugar", das_rixas.valentes.lista.size(), Rixas.LUGAR_DO_VALENTE.size())


func testar_complo() -> void:
	var partida := nova_partida()
	conferir("ninguém odeia quem acabou de chegar", [Politica.membros(partida).size(), Politica.passo(partida)], [0, -12.0])
	partida.aproximar("Honorio", -30)
	conferir("um só não faz complô", Politica.passo(partida), -12.0)
	partida.aproximar("Teodorico", -50)
	conferir("(30 + 50) ÷ 8 = 10 por noite", Politica.passo(partida), 10.0)
	partida.politica.complo.discordia = 1
	conferir("brigados, andam a metade", Politica.passo(partida), 5.0)
	partida.politica.complo.discordia = 0
	partida.politica.proxima = 999
	var fases := []
	while partida.politica.complo.juri == 0 and partida.dia < 40:
		partida.dormir()
		for recado: Dictionary in partida.politica.recados:
			fases.append(recado.chave)
	conferir("os quatro degraus, nesta ordem", fases, ["sussurro", "boicote", "denuncia", "juri"])
	conferir("no dia do júri, a Câmara é tribunal", Politica.fase(partida), "juri")
	partida.dormir()
	conferir("quem falta é condenado", ["complo_venceu" in partida.marcas, partida.procurado(), partida.politica.complo.juri], [true, 3, 0])
	partida.politica.complo.provas = 2
	Politica.denunciar(partida)
	conferir("com provas, acaba", ["complo_desfeito" in partida.marcas, "complo_venceu" in partida.marcas, partida.politica.complo.forca], [true, false, 0.0])
	partida.free()

	# A curva do júri: com x igual a zero a chance é a metade.
	partida = nova_partida()
	conferir("x = 0 dá 50%", Politica.chance_do_jurado("Juca", 20, partida), 0.5)
	conferir("sem argumento, 31%", roundi(Politica.chance_do_jurado("Juca", 0, partida) * 100), 31)
	partida.acertos = 8
	partida.tratados = 10
	conferir("oito em dez valem 22 pontos", Politica.argumento("caderno", true, partida), 22)
	partida.politica.complo.provas = 1
	conferir("uma prova vale 18", Politica.argumento("cartas", true, partida), 18)
	var livres := {0: 0, 45: 0}
	for pontos: int in livres:
		for i in 400:
			partida.politica = Politica.nova()
			partida.marcas.clear()
			partida.honra = 0  # ser absolvido dá honra, e honra ajuda no próximo
			partida.fama = 50
			livres[pontos] += int(Politica.julgar(pontos, partida).values().count(true) >= 3)
	print("       absolvido em 400: ", livres)
	conferir("bons argumentos soltam", livres[0] < 120 and livres[45] > 300, true)
	partida.free()


func testar_textos_da_politica() -> void:
	var textos := ler_json("politica")
	var ids: Array = Politica.CORONEIS + [Politica.BODE, Politica.BENTO]
	conferir("cada candidato tem ficha, governo e vida nova", [textos.candidatos.has_all(ids), textos.governos.has_all(ids), textos.vidas.has_all(ids)], [true, true, true])
	conferir("cada turma tem nome", textos.blocos.keys(), Politica.BLOCOS.keys())
	conferir("cada dono de turma tem o que dizer", Politica.JURADOS.all(func(id: String) -> bool:
		return textos.pedir.gente[id].has_all(["abre", "convencer", "comprar", "medo", "livrar"])), true)
	conferir("cada coronel tem o que dizer", Politica.CORONEIS.all(func(id: String) -> bool:
		return textos.coronel.gente[id].has_all(["abre", "apoiou", "paz", "presente", "intriga", "venceu", "acusa", "reuniao"])), true)
	conferir("cada tema de discurso tem fala", textos.palanque.temas.keys(), Politica.TEMAS.keys())
	var moradores: Dictionary = ler_json("vila").moradores
	for quem: String in textos.vidas:
		var vestes: Dictionary = textos.vidas[quem].Juca.veste
		conferir("com %s, Juca muda de roupa e de fala" % quem, vestes.has("cor_roupa") and textos.vidas[quem].Juca.has_all(["rua", "prosa"]) and moradores.has("Juca"), true)
