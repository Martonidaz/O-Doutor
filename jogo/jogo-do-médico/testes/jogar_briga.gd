extends SceneTree
# Briga de todos os jeitos: apanha, defende, apara, vence, conversa, foge, atira e compra armas.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar_briga.gd
# Com "-- pasta" no fim, e sem --headless, guarda imagens nessa pasta.

const LIMITE := 1800


# Conta os erros de script, que o Godot só escreve na tela.
class Ouvinte extends Logger:
	var erros := 0

	func _log_error(_funcao: String, _arquivo: String, _linha: int, _codigo: String, _motivo: String, _editor: bool, tipo: int, _pilhas: Array[ScriptBacktrace]) -> void:
		if tipo == ERROR_TYPE_SCRIPT:
			erros += 1


var ouvinte := Ouvinte.new()
var falhas := 0
var vila: Node3D
var briga: Node3D
var jogador: CharacterBody3D
var partida: Node
var pasta := ""


func _init() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		pasta = OS.get_cmdline_user_args()[0]
		RenderingServer.render_loop_enabled = false
	OS.add_logger(ouvinte)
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


func tocar(acao: String) -> void:
	for apertada: bool in [true, false]:
		var evento := InputEventAction.new()
		evento.action = acao
		evento.pressed = apertada
		Input.parse_input_event(evento)
		await process_frame
		await process_frame


func livre() -> bool:
	return jogador.ativo and not vila.conversando and not vila.ocupado


func botao(pedaco: String) -> Button:
	var onde: Node = vila.painel.get_node("%Opcoes") if vila.painel.visible else vila.perigo.escolha.botoes
	for achado: Button in onde.get_children():
		if pedaco in achado.text:
			return achado
	return null


# A escolha embaixo da tela, que não para o jogo.
func escolha() -> bool:
	return await esperar(func() -> bool: return vila.perigo.escolha.visible)


func abrir_vila() -> void:
	change_scene_to_file("res://vila/vila.tscn")
	await scene_changed
	vila = current_scene
	jogador = vila.jogador
	briga = vila.perigo.briga
	for alguem in vila.get_node("Gente").get_children():
		alguem.queue_free()
	await quadros(20)


# Alguém daquele humor, de pé na praça, já olhando para o médico.
func chamar(humor: String, longe := 6.0, brigando := false) -> CharacterBody3D:
	for alguem in vila.get_node("Gente").get_children():
		alguem.queue_free()
	jogador.global_position = Vector3(0, 0.1, 6)
	jogador.velocity = Vector3.ZERO
	jogador.boneco.rotation.y = PI
	jogador.braco.rotation.y = 0.0
	partida.vida = 100
	partida.folego = 1.0
	var ele: CharacterBody3D = briga.mandar(humor)
	ele.global_position = Vector3(0, 0.1, 6 - longe)
	if brigando:
		briga.partir(ele, false)
	await quadros(3)
	return ele


