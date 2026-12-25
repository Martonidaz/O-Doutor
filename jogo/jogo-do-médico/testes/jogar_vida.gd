extends SceneTree
# A vida dos moradores na rua: trabalho, conversa, briga, casamento, velório, partida, chegada e o livro da vila.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar_vida.gd
# Com "-- pasta" no fim, e sem --headless, guarda imagens nessa pasta.
# Com a variável SO, faz uma parte só: SO=casamento, por exemplo.

const Vida = preload("res://regras/vida.gd")
const Som = preload("res://som/som.gd")
const Aparencia = preload("res://vila/aparencia.gd")
const ALTURA := 720

var falhas := 0
var partida: Node
var vila: Node3D
var vida: Node3D
var pasta := ""
var maior := 0.0
var culpado := ""


func _init() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		pasta = OS.get_cmdline_user_args()[0]
	jogar()


func conferir(nome: String, passou: bool) -> void:
	print("ok     " if passou else "FALHOU ", nome)
	if not passou:
		falhas += 1


func quadros(n: int) -> void:
	for i in n:
		await process_frame


func esperar(condicao: Callable, limite := 1500) -> bool:
	for i in limite:
		if condicao.call():
			return true
		await process_frame
	return false


func livre() -> bool:
	return vila.jogador.ativo and not vila.conversando


func foto(nome: String, de := Vector3.INF, para := Vector3.ZERO) -> void:
	if pasta == "":
		return
	var minha: Camera3D
	var antes := root.get_camera_3d()
	if de != Vector3.INF:
		minha = Camera3D.new()
		vila.add_child(minha)
		minha.fov = 55
		minha.look_at_from_position(de, para)
		minha.make_current()
	await quadros(25)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
	if minha:
		antes.make_current()
		minha.queue_free()


# Começa um dia novo. "arrumar" recebe a partida antes de a vila abrir, para pôr nela o que se quer ver.
func abrir(arrumar := Callable(), atendidos := 0, dia := 2) -> void:
	partida.comecar()
	partida.historia_ligada = false
	partida.casos_ligados = false
	partida.acasos_ligados = false
	partida.dia = dia
	partida.dado.seed = 7
	partida.destino.seed = 7
	partida.atendidos_hoje = atendidos
	if arrumar.is_valid():
		arrumar.call()
	change_scene_to_file("res://vila/vila.tscn")
	await scene_changed
	vila = current_scene
	vida = vila.vida
	await quadros(20)


func cena(nova: Dictionary) -> Callable:
	return func() -> void: partida.povo.cenas = [nova]


func medir() -> void:
	await quadros(2)
	var fim: float = vila.painel.get_node("%Opcoes").get_global_rect().end.y
	if fim > maior:
		maior = fim
		culpado = vila.painel.get_node("%Texto").text


func texto() -> String:
	return vila.painel.get_node("%Texto").text


func botoes() -> Array:
	return vila.painel.get_node("%Opcoes").get_children()


func apertar(trecho: String) -> void:
	await esperar(func() -> bool: return vila.painel.visible)
	await medir()
	for botao: Button in botoes():
		if trecho in botao.text and not botao.disabled:
			botao.pressed.emit()
			await medir()
			return
	conferir("há um botão com \"%s\" entre %s" % [trecho, botoes().map(func(b: Button) -> String: return b.text)], false)


func ir(lugar: Vector3) -> void:
	vila.jogador.global_position = lugar * Vector3(1, 0, 1) + Vector3.UP * 0.05
	await quadros(3)


# Chega perto e aperta E no encontro do dia.
func chegar_no_encontro(tipo: String) -> bool:
	var achados: Array = vida.encontros.filter(func(e: Dictionary) -> bool: return e.cena.tipo == tipo)
	conferir("%s: está armado na rua" % tipo, achados.size() == 1)
	if achados.is_empty():
		return false
	await ir(achados[0].no.global_position + Vector3(0, 0, 0.6))
	var alvo: Dictionary = vila.alvo_perto()
	conferir("%s: E oferece \"%s\"" % [tipo, alvo.get("dica", "nada")], vida.textos[tipo].dica.get_slice("{", 0).strip_edges() in alvo.get("dica", ""))
	for outro: Dictionary in vila.alvos():
		if outro.no == achados[0].no:
			outro.acao.call()
			await quadros(40)
			return true
	return false


