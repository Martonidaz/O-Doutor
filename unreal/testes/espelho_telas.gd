extends SceneTree
# Abre as mesmas telas nos dois motores e aperta os mesmos botões: consultas, portas, conversas, loja, bancada e caderno.
# Cada tela vira texto: o título, a fala e todos os botões. O texto do Godot e o do C++ têm de ser iguais.
# Quem compara é unreal/testes/conferir.sh.

const Vida = preload("res://regras/vida.gd")

const PARTIDAS := 3
const DIAS := 20
const PASSOS := 14  # o que o jogador de mentira faz por dia, além das consultas

var falhas := 0
var pasta := ""  # onde estão aldeia.gd e os outros, já com as funções copiadas do jogo
var escolha := RandomNumberGenerator.new()
var partida: Node
var aldeia: Node
var painel: Node
var consulta_pedida := false
var apertados := 0


func _initialize() -> void:
	pasta = OS.get_environment("ALDEIA")
	await process_frame
	testar_telas()
	quit()


func testar_telas() -> void:
	for qual in PARTIDAS:
		jogar(qual + 1)
	print("%d botões apertados" % apertados)


func jogar(semente: int) -> void:
	escolha.seed = semente
	partida = root.get_node("Partida")
	partida.arquivo = "user://espelho/telas.save"
	for dado: RandomNumberGenerator in [partida.dado, partida.corpo, partida.clinica, partida.sina, partida.destino, partida.urna, partida.rumo]:
		dado.seed = semente
	partida.comecar()
	partida.relogio_ligado = true  # quem roda um roteiro começa com a hora parada
	partida.semente = semente * 1000
	partida.acaso.seed = semente * 1000
	partida.povo = Vida.nova(partida)
	partida.dinheiro = 70 * semente
	partida.pontos.medicina = 40 * semente
	partida.pontos.plantas = 40 * semente
	painel = load("res://telas/painel.tscn").instantiate()
	root.add_child(painel)
	aldeia = load(pasta.path_join("aldeia.gd")).new()
	root.add_child(aldeia)
	aldeia.abriu_consulta.connect(func() -> void: consulta_pedida = true)
	aldeia.comecar(lugares(), painel)
	for dia in DIAS:
		viver_o_dia()
	root.remove_child(aldeia)
	root.remove_child(painel)
	aldeia.free()
	painel.free()


# Um mapa de mentira: o que importa aqui é a lista, e não as distâncias.
func lugares() -> Dictionary:
	var aqui := [1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0, 2.0, 0.0, 3.0]
	var casas := []
	for i in 66:
		casas.append(aqui)
	var moradores := {}
	for nome: String in ["Juca", "Zefa", "Inacia", "Elias", "Honorio", "Nicolau", "Celeste", "Salustiano", "Joao"]:
		moradores[nome] = aqui
	return {"doutor": aqui, "doente": aqui, "moradores": moradores, "casas": casas, "ervas": [aqui, aqui, aqui], "porta_do_bento": aqui,
		"saida": aqui, "entrada": aqui, "bancada": aqui, "cama": aqui, "na_rua": aqui}


func viver_o_dia() -> void:
	print("== dia %d: %d moedas, %d de honra, %d de fama" % [partida.dia, partida.dinheiro, partida.honra, partida.fama])
	print(aldeia.objetivo)
	print(aldeia.noticias.get_meta("texto"))
	var passos := 0
	while passos < PASSOS or partida.tem_paciente():
		var alvos: Array = aldeia.alvos()
		var qual: int = 0 if partida.tem_paciente() and escolha.randf() < 0.3 else escolha.randi() % (alvos.size() - 1)  # o último é a cama
		var alvo: Dictionary = alvos[qual]
		passos += 1
		seed(passos)  # o sorteio geral do motor, que escolhe entre frases equivalentes
		print("> %d de %d: %s" % [qual, alvos.size(), alvo.dica])
		alvo.acao.call()
		usar_o_painel()
		aldeia.passar(escolha.randf_range(0.0, 30.0))  # a hora anda, o sol se põe e o dia vira sozinho
		print("   %.3f h, %s | %s | %s | %d" % [partida.relogio, aldeia.objetivo, aldeia.noticias.get_meta("texto"), aldeia.legenda.get_meta("texto"), partida.dinheiro])
	print(hash(str([partida.intimidade, partida.marcas, partida.feito_hoje, partida.mala, partida.itens, partida.prontuario, partida.favor])))
	aldeia.dormir()


# Aperta botões até o painel fechar.
func usar_o_painel() -> void:
	var vezes := 0
	while aldeia.conversando:
		if consulta_pedida:
			consulta_pedida = false
			consultar()
			continue
		vezes += 1
		var botoes: Array = painel.get_node("%Opcoes").get_children()
		print("  [%s] %s {%s} %s" % [painel.get_node("%Titulo").text, painel.get_node("%Texto").text, painel.nome_escrito() if painel.get_node("%Nome").visible else "", nomes(botoes)])
		var ativos := botoes.filter(func(botao: Node) -> bool: return not botao.disabled)
		# Quem já conversou demais procura a saída, que é sempre o último botão.
		apertar(ativos[-1] if vezes > 12 else ativos[escolha.randi() % ativos.size()])


func nomes(botoes: Array) -> String:
	return " / ".join(botoes.map(func(botao: Node) -> String: return ("x " if botao.disabled else "") + botao.text))


func apertar(botao: Node) -> void:
	apertados += 1
	seed(apertados)
	print("  * " + botao.text)
	botao.pressed.emit()


func consultar() -> void:
	var tela: Node = load("res://telas/consulta.tscn").instantiate()
	tela.na_vila = true
	tela.caminho_do_diario = ""
	tela.dado.seed = escolha.randi()
	tela.terminou.connect(aldeia.acabou_a_consulta)
	root.add_child(tela)
	while not tela.get_node("%Recomecar").visible:
		var botoes := []
		for lista: String in ["Perguntas", "Remedios"]:
			if tela.get_node("%" + lista).visible:
				botoes.append_array(tela.get_node("%" + lista).get_children())
		if tela.get_node("%Opcoes").visible:
			for nome: String in ["Tratar", "Admitir", "Tonico"]:
				if tela.get_node("%" + nome).visible:
					botoes.append(tela.get_node("%" + nome))
		print("  (%s) %s | %s | %s" % [tela.get_node("%Lugar").text, tela.get_node("%Historia").text, tela.get_node("%Caderno").text, nomes(botoes)])
		var ativos := botoes.filter(func(botao: Node) -> bool: return not botao.disabled)
		apertar(ativos[escolha.randi() % ativos.size()])
	print("  (fim) %s | %s | %s" % [tela.get_node("%Historia").text, tela.get_node("%Resultado").text, tela.get_node("%Aviso").visible])
	tela.get_node("%Recomecar").pressed.emit()
	root.remove_child(tela)
	tela.free()
