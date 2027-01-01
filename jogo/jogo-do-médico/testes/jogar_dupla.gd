extends SceneTree
# Os dois protagonistas: a escolha antes da história, os nomes, o feminino e a troca no meio do jogo.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar_dupla.gd
# Com FOTOS=/pasta e uma janela, guarda uma imagem de cada parte.

const Dupla = preload("res://regras/dupla.gd")
const GuardaRoupa = preload("res://regras/guarda_roupa.gd")
const Tratamento = preload("res://regras/tratamento.gd")
const LIMITE := 900

var falhas := 0
var partida: Node
var preferencias: Node
var som: Node
var vila: Node3D
var jogador: CharacterBody3D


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
	await process_frame
	await process_frame


func jogar() -> void:
	await process_frame
	# Só se desenha na hora da foto. Isto precisa de --fixed-fps e não serve se o jogo usar partículas na placa de vídeo.
	RenderingServer.render_loop_enabled = false
	partida = root.get_node("Partida")
	preferencias = root.get_node("Preferencias")
	som = root.get_node("Som")
	partida.arquivo = "user://teste_dupla/partida.save"
	for lugar in [1, 2, 3]:
		partida.apagar(lugar)
	partida.acorda_em_casa = false
	partida.acasos_ligados = false
	partida.valentoes_ligados = false
	partida.visitas_ligadas = false
	partida.historia_ligada = false
	testar_regras()
	testar_textos()
	testar_vozes()
	await testar_escolha()
	await testar_vila()
	await testar_noite()
	partida.apagar(1)
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


# --- As contas ---------------------------------------------------------------

func testar_regras() -> void:
	partida.comecar()
	conferir("sem escolher nada, joga-se com Bento", not partida.e_ela() and partida.meu_nome() == "Bento")
	conferir("e Teresa espera", Dupla.nome_do_outro(partida.dupla) == "Teresa")
	conferir("o nome é aparado", Dupla.limpar_nome("  Maria\n das {nome} Dores|do Socorro ", 1) == "Maria das nome D")
	conferir("nome vazio volta ao de sempre", Dupla.limpar_nome(" \t", 0) == "Bento" and Dupla.limpar_nome("", 1) == "Teresa")
	partida.dinheiro = 50
	partida.fome = 80
	partida.doente = "maleita"
	partida.cama = 3
	partida.itens = ["cacete"] as Array[String]
	partida.arma = "cacete"
	partida.trocar_de_protagonista()
	conferir("a troca muda quem joga", partida.e_ela() and partida.meu_nome() == "Teresa")
	conferir("o dinheiro é dos dois", partida.dinheiro == 50)
	conferir("a fome, a doença e a arma são de cada um", partida.fome == 20 and partida.doente == "" and partida.arma == "")
	conferir("ela não tem barba para fazer", not partida.asseio.has("barba") and not "barba" in GuardaRoupa.lugares(partida))
	conferir("o vestido só está no baú dela", "vestido" in GuardaRoupa.no_bau("roupa", partida))
	partida.aparencia.roupa = "vestido"
	partida.itens = [] as Array[String]
	partida.trocar_de_protagonista()
	conferir("ele volta como estava", partida.fome == 80 and partida.doente == "maleita" and partida.aparencia.roupa == "anselmo")
	conferir("sem a arma, que os dois perderam", partida.arma == "")
	conferir("e o vestido não está no dele", not "vestido" in GuardaRoupa.no_bau("roupa", partida))
	partida.trocar_de_protagonista()
	Dupla.descansar(partida.dupla)
	conferir("quem ficou em casa come e melhora", partida.dupla.outro.fome == 20 and partida.dupla.outro.cama == 2)
	partida.guardar()
	partida.comecar()
	conferir("a partida guardada lembra quem joga", partida.carregar() and partida.e_ela() and partida.aparencia.roupa == "vestido" and not partida.asseio.has("barba"))
	conferir("e o corpo do outro", partida.dupla.outro.doente == "maleita" and partida.dupla.outro.aparencia.roupa == "anselmo")
	conferir("a lista de partidas mostra o nome", partida.resumo(1).nome == "Teresa")
	conferir("partida antiga, sem os dois, abre com Bento", Dupla.conferir({}).agora == Dupla.ELE and Dupla.conferir({}).nomes == ["Bento", "Teresa"])
	conferir("partida estragada não derruba o jogo", Dupla.conferir({"agora": "x", "nomes": [3], "outro": 7}).agora == Dupla.ELE)


