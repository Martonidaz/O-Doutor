extends SceneTree
# O doutor traz uma música, chega em quem toca na rua, no forró e na roda, e pede que toquem a dele.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar_pedidos.gd
# Com "-- pasta" no fim, e sem --headless, guarda imagens nessa pasta.

const Regras = preload("res://regras/minhas.gd")
const LETRA := "[00:00.50]Primeiro verso da minha música\n[00:03.00]Segundo verso da minha música\n[00:06.00]\n"

var falhas := 0
var pasta := ""
var vila: Node3D
var pedidos: Node
var escolha: Control
var partida: Node
var minhas: Node
var musica := ""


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


func esperar(condicao: Callable, segundos := 20) -> bool:
	var limite := Time.get_ticks_msec() + segundos * 1000
	while Time.get_ticks_msec() < limite:
		if condicao.call():
			return true
		await process_frame
	return false


func foto(nome: String, de := Vector3.INF, para := Vector3.ZERO) -> void:
	if pasta == "":
		return
	var camera: Camera3D
	if de != Vector3.INF:
		camera = Camera3D.new()
		root.add_child(camera)
		camera.global_position = de
		camera.look_at(para)
		camera.make_current()
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
	RenderingServer.render_loop_enabled = false
	if camera:
		camera.queue_free()


# Aperta a opção que tem este pedaço de texto.
func apertar(pedaco: String) -> bool:
	for i in escolha.opcoes.size():
		if pedaco in escolha.opcoes[i].texto and escolha.opcoes[i].get("ativa", true):
			escolha.escolher(i)
			return true
	return false


# Escolhe a reputação que dá a resposta, sem depender do humor do dia.
func querer(como: String) -> void:
	var quem: Dictionary = pedidos.musicos()[0]
	partida.honra = 0
	for fama in 101:
		partida.fama = fama
		if Regras.resposta(pedidos.soma_de(quem)) == como:
			return
	partida.fama = 0
	partida.honra = -100


func passante() -> Dictionary:
	for alguem in vila.perigo.do_papel("passante"):
		if alguem.estado == "passear" and not alguem.boneco.usa_saia:
			alguem.global_position = vila.jogador.global_position + Vector3(0, 0, -2)
			alguem.destino = Vector3.INF
			return {"quem": alguem, "boneco": alguem.boneco, "id": "", "lida": ""}
	return {}


func alguem_toca() -> Node3D:
	vila.cantoria.parar()
	var um := passante()
	vila.cantoria.cantar(um, vila.cantoria.textos.musicas.filter(func(m: Dictionary) -> bool: return m.arquivo == "canto_viola")[0])
	return um.quem


