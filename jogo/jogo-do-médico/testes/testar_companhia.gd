extends SceneTree
# As contas de quem joga acompanhado: trocar, interceder, votar e ser o preferido. E a manhã de quem está na vila de outro.
#   godot --headless --path . --script res://testes/testar_companhia.gd

var Companhia: GDScript
var Trocas: GDScript
var partida: Node
var falhas := 0


func _init() -> void:
	comecar.call_deferred()  # a Partida precisa existir antes


func comecar() -> void:
	Companhia = load("res://regras/companhia.gd")
	Trocas = load("res://regras/trocas.gd")
	partida = root.get_node("Partida")
	testar_preferido()
	testar_voto()
	testar_interceder()
	testar_trocas()
	testar_os_casos()
	testar_a_manha()
	testar_a_cena()
	testar_a_eleicao()
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func conferir(nome: String, passou: bool) -> void:
	print("ok     " if passou else "FALHOU ", nome)
	if not passou:
		falhas += 1


func testar_preferido() -> void:
	conferir("ninguém é amigo: não há preferido", Companhia.preferido({1: 44, 2: 10}) == 0)
	conferir("quem ela mais gosta é o preferido", Companhia.preferido({1: 50, 2: 80, 3: 60}) == 2)
	conferir("empate no alto não tem preferido", Companhia.preferido({1: 80, 2: 80, 3: 60}) == 0)
	conferir("empate embaixo não atrapalha", Companhia.preferido({1: 60, 2: 60, 3: 80}) == 3)


func testar_voto() -> void:
	var votos := {1: {"escolha": 0, "chance": 40}, 2: {"escolha": 2, "chance": 30}, 3: {"escolha": 2, "chance": 60}}
	var fim: Dictionary = Companhia.decidir(votos, 0, 1)
	conferir("ganha a mais votada, e fala quem convence mais", fim.escolha == 2 and fim.fala == 3 and fim.apoiaram == [2, 3] and fim.chance == 65)
	votos.erase(2)
	conferir("no empate, vale quem chamou", Companhia.decidir(votos, 0, 1).escolha == 0)
	conferir("mas a pessoa da cena escuta mais o preferido", Companhia.decidir(votos, 3, 1).escolha == 2 and Companhia.decidir(votos, 3, 1).chance == 70)
	conferir("um voto só não ganha apoio", Companhia.decidir({5: {"escolha": 1, "chance": 33}}, 0, 9) == {"escolha": 1, "apoiaram": [5], "fala": 5, "chance": 33})
	conferir("ninguém passa de 95", Companhia.chance_em_grupo(90, 4, true) == 95)
	conferir("o grupo nunca piora quem já sabia", Companhia.chance_em_grupo(100, 2, false) == 100)


func testar_interceder() -> void:
	conferir("só fala bem quem tem mais nome", Companhia.pode_falar_bem(50, 20) and not Companhia.pode_falar_bem(20, 20))
	conferir("a chance sobe com a minha fama e desce com a suspeita dele", Companhia.chance_de_falar_bem(50, 0, 0) == 60 and Companhia.chance_de_falar_bem(50, 0, 50) == 40)
	conferir("um quarto da diferença vira fama", Companhia.ganho_de_fama(60, 20) == 10 and Companhia.ganho_de_fama(100, 0) == 15)
	conferir("emprestar o nome custa", Companhia.custo_de_falar_bem(0) == 1 and Companhia.custo_de_falar_bem(60) == 3)
	conferir("metade da culpa passa", Companhia.culpa_que_passa(51) == 26 and Companhia.culpa_que_passa(0) == 0)


func testar_trocas() -> void:
	partida.comecar()
	partida.dinheiro = 30
	partida.mala.ervas = 4
	partida.itens.assign(["cartola"])
	partida.aparencia.chapeu = "cartola"
	var renda: int = partida.fisco.renda
	conferir("aparece tudo o que dá para passar", Trocas.bens(partida).size() >= 3)
	for bem: Dictionary in [{"tipo": "dinheiro", "id": "", "n": 12}, {"tipo": "mala", "id": "ervas", "n": 4}, {"tipo": "item", "id": "cartola", "n": 1}, {"tipo": "produto", "id": Trocas.Oficio.PRODUTOS.keys()[0], "n": 2}]:
		if bem.tipo == "produto":
			partida.despensa[bem.id] = 2
		var antes: int = Trocas.quanto(bem, partida)
		conferir("serve, e eu tenho: " + bem.tipo, Trocas.serve(bem) and Trocas.tem(bem, partida))
		Trocas.tirar(bem, partida)
		conferir("sai do bolso", Trocas.quanto(bem, partida) == antes - bem.n and not (bem.tipo == "item" and partida.aparencia.chapeu == "cartola"))
		conferir("e cabe de volta", Trocas.cabe(bem, partida))
		Trocas.por(bem, partida)
		conferir("igual ao que era", Trocas.quanto(bem, partida) == antes)
	conferir("presente não é renda", partida.fisco.renda == renda)
	conferir("quem já tem uma cartola não recebe outra", not Trocas.cabe({"tipo": "item", "id": "cartola", "n": 1}, partida))
	for torto: Variant in [null, {}, {"tipo": "dinheiro", "id": "", "n": -5}, {"tipo": "casa", "id": "x", "n": 1}, {"tipo": "item", "id": "sela", "n": 3}, {"tipo": "produto", "id": "ouro", "n": 1}, {"tipo": "dinheiro", "id": "", "n": 2.5}]:
		conferir("oferta torta é recusada: " + str(torto), not Trocas.serve(torto))
	conferir("as quantias não se repetem", Trocas.quantias(10) == [1, 5, 10] and Trocas.quantias(3) == [1, 3])


