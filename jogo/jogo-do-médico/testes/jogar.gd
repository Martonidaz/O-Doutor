extends SceneTree
# Joga sozinho: anda até o Tonho, abre a consulta, escolhe e vive o resto da semana.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar.gd
# Grava num arquivo de teste, nunca em dados/bronze.

const DIARIO_DE_TESTE := "user://teste_vila/consultas.jsonl"
const LIMITE := 1200  # quadros: 20 segundos de jogo

var falhas := 0
var vila: Node3D
var jogador: CharacterBody3D
var partida: Node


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
	partida = root.get_node("Partida")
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
	conferir("a cena começa e esconde a tela de texto", not tela.visible and vila.get_node("Encenacao").roteiro != null)
	conferir("a decisão é gravada antes da cena", FileAccess.file_exists(DIARIO_DE_TESTE))
	await esperar(func() -> bool: return tela.visible)
	conferir("a escolha pelo teclado mostra o que acontece na hora",
		tela.recomecar.visible and tela.historia.text.contains("sem remédio"))
	conferir("a tela não entrega a honra", not tela.resultado.visible)
	var linha: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIARIO_DE_TESTE))
	conferir("grava a decisão de admitir",
		linha is Dictionary and linha.acao == "admitir" and linha.paciente == "Tonho")

	await tocar("ui_accept")
	var voltou: bool = await esperar(func() -> bool: return jogador.ativo and not vila.conversando)
	conferir("volta para a rua", voltou and jogador.get_viewport().get_camera_3d().name == "Camera")
	conferir("o segundo paciente do dia toma o lugar", vila.pode_falar() and vila.ficha.id == "Rita")
	partida.atender("Rita", "admitir", false)
	conferir("depois de dois, ninguém mais", not vila.pode_falar())
	await testar_ervas()

	await testar_menu()
	await dormir()
	conferir("N leva ao dia 2, com outro paciente", partida.dia == 2 and vila.ficha.id == "Firmino")
	await testar_exame()
	await testar_cenas()
	await testar_semana()
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func dormir() -> void:
	var antiga := vila.get_instance_id()  # o número continua valendo depois que a cena some
	await tocar("novo_dia")
	await esperar(func() -> bool: return current_scene != null and current_scene.get_instance_id() != antiga)
	vila = current_scene
	jogador = vila.get_node("Jogador")


func testar_menu() -> void:
	var menu: Control = vila.get_node("Interface/Menu")
	conferir("honra e fama não aparecem na rua", not menu.visible)
	await tocar("menu")
	conferir("M abre o menu e para o jogo", menu.visible and paused)
	conferir("o menu mostra a honra de admitir", menu.get_node("%Honra").text.begins_with("Honra: 6 "))
	conferir("o menu mostra a prática de oratória", "4 de 10 pontos" in menu.get_node("%Habilidades").text)
	await tocar("menu")
	conferir("M de novo fecha e o jogo continua", not menu.visible and not paused)


func testar_ervas() -> void:
	var erva: Node3D = vila.get_node("Ervas/Erva1")
	jogador.global_position = erva.global_position + Vector3(1, 0, 0)
	await physics_frame
	await process_frame
	await process_frame
	conferir("perto da erva a dica muda", "Colher" in vila.dica.text and vila.dica.visible)
	await tocar("falar")
	conferir("E colhe, e a erva some", partida.pontos.plantas == 2 and not erva.visible)


func testar_exame() -> void:
	partida.pontos.medicina = 10
	vila.abrir_consulta()
	await esperar(func() -> bool: return vila.lugar_da_consulta.get_child_count() > 0)
	var tela: Control = vila.lugar_da_consulta.get_child(0)
	var botao: Button = tela.get_node("%Examinar")
	conferir("com medicina 2 dá para examinar", botao.visible)
	botao.pressed.emit()
	conferir("o exame refaz a conta no caderno", "baço" in tela.caderno.text and not botao.visible)
	tela.queue_free()
	vila.conversando = false
	jogador.ativo = true
	partida.pontos.medicina = 0


func testar_visita() -> void:
	var visita: Dictionary = vila.visitas[0]
	var porta: Node3D = visita.porta
	# Um passo para dentro da rua, onde o médico alcança a pé.
	jogador.global_position = Vector3(signf(porta.global_position.x) * 3.0, 0, porta.global_position.z)
	for i in 3:
		await process_frame
	conferir("a porta convida a visitar", "Visitar" in vila.dica.text and vila.dica.visible)
	await tocar("falar")
	conferir("visitar ensina e fecha a porta", visita.caso.visitado and not porta.visible)


# Toca as três cenas, inteiras e puladas, e confere se tudo volta ao lugar.
func testar_cenas() -> void:
	vila.camera_da_conversa.make_current()
	var palco: Node3D = vila.get_node("Encenacao")
	var medico: Node3D = jogador.boneco
	var lugar := medico.position
	var lugar_da_camera: Vector3 = vila.camera_da_conversa.position
	for acao: String in ["tratar", "admitir", "tonico"]:
		for pular: bool in [false, true]:
			var fim := [false]
			var tocar_cena := func() -> void:
				await vila.encenar(acao)
				fim[0] = true
			tocar_cena.call()
			var quadros := 0
			while not fim[0] and quadros < LIMITE:
				if pular and quadros == 60:
					await tocar("falar")
				await process_frame
				quadros += 1
			var no_lugar: bool = (medico.position.is_equal_approx(lugar)
				and vila.camera_da_conversa.position.is_equal_approx(lugar_da_camera)
				and medico.get_node("%Chapeu").get_parent().name == "Pescoco"
				and not medico.get_node("%Cabelo").visible
				and palco.quinino.get_parent() == palco and palco.tonico.get_parent() == palco
				and palco.moeda.get_parent() == palco and not medico.posando)
			var nome := acao + (" pulada" if pular else " inteira")
			conferir("cena %s termina com tudo no lugar (%d quadros)" % [nome, quadros],
				fim[0] and no_lugar and (quadros < 80 if pular else quadros > 300))


# Vende tônico até o fim da semana, sem caminhar, e confere a reação da vila.
func testar_semana() -> void:
	var contou := false
	for i in 12:
		if not contou and not vila.visitas.is_empty():
			contou = vila.noticias.text != ""
			await testar_visita()
		if partida.semana_acabou():
			break
		while partida.tem_paciente():
			partida.atender("Tonho", "tonico", true)
		await dormir()
	conferir("as notícias aparecem de manhã", contou)
	conferir("a semana termina sem nada pendente", partida.semana_acabou() and partida.pendentes.is_empty())
	conferir("oito tônicos a doentes levam a honra ao mínimo", partida.honra == -100)
	var zefa: Node3D = vila.get_node("Moradores/Zefa")
	jogador.global_position = zefa.global_position + Vector3(-2, 0, 0)
	for i in 90:
		await process_frame
	# basis.z aponta para a frente do boneco; produto escalar negativo = de costas.
	var ate_medico := (jogador.global_position - zefa.global_position).normalized()
	conferir("Zefa dá as costas a quem tem pouca honra", zefa.fala.visible and zefa.global_basis.z.normalized().dot(ate_medico) < -0.8)
	await dormir()
	conferir("N depois do fim começa outra semana", partida.dia == 1 and partida.honra == 0)
