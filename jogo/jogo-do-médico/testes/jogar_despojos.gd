extends SceneTree
# Caçar, tirar a pele, trabalhar o couro na bancada, vestir e vender na selaria, com a vila aberta.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar_despojos.gd
# Com "-- pasta" no fim, e sem --headless, guarda imagens nessa pasta.

const LIMITE := 1800
const Oficio = preload("res://regras/oficio.gd")
const Despojos = preload("res://regras/despojos.gd")


# Conta os erros de script, que o Godot só escreve na tela.
class Ouvinte extends Logger:
	var erros := 0

	func _log_error(_funcao: String, _arquivo: String, _linha: int, _codigo: String, _motivo: String, _editor: bool, tipo: int, _pilhas: Array[ScriptBacktrace]) -> void:
		if tipo == ERROR_TYPE_SCRIPT:
			erros += 1


var ouvinte := Ouvinte.new()
var falhas := 0
var vila: Node3D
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
		if pedaco in achado.text and not achado.is_queued_for_deletion():
			return achado
	return null


func apertar(pedaco: String) -> void:
	var qual := botao(pedaco)
	conferir("há o botão \"%s\"" % pedaco, qual != null and not qual.disabled)
	if qual:
		qual.pressed.emit()
	await quadros(3)


func escolha() -> bool:
	return await esperar(func() -> bool: return vila.perigo.escolha.visible)


func abrir_vila() -> void:
	change_scene_to_file("res://vila/vila.tscn")
	await scene_changed
	vila = current_scene
	jogador = vila.jogador
	for alguem in vila.get_node("Gente").get_children():
		alguem.queue_free()
	await quadros(20)


func ir_para(ponto: Vector3, olhar: Vector3) -> void:
	jogador.global_position = ponto * Vector3(1, 0, 1) + Vector3(0, 0.1, 0)
	jogador.velocity = Vector3.ZERO
	var rumo := olhar - ponto
	jogador.boneco.rotation.y = atan2(rumo.x, rumo.z)
	jogador.braco.rotation.y = atan2(-rumo.x, -rumo.z)
	partida.vida = 100
	partida.folego = 1.0
	await quadros(3)


func jogar() -> void:
	await process_frame
	partida = root.get_node("Partida")
	for chave: String in ["vida_ligada", "valentoes_ligados", "casos_ligados", "acasos_ligados", "visitas_ligadas", "historia_ligada"]:
		partida.set(chave, false)
	partida.arquivo = "user://teste_despojos/partida.save"
	partida.dinheiro = 50
	await abrir_vila()
	await testar_tiro()
	await testar_fuga()
	await testar_bancada()
	await testar_selaria()
	conferir("nenhum erro de script (%d)" % ouvinte.erros, ouvinte.erros == 0)
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


# O primeiro bicho deste tipo no mapa, parado no lugar, com o médico a cinco metros.
func achar(tipo: String) -> Node3D:
	for bicho in vila.get_node("Bichos").get_children():
		if bicho.tipo == tipo and bicho.estado != "caido" and not bicho.is_queued_for_deletion():
			bicho.set_process(false)
			bicho.porte = "comum"  # os outros portes estão em testes/jogar_dificuldade.gd
			await ir_para(bicho.global_position + Vector3(0, 0, 5), bicho.global_position)
			return bicho
	return null


func testar_tiro() -> void:
	partida.arma = "garrucha"
	partida.chumbo = 5
	var veado := await achar("veado")
	await tocar("atacar")
	conferir("um tiro certo derruba o veado", await esperar(func() -> bool: return veado.estado == "caido") and await escolha())
	conferir("e o painel diz o que ele deixa", botao("couro de veado 1, carne de caça 3") != null)
	await foto("1-veado")
	await apertar("Tirar o que serve")
	conferir("couro e carne na despensa, e o veado sai do mapa", [partida.despensa.get("couro_de_veado"), partida.despensa.get("caca")] == [1, 3] and not is_instance_valid(veado))
	conferir("e conta na semana da caça", partida.campo.caca.dias.size() == 1)
	await esperar(livre)


