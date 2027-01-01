extends SceneTree
# O que a rua apronta: bêbados que atacam ou defendem, briga de bar, ladrão, assalto e emboscada.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar_acasos.gd
# Com "-- pasta" no fim, e sem --headless, guarda imagens nessa pasta.

const LIMITE := 2400

var falhas := 0
var vila: Node3D
var briga: Node3D
var acasos: Node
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


# A vila de novo, sem ninguém passando: só os bêbados, na mesa deles.
func abrir_vila() -> void:
	change_scene_to_file("res://vila/vila.tscn")
	await scene_changed
	vila = current_scene
	jogador = vila.jogador
	briga = vila.perigo.briga
	acasos = vila.perigo.acasos
	escolha = vila.perigo.escolha
	for alguem in vila.get_node("Gente").get_children():
		if alguem.papel != "bebado":
			alguem.queue_free()
	partida.vida = 100
	partida.folego = 1.0
	partida.suspeita = 0
	jogador.global_position = Vector3(1, 0.1, 5)
	jogador.boneco.rotation.y = -PI / 2
	jogador.braco.rotation.y = PI / 2
	await quadros(20)


func bebado(id: String) -> CharacterBody3D:
	for alguem in acasos.bebados:
		if is_instance_valid(alguem) and alguem.quem == id:
			return alguem
	return null


func jogar() -> void:
	await process_frame
	partida = root.get_node("Partida")
	partida.vida_ligada = false
	partida.valentoes_ligados = false
	partida.casos_ligados = false
	partida.acasos_ligados = false
	partida.historia_ligada = false
	partida.visitas_ligadas = false
	partida.arquivo = "user://teste_acasos/partida.save"
	partida.dinheiro = 60
	partida.dia = 5
	partida.dado.seed = 11
	seed(11)
	await testar_mesa()
	await testar_defesa()
	await testar_ataque()
	await testar_bar()
	await testar_rua()
	await testar_ladrao()
	await testar_assalto()
	await testar_emboscada()
	await testar_relogio()
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func testar_mesa() -> void:
	await abrir_vila()
	conferir("três bêbados em volta da mesa", acasos.bebados.size() == 3)
	var ele := bebado("Gaspar")
	ele.global_position = Vector3(-0.6, 0.1, 5)
	await quadros(5)
	conferir("a dica diz o nome", "Gaspar" in vila.perigo.dica(ele))
	await foto("1-mesa")
	vila.perigo.abordar(ele)
	await quadros(3)
	conferir("falar com ele não para o jogo", escolha.visible and jogador.ativo and not vila.conversando)
	await foto("2-bebado")
	conferir("uma dose custa uma moeda e compra afeto", escolher("Pagar") and partida.dinheiro == 59 and partida.afinidade("Gaspar") > 0)
	vila.perigo.abordar(ele)
	conferir("mas só uma por dia", not escolher("dose"))
	escolha.fechar()
	ele.estado = "passear"


func testar_defesa() -> void:
	partida.intimidade.Gaspar = 100
	partida.intimidade.Ze = 100
	await abrir_vila()
	var ele: CharacterBody3D = briga.mandar("bravo")
	ele.global_position = Vector3(1, 0.1, 2)
	ele.vida = 6
	ele.guarda = 0.0
	briga.partir(ele, false)
	for i in 20:  # cinco vezes em cem, nem o compadre levanta
		if bebado("Gaspar").has_meta("aliado") and bebado("Ze") != null:
			break
		acasos.tomar_partido()
	var amigo := bebado("Gaspar")
	conferir("o compadre compra a briga do médico", amigo.has_meta("aliado") and amigo.rival == ele)
	conferir("e Zé se levanta da mesa", bebado("Ze") != null and not vila.cultura.ze.visible)
	conferir("quem não conhece o médico só olha", not bebado("Deodato").brigando)
	amigo.global_position = Vector3(0, 0.1, 2)
	jogador.global_position = Vector3(1, 0.1, 6)
	conferir("ele bate em quem ataca", await esperar(func() -> bool: return ele.vida < 6))
	await foto("3-defende")
	conferir("e isso não é culpa do médico", partida.suspeita == 0 and partida.honra == 0)
	partida.vida = 1000
	conferir("até derrubar", await esperar(func() -> bool:
		partida.vida = 100
		return ele.estado == "caido"))
	conferir("quem decide o fim ainda é o médico", await esperar(func() -> bool: return escolha.visible))
	escolher("mão")
	await quadros(5)
	conferir("depois eles voltam a beber", not amigo.brigando and vila.cultura.ze.visible)
	partida.intimidade.clear()


