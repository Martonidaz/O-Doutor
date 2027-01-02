extends SceneTree
# Joga a liberdade, o castigo, a fuga e as três revoltas pelos mesmos botões de quem joga.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar_cativeiro.gd
# Com janela e "-- /pasta", guarda uma foto de cada momento. Dá para pedir uma parte só: "-- castigo".

const ALTURA := 720.0  # a da tela do jogo
const Regras = preload("res://regras/cativeiro.gd")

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


func esperar(condicao: Callable, quantos := 1800) -> bool:
	for i in quantos:
		if condicao.call():
			return true
		await process_frame
	return false


func foto(nome: String) -> void:
	await quadros(3)
	# Só com janela: sem ela, o Godot inventa o tamanho da tela e a medida não vale.
	if pasta and vila.painel.visible and vila.painel.get_node("%Opcoes").visible:
		var fim := 0.0
		for no: Control in vila.painel.get_node("%Opcoes").get_children():
			fim = maxf(fim, no.get_global_rect().end.y)
		conferir("%s: tudo cabe na tela (%d de %d)" % [nome, fim, ALTURA], fim <= ALTURA)
	if pasta:
		RenderingServer.render_loop_enabled = true
		await quadros(3)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(pasta + "/" + nome + ".png")
		RenderingServer.render_loop_enabled = false


func botao(comeco: String) -> Button:
	for onde: Control in [vila.painel, vila.perigo.escolha]:
		for no: Button in onde.find_children("*", "Button", true, false):
			if no.is_visible_in_tree() and no.text.contains(comeco) and not no.is_queued_for_deletion():
				return no
	return null


func apertar(comeco: String) -> void:
	var tem := await esperar(func() -> bool: return botao(comeco) != null and not botao(comeco).disabled)
	conferir("aparece o botão \"%s\"" % comeco, tem)
	if tem:
		botao(comeco).pressed.emit()
	await quadros(3)


# Vai até a frente de alguém e usa o alvo que o jogo oferece ali, como quem aperta E.
func chegar(no: Node3D, dica: String, metros := 1.5) -> void:
	var frente := no.global_basis.z.normalized()
	vila.jogador.global_position = no.global_position + frente * metros + Vector3.UP * 0.05
	vila.jogador.braco.rotation.y = atan2(frente.x, frente.z)
	await quadros(8)
	var alvo: Dictionary = vila.alvo_perto()
	conferir("perto dali a dica é \"%s\" (%s)" % [dica, alvo.get("dica", "")], alvo.get("dica", "").contains(dica))
	if alvo.get("dica", "").contains(dica):
		alvo.acao.call()
	await esperar(func() -> bool: return vila.painel.visible)


func abrir_a_vila() -> void:
	RenderingServer.render_loop_enabled = true
	change_scene_to_file("res://vila/vila.tscn")
	await scene_changed
	vila = current_scene
	await quadros(20)
	RenderingServer.render_loop_enabled = pasta == ""


func livre() -> void:
	conferir("o controle volta", await esperar(func() -> bool: return vila.jogador.ativo and not vila.conversando))


func recomecar() -> void:
	partida.comecar()
	partida.cidades_abertas = 5
	partida.cidades_vistas = 5
	partida.dinheiro = 500
	partida.dia = 6


func jogar() -> void:
	await process_frame
	partida = root.get_node("Partida")
	partida.arquivo = "user://teste_cativeiro/partida.save"
	partida.historia_ligada = false
	partida.casos_ligados = false
	partida.vida_ligada = false
	partida.acasos_ligados = false
	partida.visitas_ligadas = false
	partida.valentoes_ligados = false
	partida.relogio_ligado = false
	partida.passeio_ligado = false
	partida.dado.seed = 11
	seed(11)
	var pedidos := OS.get_cmdline_user_args()
	if pedidos and pedidos[0].contains("/"):
		pasta = pedidos[0]
	var partes := [lugares, alforria, acao, castigo, fuga, lembrancas, greve]
	var pedidas := partes.filter(func(parte: Callable) -> bool: return String(parte.get_method()) in pedidos)
	for parte: Callable in pedidas if pedidas else partes:
		print("--- ", parte.get_method())
		recomecar()
		await parte.call()
	DirAccess.remove_absolute(partida.arquivo)
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


