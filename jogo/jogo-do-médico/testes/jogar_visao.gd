extends SceneTree
# Troca entre primeira e terceira pessoa no teclado, no controle e no toque, e confere o que a câmera vê em cada uma.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar_visao.gd
# Com FOTOS=/pasta e uma janela, guarda uma imagem de cada parte.

const LIMITE := 1200

var falhas := 0
var partida: Node
var preferencias: Node
var vila: Node3D
var jogador: CharacterBody3D
var camera: Camera3D


func _init() -> void:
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
	if OS.get_environment("FOTOS") == "":
		return
	await quadros(20)
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("FOTOS"), nome])
	RenderingServer.render_loop_enabled = false


func livre() -> bool:
	return jogador.ativo and not vila.conversando and vila.cortina.modulate.a < 0.01


func apertar(acao: String) -> void:
	for apertada: bool in [true, false]:
		var evento := InputEventAction.new()
		evento.action = acao
		evento.pressed = apertada
		Input.parse_input_event(evento)
	await quadros(3)


func gatilho(valor: float) -> void:
	var evento := InputEventJoypadMotion.new()
	evento.axis = JOY_AXIS_TRIGGER_RIGHT
	evento.axis_value = valor
	Input.parse_input_event(evento)
	await process_frame


func cabeca() -> Vector3:
	return jogador.boneco.get_node("%Cabeca").global_position


# As peças da cabeça que esta câmera desenharia.
func cabeca_a_vista(de_quem: Camera3D) -> bool:
	return jogador.boneco.get_node("%Pescoco").find_children("*", "VisualInstance3D", true, false).any(
		func(peca: VisualInstance3D) -> bool: return peca.is_visible_in_tree() and peca.layers & de_quem.cull_mask != 0)


# Quanto o corpo está virado para longe do olhar, em radianos.
func desvio() -> float:
	return absf(angle_difference(jogador.boneco.rotation.y, jogador.braco.rotation.y + PI))


func jogar() -> void:
	await process_frame
	RenderingServer.render_loop_enabled = false  # só se desenha na hora da foto; precisa de --fixed-fps
	partida = root.get_node("Partida")
	preferencias = root.get_node("Preferencias")
	partida.arquivo = "user://teste_visao/partida.save"
	for nome: String in ["acorda_em_casa", "acasos_ligados", "valentoes_ligados", "visitas_ligadas", "historia_ligada"]:
		partida.set(nome, false)
	preferencias.valores.visao = "terceira"
	partida.comecar()
	change_scene_to_file("res://vila/vila.tscn")
	await scene_changed
	vila = current_scene
	jogador = vila.get_node("Jogador")
	camera = jogador.braco.get_node("Camera")
	await quadros(10)
	for no in vila.get_node("Gente").get_children() + vila.get_node("Bichos").get_children():
		no.queue_free()
	jogador.global_position = Vector3(0, 0, 8)
	await quadros(30)
	await testar_teclado()
	await testar_andar()
	await testar_corpo()
	await testar_controle()
	await testar_toque()
	await testar_outras_cameras()
	await testar_cavalo()
	await testar_nado()
	await testar_volta()
	testar_legendas()
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func testar_teclado() -> void:
	conferir("o jogo começa em terceira pessoa", not jogador.primeira and camera.global_position.distance_to(cabeca()) > 2.0 and cabeca_a_vista(camera))
	await foto("terceira")
	var tecla := InputEventKey.new()
	tecla.physical_keycode = KEY_V
	tecla.pressed = true
	Input.parse_input_event(tecla)
	await quadros(3)
	tecla = tecla.duplicate()
	tecla.pressed = false
	Input.parse_input_event(tecla)
	await quadros(20)
	conferir("V leva para dentro dos olhos (%.2f m)" % camera.global_position.distance_to(cabeca()), jogador.primeira and camera.global_position.distance_to(cabeca()) < 0.35)
	conferir("sem ver a própria cabeça por dentro", not cabeca_a_vista(camera))
	conferir("mas com o corpo à vista", jogador.boneco.visible and jogador.boneco.get_node("%Peito").layers & camera.cull_mask != 0)
	var arquivo := ConfigFile.new()
	arquivo.load(preferencias.ARQUIVO)
	conferir("e a escolha fica guardada", arquivo.get_value("preferencias", "visao") == "primeira")
	await foto("primeira")


