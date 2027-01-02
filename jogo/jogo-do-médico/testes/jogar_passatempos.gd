extends SceneTree
# Joga cada passatempo de rua até o fim, corre as argolinhas a cavalo, explora os cinco lugares, entra na gruta,
# junta as folhas do cordel e desenha um bicho, pelos botões e pelos alvos da tecla E.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar_passatempos.gd
# Com janela e "-- /pasta", guarda uma foto de cada coisa. "-- jogos", "-- corrida", "-- lugares" e "-- caderno" pedem só uma parte.

const ALTURA := 720.0  # a da tela do jogo; sem janela, o Godot inventa outra
const Regras = preload("res://regras/passatempos.gd")
const Andancas = preload("res://regras/andancas.gd")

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
	partida.arquivo = "user://teste_passatempos/partida.save"
	for chave: String in ["acasos_ligados", "vida_ligada", "historia_ligada", "visitas_ligadas", "valentoes_ligados", "relogio_ligado", "passeio_ligado"]:
		partida.set(chave, false)
	partida.dinheiro = 400
	partida.dia = 5
	partida.cidades_abertas = 5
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
	var partes := [jogos, corrida, lugares, caderno]
	var pedidas := partes.filter(func(parte: Callable) -> bool: return String(parte.get_method()) in pedidos)
	for parte: Callable in pedidas if pedidas else partes:
		await parte.call()
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


# --- Os jogos de tela --------------------------------------------------------

func jogos() -> void:
	for id: String in Regras.LISTA:
		var ficha: Dictionary = Regras.LISTA[id]
		if ficha.jogo == "argolinhas":
			continue
		partida.cidade = ficha.cidade
		var rival: Node3D = vila.passatempos.rivais[id]
		var lugar: Node3D = rival.get_parent()
		await retrato("rua_" + id, lugar.to_global(Vector3(3.6, 2.4, 5.0)), lugar.to_global(Vector3(-0.4, 0.9, -0.6)))
		await chegar(rival, vila.passatempos.textos.nomes[ficha.jogo], 1.7)
		conferir(id + " abre o convite", await esperar(func() -> bool: return vila.painel.visible))
		await quadros(35)
		await foto("convite_" + id)
		var antes: int = partida.dinheiro
		await apertar("Apostar")
		conferir(id + " abre a tela", await esperar(func() -> bool: return vila.lugar_da_consulta.get_child_count() > 0))
		var tela: Control = vila.lugar_da_consulta.get_child(-1)
		await quadros(6)
		await call("jogar_" + ficha.jogo, tela, id)
		conferir("%s chega ao fim (%s)" % [id, tela.recado.text], await esperar(func() -> bool: return tela.acabou, 4000))
		await foto("fim_" + id)
		var resultado: int = tela.resultado
		tela.sair.pressed.emit()
		conferir(id + " devolve o painel", await esperar(func() -> bool: return vila.painel.visible))
		conferir("e a aposta foi acertada", partida.dinheiro == antes + resultado * int(ficha.apostas[0]))
		await apertar("Ir embora")
		conferir("e o controle volta", vila.jogador.ativo and not vila.conversando)


# Um braço atento: só empurra com o ponteiro perto do meio.
func jogar_queda(tela: Control, id: String) -> void:
	for i in 6000:
		if tela.acabou:
			break
		if i == 100:
			await foto("tela_" + id)
		if absf(tela.ponteiro()) < 0.12:
			tela.empurrar()
		await process_frame
	conferir(id + ": quem aperta no verde ganha", tela.resultado == 1)


func jogar_malha(tela: Control, id: String) -> void:
	var certa := Regras.velocidade_para(Regras.PINO)
	for i in 9000:
		if tela.acabou:
			break
		if tela.fase == "mira" and absf(tela.angulo) < 0.005 or tela.fase == "forca" and absf(tela.velocidade - certa) < 0.12:
			if tela.fase == "forca" and tela.discos[0].size() == 2 and tela.mao == 1:
				await foto("tela_" + id)
			tela.apertar()
		await process_frame
	conferir("malha: mirando e medindo a força, os discos param perto", tela.pontos[0] >= 4)


func jogar_badoque(tela: Control, id: String) -> void:
	for i in 4000:
		if tela.acabou:
			break
		if tela.voando.is_empty() and i % 20 == 0:
			for qual in Regras.CABACAS.size():
				if qual in tela.quebradas:
					continue
				var longe: float = Regras.CABACAS[qual].longe
				var alvo := Regras.cabaca(qual, tela.tempo + Regras.tempo_de_voo(longe))
				tela.mira = tela.presa((alvo + Vector2(0, Regras.queda(longe) - 1.5)) / longe)
				if Regras.acertou(tela.mira, tela.tempo, tela.quebradas) >= 0:
					break
			tela.atirar()
			if tela.restam == 8:
				await quadros(12)
				await foto("tela_" + id)
		await process_frame
	conferir("badoque: quem desconta a queda quebra as cabaças", tela.quebradas.size() >= 4)


