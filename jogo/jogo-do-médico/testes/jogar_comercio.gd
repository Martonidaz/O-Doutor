extends SceneTree
# Compra nas lojas, joga nas mesas e passa uma noite inteira na festa junina, pelos botões.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar_comercio.gd
# Com janela e "-- /pasta", guarda uma foto de cada lugar. Com "-- /pasta toque", como no celular.

const ALTURA := 720.0  # a da tela do jogo; sem janela, o Godot inventa outra
const Comercio = preload("res://regras/comercio.gd")
const Mesas = preload("res://regras/mesas.gd")
const Festa = preload("res://regras/festa.gd")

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


func esperar(condicao: Callable, quantos := 1500) -> bool:
	for i in quantos:
		if condicao.call():
			return true
		await process_frame
	return false


func foto(nome: String) -> void:
	await quadros(3)
	if vila.painel.visible:
		var fim := 0.0
		for no: Control in vila.painel.get_node("%Opcoes").get_children():
			fim = maxf(fim, no.get_global_rect().end.y)
		conferir("%s: tudo cabe na tela (%d de %d)" % [nome, fim, ALTURA], fim <= ALTURA)
	if pasta:
		RenderingServer.render_loop_enabled = true
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(pasta + "/" + nome + ".png")
		RenderingServer.render_loop_enabled = false  # desenhar só as fotos deixa o teste rápido


func botao(comeco: String) -> Button:
	var onde: Control = vila.painel if vila.painel.visible else vila.lugar_da_consulta
	for no: Button in onde.find_children("*", "Button", true, false):
		if no.is_visible_in_tree() and no.text.begins_with(comeco):
			return no
	return null


func apertar(comeco: String) -> void:
	conferir("aparece o botão \"%s\"" % comeco, await esperar(func() -> bool:
		return botao(comeco) != null and not botao(comeco).disabled))
	if botao(comeco):
		botao(comeco).pressed.emit()
	await quadros(2)


# Vai até a frente de alguém e usa o alvo que o jogo oferece ali, como quem aperta E.
func chegar(no: Node3D, dica: String, metros := 1.5) -> void:
	var frente := no.global_basis.z.normalized()
	vila.jogador.global_position = no.global_position + frente * metros + Vector3.UP * 0.05
	vila.jogador.braco.rotation.y = atan2(frente.x, frente.z)
	await quadros(8)
	var alvo: Dictionary = vila.alvo_perto()
	conferir("perto dali a dica é \"%s\" (%s)" % [dica, alvo.get("dica", "nada")], alvo.get("dica", "").contains(dica))
	if alvo:
		alvo.acao.call()


# Câmera parada num ponto, olhando para outro.
func retrato(nome: String, de: Vector3, para: Vector3) -> void:
	if not pasta:
		return
	var camera := Camera3D.new()
	camera.fov = 55
	vila.add_child(camera)
	camera.look_at_from_position(de, para)
	camera.make_current()
	vila.get_node("Interface").hide()
	await foto(nome)
	vila.get_node("Interface").show()
	camera.queue_free()
	vila.jogador.get_node("BracoDaCamera/Camera").make_current()


func jogar() -> void:
	await process_frame
	partida = root.get_node("Partida")
	partida.arquivo = "user://teste_comercio/partida.save"
	partida.acasos_ligados = false
	partida.vida_ligada = false
	partida.historia_ligada = false
	partida.dinheiro = 400
	partida.dia = 5
	partida.dado.seed = 11
	seed(11)
	change_scene_to_file("res://vila/vila.tscn")
	await scene_changed
	vila = current_scene
	await quadros(20)
	var pedidos := OS.get_cmdline_user_args()
	if pedidos and pedidos[0].contains("/"):
		pasta = pedidos[0]
		RenderingServer.render_loop_enabled = false
	if "toque" in pedidos:
		root.get_node("Toque/Controles").ligar(true)
	# Para ir mais depressa, dá para pedir só uma parte: "-- lojas", "-- mesas" ou "-- festa".
	var partes := [lojas, mesas, festa]
	var pedidas := partes.filter(func(parte: Callable) -> bool: return String(parte.get_method()) in pedidos)
	for parte: Callable in pedidas if pedidas else partes:
		await parte.call()
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func lojas() -> void:
	for id: String in vila.comercio.donos:
		var dono: Node3D = vila.comercio.donos[id]
		var loja: Node3D = vila.comercio.get_node(id)
		partida.cidade = Comercio.LOJAS[id].cidade
		await retrato("loja_" + id, loja.to_global(Vector3(2.6, 2.3, 7.5)), loja.to_global(Vector3(0, 1.5, 0)))
		await chegar(dono, {"coletoria": "impostos", "comissaria": "safra", "praca": "corretor"}.get(id, "Comprar"))
		conferir("%s abre o painel" % id, await esperar(func() -> bool: return vila.painel.visible))
		await quadros(30)
		await foto("painel_" + id)
		if Comercio.LOJAS[id].has("painel"):  # sem mercadoria: quem confere é jogar_posses.gd
			await apertar("Ir embora")
			continue
		var item: String = Comercio.a_venda(id)[0]
		var antes: int = partida.dinheiro
		var preco := Comercio.preco(item, id, partida)
		await apertar(vila.comercio.textos.itens[item])
		conferir("comprar %s custa %d" % [item, preco], partida.dinheiro == antes - preco)
		if botao("Pechinchar"):
			await apertar("Pechinchar")
			conferir("só se pechincha uma vez por dia", botao("Pechinchar") == null)
		await apertar("Ir embora")
		conferir("e o controle volta", vila.jogador.ativo and not vila.conversando)
	conferir("o almofariz ficou na mala", "almofariz" in partida.itens)
	conferir("a última roupa comprada, o fraque, já saiu no corpo", partida.aparencia.roupa == "fraque")
	vila.bau.usar("roupa", "xadrez")
	vila.jogador.global_position = Vector3(0, 0.05, 6)
	await quadros(5)
	await retrato("camisa_xadrez", vila.jogador.global_position + Vector3(0, 1.5, 0) + vila.jogador.boneco.global_basis.z * 1.9, vila.jogador.global_position + Vector3(0, 1.2, 0))


