extends SceneTree
# Joga sozinho: anda até o Tonho, abre a consulta, escolhe, entra em casa, compra e conversa.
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
	partida.vida_ligada = false
	partida.valentoes_ligados = false
	partida.acasos_ligados = false
	partida.acorda_em_casa = false  # a manhã de pijama tem o teste dela, em jogar_asseio.gd
	partida.casos_ligados = false
	partida.visitas_ligadas = false
	partida.arquivo = "user://teste_vila/partida.save"  # nunca a partida de verdade
	partida.historia_ligada = false
	# Quem passeia pode chegar perto do médico parado, e E puxaria conversa com ele.
	for alguem in vila.get_node("Gente").get_children():
		alguem.queue_free()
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

	conferir("cinco doenças no caderno e quatro perguntas", tela.caderno.text.count("%") == 5 and tela.perguntas.get_child_count() == 4)
	tela.descobrir("calafrio")
	tela.descobrir("tosse")
	conferir("depois de duas perguntas, só resta escolher", tela.perguntas.get_child_count() == 0)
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
	conferir("o segundo paciente do dia toma o lugar", vila.pode_falar() and vila.ficha.id != "Tonho")
	partida.atender(vila.ficha.id, "admitir", "resfriado")
	conferir("depois de dois, ninguém mais", not vila.pode_falar())
	await testar_ervas()

	await testar_menu()
	await dormir()
	conferir("N leva ao dia 2", partida.dia == 2 and partida.tem_paciente())
	await testar_tratamento()
	await testar_cenas()
	await testar_loja()
	await testar_conversa()
	await testar_portas_e_bichos()
	await testar_casa()
	await testar_dias()
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func dormir() -> void:
	var antiga := vila.get_instance_id()  # o número continua valendo depois que a cena some
	await tocar("novo_dia")
	await esperar(func() -> bool: return current_scene != null and current_scene.get_instance_id() != antiga)
	vila = current_scene
	jogador = vila.get_node("Jogador")
	# Polícia e vingança têm o teste delas, em jogar_rua.gd. Aqui prenderiam o médico no meio.
	partida.suspeita = 0
	partida.inimigos.clear()
	for alguem in vila.get_node("Gente").get_children():
		if alguem.papel != "passante":
			alguem.queue_free()


func testar_menu() -> void:
	var menu: Control = vila.get_node("Interface/Menu")
	conferir("honra e fama não aparecem na rua", not menu.visible)
	await tocar("menu")
	conferir("M abre o menu e para o jogo", menu.visible and paused)
	conferir("o menu mostra a honra de admitir", menu.get_node("%Honra").text.begins_with("Honra: 6 "))
	conferir("a árvore mostra a prática de persuasão", "4 de 10 pontos" in menu.get_node("%Arvore").descrever("oratoria"))
	menu.get_node("%AbrirHabilidades").pressed.emit()
	conferir("a árvore abre no lugar do menu", menu.get_node("%Arvore").visible and not menu.get_node("%Centro").visible)
	menu.get_node("%Arvore").voltar.pressed.emit()
	conferir("e fechar traz o menu de volta", menu.get_node("%Centro").visible)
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
	await esperar(func() -> bool: return jogador.ativo and not vila.conversando)
	conferir("E colhe, e a erva some", partida.mala.ervas == 1 and not erva.visible)


func testar_tratamento() -> void:
	partida.pontos.medicina = 10
	vila.abrir_consulta()
	await esperar(func() -> bool: return vila.lugar_da_consulta.get_child_count() > 0 and not vila.cortina.modulate.a > 0)
	var tela: Control = vila.lugar_da_consulta.get_child(0)
	tela.caminho_do_diario = DIARIO_DE_TESTE
	conferir("com medicina 2 há quatro perguntas e um exame", tela.perguntas.get_child_count() == 5)
	tela.descobrir("baco")
	conferir("o exame não gasta pergunta", tela.examinou and tela.perguntas.get_child_count() == 4)
	tela.mostrar_remedios()
	conferir("cinco remédios, o jeito de receitar e a opção de pensar", tela.remedios.get_child_count() == 7)
	tela.escolher("tratar", "soro")
	conferir("na cena, o doutor fala do remédio escolhido", await esperar(func() -> bool:
		return texto_na_cena().contains(tela.textos.remedios.soro.fala)))
	await esperar(func() -> bool: return tela.visible)
	tela.terminou.emit()
	await esperar(func() -> bool: return jogador.ativo and not vila.conversando)
	partida.pontos.medicina = 0