func testar_andar() -> void:
	jogador.girar_camera(1.2, 0.0)
	await quadros(3)
	conferir("o corpo vira com o olhar", desvio() < 0.01)
	var frente: Vector3 = -jogador.braco.global_basis.z * Vector3(1, 0, 1)
	for acao: String in ["frente", "tras", "esquerda"]:
		var antes := jogador.global_position
		Input.action_press(acao)
		await quadros(30)
		Input.action_release(acao)
		var andou := (jogador.global_position - antes).normalized()
		await quadros(20)
		var certo: float = {"frente": 1.0, "tras": -1.0, "esquerda": 0.0}[acao]
		conferir("%s anda a partir do olhar, sem virar o corpo" % acao, absf(andou.dot(frente.normalized()) - certo) < 0.1 and desvio() < 0.01)
	# De cara numa parede, o olho não pode passar para o outro lado.
	var parede := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	forma.shape = BoxShape3D.new()
	forma.shape.size = Vector3(6, 4, 0.2)
	parede.add_child(forma)
	vila.add_child(parede)
	jogador.braco.rotation.y = 0.0
	parede.global_position = jogador.global_position + Vector3(0, 2, -1.5)
	Input.action_press("frente")
	Input.action_press("correr")
	var mais_perto := INF
	for i in 90:
		await physics_frame
		mais_perto = minf(mais_perto, camera.global_position.z - (parede.global_position.z + 0.1))
	Input.action_release("frente")
	Input.action_release("correr")
	conferir("correndo contra a parede, o olho fica do lado de cá (%.2f m)" % mais_perto, mais_perto > 0.06)
	parede.queue_free()
	await quadros(20)


func testar_corpo() -> void:
	jogador.girar_camera(0.0, -10.0)
	conferir("dá para olhar para os pés", jogador.braco.rotation.x < -1.2)
	await foto("para_baixo")
	jogador.braco.rotation.x = 0.0
	var em_pe := camera.global_position.y
	jogador.boneco.posando = true
	await vila.gestos.abaixar(1.0, 0.3)
	await quadros(30)
	conferir("quem se abaixa vê de mais baixo", camera.global_position.y < em_pe - 0.15)
	await vila.gestos.abaixar(0.0, 0.3)
	jogador.boneco.posando = false
	await quadros(30)
	partida.itens.append("panama")
	partida.aparencia.chapeu = "panama"
	vila.bau.arrumar()
	await quadros(5)
	conferir("chapéu novo também não tapa a vista", jogador.boneco.usa_chapeu and not cabeca_a_vista(camera))
	vila.ocio.parado = vila.ocio.proximo
	await quadros(10)
	conferir("parado, nenhum gesto mexe a vista sozinho", vila.ocio.fazendo == "")
	await vila.atacar()
	await quadros(2)
	conferir("de guarda, a maleta não tapa o adversário", jogador.boneco.luta > 0 and jogador.boneco.tem_maleta and jogador.maletas.size() > 0 and jogador.maletas.all(func(p: Node) -> bool: return p.layers & camera.cull_mask == 0))
	conferir("o soco sai e a vista continua nos olhos", camera.global_position.distance_to(cabeca()) < 0.6)


func testar_controle() -> void:
	# O gatilho desce aos poucos, e cada pedaço é um aviso.
	for valor: float in [0.2, 0.6, 0.8, 1.0]:
		await gatilho(valor)
	await quadros(3)
	conferir("RT troca uma vez só", not jogador.primeira)
	await gatilho(0.0)
	await gatilho(1.0)
	await gatilho(0.0)
	await quadros(3)
	conferir("e de novo volta", jogador.primeira)


func testar_toque() -> void:
	var toque: Control = root.get_node("Toque/Controles")
	toque.ligar(true)
	await quadros(5)
	conferir("o celular tem o botão Visão", "visao" in toque.botoes_visiveis() and toque.palavra("visao") == "Visão")
	await foto("celular_primeira")
	toque.apertar(toque.BOTOES.visao.acao)
	await quadros(3)
	conferir("e troca", not jogador.primeira)
	await foto("celular_terceira")
	toque.apertar(toque.BOTOES.visao.acao)
	await quadros(3)
	toque.ligar(false)
	await quadros(3)