func jogar() -> void:
	await process_frame
	partida = root.get_node("Partida")
	partida.valentoes_ligados = false
	partida.visitas_ligadas = false
	partida.arquivo = "user://teste_vida/partida.save"
	for parte: Callable in [empregos, conversas, brigas, casamento, velorio, partidas, chegada, livro, familia, muitos_dias]:
		if OS.get_environment("SO") in ["", parte.get_method()]:
			await parte.call()
	conferir("o painel mais comprido cabe na tela (%d de %d): %s" % [maior, ALTURA, culpado.left(60)], maior <= ALTURA)
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func empregos() -> void:
	var vistos := {}
	var batidas: Array = []
	for caso: Array in [[0, 2], [1, 2], [0, 3], [1, 3], [0, 4], [1, 5]]:
		await abrir(Callable(), caso[0], caso[1])
		await quadros(60)
		for id: String in vida.na_lida:
			var dele: Dictionary = vida.na_lida[id]
			if dele.pose == "ouvir":
				continue
			if vila.moradas.em_casa(id):
				batidas.append(id + " está em dois lugares")
			var bate := dentro_de_parede(dele.boneco)
			if bate != "":
				batidas.append("%s em %s está dentro de %s" % [id, dele.boneco.global_position, bate])
			if not vistos.has(id):
				vistos[id] = dele.pose
				var onde: Vector3 = dele.boneco.global_position
				var frente: Vector3 = dele.boneco.global_basis.z
				await foto("lida-" + id, onde + frente * 3.0 + frente.cross(Vector3.UP) * 1.6 + Vector3.UP * 1.9, onde + Vector3.UP * 0.9)
	print("trabalhando: ", vistos)
	conferir("muita gente trabalha na rua (%d)" % vistos.size(), vistos.size() >= (8 if OS.has_feature("mobile") else 12))
	conferir("ninguém trabalha dentro da parede %s" % [batidas], batidas.is_empty())
	# Falar com quem trabalha.
	var id: String = vida.na_lida.keys().filter(func(x: String) -> bool: return vida.na_lida[x].pose != "ouvir")[0]
	await ir(vida.na_lida[id].boneco.global_position + vida.na_lida[id].boneco.global_basis.z * 1.6)
	vida.falar(id)
	await esperar(func() -> bool: return vila.painel.visible)
	var antes: int = partida.afinidade(id)
	await apertar(vida.textos.dor)
	conferir("%s conta o que dói" % id, Vida.ficha(id).dor in texto() and partida.afinidade(id) > antes)
	conferir("e uma vez por dia basta", not botoes().any(func(b: Button) -> bool: return b.text == vida.textos.dor))
	vila.fechar_painel()
	await quadros(5)


func dentro_de_parede(boneco: Node3D) -> String:
	var forma := CapsuleShape3D.new()
	forma.radius = 0.22
	forma.height = 1.2
	var busca := PhysicsShapeQueryParameters3D.new()
	busca.shape = forma
	busca.transform = Transform3D(Basis.IDENTITY, boneco.global_position * Vector3(1, 0, 1) + Vector3.UP * 1.0)
	busca.collision_mask = 1
	for batida: Dictionary in vila.get_world_3d().direct_space_state.intersect_shape(busca, 4):
		if not boneco.is_ancestor_of(batida.collider):
			return str(batida.collider.get_path()).trim_prefix("/root/Vila/")
	return ""


func conversas() -> void:
	await abrir()
	conferir("há rodas de conversa (%d)" % vida.rodas.size(), vida.rodas.size() >= 2)
	var roda: Dictionary = vida.rodas[0]
	var antes := Vida.laco(partida, roda.quem[0], roda.quem[1])
	var boneco: Node3D = vila.moradas.na_rua(roda.quem[0])
	await ir(boneco.global_position + Vector3(0.4, 0, 3.2))
	conferir("perto deles, a conversa começa", await esperar(func() -> bool:
		if not vida.falando:
			root.get_node("Som").calar()  # sem janela, o som anda no relógio de verdade e os quadros não
		return vida.falando, 600))
	await foto("conversa")
	if pasta != "":
		return  # desenhar cada quadro da conversa inteira demora, e uma imagem basta
	conferir("e acaba", await esperar(func() -> bool: return not vida.falando, 4000))
	conferir("conversar muda o laço deles", Vida.laco(partida, roda.quem[0], roda.quem[1]) != antes)