# Ninguém nasce dentro de parede, nem em cima de outra pessoa.
func lugares() -> void:
	partida.marcas.append("cena_eleicao")
	await abrir_a_vila()
	await physics_frame
	var todos := {}
	for id: String in Regras.GENTE:
		todos[id + " cativo"] = vila.cativeiro.ponto(vila.cativeiro.CATIVOS[id]).origin
		todos[id + " livre"] = vila.cativeiro.ponto(vila.cativeiro.LIVRES[id]).origin
	todos.custodio = vila.cativeiro.revoltas.CUSTODIO
	todos.joaquina = vila.cativeiro.revoltas.JOAQUINA
	todos.napoleao = vila.cativeiro.revoltas.NAPOLEAO
	todos.merge(vila.cativeiro.revoltas.PRAIA)
	var corpo := CapsuleShape3D.new()
	corpo.radius = 0.35
	corpo.height = 1.5
	var pergunta := PhysicsShapeQueryParameters3D.new()
	pergunta.shape = corpo
	var meus: Array[RID] = []
	for alguem: Node3D in vila.cativeiro.find_children("*", "CollisionObject3D", true, false):
		meus.append(alguem.get_rid())
	pergunta.exclude = meus
	for nome: String in todos:
		pergunta.transform = Transform3D(Basis.IDENTITY, todos[nome] + Vector3.UP * 1.0)
		var batidas: Array = vila.get_world_3d().direct_space_state.intersect_shape(pergunta)
		conferir("%s está num lugar livre %s" % [nome, batidas.map(func(b: Dictionary) -> String: return str(b.collider.get_path()))], batidas.is_empty())


func alforria() -> void:
	await abrir_a_vila()
	await chegar(vila.cativeiro.gente.isidora, "Isidora")
	await foto("1_isidora")
	await apertar("liberdade?")
	await foto("2_caminhos")
	await apertar("Fugir")
	conferir("Isidora recusa fugir", vila.painel.find_child("*", true, false) != null and Regras.cativo(partida, "isidora"))
	await apertar("Voltar")
	await apertar("Completar")
	conferir("Isidora é livre", partida.cativeiro.gente.isidora.situacao == "livre")
	await apertar("Seguir")
	await livre()
	await chegar(vila.cativeiro.gente.isidora, "Isidora")
	await apertar("Até logo")
	await chegar(vila.cativeiro.gente.evaristo, "Evaristo")
	await apertar("Até logo")
	await chegar(vila.cativeiro.gente.filomena, "Filomena")
	await foto("3_filomena")
	await apertar("liberdade?")
	await apertar("Levar o caso ao juiz")
	await apertar("Seguir")
	await livre()
	for i in 3:
		partida.dormir()
	conferir("o juiz respondeu", partida.cativeiro.precos.has("filomena"))
	await abrir_a_vila()
	conferir("e a notícia conta os três preços", vila.noticias.text.contains("avaliadores"))


func acao() -> void:
	await abrir_a_vila()
	await chegar(vila.cativeiro.gente.malaquias, "Malaquias")
	await foto("4_malaquias")
	await apertar("navio")
	await apertar("Até logo")
	await livre()
	conferir("o Padre Elias pode dar a segunda prova", vila.cativeiro.opcoes_da_prosa("Elias").size() == 1)
	await chegar(vila.cativeiro.gente.jeronimo, "Jerônimo")
	await apertar("Malaquias")
	await foto("5_jeronimo")
	await apertar("Até logo")
	await livre()
	await chegar(vila.cativeiro.gente.malaquias, "Malaquias")
	await apertar("liberdade?")
	await foto("6_acao")
	await apertar("Abrir ação")
	await apertar("Seguir")
	await livre()
	conferir("o papel está com o juiz", partida.cativeiro.processos.has("malaquias"))


func castigo() -> void:
	partida.cativeiro.castigo = {"quem": "filomena", "dia": partida.dia}
	await abrir_a_vila()
	var feitor: Node3D = vila.cativeiro.feitor
	conferir("o feitor está no terreiro", feitor != null)
	vila.jogador.global_position = vila.cativeiro.terreiro.to_global(Vector3(-1.0, 0.05, 6.0))
	vila.jogador.braco.rotation.y = vila.cativeiro.terreiro.rotation.y
	conferir("a pergunta aparece sozinha", await esperar(func() -> bool: return botao("Entrar na frente") != null))
	await foto("7_terreiro")
	await apertar("Entrar na frente")
	await foto("8_impediu")
	conferir("o feitor foi embora", vila.cativeiro.feitor == null)
	await apertar("Seguir")
	await apertar("Seguir")
	await livre()
	conferir("um castigo impedido", partida.cativeiro.impedidos == 1)
	# Agora o doutor vira as costas, e depois trata e leva a queixa.
	partida.cativeiro.castigo = {"quem": "isidora", "dia": partida.dia}
	vila.cativeiro.arrumar()
	vila.jogador.global_position = vila.cativeiro.terreiro.to_global(Vector3(-1.0, 0.05, 6.0))
	await apertar("Ir embora")
	conferir("Isidora ficou ferida", partida.cativeiro.gente.isidora.ferido)
	await chegar(vila.cativeiro.gente.isidora, "Isidora")
	await apertar("Cuidar")
	await apertar("queixa")
	await apertar("Seguir")
	await livre()
	conferir("o feitor está suspenso", partida.cativeiro.suspenso_ate > partida.dia)
	# Com dois impedidos, o terceiro faz a enxada parar.
	partida.cativeiro.impedidos = 2
	partida.cativeiro.castigo = {"quem": "jeronimo", "dia": partida.dia}
	vila.cativeiro.arrumar()
	vila.jogador.global_position = vila.cativeiro.terreiro.to_global(Vector3(-1.0, 0.05, 6.0))
	await apertar("Entrar na frente")
	await apertar("Seguir")
	await apertar("Seguir")
	conferir("o povo cruzou os braços", partida.cativeiro.parou)
	await foto("9_enxada_parada")
	await apertar("Seguir")
	await livre()


