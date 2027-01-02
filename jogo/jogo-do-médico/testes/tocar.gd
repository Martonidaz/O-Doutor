extends SceneTree
# Joga só com toques simulados: anda, gira a câmera, conversa e usa o menu.
#   godot --headless --path . --fixed-fps 60 --script res://testes/tocar.gd
# Com "-- pasta" no fim, e sem --headless, guarda imagens nessa pasta.

const LIMITE := 1200

var falhas := 0
var vila: Node3D
var jogador: CharacterBody3D
var toque: Control
var pasta := ""


func _init() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		pasta = OS.get_cmdline_user_args()[0]
	jogar()


func conferir(nome: String, passou: bool) -> void:
	print("ok     " if passou else "FALHOU ", nome)
	if not passou:
		falhas += 1


func esperar(condicao: Callable) -> bool:
	for i in LIMITE:
		if condicao.call():
			return true
		await process_frame
	return false


func quadros(quantos: int) -> void:
	for i in quantos:
		await physics_frame


func foto(nome: String) -> void:
	if pasta == "":
		return
	await quadros(5)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(pasta.path_join(nome + ".png"))


# Os eventos chegam em pontos da janela; a tela do jogo pode ter outra escala.
func na_janela(lugar: Vector2) -> Vector2:
	return root.get_final_transform() * lugar


func dedo(numero: int, lugar: Vector2, encosta: bool) -> void:
	var evento := InputEventScreenTouch.new()
	evento.index = numero
	evento.position = na_janela(lugar)
	evento.pressed = encosta
	Input.parse_input_event(evento)
	await quadros(2)


func arrastar(numero: int, de: Vector2, ate: Vector2) -> void:
	var evento := InputEventScreenDrag.new()
	evento.index = numero
	evento.position = na_janela(ate)
	evento.relative = root.get_final_transform().basis_xform(ate - de)
	Input.parse_input_event(evento)
	await quadros(2)


func tocar_em(lugar: Vector2) -> void:
	await dedo(0, lugar, true)
	await dedo(0, lugar, false)


func botao(nome: String) -> void:
	conferir("o botão %s está na tela" % nome, nome in toque.botoes_visiveis())
	await tocar_em(toque.lugar_do_botao(nome))


func velocidade() -> float:
	return Vector2(jogador.velocity.x, jogador.velocity.z).length()