func mesas() -> void:
	for id: String in vila.jogos.rivais:
		var rival: Node3D = vila.jogos.rivais[id]
		var jogo: String = Mesas.LISTA[id].jogo
		await retrato("mesa_" + id, rival.to_global(Vector3(2.4, 2.0, 3.6)), rival.to_global(Vector3(0, 1.0, 0.6)))
		if jogo == "bisca" and not "baralho_marcado" in partida.itens:
			partida.itens.append("baralho_marcado")
		await chegar(rival, "Jogar", 2.0)
		await esperar(func() -> bool: return vila.painel.visible)
		await quadros(35)
		await foto("aposta_" + id)
		await apertar("Trocar o baralho" if jogo == "bisca" else "Apostar")
		conferir("%s abre a mesa" % id, await esperar(func() -> bool: return botao("Desistir") != null or botao("Largar") != null or botao("Entregar") != null))
		var tela: Control = vila.lugar_da_consulta.get_child(-1)
		await quadros(10)
		await jogar_um_pouco(tela, jogo, id)
		var antes: int = partida.dinheiro
		await esperar(func() -> bool: return not tela.get("pensando") if jogo == "xadrez" else not tela.ocupado)
		tela.sair.pressed.emit()
		conferir("%s devolve o painel" % id, await esperar(func() -> bool: return vila.painel.visible))
		conferir("quem larga a mesa paga a aposta" if not tela.acabou else "a aposta foi paga", partida.dinheiro != antes or tela.resultado == 0)
		await foto("fim_" + id)
		await apertar("Ir embora")


func jogar_um_pouco(tela: Control, jogo: String, id: String) -> void:
	match jogo:
		"xadrez":
			for lance: Array in [[52, 36], [62, 45]]:
				tela.casas[lance[0]].pressed.emit()
				await quadros(2)
				if lance[0] == 62:
					await foto("xadrez_" + id)
				tela.casas[lance[1]].pressed.emit()
				conferir("o rival responde", await esperar(func() -> bool: return not tela.pensando, 3000))
		"bisca", "domino":
			for i in 90:
				if tela.acabou:
					break
				if i == 4:
					await foto("%s_%s" % [jogo, id])
				if not await esperar(func() -> bool: return tela.acabou or not tela.ocupado):
					break
				if tela.acabou:
					break
				if jogo == "bisca":
					tela.minhas[0].pressed.emit()
				elif not tela.pontas.is_empty():
					tela.pontas[0].pressed.emit()
				elif not tela.pega.disabled:
					tela.pega.pressed.emit()
				else:
					for n: int in tela.minhas.size():
						if not tela.jogo.lados(tela.jogo.maos[0][n]).is_empty():
							tela.minhas[n].pressed.emit()
							break
				await quadros(6)
			conferir("a partida de %s chega ao fim" % jogo, tela.acabou)


