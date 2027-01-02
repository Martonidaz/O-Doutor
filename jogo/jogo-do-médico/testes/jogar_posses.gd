extends SceneTree
# Mobilia a casa, reforma o consultório, paga imposto, troca, faz licor e anda de charrete, pelos botões.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar_posses.gd
# Com janela e "-- /pasta", guarda uma foto de cada lugar. Com "-- /pasta toque", como no celular.

const ALTURA := 720.0  # a da tela do jogo; sem janela, o Godot inventa outra
const Comercio = preload("res://regras/comercio.gd")
const Casa = preload("res://regras/casa.gd")
const GuardaRoupa = preload("res://regras/guarda_roupa.gd")
const Impostos = preload("res://regras/impostos.gd")
const Oficio = preload("res://regras/oficio.gd")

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


func jogar() -> void:
	await process_frame
	partida = root.get_node("Partida")
	partida.arquivo = "user://teste_posses/partida.save"
	partida.historia_ligada = false
	partida.vida_ligada = false
	partida.valentoes_ligados = false
	partida.acasos_ligados = false
	partida.dinheiro = 400
	partida.dia = 5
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
	# Para ir mais depressa, dá para pedir só uma parte: "-- moveis", "-- fisco", "-- trocas", "-- curral", "-- rodas" ou "-- roupas".
	var partes := [moveis, fisco, trocas, curral, rodas, roupas]
	var pedidas := partes.filter(func(parte: Callable) -> bool: return String(parte.get_method()) in pedidos)
	for parte: Callable in pedidas if pedidas else partes:
		await parte.call()
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


# Entra na loja e espera o painel.
func abrir(id: String) -> void:
	await chegar(vila.comercio.donos[id], "E  ")
	conferir("%s abre o painel" % id, await esperar(func() -> bool: return vila.painel.visible))
	await quadros(30)


func texto() -> String:
	return vila.painel.get_node("%Texto").text


func moveis() -> void:
	partida.dinheiro = 900
	partida.casa.escritura = true
	for id: String in ["marcenaria", "coletoria", "engenho"]:
		var loja: Node3D = vila.comercio.get_node(id)
		await retrato("loja_" + id, loja.to_global(Vector3(2.6, 2.3, 7.5)), loja.to_global(Vector3(0, 1.5, 0)))
	await abrir("marcenaria")
	await foto("marcenaria")
	await apertar("Móveis para a casa")
	for movel: String in ["piano", "poltrona", "comoda", "estante", "oratorio"]:
		await apertar(vila.propriedade.textos.moveis[movel])
	await foto("marcenaria_moveis")
	conferir("os cinco cantos ficaram cheios", Casa.cantos_livres(partida).is_empty())
	await apertar("Voltar")
	await apertar("Reformas")
	for movel: String in Casa.MOVEIS:
		if Casa.MOVEIS[movel].onde == "consultorio":
			await apertar(vila.propriedade.textos.moveis[movel])
	await foto("marcenaria_reformas")
	await apertar("Voltar")
	await apertar("Tintas")
	for par: Array in [["Paredes de dentro", "Azul de céu"], ["Fachada da casa", "Rosa antigo"], ["Porta e barrado da casa", "Vinho"], ["Fachada do consultório", "Amarelo"], ["Porta e barrado do consultório", "Azul de anil"]]:
		await apertar(par[0])
		await apertar(par[1])
		if par[1] == "Vinho":
			await foto("tintas")
		await apertar("Voltar")
	await apertar("Voltar")
	await apertar("Mudar um móvel")
	await foto("mudar_de_canto")
	await apertar("Piano")
	conferir("sem canto vazio, o piano vai para o depósito", partida.casa.moveis.piano == "")
	await apertar("Piano")
	conferir("e volta para o canto que era dele", partida.casa.moveis.piano == "fundo")
	await apertar("Voltar")
	await apertar("Ir embora")
	var frente: Node3D = vila.get_node("Consultorio")
	vila.jogador.global_position = Vector3(0, 0.05, 6)
	await retrato("consultorio_reformado", frente.to_global(Vector3(1.2, 2.4, 9.5)), frente.to_global(Vector3(0, 1.4, 2)))
	await retrato("consultorio_perto", frente.to_global(Vector3(0.2, 1.9, 6.4)), frente.to_global(Vector3(1.6, 0.8, 2)))
	var minha: Node3D = vila.get_node("Casas/Casa7")
	await retrato("casa_pintada", minha.to_global(Vector3(1.5, 2.4, 9)), minha.to_global(Vector3(0, 1.4, 0)))
	vila.jogador.global_position = vila.casa.global_position + Vector3(0, 0.05, 1.5)
	await quadros(5)
	await retrato("sala_poente", vila.casa.to_global(Vector3(2.6, 2.3, 2.8)), vila.casa.to_global(Vector3(-3.4, 0.8, 0.4)))
	await retrato("sala_nascente", vila.casa.to_global(Vector3(2.4, 2.3, 1.6)), vila.casa.to_global(Vector3(-3.2, 0.8, -3.2)))
	await retrato("sala_porta", vila.casa.to_global(Vector3(2.2, 2.2, -1.6)), vila.casa.to_global(Vector3(-1.6, 0.8, 3.8)))
	# Os móveis que não couberam, um a um.
	for troca: Array in [["piano", "filtro"], ["poltrona", "vaso"]]:
		Casa.perder(troca[0], partida)
		Casa.receber(troca[1], partida)
	vila.propriedade.reforma.arrumar()
	await retrato("sala_filtro_vaso", vila.casa.to_global(Vector3(1.6, 2.0, 2.6)), vila.casa.to_global(Vector3(-3.4, 0.7, 0.8)))
	vila.jogador.global_position = Vector3(0, 0.05, 6)
	await quadros(5)