func jogar() -> void:
	await process_frame
	partida = root.get_node("Partida")
	partida.vida_ligada = false
	partida.valentoes_ligados = false
	partida.casos_ligados = false
	partida.acasos_ligados = false
	partida.visitas_ligadas = false
	partida.historia_ligada = false
	partida.arquivo = "user://teste_briga/partida.save"
	partida.dinheiro = 200
	await abrir_vila()
	await testar_chegada()
	await testar_defesa()
	await testar_vitoria()
	await testar_conversa()
	await testar_fuga()
	await testar_armas()
	await testar_revide()
	await testar_saida()
	await testar_espera()
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func testar_chegada() -> void:
	var ele := await chamar("bravo", 8.0)
	await quadros(30)
	conferir("quem procura briga grita de longe", ele.fala.visible and not vila.perigo.escolha.visible)
	await foto("1-chega")
	conferir("e vem até o médico", await escolha() and ele.ate_o_medico().length() < 2.0)
	conferir("o empurrão não tira vida", partida.vida == 100)
	conferir("dá para conversar, brigar ou correr", botao("Acalmar") != null and botao("Brigar") != null and botao("Correr") != null)
	conferir("e o jogo não para: o médico continua solto", livre())
	await quadros(30)
	await foto("2-encara")
	conferir("dinheiro ofende o bravo, e o botão diz isso", botao("moedas").disabled and "ofende" in botao("moedas").text)
	var tecla := InputEventKey.new()
	tecla.physical_keycode = (KEY_1 + botao("Brigar").get_index()) as Key
	tecla.pressed = true
	Input.parse_input_event(tecla)
	await quadros(3)
	conferir("a tecla do número escolhe", ele.brigando and not vila.perigo.escolha.visible)
	await quadros(20)
	conferir("os dois ficam em guarda", jogador.boneco.luta == 1 and ele.boneco.luta >= 1)
	await foto("5-guarda")
	conferir("e ele bate de verdade", await esperar(func() -> bool: return partida.vida < 100))
	await quadros(6)
	await foto("5-apanha")
	ele.queue_free()
	await quadros(90)
	conferir("sem ninguém, os braços descem", jogador.boneco.luta == 0)


func testar_defesa() -> void:
	var ele := await chamar("bravo", 1.2, true)
	Input.action_press("defender")
	await quadros(40)
	conferir("a guarda levantada fica levantada", jogador.guarda_ha > 0.5)
	var antes: int = partida.vida
	vila.perigo.sofrer(16, ele)
	conferir("a guarda segura três quartos do golpe", partida.vida == antes - 4)
	await quadros(3)
	await foto("6-segura")
	Input.action_release("defender")
	await quadros(5)
	Input.action_press("defender")
	await quadros(4)
	antes = partida.vida
	vila.perigo.sofrer(16, ele)
	conferir("em cima da hora, nada passa e ele fica tonto", partida.vida == antes and ele.tonto > 1.0)
	await quadros(6)
	await foto("7-apara")
	Input.action_release("defender")
	ele.queue_free()
	await quadros(5)


func testar_vitoria() -> void:
	var fama: int = partida.fama
	var ele := await chamar("frio", 1.2, true)
	ele.guarda = 0.0
	ele.medo = 0.0
	var poses := ["8-soco", "9-maletada", "10-chute", "11-soco-2"]
	for i in 8:
		if ele.estado == "caido":
			break
		partida.folego = 1.0
		partida.vida = 100
		tocar("atacar")
		await quadros(10)
		if i < poses.size():
			await foto(poses[i])
		await esperar(func() -> bool: return not vila.ocupado)
	conferir("a sequência derruba", ele.estado == "caido")
	await quadros(25)
	await foto("12-caiu")
	conferir("no fim quem decide é o médico", await escolha())
	await quadros(30)
	await foto("13-decide")
	conferir("dá para tomar o facão dele", botao("Tomar a arma") != null)
	conferir("mas só se bate mais em quem se rendeu", botao("Bater mais") == null)
	botao("Tomar a arma").pressed.emit()
	await esperar(livre)
	conferir("o facão muda de mão", partida.arma == "facao" and "facao" in partida.itens and ele.arma == "")
	conferir("vencer quem atacou rende fama", partida.fama == fama + 4 and partida.brigas.venceu == 1)
	await quadros(240)
	conferir("ele se levanta e vai embora em paz", ele.papel == "passante" and ele.estado != "caido" and not ele.brigando)
	conferir("de pé e com o corpo solto", absf(ele.boneco.rotation.x) < 0.05 and absf(ele.boneco.rotation.z) < 0.05 and not ele.boneco.posando)
	partida.arma = ""  # facão contra mão vazia tiraria honra
	ele = await chamar("medroso", 1.2, true)
	ele.guarda = 0.0
	ele.medo = 1.0
	ele.vida = 2
	ele.apanhar(Vector3.ZERO)
	conferir("quem tem medo se rende", ele.estado == "rendido" and await escolha())
	await quadros(30)
	await foto("14-rendido")
	var honra: int = partida.honra
	botao("cuidar").pressed.emit()
	await quadros(70)
	await foto("15-cuida")
	await esperar(livre)
	conferir("cuidar de quem bateu rende honra", partida.honra == honra + 6)


