extends SceneTree
# A dificuldade com a vila aberta: cada um luta do seu jeito, o bolso tem o que é dele, e bicho bravo também ouve.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar_dificuldade.gd
# Com "-- pasta" no fim, e sem --headless, guarda imagens nessa pasta.

const LIMITE := 1800
const Oficio = preload("res://regras/oficio.gd")
const Despojos = preload("res://regras/despojos.gd")

const Dificuldade = preload("res://regras/dificuldade.gd")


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
var feras: Node3D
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
	partida.arquivo = "user://teste_dificuldade/partida.save"
	await abrir_vila()
	feras = vila.perigo.feras
	await testar_estilos()
	await testar_doente()
	await testar_bolso()
	await testar_portes()
	await testar_conversa_com_bicho()
	conferir("nenhum erro de script (%d)" % ouvinte.erros, ouvinte.erros == 0)
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


# Um valente com esta dificuldade, encostado no médico, que fica parado. Devolve quanto de vida ele tira em vinte segundos.
func medir(luta: String) -> int:
	var ele := await brigao({"luta": luta, "forca": 0, "persuadir": 0, "convencer": 0, "mentir": 0, "intimidar": 0, "bolso": Vector2i(1, 1)}, luta)
	var tirou := 0
	for i in 20 * 60:
		await physics_frame
		tirou += 100 - partida.vida
		partida.vida = 100
	ele.queue_free()
	await quadros(3)
	return tirou


func brigao(ficha: Dictionary, nome: String, feicoes := {}) -> CharacterBody3D:
	await ir_para(Vector3(0, 0, 6), Vector3.ZERO)
	var ele: CharacterBody3D = vila.perigo.chamar("valentao", Vector3(0, 0.1, 4.6), 0)
	ele.set_meta("dificuldade", ficha)
	ele.set_meta("nome", nome)
	ele.boneco.feicoes = ele.boneco.feicoes.merged(feicoes, true)
	vila.perigo.briga.preparar(ele, "bravo")
	vila.perigo.briga.partir(ele, false)
	return ele


func testar_estilos() -> void:
	var touro := await medir("touro")
	var manso := await medir("manso")
	var galo := await medir("galo")
	print("       em vinte segundos: touro %d, galo %d, manso %d" % [touro, galo, manso])
	conferir("o manso tira bem menos que o touro e o galo", manso > 0 and manso * 2 < touro and manso * 2 < galo)
	# Firmino é ferreiro, e Nazinha tem noventa anos.
	var rixa: Node3D = vila.perigo.rixa
	conferir("em casa ou na rua, a vida vem da ficha", Dificuldade.vida(4, rixa.dificuldade_de("Firmino", vila)) > Dificuldade.vida(4, rixa.dificuldade_de("Nazinha", vila)))


func testar_doente() -> void:
	var sadio := await brigao(Dificuldade.de("Firmino"), "Firmino")
	var dano: float = sadio.estilo.dano
	var vida: int = sadio.vida
	sadio.queue_free()
	await quadros(3)
	var ele := await brigao(Dificuldade.de("Firmino"), "Firmino", {"quadro": {"fraqueza": 1.0}})
	conferir("doente, ele bate mais fraco e aguenta menos", ele.estilo.dano < dano and ele.vida < vida)
	ele.queue_free()
	await quadros(3)


func testar_bolso() -> void:
	partida.dinheiro = 0
	partida.mala.ervas = 0
	var ele := await brigao(Dificuldade.de("Dona Cicuta"), "Dona Cicuta")
	await quadros(3)
	while ele.estado != "caido":
		ele.apanhar(Vector3.ZERO, 1, true)
	conferir("quem perdeu espera a sua decisão", await escolha())
	var honra: int = partida.honra
	await foto("1-bolsos")
	await apertar("Revirar os bolsos")
	conferir("saem as moedas e as ervas dela (%d)" % partida.dinheiro, partida.dinheiro >= 4 and partida.dinheiro <= 12 and partida.mala.ervas == 3)
	conferir("a conta diz o que saiu", "erva 3" in vila.noticias.text)
	conferir("e é roubo", partida.honra < honra and partida.aconteceu("cometeu_roubo") == 1)
	ele.queue_free()
	await quadros(3)


# Um bicho deste porte, já brigando, a três metros do médico.
func fera(tipo: String, porte: String) -> Node3D:
	await ir_para(Vector3(0, 0, 60), Vector3(0, 0, 70))
	partida.vida = 100
	var bicho: Node3D = feras.aparecer(tipo)
	bicho.porte = porte
	bicho.vida = bicho.folego()
	bicho.global_position = jogador.global_position * Vector3(1, 0, 1) + Vector3(0, 0, 3)
	bicho.conta = 9.0  # fica rodando, para dar tempo de conversar
	return bicho


func testar_portes() -> void:
	var tirou := {}
	for porte: String in ["mirrado", "grande"]:
		var onca := await fera("onca", porte)
		vila.montarias.morder(onca)
		tirou[porte] = 100 - partida.vida
		onca.queue_free()
		await quadros(3)
	conferir("a onça grande morde mais %s" % tirou, tirou.grande > tirou.mirrado)
	var caititu := await fera("caititu", "grande")
	caititu.apanhar(Vector3.ZERO, 20)
	await escolha()
	conferir("o painel diz o porte e o que ele deixa", "grande" in vila.perigo.escolha.titulo.text and botao("carne de caça 4") != null)
	await foto("2-caititu-grande")
	partida.despensa = {}
	await apertar("Tirar o que serve")
	conferir("e é isso que vai para a despensa", partida.despensa == {"couro_de_caititu": 1, "caca": 4})


func testar_conversa_com_bicho() -> void:
	partida.despensa = {}
	var onca := await fera("onca", "comum")
	conferir("de perto, a tecla E oferece lidar com o bicho", vila.alvo_perto().get("no") == onca)
	await tocar("falar")
	await escolha()
	conferir("sem carne não há o que jogar", botao("Jogar uma carne").disabled and "falta" in botao("Jogar uma carne").text)
	await foto("3-onca")
	vila.perigo.escolha.fechar()
	partida.despensa = {"caca": 2}
	sorte("distrair", onca, true)
	feras.tentar(onca, "distrair")
	conferir("com a carne, ela larga a briga", not onca.brigando and partida.despensa.caca == 1)
	onca.queue_free()
	await quadros(3)
	onca = await fera("onca", "comum")
	sorte("espantar", onca, false)
	feras.tentar(onca, "espantar")
	conferir("se não dá certo, ela arma o bote", onca.brigando and onca.conta == 0.0)
	feras.conversar(onca)
	await quadros(3)
	conferir("e o mesmo grito não serve duas vezes", botao("Abrir os braços").disabled)
	vila.perigo.escolha.fechar()
	onca.queue_free()
	await quadros(3)
	var cobra := await fera("cobra", "comum")
	feras.conversar(cobra)
	await quadros(3)
	conferir("cobra não escuta grito", botao("Abrir os braços").disabled and not botao("Ficar parado").disabled)
	await foto("4-cobra")
	vila.perigo.escolha.fechar()
	cobra.queue_free()


# Procura uma semente do dado em que esta tentativa dá certo, ou dá errado.
func sorte(jeito: String, bicho: Node3D, certo: bool) -> bool:
	for semente in 200:
		partida.dado.seed = semente
		if (partida.dado.randf() * 100 < feras.chance(bicho, jeito)) == certo:
			partida.dado.seed = semente
			return true
	return false