func texto_na_cena() -> String:
	var textos := ""
	for rotulo: Label in vila.get_node("Encenacao").find_children("*", "Label", true, false):
		textos += rotulo.text
	return textos


# Põe o médico ao lado de alguém ou de algo e aperta E.
func usar(alvo: Node3D, lado := Vector3(0.8, 0, 0)) -> void:
	jogador.global_position = Vector3(alvo.global_position.x, 0, alvo.global_position.z) + lado
	for i in 3:
		await physics_frame
		await process_frame
	await tocar("falar")


func botoes() -> Array[Node]:
	return vila.painel.get_node("%Opcoes").get_children()


func testar_loja() -> void:
	partida.dinheiro = 45
	await usar(vila.get_node("Moradores/Nicolau"))
	conferir("E abre a banca de Nicolau", vila.painel.visible and botoes().size() == 10)  # cinco coisas, as armas, o causo dele, a conversa, a briga e a saída
	botoes()[2].pressed.emit()
	conferir("o paletó é comprado uma vez só", partida.dinheiro == 25 and botoes()[2].disabled)
	conferir("o alambique fica para depois", botoes()[3].disabled)
	botoes()[-1].pressed.emit()
	conferir("fechar devolve o controle", jogador.ativo and not vila.painel.visible)


func testar_conversa() -> void:
	var honra: int = partida.honra
	await usar(vila.get_node("Moradores/Juca"))
	await esperar(func() -> bool: return vila.painel.visible)
	conferir("a câmera chega perto dos dois", await esperar(func() -> bool: return vila.gestos.camera.current))
	conferir("E abre a conversa com Seu Juca", vila.painel.visible and vila.painel.get_node("%Titulo").text == "Seu Juca")
	botoes()[0].pressed.emit()
	conferir("dar as moedas custa 5 e rende honra", partida.dinheiro == 20 and partida.honra == honra + 4)
	conferir("a resposta fica na tela", "Deus lhe pague" in vila.painel.get_node("%Texto").text)
	botoes()[-1].pressed.emit()  # os outros botões puxam mais uma rodada
	await process_frame
	conferir("Seu Juca só conversa de novo amanhã", not "Conversar" in vila.dica.text or not vila.dica.visible)


func testar_portas_e_bichos() -> void:
	# Os tônicos vendidos antes podem ter chamado um soldado, que prenderia o médico no meio do teste.
	partida.suspeita = 0
	for alguem in vila.get_node("Gente").get_children():
		alguem.queue_free()
	var livre := func() -> bool: return jogador.ativo and not vila.conversando
	var cachorro: Node3D = vila.get_node("Bichos/Baleia")
	cachorro.global_position = lugar_vazio(cachorro)
	await usar(cachorro)
	await esperar(livre)
	if not cachorro.amigo():
		print("  em ", jogador.global_position, " a dica era: ", vila.dica.text, " | painel: ", vila.painel.visible)
	conferir("o carinho ensina a lidar com animais", partida.pontos.animais > 0)
	conferir("o carinho faz um amigo", cachorro.amigo() and jogador.boneco.agachado == 0.0)
	jogador.global_position += Vector3(0, 0, -8)
	conferir("o cachorro amigo vem atrás", await esperar(func() -> bool: return cachorro.global_position.distance_to(jogador.global_position) < 2.0))
	var calango: Node3D = vila.get_node("Bichos/Calango3")
	jogador.global_position = calango.global_position + Vector3(1.5, 0, 0)
	conferir("o calango foge", await esperar(func() -> bool: return calango.global_position.distance_to(jogador.global_position) > 3.0))


# O ponto da rua mais folgado: aquele em que o alvo mais próximo está o mais longe possível.
func lugar_vazio(menos: Node3D) -> Vector3:
	var melhor := Vector3.ZERO
	var maior := 0.0
	for x in range(-2, 3):
		for z in range(12, -16, -1):
			var ponto := Vector3(x, 0, z)
			var folga := INF
			for alvo: Dictionary in vila.alvos():
				if alvo.no != menos:
					# O médico fica ao lado do bicho: o lugar dele também tem de estar longe dos outros.
					for lugar: Vector3 in [ponto, ponto + Vector3(0.8, 0, 0)]:
						folga = minf(folga, alvo.no.global_position.distance_to(lugar) - alvo.get("alcance", 0.0))
			if folga > maior:
				maior = folga
				melhor = ponto
	return melhor


