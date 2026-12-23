extends SceneTree
# Roda todos os testes sem abrir janela:
#   godot --headless --path . --script res://testes/testar.gd
# Sai com código 0 se tudo passou e 1 se algo falhou.

const Consulta = preload("res://regras/consulta.gd")
const Movimento = preload("res://regras/movimento.gd")
const Encenacao = preload("res://vila/encenacao.gd")
const Diario = preload("res://registro/diario.gd")
const RegrasPartida = preload("res://regras/partida.gd")
const PASTA_TESTE := "user://teste_diario"

var falhas := 0


func _init() -> void:
	testar_bayes()
	testar_sorteio()
	testar_escolhas()
	testar_movimento()
	testar_consequencias()
	testar_niveis()
	testar_exame()
	testar_pratica()
	testar_descoberta()
	testar_evento()
	testar_gravacao()
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func conferir(nome: String, obtido: Variant, esperado: Variant) -> void:
	# typeof primeiro: em GDScript, comparar tipos incompatíveis com == é erro.
	if typeof(obtido) == typeof(esperado) and obtido == esperado:
		print("ok     ", nome)
	else:
		falhas += 1
		print("FALHOU ", nome, " | obtido: ", obtido, " | esperado: ", esperado)


func testar_bayes() -> void:
	# 27 / (27 + 14) = 0,6585...  e  3 / (3 + 56) = 0,0508...
	conferir("com calafrio a chance sobe para 66%",
		roundi(Consulta.chance_de_maleita(true) * 100), 66)
	conferir("sem calafrio a chance cai para 5%",
		roundi(Consulta.chance_de_maleita(false) * 100), 5)


func testar_sorteio() -> void:
	# Semente fixa: os "acasos" saem iguais em toda execução do teste.
	var dado := RandomNumberGenerator.new()
	dado.seed = 42
	var total := 20000
	var doentes := 0
	var com_calafrio := 0
	var doentes_com_calafrio := 0
	for i in total:
		var paciente: Dictionary = Consulta.sortear_paciente(dado)
		if paciente.get("doente", false):
			doentes += 1
		if paciente.get("calafrio", false):
			com_calafrio += 1
			if paciente.doente:
				doentes_com_calafrio += 1
	conferir("cerca de 30% dos sorteados têm maleita",
		absf(float(doentes) / total - 0.30) < 0.02, true)
	conferir("a simulação confirma o resultado de Bayes",
		absf(float(doentes_com_calafrio) / maxi(com_calafrio, 1) - 0.6585) < 0.02, true)


func testar_escolhas() -> void:
	conferir("tratar quem tem maleita", Consulta.resolver("tratar", true),
		{"acertou": true, "dinheiro": 6, "honra": 10})
	conferir("tratar quem não tem maleita", Consulta.resolver("tratar", false),
		{"acertou": false, "dinheiro": -4, "honra": -5})
	for doente: bool in [true, false]:
		conferir("admitir, doente=%s" % doente, Consulta.resolver("admitir", doente),
			{"acertou": null, "dinheiro": 0, "honra": 3})
	conferir("tônico para quem tem maleita", Consulta.resolver("tonico", true),
		{"acertou": false, "dinheiro": 12, "honra": -20})
	conferir("tônico para quem ia sarar sozinho", Consulta.resolver("tonico", false),
		{"acertou": false, "dinheiro": 12, "honra": -10})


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
	# O que vale na hora mais o que chega depois precisa dar o total de consulta.gd.
	for acao: String in RegrasPartida.EFEITOS:
		for doente: bool in [true, false]:
			var total: Dictionary = Consulta.resolver(acao, doente)
			var efeito: Dictionary = RegrasPartida.EFEITOS[acao]
			var depois: Dictionary = efeito["doente" if doente else "outra"]
			conferir("agora + depois = total: %s, doente=%s" % [acao, doente],
				efeito.agora.honra + depois.honra, total.honra)
			# O dinheiro muda com o nível de plantas; confere nos cinco.
			for plantas in range(1, 6):
				var p := RegrasPartida.new()
				p.pontos.plantas = RegrasPartida.total_para(plantas)
				conferir("dinheiro de %s, doente=%s, plantas %d" % [acao, doente, plantas],
					p.efeito_agora(acao).dinheiro + depois.dinheiro,
					Consulta.resolver(acao, doente, plantas).dinheiro)
				p.free()

	var partida := RegrasPartida.new()
	partida.atender("tonho", "tratar", true)
	conferir("na hora só o quinino é gasto", [partida.dinheiro, partida.honra, partida.fama], [-4, 0, 50])
	conferir("ainda há um segundo paciente", [partida.tem_paciente(), partida.numero_do_paciente()], [true, 1])
	partida.atendidos_hoje = 2
	conferir("dois pacientes por dia", partida.tem_paciente(), false)
	var chegaram := 0
	for noite in 3:
		partida.dormir()
		chegaram += partida.noticias.size()
	conferir("em até três noites a consequência chega, uma vez só", chegaram, 1)
	conferir("a cura rende dinheiro, honra e fama", [partida.dinheiro, partida.honra, partida.fama], [6, 10, 55])

	partida.nova_semana()
	conferir("a semana nova zera tudo", [partida.dia, partida.dinheiro, partida.honra, partida.fama, partida.pendentes.size()], [1, 0, 0, 50, 0])
	partida.fama = 81
	partida.pendentes = [{"dia": 2, "paciente": "tonho", "acao": "tonico", "doente": true, "descoberto": true, "visitado": false}]
	partida.dormir()
	conferir("ser descoberto corta a fama pela metade", partida.fama, 40)
	partida.aplicar({"dinheiro": 0, "honra": -500, "fama": 500})
	conferir("honra e fama param nos limites", [partida.honra, partida.fama], [-100, 100])
	partida.free()