func jogar() -> void:
	await process_frame
	partida = root.get_node("Partida")
	minhas = root.get_node("Som/Minhas")
	partida.arquivo = "user://teste_pedidos/partida.save"
	for chave: String in ["historia_ligada", "casos_ligados", "visitas_ligadas", "valentoes_ligados"]:
		partida.set(chave, false)
	partida.comecar()
	change_scene_to_file("res://vila/vila.tscn")
	await scene_changed
	vila = current_scene
	pedidos = vila.pedidos
	escolha = vila.perigo.escolha
	await quadros(60)
	vila.fechar_painel()
	vila.noticias.text = ""
	vila.legenda.text = ""
	vila.jogador.global_position = Vector3(0, 0, 4)
	partida.dinheiro = 20
	for solto: Node in vila.get_node("Bichos").get_children() + vila.get_node("Soltos").get_children():
		solto.queue_free()  # uma pedra ou um gato no caminho ficaria com o botão

	# Sem música nenhuma, o jogo diz onde pôr.
	for velha: String in minhas.lista():
		minhas.apagar(velha)
	var tocador := alguem_toca()
	await quadros(3)
	var alvo: Dictionary = vila.alvo_perto()
	conferir("perto de quem toca, dá para falar com ele", alvo.get("no") == tocador and alvo.dica == pedidos.textos.dica_toca)
	await foto("1-chegou")
	alvo.acao.call()
	conferir("a conversa oferece a música e a moeda", escolha.opcoes.size() == 3)
	apertar("Pedir")
	conferir("sem música trazida, a tela diz onde pôr", vila.noticias.text == pedidos.textos.nenhuma)

	# Agora com uma.
	var erro: Array[String] = []
	musica = minhas.guardar("Xote de teste", FileAccess.get_file_as_bytes("res://som/arquivos/forro_cerca.ogg"), erro)
	conferir("a música entra na pasta", musica == "Xote de teste.ogg")
	conferir("e a letra também", minhas.guardar_letra(musica, LETRA))

	# De bom grado.
	querer("gosta")
	pedidos.conversar(pedidos.musicos()[0])
	apertar("Pedir")
	await foto("2-qual-delas")
	conferir("a lista tem a música pelo nome", apertar("Xote de teste"))
	conferir("ele responde antes de tocar", vila.legenda.text in pedidos.textos.gosta)
	conferir("quem canta na rua toca o arquivo do jogador", await esperar(func() -> bool: return vila.cantoria.musica.get("minha", false)))
	conferir("é a gravação dele, sem troca", vila.cantoria.som.stream == minhas.gravacao(musica) and vila.cantoria.som.playing and vila.cantoria.som.pitch_scale == 1.0)
	conferir("com o mesmo instrumento e a mesma pessoa", is_instance_valid(vila.cantoria.peca) and vila.cantoria.quem == tocador and vila.cantoria.musica.instrumento == "viola")
	conferir("a batida foi achada", vila.cantoria.musica.pulsos.size() > 20)
	conferir("o primeiro verso aparece", await esperar(func() -> bool: return vila.legenda.text == "♪ Primeiro verso da minha música"))
	var cotovelos := {}
	var bocas := {}
	for i in 90:
		await process_frame
		cotovelos[snappedf(vila.cantoria.boneco.get_node("%CotoveloE").rotation_degrees.x, 1.0)] = true
		bocas[snappedf(vila.cantoria.boneco.get_node("Tronco/Pescoco/Boca").scale.x, 0.2)] = true
	conferir("o braço e a boca se mexem", cotovelos.size() > 2 and bocas.size() > 2)
	await foto("3-rua", tocador.global_position + tocador.boneco.global_basis.z * 2.6 + Vector3(0.9, 1.7, 0), tocador.global_position + Vector3.UP * 1.1)
	vila.cantoria.som.seek(3.1)
	conferir("o segundo verso vem na hora dele", await esperar(func() -> bool: return vila.legenda.text == "♪ Segundo verso da minha música"))
	vila.cantoria.som.seek(6.1)
	conferir("no verso vazio, a tela fica limpa", await esperar(func() -> bool: return vila.legenda.text == ""))

	# Cobra: paga e ouve. Sem dinheiro, o botão não aperta.
	tocador = alguem_toca()
	await quadros(3)
	querer("cobra")
	var quem: Dictionary = pedidos.musicos()[0]
	var preco := Regras.preco(pedidos.soma_de(quem))
	partida.dinheiro = preco - 1
	pedidos.pediu(quem, musica)
	conferir("sem dinheiro, não dá para pagar", escolha.opcoes.size() == 2 and not apertar("Pagar"))
	partida.dinheiro = 20
	pedidos.pediu(quem, musica)
	await foto("4-cobra")
	conferir("com dinheiro, dá", apertar("Pagar"))
	conferir("e o preço sai do bolso uma vez só", partida.dinheiro == 20 - preco)
	conferir("pago, ele toca", await esperar(func() -> bool: return vila.cantoria.musica.get("minha", false)))

	# Por tocar: mexe menos.
	tocador = alguem_toca()
	await quadros(3)
	querer("tanto_faz")
	pedidos.pediu(pedidos.musicos()[0], musica)
	conferir("quem toca por tocar balança menos", await esperar(func() -> bool: return vila.cantoria.musica.get("animo", 1.0) < 1.0))

	# Recusa: continua com a dele.
	tocador = alguem_toca()
	await quadros(3)
	querer("recusa")
	pedidos.pediu(pedidos.musicos()[0], musica)
	conferir("quem recusa diz que não", vila.legenda.text in pedidos.textos.recusa)
	await quadros(300)
	conferir("e continua com a música dele", vila.cantoria.musica.arquivo == "canto_viola")

	# Foi embora no meio da resposta.
	await esperar(func() -> bool: return vila.legenda.text == "" or vila.legenda.text.begins_with("♪"))
	querer("gosta")
	pedidos.pediu(pedidos.musicos()[0], musica)
	vila.jogador.global_position += Vector3(0, 0, 40)
	conferir("longe, o pedido se perde e nada quebra", await esperar(func() -> bool: return not pedidos.atendendo) and vila.cantoria.musica.is_empty())
	vila.jogador.global_position = Vector3(0, 0, 4)

	# Uma música que sumiu da pasta.
	tocador = alguem_toca()
	pedidos.pediu(pedidos.musicos()[0], "sumiu.mp3")
	conferir("arquivo que sumiu vira um aviso", vila.noticias.text == pedidos.textos.estragada)
	vila.cantoria.parar()
	vila.cantoria.falta = 1000.0

	# Na roda.
	vila.jogador.global_position = vila.perigo.roda.tocador.global_position + Vector3(0.9, 0, 0)
	await quadros(70)
	conferir("quem toca na roda também atende", vila.alvo_perto().get("no") == vila.perigo.roda.tocador)
	querer("gosta")
	pedidos.pediu(pedidos.musicos()[0], musica)
	conferir("a roda toca a do jogador", await esperar(func() -> bool: return vila.perigo.roda.musica.get("minha", false)))
	conferir("com a letra", await esperar(func() -> bool: return vila.legenda.text == "♪ Primeiro verso da minha música"))
	var meio: Vector3 = vila.perigo.roda.LUGAR
	await foto("5-roda", meio + Vector3(1.5, 1.8, 4.5), meio + Vector3(0, 1, -2))
	vila.perigo.roda.som.seek(vila.perigo.roda.som.stream.get_length() - 0.2)
	conferir("e depois volta às dela", await esperar(func() -> bool: return not vila.perigo.roda.musica.get("minha", false)))

	# No forró.
	vila.jogador.global_position = Vector3(0, 0, 4)
	await quadros(3)
	vila.forro.comecar(Vector3(0, 0, 10))
	await quadros(30)
	vila.jogador.global_position = vila.forro.cantor.global_position + Vector3(0, 0, -1.5)
	await quadros(3)
	conferir("o sanfoneiro atende", vila.alvo_perto().get("no") == vila.forro.cantor)
	querer("gosta")
	pedidos.pediu(pedidos.musicos()[0], musica)
	conferir("o forró toca a do jogador", await esperar(func() -> bool: return vila.forro.musica.get("minha", false)))
	var maior := 0.0
	var antes: float = vila.forro.batidas
	for i in 200:
		await process_frame
		maior = maxf(maior, absf(vila.forro.batidas - antes))
		antes = vila.forro.batidas
	conferir("os pares seguem a gravação sem pular (%.2f batida por quadro)" % maior, maior < 0.2 and maior > 0.0)
	var certa: float = vila.forro.contadas + Regras_trilha().batida(vila.forro.musica, vila.forro.som.get_playback_position())
	conferir("e caem na batida dela", absf(vila.forro.batidas - certa) < 0.3)
	conferir("com a letra na tela", await esperar(func() -> bool: return vila.legenda.text.ends_with("verso da minha música")))
	await foto("6-forro", vila.forro.salao.global_position + Vector3(2.0, 2.2, 5.0), vila.forro.salao.global_position + Vector3(0, 1, -3))
	vila.forro.parar()

	await opcoes()
	minhas.apagar(musica)
	conferir("apagar leva a letra junto", minhas.lista().is_empty() and minhas.letra(musica).letra.is_empty())
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func Regras_trilha() -> GDScript:
	return load("res://regras/trilha.gd")


