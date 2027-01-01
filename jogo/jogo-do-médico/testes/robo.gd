extends SceneTree
# Um robô que joga ao acaso e reclama se o jogo trava. Acha o que ninguém pensou em testar.
#   godot --headless --path . --fixed-fps 60 --script res://testes/robo.gd -- 3
# O número é a semente: a mesma semente começa no mesmo dia, com os mesmos sorteios do robô.
# Todo SCRIPT ERROR conta como falha.

const QUADROS := 14000
const TRAVADO := 2400  # quadros sem o controle voltar: 40 segundos de jogo
const DIRECOES: Array[String] = ["frente", "tras", "esquerda", "direita"]


# O Godot avisa o ouvinte a cada erro. Um erro num script não fecha o jogo, então é preciso contar.
class Ouvinte extends Logger:
	var erros := 0

	func _log_error(_funcao: String, _arquivo: String, _linha: int, _codigo: String, _motivo: String, _editor: bool, tipo: int, _pilhas: Array[ScriptBacktrace]) -> void:
		if tipo == ERROR_TYPE_SCRIPT:
			erros += 1


var ouvinte := Ouvinte.new()
var falhas := 0
var partida: Node
var parado := 0
var trilha: Array[String] = []  # as últimas ações, para dar para repetir na mão


func _init() -> void:
	OS.add_logger(ouvinte)
	jogar()


func reclamar(motivo: String) -> void:
	falhas += 1
	print("FALHOU ", motivo, " | últimas ações: ", trilha)


func anotar(o_que: String) -> void:
	trilha.append("dia %d: %s" % [partida.dia, o_que])
	if trilha.size() > 12:
		trilha.pop_front()


func tocar(acao: String) -> void:
	for apertada: bool in [true, false]:
		var evento := InputEventAction.new()
		evento.action = acao
		evento.pressed = apertada
		Input.parse_input_event(evento)
	await process_frame
	await process_frame


# Começa no meio da história, com gente perigosa por perto e três cidades abertas.
func preparar(semente: int) -> void:
	seed(semente)
	partida.comecar()
	partida.dado.seed = semente
	partida.arquivo = "user://teste_robo/partida.save"
	partida.dia = maxi(1, semente * 3 % 23)
	for cena: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://textos/historia.json")).cenas:
		if int(cena.dia) < partida.dia and not cena.has("se"):
			partida.marcas.append("cena_" + cena.id)
	partida.marcas.append_array(["meninos_amigos", "cravina_nome", "salvou_menino"] as Array[String])
	partida.fieis.append("Filo")
	partida.inimigos.append("Osorio")
	partida.suspeita = 60
	partida.dinheiro = 60
	partida.fama = 86
	partida.cidades_abertas = 3
	partida.cidade = semente % 3
	partida.relogio_ligado = true  # como no jogo de verdade: a hora anda e o dia vira sozinho
	partida.passeio_ligado = true


func jogar() -> void:
	await process_frame
	partida = root.get_node("Partida")
	var pedidos := OS.get_cmdline_user_args()
	preparar(int(pedidos[0]) if pedidos else 1)
	change_scene_to_file("res://vila/vila.tscn")
	await scene_changed
	var ouvidos := 0
	for i in QUADROS:
		await process_frame
		if ouvinte.erros > ouvidos:
			ouvidos = ouvinte.erros
			reclamar("erro num script, escrito logo acima")
		var vila := current_scene
		if vila == null or vila.name != "Vila" or not vila.is_node_ready():
			continue
		if partida.dinheiro < 0:
			reclamar("dinheiro negativo")
			partida.dinheiro = 0
		if vila.jogador.global_position.y < -2:
			reclamar("caiu do mundo")
			vila.jogador.global_position = Vector3(0, 0.2, 13)
		if paused:
			if randf() < 0.1:
				await tocar("menu")
				if paused:
					reclamar("jogo parado sem menu aberto")
					paused = false
		elif vila.jogador.ativo and not vila.conversando:
			parado = 0
			if i % 6 == 0:
				await passear(vila)
		else:
			parado += 1
			await responder(vila)
			if parado > TRAVADO:
				reclamar("o controle não voltou")
				parado = 0
				change_scene_to_file("res://vila/vila.tscn")
				await scene_changed
	print("O robô parou no dia %d, em %d, com %d moedas" % [partida.dia, partida.ano, partida.dinheiro])
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


# De mão livre: vai até alguma coisa e mexe nela, bate, dorme, abre o menu ou anda.
func passear(vila: Node3D) -> void:
	var sorte := randf()
	if sorte < 0.45:
		var alvo: Dictionary = vila.alvos().pick_random()
		vila.jogador.global_position = alvo.no.global_position * Vector3(1, 0, 1) + Vector3(randf_range(-1.2, 1.2), 0.05, randf_range(-1.2, 1.2))
		await physics_frame
		anotar(vila.alvo_perto().get("dica", "nada"))
		await tocar("falar")
	elif sorte < 0.6:
		anotar("atacar")
		await tocar("atacar")
	elif sorte < 0.7:
		anotar("dormir")
		await tocar("novo_dia")
	elif sorte < 0.73:
		anotar("menu")
		await tocar("menu")
	elif sorte < 0.8:
		Input.action_press(DIRECOES.pick_random())
	else:
		for direcao in DIRECOES:
			Input.action_release(direcao)


# Numa conversa, consulta ou cena: aperta um botão qualquer, entre os ligados.
func responder(vila: Node3D) -> void:
	var onde: Control = vila.painel if vila.painel.visible else vila.lugar_da_consulta
	var botoes := onde.find_children("*", "Button", true, false).filter(func(botao: Button) -> bool:
		return botao.is_visible_in_tree() and not botao.disabled)
	if botoes.is_empty():
		if vila.cena.falta > 0.0:  # a fala passa sozinha, e o robô às vezes a adianta
			if randf() < 0.05:
				await tocar("falar")
		elif vila.painel.visible:
			reclamar("painel sem saída: " + vila.painel.get_node("%Titulo").text)
		elif randf() < 0.02:
			await tocar("falar")  # pula a cena da consulta
	elif randf() < 0.12:
		var botao: Button = botoes.pick_random()
		anotar("[%s]" % botao.text.left(30))
		botao.pressed.emit()
		parado = 0