func festa() -> void:
	partida.cidade = 0
	partida.dia = 4
	partida.atendidos_hoje = partida.vagas
	partida.feito_hoje.clear()
	partida.itens.append("alianca")
	vila.jogador.global_position = Festa.TERREIRO + Vector3(0, 0.05, 11)
	vila.andar_o_dia(true)
	await quadros(30)
	conferir("no quarto dia há festa", vila.festa.ligada)
	conferir("e o forró é no terreiro", vila.forro.salao.global_position.distance_to(Festa.TERREIRO) < 0.1)
	var t := Festa.TERREIRO
	await retrato("festa_do_alto", t + Vector3(0, 13, 17), t)
	await retrato("festa_de_perto", t + Vector3(1.5, 2.6, 11.5), t + Vector3(0, 1.6, 0))
	await retrato("festa_altar", vila.festa.arraial.get_node("Altar").to_global(Vector3(1.0, 1.9, 6.0)), vila.festa.arraial.get_node("Altar").to_global(Vector3(0, 1.5, 0)))
	await retrato("festa_beijo", vila.festa.beijoqueiros.marialva.to_global(Vector3(0.9, 1.9, 4.4)), vila.festa.beijoqueiros.marialva.to_global(Vector3(0.2, 1.5, 0)))
	await retrato("festa_comidas", vila.comercio.donos.festa.to_global(Vector3(-0.6, 1.9, 4.2)), vila.comercio.donos.festa.to_global(Vector3(-1.4, 1.5, 0)))
	await retrato("festa_pescaria", vila.festa.pescador.to_global(Vector3(1.2, 1.9, 4.2)), vila.festa.pescador.to_global(Vector3(1.4, 1.5, 0)))

	await chegar(vila.comercio.donos.festa, "Comidas")
	await esperar(func() -> bool: return vila.painel.visible)
	await foto("painel_festa")
	await apertar("Canjica")
	await apertar("Ir embora")

	await chegar(vila.festa.beijoqueiros.marialva, "beijo", 2.3)
	await esperar(func() -> bool: return vila.painel.visible)
	await foto("painel_beijo")
	var honra: int = partida.honra
	await apertar("Um beijo de Marialva")
	await quadros(62)
	await foto("beijo")
	conferir("depois do beijo volta o painel", await esperar(func() -> bool: return vila.painel.visible))
	conferir("o dinheiro é dos retirantes, e vale honra", partida.honra == honra + 1)
	conferir("cada um beija uma vez por noite", botao("Um beijo de Marialva").disabled)
	await apertar("Ficar meia hora")
	await esperar(func() -> bool: return vila.painel.visible)
	await apertar("Ir embora")

	await chegar(vila.festa.pescador, "Pescar")
	await esperar(func() -> bool: return vila.painel.visible)
	await apertar("Pescar")
	await quadros(20)
	await foto("pescaria")
	var tela: Control = vila.lugar_da_consulta.get_child(-1)
	for i in 3:
		await esperar(func() -> bool: return tela.parada <= 0 and range(tela.peixes.size()).any(func(n: int) -> bool:
			return absf(tela.lugar_do_peixe(n) - tela.linha()) < 0.01))
		tela.fisgar()
		await quadros(4)
	conferir("quem fisga na hora certa faz pontos", tela.pontos >= 3)
	await apertar("Buscar a prenda")
	await foto("prenda")
	await apertar("Ir embora")

	var pau: Node3D = vila.festa.arraial.get_node("Pau")
	vila.jogador.global_position = pau.global_position + Vector3(1.2, 0.05, 0)
	await quadros(5)
	vila.festa.mostrar_o_pau()
	await foto("painel_pau")
	await apertar("Subir")
	await quadros(110)
	await foto("pau_de_sebo")
	conferir("quem sobe desce", await esperar(func() -> bool: return vila.painel.visible))
	conferir("e volta a pisar no chão", absf(vila.jogador.boneco.position.y) < 0.1)
	await apertar("Ir embora")

	await chegar(vila.festa.noivos.noiva, "casamento", 1.5)
	await esperar(func() -> bool: return vila.painel.visible)
	await quadros(40)
	for i in 3:
		await quadros(5)
		await foto("casamento_%d" % i)
		var opcoes: Array = vila.painel.get_node("%Opcoes").get_children()
		opcoes.back().pressed.emit()
		await quadros(5)
		if i == 0:
			await foto("casamento_resposta")
		if i < 2:
			await apertar("Continuar")
	await apertar("Bater palmas")
	await quadros(260)
	await foto("quadrilha")
	conferir("a quadrilha acaba e o controle volta", await esperar(func() -> bool: return vila.jogador.ativo and not vila.conversando, 3000))
	conferir("a quadrilha conta como a dança da noite", "danca" in partida.feito_hoje)
	vila.festa.desarmar()
	vila.forro.parar()
	await quadros(3)
	conferir("de manhã não sobra nada no terreiro", vila.festa.arraial.get_child_count() == 0 and not vila.comercio.donos.has("festa"))
