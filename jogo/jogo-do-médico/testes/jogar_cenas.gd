extends SceneTree
# Assiste às cenas sem apertar nada, confere o filme do tiroteio e espera Bento se mexer sozinho.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar_cenas.gd

const Ocio = preload("res://regras/ocio.gd")

var Cena: GDScript  # carregada depois, quando os nós Partida e Som já existem
var falhas := 0
var partida: Node
var vila: Node3D


func _init() -> void:
	jogar()


func conferir(nome: String, passou: bool) -> void:
	print("ok     " if passou else "FALHOU ", nome)
	if not passou:
		falhas += 1


func esperar(condicao: Callable, limite := 12000) -> bool:
	for i in limite:
		if condicao.call():
			return true
		await process_frame
	return false


func abrir(dia: int, marcas: Array, atendidos: int) -> void:
	partida.comecar()
	partida.dia = dia
	partida.marcas.append_array(marcas)
	partida.atendidos_hoje = atendidos
	change_scene_to_file("res://vila/vila.tscn")
	await scene_changed
	vila = current_scene


func apertar(acao: String) -> void:
	var evento := InputEventAction.new()
	evento.action = acao
	evento.pressed = true
	Input.parse_input_event(evento)


func opcoes() -> Control:
	return vila.painel.get_node("%Opcoes")


func escolha_na_tela() -> bool:
	return vila.painel.visible and opcoes().visible and opcoes().get_child_count() > 1


func jogar() -> void:
	await process_frame
	partida = root.get_node("Partida")
	partida.valentoes_ligados = false
	partida.casos_ligados = false
	partida.vida_ligada = false
	partida.acasos_ligados = false
	partida.arquivo = "user://teste_cenas/partida.save"
	root.get_node("Preferencias").valores.cenas = "sozinhas"
	Cena = load("res://vila/cena.gd")
	contas()
	await sozinha()
	await adiantada()
	await com_toque()
	await no_tiroteio(false)
	await no_tiroteio(true)
	await atras_do_barril()
	await parado()
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func contas() -> void:
	conferir("com voz, a fala dura a voz e um respiro", is_equal_approx(Cena.tempo_da_fala("oi", 3.0), 3.5))
	conferir("sem voz, dura o tempo de ler", is_equal_approx(Cena.tempo_da_fala("a".repeat(150), 0.0), 10.5))
	conferir("e nunca pisca", Cena.tempo_da_fala("...", 0.0) >= 1.5)
	var bem := {"embriaguez": 0.0, "doente": "", "vida": 100, "sede": 0, "fome": 0, "procurado": 0, "honra": 0, "espera_gente": false, "tempo": "estio", "noite": false, "em_casa": false}
	conferir("sem nada acontecendo, ele pensa em qualquer coisa", Ocio.situacoes(bem) == (["sempre"] as Array[String]))
	var mal := bem.merged({"sede": 90, "noite": true}, true)
	conferir("a sede vem antes da noite", Ocio.situacoes(mal) == (["sede", "noite", "sempre"] as Array[String]))
	var lista := [{"quando": "sede", "gesto": "testa", "falas": ["a", "b"]}, {"quando": "sempre", "gesto": "nuca", "falas": ["c"]}]
	conferir("cada frase sai uma vez", Ocio.pensar(lista, mal, []).fala == "a" and Ocio.pensar(lista, mal, ["a"]).fala == "b" and Ocio.pensar(lista, mal, ["a", "b"]).fala == "c")
	conferir("e depois ele se cala", Ocio.pensar(lista, mal, ["a", "b", "c"]).is_empty())


# Ninguém aperta nada até a escolha. Depois dela, a cena termina sozinha.
func sozinha() -> void:
	await abrir(10, ["cena_bexiga"], 9)
	vila.cena.tocar()
	await esperar(func() -> bool: return vila.painel.visible)
	conferir("na fala não há botão", vila.cena.cena.id == "mapa" and not opcoes().visible)
	var honorio: Node3D = vila.cena.atores.Honorio
	conferir("o coronel ainda não chegou", not honorio.visible)
	conferir("a cena chega à escolha sem um toque", await esperar(escolha_na_tela))
	conferir("e ele entrou andando até o lugar dele", honorio.visible and honorio.position.distance_to(Vector3(1.6, 0, -0.2)) < 0.01)
	for i in 1200:
		await process_frame
	conferir("a escolha espera o tempo que for", escolha_na_tela() and vila.cena.tocando)
	opcoes().get_child(0).pressed.emit()
	conferir("depois da resposta, ela acaba sozinha", await esperar(func() -> bool: return not vila.cena.tocando))
	conferir("e devolve os botões do painel e o pescoço de Bento", opcoes().visible and is_zero_approx(vila.jogador.boneco.get_node("%Pescoco").rotation.y))


func adiantada() -> void:
	await abrir(10, ["cena_bexiga"], 9)
	vila.cena.tocar()
	await esperar(func() -> bool: return vila.painel.visible)
	var primeira: String = vila.painel.get_node("%Texto").text
	apertar("falar")
	for i in 3:
		await process_frame
	conferir("E adianta uma fala", vila.painel.get_node("%Texto").text != primeira)
	for i in 4000:
		if escolha_na_tela():
			break
		apertar("ui_accept")
		await process_frame
	conferir("Enter sem parar chega à escolha", escolha_na_tela())
	conferir("e não escolhe por engano", vila.cena.tocando and not "mapa_pregado" in partida.marcas and vila.cena.atores.Honorio.visible)


