extends SceneTree
# Lê o jornal, acha as doze coisas de 1878 e manda BRASIL pelo telégrafo, como quem joga.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar_epoca.gd
# Com "-- pasta" no fim, e sem --headless, guarda imagens nessa pasta.

const Regras = preload("res://regras/epoca.gd")
const Calendario = preload("res://regras/calendario.gd")
const Cidades = preload("res://regras/cidades.gd")
const Gado = preload("res://regras/gado.gd")

var falhas := 0
var pasta := ""
var vila: Node3D
var epoca: Node3D
var partida: Node


func _init() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		pasta = OS.get_cmdline_user_args()[0]
		RenderingServer.render_loop_enabled = false
	jogar()


func conferir(nome: String, passou: bool) -> void:
	print("ok     " if passou else "FALHOU ", nome)
	if not passou:
		falhas += 1


func quadros(quantos: int) -> void:
	for i in quantos:
		await physics_frame


func foto(nome: String, no: Node3D = null) -> void:
	if pasta == "":
		return
	var camera: Camera3D
	if no:
		camera = Camera3D.new()
		root.add_child(camera)
		camera.global_position = no.to_global(Vector3(1.1, 1.75, 2.6))
		camera.look_at(no.to_global(Vector3(0.1, 0.9, 0)))
		camera.make_current()
	RenderingServer.render_loop_enabled = true
	for i in 4:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
	RenderingServer.render_loop_enabled = false
	if camera:
		camera.queue_free()
		await process_frame


func opcoes() -> Array:
	return vila.painel.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree() and not b.is_queued_for_deletion())


func apertar(comeco: String) -> bool:
	for botao: Button in opcoes():
		if botao.text == comeco or (comeco.length() > 1 and not comeco[0] in "·—" and botao.text.begins_with(comeco)):
			botao.pressed.emit()
			await quadros(3)
			return true
	print("       não há \"%s\" em %s" % [comeco, opcoes().map(func(b: Button) -> String: return b.text)])
	return false


func jogar() -> void:
	await process_frame
	partida = root.get_node("Partida")
	partida.arquivo = "user://teste_epoca/partida.save"
	partida.historia_ligada = false
	partida.casos_ligados = false
	partida.visitas_ligadas = false
	partida.valentoes_ligados = false
	partida.comecar()
	change_scene_to_file("res://vila/vila.tscn")
	await scene_changed
	vila = current_scene
	epoca = vila.epoca
	await quadros(60)
	vila.fechar_painel()
	testar_lugares()
	await testar_dica()
	await testar_jornal()
	await testar_almanaque()
	await testar_telegrafo()
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


# Nada em cima de parede, de gente, de porta ou de caminho.
func testar_lugares() -> void:
	var espaco := vila.get_world_3d().direct_space_state
	var ruins: Array[String] = []
	for id: String in epoca.lugares:
		var no: Node3D = epoca.lugares[id]
		var aqui := no.global_position
		var consulta := PhysicsShapeQueryParameters3D.new()
		consulta.shape = CylinderShape3D.new()
		consulta.shape.radius = 0.42
		consulta.shape.height = 1.0
		consulta.collision_mask = 5
		consulta.transform = Transform3D(Basis(), aqui + Vector3(0, 0.8, 0))
		var bateu := espaco.intersect_shape(consulta, 1)
		if not bateu.is_empty():
			ruins.append("%s bate em %s" % [id, bateu[0].collider.get_path()])
		for i in Cidades.LISTA.size():
			for ponto: Vector3 in vila.perigo.caminhos(i):
				if ponto.distance_to(aqui) < 1.2:
					ruins.append("%s no caminho %s" % [id, ponto])
		for ponto: Vector3 in Gado.CAMINHO:
			if ponto.distance_to(aqui) < 2.0:
				ruins.append("%s no caminho do gado" % id)
		for pessoa in get_nodes_in_group("de_pe"):
			if pessoa.is_visible_in_tree() and pessoa.global_position.distance_to(aqui) < 1.2:
				ruins.append("%s em cima de %s (%.1f m)" % [id, pessoa.name, pessoa.global_position.distance_to(aqui)])
		for alvo: Dictionary in vila.alvos():
			if alvo.no != no and is_instance_valid(alvo.no) and alvo.no.global_position.distance_to(aqui) < 1.0:
				ruins.append("%s em cima de %s (\"%s\")" % [id, alvo.no.name, alvo.dica])
	conferir("cada coisa tem o seu lugar livre %s" % [ruins], ruins.is_empty())
	conferir("o jornal e as doze coisas estão na rua", epoca.lugares.size() == Regras.ACHADOS.size() + 1)


