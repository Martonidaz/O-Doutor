extends SceneTree
# Roda todos os testes sem abrir janela:
#   godot --headless --path . --script res://testes/testar.gd
# Sai com código 0 se tudo passou e 1 se algo falhou.

const Consulta = preload("res://regras/consulta.gd")
const Movimento = preload("res://regras/movimento.gd")
const Diario = preload("res://registro/diario.gd")
const PASTA_TESTE := "user://teste_diario"

var falhas := 0


func _init() -> void:
	testar_bayes()
	testar_sorteio()
	testar_escolhas()
	testar_movimento()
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
