extends SceneTree
# Uma eleição inteira pelos botões, os cinco governos, a janela do complô e o júri.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar_politica.gd
# Com janela e "-- /pasta", guarda uma foto de cada momento.

const ALTURA := 720.0  # a da tela do jogo; sem janela, o Godot inventa outra
const Regras = preload("res://regras/politica.gd")
const Lugares = preload("res://regras/lugares.gd")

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
	conferir("perto dali a dica é \"%s\" (%s)" % [dica, alvo.get("dica", "")], alvo.get("dica", "").contains(dica))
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


func abrir_a_vila() -> void:
	RenderingServer.render_loop_enabled = true
	change_scene_to_file("res://vila/vila.tscn")
	await scene_changed
	vila = current_scene
	await quadros(20)
	RenderingServer.render_loop_enabled = pasta == ""


func aberto() -> bool:
	return await esperar(func() -> bool: return vila.painel.visible)


# Aperta E na porta da Câmara.
func ir_a_camara() -> void:
	var porta: Node3D = vila.politica.poder.porta
	vila.jogador.global_position = porta.global_position + Vector3(0, 0.05, 1.6)
	await quadros(8)
	var alvo: Dictionary = vila.alvo_perto()
	conferir("a porta da Câmara chama", alvo.get("dica", "").contains("Câmara"))
	vila.politica.abrir_camara()
	await quadros(4)


func jogar() -> void:
	await process_frame
	partida = root.get_node("Partida")
	partida.arquivo = "user://teste_politica/partida.save"
	partida.historia_ligada = false
	partida.casos_ligados = false
	partida.vida_ligada = false
	partida.acasos_ligados = false
	partida.visitas_ligadas = false
	partida.valentoes_ligados = false
	partida.dado.seed = 11
	partida.urna.seed = 3
	seed(11)
	var pedidos := OS.get_cmdline_user_args()
	if pedidos and pedidos[0].contains("/"):
		pasta = pedidos[0]
	var partes := [campanha, votacao, governos, complo, juri]
	var pedidas := partes.filter(func(parte: Callable) -> bool: return String(parte.get_method()) in pedidos)
	for parte: Callable in pedidas if pedidas else partes:
		await parte.call()
	DirAccess.remove_absolute(partida.arquivo)
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func campanha() -> void:
	partida.dia = 4
	partida.dinheiro = 200
	partida.dormir()
	await abrir_a_vila()
	conferir("a rua avisa que abriu a campanha", vila.noticias.text.contains("eleição da Câmara"))
	conferir("o mapa também", not vila.politica.andamento().is_empty())
	var camara: Vector3 = Lugares.PODER.camara.centro
	await retrato("camara_em_campanha", camara + Vector3(1.5, 6.5, 17.5), camara + Vector3(0, 1.6, 3))
	for id: String in Lugares.CASAS_GRANDES:
		var pessoa: Node3D = vila.politica.gente[id]
		conferir("%s está no pátio da Câmara" % id, pessoa.is_visible_in_tree() and pessoa.global_position.distance_to(camara) < 12.0)
		await retrato("retrato_" + id, pessoa.to_global(Vector3(0.7, 1.6, 2.2)), pessoa.to_global(Vector3(0, 1.25, 0)))
	var tiburcio: Node3D = vila.politica.gente.Tiburcio
	await retrato("retrato_Tiburcio", tiburcio.to_global(Vector3(0.7, 1.6, 2.2)), tiburcio.to_global(Vector3(0, 1.25, 0)))
	# Tibúrcio: a pesquisa e o bode.
	await chegar(tiburcio, "cabalista")
	await aberto()
	await quadros(40)
	await foto("tiburcio")
	await apertar("Perguntar quem está ganhando")
	conferir("a pesquisa mostra dez respostas", vila.painel.get_node("%Texto").text.contains("de 10"))
	await foto("pesquisa")
	await apertar("Voltar")
	await apertar("Registrar o bode")
	conferir("o bode entrou na lista", partida.politica.bode)
	await apertar("Ir embora")
	# Florêncio: a palavra dada.
	await chegar(vila.politica.gente.Florencio, "Florêncio")
	await aberto()
	await quadros(30)
	await foto("florencio_conversa")
	for rodada in 4:  # primeiro a conversa do dia, com qualquer resposta
		if botao("Falar de política") == null:
			vila.painel.get_node("%Opcoes").get_child(0).pressed.emit()
			await quadros(4)
	await apertar("Falar de política")
	await foto("florencio_politica")
	await apertar("Dar a sua palavra")
	conferir("o apoio ficou guardado", partida.politica.apoio == "Florencio")
	await apertar("Ir embora")
	await retrato("cartazes_na_rua", Vector3(1.0, 1.9, 16.5), Vector3(-1.2, 1.7, 0))
	# Juca: pedir os votos dos devedores.
	vila.prosa.solta("Juca", vila.textos.prosa.Juca[0])
	await apertar("Falar da eleição")
	await foto("juca_votos")
	await apertar("Comprar os votos")
	conferir("comprar gasta 18 moedas e a vez de hoje", "voto:Juca" in partida.feito_hoje and botao("Comprar os votos") == null)
	await apertar("Falar de outra coisa")
	await apertar("Ir embora")
	# A Câmara: a lista e o discurso.
	await ir_a_camara()
	await foto("camara_painel")
	await apertar("Ver a lista")
	await foto("camara_lista")
	await apertar("Voltar")
	await apertar("Subir no caixote")
	await foto("palanque_temas")
	await apertar("O progresso")
	conferir("ele sobe no caixote", await esperar(func() -> bool: return botao("Seguir") != null))
	await retrato("discurso", vila.politica.poder.CAIXOTE + Vector3(2.4, 2.0, 3.4), vila.politica.poder.CAIXOTE + Vector3(0, 1.2, 0))
	await apertar("Seguir")
	await apertar("Ir embora")
	conferir("o controle volta", vila.jogador.ativo and not vila.conversando)