func testar_textos() -> void:
	partida.comecar()
	conferir("com Bento, em português, o texto é o de sempre", (preferencias.traducao == null or preferencias.traducao.comandos != null) and root.tr("Eu me chamo Bento.") == "Eu me chamo Bento.")
	partida.comecar(Dupla.ELA, ["Bento", "Teresa"])
	conferir("o nome dela entra no lugar do dele", root.tr("Bento") == "Teresa")
	conferir("o irmão continua Bento", root.tr("E   Falar com {nome}".format({"nome": Dupla.nome_do_outro(partida.dupla)})).ends_with("Falar com Bento"))  # no celular, o "E" sai
	conferir("\"Vestido, você volta a ser o doutor.\"", root.tr("Vestido, você volta a ser o doutor.") == "Vestida, você volta a ser a doutora.")
	conferir("frase com lacuna também", root.tr("Para a vila, você é um doutor respeitado.") == "Para a vila, você é uma doutora respeitada.")
	conferir("o doutor Anselmo continua doutor", "doutor Anselmo" in root.tr("Eu me chamo Bento. Carregava a mala do doutor Anselmo Vidal, médico da capital."))
	preferencias.falar_em("en")
	conferir("em inglês, o nome é o dela", root.tr("Bento") == "Teresa" and root.tr("Voltar") == "Back")
	preferencias.falar_em("pt")
	partida.comecar(Dupla.ELE, ["Zé do Brejo", "Teresa"])
	conferir("um nome inventado também entra", root.tr("Eu me chamo Bento.") == "Eu me chamo Zé do Brejo.")
	conferir("sem mudar o resto", root.tr("Vestido, você volta a ser o doutor.") == "Vestido, você volta a ser o doutor.")


func testar_vozes() -> void:
	var dita := "Eu não disse que era médico. Só não disse que não era."
	var primeira := "Eu me chamo Bento. Carregava a mala do doutor Anselmo Vidal, médico da capital."
	partida.comecar()
	conferir("com ele, a gravação é a de sempre", som.gravacao_de("Bento", dita) == som.arquivo_da_fala("Bento", dita))
	partida.comecar(Dupla.ELA, ["Bento", "Teresa"])
	conferir("ela conta a história com a voz dela, no feminino", som.gravacao_de("Teresa", dita) == som.arquivo_da_fala("Teresa", dita.replace("médico", "médica")))
	conferir("e diz o próprio nome", som.gravacao_de("Teresa", primeira) == som.arquivo_da_fala("Teresa", primeira.replace("Bento", "Teresa")))
	partida.comecar(Dupla.ELA, ["Bento", "Dandara"])
	conferir("nome inventado ninguém gravou: a fala vai sem ele", som.gravacao_de("Teresa", primeira) == som.arquivo_da_fala("Teresa", "Eu carregava a mala do doutor Anselmo Vidal, médico da capital."))
	partida.comecar(Dupla.ELE, ["Zé", "Teresa"])
	conferir("com ele também", som.gravacao_de("Narrador", primeira) == som.arquivo_da_fala("Narrador", "Eu carregava a mala do doutor Anselmo Vidal, médico da capital."))
	var mudas := []
	for par: Array in [["Irmã", "prosa_dela"], ["Irmão", "prosa_dele"]]:
		for frase: String in JSON.parse_string(FileAccess.get_file_as_string("res://textos/dupla.json"))[par[1]]:
			if not ResourceLoader.exists(som.arquivo_da_fala(par[0], frase)):
				mudas.append(frase)
	conferir("a conversa dos irmãos está gravada", mudas.is_empty())
	partida.comecar()


# --- A tela da escolha -------------------------------------------------------