func testar_ataque() -> void:
	partida.valentoes_ligados = true
	partida.intimidade.Deodato = -100
	partida.feito_hoje.clear()
	await abrir_vila()
	acasos.no_boteco = INF
	acasos.espera = INF
	briga.espera = INF
	var ele := bebado("Deodato")
	for i in 20:
		if ele.cobrando or ele.brigando:
			break
		partida.feito_hoje.clear()
		acasos.reparar(ele)
	conferir("o bêbado que não gosta do médico vem tirar satisfação", ele.cobrando)
	conferir("e reclama na cara dele", await esperar(func() -> bool: return escolha.visible) and "Deodato" in escolha.titulo.text)
	await quadros(35)
	await foto("4-ataca")
	escolher("Brigar")
	ele.guarda = 0.0
	ele.medo = 0.0
	ele.vida = 1
	ele.apanhar(Vector3.ZERO)
	await esperar(func() -> bool: return escolha.visible)
	var antes: int = partida.afinidade("Deodato")
	escolher("cuidar")
	await esperar(func() -> bool: return partida.afinidade("Deodato") > antes)
	conferir("cuidar dele depois amolece um pouco", partida.afinidade("Deodato") > antes)
	await quadros(260)
	conferir("ele levanta e continua sendo quem é", ele.papel == "bebado" and ele.estado == "passear" and not ele.brigando)
	partida.valentoes_ligados = false
	partida.acasos_ligados = false
	partida.intimidade.clear()


func testar_bar() -> void:
	await abrir_vila()
	partida.honra = 0
	acasos.briga_de_bar()
	var dois: Array = acasos.bebados.filter(func(alguem: Node) -> bool: return alguem.brigando)
	conferir("dois se pegam no boteco", dois.size() == 2 and dois[0].rival == dois[1] and briga.adversario() == null)
	conferir("e o médico pode entrar ou não", escolha.visible and escolha.opcoes.size() == 4)
	await quadros(70)
	await foto("5-bar")
	escolha.fechar()
	conferir("sozinhos, um derruba o outro", await esperar(func() -> bool: return dois.any(func(alguem: Node) -> bool: return alguem.estado == "caido")))
	await quadros(3)
	conferir("quem caiu precisa de médico", escolher("cuidar"))
	conferir("cuidar rende honra", await esperar(func() -> bool: return partida.honra == 4))
	conferir("e a polícia não tem nada com isso", partida.suspeita == 0)

	await abrir_vila()
	acasos.briga_de_bar()
	dois = acasos.bebados.filter(func(alguem: Node) -> bool: return alguem.brigando)
	acasos.apartar(dois[0], dois[1], 100)
	conferir("quem aparta bem ganha os dois", not dois[0].brigando and not dois[1].brigando and partida.afinidade(dois[0].quem) > 0)
	escolha.fechar()
	acasos.brigar_entre(dois[0], dois[1], "")
	acasos.apartar(dois[0], dois[1], 0)
	conferir("quem aparta mal ganha um inimigo", dois.filter(func(alguem: Node) -> bool: return alguem.contra_o_medico()).size() == 1)
	for ele in dois:
		acasos.sossegar(ele)
	escolha.fechar()
	acasos.brigar_entre(dois[0], dois[1], "")
	acasos.ajudar(dois[0], dois[1])
	conferir("quem toma partido briga ao lado de um", dois[0].has_meta("aliado") and dois[1].contra_o_medico() and briga.adversario() == dois[1])


func testar_rua() -> void:
	await abrir_vila()
	acasos.briga_na_rua()
	var dois: Array = vila.perigo.do_papel("valentao")
	conferir("na rua também há briga de desconhecidos", dois.size() == 2 and dois[0].alheia)
	partida.honra = 0
	conferir("ela acaba sem o médico", await esperar(func() -> bool: return dois.any(func(alguem: Node) -> bool: return alguem.estado == "caido")))
	conferir("e não muda nada para ele", partida.honra == 0 and partida.vida == 100)