func fuga() -> void:
	partida.relogio = 20.0
	partida.vagas = 0
	await abrir_a_vila()
	await chegar(vila.cativeiro.gente.filomena, "Filomena")
	await apertar("liberdade?")
	await apertar("Fugir esta noite")
	await foto("10_fuga")
	await apertar("Seguir")
	await livre()
	conferir("alguém anda com o doutor", vila.missoes.leva_alguem())
	var quem: Node3D = vila.cativeiro.fuga.no
	vila.jogador.global_position = vila.cativeiro.revoltas.CUSTODIO + Vector3(1.5, 0.05, 0)
	quem.global_position = vila.cativeiro.revoltas.CUSTODIO + Vector3(9, 0.05, 0)
	conferir("Filomena chega a Custódio", await esperar(func() -> bool: return partida.cativeiro.gente.filomena.situacao == "fugiu"))
	conferir("e Evaristo também", partida.cativeiro.gente.evaristo.situacao == "fugiu")
	await foto("11_custodio_de_noite")
	conferir("ninguém mais anda com o doutor", not vila.missoes.leva_alguem())


# Passa as falas e escolhe a resposta de número "qual".
func viver(qual: int, nome := "") -> void:
	conferir("a cena começa", await esperar(func() -> bool: return vila.cena.tocando))
	var cena: Dictionary = vila.cena.cena
	var resposta: String = cena.escolhas[qual].texto
	var visto := false
	for i in 9000:
		if not vila.cena.tocando:
			break
		if nome and not visto and vila.painel.visible and vila.cena.plano_atual == "geral" and vila.cortina.modulate.a < 0.05:
			visto = true
			await quadros(70)
			await foto(nome)
		if botao(resposta):
			if nome:
				await quadros(70)
				await foto(nome + "_escolha")
			botao(resposta).pressed.emit()
		elif vila.cena.falta > 0.0 and i % 4 == 0:
			vila.cena.falta = 0.001
		elif botao(vila.cena.historia.seguir):
			botao(vila.cena.historia.seguir).pressed.emit()
		await process_frame
	conferir("a cena acaba", not vila.cena.tocando)


func lembrancas() -> void:
	await abrir_a_vila()
	await chegar(vila.cativeiro.revoltas.gente.custodio, "Custódio")
	await foto("12_custodio")
	await apertar("república")
	await viver(0, "13_forte")
	await apertar("E depois?")
	await viver(0, "14_decreto")
	await apertar("E depois?")
	await viver(1, "15_fogo")
	await apertar("Seguir")
	await livre()
	conferir("a Sabinada foi vivida", Regras.proxima_lembranca(partida, "sabinada") == "")
	conferir("e o doutor está de volta na vila", vila.jogador.global_position.x > -60)
	await chegar(vila.cativeiro.revoltas.gente.joaquina, "Joaquina")
	await apertar("quero ouvir")
	await viver(1, "16_feira")
	await apertar("E o livro?")
	await viver(0, "17_livro")
	await apertar("Seguir")
	await livre()
	conferir("duas revoltas", Regras.revoltas(partida) == 2)


func greve() -> void:
	partida.marcas.append_array(["cena_eleicao", "remo_pao"] as Array[String])
	partida.ano = 1880
	partida.data = Regras.GREVE - 40
	await abrir_a_vila()
	var praia: Dictionary = vila.cativeiro.revoltas.gente
	conferir("a notícia da greve chega", vila.noticias.text.contains("Napoleão"))
	await chegar(praia.vicente, "Vicente")
	await foto("18_vicente")
	await apertar("Deixar comida")
	await apertar("Seguir")
	await chegar(praia.germana, "Germana")
	await apertar("calado")
	await apertar("Seguir")
	await chegar(praia.gregorio, "Gregório")
	partida.pontos.medicina = 100000
	for i in 30:
		if "gregorio" in partida.cativeiro.praia:
			break
		await apertar("Cuidar da mão")
		await apertar("Seguir")
		partida.feito_hoje.erase("praia:gregorio")
		if not "gregorio" in partida.cativeiro.praia:
			await chegar(praia.gregorio, "Gregório")
	await livre()
	conferir("a praia está pronta", Regras.praia_pronta(partida))
	await chegar(praia.napoleao, "Napoleão")
	await apertar("Então é hoje")
	await viver(1, "19_greve")
	await livre()
	conferir("a greve aconteceu", "cena_greve" in partida.marcas)
	conferir("em janeiro de 1881", partida.data >= Regras.GREVE and partida.ano == 1881)
	conferir("e a praia volta ao trabalho", not vila.cativeiro.revoltas.gente.has("vicente"))
