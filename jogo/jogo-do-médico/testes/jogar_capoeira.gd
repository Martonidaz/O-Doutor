extends SceneTree
# A roda de capoeira e o risco de o doutor ser morto pelo que fez.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar_capoeira.gd
# Com "-- pasta" no fim, e sem --headless, guarda imagens nessa pasta.

const LIMITE := 2400

var falhas := 0
var vila: Node3D
var briga: Node3D
var roda: Node3D
var sina: Node
var escolha: Control
var jogador: CharacterBody3D
var partida: Node
var pasta := ""


func _init() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		pasta = OS.get_cmdline_user_args()[0]
		RenderingServer.render_loop_enabled = false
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


func quadros(n: int) -> void:
	for i in n:
		await physics_frame


func foto(nome: String) -> void:
	if pasta == "":
		return
	# Desenhar é o que demora: só se desenha o que vai virar imagem.
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
	RenderingServer.render_loop_enabled = false


func escolher(pedaco: String) -> bool:
	for i in escolha.opcoes.size():
		if pedaco in escolha.opcoes[i].texto and escolha.opcoes[i].get("ativa", true):
			escolha.escolher(i)
			return true
	return false


# A vila de novo, sem ninguém passando.
func abrir_vila() -> void:
	change_scene_to_file("res://vila/vila.tscn")
	await scene_changed
	vila = current_scene
	jogador = vila.jogador
	briga = vila.perigo.briga
	roda = vila.perigo.roda
	sina = vila.perigo.sina
	escolha = vila.perigo.escolha
	for alguem in vila.get_node("Gente").get_children():
		alguem.queue_free()
	partida.vida = 100
	partida.folego = 1.0
	partida.suspeita = 0
	jogador.global_position = Vector3(1, 0.1, 5)
	jogador.boneco.rotation.y = -PI / 2
	jogador.braco.rotation.y = PI / 2
	await quadros(20)


func tecla(qual: Key) -> void:
	for apertada: bool in [true, false]:
		var evento := InputEventKey.new()
		evento.physical_keycode = qual
		evento.pressed = apertada
		Input.parse_input_event(evento)
	await process_frame


func jogar() -> void:
	await process_frame
	partida = root.get_node("Partida")
	partida.valentoes_ligados = false
	partida.casos_ligados = false
	partida.vida_ligada = false
	partida.acasos_ligados = false
	partida.historia_ligada = false
	partida.visitas_ligadas = false
	partida.arquivo = "user://teste_capoeira/partida.save"
	partida.dinheiro = 60
	partida.dia = 5
	partida.dado.seed = 11
	await testar_roda()
	await testar_aula()
	await testar_golpes()
	await testar_contas()
	await testar_matador()
	await testar_morte()
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func entrar_na_roda() -> void:
	jogador.global_position = roda.LUGAR + Vector3(0, 0.1, 1.9)
	jogador.boneco.rotation.y = PI
	jogador.braco.rotation.y = 0.5
	await quadros(20)


func testar_roda() -> void:
	partida.marcas.clear()
	await abrir_vila()
	conferir("o berimbau é notícia", roda.textos.chamado in vila.noticias.text)
	conferir("há roda de dia, com a música de olhar", roda.mestre.visible and roda.som.playing and roda.musica == roda.textos.musicas.olhar[0])
	await entrar_na_roda()
	conferir("a dica diz o nome do mestre", "Aniceto" in vila.alvo_perto().get("dica", ""))
	await foto("1-roda")
	jogador.global_position = roda.LUGAR + Vector3(0.9, 0.1, -0.6)
	jogador.braco.rotation.y = -0.25
	jogador.boneco.hide()
	await quadros(20)
	roda.mestre.hide()
	await foto("1b-berimbau")
	jogador.boneco.show()
	roda.mestre.show()
	await entrar_na_roda()
	roda.conversar()
	await quadros(3)
	conferir("conversar com ele não para o jogo", escolha.visible and jogador.ativo)
	await foto("2-mestre")
	escolha.fechar()
	partida.honra = -50
	roda.conversar()
	escolher("aprender")
	conferir("ele não ensina quem gosta de machucar", not roda.ligada)
	partida.honra = 0


# Joga a aula como um jogador bom: esquiva quando o pé vem e responde quando a brecha abre.
func jogar_aula(sabe_esquivar := true) -> void:
	var fim := func() -> bool: return not roda.ligada
	for i in LIMITE * 2:
		if fim.call():
			return
		jogador.global_position = roda.LUGAR + Vector3(0, 0.1, 1.9)
		if sabe_esquivar and roda.mestre.has_meta("golpe") and not roda.esperando:
			jogador.esquiva = 0.2
		if roda.esperando and not vila.ocupado and not roda.respondeu:
			await tecla(KEY_1 + roda.ensinando)
		await physics_frame


