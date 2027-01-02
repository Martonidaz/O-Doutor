extends SceneTree
# Joga os crimes: do que o soldado acusa, o suborno, o roubo e quem bate em bicho manso.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar_crimes.gd
# Com uma pasta no fim, e sem --headless, guarda as telas nela.

var falhas := 0
var partida: Node
var vila: Node3D
var jogador: CharacterBody3D
var pasta := ""


func _init() -> void:
	var extras := OS.get_cmdline_user_args()
	if not extras.is_empty():
		pasta = extras[0]
	jogar()


func conferir(nome: String, passou: bool) -> void:
	print("ok     " if passou else "FALHOU ", nome)
	if not passou:
		falhas += 1


func quadros(n: int) -> void:
	for i in n:
		await physics_frame


func esperar(condicao: Callable, limite := 1500) -> bool:
	for i in limite:
		if condicao.call():
			return true
		await process_frame
	return false


func foto(nome: String) -> void:
	if pasta == "":
		return
	await quadros(20)
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(pasta + "/" + nome + ".png")
	RenderingServer.render_loop_enabled = false


func abrir() -> void:
	partida.comecar()
	for chave: String in ["historia_ligada", "casos_ligados", "vida_ligada", "acasos_ligados", "valentoes_ligados", "visitas_ligadas", "acorda_em_casa"]:
		partida.set(chave, false)
	partida.dia = 5
	partida.dinheiro = 60
	change_scene_to_file("res://vila/vila.tscn")
	await scene_changed
	vila = current_scene
	jogador = vila.jogador
	await quadros(30)


# A rua vazia: sem isto, quem passa ao acaso vira testemunha.
func esvaziar_a_rua() -> void:
	for alguem in vila.get_node("Gente").get_children():
		if alguem.papel != "soldado":
			alguem.queue_free()
	vila.get_node("Moradores").hide()
	await quadros(3)


func botoes() -> Array[Node]:
	return vila.painel.get_node("%Opcoes").get_children()


func apertar(pedaco: String) -> bool:
	for botao: Node in botoes():
		if pedaco in botao.text and not botao.disabled:
			botao.pressed.emit()
			await process_frame
			return true
	return false


func usar(pedaco: String) -> bool:
	for alvo: Dictionary in vila.alvos():
		if pedaco in alvo.dica:
			await alvo.acao.call()
			return true
	return false


# Uma semente em que o próximo sorteio do suborno sai como o teste quer.
func sortear_suborno(sim: bool) -> void:
	for i in 1000:
		partida.dado.seed = i
		var saiu: bool = partida.dado.randf() * 100 < partida.chance_de_suborno()
		partida.dado.seed = i
		if saiu == sim:
			return


func jogar() -> void:
	await process_frame
	partida = root.get_node("Partida")
	partida.arquivo = "user://teste_crimes/partida.save"
	# Só desenha para as fotos: sem placa de vídeo, desenhar o resto custa quase todo o tempo. Pede --fixed-fps.
	RenderingServer.render_loop_enabled = pasta == ""
	await acusado_de_briga()
	await suborno_aceito()
	await suborno_recusado()
	await bicho_manso()
	await cavalo_dos_outros()
	await bolso_de_quem_caiu()
	await casa_vazia()
	await coisa_quebrada()
	await cadeia()
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func chamar_soldado() -> CharacterBody3D:
	vila.perigo.policiar()
	await quadros(3)
	return vila.perigo.do_papel("soldado")[0]


func acusado_de_briga() -> void:
	await abrir()
	await esvaziar_a_rua()
	partida.agredir()
	partida.cometer("roubo")
	partida.cometer("roubo")
	var soldado := await chamar_soldado()
	await quadros(3)
	conferir("a tela diz por que ele é procurado", vila.perigo.acusacoes.visible and vila.perigo.acusacoes.text == "Procurado por roubo e briga")
	conferir("a dica diz que dá para pagar", "pagar" in vila.perigo.dica(soldado))
	soldado.global_position = jogador.global_position + Vector3(0, 0, 1.2)
	vila.perigo.encontrar_soldado(soldado)
	await esperar(func() -> bool: return vila.painel.visible)
	var fala: String = vila.perigo.textos.encontros.soldado.acusa.roubo
	conferir("o soldado acusa do que pesa mais, e não do xarope", vila.perigo.fala_do_soldado() == fala and not "cachaça" in fala)
	conferir("e lembra do resto", "briga" in vila.painel.get_node("%Texto").text)
	conferir("o suborno está à vista, com preço e chance", botoes().any(func(b: Node) -> bool: return "Pôr %d mil-réis" % partida.preco_do_suborno() in b.text and "%d%%" % partida.chance_de_suborno() in b.text))
	await foto("1-acusado")