func jogar_coco(tela: Control, id: String) -> void:
	var fotografou := false
	for i in 4000:
		if tela.acabou:
			break
		for nota: Dictionary in tela.notas:
			if not nota.has("valeu") and absf(nota.quando - tela.tempo) < 0.03:
				tela.bater(nota.lado)
		if tela.tempo > 9.0 and not fotografou:
			fotografou = true
			await foto("tela_" + id)
		await process_frame
	conferir("coco: no tempo certo, a toada sai inteira", tela.por_cento() >= 95 and tela.resultado == 1)


func jogar_adivinhas(tela: Control, id: String) -> void:
	for i in Regras.PERGUNTAS:
		if i == 0:
			await foto("tela_" + id)
		for no: Node in tela.folha.get_children():
			if no is Button and no.get_meta("certa"):
				no.pressed.emit()
				break
		await quadros(3)
		if i == 0:
			await foto("resposta_" + id)
		await apertar("Outra pergunta" if i < Regras.PERGUNTAS - 1 else "Ver quem ganhou")
	conferir("adivinhas: três certas", tela.certas == 3)
	conferir("e as que já caíram ficam guardadas", partida.andancas.adivinhas.size() == 3)


# --- As argolinhas -----------------------------------------------------------

func corrida() -> void:
	partida.cidade = 1
	var pista: Node3D = vila.passatempos.corrida
	await retrato("pista", Vector3(7.5, 4.2, 54), Vector3(0, 1.8, 74))
	await chegar(vila.passatempos.rivais.argolinhas, "argolinhas", 1.7)
	await esperar(func() -> bool: return vila.painel.visible)
	await quadros(30)
	await foto("convite_argolinhas")
	var antes: int = partida.dinheiro
	await apertar("Apostar")
	conferir("a corrida fica armada, e o painel fecha", pista.armada == "argolinhas" and not vila.painel.visible)
	vila.cavalo.global_position = Vector3(0, 0, 52)
	vila.jogador.global_position = Vector3(1.0, 0.05, 52)
	await quadros(5)
	vila.jogador.montar(vila.cavalo)
	await quadros(10)
	vila.jogador.braco.rotation.y = PI  # de costas para o norte: "frente" é o sul
	Input.action_press("correr")
	Input.action_press("frente")
	var fotografou := false
	for i in 1500:
		if pista.armada == "" or not vila.jogador.cavalo:
			break
		# Aponta para a próxima argola, com o rumo virado aos poucos.
		var alvo := Regras.argola(mini(pista.proxima, Regras.LADOS.size() - 1)) if pista.correndo else Vector3(0.5, 0, Regras.LARGADA)
		var reta: Vector3 = alvo - vila.jogador.global_position
		if reta.z > 0.6:
			vila.jogador.braco.rotation.y = atan2(-reta.x, -reta.z)
		if pista.proxima == 3 and not fotografou:
			fotografou = true
			conferir("a galope, pega quase todas (%d de 3)" % pista.pegas, pista.pegas >= 2)
			await foto("corrida")
		await physics_frame
	Input.action_release("correr")
	Input.action_release("frente")
	conferir("a corrida acaba e acerta a aposta (%s)" % vila.noticias.text, pista.armada == "" and partida.dinheiro != antes)
	conferir("e guarda no caderno", partida.jogos.has("argolinhas"))
	vila.jogador.apear()
	await quadros(20)


# --- Os lugares --------------------------------------------------------------

const FOTOS := {
	"gruta": [Vector3(5, 3, 9), Vector3(0, 1.4, 0)], "casa_de_farinha": [Vector3(6, 3.6, 8.5), Vector3(0, 1.1, 0)],
	"engenho_velho": [Vector3(13, 7, 15), Vector3(-1, 2.2, 0)], "mirante": [Vector3(-12, 5, 12), Vector3(0, 3.6, 0)],
	"navio": [Vector3(7, 4, -11), Vector3(0, 1.0, 0)]}


func lugares() -> void:
	partida.andancas = Andancas.nova()
	for id: String in Andancas.LUGARES:
		var centro: Vector3 = Andancas.LUGARES[id].centro
		partida.cidade = Andancas.LUGARES[id].cidade
		vila.jogador.global_position = centro + Vector3(0, 0.05, (Andancas.LUGARES[id].raio + 1.0) * (-1 if id == "navio" else 1))
		await quadros(10)
		conferir("chegar perto descobre: " + id, id in partida.andancas.lugares)
		await retrato("lugar_" + id, centro + FOTOS[id][0], centro + FOTOS[id][1])
		if id == "gruta":
			await na_gruta()
		for achado: String in Andancas.achados_de(id):
			if vila.andancas.marcas.has(achado):
				await examinar(achado, vila.andancas.marcas[achado])
		conferir("vistos todos os achados de " + id, Andancas.achados_de(id).all(func(achado: String) -> bool: return achado in partida.andancas.achados))