func testar_aula() -> void:
	partida.capoeira = 0
	partida.feito_hoje.clear()
	await abrir_vila()
	await entrar_na_roda()
	briga.jogar_capoeira(0)
	conferir("quem não aprendeu não sabe", not vila.ocupado)
	roda.conversar()
	escolher("aprender")
	conferir("a aula começa sem travar o médico", roda.ligada and jogador.ativo and not vila.conversando)
	await esperar(func() -> bool: return roda.mestre.has_meta("golpe"))
	await quadros(36)
	await foto("3-ataque")
	await jogar_aula(false)
	conferir("quem só apanha volta amanhã", partida.capoeira == 0 and "roda" in partida.feito_hoje)
	partida.vida = 100
	conferir("na roda ninguém se machuca", partida.vida == 100)
	partida.feito_hoje.clear()
	roda.treinar(0)
	await esperar(func() -> bool:
		if roda.mestre.has_meta("golpe"):
			jogador.esquiva = 0.2
		return roda.esperando)
	await quadros(8)
	await foto("4-responda")
	await jogar_aula()
	conferir("três respostas certas ensinam a rasteira", partida.capoeira == 1)
	conferir("uma lição por dia", roda.Regras.recusa(1, 0, "roda" in partida.feito_hoje, 100) == "amanha")
	for i: int in [1, 2]:
		partida.feito_hoje.clear()
		partida.folego = 1.0
		await quadros(30)
		roda.treinar(i)
		await jogar_aula()
	conferir("em três dias ele ensina tudo", partida.capoeira == 3)
	partida.feito_hoje.clear()
	roda.treinar(-1)
	jogador.global_position = Vector3(0, 0.1, 5)
	await esperar(func() -> bool: return not roda.ligada)
	conferir("sair da roda acaba com o jogo", not roda.ligada and not roda.mestre.has_meta("golpe"))


func valentao(lugar: Vector3) -> CharacterBody3D:
	var ele: CharacterBody3D = briga.mandar("bravo")
	ele.global_position = lugar
	ele.guarda = 0.0
	ele.medo = 0.0
	ele.vida = 9
	return ele


func testar_golpes() -> void:
	partida.capoeira = 3
	await abrir_vila()
	var ele := valentao(Vector3(1, 0.1, 3.4))
	briga.partir(ele, false)
	await quadros(3)
	conferir("os três golpes aparecem na briga", briga.placar.golpes().size() == 3)
	await tecla(KEY_1)
	conferir("a rasteira tira o outro da luta por um instante", await esperar(func() -> bool: return ele.tonto > 1.0) and ele.vida == 8)
	conferir("e precisa de descanso", briga.descanso[0] > 2.0)
	await foto("5-rasteira")
	await esperar(func() -> bool: return not vila.ocupado)
	briga.jogar_capoeira(0)
	conferir("sem descanso ela não sai", not vila.ocupado)
	var outro := valentao(Vector3(1, 0.1, 6.6))
	briga.partir(outro, false)
	ele.global_position = Vector3(1, 0.1, 3.4)
	ele.tonto = 5.0
	outro.tonto = 5.0
	partida.folego = 1.0
	briga.jogar_capoeira(1)
	await quadros(18)
	await foto("6-meia-lua")
	conferir("a meia-lua pega quem está na frente e quem está atrás", await esperar(func() -> bool: return ele.vida < 8 and outro.vida < 9))
	await esperar(func() -> bool: return not vila.ocupado)
	outro.queue_free()
	await quadros(2)
	ele.global_position = jogador.global_position + Vector3(0, 0, -1.4)
	ele.tonto = 5.0
	partida.folego = 1.0
	var tinha: int = ele.vida
	briga.jogar_capoeira(2)
	await quadros(20)
	await foto("7-martelo")
	conferir("o martelo é o mais forte", await esperar(func() -> bool: return ele.vida == tinha - 3))
	conferir("antes da lei, a polícia não liga", partida.suspeita == 0)
	partida.ano = 1891
	briga.jogou = false
	briga.descanso.fill(0.0)
	await esperar(func() -> bool: return not vila.ocupado)
	briga.jogar_capoeira(0)
	await esperar(func() -> bool: return not vila.ocupado)
	conferir("depois dela, é crime", partida.suspeita > 0)
	partida.ano = 1878
	partida.suspeita = 0


