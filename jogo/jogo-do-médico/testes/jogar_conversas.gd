extends SceneTree
# Conversa com moradores e figurantes até o fim de cada ramo, pelos botões, e mede se tudo cabe na tela.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar_conversas.gd
# Com janela e "-- pasta", guarda fotos.

const ALTURA := 720.0  # a da tela do jogo; sem janela, o Godot inventa outra

var falhas := 0
var partida: Node
var vila: Node3D
var pasta := ""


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
	for i in 1200:
		if condicao.call():
			return true
		await process_frame
	return false


func foto(nome: String) -> void:
	if pasta:
		await quadros(3)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(pasta + "/" + nome + ".png")


func botoes() -> Array[Node]:
	return vila.painel.get_node("%Opcoes").get_children()


func apertar(comeco: String) -> void:
	var certos := botoes().filter(func(no: Button) -> bool: return no.text.begins_with(comeco) and not no.disabled)
	conferir("há o botão %s" % comeco, certos.size() == 1)
	if certos:
		certos[0].pressed.emit()
		await quadros(2)


# Leva o médico até alguém e aperta E.
func falar_com(alguem: Node3D) -> void:
	vila.jogador.global_position = alguem.global_position * Vector3(1, 0, 1) + Vector3(0.9, 0.05, 0)
	await quadros(2)
	var evento := InputEventAction.new()
	evento.action = "falar"
	evento.pressed = true
	Input.parse_input_event(evento)
	await esperar(func() -> bool: return vila.painel.visible)


func livre() -> bool:
	return not vila.conversando and vila.jogador.ativo


# Mostra todas as rodadas de todas as conversas, uma por uma, e mede.
func medir() -> void:
	var maior := 0.0
	var culpado := ""
	partida.fama = 60
	vila.abrir_painel()
	for quem: String in vila.conversas:
		for conversa: Dictionary in vila.conversas[quem]:
			var fila: Array = [[conversa.fala, conversa.respostas]]
			for outro: Dictionary in conversa.get("lembra", []):
				fila.append([outro.fala, conversa.respostas])
			while not fila.is_empty():
				var rodada: Array = fila.pop_front()
				vila.prosa.rodada(quem, rodada[0], rodada[1], rodada[0] == conversa.fala)
				await quadros(2)
				var fim: float = vila.painel.get_node("%Ajuda").get_global_rect().end.y
				if fim > maior:
					maior = fim
					culpado = rodada[0]
				for resposta: Dictionary in rodada[1]:
					for efeito: Dictionary in [resposta, resposta.get("falha", {})]:
						if efeito.has("fim"):
							fila.append([efeito.fim, efeito.get("respostas", [])])
	vila.fechar_painel()
	conferir("a rodada mais comprida cabe na tela (%d de %d): %s" % [maior, ALTURA, culpado.left(50)], maior <= ALTURA)


func jogar() -> void:
	var pedidos := OS.get_cmdline_user_args()
	if pedidos:
		pasta = pedidos[0]
	await process_frame
	partida = root.get_node("Partida")
	partida.arquivo = "user://teste_conversas/partida.save"
	partida.acasos_ligados = false
	partida.comecar()
	partida.dia = 2
	partida.marcas.append_array(["cena_defunto", "cena_bode"] as Array[String])
	partida.dado.seed = 1
	partida.vida_ligada = false
	partida.valentoes_ligados = false
	partida.casos_ligados = false
	partida.visitas_ligadas = false
	change_scene_to_file("res://vila/vila.tscn")
	await scene_changed
	vila = current_scene
	await quadros(20)

	var juca: Node3D = vila.get_node("Moradores/Juca")
	await falar_com(juca)
	conferir("Juca começa a conversa", "minha mula morreu" in vila.painel.get_node("%Texto").text)
	await foto("1-juca")
	await apertar("Dar os cinco mil-réis")
	conferir("a resposta puxa outra rodada", botoes().size() == 4)  # duas perguntas, a briga e a saída
	await apertar("\"E a sela sem mula")
	await foto("2-juca-segunda-rodada")
	await apertar("\"E como é que estava Fortaleza?\"")
	await foto("2b-fim")
	conferir("no fim sobra o que pedir a Juca, e a saída", botoes()[-1].text == "Ir embora" and botoes().size() > 1)
	conferir("três rodadas contam uma conversa", partida.conversas.Juca == 1 and partida.dinheiro == 5)
	await apertar("Ir embora")
	conferir("o médico fica livre", await esperar(livre) and not juca.atento)
	conferir("hoje não há outra", not vila.tem_conversa("Juca"))

	var rua: Array = vila.get_node("Gente").get_children().filter(func(no: Node) -> bool: return no.papel == "passante" and no.minha_voz() == "passante mulher 1")
	var passante: Node3D = rua[0]
	# Um cachorro ou um gato que passe encostado no médico fica com o botão de falar.
	for outro: Node in vila.get_node("Gente").get_children() + vila.get_node("Bichos").get_children():
		if outro != passante:
			outro.queue_free()
	passante.falta = INF
	passante.global_position = Vector3(0, 0, 1)
	await quadros(3)
	await falar_com(passante)
	conferir("quem passa também conversa", "eu lavo roupa" in vila.painel.get_node("%Texto").text and vila.painel.get_node("%Titulo").text == "Uma mulher")
	conferir("e para para isso", passante.estado == "conversa")
	await foto("3-passante")
	await apertar("\"E a minha camisa")
	await apertar("Encerrar")
	conferir("encerrar no meio solta os dois", await esperar(livre) and passante.estado == "passear")
	await falar_com_de_novo(passante)

	await esperar(func() -> bool: return vila.proseando == null)  # ela ainda dizia a frase curta
	partida.feito_hoje.clear()
	partida.conversas.clear()
	await falar_com(passante)
	while vila.painel.visible:
		botoes()[0].pressed.emit()
		await quadros(2)
	conferir("com quem passa, a última frase vem atrás", livre() and vila.legenda.text != "" and passante.estado == "passear")

	partida.itens.clear()
	vila.abrir_loja()
	await quadros(2)
	await apertar("Puxar um assunto sério")
	conferir("Nicolau larga a banca para conversar", await esperar(func() -> bool: return "vendi um espelho" in vila.painel.get_node("%Texto").text))
	await foto("4-nicolau")
	await apertar("Ir embora")
	conferir("sair sem responder guarda a conversa", await esperar(livre) and vila.tem_conversa("Nicolau"))
	await medir()
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


# Depois da conversa do dia, quem passa volta às frases curtas.
func falar_com_de_novo(alguem: Node3D) -> void:
	vila.legenda.text = ""
	vila.jogador.global_position = alguem.global_position * Vector3(1, 0, 1) + Vector3(0.9, 0.05, 0)
	await quadros(2)
	var alvo: Dictionary = vila.alvo_perto()
	conferir("no resto do dia, só uma frase", alvo.no == alguem)
	alvo.acao.call()
	await quadros(2)
	conferir("sem abrir painel", "\"" in vila.legenda.text and not vila.painel.visible)
	await esperar(livre)
