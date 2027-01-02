extends SceneTree
# Confere as contas da liberdade, do castigo e das revoltas, sem abrir a vila.
#   godot --headless --path . --script res://testes/testar_cativeiro.gd

const Regras = preload("res://regras/cativeiro.gd")
const Calendario = preload("res://regras/calendario.gd")
const RegrasPartida = preload("res://regras/partida.gd")

var falhas := 0


func _init() -> void:
	testar_preco()
	testar_juiz()
	testar_acao()
	testar_vontade()
	testar_fuga()
	testar_sozinhos()
	testar_castigo()
	testar_lei()
	testar_revoltas()
	testar_guardar()
	testar_textos()
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func conferir(nome: String, veio: Variant, esperado: Variant) -> void:
	if veio == esperado:
		print("ok     ", nome)
	else:
		falhas += 1
		print("FALHOU %s: veio %s, esperado %s" % [nome, veio, esperado])


func nova() -> Node:
	var p: Node = RegrasPartida.new()
	p.arquivo = "user://teste_cativeiro/partida.save"
	p.acasos_ligados = false
	p.vida_ligada = false
	p.visitas_ligadas = false
	p.comecar()
	p.dado.seed = 5
	return p


func testar_preco() -> void:
	conferir("o preço do meio não muda com o exagero dos outros dois", Regras.mediana([900, 620, 1]), 620)
	conferir("nem com a ordem", Regras.mediana([1, 900, 620]), 620)
	for valor: int in [600, 800, 1200]:
		for sorte: float in [0.0, 0.5, 1.0]:
			var tres := Regras.laudos(valor, sorte)
			conferir("com %d e sorte %.1f, vale o laudo do cartório" % [valor, sorte], Regras.mediana(tres), tres[1])
	var p := nova()
	conferir("o senhor de Isidora pede 900", Regras.preco(p, "isidora"), 900)
	conferir("e faltam 380", Regras.falta(p, "isidora"), 380)
	p.dinheiro = 379
	conferir("com uma moeda a menos não dá", Regras.completar(p, "isidora"), false)
	p.dinheiro = 400
	var honra: int = p.honra
	conferir("com 400, dá", Regras.completar(p, "isidora"), true)
	conferir("e sobram 20", p.dinheiro, 20)
	conferir("ela é livre", p.cativeiro.gente.isidora.situacao, "livre")
	conferir("a honra sobe", p.honra, honra + 8)
	conferir("e o fim do jogo se lembra", "livre_isidora" in p.marcas, true)
	conferir("não se liberta duas vezes", Regras.completar(p, "isidora"), false)
	p.cativeiro.parou = true
	conferir("com a enxada parada, o preço cai", Regras.preco(p, "jeronimo"), 840)
	p.free()


func testar_juiz() -> void:
	var p := nova()
	p.dinheiro = 15
	conferir("quinze moedas pagam a petição", Regras.ir_ao_juiz(p, "filomena"), true)
	conferir("e não sobra nada", p.dinheiro, 0)
	conferir("não se abre outra no meio", Regras.pode_ir_ao_juiz(p, "filomena"), false)
	for i in Regras.DIAS_DO_JUIZ:
		conferir("no dia %d ainda não há preço" % p.dia, p.cativeiro.precos.has("filomena"), false)
		p.dia += 1
		Regras.amanhecer(p)
	var preco: int = p.cativeiro.precos.filomena
	conferir("o preço do juiz fica perto do justo (%d)" % preco, preco >= 1080 and preco <= 1320, true)
	conferir("e é menor do que o do senhor", preco < 1800, true)
	p.dinheiro = 400
	conferir("Filomena e Evaristo saem com a mesma conta", Regras.completar(p, "filomena"), true)
	conferir("os dois", [p.cativeiro.gente.filomena.situacao, p.cativeiro.gente.evaristo.situacao], ["livre", "livre"])
	p.free()