func examinar(achado: String, no: Node3D) -> void:
	# De algum lado dá para chegar: procura um ponto livre em volta, como faria quem anda.
	var espaco: PhysicsDirectSpaceState3D = vila.get_world_3d().direct_space_state
	var forma := SphereShape3D.new()
	forma.radius = 0.4
	var achou := false
	for i in 16:
		var ponto := no.global_position + Vector3(0, 1.0, 1.3).rotated(Vector3.UP, TAU * i / 16)
		var pergunta := PhysicsShapeQueryParameters3D.new()
		pergunta.shape = forma
		pergunta.transform.origin = ponto
		pergunta.exclude = [vila.jogador.get_rid()]
		if espaco.intersect_shape(pergunta, 1).is_empty():
			vila.jogador.global_position = Vector3(ponto.x, 0.05, ponto.z)
			vila.jogador.braco.rotation.y = atan2(ponto.x - no.global_position.x, ponto.z - no.global_position.z)
			achou = true
			break
	conferir("dá para chegar perto de " + achado, achou)
	await quadros(8)
	var alvo: Dictionary = vila.alvo_perto()
	conferir("e a dica é examinar (%s)" % alvo.get("dica", "nada"), alvo.get("dica", "").contains(vila.andancas.textos.achados[achado].o_que))
	if not alvo:
		return
	await foto("perto_" + achado)
	alvo.acao.call()
	conferir("o painel conta o que é", await esperar(func() -> bool: return vila.painel.visible))
	await quadros(30)
	await foto("achado_" + achado)
	await apertar("Guardar na memória")
	conferir("e o controle volta", vila.jogador.ativo)


func na_gruta() -> void:
	vila.jogador.global_position = vila.andancas.boca.global_position + Vector3(0, 0.05, 0.6)
	await quadros(5)
	var alvo: Dictionary = vila.alvo_perto()
	conferir("na boca da gruta dá para entrar", alvo.get("dica", "").contains("Entrar na gruta"))
	alvo.acao.call()
	conferir("lá dentro o controle volta", await esperar(func() -> bool: return vila.jogador.ativo and vila.jogador.global_position.x > 60))
	await quadros(60)
	await foto("gruta_entrada")
	for achado: String in vila.andancas.gruta.marcas:
		await examinar(achado, vila.andancas.gruta.marcas[achado])
	vila.jogador.global_position = vila.andancas.gruta.saida.global_position + Vector3(0, 0.05, -0.8)
	await quadros(5)
	alvo = vila.alvo_perto()
	conferir("e dá para sair", alvo.get("dica", "").contains("Sair"))
	alvo.acao.call()
	conferir("de volta à rua", await esperar(func() -> bool: return vila.jogador.ativo and vila.jogador.global_position.x < 60 and vila.andancas.gruta == null))


# --- As folhas, o lápis e o caderno do menu ----------------------------------

func caderno() -> void:
	for i in Andancas.FOLHAS.size():
		var folha: Node3D = vila.andancas.folhas[i]
		vila.jogador.global_position = folha.global_position + Vector3(0, 0.05, 1.0)
		await quadros(5)
		var alvo: Dictionary = vila.alvo_perto()
		conferir("a folha %d se deixa apanhar (%s)" % [i + 1, alvo.get("dica", "nada")], alvo.get("dica", "").contains("folha de papel"))
		if i == 0:
			await foto("folha_no_chao")
		vila.andancas.apanhar(i)
		await esperar(func() -> bool: return vila.painel.visible)
		if i in [0, 11]:
			await foto("folha_%d" % (i + 1))
		await apertar("Guardar a folha")
	conferir("as doze folhas", partida.andancas.folhas.size() == 12)
	partida.itens.append("caderno_de_campo")
	var teiu: Node3D = null
	for bicho: Node3D in vila.get_node("Bichos").get_children():
		if bicho.tipo == "urubu":
			teiu = bicho
	partida.cidade = 0
	vila.jogador.global_position = teiu.global_position * Vector3(1, 0, 1) + Vector3(5.5, 0.05, 0)
	await quadros(5)
	var do_bicho: Array = vila.alvos().filter(func(alvo: Dictionary) -> bool: return alvo.no == teiu)
	conferir("com o caderno, o bicho pode ser desenhado", do_bicho.size() == 1 and do_bicho[0].dica.contains("Desenhar"))
	vila.andancas.desenhar(teiu)
	conferir("o desenho fica pronto", await esperar(func() -> bool: return vila.painel.visible))
	await foto("desenho")
	await apertar("Fechar o caderno")
	conferir("e entra no caderno", "urubu" in partida.andancas.desenhos)
	var menu: Control = vila.find_child("Menu", true, false)
	conferir("o menu existe", menu != null)
	menu.alternar()
	menu.get_node("%AbrirAndancas").pressed.emit()
	for i in 4:
		menu.get_node("%Andancas").mostrar(i)
		await quadros(3)
		await foto("caderno_%d" % i)
	menu.get_node("%Andancas").fechar()
	menu.alternar()
	conferir("o menu fecha", not menu.visible)