func testar_casa() -> void:
	await usar(vila.get_node("PortaDoBento"), Vector3(-1, 0, 0))
	conferir("E entra na casa do Bento", await esperar(func() -> bool: return jogador.global_position.x > 70 and not vila.conversando))
	for i in 60:
		await physics_frame
	conferir("o chão da casa segura o médico", absf(jogador.global_position.y) < 0.1)
	partida.mala.garrafas = 0
	await usar(vila.casa.get_node("Bancada"), Vector3.ZERO)
	conferir("E abre a bancada", vila.painel.visible)
	botoes()[0].pressed.emit()
	await esperar(func() -> bool: return partida.mala.garrafas == 1 and vila.painel.visible)
	conferir("a garrafa aparece na prateleira", vila.casa.get_node("Vidro0").visible and not vila.casa.get_node("Vidro1").visible)
	conferir("preparar gasta 2 moedas e enche uma garrafa", partida.dinheiro == 18 and partida.mala.garrafas == 1)
	botoes()[-1].pressed.emit()
	await usar(vila.casa.get_node("Saida"), Vector3.ZERO)
	conferir("E sai para a rua", await esperar(func() -> bool: return jogador.global_position.x < 10 and not vila.conversando))


func testar_visita() -> void:
	# A fila é sorteada, e às vezes há outra conversa na mesma porta: uma missão, um mestre, quem passa ou um bicho.
	# Só esconder não basta: missões e caminhos voltam a aparecer a cada quadro, no _process deles.
	for no: Node3D in [vila.missoes, vila.caminhos]:
		no.process_mode = Node.PROCESS_MODE_DISABLED
		no.hide()
	for no in vila.get_node("Gente").get_children() + vila.get_node("Bichos").get_children():
		no.queue_free()
	var visita: Dictionary = vila.visitas[0]
	var porta: Node3D = visita.porta
	# Um passo para dentro da rua, onde o médico alcança a pé.
	jogador.global_position = visita.casa.to_global(Vector3(0, 0, 4.6))
	for i in 3:
		await process_frame
	conferir("a porta convida a visitar", "Visitar" in vila.dica.text and vila.dica.visible)
	await tocar("falar")
	# Se foi milagre, a família pergunta a quem agradecer, e alguém tem de responder.
	await esperar(func() -> bool:
		if vila.painel.visible:
			vila.painel.get_node("%Opcoes").get_child(0).pressed.emit()
		return jogador.ativo and not vila.conversando)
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
				await vila.encenar(acao, vila.ficha.merged({"fala": "Tome isto."}))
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
				and medico.get_node("%Cabelo").visible
				and palco.quinino.get_parent() == palco and palco.tonico.get_parent() == palco
				and palco.moeda.get_parent() == palco and not medico.posando)
			var nome := acao + (" pulada" if pular else " inteira")
			conferir("cena %s termina com tudo no lugar (%d quadros)" % [nome, quadros],
				fim[0] and no_lugar and (quadros < 80 if pular else quadros > 300))


# Vende tônico por seis dias, sem caminhar, e confere a reação da vila.
func testar_dias() -> void:
	var contou := false
	partida.mala.garrafas = 99
	for i in 6:
		if not contou and not vila.visitas.is_empty():
			contou = vila.noticias.text != ""
			await testar_visita()
		while partida.tem_paciente():
			partida.atender("Tonho", "tonico", "maleita")
		await dormir()
	conferir("as notícias aparecem de manhã", contou)
	conferir("os dias continuam depois do sétimo (dia %d, honra %d, vida %d)" % [partida.dia, partida.honra, partida.vida], partida.dia == 8 and partida.tem_paciente())
	conferir("muitos tônicos a doentes levam a honra ao mínimo", partida.honra == -100)
	var zefa: Node3D = vila.get_node("Moradores/Zefa")
	jogador.global_position = zefa.global_position + Vector3(-2, 0, 0)
	for i in 90:
		await process_frame
	# Aqui os quadros correm mais que o som: cala quem estiver falando e pede a ela.
	root.get_node("Som").calar()
	zefa.cumprimentar()
	await process_frame
	conferir("Zefa fala de onde ela está", zefa.get_children().any(func(no: Node) -> bool: return no is AudioStreamPlayer3D))
	# basis.z aponta para a frente do boneco; produto escalar negativo = de costas.
	var ate_medico := (jogador.global_position - zefa.global_position).normalized()
	conferir("Zefa dá as costas a quem tem pouca honra", zefa.fala.visible and zefa.global_basis.z.normalized().dot(ate_medico) < -0.8)