func fisco() -> void:
	partida.dinheiro = 200
	partida.casa.escritura = false
	partida.fisco = Impostos.nova()
	await abrir("coletoria")
	await foto("coletoria_vazia")
	await apertar("Comprar a escritura")
	conferir("a escritura custou 60", partida.dinheiro == 140 and partida.casa.escritura)
	await apertar("Ir embora")
	for dias: int in [0, 6]:
		partida.fisco.contas.append({"valor": 20, "renda": 0, "dono": false, "chegou": partida.dia - 4 - dias, "vence": partida.dia - dias, "na_porta": dias > 0, "pediu": false})
	partida.casa.escritura = false  # o painel mais cheio que existe
	await abrir("coletoria")
	await foto("coletoria_cheia")
	var antes: int = partida.dinheiro
	await apertar("Pedir mais 3 dias")
	conferir("só se pede uma vez por conta", botao("Pedir mais") == null)
	await apertar("Declarar só a metade")
	conferir("a metade de 20 são 10", partida.dinheiro == antes - 10 and partida.fisco.malha == 10)
	await apertar("Pagar a conta")
	conferir("a atrasada de 6 dias custou 30", partida.dinheiro == antes - 40)
	conferir("e não se deve mais nada", partida.fisco.contas.is_empty())
	await apertar("Ir embora")
	partida.fisco.malha = 0
	partida.fisco.recados = [{"chave": "penhora", "dados": {"valor": 5, "levados": ["relogio", "piano"]}}]
	print("     ", vila.propriedade.noticia())
	conferir("a notícia diz o que o fiscal levou", vila.propriedade.noticia().contains("relógio de bolso, piano de armário"))
	partida.fisco.recados = []