func votacao() -> void:
	partida.dinheiro = 200
	partida.dia = 10
	partida.politica.proxima = 10
	if partida.politica.pontos.is_empty():
		Regras.abrir_campanha(partida)
		Regras.apoiar("Florencio", partida)
	for bloco: String in Regras.JURADOS:
		Regras.mudar(bloco, "Florencio", 25, partida)
	partida.atendidos_hoje = 0
	await abrir_a_vila()
	await ir_a_camara()
	await foto("dia_da_votacao")
	await apertar("Votar")
	await foto("o_voto")
	await apertar("Votar em Coronel Florêncio")
	await apertar("Apurar os votos")
	var quadro: Control = vila.politica.quadro
	conferir("a lousa aparece", quadro.visible)
	await quadros(300)
	await foto("apuracao_no_meio")
	quadro.terminar()
	await foto("apuracao_fim")
	conferir("os riscos batem com os votos", quadro.ate_agora("Florencio") == partida.politica.ultima.votos.Florencio)
	quadro.hide()
	quadro.acabou.emit()
	await aberto()
	await foto("discurso_da_vitoria")
	while botao("Seguir"):
		await apertar("Seguir")
	conferir("Florêncio governa, com presente e obra", partida.politica.governo == "Florencio" and "jornal_emoldurado" in partida.itens and vila.politica.poder.obra.get_child_count() > 2)
	conferir("e o controle volta", vila.jogador.ativo and not vila.conversando)


