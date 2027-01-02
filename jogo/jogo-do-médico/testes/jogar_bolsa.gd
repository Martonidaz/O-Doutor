extends SceneTree
# Guarda dinheiro na Caixa e no comissário, compra e vende café e apólices na vila e na capital, pelos botões.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar_bolsa.gd
# Com janela e "-- /pasta", guarda uma foto de cada lugar. Com "-- /pasta toque", como no celular.

const ALTURA := 720.0  # a da tela do jogo; sem janela, o Godot inventa outra
const Comercio = preload("res://regras/comercio.gd")
const Bolsa = preload("res://regras/bolsa.gd")
const Mercado = preload("res://regras/mercado.gd")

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
	conferir("perto dali a dica é \"%s\"" % dica, alvo.get("dica", "").contains(dica))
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


func texto() -> String:
	return vila.painel.get_node("%Texto").text


func abrir(id: String, dica: String) -> void:
	await chegar(vila.comercio.donos[id], dica)
	await esperar(func() -> bool: return vila.painel.visible)
	await quadros(35)


func retrato_da_loja(id: String) -> void:
	var loja: Node3D = vila.comercio.get_node(id)
	await retrato("loja_" + id, loja.to_global(Vector3(2.6, 2.3, 7.5)), loja.to_global(Vector3(0, 1.5, 0)))


func jogar() -> void:
	await process_frame
	partida = root.get_node("Partida")
	partida.arquivo = "user://teste_bolsa/partida.save"
	partida.historia_ligada = false
	partida.vida_ligada = false
	partida.valentoes_ligados = false
	partida.acasos_ligados = false
	partida.comecar()
	partida.dinheiro = 1500
	partida.fisco.renda = 0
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
	if "en" in pedidos:
		root.get_node("Preferencias").valores.idioma = "en"
		TranslationServer.set_locale("en")
	await caixa()
	await comissaria()
	await capital()
	await manha()
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func caixa() -> void:
	await abrir("coletoria", "impostos")
	await foto("coletoria")
	await apertar("Abrir a caderneta")
	await foto("caixa_vazia")
	await apertar("Guardar tudo, 50$000")
	conferir("cinquenta saíram do bolso para a Caixa", partida.dinheiro == 1450 and partida.cofre.caixa == 50)
	conferir("nesta semana não cabe mais", botao("Guardar").disabled)
	partida.cofre.caixa = 300
	await apertar("Retirar 10$000")
	conferir("dez voltam na hora", partida.dinheiro == 1460)
	await apertar("Retirar tudo, 290$000")
	conferir("o resto fica para amanhã", partida.dinheiro == 1460 and partida.cofre.aviso == 290)
	await foto("caixa_aviso")
	await apertar("Voltar")
	conferir("volta para a coletoria", botao("Comprar a escritura") != null)
	await apertar("Ir embora")
	conferir("e o controle volta", vila.jogador.ativo)


func comissaria() -> void:
	await retrato_da_loja("comissaria")
	await abrir("comissaria", "dinheiro e de safra")
	await foto("comissaria")
	await apertar("Comprar e vender gêneros")
	await foto("generos")
	await apertar("Café")
	await foto("cafe")
	var antes: int = partida.dinheiro
	var custo := Bolsa.para_comprar("cafe", 5, "comissaria", partida)
	await apertar("Comprar 5")
	conferir("cinco lotes de café custam %d" % custo, partida.dinheiro == antes - custo and Bolsa.quantos("cafe", partida) == 5)
	await foto("cafe_comprado")
	await apertar("Vender 1 ")
	conferir("e um se vende", Bolsa.quantos("cafe", partida) == 4)
	await apertar("Voltar")
	await apertar("Voltar")
	await apertar("Apólices e ações")
	await foto("titulos")
	await apertar("Estrada do Recife")
	await apertar("Comprar 1 ")
	await foto("ferrovia")
	await apertar("Vender 1 ")
	conferir("a ação da estrada comprou e vendeu", Bolsa.quantos("ferrovia", partida) == 0)
	await apertar("Voltar")
	await apertar("Voltar")
	await apertar("Conta com o comissário")
	await apertar("Guardar 50$000")
	await apertar("Guardar 50$000")
	await apertar("Retirar 10$000")
	conferir("na conta ficaram 90", partida.cofre.conta == 90)
	await foto("conta")
	await apertar("Voltar")
	await apertar("O que se diz na praça")
	await foto("novidades")
	await apertar("Voltar")
	await apertar("Ir embora")
	conferir("e o controle volta", vila.jogador.ativo)


func capital() -> void:
	partida.cidade = 4
	await retrato_da_loja("praca")
	await abrir("praca", "corretor")
	await foto("praca")
	conferir("na capital a comissão é de 1%", texto().contains("1%"))
	conferir("e não há conta com o comissário", botao("Conta com") == null)
	await apertar("Apólices e ações")
	await apertar("Apólice do Império")
	await apertar("Comprar 5")
	conferir("cinco apólices", Bolsa.quantos("apolice", partida) == 5)
	await foto("apolice")
	await apertar("Voltar")
	await apertar("Voltar")
	await apertar("Ir embora")
	partida.cidade = 0


# Acha um dia com notícia e mercado longe do costume, e vê a manhã e a loja contarem.
func manha() -> void:
	while Mercado.noticia(partida) == "" or Mercado.comentario(Comercio.a_venda("bodega"), partida).is_empty():
		partida.dia += 1
		partida.data += 1
	partida.cofre.recados = [{"chave": "juro_caixa", "valor": 8}, {"chave": "quebrou", "valor": 40}]
	var linhas: String = vila.propriedade.noticia()
	print("     ", linhas)
	conferir("a manhã conta o juro, a quebra e a notícia", linhas.contains("8$000") and linhas.contains("40$000") and linhas.contains("Notícia da praça"))
	conferir("nenhuma lacuna ficou aberta", not linhas.contains("{"))
	await abrir("bodega", "Comprar")
	await foto("bodega")
	conferir("a bodega explica o preço de hoje", texto().contains("No mercado de hoje"))
	await apertar("Ir embora")