func testar_ladrao() -> void:
	partida.dinheiro = 60
	await abrir_vila()
	var ladrao: CharacterBody3D = acasos.roubar()
	conferir("o ladrão chega e leva", await esperar(func() -> bool: return partida.dinheiro < 60) and ladrao.levou == 60 - partida.dinheiro)
	await quadros(60)
	conferir("depois corre", ladrao.estado == "fugir" and ladrao.ate_o_medico().length() > 2.0)
	await foto("6-ladrao")
	jogador.global_position = ladrao.global_position + Vector3(0, 0, 1.2)
	await quadros(2)
	conferir("de perto dá para agarrar", vila.perigo.dica(ladrao) != "")
	vila.perigo.abordar(ladrao)
	conferir("e as moedas voltam", partida.dinheiro == 60 and escolha.visible)
	var honra: int = partida.honra
	await quadros(30)
	await foto("7-pego")
	escolher("3 moedas")
	conferir("dar moedas a ladrão é coisa de santo", partida.dinheiro == 57 and partida.honra == honra + 6 and ladrao.papel == "passante")
	ladrao = acasos.roubar()
	await esperar(func() -> bool: return ladrao.levou > 0)
	var ficou: int = partida.dinheiro
	jogador.global_position = Vector3(0, 0.1, ladrao.global_position.z + (40 if ladrao.global_position.z < 0 else -40))
	await quadros(4)
	conferir("quem não corre atrás perde", not is_instance_valid(ladrao) and partida.dinheiro == ficou)


func testar_assalto() -> void:
	partida.dinheiro = 50
	await abrir_vila()
	var ele: CharacterBody3D = acasos.assaltar()
	conferir("o assaltante diz o preço", await esperar(func() -> bool: return escolha.visible) and "20" in escolha.opcoes[0].texto)
	await quadros(35)
	await foto("8-assalto")
	escolher("Entregar")
	conferir("entregar acaba com a conversa", partida.dinheiro == 30 and ele.papel == "passante" and partida.brigas.get("pagou", 0) == 1)


func testar_emboscada() -> void:
	partida.honra = -50
	partida.intimidade.clear()
	await abrir_vila()
	var bando: Array = acasos.emboscar()
	conferir("a emboscada vem em três", bando.size() == 3)
	conferir("um fala por todos", await esperar(func() -> bool: return escolha.visible))
	await quadros(90)
	await foto("9-emboscada")
	escolher("Brigar")
	conferir("e todos brigam", bando.all(func(alguem: Node) -> bool: return alguem.contra_o_medico()))
	for i in 600:
		partida.vida = 100
		await physics_frame
		if bando.filter(func(alguem: Node) -> bool: return alguem.golpe >= 0 and alguem.alvo() == jogador).size() > 1:
			conferir("um golpe de cada vez", false)
			break
	await foto("10-cercado")
	for i in 3:
		bando[i].medo = 0.0
		bando[i].guarda = 0.0
		bando[i].tonto = 0.0
		bando[i].apanhar(Vector3.ZERO, 9, true)
		if i == 0:
			await quadros(60)
			conferir("derrubar um não acaba com os outros", not escolha.visible and bando[1].brigando)
	conferir("cai o último, e aí se decide", await esperar(func() -> bool: return escolha.visible))
	escolher("Dar as costas")
	await quadros(260)
	conferir("todos vão embora", bando.all(func(alguem: Node) -> bool: return alguem.papel == "passante" and alguem.estado != "caido"))
	partida.honra = 0


func testar_relogio() -> void:
	partida.feito_hoje.clear()
	partida.valentoes_ligados = true
	await abrir_vila()
	briga.espera = INF
	acasos.no_boteco = INF
	conferir("há um acaso marcado para hoje", acasos.espera > 0 and acasos.espera <= 120.0)
	acasos.espera = 0.05
	conferir("e ele acontece", await esperar(func() -> bool: return partida.feito_hoje.count("acaso") == 1))
	for i in 7:
		acasos.acontecer("briga")
	conferir("no máximo cinco por dia", partida.feito_hoje.count("acaso") == 5 and acasos.espera == INF)
	partida.valentoes_ligados = false
	partida.acasos_ligados = false