func governos() -> void:
	partida.politica.pontos = {}
	partida.politica.proxima = 40
	partida.dia = 13
	for quem: String in Regras.GOVERNOS:
		partida.politica.governo = quem
		partida.politica.desde = 12
		await abrir_a_vila()
		conferir("com %s, a rua fala diferente" % quem, vila.get_node("Moradores/Zefa").frase == vila.politica.textos.vidas[quem].Zefa.rua or partida.honra <= -15)
		var obra: Vector3 = Lugares.PODER.obra.centro
		await retrato("obra_" + quem, obra + Vector3(-5.5, 3.0, 8.0), obra + Vector3(0, 1.5, 0))
		var juca: Node3D = vila.get_node("Moradores/Juca")
		await retrato("juca_" + quem, juca.to_global(Vector3(0.6, 1.6, 2.4)), juca.to_global(Vector3(0, 1.1, 0)))
		if quem in ["Honorio", "Florencio"]:
			await retrato("rua_" + quem, Vector3(1.2, 2.2, -10.5), Vector3(-2.2, 1.6, -20))
		await ir_a_camara()
		await foto("governa_" + quem)
		await apertar("Ir embora")
	for id: String in Lugares.CASAS_GRANDES:
		var casa: Node3D = vila.politica.poder.get_node("Casa" + id)
		partida.cidade = {"Teodorico": 1, "Hermengarda": 2, "Florencio": 3}[id]
		await retrato("casa_" + id, casa.to_global(Vector3(3, 3.2, 11.5)), casa.to_global(Vector3(0, 1.8, 2)))
	partida.cidade = 0
	partida.mapa_visto.fill(1)
	vila.mapa_grande.abrir()
	await foto("mapa_grande")
	vila.mapa_grande.fechar()


func complo() -> void:
	partida.politica.governo = "Honorio"
	partida.politica.complo.forca = 40.0
	partida.politica.complo.fase = 25
	partida.intimidade.merge({"Honorio": -50, "Teodorico": -60, "Hermengarda": -30}, true)
	partida.atendidos_hoje = partida.vagas
	await abrir_a_vila()
	await quadros(30)
	conferir("de noite os coronéis somem da rua e a janela acende", vila.politica.poder.luz.visible and not vila.politica.gente.Teodorico.visible)
	var janela: Node3D = vila.politica.poder.janela
	await retrato("janela_acesa", janela.global_position + Vector3(3.4, 2.2, 5.0), janela.global_position + Vector3(-1, 1.8, 0))
	partida.pontos.animais = 5000
	partida.politica.complo.provas = 1
	vila.jogador.global_position = janela.global_position + Vector3(0.6, 0.05, 0)
	await quadros(8)
	conferir("a janela chama", vila.alvo_perto().get("dica", "").contains("Escutar"))
	vila.politica.abrir_janela()
	await foto("janela")
	partida.urna.seed = 3
	await apertar("Acalmar o cachorro")
	if partida.politica.complo.provas == 2:
		await foto("escutou")
	while botao("Seguir"):
		await apertar("Seguir")
	if vila.painel.visible:
		await apertar("Ir embora")
	partida.politica.complo.provas = 2
	await ir_a_camara()
	await apertar("Ler em voz alta")
	await foto("denuncia")
	await apertar("Seguir")
	conferir("o complô acaba", partida.politica.complo.forca == 0.0 and "complo_desfeito" in partida.marcas)


func juri() -> void:
	for ganha: bool in [true, false]:
		partida.atendidos_hoje = 0
		partida.politica.complo.forca = 100.0
		partida.politica.complo.fase = 100
		partida.politica.complo.juri = partida.dia
		partida.intimidade.merge({"Honorio": -50, "Teodorico": -60}, true)
		for quem: String in Regras.JURADOS:
			partida.intimidade[quem] = 90 if ganha else -100
		partida.honra = 80 if ganha else -80
		partida.acertos = 9
		partida.tratados = 10
		await abrir_a_vila()
		await ir_a_camara()
		await foto("juri_porta")
		await apertar("Entrar na sala do júri")
		while botao("Seguir"):
			await apertar("Seguir")
		await foto("juri_argumentos")
		await apertar("Abrir o caderno")
		await apertar("Seguir")
		await apertar("Seguir")
		await apertar("Fazer o júri rir")
		await apertar("Seguir")
		await apertar("Seguir")
		await foto("juri_votos")
		await apertar("Seguir")
		await foto("juri_fim_%s" % ("livre" if ganha else "preso"))
		conferir("o veredito é o esperado", ("complo_desfeito" if ganha else "complo_venceu") in partida.marcas)
		if ganha:
			await apertar("Sair pela porta")
			conferir("e ele sai andando", vila.jogador.ativo and not vila.perigo.encerrado)
		else:
			var dia: int = partida.dia
			await apertar("Estender os pulsos")
			conferir("condenado dorme na cadeia", vila.perigo.encerrado and await esperar(func() -> bool: return partida.dia == dia + 1, 1200))
			await quadros(30)
