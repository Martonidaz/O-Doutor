extends SceneTree
# Conversa de verdade: responde pelo teclado, cala, encerra no meio, mente, intimida e pede a quem é amigo.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar_prosa.gd
# Com "-- pasta" no fim, e sem --headless, guarda imagens nessa pasta.

const Som = preload("res://som/som.gd")

var falhas := 0
var partida: Node
var vila: Node3D
var pasta := ""


func _init() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		pasta = OS.get_cmdline_user_args()[0]
		RenderingServer.render_loop_enabled = false  # só desenha na hora da foto
	jogar()


func conferir(nome: String, passou: bool) -> void:
	print("ok     " if passou else "FALHOU ", nome)
	if not passou:
		falhas += 1


func quadros(n: int) -> void:
	for i in n:
		await process_frame


func esperar(condicao: Callable, limite := 1200) -> bool:
	for i in limite:
		if condicao.call():
			return true
		await process_frame
	return false


func livre() -> bool:
	return vila.jogador.ativo and not vila.conversando and not vila.painel.visible


func foto(nome: String) -> void:
	if pasta == "":
		return
	await quadros(40)
	RenderingServer.render_loop_enabled = true
	await quadros(3)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
	RenderingServer.render_loop_enabled = false


func acao(nome: String) -> void:
	for apertada: bool in [true, false]:
		var evento := InputEventAction.new()
		evento.action = nome
		evento.pressed = apertada
		Input.parse_input_event(evento)
		await quadros(2)


func tecla(codigo: Key) -> void:
	for apertada: bool in [true, false]:
		var evento := InputEventKey.new()
		evento.physical_keycode = codigo
		evento.keycode = codigo
		evento.pressed = apertada
		Input.parse_input_event(evento)
		await quadros(2)


func abrir(dia := 2) -> void:
	partida.comecar()
	partida.historia_ligada = false
	partida.casos_ligados = false
	partida.vida_ligada = false
	partida.valentoes_ligados = false
	partida.acasos_ligados = false
	partida.visitas_ligadas = false
	partida.dia = dia
	partida.dado.seed = 5
	for id: String in ["saci", "caipora", "fulozinha", "mula", "lobisomem", "fogo", "mae_dagua", "botija"]:
		partida.marcas.append("ouviu_" + id)  # os causos têm a vez deles, e aqui não
	change_scene_to_file("res://vila/vila.tscn")
	await scene_changed
	vila = current_scene
	for alguem in vila.get_node("Gente").get_children():
		alguem.queue_free()
	await quadros(20)


func ir_ate(quem: String) -> void:
	var pessoa: Node3D = vila.get_node("Moradores/" + quem)
	vila.jogador.global_position = pessoa.global_position + Vector3(1.6, 0.05, 0)
	await quadros(4)


func botoes() -> Array:
	return vila.painel.get_node("%Opcoes").get_children()


func botao(trecho: String) -> Button:
	for achado: Button in botoes():
		if trecho in achado.text:
			return achado
	return null


func apertar(trecho: String) -> void:
	var achado := botao(trecho)
	conferir("há um botão com \"%s\"" % trecho, achado != null and not achado.disabled)
	if achado:
		achado.pressed.emit()
		await quadros(2)


func texto() -> String:
	return vila.painel.get_node("%Texto").text


func jogar() -> void:
	await process_frame
	partida = root.get_node("Partida")
	partida.arquivo = "user://teste_prosa/partida.save"
	root.get_node("Preferencias").valores.conversas = "viva"
	await abrir()
	toda_frase_tem_gravacao()
	await responder_pelo_teclado()
	await calar_e_encerrar()
	await mentir_e_ser_descoberto()
	await amigo_e_inimigo()
	await missao_de_amigo()
	await prosa_andando()
	await quem_gosta_vem()
	await quem_odeia_tambem()
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func toda_frase_tem_gravacao() -> void:
	var mudas: Array = []
	for id: String in vila.moradas.fichas.keys() + ["Inacia"]:
		var dela: Dictionary = vila.prosa.frases(id)
		var ditas: Array = [dela.ignorar, dela.deixado] + vila.prosa.textos.perdao.values()
		for jeito: String in ["convencer", "mentir", "intimidar"]:
			ditas += dela[jeito].values()
		for pedido: Dictionary in dela.pedidos.values():
			ditas.append(pedido.fim)
		mudas += ditas.filter(func(dita: String) -> bool: return not ResourceLoader.exists(Som.arquivo_da_fala(vila.prosa.voz(id), dita)))
	for id: String in vila.conversas:
		for conversa: Dictionary in vila.conversas[id]:
			for resposta: Dictionary in conversa.respostas:
				for fim: String in [resposta.fim, resposta.get("falha", resposta).fim]:
					if not ResourceLoader.exists(Som.arquivo_da_fala(vila.prosa.voz(id), fim)):
						mudas.append(fim)
	conferir("toda resposta tem voz (faltam %d) %s" % [mudas.size(), mudas.slice(0, 3)], mudas.is_empty())