func testar_escolha() -> void:
	partida.apagar(1)
	change_scene_to_file("res://menu/inicio.tscn")
	await scene_changed
	await quadros(3)
	var inicio := current_scene
	inicio.novo_jogo()
	var quem: Control = inicio.get_node("%Quem")
	await quadros(30)
	conferir("Novo jogo pergunta quem chega à vila", quem.visible and not inicio.get_node("%Coluna").visible)
	conferir("a tela cabe", quem.get_global_rect().size.y <= root.get_visible_rect().size.y and quem.get_global_rect().size.x <= 700)
	conferir("começa em Bento", quem.quem == Dupla.ELE and "Bento" in quem.comecar.text)
	await foto("escolha_ele")
	quem.fechar()
	conferir("Voltar devolve o menu", inicio.get_node("%Coluna").visible and not quem.visible)
	inicio.novo_jogo()
	quem.botoes[1].pressed.emit()
	conferir("tocar em Mulher troca", quem.quem == Dupla.ELA and "Teresa" in quem.comecar.text)
	quem.campos[1].text = "Dandara"
	quem.campos[1].text_changed.emit("Dandara")
	conferir("o nome escrito aparece no botão", quem.comecar.text == "Começar com Dandara")
	await quadros(30)
	await foto("escolha_ela")
	quem.comecar.pressed.emit()
	await scene_changed
	conferir("a história começa com ela", current_scene.name == "Abertura" and partida.e_ela() and partida.meu_nome() == "Dandara")
	await quadros(60)
	current_scene.avancou.emit()
	await quadros(4)
	conferir("que diz o nome que o jogador escolheu", "Dandara" in root.tr(current_scene.get_node("%Fala").text))
	await foto("abertura_ela")
	current_scene.terminar()
	await esperar(func() -> bool: return current_scene != null and current_scene.name == "Vila")


# --- Na vila -----------------------------------------------------------------

func entrar_na_vila() -> void:
	change_scene_to_file("res://vila/vila.tscn")
	await scene_changed
	await acomodar()


func acomodar() -> void:
	vila = current_scene
	jogador = vila.get_node("Jogador")
	await quadros(10)