func jogar() -> void:
	await process_frame
	var partida: Node = root.get_node("Partida")
	partida.vida_ligada = false
	partida.valentoes_ligados = false
	partida.casos_ligados = false
	partida.acasos_ligados = false
	partida.visitas_ligadas = false
	partida.arquivo = "user://teste_toque/partida.save"  # nunca a partida de verdade
	if "historia_ligada" in partida:
		partida.historia_ligada = false
	change_scene_to_file("res://vila/vila.tscn")
	await scene_changed
	vila = current_scene
	jogador = vila.get_node("Jogador")
	toque = root.get_node("Toque/Controles")
	await quadros(30)
	conferir("no computador os controles de toque ficam escondidos", not toque.visible)

	# Um dedo na esquerda anda. Meio caminho é meia velocidade; a borda corre.
	var apoio := Vector2(200, toque.size.y - 200)
	var frente := Vector2(0, -toque.RAIO)
	await dedo(0, apoio, true)
	conferir("tocar mostra os controles", toque.visible)
	await quadros(2)
	conferir("o mapa sai de baixo do direcional", vila.get_node("%Minimapa").position.y < 200)
	var varal: Control = vila.get_node("%Varal")
	conferir("o varal não encosta no menu nem no direcional", varal.comeco() + varal.largura_total() <= toque.lugar_do_botao("menu").x - toque.BOTOES.menu.raio
		and varal.lugares().doses.y + varal.FOLHETO.y * varal.escala < toque.lugar_do_botao("usar").y - toque.BOTOES.usar.raio)
	conferir("nem o mapa encosta no varal", vila.get_node("%Minimapa").position.y > varal.TOPO + varal.FOLHETO.y * varal.escala)
	conferir("e esconde a legenda do teclado", vila.controles.modulate.a == 0.0)
	await arrastar(0, apoio, apoio + frente * 0.1)
	await quadros(30)
	conferir("tremor do dedo não anda", velocidade() < 0.01)
	await arrastar(0, apoio, apoio + frente * 0.6)
	await quadros(30)
	conferir("meio caminho anda devagar (%.1f m/s)" % velocidade(), velocidade() > 1.0 and velocidade() < 2.9)
	await arrastar(0, apoio, apoio + frente * 1.5)
	await quadros(30)
	conferir("na borda corre a 6 m/s (%.1f)" % velocidade(), absf(velocidade() - 6.0) < 0.1)

	# Outro dedo, na direita, gira a câmera sem atrapalhar o primeiro.
	var giro: float = jogador.braco.rotation.y
	await dedo(1, Vector2(900, 300), true)
	conferir("o segundo dedo não muda a câmera só de encostar", is_equal_approx(jogador.braco.rotation.y, giro))
	await arrastar(1, Vector2(900, 300), Vector2(1000, 300))
	conferir("arrastar 100 pontos gira 0,5 radiano (%.2f)" % (giro - jogador.braco.rotation.y),
		absf(giro - jogador.braco.rotation.y - 0.5) < 0.02)
	await foto("rua")
	conferir("e o médico continua correndo", velocidade() > 5.0)
	await dedo(1, Vector2(1000, 300), false)
	await dedo(0, apoio, false)
	await quadros(30)
	conferir("soltar o dedo para o médico", velocidade() < 0.01)

	# O sinal chega quando o médico ataca de fato. A lista guarda a conta.
	var golpes := []
	jogador.atacou.connect(func() -> void: golpes.append(1))
	await tocar_em(Vector2(900, 300))
	conferir("tocar na rua não bate em ninguém", golpes.is_empty())
	await botao("bater")
	await quadros(40)
	conferir("o botão de bater bate uma vez", golpes.size() == 1)

	await quadros(40)
	for novo: String in ["trocar", "maleta", "chapeu"]:
		conferir("o botão %s não fica em cima de outro" % novo, toque.botoes_visiveis().all(func(nome: String) -> bool:
			return nome == novo or toque.lugar_do_botao(nome).distance_to(toque.lugar_do_botao(novo)) > toque.BOTOES[nome].raio + toque.BOTOES[novo].raio))
	var missao: Label = vila.missoes.placar
	missao.text = "Chamar Dona Zefa para o parto na roça antes que anoiteça, e voltar com a água do poço velho.\n120 m"
	await quadros(3)
	var escrito := Rect2(missao.global_position, Vector2(missao.size.x, missao.get_line_count() * missao.get_line_height()))
	for novo: String in ["trocar", "maleta", "chapeu"]:
		var onde: Vector2 = toque.lugar_do_botao(novo)
		conferir("o botão %s não tapa o texto da missão" % novo, onde.distance_to(onde.clamp(escrito.position, escrito.end)) > toque.BOTOES[novo].raio)
	await foto("maleta")
	await botao("maleta")
	await quadros(60)
	conferir("o botão da maleta a põe no chão", not partida.com_maleta())
	await botao("maleta")
	await quadros(80)
	conferir("e a pega de volta", partida.com_maleta())
	await botao("chapeu")
	await quadros(60)
	conferir("o botão do chapéu o tira", not jogador.boneco.usa_chapeu)
	await botao("chapeu")
	await quadros(60)
	conferir("e o põe de volta", jogador.boneco.usa_chapeu)

	await botao("menu")
	conferir("o botão de menu abre o menu", vila.get_node("Interface/Menu").visible and paused)
	var continuar: Button = vila.get_node("Interface/Menu").get_node("%Continuar")
	conferir("os botões do menu têm altura para o dedo", continuar.size.y >= toque.ALTURA_PARA_O_DEDO)
	await foto("menu")
	await botao("menu")
	conferir("e fecha", not paused)
	await botao("menu")
	await tocar_em(continuar.get_global_rect().get_center())
	conferir("tocar em Continuar também fecha", not paused)

	await botao("mapa")
	conferir("tocar no mapinha abre o mapa inteiro", vila.mapa_grande.visible)
	await foto("mapa")
	await tocar_em(Vector2(640, 360))
	conferir("tocar no mapa inteiro o fecha", not vila.mapa_grande.visible and jogador.ativo)

	# Conversa inteira por toque, com o dedo de andar ainda na tela.
	# Quem passa e os bichos andam ao acaso: um deles encostado no médico ficaria com o botão no lugar do Tonho.
	for no in vila.get_node("Gente").get_children() + vila.get_node("Bichos").get_children():
		no.queue_free()
	await quadros(3)
	jogador.global_position = vila.tonho.global_position + Vector3(-1.5, 0, 0)
	jogador.velocity = Vector3.ZERO
	await quadros(5)
	conferir("o botão diz a ação, sem letra de teclado", toque.palavra("usar") == "Falar")
	conferir("nem os dois-pontos da dica", toque.primeira_palavra("E   Comprar: remédios") == "Comprar")
	conferir("a dica na tela também", vila.dica.tr(vila.dica.text).begins_with("Falar com"))
	await foto("perto")
	await dedo(3, apoio, true)
	await arrastar(3, apoio, apoio + frente * 0.3)
	await botao("usar")
	await esperar(func() -> bool: return vila.lugar_da_consulta.get_child_count() > 0)
	var tela: Control = vila.lugar_da_consulta.get_child(0)
	tela.caminho_do_diario = "user://teste_toque/consultas.jsonl"
	await quadros(30)
	conferir("a conversa solta o direcional", toque.alavanca == Vector2.ZERO and not Input.is_action_pressed("frente"))
	await dedo(3, apoio, false)
	conferir("na consulta não há botões por cima", toque.botoes_visiveis().is_empty())
	await foto("consulta")
	var tonico: Control = tela.get_node("%Tonico")
	conferir("o varal some na consulta", not varal.visible)
	conferir("a última resposta cabe na tela", tonico.get_global_rect().end.y <= toque.size.y)
	var admitir: Button = tela.get_node("%Admitir")
	await tocar_em(admitir.get_global_rect().get_center())
	conferir("tocar na resposta escolhe", vila.get_node("Encenacao").roteiro != null)
	await quadros(60)
	conferir("o aviso de teclas da cena some", vila.get_node("Encenacao").get_node("%Pular").tr(vila.get_node("Encenacao").get_node("%Pular").text) == " ")
	await foto("cena")
	await botao("usar")
	await esperar(func() -> bool: return tela.visible)
	await quadros(5)
	await foto("resultado")
	await tocar_em(tela.recomecar.get_global_rect().get_center())
	conferir("tocar em voltar devolve a rua", await esperar(func() -> bool: return toque.andando()))
	await quadros(30)

	await testar_briga(partida)
	partida.atendidos_hoje = partida.PACIENTES_POR_DIA
	await quadros(3)
	await foto("noite")
	var dia: int = partida.dia
	await botao("dormir")
	await quadros(30)
	conferir("o botão de dormir passa o dia", partida.dia == dia + 1)

	# Voltar do Android abre o menu em vez de fechar o jogo.
	vila = current_scene
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await quadros(3)
	conferir("o botão Voltar abre o menu", paused)
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await quadros(3)

	var tecla := InputEventKey.new()
	tecla.physical_keycode = KEY_W
	tecla.pressed = true
	Input.parse_input_event(tecla)
	await quadros(3)
	conferir("usar o teclado esconde os controles de toque", not toque.visible and vila.controles.modulate.a == 1.0)
	conferir("e as dicas voltam a falar de teclas", vila.dica.tr("E   Apear") == "E   Apear")
	conferir("e o mapa volta ao lugar", vila.get_node("%Minimapa").position.y > 400)
	await testar_recorte()
	await testar_frases()
	await testar_abertura()
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func testar_briga(partida: Node) -> void:
	conferir("sem briga, não há botão de defender", not "defender" in toque.botoes_visiveis())
	partida.ganhar_arma("cacete")
	jogador.global_position = Vector3(0, 0.1, 6)
	var ele: CharacterBody3D = vila.perigo.briga.mandar("bravo")
	ele.global_position = Vector3(0, 0.1, 3.5)
	vila.perigo.briga.partir(ele, false)
	ele.falta = 60.0
	await quadros(5)
	conferir("na briga aparecem defender e arma", toque.botoes_visiveis().has("defender") and toque.botoes_visiveis().has("arma"))
	await dedo(4, toque.lugar_do_botao("defender"), true)
	await quadros(10)
	conferir("segurar o botão levanta a guarda", jogador.guarda_ha > 0.1)
	await foto("briga")
	await dedo(4, toque.lugar_do_botao("defender"), false)
	await quadros(3)
	conferir("e soltar abaixa", jogador.guarda_ha < 0)
	var botoes: Array = ["usar", "bater", "defender", "arma"]
	for i in botoes.size():
		for j in i:
			var longe: float = toque.lugar_do_botao(botoes[i]).distance_to(toque.lugar_do_botao(botoes[j]))
			if longe < toque.BOTOES[botoes[i]].raio + toque.BOTOES[botoes[j]].raio:
				conferir("%s e %s não se encostam" % [botoes[i], botoes[j]], false)
	await tocar_em(toque.lugar_do_botao("arma"))
	conferir("o botão de arma guarda a que está na mão", partida.arma == "")
	ele.queue_free()
	partida.brigas = {}
	await quadros(30)