func brigas() -> void:
	for escolha: String in ["Dar razão", "ficar de fora"]:
		await abrir(cena({"tipo": "briga", "quem": "Firmino", "com": "Luzia"}))
		var antes := Vida.laco(partida, "Firmino", "Luzia")
		if not await chegar_no_encontro("briga"):
			return
		await foto("briga-" + escolha.left(3))
		if escolha == "ficar de fora":
			await apertar(botoes()[-1].text)
		else:
			await apertar(botoes()[1].text)
			conferir("tomar partido agrada a um e magoa o outro", partida.afinidade("Firmino") > 0 and partida.afinidade("Luzia") < 0)
		await apertar(vida.textos.livro.voltar)
		conferir("a briga deixa marca no laço", Vida.laco(partida, "Firmino", "Luzia") < antes and livre())
		conferir("e não se repete hoje", not vila.alvos().any(func(a: Dictionary) -> bool: return a.dica == vida.textos.briga.dica))
	# Apartar, até uma vez dar certo e outra dar errado.
	var fins := {}
	for tentativa in 12 if pasta == "" else 0:
		await abrir(cena({"tipo": "briga", "quem": "Firmino", "com": "Luzia"}))
		partida.dado.seed = tentativa
		var antes := Vida.laco(partida, "Firmino", "Luzia")
		vida.abrir(vida.encontros[0])
		await apertar(botoes()[0].text)
		fins[Vida.laco(partida, "Firmino", "Luzia") > antes] = true
		vila.fechar_painel()
		if fins.size() == 2:
			break
	conferir("apartar às vezes dá certo e às vezes não", pasta != "" or fins.size() == 2)


func casamento() -> void:
	await abrir(cena({"tipo": "casamento", "quem": "Rita", "com": "Juca"}))
	if await chegar_no_encontro("casamento"):
		await foto("casamento-painel")
		await apertar(botoes()[0].text)
		conferir("o presente custa e agrada aos dois", partida.afinidade("Rita") > 0 and partida.afinidade("Juca") > 0)
		await apertar(vida.textos.livro.voltar)
		await foto("casamento", Vector3(3.2, 2.0, -24.9), Vector3(-0.2, 1.0, -23.0))
		partida.dormir()
		conferir("na manhã seguinte estão casados", partida.povo.gente.Juca.com == "Rita")
	await abrir(cena({"tipo": "casamento", "quem": "Filo", "com": ""}))
	if await chegar_no_encontro("casamento"):
		await apertar(botoes()[1].text)
		await apertar(vida.textos.livro.voltar)
		partida.dormir()
		conferir("Filó também, e muda o que diz no consultório", partida.povo.gente.Filo.estado == "casado"
			and Vida.chegada(partida, {"id": "Filo", "chegada": "a", "chegada_casada": "b"}) == "b")


func velorio() -> void:
	await abrir(func() -> void:
		partida.povo.cenas = []
		Vida.sair(partida, "Nazinha", "morreu", true))
	if await chegar_no_encontro("velorio"):
		await foto("velorio-painel")
		await apertar(botoes()[0].text)
		await apertar(vida.textos.livro.voltar)
		var meio: Vector3 = vida.Lugares.LISTA.cemiterio.centro + vida.COVA
		await foto("velorio", meio + Vector3(2.7, 2.3, -2.6), meio + Vector3(0, 0.8, 0.4))
	conferir("a casa de quem morreu não tem mais porta", not vila.moradas.portas.has("Nazinha") and not vila.moradas.em_casa("Nazinha"))


func partidas() -> void:
	for escolha: int in [1, 2]:
		await abrir(cena({"tipo": "partida", "quem": "Firmino"}))
		if await chegar_no_encontro("partida"):
			await foto("partida-%d" % escolha)
			await apertar(botoes()[escolha].text)
			await apertar(vida.textos.livro.voltar)
			partida.dormir()
			conferir("quem não foi convencido vai embora", not Vida.mora(partida, "Firmino"))
	var fins := {}
	for tentativa in 14 if pasta == "" else 0:
		await abrir(cena({"tipo": "partida", "quem": "Firmino"}))
		partida.dado.seed = tentativa
		vida.abrir(vida.encontros[0])
		await apertar(botoes()[0].text)
		vila.fechar_painel()
		Vida.fechar_cenas(partida)
		fins[Vida.mora(partida, "Firmino")] = true
		if fins.size() == 2:
			break
	conferir("convencer às vezes segura a pessoa", pasta != "" or fins.size() == 2)