func testar_vila() -> void:
	await acomodar()
	var dupla: Node3D = vila.dupla
	conferir("ela está de paletó e mais baixa que ele", jogador.boneco.scale.x < 0.99 and jogador.boneco.get_node("%Tronco").scale.x < 0.95)
	conferir("ele espera na rua, com a camisa dele", dupla.outro.is_visible_in_tree() and dupla.outro.scale.x > 0.99 and dupla.outro.cor_roupa == Color("8a7050"))
	conferir("e sem a mala, que está com ela", jogador.boneco.tem_maleta and not dupla.outro.tem_maleta)
	conferir("tem folga em volta dele", dupla.lugar_livre(dupla.outro.global_position).distance_to(dupla.outro.global_position) < 0.1)
	conferir("longe da porta de casa", dupla.outro.global_position.distance_to(vila.get_node("PortaDoBento").global_position) > 1.5)
	jogador.global_position = dupla.outro.global_position + Vector3(0.6, 0, 1.0)  # longe da erva do quintal
	await quadros(3)
	await foto("os_dois")
	conferir("dá para conversar com ele", vila.alvo_perto().get("no") == dupla.outro)
	vila.alvo_perto().acao.call()
	await process_frame
	conferir("e a legenda diz o nome do irmão", root.tr(vila.legenda.text).begins_with("Bento: "))
	await foto("conversa")
	jogador.global_position = Vector3(0, 0, 8)
	await quadros(5)
	var meu: Vector3 = jogador.global_position
	var dele: Vector3 = dupla.outro.global_position
	var longe: float = jogador.braco.spring_length
	partida.fome = 66
	apertar("trocar")
	await esperar(func() -> bool: return jogador.braco.spring_length > 15.0)
	conferir("a câmera sobe", jogador.braco.spring_length > 15.0 and not jogador.ativo)
	await foto("no_alto")
	conferir("a troca acaba", await esperar(func() -> bool: return livre() and not dupla.trocando))
	conferir("agora é ele, no lugar dele", not partida.e_ela() and jogador.global_position.distance_to(dele) < 0.5)
	conferir("e ela ficou onde estava", dupla.outro.global_position.distance_to(meu) < 0.5 and dupla.outro.scale.x < 0.99)
	conferir("a câmera volta ao que era", is_equal_approx(jogador.braco.spring_length, longe) and jogador.braco.collision_mask != 0)
	conferir("a fome dela ficou com ela", partida.fome == 20 and partida.dupla.outro.fome == 66)
	conferir("a tela avisa quem é", root.tr(vila.noticias.text) == "Agora você é Bento.")
	conferir("e os textos voltam ao masculino", root.tr("Vestido, você volta a ser o doutor.").begins_with("Vestido"))
	await foto("depois_da_troca")
	conferir("ele anda", await andar())
	vila.conversando = true
	conferir("no meio de uma conversa não se troca", not dupla.pode())
	vila.conversando = false
	vila.get_node("Perigo").encerrado = true
	conferir("nem preso", not dupla.pode())
	vila.get_node("Perigo").encerrado = false
	partida.levando = {"missao": "x"}
	apertar("trocar")
	await quadros(3)
	conferir("nem levando alguém, e a tela diz por quê", not partida.e_ela() and vila.noticias.text == dupla.textos.agora_nao)
	partida.levando = {}
	# De dentro de casa para a rua, e de volta.
	jogador.global_position = vila.casa.get_node("Entrada").global_position
	await quadros(5)
	await dupla.trocar()
	conferir("de casa para a rua", partida.e_ela() and jogador.global_position.x < 60 and dupla.outro.global_position.x > 60)
	await dupla.trocar()
	conferir("e de volta para casa", not partida.e_ela() and jogador.global_position.x > 60)
	await dupla.trocar()
	# Outra cidade: quem fica não muda de lugar.
	partida.cidades_abertas = 3
	jogador.global_position = preload("res://regras/cidades.gd").LISTA[1].centro + Vector3(0, 0, 13)
	await quadros(5)
	conferir("ela foi para a segunda cidade", partida.cidade == 1)
	await dupla.trocar()
	await quadros(3)
	conferir("ele continua na primeira", partida.cidade == 0)
	await dupla.trocar()
	await quadros(3)
	conferir("e ela, na segunda", partida.cidade == 1 and partida.e_ela())


func andar() -> bool:
	var antes := jogador.global_position
	jogador.braco.rotation.y = PI / 2  # de costas para a casa: o caminho é a rua
	Input.action_press("frente")
	await quadros(40)
	Input.action_release("frente")
	return jogador.global_position.distance_to(antes) > 0.8


func testar_noite() -> void:
	for cidade in 3:
		partida.cidade = cidade
		partida.dormir()
		partida.guardar()
		await entrar_na_vila()
		var espera: Vector3 = vila.dupla.outro.global_position
		conferir("na cidade %d, o irmão acorda perto e sem ninguém em cima" % cidade, espera.distance_to(vila.na_rua) < (40.0 if cidade == 0 else 6.0)
			and vila.dupla.lugar_livre(espera).distance_to(espera) < 0.1)
	partida.aparencia.merge({"roupa": "vestido", "cabelo": "comprido", "chapeu": "sem_chapeu"}, true)
	vila.bau.arrumar()
	conferir("de vestido, tem saia", jogador.boneco.usa_saia)
	jogador.boneco.rotation.y = jogador.braco.rotation.y
	await foto("vestido")
	jogador.boneco.rotation.y = jogador.braco.rotation.y + PI
	await foto("vestido_costas")
	partida.aparencia.cabelo = "coque"
	vila.bau.arrumar()
	await foto("coque")
	vila.asseio.abrir()
	var botoes: Array = vila.painel.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)
	conferir("na tina dela não há barba", not vila.asseio.textos.fazer.barba in botoes and vila.asseio.textos.fazer.banho in botoes)
	vila.fechar_painel()
	partida.cidade = 0