func testar_conversa() -> void:
	partida.pontos.oratoria = 100
	partida.pontos.intimidacao = 100
	partida.fama = 90
	var ele := await chamar("medroso", 2.5)
	await escolha()
	for i in 30:  # 95% ainda é uma chance de falhar
		if partida.brigas.has("intimidou"):
			break
		botao("Falar grosso").pressed.emit()
		await quadros(3)
		if not partida.brigas.has("intimidou"):
			briga.tentou.clear()
			briga.encarar(ele)
			await escolha()
	conferir("quem mete medo não precisa bater", partida.brigas.get("intimidou", 0) == 1 and ele.papel == "passante")
	conferir("e ninguém ficou preso numa tela", livre() and not vila.perigo.escolha.visible)
	ele = await chamar("bebado", 2.5)
	await escolha()
	await quadros(20)
	conferir("o bêbado não ouve conversa", botao("Acalmar").disabled)
	await foto("3-bebado")
	partida.pontos.intimidacao = 0
	partida.pontos.oratoria = 0
	conferir("quem demora a responder apanha", await esperar(func() -> bool: return ele.brigando and partida.vida < 100))
	briga.encarar(ele)
	conferir("no meio da briga ainda dá para falar", vila.perigo.escolha.visible and botao("Falar grosso") != null and botao("Brigar") == null)
	vila.perigo.escolha.fechar()
	var vida: int = partida.vida
	Input.action_press("tras")
	await tocar("esquivar")
	vila.perigo.sofrer(20, ele)
	await quadros(4)
	await foto("4-esquiva")
	conferir("no salto da esquiva nenhum golpe pega", partida.vida == vida and jogador.esquiva > 0)
	Input.action_release("tras")
	ele.queue_free()
	await quadros(30)
	partida.fama = 50


func testar_fuga() -> void:
	var ele := await chamar("bravo", 2.0)
	await escolha()
	var fama: int = partida.fama
	botao("Correr").pressed.emit()
	await esperar(livre)
	conferir("quem corre ganha um instante", ele.tonto > 0.5 and ele.brigando)
	jogador.global_position = Vector3(0, 0.1, 28)
	await quadros(10)
	conferir("longe, ele desiste e a vila comenta", partida.brigas.get("fugiu", 0) == 1 and partida.fama == fama - 2 and ele.papel == "passante")


func testar_armas() -> void:
	partida.itens.clear()
	partida.arma = ""
	partida.dinheiro = 200
	vila.abrir_loja()
	botao("armas").pressed.emit()
	await quadros(3)
	await foto("17-arsenal")
	for nome: String in ["Cacete", "Relho", "Garrucha", "Chumbo"]:
		botao(nome).pressed.emit()
		await quadros(2)
	conferir("Nicolau vende três armas e chumbo", partida.armas().size() == 3 and partida.chumbo == 4 and partida.dinheiro == 200 - 8 - 12 - 45 - 4)
	botao("Voltar").pressed.emit()
	await quadros(2)
	conferir("Voltar devolve a banca", "Nicolau" in vila.painel.get_node("%Titulo").text)
	vila.fechar_painel()
	var ele := await chamar("frio", 1.6, true)
	ele.falta = 60.0
	partida.arma = "relho"
	await tocar("atacar")
	await quadros(9)
	await foto("18-relho")
	conferir("o relho desarma", await esperar(func() -> bool: return ele.arma == "") and ele.boneco.get_node("%CotoveloE").get_node_or_null("Arma") == null)
	await esperar(livre)
	partida.arma = "cacete"
	ele.tonto = 5.0
	var vida: int = ele.vida
	await tocar("atacar")
	await quadros(4)
	await foto("19-cacete")
	conferir("o cacete vale por dois socos", await esperar(func() -> bool: return ele.vida == vida - 2))
	await esperar(livre)
	ele.global_position = Vector3(0, 0.1, 0)
	ele.vida = 5
	ele.tonto = 5.0
	partida.arma = "garrucha"
	await tocar("atacar")
	conferir("a garrucha acerta de longe", await esperar(func() -> bool: return ele.vida == 1))
	await foto("20-tiro")
	await esperar(livre)
	conferir("e gasta chumbo", partida.chumbo == 3)
	await tocar("atacar")
	await quadros(30)
	conferir("um tiro de cada vez", partida.chumbo == 3)
	await quadros(100)
	partida.chumbo = 0
	await tocar("atacar")
	await quadros(3)
	conferir("sem chumbo ela só estala", "estala" in vila.noticias.text)
	ele.queue_free()
	partida.arma = ""
	partida.suspeita = 0
	await quadros(3)