func testar_os_casos() -> void:
	partida.comecar()
	partida.atender("Tonho", "admitir", "maleita")
	var meu: Dictionary = partida.pendentes[0]
	conferir("sozinho, o caso não traz dono", not meu.has("medico") and partida.caso_meu(meu))
	partida.quem_sou = "beto"
	conferir("na vila de outro, o caso dele não é meu", not partida.caso_meu(meu))
	partida.atender("Tonho", "admitir", "maleita")
	var de_beto: Dictionary = partida.pendentes[1]
	conferir("e o meu traz o meu nome", de_beto.medico == "beto" and partida.caso_meu(de_beto))
	# A manhã do dono: o doente do colega fica bom ou ruim, mas a fama e a honra são de quem o atendeu.
	partida.quem_sou = ""
	partida.pendentes.assign([de_beto])
	de_beto.dia = 2
	de_beto.desfecho = "errado"
	de_beto.acao = "tratar"
	var tratados: int = partida.tratados
	partida.dormir()
	conferir("o dono não paga pelo erro do colega", partida.tratados == tratados and partida.noticias.size() == 1)


func testar_a_manha() -> void:
	partida.comecar()
	var vila_dele: Dictionary = load("res://regras/vila_junta.gd").fotografar(partida)
	partida.da_casa = vila_dele
	partida.quem_sou = "beto"
	partida.atender("Tonho", "admitir", "maleita")
	var meu: Dictionary = partida.pendentes.pop_front()
	meu.desfecho = "certo"
	meu.acao = "tratar"
	partida.noticias.assign([meu])
	partida.feito_hoje.assign(["tarde"])
	partida.promessa = "verdade"
	partida.vendas_hoje = 0
	partida.atendidos_ontem = 1
	partida.fieis.assign(["Filo"])
	var dinheiro: int = partida.dinheiro
	partida.amanhecer_fora(true, ["nicolau_vendeu_bem", 7])
	conferir("o meu doente conta para mim", partida.tratados == 1 and partida.acertos == 1)
	conferir("a promessa é cobrada com o dia de ontem", "verdade_sim" in partida.avisos)
	conferir("o aviso da vila chega, e o torto não", "nicolau_vendeu_bem" in partida.avisos and partida.avisos.all(func(aviso: Variant) -> bool: return aviso is String))
	conferir("o devoto deixa a moeda dele", partida.dinheiro > dinheiro)
	conferir("e o dia começa limpo", partida.feito_hoje.is_empty() and partida.dia == 1)
	partida.arquivo = "user://teste_companhia.save"
	partida.marcas.append_array(["bento_casou", "cena_bode"])
	partida.guardar()
	conferir("o arquivo leva o meu casamento, e não a história do outro", partida.carregar() and "bento_casou" in partida.marcas and not "cena_bode" in partida.marcas)
	DirAccess.remove_absolute(partida.arquivo)
	partida.comecar()
	conferir("outra partida esquece quem eu era", partida.quem_sou == "")


func testar_a_cena() -> void:
	partida.comecar()
	var resultado := {"efeitos": {"dinheiro": 9, "honra": 5, "fama": 3}, "marca": "bode_verdade", "inimigo": "Firmino"}
	partida.dinheiro = 10
	partida.viver_em_mim(resultado, true, false, 2)
	conferir("o ganho se divide entre quem apoiou", partida.dinheiro == 15 and partida.honra == 5)
	conferir("o inimigo é de quem falou", partida.inimigos.is_empty())
	partida.viver_em_mim(resultado, false, false, 2)
	conferir("quem não apoiou não ganha nem perde", partida.dinheiro == 15 and partida.honra == 5)
	partida.viver_em_mim({"efeitos": {"dinheiro": -5}}, true, false, 2)
	conferir("quem paga é quem falou", partida.dinheiro == 15)
	partida.viver_em_mim({"efeitos": {"dinheiro": -5}, "inimigo": "Firmino"}, true, true, 2)
	conferir("e ele fica com a conta e o inimigo", partida.dinheiro == 10 and partida.inimigos == ["Firmino"])
	conferir("a vila ainda não sabe", not "bode_verdade" in partida.marcas)
	partida.viver_na_vila({"id": "bode"}, resultado)
	conferir("quem escreve na vila é a mesa, uma vez só", "bode_verdade" in partida.marcas and "cena_bode" in partida.marcas and partida.honra == 5)


func testar_a_eleicao() -> void:
	partida.comecar()
	var Politica: GDScript = partida.Politica
	partida.politica.de = "beto"
	partida.politica.ultima = {"apoio": "Bento", "vencedor": "Bento"}
	var fama: int = partida.fama
	Politica.colher_os_votos(partida)
	conferir("a vitória do colega não é minha", partida.fama == fama)
	partida.quem_sou = "beto"
	Politica.colher_os_votos(partida)
	Politica.colher_os_votos(partida)
	conferir("quem se candidatou colhe, uma vez só", partida.fama == fama + 10)
	partida.quem_sou = ""