# Os dez que vêm de fora, um por um: roupa, casa, voz e o que o doutor pode fazer.
func chegada() -> void:
	for id: String in Vida.ler().vindos:
		await abrir(func() -> void:
			partida.povo.gente[id] = Vida.pessoa(Vida.ficha(id))
			partida.povo.casas = {id: 30}
			partida.povo.foram["vizinho_30"] = {"como": "partiu", "data": partida.data, "idade": 40}
			partida.povo.cenas = [{"tipo": "chegada", "quem": id}])
		conferir("%s: tem porta própria" % id, vila.moradas.portas.has(id))
		if not await chegar_no_encontro("chegada"):
			continue
		await apertar(botoes()[0].text)
		conferir("%s: ajudar com a mudança faz amizade" % id, partida.afinidade(id) > 0)
		await apertar(vida.textos.livro.voltar)
		var onde: Vector3 = vida.na_lida[id].boneco.global_position
		var frente: Vector3 = vida.na_lida[id].boneco.global_basis.z
		await foto("novo-" + id, onde + frente * 3.0 + frente.cross(Vector3.UP) * 0.5 + Vector3.UP * 1.6, onde + Vector3.UP * 0.9)


func livro() -> void:
	await abrir(func() -> void:
		partida.povo.cenas = []
		for i in 30:
			partida.data += 1
			Vida.amanhecer(partida)
		partida.povo.cenas = [])
	await ir(vida.escrivaninha.global_position + Vector3(-0.3, 0, 1.0))
	conferir("o livro fica ao lado da capela (%s)" % vila.alvo_perto().get("dica", ""), vila.alvo_perto().get("dica", "") == vida.textos.livro.dica)
	await foto("livro-de-longe")
	vida.abrir_livro()
	await foto("livro-capa")
	for parte: String in ["novidades", "quem", "foram"]:
		await apertar(vida.textos.livro[parte])
		await foto("livro-" + parte)
		var paginas := 1
		while botoes().size() > 1:
			await apertar(vida.textos.livro.seguinte)
			paginas += 1
		print("livro, %s: %d páginas" % [parte, paginas])
		await apertar(vida.textos.livro.voltar)
	await apertar(vida.textos.livro.fechar)
	conferir("fechar o livro solta o doutor", livre())


# Casa com mulher, berço e menino.
func familia() -> void:
	await abrir(func() -> void:
		Vida.casar(partida, "Rita", "Juca")
		partida.povo.cenas = []
		for id: String in ["Juca", "Rita"]:
			partida.povo.gente[id].filhos = [{"nome": "Bento", "nasceu": partida.data - 40, "ela": false}, {"nome": "Rosa", "nasceu": partida.data - 2600, "ela": true}]
		for i in 4:
			partida.feito_hoje.append("serao"), 2)  # de madrugada está todo mundo em casa
	var dona: String = "Rita" if vila.moradas.portas.has("Rita") else "Juca"
	await vila.moradas.entrar(dona, "convidado")
	await quadros(10)
	conferir("em casa estão os dois, o berço e a menina", vila.moradas.companheiro != null and vila.moradas.sala.has_node("Berco"))
	await foto("familia")
	var alvos: Array = vila.moradas.alvos_de_dentro().filter(func(a: Dictionary) -> bool: return a.no == vila.moradas.companheiro)
	alvos[0].acao.call()
	conferir("e dá para falar com quem veio morar", await esperar(func() -> bool: return vila.painel.visible))
	vila.fechar_painel()
	await vila.moradas.sair()
	# O corpo muda com o tempo.
	await abrir(func() -> void:
		partida.povo.gente.Rita.gravida = 2
		partida.povo.gente.Rita.estado = "casado")
	conferir("a gravidez aparece no corpo", Aparencia.mudancas[Aparencia.chave("Rita")].barriga > 0.15 if Aparencia.mudancas.has(Aparencia.chave("Rita")) else Aparencia.mudancas[Aparencia.chave(Vida.nome("Rita"))].barriga > 0.15)


# Trinta dias seguidos, com pulos de ano: a vila sempre abre, em qualquer hora, com quem houver.
func muitos_dias() -> void:
	partida.comecar()
	partida.historia_ligada = false
	partida.destino.seed = 5
	var tipos := {}
	for i in 30 if pasta == "" else 10:
		partida.dormir()
		if i % 10 == 9:
			partida.data += 700
		partida.atendidos_hoje = i % 3
		change_scene_to_file("res://vila/vila.tscn")
		await scene_changed
		vila = current_scene
		vida = vila.vida
		await quadros(12)
		for encontro: Dictionary in vida.encontros:
			tipos[encontro.cena.tipo] = true
			vida.abrir(encontro)
			await medir()
			vila.fechar_painel()
		vila.andar_o_dia()
		await quadros(3)
	conferir("dias seguidos sem quebrar, com %s" % [tipos.keys()], livre() and tipos.size() >= (3 if pasta == "" else 0))
	await foto("vila-anos-depois", Vector3(0, 7, 24), Vector3(0, 0, 0))