func testar_acao() -> void:
	conferir("sem prova, a chance de uma sentença é 25", Regras.chance_da_acao(0), 25)
	conferir("com três, 85", Regras.chance_da_acao(3), 85)
	conferir("com o recurso, 25 viram 44", Regras.chance_com_recurso(0), 44)
	conferir("e 85 viram 98", Regras.chance_com_recurso(3), 98)
	# Mil processos sem prova: a parte ganha tem de ficar perto da conta.
	var ganhos := 0
	for i in 1000:
		var p := nova()
		p.dado.seed = i * 7919
		p.dinheiro = 15
		Regras.abrir_acao(p)
		for volta in 2:
			p.dia += Regras.DIAS_DA_ACAO
			Regras.julgar(p)
		ganhos += int(not Regras.cativo(p, "malaquias"))
		p.free()
	conferir("em mil ações, perto de 440 ganhas (%d)" % ganhos, absi(ganhos - 438) < 60, true)
	var q := nova()
	Regras.provar(q, "navio")
	Regras.provar(q, "navio")
	conferir("a mesma prova não conta duas vezes", q.cativeiro.provas, ["navio"])
	q.free()


func testar_vontade() -> void:
	var p := nova()
	p.dinheiro = 5000
	conferir("Malaquias não quer ser comprado", Regras.completar(p, "malaquias"), false)
	conferir("nem carta de favor", Regras.conversar(p, "malaquias"), false)
	conferir("Isidora não foge e deixa a filha", Regras.pode_fugir(p, "isidora"), false)
	var tentou := 0
	while Regras.cativo(p, "jeronimo") and tentou < 200:
		if Regras.dias_para_pedir(p, "jeronimo") == 0:
			Regras.conversar(p, "jeronimo")
			tentou += 1
			if Regras.cativo(p, "jeronimo"):
				conferir("depois de um não, espera cinco dias", Regras.dias_para_pedir(p, "jeronimo"), 5)
		p.dia += 1
	conferir("insistindo, o Coronel Florêncio assina", p.cativeiro.gente.jeronimo.como, "conversa")
	p.free()


func testar_fuga() -> void:
	var p := nova()
	p.cativeiro.gente.evaristo.ferido = true
	conferir("ninguém foge com o marido ferido", Regras.pode_fugir(p, "filomena"), false)
	Regras.tratar(p, "evaristo")
	conferir("curado, pode", Regras.pode_fugir(p, "filomena"), true)
	Regras.fugir(p, "filomena")
	conferir("os dois somem da rua", [p.cativeiro.gente.filomena.situacao, p.cativeiro.gente.evaristo.situacao], ["fugiu", "fugiu"])
	conferir("e a polícia desconfia", p.suspeita, Regras.SUSPEITA_DA_FUGA)
	p.free()


# Sem o doutor fazer nada, quem junta dinheiro chega lá.
func testar_sozinhos() -> void:
	var p := nova()
	for i in 260:
		p.dia += 1
		Regras.amanhecer(p)
	conferir("em 260 dias, Isidora se libertou sozinha", p.cativeiro.gente.isidora.como, "propria")
	conferir("e Filomena e Evaristo também", p.cativeiro.gente.evaristo.como, "propria")
	conferir("o fim do jogo não dá ao doutor o que não foi dele", "livre_isidora" in p.marcas, false)
	p.free()


func testar_castigo() -> void:
	var p := nova()
	p.cidades_abertas = 4
	var dias: Array[int] = []
	for i in 60:
		p.dia += 1
		Regras.marcar_castigo(p)
		if p.cativeiro.castigo:
			dias.append(p.dia)
			p.cativeiro.castigo = {}
	conferir("há dias de castigo, mas não todo dia (%d em 60)" % dias.size(), dias.size() > 5 and dias.size() < 21, true)
	conferir("nunca antes do quarto dia", dias[0] >= 4, true)
	var perto := false
	for i in range(1, dias.size()):
		perto = perto or dias[i] - dias[i - 1] < Regras.DIAS_ENTRE_CASTIGOS
	conferir("e sempre com três dias de distância", perto, false)
	p.cativeiro.castigo = {"quem": "jeronimo", "dia": p.dia}
	p.vida = 100
	conferir("entrar na frente sempre para o castigo", Regras.impedir(p, "frente"), true)
	conferir("mas custa", p.vida, 85)
	conferir("ninguém se feriu", p.cativeiro.gente.jeronimo.ferido, false)
	for i in 2:
		p.cativeiro.castigo = {"quem": "isidora", "dia": p.dia}
		Regras.impedir(p, "frente")
	conferir("na terceira vez, o povo para de trabalhar", p.cativeiro.parou, true)
	p.cativeiro.ultimo = 0
	for i in 40:
		p.dia += 1
		Regras.marcar_castigo(p)
	conferir("e nunca mais há castigo", p.cativeiro.castigo, {})
	var q := nova()
	q.cativeiro.castigo = {"quem": "malaquias", "dia": q.dia}
	var honra: int = q.honra
	Regras.aconteceu(q, true)
	conferir("virar as costas pesa na honra", q.honra, honra - 6)
	conferir("e ele fica ferido", q.cativeiro.gente.malaquias.ferido, true)
	Regras.tratar(q, "malaquias")
	conferir("quem trata pode levar a queixa", q.cativeiro.queixa, true)
	Regras.queixar(q)
	conferir("e o feitor fica dez dias parado", q.cativeiro.suspenso_ate, q.dia + 10)
	p.free()
	q.free()