# O iPhone deitado perde um pedaço de cada lado para o recorte da câmera.
func testar_recorte() -> void:
	# Um iPhone 15: 2556 x 1179 pontos, com 177 de cada lado fora da parte segura.
	var margens: Vector2 = toque.medir_margens(Rect2i(177, 0, 2202, 1116), Vector2i(2556, 1179), 1560.0)
	conferir("a margem vira pontos do jogo (%.0f)" % margens.x, absf(margens.x - 108.0) < 0.1 and absf(margens.y - 108.0) < 0.1)
	conferir("tela sem recorte não tem margem", toque.medir_margens(Rect2i(0, 0, 1280, 720), Vector2i(1280, 720), 1280.0) == Vector2.ZERO)
	var varal: Control = vila.get_node("%Varal")
	var largura := varal.size.x
	var menu: Vector2 = toque.lugar_do_botao("menu")
	toque.margens = Vector2(108, 90)
	await quadros(3)
	conferir("o varal cede dos dois lados", is_equal_approx(varal.position.x, 108) and is_equal_approx(varal.size.x, largura - 198))
	conferir("o botão de menu sai do recorte", is_equal_approx(menu.x - toque.lugar_do_botao("menu").x, 90))
	await dedo(0, Vector2(900, 300), true)
	await dedo(0, Vector2(900, 300), false)
	conferir("e o mapa também", is_equal_approx(vila.get_node("%Minimapa").position.x, 126))
	await foto("recorte")
	toque.margens = Vector2.ZERO
	await quadros(3)
	conferir("sem a margem, o varal volta", is_equal_approx(varal.position.x, 0) and is_equal_approx(varal.size.x, largura))