func suborno_aceito() -> void:
	await abrir()
	await esvaziar_a_rua()
	partida.levantar_suspeita(80, "destruicao")
	var soldado := await chamar_soldado()
	conferir("com três estrelas vêm quatro soldados", vila.perigo.do_papel("soldado").size() == 4)
	vila.perigo.encontrar_soldado(soldado)
	await esperar(func() -> bool: return vila.painel.visible)
	var custo: int = partida.preco_do_suborno()
	sortear_suborno(true)
	conferir("dá para pagar", await apertar("Pôr"))
	await apertar("Seguir")
	await quadros(5)
	conferir("pago, ninguém mais procura", partida.suspeita == 0 and vila.perigo.do_papel("soldado").is_empty() and partida.dinheiro == 60 - custo)
	# De novo, com gente olhando.
	partida.dinheiro = 100
	partida.levantar_suspeita(30, "briga")
	soldado = await chamar_soldado()
	var curioso: CharacterBody3D = vila.perigo.chamar("passante", jogador.global_position + Vector3(4, 0, 0), 0)
	curioso.falta = 60.0
	vila.perigo.encontrar_soldado(soldado)
	await esperar(func() -> bool: return vila.painel.visible)
	sortear_suborno(true)
	await apertar("Pôr")
	conferir("quem paga na frente dos outros ganha outra queixa", partida.acusacoes.has("suborno") and partida.procurado() == 0)
	await apertar("Seguir")


func suborno_recusado() -> void:
	await abrir()
	await esvaziar_a_rua()
	partida.levantar_suspeita(30, "maus_tratos")
	var soldado := await chamar_soldado()
	vila.perigo.encontrar_soldado(soldado)
	await esperar(func() -> bool: return vila.painel.visible)
	sortear_suborno(false)
	await apertar("Pôr")
	await foto("2-recusou")
	conferir("recusado, o dinheiro fica e a suspeita sobe", partida.dinheiro == 60 and partida.suspeita == 50 and partida.acusacoes.has("suborno"))
	await apertar("Seguir")
	conferir("e o soldado volta a correr atrás", soldado.estado == "perseguir" and not vila.conversando)


func mirar(em: Node3D, longe: float) -> void:
	jogador.global_position = em.global_position + Vector3(0, 0, longe)
	jogador.global_position.y = 0
	jogador.boneco.rotation.y = PI


func bicho_manso() -> void:
	await abrir()
	await esvaziar_a_rua()
	var baleia: Node3D = vila.get_node("Bichos/Baleia")
	partida.amigos.append("Baleia")
	mirar(baleia, 1.1)
	jogador.atacou.emit()
	await quadros(25)
	conferir("bater na Baleia sem plateia custa honra e a amizade", partida.honra < 0 and partida.suspeita == 0 and not "Baleia" in partida.amigos and partida.bichos.Baleia.amizade < 0)
	conferir("ela foge", baleia.estado == "fugindo")
	await foto("3-baleia")
	await quadros(60)
	var honra: int = partida.honra
	var curioso: CharacterBody3D = vila.perigo.chamar("passante", jogador.global_position + Vector3(5, 0, 0), 0)
	curioso.falta = 60.0
	baleia.set_process(false)  # o golpe demora a chegar, e ela não pode sair do lugar antes
	baleia.global_position = Vector3(0, 0, 8)  # longe da mesa do boteco: com gente ao lado, o golpe é da gente
	mirar(baleia, 1.1)
	curioso.global_position = jogador.global_position + Vector3(4, 0, 0)
	jogador.atacou.emit()
	await quadros(25)
	baleia.set_process(true)
	conferir("com alguém vendo, dá queixa e tira fama", partida.honra < honra and partida.acusacoes.has("maus_tratos") and partida.fama < 50)
	await quadros(60)
	var suspeita: int = partida.suspeita
	mirar(baleia, 6.0)
	jogador.atacou.emit()
	await quadros(2)
	conferir("golpe no ar não é crime", partida.suspeita == suspeita)
	await quadros(60)
	# Com gente na frente, o golpe é da pessoa.
	mirar(baleia, 1.1)
	curioso.global_position = baleia.global_position + Vector3(0.3, 0, 0)
	jogador.atacou.emit()
	await quadros(1)
	conferir("com uma pessoa na frente, o bicho não leva", partida.suspeita == suspeita)
	# Um bicho do mato não tem dono.
	await abrir()
	vila.perigo.maltratou(vila.get_node("Bichos").get_children().filter(func(b: Node) -> bool: return b.tipo == "cobra")[0])
	conferir("bicho do mato não dá penalidade", partida.honra == 0 and partida.suspeita == 0)