func trocas() -> void:
	partida.dinheiro = 60
	partida.mala.ervas = 6
	partida.mala.doses = 3
	partida.itens.assign(["relogio", "cartola", "gravata", "botas", "rede", "balanca", "camisa_xadrez", "flor", "panama"])
	await abrir("ferraria")
	await foto("ferraria")
	await apertar("Vender ou trocar")
	await foto("escambo")
	await apertar("Vender")
	await foto("vender")
	# O relógio vem de fora, e o preço dele segue o câmbio do dia.
	var antes_dele: int = partida.dinheiro
	var metade := floori(Comercio.cheio("relogio", partida) / 2.0)
	await apertar("Relógio de bolso")
	conferir("o relógio rendeu a metade do preço de hoje, %d" % metade, partida.dinheiro == antes_dele + metade and not "relogio" in partida.itens)
	await apertar("Voltar")
	await apertar("Trocar por mercadoria")
	await foto("querer")
	await apertar("Almofariz")
	await apertar("Uma erva")
	await apertar("Uma erva")
	await apertar("Uma dose")
	await foto("balcao")
	conferir("duas ervas e uma dose valem 7", texto().contains("7 moedas"))
	await apertar("Fechar a troca, com mais 11")
	conferir("o almofariz mudou de mão", "almofariz" in partida.itens and partida.mala.ervas == 4 and partida.mala.doses == 2 and partida.dinheiro == antes_dele + metade - 11)
	await apertar("Ir embora")
	await abrir("engenho")
	await apertar("Aguardente")
	await apertar("Açúcar")
	await apertar("Cesto")
	await foto("engenho")
	await apertar("Ir embora")
	vila.jogador.global_position = vila.casa.global_position + Vector3(0, 0.05, -2.0)
	await quadros(8)
	vila.abrir_bancada()
	await foto("bancada")
	await apertar("Fazer bebidas")
	await foto("tacho")
	await apertar("Licor")
	conferir("o licor ficou descansando", await esperar(func() -> bool: return partida.descansando.size() == 1))
	await esperar(func() -> bool: return vila.painel.visible)
	await apertar("Voltar")
	partida.despensa = {"licor": 3, "sabao": 2, "pomada": 1, "raizada": 1}
	await apertar("Abrir a despensa")
	await foto("despensa")
	await apertar("Dar um sabão")
	await apertar("Voltar")
	await apertar("Sair da bancada")
	vila.jogador.global_position = Vector3(0, 0.05, 30)
	await quadros(8)
	await abrir("engenho")
	await apertar("Vender o que você fez")
	await foto("vender_produtos")
	var antes: int = partida.dinheiro
	var vale: int = Oficio.preco("licor", partida)  # segue o açúcar do dia
	await apertar("Licor")
	conferir("o licor rendeu o preço de hoje, %d" % vale, vale > 0 and partida.dinheiro == antes + vale)
	await apertar("Voltar")
	await apertar("Ir embora")


# Comprar um animal na selaria, montar nele, vender e trocar.
func curral() -> void:
	const Posse = preload("res://regras/posse.gd")
	partida.dinheiro = 200
	partida.itens.clear()
	var mansinha: Node3D = vila.montarias.de_id("mansinha")
	await abrir("selaria")
	await apertar("Ver os animais")
	conferir("veículo não aparece entre os animais", botao("Carro de boi") == null and botao("Jangada") == null)
	await foto("animais")
	await apertar("Mansinha")
	conferir("a Mansinha é do doutor", Posse.e_seu("mansinha", partida) and partida.dinheiro < 200 and botao("Mansinha") == null)
	await apertar("Canela")
	await apertar("Voltar")
	await apertar("Ver os veículos")
	await foto("veiculos_do_curral")
	await apertar("Carro de boi")
	conferir("o carro de boi é do doutor", Posse.e_seu("carro_de_boi", partida))
	await apertar("Voltar")
	await apertar("Ir embora")
	vila.jogador.global_position = mansinha.global_position + mansinha.global_basis.x * 1.3 + Vector3.UP * 0.05
	await quadros(8)
	var alvo: Dictionary = vila.alvo_perto()
	conferir("perto dela a dica é montar", alvo.get("dica", "").contains("Montar em Mansinha"))
	vila.montarias.montar(mansinha)
	conferir("e dá para montar", vila.jogador.cavalo == mansinha)
	await quadros(20)
	vila.jogador.apear()
	await abrir("selaria")
	await apertar("Vender ou trocar")
	await apertar("Vender")
	await foto("vender_animal")
	conferir("nome de botão começa com maiúscula", botao("O carro de boi") != null)
	var antes: int = partida.dinheiro
	await apertar("Mansinha")
	conferir("a Mansinha de 25 rendeu 12", partida.dinheiro == antes + 12 and not Posse.e_seu("mansinha", partida))
	conferir("e voltou para o pasto", mansinha.global_position.distance_to(Posse.LISTA.mansinha.pasto) < 0.5)
	await apertar("Voltar")
	await apertar("Trocar por mercadoria")
	await apertar("Poncho")
	antes = partida.dinheiro
	await apertar("Canela")
	await foto("trocar_animal")
	await apertar("Fechar a troca")
	conferir("a Canela virou poncho, com 6 moedas por cima", "poncho" in partida.itens and not Posse.e_seu("canela", partida) and partida.dinheiro == antes - 6)
	await apertar("Ir embora")
	partida.fisco.recados = [{"chave": "penhora", "dados": {"valor": 5, "levados": ["corisco"]}}]
	conferir("se o fiscal leva um animal, a notícia diz o nome", vila.propriedade.nome_curto("carro_de_boi") == "o carro de boi")
	print("     ", vila.propriedade.noticia())
	partida.fisco.recados = []