# Nenhum texto do jogo pode citar uma tecla quando os controles de toque estão ligados.
func testar_frases() -> void:
	await dedo(0, Vector2(900, 300), true)
	await dedo(0, Vector2(900, 300), false)
	var tecla := RegEx.create_from_string("(*UCP)^E  |[Aa]perte [A-Z]\\b|\\b(Enter|Esc|Shift|F3|clique|mouse|teclado|tecla|Espaço:?|Segure C)\\b")
	var sobras: Array[String] = []
	for arquivo in DirAccess.get_files_at("res://textos"):
		var textos: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://textos/" + arquivo))
		if arquivo == "rede.json":
			textos.erase("ao_lado")  # dois jogadores lado a lado, só no computador
		juntar_sobras(textos, tecla, sobras)
	conferir("nenhuma frase cita uma tecla no celular %s" % [sobras], sobras.is_empty())


func juntar_sobras(valor: Variant, tecla: RegEx, sobras: Array[String]) -> void:
	if valor is String:
		# A legenda do teclado some inteira no toque, então não conta.
		if tecla.search(toque.tr(valor)) and not valor.begins_with("W A S D") and not valor.begins_with("1 a {n}"):
			sobras.append(valor)
	elif valor is Array or valor is Dictionary:
		for item: Variant in (valor if valor is Array else valor.values()):
			juntar_sobras(item, tecla, sobras)


func testar_abertura() -> void:
	paused = false
	change_scene_to_file("res://abertura/abertura.tscn")
	await scene_changed
	await quadros(5)
	await foto("abertura")
	await botao("pular")
	conferir("tocar em Pular leva da abertura para a vila", await esperar(func() -> bool:
		return current_scene != null and current_scene.name == "Vila"))
