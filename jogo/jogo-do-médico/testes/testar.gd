extends SceneTree
# Roda todos os testes sem abrir janela:
#   godot --headless --path . --script res://testes/testar.gd
# Sai com código 0 se tudo passou e 1 se algo falhou.

const Consulta = preload("res://regras/consulta.gd")
const Diario = preload("res://registro/diario.gd")
const PASTA_TESTE := "user://teste_diario"

var falhas := 0


func _init() -> void:
	testar_bayes()
	testar_sorteio()
	testar_escolhas()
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