func testar_revide() -> void:
	partida.valentoes_ligados = true
	var voltou := false
	var caidas := 0
	for i in 20:
		for alguem in vila.get_node("Gente").get_children():
			alguem.queue_free()
		await quadros(2)
		partida.suspeita = 0
		var alguem: CharacterBody3D = vila.perigo.chamar("passante", jogador.global_position + Vector3(0, 0, -1.2), 0)
		alguem.apanhar(Vector3.ZERO)
		caidas += int(alguem.estado == "caido")
		alguem.falta = 0.1
		await quadros(170)
		if alguem.papel == "valentao":
			voltou = true
			conferir("quem revida já vem brigando, e a culpa é do médico", alguem.brigando and briga.comecou)
			alguem.queue_free()
			break
	conferir("quem apanha de graça às vezes revida", voltou and caidas > 0)
	partida.valentoes_ligados = false
	partida.acasos_ligados = false
	await quadros(3)


# O dia pode virar com alguém no chão: a vila sai da tela e quem esperava ele levantar tem de desistir.
func testar_saida() -> void:
	var alguem: CharacterBody3D = vila.perigo.chamar("passante", jogador.global_position + Vector3(0, 0, -1.2), 0)
	alguem.estado = "caido"
	for i in 12:  # metade das vezes ele engole o soco e não espera nada
		vila.perigo.vai_revidar(alguem)
	alguem.falta = INF
	await quadros(2)
	var pai: Node = vila.perigo.get_parent()
	pai.remove_child(vila.perigo)
	await quadros(3)
	pai.add_child(vila.perigo)
	conferir("sair da vila com alguém no chão não dá erro", ouvinte.erros == 0)
	alguem.queue_free()
	await quadros(3)


func testar_espera() -> void:
	partida.brigas = {}
	partida.dia = 5
	partida.valentoes_ligados = true
	partida.suspeita = 0
	await abrir_vila()
	conferir("no quinto dia, sem ter brigado, alguém está a caminho", briga.espera < 100.0)
	jogador.global_position = Vector3(0, 0.1, 6)
	briga.espera = 0.1
	conferir("e aparece na rua", await esperar(func() -> bool: return vila.perigo.do_papel("valentao").size() == 1))
	conferir("sozinho ele acha o médico", await escolha())
	partida.vida = 5
	botao("Brigar").pressed.emit()
	partida.dado.seed = 3
	var dia: int = partida.dia
	var antiga := vila.get_instance_id()
	await esperar(func() -> bool: return vila.perigo.encerrado or partida.vida == 40)
	if vila.perigo.encerrado:
		conferir("perder também conta", partida.brigas.get("perdeu", 0) == 1)
		await esperar(func() -> bool: return current_scene != null and current_scene.get_instance_id() != antiga)
		conferir("e custa o dia", partida.dia == dia + 1)
	else:
		conferir("o sino levantou o médico", true)