func testar_fuga() -> void:
	# Um golpe fraco não derruba: ele corre, e dá para cuidar de quem caiu.
	var tatu := await achar("tatu")
	tatu.apanhar(Vector3.ZERO, 1)
	conferir("com um golpe fraco o tatu foge", tatu.estado == "fugindo" and tatu.vida == 1)
	tatu.apanhar(Vector3.ZERO, 1)
	conferir("com o segundo ele cai", tatu.estado == "caido" and await escolha())
	var antes: int = partida.honra
	await apertar("Fazer um curativo")
	conferir("quem é tratado se levanta inteiro e vale honra", tatu.estado == "fugindo" and tatu.vida == Despojos.FOLEGO.tatu and partida.honra > antes)
	conferir("e não deixa casco nenhum", not partida.despensa.has("casco_de_tatu"))
	# O quinto da semana fecha o mato.
	partida.campo.caca.dias.assign([partida.dia, partida.dia, partida.dia, partida.dia])
	var raposa := await achar("raposa")
	raposa.apanhar(Vector3.ZERO, 4)
	await escolha()
	await apertar("Tirar o que serve")
	conferir("o quinto da semana fecha o mato", partida.campo.caca.fechado > partida.dia and "assobia" in vila.noticias.text)
	conferir("e os rastros de hoje somem", vila.campo.caca.rastros.all(func(rastro: Dictionary) -> bool: return rastro.estado == "ido"))


func testar_bancada() -> void:
	partida.despensa.merge({"couro_de_veado": 3, "couro_de_cobra": 1, "couro_miudo": 4, "dente": 1, "escamas": 8, "couro_de_jacare": 1}, true)
	vila.abrir_bancada()
	await quadros(3)
	await apertar("Trabalhar couro")
	await foto("2-banco")
	conferir("sem caititu não há botas", botao("Botas de caititu").disabled)
	for obra: String in ["Correia", "Correia", "Cola", "Dente de onça"]:
		await apertar(obra)
		conferir("  e volta para o banco", await esperar(func() -> bool: return vila.painel.visible))
		await quadros(3)
	conferir("o dente já sai no pescoço", partida.aparencia.pescoco == "dente")
	for obra: String in ["Gibão", "Chapéu com fita", "Bolsa"]:
		await apertar(obra)
		await esperar(func() -> bool: return vila.painel.visible)
		await quadros(3)
	conferir("três obras curtindo", partida.descansando.size() == 3)
	conferir("o que está curtindo não se faz de novo", botao("Gibão").disabled and "já tem" in botao("Gibão").text)
	await apertar("Voltar")
	await apertar("Abrir a despensa")
	conferir("a despensa mostra o que sobrou", botao("Escama de peixe") != null and "banco de couro" in botao("Escama de peixe").text)
	vila.fechar_painel()
	partida.dia += 3
	partida.prontos = Oficio.amanhecer(partida)
	conferir("o aviso da manhã conta o que ficou pronto", "gibão de couro de veado" in vila.propriedade.noticia())
	for peca: Array in [["roupa", "gibao_de_veado"], ["chapeu", "cascavel"]]:
		vila.bau.usar(peca[0], peca[1])
		conferir("veste " + peca[1], partida.aparencia[peca[0]] == peca[1])
	await ir_para(Vector3(0, 0, 6), Vector3(0, 0, 20))
	if pasta:
		var camera := Camera3D.new()
		camera.fov = 45
		vila.add_child(camera)
		camera.look_at_from_position(jogador.global_position + Vector3(0.7, 1.45, 1.9), jogador.global_position + Vector3(0, 1.3, 0))
		camera.make_current()
		vila.get_node("Interface").hide()
		await foto("3-vestido")
		vila.get_node("Interface").show()
		camera.queue_free()
		vila.jogador.get_node("BracoDaCamera/Camera").make_current()


func testar_selaria() -> void:
	partida.despensa.milho = 1
	vila.comercio.entrar("selaria")
	await esperar(func() -> bool: return vila.painel.visible)
	await quadros(3)
	await apertar("Vender couro")
	conferir("o seleiro não quer milho", botao("Milho") == null)
	await foto("4-selaria")
	var tinha: int = partida.dinheiro
	await apertar("Bolsa de jacaré")
	conferir("a bolsa vale 24 moedas", partida.dinheiro == tinha + 24)
	conferir("e sai da despensa", partida.despensa.bolsa == 0 and botao("Bolsa") == null)
	vila.comercio.sair("selaria")
