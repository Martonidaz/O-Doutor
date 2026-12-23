extends SceneTree
# Joga sozinho: anda até o Tonho, abre a consulta, escolhe e volta para a rua.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar.gd
# Grava num arquivo de teste, nunca em dados/bronze.

const DIARIO_DE_TESTE := "user://teste_vila/consultas.jsonl"
const LIMITE := 1200  # quadros: 20 segundos de jogo

var falhas := 0
var vila: Node3D
var jogador: CharacterBody3D


func _init() -> void:
	jogar()


func conferir(nome: String, passou: bool) -> void:
	print("ok     " if passou else "FALHOU ", nome)
	if not passou:
		falhas += 1


# Espera até a condição valer. Devolve falso se o tempo acabar.
func esperar(condicao: Callable) -> bool:
	for i in LIMITE:
		if condicao.call():
			return true
		await process_frame
	return false


func tocar(acao: String) -> void:
	for apertada: bool in [true, false]:
		var evento := InputEventAction.new()
		evento.action = acao
		evento.pressed = apertada
		Input.parse_input_event(evento)
		await process_frame
		await process_frame


func jogar() -> void:
	DirAccess.remove_absolute(DIARIO_DE_TESTE)
	await process_frame
	change_scene_to_file("res://vila/vila.tscn")
	await scene_changed
	vila = current_scene
	jogador = vila.get_node("Jogador")
	for i in 30:
		await physics_frame
	conferir("o médico fica em pé no chão", absf(jogador.position.y) < 0.05)
	conferir("de longe não dá para falar", not vila.pode_falar())
	await tocar("falar")
	conferir("apertar E de longe não abre a consulta", not vila.conversando)

	# Anda para a frente, medindo a velocidade em um segundo.
	Input.action_press("frente")
	for i in 30:
		await physics_frame
	var antes := jogador.position
	for i in 60:
		await physics_frame
	var andou := antes.distance_to(jogador.position)
	conferir("anda 3 metros em 1 segundo (andou %.2f)" % andou, absf(andou - 3.0) < 0.1)
	conferir("anda para a frente da câmera", jogador.position.z < antes.z)

	# Corre pela rua até a altura do consultório e vira à direita.
	Input.action_press("correr")
	var chegou: bool = await esperar(func() -> bool: return jogador.position.z < -7.0)
	Input.action_release("frente")
	Input.action_press("direita")
	chegou = await esperar(vila.pode_falar) and chegou
	conferir("chega perto do Tonho a pé", chegou)

	# Continua à direita: a parede do consultório precisa segurar.
	for i in 180:
		await physics_frame
	conferir("não atravessa a parede", jogador.position.x < 7.5)
	Input.action_release("direita")
	Input.action_release("correr")
	conferir("a dica aparece", vila.dica.visible)

	await tocar("falar")
	await esperar(func() -> bool: return vila.lugar_da_consulta.get_child_count() > 0)
	var tela: Control = vila.lugar_da_consulta.get_child(0)
	conferir("apertar E abre a consulta", tela.is_visible_in_tree())
	tela.caminho_do_diario = DIARIO_DE_TESTE
	var parado := jogador.position
	Input.action_press("frente")
	for i in 30:
		await physics_frame
	Input.action_release("frente")
	conferir("o médico fica parado na consulta", parado.distance_to(jogador.position) < 0.05)

	await tocar("ui_down")
	await tocar("ui_accept")
	conferir("a escolha pelo teclado mostra o resultado", tela.resultado.visible)
	var linha: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIARIO_DE_TESTE))
	conferir("grava a decisão de admitir",
		linha is Dictionary and linha.acao == "admitir" and linha.paciente == "Tonho")

	await tocar("ui_accept")
	var voltou: bool = await esperar(func() -> bool: return jogador.ativo and not vila.conversando)
	conferir("volta para a rua", voltou and jogador.get_viewport().get_camera_3d().name == "Camera")
	conferir("não dá para atender o Tonho duas vezes", not vila.pode_falar())

	await tocar("novo_dia")
	await esperar(func() -> bool: return current_scene != null and current_scene != vila)
	conferir("N começa o dia de novo", current_scene != null and not current_scene.atendido)
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)