func testar_outras_cameras() -> void:
	jogador.girar_camera(0.0, -0.3)
	var altura: float = jogador.braco.rotation.x
	vila.dupla.trocar()
	await esperar(func() -> bool: return jogador.braco.spring_length > 3.0)
	await quadros(2)
	conferir("na troca de irmão, a câmera lá do alto vê a cabeça", cabeca_a_vista(camera))
	await esperar(livre)
	await quadros(20)
	conferir("e volta para os olhos do outro", partida.e_ela() and not cabeca_a_vista(camera) and camera.global_position.distance_to(cabeca()) < 0.35 and absf(jogador.braco.rotation.x - altura) < 0.01)
	await foto("ela")
	jogador.global_position = vila.tonho.global_position + Vector3(-1.5, 0, 0)
	await quadros(5)
	vila.gestos.aproximar(vila.tonho)
	await quadros(10)
	var da_conversa := root.get_camera_3d()
	conferir("na conversa, a câmera de fora vê os dois inteiros", da_conversa != camera and cabeca_a_vista(da_conversa))
	await esperar(func() -> bool: return jogador.destino == Vector3.INF)
	await quadros(30)
	await foto("conversa")
	vila.gestos.soltar_camera()
	await quadros(20)
	conferir("e depois dela voltam os olhos", root.get_camera_3d() == camera and not cabeca_a_vista(camera))


func testar_cavalo() -> void:
	jogador.global_position = Vector3(0, 0, 8)
	await quadros(5)
	jogador.montar(vila.cavalo)
	await quadros(30)
	conferir("a cavalo, o olho sobe junto", camera.global_position.y > 1.9 and camera.global_position.distance_to(cabeca()) < 0.35)
	var giro: float = vila.cavalo.rotation.y
	jogador.girar_camera(0.8, 0.0)
	await quadros(10)
	conferir("e olhar em volta não vira o cavalo", absf(angle_difference(vila.cavalo.rotation.y, giro)) < 0.01)
	jogador.braco.rotation.y = jogador.boneco.rotation.y - PI
	await foto("a_cavalo")
	await apertar("visao")
	await foto("a_cavalo_terceira")
	await apertar("visao")
	jogador.apear()
	await quadros(20)


func testar_nado() -> void:
	var agua: Vector3 = jogador.arredores.agua.global_position
	jogador.global_position = Vector3(agua.x, 0, agua.z)
	await esperar(func() -> bool: return jogador.nadando)
	Input.action_press("frente")
	await quadros(40)
	conferir("nadando, o olho vai com a cabeça, acima da água (%.2f m)" % camera.global_position.y,
		jogador.nadando and camera.global_position.distance_to(cabeca()) < 0.35 and camera.global_position.y > 0.05)
	await foto("nado")
	Input.action_release("frente")
	jogador.global_position = Vector3(0, 0, 8)
	await esperar(func() -> bool: return not jogador.nadando)
	await quadros(20)


func testar_volta() -> void:
	jogador.girar_camera(0.0, 10.0)
	await apertar("visao")
	await quadros(20)
	conferir("de volta à terceira, a câmera respeita o limite dela", not jogador.primeira and jogador.braco.rotation.x <= jogador.CAMERA_CIMA)
	conferir("e mostra o boneco inteiro", cabeca_a_vista(camera) and jogador.boneco.visible and camera.global_position.distance_to(cabeca()) > 2.0)
	jogador.ativo = false
	await apertar("visao")
	conferir("no meio de uma cena a tecla não faz nada", not jogador.primeira)
	jogador.ativo = true
	preferencias.mudar("visao", "primeira")
	await quadros(3)
	conferir("as opções também trocam", jogador.primeira)
	preferencias.restaurar()
	await quadros(3)
	conferir("e \"Restaurar o original\" volta à terceira", not jogador.primeira)


# A linha de comandos do primeiro dia fica numa linha só, entre o mapinha e a borda.
func testar_legendas() -> void:
	var legenda: Label = vila.controles
	var cabem := root.get_visible_rect().size.x - legenda.offset_left
	var fonte := legenda.get_theme_font("font")
	for quem: String in ["teclas", "controle"]:
		for lingua: String in ["pt", "en"]:
			preferencias.comando = quem
			preferencias.falar_em(lingua)
			var largura := fonte.get_string_size(legenda.tr(vila.textos.controles), HORIZONTAL_ALIGNMENT_LEFT, -1, legenda.get_theme_font_size("font_size")).x
			conferir("os comandos cabem na tela (%s, %s: %d de %d)" % [quem, lingua, largura, cabem], largura <= cabem)
	preferencias.comando = "teclas"
	preferencias.falar_em("pt")