func cavalo_dos_outros() -> void:
	await abrir()
	await esvaziar_a_rua()
	var alazao: Node3D = vila.cavalo
	partida.corpo.seed = 3
	jogador.global_position = alazao.global_position + Vector3(0, 0, 1.6)
	jogador.boneco.rotation.y = PI
	jogador.atacou.emit()
	await quadros(2)
	conferir("bater no próprio cavalo também custa", partida.honra < 0 and partida.bichos.alazao.amizade < 0)
	await abrir()
	var canela: Node3D = vila.montarias.de_id("canela")
	vila.montarias.falar_do_dono(canela)
	await quadros(3)
	conferir("dá para levar sem pedir", await apertar("Levar sem pedir"))
	conferir("e isso é roubo", partida.acusacoes.has("roubo") and "canela" in partida.emprestados and partida.dinheiro == 60)
	await apertar("Seguir")


func bolso_de_quem_caiu() -> void:
	await abrir()
	await esvaziar_a_rua()
	var ele: CharacterBody3D = vila.perigo.chamar("passante", jogador.global_position + Vector3(0, 0, 1.2), 0)
	conferir("em pé, ninguém deixa mexer no bolso", not await usar("Roubar"))
	ele.cair()
	ele.falta = 30.0
	conferir("caído, dá para roubar", await usar("Roubar"))
	conferir("as moedas entram e a honra sai", partida.dinheiro > 60 and partida.honra < 0 and partida.acusacoes.has("roubo"))
	conferir("um bolso só se esvazia uma vez", not await usar("Roubar"))


func casa_vazia() -> void:
	await abrir()
	partida.dado.seed = 5
	await vila.moradas.entrar("Belmira", "vazia")
	await esperar(func() -> bool: return jogador.ativo and not vila.conversando)
	conferir("na casa vazia há uma gaveta", vila.alvos().any(func(alvo: Dictionary) -> bool: return "gaveta" in alvo.dica))
	await foto("4-gaveta")
	conferir("dá para roubar dela", await usar("gaveta"))
	conferir("rende moedas e custa honra", partida.dinheiro > 60 and partida.honra <= -10 and partida.acusacoes.has("roubo"))
	conferir("a mesma casa não rende duas vezes", not vila.moradas.alvos_de_dentro().any(func(alvo: Dictionary) -> bool: return "gaveta" in alvo.dica))


func coisa_quebrada() -> void:
	await abrir()
	await esvaziar_a_rua()
	vila.perigo.destruiu("Rita")
	conferir("quebrar o que é dos outros vira acusação", partida.acusacoes.has("destruicao") and partida.intimidade.Rita < 0)
	await abrir()
	partida.cometer("destruicao")
	partida.cometer("destruicao")
	conferir("e traz soldado", (await chamar_soldado()) != null and vila.perigo.fala_do_soldado() == vila.perigo.textos.encontros.soldado.acusa.destruicao)


func cadeia() -> void:
	await abrir()
	partida.levantar_suspeita(40, "roubo")
	vila.perigo.encerrar("preso")
	conferir("a cadeia diz o motivo", "roubo" in vila.get_node("%Explicacao").text)
	await foto("5-preso")
	var antiga := vila
	await esperar(func() -> bool: return current_scene != null and current_scene != antiga, 900)
	conferir("e zera as acusações", partida.acusacoes.is_empty() and partida.suspeita == 0)