func rodas() -> void:
	partida.dinheiro = 500
	await abrir("selaria")
	await foto("selaria")
	await apertar("Ver os veículos")
	for nome: String in ["Carroça", "Velocípede", "Charrete"]:
		await apertar(nome)
	await foto("veiculos")
	conferir("os três são do doutor", partida.veiculos.size() == 3)
	await apertar("Voltar")
	await apertar("Ir embora")
	for tipo: String in partida.veiculos.duplicate():
		var carro: Node3D = vila.propriedade.estacionados[tipo]
		vila.jogador.global_position = carro.global_position + Vector3(-1.4 * signf(carro.global_position.x), 0.05, 0)
		await quadros(10)
		await retrato("parado_" + tipo, carro.to_global(Vector3(3.6, 2.0, 3.2)), carro.to_global(Vector3(0, 1.0, 0.4)))
		var alvo: Dictionary = vila.alvo_perto()
		conferir("dá para subir: " + tipo, alvo.get("dica", "").contains("Subir"))
		if not alvo.get("dica", "").contains("Subir"):
			print("     ", alvo.get("dica"))
			continue
		alvo.acao.call()
		vila.jogador.global_position = Vector3(0, 0.05, 34)
		vila.jogador.braco.rotation.y = 0.0
		await quadros(5)
		Input.action_press("frente")
		await quadros(60)
		var andou: float = 34.0 - vila.jogador.global_position.z
		conferir("%s anda (%.1f metros em um segundo)" % [tipo, andou], andou > 3.0)
		await retrato("andando_" + tipo, vila.jogador.global_position + Vector3(3.4, 2.0, -3.4), vila.jogador.global_position + Vector3(0, 1.2, 0))
		Input.action_release("frente")
		await quadros(30)
		vila.jogador.apear()
		carro.global_position = Vector3(-4.0, 0, 6 + 4 * partida.veiculos.find(tipo))
		await quadros(3)
	vila.jogador.global_position = Vector3(0, 0.05, 30)


func roupas() -> void:
	partida.itens.assign(["colete", "poncho", "fraque", "panama", "boina", "lenco_de_chita", "flor", "monoculo", "cartola"])
	partida.dia = 9
	partida.ano = 1886
	vila.jornada.atualizar()  # mudar o ano no meio do dia fecha missões que estavam na rua
	vila.jogador.global_position = Vector3(0, 0.05, 6)
	await quadros(5)
	var n := 0
	for traje: Array in [["colete", "panama", "sem_pescoco", "flor", "curto"], ["poncho", "boina", "chita", "sem_lembranca", "curto"], ["fraque", "cartola", "sem_pescoco", "monoculo", "grisalho"],
			["camisa", "sem_chapeu", "sem_pescoco", "sem_lembranca", "raspado"], ["camisa", "sem_chapeu", "chita", "sem_lembranca", "cheio"], ["colete", "sem_chapeu", "sem_pescoco", "sem_lembranca", "trancas"]]:
		var lugares := ["roupa", "chapeu", "pescoco", "lembranca", "cabelo"]
		for i in 5:
			vila.bau.usar(lugares[i], traje[i])
			conferir("veste " + traje[i], partida.aparencia[lugares[i]] == traje[i])
		var olhos: Vector3 = vila.jogador.global_position + Vector3(0, 1.35, 0)
		var frente: Vector3 = vila.jogador.boneco.global_basis.z
		await retrato("traje_%d" % n, olhos + (frente * 1.9).rotated(Vector3.UP, 0.4), olhos)
		if n > 2:
			await retrato("costas_%d" % n, olhos + (frente * -1.3).rotated(Vector3.UP, 0.7) + Vector3(0, 0.6, 0), olhos + Vector3(0, 0.2, 0))
		n += 1
	conferir("tudo o que se compra aparece no menu", Comercio.ITENS.keys().all(func(item: String) -> bool:
		return Comercio.ITENS[item].vez != "uma" or load("res://menu/menu.gd").ITENS.has(item)))
	vila.jogador.global_position = vila.casa.global_position + Vector3(0, 0.05, 0)
	await quadros(5)
	vila.bau.abrir()
	await quadros(40)
	await foto("bau")
	await apertar("Fechar o baú")