func com_toque() -> void:
	root.get_node("Preferencias").valores.cenas = "toque"
	await abrir(10, ["cena_bexiga"], 9)
	vila.cena.tocar()
	await esperar(func() -> bool: return vila.painel.visible)
	var primeira: String = vila.painel.get_node("%Texto").text
	for i in 1500:
		await process_frame
	conferir("com a opção de esperar, a fala fica na tela", vila.painel.get_node("%Texto").text == primeira and opcoes().visible)
	root.get_node("Preferencias").valores.cenas = "sozinhas"


func ate_o_filme() -> void:
	await abrir(21, ["cena_iria"], 9)
	vila.dormir()
	for i in 6000:
		if vila.tiroteio.filme.passando():
			break
		if vila.cena.falta > 0:
			apertar("falar")
		await process_frame


# Visto inteiro ou adiantado, o filme deixa tudo no mesmo lugar.
func no_tiroteio(pula: bool) -> void:
	var como := "adiantado" if pula else "inteiro"
	await ate_o_filme()
	conferir("o filme começa antes da escolha", vila.tiroteio.filme.passando())
	if pula:
		apertar("falar")
	conferir("%s, o filme chega à escolha" % como, await esperar(escolha_na_tela, 3000))
	await esperar(func() -> bool: return false, 60)
	conferir("%s, o relógio volta ao normal" % como, Engine.time_scale == 1.0)
	conferir("%s, os três estão caídos" % como, vila.tiroteio.feridos.all(func(alguem: Dictionary) -> bool:
		return alguem.boneco.visible and alguem.boneco.position.distance_to(alguem.deitado) < 0.05 and is_equal_approx(alguem.boneco.rotation.x, -PI / 2)))
	conferir("%s, ninguém mais dança" % como, vila.forro.debandada and not vila.forro.som.playing)
	var vida: int = partida.vida
	for i in 600:
		await process_frame
	conferir("%s, bala nenhuma machuca antes da resposta" % como, partida.vida == vida)
	opcoes().get_child(0).pressed.emit()
	conferir("%s, o jogo continua dali" % como, await esperar(func() -> bool: return vila.tiroteio.ligado) and vila.jogador.ativo and vila.tiroteio.feridos.size() == 3)
	partida.vida = 100
	for alguem: Dictionary in vila.tiroteio.feridos:
		alguem.pronto = true
	vila.tiroteio.salvos = 3
	await esperar(func() -> bool: return vila.tiroteio.filme.passando(), 600)
	conferir("%s, o fim também tem filme" % como, vila.tiroteio.filme.passando() and not vila.jogador.ativo and not vila.tiroteio.atirando)
	await esperar(func() -> bool: return not vila.cena.tocando)
	conferir("%s, a praça fica limpa" % como, vila.tiroteio.feridos.is_empty() and vila.tiroteio.atiradores.is_empty() and not vila.forro.ligado and vila.legenda.text == "")


func atras_do_barril() -> void:
	await ate_o_filme()
	apertar("falar")
	await esperar(escolha_na_tela)
	opcoes().get_child(1).pressed.emit()
	conferir("quem se esconde vê o fim de trás do barril", await esperar(func() -> bool: return vila.tiroteio.filme.passando()))
	conferir("e a cena acaba", await esperar(func() -> bool: return not vila.cena.tocando))
	conferir("com Bento de pé e as armas caladas", vila.jogador.boneco.agachado == 0.0 and not vila.tiroteio.atirando and vila.tiroteio.feridos.is_empty())


func parado() -> void:
	await abrir(2, ["cena_defunto"], 0)
	partida.sede = 90
	var ocio: Node = vila.ocio
	conferir("parado, Bento faz alguma coisa", await esperar(func() -> bool: return ocio.fazendo != "", 900))
	Input.action_press("frente")
	var correu := 0.0  # a maior velocidade: quem passa na rua pode esbarrar nele no último quadro
	for i in 30:
		await physics_frame
		correu = maxf(correu, vila.jogador.velocity.length())
	conferir("andar interrompe na hora", ocio.fazendo == "" and correu > 1.0 and vila.jogador.boneco.luta == 0)
	Input.action_release("frente")
	# Ele sorteia entre pensar e só se mexer. Com menos espera entre um sorteio e outro, a sede chega sempre.
	conferir("parado de novo, ele pensa na sede", await esperar(func() -> bool:
		ocio.proximo = minf(ocio.proximo, ocio.parado + 3.0)
		# Aqui o jogo corre muito mais depressa que o relógio, e o som não: uma fala de 4 segundos duraria minutos, e Bento não pensa enquanto alguém fala.
		var som := root.get_node("Som")
		som.boca.stop()
		if is_instance_valid(som.boca_da_rua):
			som.boca_da_rua.stop()
		return "sede" in ocio.falando or "água" in ocio.falando, 12000))
	conferir("e a frase aparece", vila.legenda.text == ocio.falando)
	vila.abrir_painel()
	for i in 3:
		await process_frame
	conferir("uma conversa corta o pensamento", ocio.falando == "" and ocio.fazendo == "" and vila.legenda.text == "")
	vila.fechar_painel()
	for gesto: String in ocio.GESTOS:
		ocio.proximo = INF  # nenhum outro gesto começa sozinho no meio da conta
		ocio.fazer(gesto)
		var acabou := await esperar(func() -> bool: return ocio.fazendo == "", 600)
		for i in 40:
			await process_frame
		var boneco: Node3D = vila.jogador.boneco
		if not acabou or boneco.luta != 0 or absf(boneco.agachado) > 0.01 or boneco.get_node("%Pescoco").rotation.length() > 0.02:
			conferir("o gesto %s termina de pé" % gesto, false)
	conferir("todo gesto escrito existe", (ocio.textos.pensamentos.map(func(ideia: Dictionary) -> String: return ideia.gesto) + ocio.textos.calados).all(func(gesto: String) -> bool: return gesto in ocio.GESTOS))