func responder_pelo_teclado() -> void:
	await ir_ate("Juca")
	await acao("falar")
	conferir("o painel abre na hora, sem esperar a câmera", vila.painel.visible and "cinco mil-réis" in texto())
	conferir("a barra da paciência aparece", vila.painel.get_node("%Paciencia").visible)
	conferir("há quatro jeitos de responder, calar, brigar e sair (%d)" % botoes().size(), botoes().size() == 7 and botao("mentir: ") != null)
	await foto("conversa")
	await tecla(KEY_1)
	conferir("a tecla 1 dá as moedas", partida.dinheiro == 5 and "Deus lhe pague" in texto())
	conferir("e puxa outra rodada, sem o botão de calar", botao("Encerrar a conversa") != null and botao("Ficar calado") == null)
	while botao("Encerrar a conversa"):
		botoes()[0].pressed.emit()  # até o fim do ramo
		await quadros(2)
	conferir("a conversa continua com o que mais dá para fazer", botao("Pedir que fale bem") != null and botao("só para amigo") != null and botao("só para amigo").disabled)
	await foto("continua")
	await acao("ui_cancel")
	conferir("Esc encerra, e não abre o menu", livre() and not vila.get_node("Interface/Menu").visible)
	await quadros(150)
	conferir("a câmera volta para o jogador", root.get_camera_3d().name == "Camera")


func calar_e_encerrar() -> void:
	await abrir()
	await ir_ate("Zefa")
	await acao("falar")
	await acao("ui_cancel")
	conferir("encerrar no meio devolve o controle na hora", livre())
	conferir("a última frase vem atrás", "pressa" in vila.legenda.text)
	await foto("encerrou")
	conferir("e o assunto espera por você", vila.tem_conversa("Zefa") and partida.afinidade("Zefa") == 0)
	conferir("a legenda some", await esperar(func() -> bool: return vila.legenda.text == ""))
	await ir_ate("Zefa")
	await acao("falar")
	conferir("dá para voltar ao mesmo assunto", vila.painel.visible and "parto" in texto())
	conferir("quem espera demais desiste", await esperar(livre, 4000))
	conferir("e o silêncio pesa", partida.afinidade("Zefa") == -4 and not vila.tem_conversa("Zefa") and "Calado" in vila.legenda.text)
	root.get_node("Preferencias").valores.conversas = "calma"
	await ir_ate("Elias")
	await acao("falar")
	await quadros(3000)
	conferir("sem pressa, a pessoa espera o tempo todo", vila.painel.visible and not vila.painel.get_node("%Paciencia").visible)
	await acao("ui_cancel")
	root.get_node("Preferencias").valores.conversas = "viva"


func mentir_e_ser_descoberto() -> void:
	await abrir()
	partida.conversas = {"Juca": 1}
	partida.fama = 100
	partida.intimidade = {"Juca": 74}
	partida.pontos.oratoria = 100
	await ir_ate("Juca")
	await acao("falar")
	await apertar("Inventar uma faculdade")
	conferir("a mentira cola e fica guardada", partida.mentiras.size() == 1 and "sabia" in texto())
	conferir("a vila avisa que ele virou compadre", "prato" in vila.noticias.text)
	partida.avisos.append("mentira:Juca")
	conferir("e o aviso da manhã diz quem descobriu", "Seu Juca" in vila.aviso("mentira:Juca") and "Alguém" in vila.aviso("mentira:xyz"))
	await acao("ui_cancel")


func amigo_e_inimigo() -> void:
	await abrir()
	partida.intimidade = {"Zefa": 50, "Honorio": -50, "Inacia": 50}
	partida.feito_hoje.append("Zefa")
	await ir_ate("Zefa")
	await acao("falar")
	conferir("sem assunto, uma amiga ainda ajuda", vila.painel.visible and botao("Pedir umas ervas") != null and not botao("Pedir umas ervas").disabled)
	conferir("e mostra o próximo degrau", botao("só para quem é de casa") != null)
	await foto("amiga")
	await apertar("Pedir umas ervas")
	conferir("as ervas vão para a mala", partida.mala.ervas == 3)
	conferir("de novo, só daqui a cinco dias", "daqui a 5 dias" in botao("Pedir umas ervas").text and botao("Pedir umas ervas").disabled)
	await apertar("de cara fechada")
	conferir("uma tentativa por dia", not vila.painel.visible or botao("de cara fechada") == null)
	if vila.painel.visible:
		await acao("ui_cancel")
	partida.feito_hoje.append("Inacia")
	vila.prosa.solta("Inacia", "Amanhã eu lhe faço outra pergunta.")
	await quadros(3)
	conferir("com Inácia também dá", "Inácia tem amizade por você" in texto())
	await acao("ui_cancel")
	await ir_ate("Honorio")
	await acao("falar")
	conferir("quem não quer ver você não conversa", vila.painel.visible and botao("Pedir desculpas") != null and botao("Assinar") == null)
	await foto("inimigo")
	await apertar("Pedir desculpas")
	conferir("a desculpa acaba a conversa", livre() and vila.legenda.text != "")
	conferir("o menu diz quem gosta de você", "Amigos: " in vila.prosa.quem_gosta() and "Coronel" in vila.prosa.quem_gosta())
	await acao("menu")
	await foto("menu")
	await acao("menu")