# De perto, o botão é o da coisa, e não o de um vizinho.
func testar_dica() -> void:
	for alguem in vila.get_node("Gente").get_children() + vila.get_node("Bichos").get_children():
		alguem.queue_free()
	await quadros(3)
	var erradas: Array[String] = []
	for id: String in epoca.lugares:
		var no: Node3D = epoca.lugares[id]
		vila.jogador.global_position = no.to_global(Vector3(0, 0, 0.9))
		vila.jogador.velocity = Vector3.ZERO
		await quadros(6)
		var certa: String = epoca.textos.dicas["jornal_novo" if id == "jornal" else id]
		if vila.dica.text != certa:
			erradas.append("%s: %s" % [id, vila.dica.text])
		await foto("coisa-" + id, no)
	conferir("de perto, a dica é a da coisa %s" % [erradas], erradas.is_empty())


func testar_jornal() -> void:
	partida.data = Calendario.ler("1878-08-20")
	epoca.ler_jornais()
	await quadros(3)
	conferir("o painel abriu", vila.painel.visible)
	conferir("a mais nova está em cima, marcada", opcoes()[0].text == "● Páginas tristes")
	await foto("jornal-lista")
	conferir("dá para abrir a folha", await apertar("● Páginas tristes"))
	await foto("jornal-folha")
	await apertar("Voltar")
	conferir("depois de lida, perde a marca", opcoes()[0].text == "Páginas tristes")
	conferir("as antigas ficam na outra página", await apertar("Folhas mais antigas"))
	conferir("e a mais velha de todas está lá", opcoes().any(func(b: Button) -> bool: return "Os liberais voltam" in b.text))
	await apertar("Folhas mais novas")
	conferir("há anúncios", await apertar("Anúncios"))
	await foto("jornal-anuncios")
	await apertar("Voltar")
	await apertar("Fechar")
	conferir("fechar fecha", not vila.painel.visible)


func testar_almanaque() -> void:
	var fama: int = partida.fama
	for id: String in Regras.ACHADOS:
		epoca.ver(id)
		await quadros(2)
		if id == "moedas":
			await foto("coisa-aberta")
		vila.fechar_painel()
		await quadros(2)
	conferir("as doze estão no almanaque", Regras.achados(partida.marcas).size() == Regras.ACHADOS.size())
	conferir("quem acha todas ganha fama, uma vez", partida.fama == mini(fama + Regras.FAMA_DO_ALMANAQUE, 100))
	fama = partida.fama
	epoca.ver("moedas")
	await quadros(2)
	conferir("rever não dá fama de novo", partida.fama == fama)
	epoca.almanaque()
	await quadros(2)
	await foto("almanaque")
	conferir("dá para reler cada uma", await apertar("Dom Pedro II"))
	vila.fechar_painel()
	partida.data = Calendario.ler("1883-05-01")
	conferir("em 1883, a carta do padre já é antiga", "Morreu em Santa Fé" in epoca.texto_de("ibiapina"))
	partida.data = Calendario.ler("1878-08-20")
	conferir("em 1878, não", "Agora está doente" in epoca.texto_de("ibiapina"))


func testar_telegrafo() -> void:
	epoca.ver("telegrafo")
	await quadros(3)
	conferir("em 1878 não há como mandar notícia", not opcoes().any(func(b: Button) -> bool: return b.text.begins_with("Mandar")))
	await foto("telegrafo")
	await apertar("Aprender a telegrafar")
	await foto("telegrafo-tabela")
	await apertar("Virar o papel")
	var errado: String = epoca.desenhar(Regras.toques("B", 0).filter(func(t: String) -> bool: return t != Regras.MORSE.B)[0])
	await apertar(errado)
	conferir("quem erra repete a mesma letra", await apertar(epoca.desenhar(Regras.MORSE.B)))
	await foto("telegrafo-letra")
	var deu := true
	for letra in "RASIL":
		deu = await apertar(epoca.desenhar(Regras.MORSE[letra])) and deu
	conferir("BRASIL vai até o fim", deu and "telegrafista" in partida.marcas)
	vila.fechar_painel()

	partida.data = Calendario.ler("1882-05-01")
	partida.dinheiro = 10
	var fama: int = partida.fama
	epoca.ver("telegrafo")
	await quadros(3)
	conferir("com o fio na capital, dá para mandar", await apertar("Mandar notícias"))
	conferir("custa dois mil-réis", partida.dinheiro == 10 - Regras.PRECO_DO_TELEGRAMA and partida.fama == mini(fama + Regras.FAMA_DO_TELEGRAMA, 100))
	vila.fechar_painel()
	epoca.ver("telegrafo")
	await quadros(3)
	conferir("e só uma vez por dia", opcoes().any(func(b: Button) -> bool: return b.text.begins_with("Mandar") and b.disabled))
	vila.fechar_painel()