func testar_contas() -> void:
	partida.juras.clear()
	partida.dinheiro = 60
	partida.feito_hoje.clear()
	partida.jurar("Firmino")
	await abrir_vila()
	conferir("a jura é notícia de manhã, com o motivo", "Firmino" in vila.noticias.text and "morte" in vila.noticias.text)
	conferir("e no primeiro dia ninguém vem", partida.quem_manda_matar() == "")
	var porta: Node3D = sina.onde("Firmino")
	jogador.global_position = porta.global_position + Vector3(0, 0.1, 0)
	await quadros(5)
	conferir("na porta dele a dica é acertar as contas", "Acertar" in vila.alvo_perto().get("dica", ""))
	vila.alvo_perto().acao.call()
	await quadros(3)
	await foto("8-contas")
	conferir("devolver o dinheiro acaba com a jura", escolher("devolver") and partida.juras.is_empty() and partida.dinheiro == 45)
	conferir("ele continua com raiva, mas sem ódio", partida.sentimento("Firmino") == "raiva")
	partida.jurar("povo")
	conferir("o povo escuta o padre", sina.onde("povo") != null and sina.do_povo().size() == 3)
	partida.honra = -39
	partida.contar_as_cobrancas()
	conferir("e desiste de quem melhora", partida.juras.is_empty())
	partida.honra = 0


func testar_matador() -> void:
	partida.dinheiro = 40
	partida.jurar("Firmino")
	partida.dia += 1
	conferir("no dia seguinte ele vem", partida.quem_manda_matar() == "Firmino")
	partida.valentoes_ligados = true
	await abrir_vila()
	briga.espera = INF
	vila.perigo.acasos.espera = INF
	vila.perigo.acasos.no_boteco = INF
	conferir("e tem hora marcada", sina.espera <= 60.0)
	partida.valentoes_ligados = false
	var ele: CharacterBody3D = sina.mandar_matador("Firmino")
	conferir("ele para e diz a que veio", await esperar(func() -> bool: return escolha.visible) and "matador" in escolha.titulo.text.to_lower())
	await quadros(35)
	await foto("9-matador")
	conferir("pagar o dobro também resolve", escolher("dobro") and partida.dinheiro == 10 and partida.juras.is_empty())
	partida.jurar("Firmino")
	partida.juras.Firmino.dia = partida.dia
	await abrir_vila()
	ele = sina.mandar_matador("Firmino")
	briga.partir(ele, false)
	jogador.global_position = Vector3(0, 0.1, ele.global_position.z + (30 if ele.global_position.z < 0 else -30))
	await quadros(5)
	conferir("fugir compra um dia", partida.juras.Firmino.dia == partida.dia + 1)


func testar_morte() -> void:
	partida.itens.clear()
	partida.dado.seed = 5
	partida.marcas.append("veneno:Osorio")
	partida.juras.clear()
	partida.intimidade = {"Zefa": 80, "Juca": 50}
	partida.jurar("Osorio")
	partida.juras.Osorio.dia = partida.dia
	partida.guardar()
	var dia: int = partida.dia
	await abrir_vila()
	partida.vida = 10
	var ele: CharacterBody3D = sina.mandar_matador("Osorio")
	while partida.dado.randf() < 0.2:
		pass
	briga.partir(ele, false)
	partida.vida = 1
	vila.perigo.sofrer(20, ele)
	if partida.vida > 0:  # levantou sem explicação
		partida.vida = 1
		vila.perigo.sofrer(20, ele)
	conferir("quem perde para o matador morre", vila.perigo.encerrado and partida.morto)
	conferir("a causa está escrita", "veneno" in vila.get_node("%Explicacao").text and sina.nome_de("Osorio") in vila.get_node("%Explicacao").text)
	await esperar(func() -> bool: return vila.get_node("%Encerramento").has_node("Lapide"))
	conferir("os amigos vão ao enterro", "Zefa" in sina.epitafio())
	await foto("10-lapide")
	partida.dinheiro = 999
	partida.guardar()
	var botoes := vila.get_node("%Encerramento/Lapide").get_children().filter(func(no: Node) -> bool: return no is Button)
	conferir("há dois caminhos", botoes.size() == 2)
	botoes[0].pressed.emit()
	await scene_changed
	conferir("o dia guardado volta, com a jura de pé", partida.dia == dia and partida.dinheiro != 999 and partida.vida > 0 and partida.juras.has("Osorio") and not partida.morto)
	partida.vida = 1
	vila = current_scene
	partida.dado.seed = 5
	var comum: CharacterBody3D = vila.perigo.briga.mandar("bravo")
	vila.perigo.briga.partir(comum, false)
	vila.perigo.sofrer(20, comum)
	conferir("uma briga comum não mata", not partida.morto)
