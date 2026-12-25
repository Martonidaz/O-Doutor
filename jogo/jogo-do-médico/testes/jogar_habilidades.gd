extends SceneTree
# Joga as habilidades com a vila montada: a árvore no menu, o fôlego, a comida, a água, o jeito de receitar e a bancada.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar_habilidades.gd
# Com FOTOS=/pasta e uma janela, guarda uma imagem de cada tela.

const LIMITE := 900

var falhas := 0
var partida: Node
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
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("FOTOS"), nome])


func livre() -> bool:
	return jogador.ativo and not vila.conversando


func botao_com(texto: String, onde: Node) -> Button:
	for botao: Button in onde.find_children("*", "Button", true, false):
		if botao.is_visible_in_tree() and texto in botao.text:
			return botao
	return null


func jogar() -> void:
	await process_frame
	partida = root.get_node("Partida")
	partida.arquivo = "user://teste_habilidades/partida.save"
	partida.acasos_ligados = false
	partida.vida_ligada = false
	partida.comecar()
	partida.historia_ligada = false
	partida.casos_ligados = false
	partida.dado.seed = 7
	partida.dinheiro = 50
	change_scene_to_file("res://vila/vila.tscn")
	await scene_changed
	vila = current_scene
	jogador = vila.jogador
	await quadros(20)
	await testar_folego()
	await testar_arvore()
	await testar_receita()
	await testar_casa()
	await testar_porta()
	await testar_porteira()
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func testar_folego() -> void:
	Input.action_press("frente")
	Input.action_press("correr")
	await quadros(120)
	conferir("correr gasta o fôlego, e o fio aparece", partida.folego < 0.95 and vila.sustento.fio.visible)
	await foto("folego")
	partida.folego = 0.01
	await quadros(30)
	conferir("sem fôlego, ele anda", jogador.exausto and Vector2(jogador.velocity.x, jogador.velocity.z).length() < 6.0)
	conferir("e aprende vigor", partida.pontos.vigor == 1)
	await quadros(60)
	conferir("com o botão apertado, continua andando", jogador.exausto)
	Input.action_release("correr")
	await quadros(180)
	conferir("andando, o fôlego volta", not jogador.exausto and partida.folego > 0.3)
	Input.action_release("frente")
	await quadros(300)
	conferir("cheio, o fio some", not vila.sustento.fio.visible)


func testar_arvore() -> void:
	partida.pontos.merge({"oratoria": 14, "medicina": 34, "prescrever": 12, "vigor": 5, "alquimia": 100}, true)
	partida.fome = 74
	var menu: Control = vila.get_node("Interface/Menu")
	menu.alternar()
	await foto("menu")
	menu.get_node("%AbrirHabilidades").pressed.emit()
	var arvore: Control = menu.get_node("%Arvore")
	conferir("a árvore tem um botão por ramo", arvore.botoes.size() == partida.HABILIDADES.size())
	for ramo: String in partida.HABILIDADES:
		arvore.botoes[ramo].grab_focus()
		await process_frame
		conferir("%s: o painel cabe na tela" % ramo, arvore.escolhido == ramo and arvore.size.y <= root.get_visible_rect().size.y)
	conferir("no topo não há próximo nível", not "No nível" in arvore.descrever("alquimia"))
	arvore.botoes.prescrever.grab_focus()
	await foto("arvore")
	arvore.voltar.pressed.emit()
	menu.alternar()
	conferir("fechar devolve o jogo", not paused)


func testar_receita() -> void:
	partida.pontos.medicina = 60
	partida.pontos.prescrever = 30
	vila.abrir_consulta()
	await esperar(func() -> bool: return vila.lugar_da_consulta.get_child_count() > 0)
	await quadros(30)
	var tela: Control = vila.lugar_da_consulta.get_child(0)
	tela.caminho_do_diario = "user://teste_habilidades/diario.jsonl"
	tela.paciente = {"doenca": "maleita", "sinais": {"calafrio": true, "barriga": false, "tosse": false, "gengiva": false, "baco": true, "pulmao": false}}
	tela.respostas = {}
	tela.ver_de_longe()
	conferir("com medicina 4, um sinal aparece sozinho", tela.respostas == {"calafrio": true} and tela.perguntas_feitas == 0)
	tela.mostrar_remedios()
	var jeito := botao_com("Jeito de receitar", tela)
	var vistos: Array[String] = []
	for i in 4:
		vistos.append(tela.jeito)
		jeito.pressed.emit()
	conferir("os quatro jeitos passam em roda", vistos == (["simples", "graca", "explicar", "caro"] as Array[String]) and tela.jeito == "simples")
	jeito.pressed.emit()
	conferir("o botão diz o jeito", "de graça" in jeito.text)
	await foto("receitar")
	botao_com("Quinino", tela).pressed.emit()
	await process_frame
	conferir("a escolha vai para o caso", partida.pendentes[-1].jeito == "graca" and partida.pontos.carisma > 0)
	await esperar(func() -> bool:
		vila.get_node("Encenacao").pular() if vila.get_node("Encenacao").has_method("pular") else null
		return tela.visible)
	tela.recomecar.pressed.emit()
	conferir("a consulta fecha", await esperar(livre))