func testar_lei() -> void:
	conferir("a lei do Ceará é de 25 de março de 1884", Regras.ABOLICAO, Calendario.ler("1884-03-25"))
	conferir("a greve é de 27 de janeiro de 1881", Regras.GREVE, Calendario.ler("1881-01-27"))
	var p := nova()
	Regras.fugir(p, "jeronimo")
	p.data = Regras.ABOLICAO
	Regras.amanhecer(p)
	conferir("com a lei, todos são livres", p.cativeiro.gente.values().all(func(quem: Dictionary) -> bool: return quem.situacao == "livre"), true)
	conferir("quem fugiu continua tendo fugido", p.cativeiro.gente.jeronimo.como, "fuga")
	conferir("o aviso sai uma vez", p.avisos.count("cativeiro_lei"), 1)
	Regras.amanhecer(p)
	conferir("e só uma", p.avisos.count("cativeiro_lei"), 1)
	p.free()


func testar_revoltas() -> void:
	var p := nova()
	conferir("a Sabinada começa no forte", Regras.proxima_lembranca(p, "sabinada"), "sab_forte")
	var antes := Regras.chance_do_povo(p)
	p.marcas.append_array(["cena_sab_forte", "cena_sab_decreto", "cena_sab_fogo"] as Array[String])
	conferir("e acaba no fogo", Regras.proxima_lembranca(p, "sabinada"), "")
	conferir("quem conhece uma revolta chama o povo melhor", Regras.chance_do_povo(p), antes + 10)
	conferir("antes da eleição não há greve", Regras.tempo_da_greve(p), false)
	p.marcas.append("cena_eleicao")
	conferir("depois dela, há", Regras.tempo_da_greve(p), true)
	conferir("mas falta a praia", Regras.praia_pronta(p), false)
	p.cativeiro.praia.assign(Regras.PRAIA)
	conferir("com os três, ela para", Regras.praia_pronta(p), true)
	p.marcas.append("cena_greve")
	conferir("e acontece uma vez só", Regras.tempo_da_greve(p), false)
	p.free()


func testar_guardar() -> void:
	var p := nova()
	Regras.libertar(p, "isidora", "conversa")
	p.guardar()
	var outra := nova()
	outra.carregar()
	conferir("a partida guardada lembra de quem é livre", outra.cativeiro, p.cativeiro)
	DirAccess.remove_absolute(p.arquivo)
	p.free()
	outra.free()


func testar_textos() -> void:
	var t: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/cativeiro.json"))
	var r: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/revoltas.json"))
	for id: String in Regras.GENTE:
		conferir("%s tem nome e fala" % id, t.nomes.has(id) and t.gente.has(id) and t.castigo.obrigado.has(id), true)
		var calados: Array = Regras.CAMINHOS.filter(func(caminho: String) -> bool:
			return Regras.conta_de(id) == id and not Regras.aceita(id, caminho) and not t.gente[id].recusa.has(caminho))
		conferir("%s explica tudo o que recusa" % id, calados, [])
	for qual: String in Regras.LEMBRANCAS:
		conferir("as cenas de %s existem" % qual, Regras.LEMBRANCAS[qual].all(func(cena: String) -> bool: return r.cenas.has(cena)), true)
	for quem: String in Regras.PRAIA:
		conferir("%s está na praia" % quem, t.greve.gente.has(quem), true)
	var musicas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/musicas.json"))
	for id: String in r.cenas:
		conferir("%s tem música" % id, musicas.cenas.has(id), true)
		for passo: Dictionary in r.cenas[id].passos:
			var no_elenco: bool = passo.quem == "Bento" or passo.has("nome") or r.cenas[id].elenco.any(func(ator: Dictionary) -> bool: return ator.id == passo.quem)
			if not no_elenco:
				conferir("%s está no elenco de %s" % [passo.quem, id], false, true)
