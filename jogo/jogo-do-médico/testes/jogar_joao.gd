extends SceneTree
# Vive a amizade com Seu João pelos botões: ouve, desmascara, conserta, encontra em outra cidade e joga os três finais.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar_joao.gd
# Com janela e "-- pasta", guarda fotos.

var falhas := 0
var partida: Node
var vila: Node3D
var joao: Node3D
var pasta := ""
var so_o_fim := false  # com "-- pasta fim", fotografa só os finais, que demoram


func _init() -> void:
	jogar()


func conferir(nome: String, passou: bool) -> void:
	print("ok     " if passou else "FALHOU ", nome)
	if not passou:
		falhas += 1


func quadros(n: int) -> void:
	for i in n:
		await process_frame


func esperar(condicao: Callable) -> bool:
	for i in 1800:
		if condicao.call():
			return true
		await process_frame
	return false


func foto(nome: String) -> void:
	if pasta:
		await quadros(3)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(pasta + "/" + nome + ".png")


func texto() -> String:
	return vila.painel.get_node("%Texto").text


func apertar(comeco: String) -> void:
	var certos: Array = vila.painel.get_node("%Opcoes").get_children().filter(func(no: Button) -> bool: return no.text.begins_with(comeco) and not no.disabled)
	conferir("há o botão %s" % comeco, certos.size() == 1)
	if certos:
		certos[0].pressed.emit()
		await quadros(2)


func livre() -> bool:
	return not vila.conversando and vila.jogador.ativo


# Abre a vila num dia, com estas marcas.
func abrir(dia: int, marcas: Array[String], afinidade := 0, cansado := false) -> void:
	partida.comecar()
	partida.dia = dia
	partida.marcas.assign(marcas)
	partida.intimidade.Joao = afinidade
	if cansado:
		partida.atendidos_hoje = partida.vagas
	await recomecar()


func recomecar() -> void:
	change_scene_to_file("res://vila/vila.tscn")
	await scene_changed
	vila = current_scene
	joao = vila.get_node("Moradores/Joao")
	await quadros(20)


func chegar_perto() -> void:
	vila.jogador.global_position = joao.global_position * Vector3(1, 0, 1) + Vector3(-signf(joao.position.x) * 1.4, 0.05, 0)
	await quadros(3)


func falar() -> void:
	await chegar_perto()
	var alvo: Dictionary = vila.alvo_perto()
	conferir("E fala com Seu João (%s, a %.1f m)" % [alvo.get("dica", "nada"), vila.distancia(joao)], alvo.get("no") == joao)
	if alvo.get("no") == joao:
		alvo.acao.call()
	await quadros(30 if pasta == "" else 90)


# Nada pode ocupar o lugar dele, em cidade nenhuma.
func lugares_livres() -> void:
	var forma := CapsuleShape3D.new()
	forma.radius = 0.45
	forma.height = 1.6
	for i in vila.joao.LUGARES.size():
		var pergunta := PhysicsShapeQueryParameters3D.new()
		pergunta.shape = forma
		pergunta.transform.origin = vila.joao.lugar(i) + Vector3(0, 0.95, 0)
		pergunta.collision_mask = 7
		pergunta.exclude = [joao.corpo.get_rid(), vila.jogador.get_rid()]
		var batidas: Array = vila.get_world_3d().direct_space_state.intersect_shape(pergunta).map(func(b: Dictionary) -> String: return str(b.collider.get_path()))
		conferir("o lugar dele na cidade %d está livre %s" % [i, batidas], batidas.is_empty())


func jogar() -> void:
	var pedidos := OS.get_cmdline_user_args()
	if pedidos:
		pasta = pedidos[0]
		so_o_fim = pedidos.size() > 1
	await process_frame
	partida = root.get_node("Partida")
	partida.arquivo = "user://teste_joao/partida.save"
	partida.valentoes_ligados = false
	partida.visitas_ligadas = false
	partida.casos_ligados = false
	partida.vida_ligada = false
	partida.acasos_ligados = false
	partida.historia_ligada = false

	if so_o_fim:
		await os_finais()
		return

	# Ouvir e aumentar.
	await abrir(1, [])
	lugares_livres()
	conferir("ele chama pela história de hoje", "nadar no seco" in joao.frase)
	conferir("e está sentado", joao.position.y < -0.3 and vila.joao.tamborete.visible)
	await chegar_perto()
	await quadros(60)
	await foto("1-na-rua")
	await falar()
	conferir("começa pela canoa", "Eu fui canoeiro" in texto())
	await foto("2-conversa")
	await apertar("\"E depois?\"")
	await apertar("\"E o senhor, escapou")
	await foto("3-vidrinho")
	await apertar("\"Eu conheço esse rio.")
	conferir("aumentar vale 6 + 6", partida.afinidade("Joao") == 12 and partida.contos.aumentou == 1)
	conferir("e ele responde à altura", "Valdir" in texto())
	await apertar("Ir embora")
	await esperar(livre)

	# Desmascarar e consertar.
	partida.dormir()
	await recomecar()
	await falar()
	conferir("no outro dia há outra", "galo da vila" in texto())
	await apertar("\"E depois?\"")
	await apertar("\"É a Terra que gira")
	conferir("desmascarar cala Seu João", partida.contos.volta == partida.dia + 3)
	await apertar("Ir embora")
	await esperar(livre)
	partida.dormir()
	await recomecar()
	conferir("magoado, ele não tem gancho", "Não tenho mais nada a declarar" in joao.frase and not vila.tem_conversa("Joao"))
	await falar()
	conferir("e só diz a verdade", texto().get_slice("\n", 0) in vila.joao.textos.magoado)
	await foto("4-magoado")
	await apertar("\"E depois, Seu João?\"")
	conferir("a pergunta amolece", "Amanhã" in texto())
	await foto("5-consertou")
	await apertar("Ir embora")
	await esperar(livre)
	partida.dormir()
	await recomecar()
	conferir("e a história volta no outro dia", joao.frase != "" and partida.proxima_conversa("Joao", vila.conversas.Joao).is_empty() == not partida.marcas.has("cena_defunto"))

	# Ele chega antes em toda cidade.
	partida.contos.volta = 0
	partida.intimidade.Joao = 20
	partida.cidades_abertas = 5
	for i in range(1, 5):
		vila.mudar_de_cidade(i)
		conferir("na cidade %d ele já está lá" % i, joao.global_position.distance_to(vila.joao.lugar(i)) < 1.0 and joao.novidade == vila.joao.textos.chegou[str(i)])
	if pasta:
		for i in range(1, 5):
			vila.mudar_de_cidade(i)
			await chegar_perto()
			await quadros(60)
			await foto("6-cidade-%d" % i)

	# A verdade.
	var tudo := cenas()
	await abrir(22, tudo.slice(0, tudo.find("cena_sao_joao") + 1), 60)
	partida.conversas.Joao = 10
	vila.joao.arrumar()
	await falar()
	conferir("ao amigo ele fala do vidrinho", "Ninguém pergunta para quem era" in texto())
	await apertar("\"Para quem era?\"")
	await foto("7-rosa")
	await apertar("Não dizer nada")
	conferir("e você fica sabendo de Rosa", "joao_rosa" in partida.marcas)
	await foto("8-tres-leguas")
	await apertar("Sentar no chão")
	await apertar("Ir embora")
	await esperar(livre)

	await os_finais()


