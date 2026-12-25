extends SceneTree
# Inventa uma receita pelos botões, dá nome, prepara e usa a garrafa numa consulta, das duas maneiras.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar_receitas.gd
# Com janela e "-- pasta", guarda uma foto de cada tela. Com "-- pasta toque", como no celular.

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
	await quadros(3)
	var fim: float = 0.0
	for no: Control in (vila.painel.get_node("%Opcoes").get_children() if vila.painel.visible else []):
		fim = maxf(fim, no.get_global_rect().end.y)
	conferir("%s: tudo cabe na tela (%d de %d)" % [nome, fim, ALTURA], fim <= ALTURA)
	if pasta:
		vila.ceu.poeira.hide()  # sem desenhar entre as fotos, um grão fica parado em cima do chapéu
		RenderingServer.render_loop_enabled = true
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(pasta + "/" + nome + ".png")
		RenderingServer.render_loop_enabled = false  # desenhar só as fotos deixa o teste rápido


func botao(comeco: String, onde: Control = vila.painel) -> Button:
	for no: Button in onde.find_children("*", "Button", true, false):
		if no.is_visible_in_tree() and no.text.trim_prefix("●  ").begins_with(comeco):
			return no
	return null


func apertar(comeco: String, onde: Control = vila.painel) -> void:
	var qual := botao(comeco, onde)
	conferir("há o botão \"%s\"" % comeco, qual != null and not qual.disabled)
	if qual:
		qual.pressed.emit()
	await quadros(2)


func jogar() -> void:
	await process_frame
	partida = root.get_node("Partida")
	partida.vida_ligada = false
	partida.valentoes_ligados = false
	partida.casos_ligados = false
	partida.acasos_ligados = false
	partida.visitas_ligadas = false
	partida.arquivo = "user://teste_receitas/partida.save"
	partida.historia_ligada = false
	partida.dinheiro = 40
	partida.mala.ervas = 3
	for id: String in ["aroeira", "cumaru", "mamona", "trombeta"]:
		partida.conversas[id] = 1
	change_scene_to_file("res://vila/vila.tscn")
	await scene_changed
	vila = current_scene
	await quadros(20)
	var pedidos := OS.get_cmdline_user_args()
	if pedidos:
		pasta = pedidos[0]
		RenderingServer.render_loop_enabled = false
	if "toque" in pedidos:
		root.get_node("Toque/Controles").ligar(true)

	vila.jogador.global_position = vila.casa.get_node("Bancada").global_position
	await quadros(5)
	vila.abrir_bancada()
	await foto("bancada")
	await apertar("Abrir o seu caderno")
	conferir("o caderno começa em branco", vila.painel.get_node("%Texto").text.begins_with("Ainda em branco"))
	await apertar("Voltar à bancada")
	await testar_invencao()
	await testar_consulta()
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func testar_invencao() -> void:
	await apertar("Inventar")
	conferir("sem ingrediente não há mistura", botao("Dar nome").disabled)
	conferir("quem não estudou não reconhece a trombeta", botao("Flor branca") != null and botao("Trombeta") == null)
	await apertar("Água fervida")
	await apertar("Erva da vila")
	conferir("o foco fica no que acabou de ser escolhido", root.gui_get_focus_owner() == botao("Erva da vila"))
	await apertar("Mel")
	conferir("não cabe um terceiro", botao("Sal").disabled)
	await foto("ingredientes")
	await apertar("Dar nome")
	var campo: LineEdit = vila.painel.get_node("%Nome")
	var primeiro := campo.text
	await apertar("Sugerir outro")
	conferir("a sugestão muda", campo.visible and campo.text != primeiro)
	campo.text = ""
	campo.grab_focus()
	campo.edit()
	for letra in "Fôlego Novo em {nome}":
		var tecla := InputEventKey.new()
		tecla.unicode = letra.unicode_at(0)
		tecla.keycode = OS.find_keycode_from_string(letra.to_upper())
		tecla.physical_keycode = tecla.keycode
		tecla.pressed = true
		Input.parse_input_event(tecla)
		await process_frame
	conferir("dá para escrever, e as teclas do jogo não atrapalham (%s)" % campo.text, campo.text == "Fôlego Novo em {nome}" and not paused and partida.dia == 1)
	campo.text = "Fôlego Novo"
	if "toque" in OS.get_cmdline_user_args():
		root.get_node("Toque/Controles").ligar(true)
	await foto("nome")
	await apertar("Guardar no caderno")
	conferir("depois de misturar, abre a página dela", await esperar(func() -> bool: return vila.painel.visible))
	conferir("a garrafa existe e gastou o que devia", partida.receitas[0].garrafas == 1 and partida.mala.ervas == 2 and partida.dinheiro == 38)
	await foto("pagina")
	await apertar("Voltar ao caderno")
	for nome: String in ["Elixir das Sete Virtudes", "Milagre de Bolso", "Tônico do Meu Avô", "Remédio Sem Promessa", "Licor da Serra Dourada"]:
		partida.criar_receita(nome, ["cachaca", "rapadura"]).garrafas = 2
	vila.caderno.abrir()
	await foto("caderno")
	await apertar("Licor da Serra")
	await apertar("Riscar do caderno")
	conferir("riscar pede certeza", partida.receitas.size() == 6)
	await apertar("Riscar mesmo")
	conferir("e aí risca", partida.receitas.size() == 5)
	partida.criar_receita("Licor da Serra Dourada", ["cachaca", "rapadura"]).garrafas = 2
	await apertar("Voltar à bancada")
	conferir("com seis no caderno, não cabe outra", botao("Inventar").disabled)
	await apertar("Sair")
	conferir("sair devolve o controle", vila.jogador.ativo and not vila.conversando)