func testar_niveis() -> void:
	var totais: Array = [1, 2, 3, 4, 5].map(RegrasPartida.total_para)
	conferir("pontos para cada nível", totais, [0, 10, 30, 60, 100])
	var niveis: Array = [0, 9, 10, 29, 30, 100, 999].map(RegrasPartida.nivel_para)
	conferir("nível a partir dos pontos", niveis, [1, 1, 2, 2, 3, 5, 5])


func testar_exame() -> void:
	var chances: Array = []
	for calafrio: bool in [true, false]:
		for inchado: bool in [true, false]:
			chances.append(roundi(Consulta.chance_com_baco(calafrio, inchado) * 100))
	conferir("calafrio e baço: 93%, 39%, 27% e 2%", chances, [93, 39, 27, 2])
	# Entre milhares de sorteados com as duas pistas, 93% têm mesmo maleita?
	var dado := RandomNumberGenerator.new()
	dado.seed = 7
	var com_as_duas := 0
	var doentes := 0
	for i in 20000:
		var paciente: Dictionary = Consulta.sortear_paciente(dado)
		if paciente.calafrio and paciente.baco:
			com_as_duas += 1
			doentes += int(paciente.doente)
	conferir("a simulação confirma os 93%", absf(float(doentes) / com_as_duas - 0.931) < 0.02, true)


func testar_pratica() -> void:
	var partida := RegrasPartida.new()
	partida.atender("Tonho", "tonico", false, true)
	conferir("examinar e mentir ensina as duas coisas", [partida.pontos.medicina, partida.pontos.oratoria], [2, 2])
	partida.atender("Rita", "tratar", true, true)
	conferir("cada habilidade conta uma vez por paciente", partida.pontos.medicina, 4)
	var caso: Dictionary = partida.pendentes[1]
	partida.visitar(caso)
	partida.visitar(caso)
	conferir("voltar ensina 3 pontos, uma vez só", partida.pontos.medicina, 7)
	partida.colher()
	conferir("colher ensina plantas", partida.pontos.plantas, 2)
	conferir("quinino e tônico por nível de plantas",
		[1, 2, 3].map(func(n: int) -> Array: return [Consulta.custo_do_quinino(n), Consulta.preco_do_tonico(n)]),
		[[4, 12], [2, 14], [1, 16]])
	partida.free()


func testar_descoberta() -> void:
	conferir("a oratória reduz o risco de 20% para 8%",
		[roundi(RegrasPartida.risco_de_descoberta(1) * 100), roundi(RegrasPartida.risco_de_descoberta(5) * 100)], [20, 8])
	# Cinco mentiras com risco de 20%: 1 - 0,8 elevado a 5 = 67%.
	var partida := RegrasPartida.new()
	partida.dado.seed = 42
	var semanas := 5000
	var descobertas := 0
	for i in semanas:
		partida.nova_semana()
		for vez in 5:
			partida.pontos.oratoria = 0  # mantém o nível 1
			partida.atender("tonho", "tonico", false)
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
		["id_evento", "dia", "paciente", "acao", "acertou", "dinheiro", "honra"])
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