func testar_casa() -> void:
	partida.atendidos_hoje = partida.vagas
	partida.sede = 80
	partida.fome = 80
	jogador.global_position = vila.sustento.fogao.global_position
	await quadros(5)
	conferir("perto do fogão dá para comer", vila.alvo_perto().get("dica", "") == vila.sustento.textos.comer)
	await foto("casa")
	var moedas: int = partida.dinheiro
	await vila.alvo_perto().acao.call()
	conferir("comer custa uma moeda e tira 60 de fome", partida.fome == 20 and partida.dinheiro == moedas - 1 and livre())
	jogador.global_position = vila.sustento.pote.global_position
	await quadros(5)
	conferir("perto do pote dá para beber", vila.alvo_perto().get("dica", "") == vila.sustento.textos.beber)
	await vila.alvo_perto().acao.call()
	conferir("a água do pote é de graça", partida.sede == 0 and partida.dinheiro == moedas - 1)

	partida.mala.venenos = 1
	partida.doente = "pneumonia"
	vila.abrir_bancada()
	await foto("bancada")
	botao_com("Veneno...", vila.painel).pressed.emit()
	await process_frame
	botao_com("para os ratos", vila.painel).pressed.emit()
	await process_frame
	conferir("vender o veneno esvazia o vidro", partida.mala.venenos == 0 and botao_com("para os ratos", vila.painel).disabled)
	botao_com("Voltar para a bancada", vila.painel).pressed.emit()
	botao_com("sua própria doença", vila.painel).pressed.emit()
	conferir("tomar o remédio cura", partida.doente == "")
	vila.fechar_painel()

	partida.sede = 60
	var acude: Vector3 = vila.get_node("Mapa").arredores.agua.global_position
	jogador.global_position = Vector3(acude.x, 0.1, acude.z)
	await quadros(5)
	conferir("com sede, dá para beber do açude", vila.alvo_perto().get("dica", "") == vila.sustento.textos.beber_do_acude)
	vila.alvo_perto().acao.call()
	conferir("e a sede passa", partida.sede == 0)


func testar_porta() -> void:
	partida.pontos.intimidacao = 100
	partida.pontos.vigor = 100
	partida.honra = -100
	partida.fama = 50
	var id: String = vila.moradas.portas.keys()[0]
	vila.abrir_painel()
	vila.moradas.receber(id)
	var grosso := botao_com("Engrossar a voz", vila.painel)
	conferir("a porta fechada deixa engrossar a voz", grosso != null and "95%" in grosso.text)
	await foto("porta")
	grosso.pressed.emit()
	conferir("a pessoa não esquece", partida.intimidade[id] < 0 and "pediu:" + id in partida.feito_hoje)
	vila.moradas.receber(id)
	conferir("uma tentativa por dia", botao_com("Engrossar a voz", vila.painel).disabled)


func testar_porteira() -> void:
	vila.fechar_painel()
	partida.fama = 64
	partida.pontos.oratoria = 100
	partida.cidades_abertas = 1
	vila.pedir_passagem(2)
	conferir("a segunda porteira não abre antes da primeira", botao_com("Mandar abrir", vila.painel).disabled)
	for i in 30:
		partida.feito_hoje.erase("porteira")
		vila.pedir_passagem(1)
		await process_frame
		if i == 0:
			await foto("porteira")
		botao_com("doente esperando", vila.painel).pressed.emit()
		await process_frame
		if partida.cidades_abertas == 2:
			break
	conferir("o guarda levanta a cancela na hora", vila.get_node("Mapa").cancelas[0].rotation.z > 1.0)
	vila.fechar_painel()
	conferir("e o jogo segue", livre())
	var menu: Control = vila.get_node("Interface/Menu")
	partida.tratados = 10
	partida.acertos = 7
	menu.alternar()
	conferir("o menu conta os acertos", "7 de 10" in menu.get_node("%Situacao").text)
	await foto("menu2")
	menu.alternar()