func botao(pagina: Node, texto: String) -> Button:
	for achado: Button in pagina.find_children("*", "Button", true, false):
		if achado.text == texto and achado.is_visible_in_tree():
			return achado
	return null


# A página do menu: nome, letra, hora dos versos e apagar.
func opcoes() -> void:
	var tela: PanelContainer = load("res://menu/opcoes.gd").new()
	var camada := CanvasLayer.new()
	root.add_child(camada)
	camada.add_child(tela)
	tela.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	await process_frame
	var altura: float = tela.size.y
	botao(tela, "Minhas músicas").pressed.emit()
	await process_frame
	await foto("7-lista")
	var pagina: Node = tela.conteudo.get_child(0)
	conferir("a lista mostra a música", botao(pagina, "Xote de teste") != null)
	botao(pagina, "Xote de teste").pressed.emit()
	await process_frame
	await process_frame
	await foto("8-uma-musica")
	conferir("a página cabe na tela (%d pontos)" % tela.size.y, tela.size.y <= 720 and altura <= 720)
	pagina.batizar("Outro nome")
	conferir("o nome novo leva a letra e as batidas", minhas.lista() == ["Outro nome.ogg"] and minhas.letra("Outro nome.ogg").letra.size() == 3 and not minhas.ja_ouvida("Outro nome.ogg").is_empty())
	pagina.colar()
	conferir("colar nada não apaga a letra", minhas.letra("Outro nome.ogg").letra.size() == 3)
	pagina.chegou("", minhas.ERROS.tipo)
	conferir("o erro aparece escrito", pagina.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == minhas.ERROS.tipo))
	pagina.acertar(["Um", "Dois"])
	await foto("9-acertar")
	await esperar(func() -> bool: return pagina.tocador.get_playback_position() > 0.3)
	pagina.comecou_o_verso()
	await esperar(func() -> bool: return pagina.tocador.get_playback_position() > 0.8)
	pagina.comecou_o_verso()
	var certa: Dictionary = minhas.letra("Outro nome.ogg")
	conferir("a hora marcada é a da gravação", certa.letra == ["Um", "Dois"] and certa.tempos[0] >= 0.3 and certa.tempos[1] >= 0.8 and certa.tempos[1] >= certa.tempos[0] and not pagina.tocador.playing)
	pagina.ouvir_ou_parar()
	tela.fechar()
	await process_frame
	conferir("fechar as opções cala a música", not is_instance_valid(pagina) and not root.get_node("Som").musicos[0].stream_paused)
	tela.show()
	tela.mostrar_as_minhas()
	pagina = tela.conteudo.get_child(0)
	pagina.abrir("Outro nome.ogg")
	pagina.apagar()
	conferir("o primeiro toque em Apagar só pergunta", minhas.lista().size() == 1)
	musica = "Outro nome.ogg"
	camada.queue_free()