func missao_de_amigo() -> void:
	await abrir()
	conferir("um estranho não conta o que o preocupa", vila.moradas.favor_daqui("Elias").is_empty())
	partida.intimidade = {"Elias": 50}
	partida.feito_hoje.append("Elias")
	await ir_ate("Elias")
	await acao("falar")
	await apertar("preocupando")
	conferir("o padre pede em segredo", "Nazinha" in texto())
	await apertar("Guardar o segredo")
	conferir("a missão começa na rua mesmo", partida.favor == "duvida_do_padre")
	await acao("ui_cancel")
	conferir("e Esc fecha", livre())


func prosa_andando() -> void:
	await abrir()
	partida.feito_hoje.append_array(["Juca", "jeito:Juca"])
	partida.intimidade = {}
	await ir_ate("Juca")
	await acao("falar")
	conferir("uma frase solta não prende o médico", livre() and vila.legenda.text != "" and vila.proseando != null)
	var de: Vector3 = vila.jogador.global_position
	Input.action_press("tras")
	Input.action_press("correr")
	await quadros(60)
	conferir("dá para andar enquanto ele fala (%.1f m)" % de.distance_to(vila.jogador.global_position), de.distance_to(vila.jogador.global_position) > 2.0)
	vila.jogador.global_position += Vector3(0, 0, 9)
	await quadros(3)
	Input.action_release("tras")
	Input.action_release("correr")
	# Ele foi parar perto da roda de capoeira: no lugar da fala de Juca pode estar um verso.
	conferir("quem se afasta encerra a conversa", (vila.legenda.text == "" or vila.legenda.text.begins_with("♪")) and vila.proseando == null and not vila.get_node("Moradores/Juca").atento)


func quem_gosta_vem() -> void:
	await abrir()
	partida.fama = 50
	partida.intimidade = {"Rita": 60}
	partida.fome = 60
	partida.sede = 60
	partida.honra = 0
	vila.jogador.global_position = Vector3(0, 0.05, 2)
	conferir("quem gosta quer vir", vila.sentimentos.escolher() == "Rita")
	vila.sentimentos.espera = 0.1
	conferir("e sai de casa atrás do doutor", await esperar(func() -> bool: return is_instance_valid(vila.sentimentos.vindo)))
	var rita: CharacterBody3D = vila.sentimentos.vindo
	conferir("ninguém precisa apertar nada", await esperar(func() -> bool: return "veio:Rita" in partida.feito_hoje, 3000))
	conferir("ela fala, e o doutor continua livre", livre() and vila.legenda.text != "" and "Dona Rita" in vila.noticias.text)
	conferir("com voz", ResourceLoader.exists(Som.arquivo_da_fala("Dona Rita", vila.legenda.text)))
	await foto("gosta")
	conferir("depois vira gente da rua", await esperar(func() -> bool: return rita.papel == "passante", 1500) and vila.sentimentos.vindo == null)
	conferir("e não vem duas vezes no dia", vila.sentimentos.escolher() == "")


func quem_odeia_tambem() -> void:
	await abrir()
	partida.intimidade = {"Neves": -60, "Zefa": 30}
	partida.honra = 0
	vila.jogador.global_position = Vector3(0, 0.05, 2)
	var alguem: CharacterBody3D = vila.sentimentos.mandar("Neves")
	alguem.global_position = Vector3(0, 0.05, -4)
	var antes: Array = [partida.vida, partida.suspeita, partida.fama]
	conferir("quem odeia vem dizer", await esperar(func() -> bool: return "veio:Neves" in partida.feito_hoje, 3000))
	conferir("e faz mal %s %s" % [antes, [partida.vida, partida.suspeita, partida.fama]], partida.vida < antes[0] or partida.suspeita > antes[1] or partida.fama < antes[2])
	await foto("odeia")
	await esperar(func() -> bool: return vila.legenda.text == "", 1500)
	await ir_ate("Zefa")
	vila.sentimentos.espera = 0.05
	conferir("quem já está na rua fala quando você passa", await esperar(func() -> bool: return "veio:Zefa" in partida.feito_hoje, 600))
	await esperar(func() -> bool: return vila.legenda.text == "", 1500)
	var chico: CharacterBody3D = vila.sentimentos.mandar("Chico")
	await quadros(5)
	chico.apanhar(Vector3.ZERO)
	conferir("bater em quem vinha falar custa a amizade", partida.afinidade("Chico") == -30 and vila.sentimentos.vindo == null)
	partida.intimidade = {"Firmino": -90}
	partida.dormir()
	conferir("o aviso diz quem jurou", "Mestre Firmino" in vila.aviso("jurou:Firmino"))
	change_scene_to_file("res://vila/vila.tscn")
	await scene_changed
	vila = current_scene
	await quadros(20)
	var capangas: Array = vila.perigo.do_papel("capanga")
	conferir("e o capanga dele aparece", capangas.size() == 1 and "Firmino" in vila.perigo.briga.nome_de(capangas[0]))