func cenas() -> Array[String]:
	var tudo: Array[String] = []
	tudo.assign(JSON.parse_string(FileAccess.get_file_as_string("res://textos/historia.json")).cenas.map(func(cena: Dictionary) -> String: return "cena_" + cena.id))
	return tudo


func os_finais() -> void:
	var tudo := cenas()
	partida.historia_ligada = true
	var ate_a_capela: Array[String] = tudo.slice(0, tudo.find("cena_capela") + 1)
	await o_fim(ate_a_capela, "Ficar calado", 0, ["joao_calou", "joao_morreu"], "9-calado")
	conferir("depois ele não está na praça", not joao.visible and vila.joao.chapeu.visible)
	conferir("nem em casa", not vila.moradas.em_casa("Joao"))
	vila.jogador.global_position = vila.joao.tamborete.global_position + Vector3(-1.0, 0.05, 0)
	await quadros(3)
	var alvo: Dictionary = vila.alvo_perto()
	conferir("sobra o tamborete, com o chapéu", alvo.get("no") == vila.joao.tamborete)
	alvo.acao.call()
	await quadros(3)
	conferir("quem senta nele lembra", "Você se senta no tamborete" in vila.noticias.text)
	await foto("12-tamborete")
	partida.dormir()
	await recomecar()
	conferir("e no outro dia ele continua morto", not joao.visible and vila.joao.chapeu.visible)
	await o_fim(ate_a_capela, "\"Mentira dele.", 1, ["joao_onze", "joao_vive"], "10-onze")
	conferir("vivo, ele volta ao tamborete", joao.visible and not vila.joao.chapeu.visible)
	await o_fim(ate_a_capela, "\"Mentira dele.", -1, ["joao_correu", "joao_morreu"], "10b-correu")
	await o_fim(ate_a_capela + (["joao_aprendiz"] as Array[String]), "Contar ao homem", 0, ["joao_catorze", "joao_vive"], "11-camelos")
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


# "sorte": 1 convence sempre, -1 nunca.
func o_fim(marcas: Array[String], escolha: String, sorte: int, esperadas: Array, nome: String) -> void:
	await abrir(24, marcas + (["joao_rosa"] as Array[String]), 80, true)
	partida.ultima_cena = 24
	if "joao_aprendiz" in marcas:
		partida.contos.aumentou = 3
	var cena: Node3D = vila.cena
	conferir("%s: Seu João chama" % nome, cena.quem_chama == "Joao" and joao.is_visible_in_tree())
	cena.conversar()
	for i in 40000:
		await process_frame
		if not cena.tocando and i > 60:
			break
		if not vila.painel.visible or i % 8 != 0:
			continue
		var botoes: Array[Node] = vila.painel.get_node("%Opcoes").get_children()
		if botoes.size() == 1:
			if pasta and (i / 8) % 2 == 0:
				await quadros(50)
				await foto("%s-%05d" % [nome, i])
			botoes[0].pressed.emit()
		elif botoes.size() > 1:
			await foto(nome + "-escolha")
			if sorte:
				partida.dado.seed = semente_que(sorte > 0)
			await apertar(escolha)
	conferir("%s: %s" % [nome, esperadas], esperadas.all(func(marca: String) -> bool: return marca in partida.marcas))
	await esperar(livre)
	conferir("%s: a tela volta a clarear" % nome, await esperar(func() -> bool: return vila.cortina.modulate.a == 0.0))


# Procura uma semente em que a primeira tentativa dá certo, ou não.
func semente_que(certo: bool) -> int:
	var dado := RandomNumberGenerator.new()
	for i in 1000:
		dado.seed = i
		if (dado.randf() * 100 < partida.chance_na_cena(true)) == certo:
			return i
	return 0