func testar_consulta() -> void:
	for acao: String in ["tratar", "tonico"]:
		partida.receitas[0].garrafas = 1
		vila.abrir_consulta()
		await esperar(func() -> bool: return vila.lugar_da_consulta.get_child_count() > 0)
		var tela: Control = vila.lugar_da_consulta.get_child(-1)
		tela.caminho_do_diario = "user://teste_receitas/consultas.jsonl"
		tela.paciente.doenca = "pneumonia"
		await quadros(40)
		if acao == "tratar":
			await apertar("Escolher um remédio", tela)
			await foto("remedios")
			await apertar("Usar uma receita", tela)
			await foto("dar")
		else:
			await apertar("Vender uma garrafa", tela)
			conferir("o tônico de sempre continua na lista", botao("O tônico de sempre", tela) != null)
			await foto("vender")
		var ultimo := botao("Voltar e pensar", tela)
		conferir("a última resposta cabe na tela", ultimo.get_global_rect().end.y <= ALTURA)
		await apertar("Fôlego Novo", tela)
		conferir("a cena usa a garrafa", partida.receitas[0].garrafas == 0 and partida.pendentes[-1].receita == "Fôlego Novo")
		conferir("%s: a mesma garrafa, outro peso" % acao, partida.pendentes[-1].desfecho == ("certo" if acao == "tratar" else "serviu"))
		await quadros(60)
		vila.get_node("Encenacao").roteiro.custom_step(60.0)
		await esperar(func() -> bool: return tela.visible)
		tela.recomecar.pressed.emit()
		await esperar(func() -> bool: return vila.jogador.ativo)
		await quadros(30)
	for caso: Dictionary in partida.pendentes:
		conferir("a notícia sai inteira", not "{" in vila.contar(caso))
	var ruim: Dictionary = partida.pendentes[0].merged({"desfecho": "veneno", "descoberto": true}, true)
	conferir("e a do veneno também", not "{" in vila.contar(ruim) and "Fôlego Novo" in vila.contar(ruim))
