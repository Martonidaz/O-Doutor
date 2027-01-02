extends SceneTree
# Joga as missões secundárias: conversa, carta, encomenda frágil, companhia, garupa, seguir e emboscada.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar_missoes.gd
# SO=carta joga só uma parte. Com "-- pasta" no fim, e sem --headless, guarda imagens nessa pasta.

const Som = preload("res://som/som.gd")
const Regras = preload("res://regras/missoes.gd")
const PARTES: Array[String] = ["lugares", "ofertas", "carta", "fragil", "conduzir", "seguir", "procurar", "emboscada", "festa", "disputa", "juntar", "tudo", "vozes"]

var falhas := 0
var partida: Node
var vila: Node3D
var missoes: Node3D
var pasta := ""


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


func esperar(condicao: Callable, limite := 1200) -> bool:
	for i in limite:
		if condicao.call():
			return true
		await process_frame
	return false


func livre() -> bool:
	return vila.jogador.ativo and not vila.conversando


func foto(nome: String) -> void:
	if pasta == "":
		return
	await quadros(20)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(pasta.path_join(nome + ".png"))


# Uma vila sem gente de passagem, no dia e na hora pedidos. "passos" põe missões já começadas.
func abrir(dia: int, atendidos: int, passos := {}, mudar := {}) -> void:
	partida.comecar()
	partida.historia_ligada = false
	partida.casos_ligados = false
	partida.vida_ligada = false
	partida.acasos_ligados = false
	partida.dia = dia
	partida.dinheiro = 60
	partida.atendidos_hoje = atendidos
	partida.dado.seed = 7
	for id: String in passos:
		Regras.ir_para(partida, id, passos[id])
	for campo: String in mudar:
		partida.set(campo, mudar[campo])
	change_scene_to_file("res://vila/vila.tscn")
	await scene_changed
	vila = current_scene
	if not vila.is_node_ready():
		await vila.ready
	missoes = vila.missoes
	for alguem in vila.get_node("Gente").get_children():
		alguem.queue_free()
	await quadros(40)


func perto(lugar: Vector3) -> void:
	vila.jogador.global_position = lugar + Vector3(0, 0.05, 0)
	vila.jogador.velocity = Vector3.ZERO
	await quadros(5)


func botoes() -> Array:
	return vila.painel.get_node("%Opcoes").get_children()


func escolher(n: int) -> void:
	botoes()[n].pressed.emit()
	await quadros(5)


# Chega em quem espera por esta missão e aperta E. Devolve se o painel abriu.
func falar(id: String) -> bool:
	if not missoes.cenas.has(id):
		return false
	await perto(missoes.cenas[id].alvo.global_position + Vector3(0.9, 0, 0.9))
	missoes.abrir(id)
	return await esperar(func() -> bool: return vila.painel.visible)


func passo(id: String) -> String:
	return partida.missoes[id].passo if partida.missoes.has(id) else "nada"


func jogar() -> void:
	await process_frame
	partida = root.get_node("Partida")
	partida.arquivo = "user://teste_missoes/partida.save"
	for parte: String in PARTES:
		if OS.get_environment("SO") in ["", parte]:
			await call(parte)
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


# Ninguém nasce dentro de uma parede, e dá para chegar perto de todos.
func lugares() -> void:
	await abrir(3, 1)
	var espaco: PhysicsDirectSpaceState3D = vila.get_world_3d().direct_space_state
	var corpo := CapsuleShape3D.new()
	corpo.radius = 0.4
	corpo.height = 1.6
	var pontos := {}
	for quem: String in missoes.tudo.gente:
		pontos[quem] = missoes.tudo.gente[quem].lugar
	for missao: Dictionary in missoes.tudo.missoes:
		for nome: String in missao.passos:
			var este: Dictionary = missao.passos[nome]
			for i in este.get("lugares", []).size():
				pontos["%s/%s/%d" % [missao.id, nome, i]] = este.lugares[i]
			for i in este.get("rota", []).size():
				pontos["%s/%s/%d" % [missao.id, nome, i]] = este.rota[i]
			if este.has("ate"):
				pontos[missao.id + "/ate"] = este.ate
			if este.has("gente"):
				pontos[missao.id + "/gente"] = este.gente.lugar
	var presos := []
	for nome: String in pontos:
		var pergunta := PhysicsShapeQueryParameters3D.new()
		pergunta.shape = corpo
		pergunta.collision_mask = 1
		pergunta.transform.origin = Vector3(pontos[nome][0], 1.0, pontos[nome][1])
		if not espaco.intersect_shape(pergunta, 1).is_empty():
			var livres := []
			for x in range(-6, 7):
				for z in range(-6, 7):
					pergunta.transform.origin = Vector3(pontos[nome][0] + x * 0.75, 1.0, pontos[nome][1] + z * 0.75)
					if espaco.intersect_shape(pergunta, 1).is_empty():
						livres.append([absf(x) + absf(z), pergunta.transform.origin.x, pergunta.transform.origin.z])
			livres.sort()
			presos.append([nome, livres.slice(0, 2)])  # e onde haveria lugar por perto
	# Quem espera em cima da mesa de jogo ou da loja rouba o E do dono dela.
	var em_cima := []
	for quem: String in missoes.tudo.gente:
		var lugar := Vector3(missoes.tudo.gente[quem].lugar[0], 0, missoes.tudo.gente[quem].lugar[1])
		for dono: Node3D in vila.jogos.rivais.values() + vila.comercio.donos.values():
			if Vector2(dono.global_position.x - lugar.x, dono.global_position.z - lugar.z).length() < 3.5:
				em_cima.append([quem, dono.global_position])
	conferir("ninguém espera em cima de uma loja ou mesa: %s" % [em_cima], em_cima.is_empty())
	conferir("nenhum lugar fica dentro de parede: %s" % [presos], presos.is_empty())


func ofertas() -> void:
	await abrir(3, 1)
	conferir("há estranhos e pedidos na rua: %s" % [missoes.cenas.keys()], missoes.cenas.size() >= 2 and missoes.cenas.size() <= 5)
	conferir("ninguém começou nada ainda", partida.missoes.is_empty() and missoes.placar.text == "")
	var id: String = missoes.cenas.keys()[0]
	await falar(id)
	await foto("oferta")
	await escolher(botoes().size() - 1)
	conferir("dizer 'agora não' guarda a pessoa para amanhã", await esperar(livre) and not missoes.cenas.has(id) and not partida.missoes.has(id))


func carta() -> void:
	await abrir(3, 1, {"carta_do_chico": "inicio"})
	conferir("Chico espera", await falar("carta_do_chico"))
	conferir("primeiro ele pede", vila.painel.get_node("%Titulo").text == "Chico" and botoes().size() == 1)
	await escolher(0)
	await foto("carta")
	conferir("depois vem a carta, com o que dizer", "Barracão" in vila.painel.get_node("%Texto").text and botoes().size() == 5)
	await escolher(0)
	conferir("ler a verdade aproxima", partida.intimidade.Chico >= 14 and partida.honra == 8)
	await escolher(0)
	conferir("e a dívida fica para depois", await esperar(livre) and passo("carta_do_chico") == "divida")
	partida.missoes.carta_do_chico.dia = 1
	missoes.amanhecer()
	conferir("dois dias depois vem o cobrador", passo("carta_do_chico") == "cobrador")
	await abrir(6, 1, {"carta_do_chico": "resposta"})
	await falar("carta_do_chico")
	await escolher(0)
	await foto("escrever")
	await escolher(1)
	await escolher(0)
	await escolher(0)
	conferir("três rodadas com cuidado chegam ao melhor fim", "X torto" in vila.painel.get_node("%Texto").text)
	await escolher(0)
	conferir("a missão acaba", await esperar(livre) and Regras.acabou(partida.missoes, "carta_do_chico") and partida.missoes.carta_do_chico.fim == "sabia")


func fragil() -> void:
	await abrir(3, 1, {"pote_da_socorro": "levar"})
	await perto(Vector3(8, 0, 14.5))
	vila.jogador.braco.rotation.y = -PI / 2
	Input.action_press("frente")
	await quadros(90)
	conferir("andando, o pote não racha", missoes.cenas.pote_da_socorro.rachadura == 0.0)
	Input.action_press("correr")
	await quadros(60)
	await foto("fragil")
	conferir("correndo, racha", missoes.cenas.pote_da_socorro.rachadura > 0.1)
	conferir("e quebra", await esperar(func() -> bool: return passo("pote_da_socorro") == "quebrou", 400))
	Input.action_release("frente")
	Input.action_release("correr")


func conduzir() -> void:
	await abrir(3, 1, {"cego_da_capela": "conduzir"})
	await perto(Vector3(0, 0, 10))
	missoes.limpar("cego_da_capela")
	await quadros(40)
	var velho: Node3D = missoes.cenas.cego_da_capela.junto
	vila.jogador.braco.rotation.y = 0.0
	Input.action_press("frente")
	await quadros(240)
	Input.action_release("frente")
	await foto("conduzir")
	conferir("Seu Anastácio vem atrás", velho.global_position.distance_to(vila.jogador.global_position) < 5.0)
	vila.cavalo.global_position = vila.jogador.global_position + Vector3(1, 0, 0)
	vila.jogador.montar(vila.cavalo)
	conferir("a cavalo, ele sobe na garupa", await esperar(func() -> bool: return velho.na_garupa, 300))
	await foto("garupa")
	await perto(Vector3(0, 0, -19.5))
	conferir("na capela ele desce e pergunta", await esperar(func() -> bool: return vila.painel.visible, 300) and not velho.na_garupa)
	await foto("capela")
	await escolher(2)
	await escolher(0)
	conferir("e a missão acaba", await esperar(livre) and Regras.acabou(partida.missoes, "cego_da_capela"))
	await abrir(5, 1, {"parto_na_roca": "conduzir"})
	missoes.cenas.parto_na_roca.tempo = 0.5
	conferir("quem demora chega tarde", await esperar(func() -> bool: return passo("parto_na_roca") == "tarde", 100))


func seguir() -> void:
	for id: String in ["farinha", "cochichos", "rival_segredo"]:
		await abrir(9, 2, {id: "seguir"})
		var alvo: Node3D = missoes.cenas[id].alvo
		# A 13 metros, o médico escuta sem ser visto: a vista de noite alcança 11.
		var chegou: bool = await esperar(func() -> bool:
			if is_instance_valid(alvo) and not vila.conversando:
				vila.jogador.global_position = alvo.global_position - alvo.boneco.global_basis.z.normalized() * 13.0 + Vector3(0, 0.05, 0)
				vila.jogador.velocity = Vector3.ZERO
			return vila.painel.visible, 9000)
		await foto("seguir-" + id)
		conferir("%s: a rota chega ao fim sem ninguém preso" % id, chegou)
		if chegou:
			await escolher(0)
			await escolher(0)
			conferir("%s: o que se ouviu leva adiante" % id, await esperar(livre) and passo(id) != "seguir")
	await abrir(9, 2, {"farinha": "seguir"})
	var homem: Node3D = missoes.cenas.farinha.alvo
	await esperar(func() -> bool:
		if is_instance_valid(homem) and missoes.cenas.farinha.passo == "seguir":
			vila.jogador.global_position = homem.global_position + homem.boneco.global_basis.z.normalized() * 4.0 + Vector3(0, 0.05, 0)
		return passo("farinha") == "visto", 600)
	conferir("na frente dele, ele vê", passo("farinha") == "visto")


func procurar() -> void:
	await abrir(5, 1, {"galinha_francisca": "procurar"})
	await foto("procurar")
	var cena: Dictionary = missoes.cenas.galinha_francisca
	var errado: int = (cena.certo + 1) % cena.lugares.size()
	await perto(cena.lugares[errado].global_position + Vector3(0.6, 0, 0))
	missoes.procurar("galinha_francisca", errado)
	conferir("no lugar errado não há nada", await esperar(livre, 300) and vila.noticias.text == missoes.textos.nada_aqui)
	await perto(cena.lugares[cena.certo].global_position + Vector3(0.6, 0, 0))
	missoes.procurar("galinha_francisca", cena.certo)
	conferir("no certo está a galinha", await esperar(func() -> bool: return vila.painel.visible, 300))
	await escolher(0)
	await escolher(0)
	conferir("e é hora de devolver", await esperar(livre) and passo("galinha_francisca") == "devolver")


func emboscada() -> void:
	await abrir(8, 2, {"farinha": "vinganca"})
	await perto(Vector3(0, 0, 5))
	conferir("dois homens saem do escuro", await esperar(func() -> bool: return missoes.cenas.farinha.lutando, 600))
	await quadros(30)
	await foto("emboscada")
	for homem: Node in missoes.cenas.farinha.homens.duplicate():
		while homem.estado != "caido":
			homem.apanhar(Vector3.ZERO)
	conferir("vencer leva a Luzia", await esperar(func() -> bool: return passo("farinha") == "depois", 300))
	await abrir(8, 2, {"farinha": "vinganca"})
	await perto(Vector3(0, 0, 5))
	await esperar(func() -> bool: return missoes.cenas.farinha.lutando, 600)
	await perto(Vector3(0, 0, 60))
	conferir("correr para longe também vale", await esperar(func() -> bool: return passo("farinha") == "depois", 300))
	await abrir(9, 1, {"farinha": "vinganca"}, {"missoes": {"farinha": {"passo": "vinganca", "dia": 8, "fim": "", "lutou": true}}})
	conferir("quem caiu acorda com a surra tomada", passo("farinha") == "depois_da_surra")
	await abrir(12, 2, {}, {"sabem": {"Damiao": "ataca"}})
	conferir("quem ataca manda alguém à noite", missoes.cenas.has("emboscada_da_noite") or vila.forro.ligado)


func festa() -> void:
	for caso: Array in [[20, "festa"], [-40, "juizo"]]:
		await abrir(11, 2, {"cochichos": "espera"}, {"honra": caso[0]})
		partida.missoes.cochichos.dia = 9
		missoes.amanhecer()
		conferir("com honra %d, a noite é de %s" % caso, passo("cochichos") == caso[1])
		await quadros(40)
		conferir("a vila está na praça", await falar("cochichos"))
		await foto(caso[1])
		await escolher(0)
		await escolher(0)
		conferir("e acaba", await esperar(livre) and Regras.acabou(partida.missoes, "cochichos"))


# Uma missão que se resolve num passatempo de rua: perder custa e deixa tentar de novo, ganhar leva adiante.
func disputa() -> void:
	for caso: Array in [[-1, "disputa", 57], [0, "disputa", 60], [1, "devolver", 60]]:
		await abrir(5, 1, {"burro_da_aposta": "disputa"})
		conferir("quem espera é o rival de sempre", await falar("burro_da_aposta") and missoes.cenas.burro_da_aposta.alvo == vila.passatempos.rivais.queda)
		conferir("o painel diz o nome dele e oferece a mesa", vila.painel.get_node("%Titulo").text == "Zé Bigorna" and botoes().size() == 2)
		await escolher(0)
		conferir("abre a queda de braço", vila.lugar_da_consulta.get_child_count() == 1)
		vila.lugar_da_consulta.get_child(0).terminou.emit(caso[0])
		await quadros(5)
		await escolher(0)
		conferir("resultado %d leva a %s" % [caso[0], caso[1]], await esperar(livre) and passo("burro_da_aposta") == caso[1] and partida.dinheiro == caso[2])


# As missões que pedem uma coleção andam sozinhas quando ela fica pronta, mesmo que já estivesse pronta antes.
func juntar() -> void:
	await abrir(5, 1, {"naturalista": "inicio"})
	conferir("Vogel espera", await falar("naturalista"))
	await escolher(0)
	await escolher(0)
	conferir("e dá o caderno de campo", await esperar(livre) and "caderno_de_campo" in partida.itens and passo("naturalista") == "desenhar")
	await quadros(40)
	conferir("o canto da tela conta", "0 de 5" in missoes.placar.text)
	partida.andancas.desenhos.assign(["calango", "urubu", "teiu", "tatu"])
	await quadros(40)
	conferir("quatro ainda não bastam", passo("naturalista") == "desenhar" and "4 de 5" in missoes.placar.text)
	partida.andancas.desenhos.append("raposa")
	conferir("com cinco, é hora de mostrar", await esperar(func() -> bool: return passo("naturalista") == "entregar", 100))
	await abrir(5, 1, {"ouro_do_holandes": "gruta"})
	partida.andancas.achados.append("arca")
	conferir("quem já achou a arca só precisa contar", await esperar(func() -> bool: return passo("ouro_do_holandes") == "volta", 100))


# Abre cada conversa de cada missão no jogo de verdade e escolhe cada resposta.
func tudo() -> void:
	var lista: Array = JSON.parse_string(FileAccess.get_file_as_string("res://textos/missoes.json")).missoes
	var ruins := []
	var vistas := 0
	for missao: Dictionary in lista:
		for nome: String in missao.passos:
			var este: Dictionary = missao.passos[nome]
			if este.tipo != "conversa":
				continue
			var hora: int = 2 if "noite" in este.get("periodo", missao.quando.get("periodo", ["tarde"])) else 1
			# Quem mora na vila pode estar fora de casa nesta hora: tenta as outras. O dia 5 não tem forró.
			for tentativa: int in [hora, 2, 0]:
				await abrir(5, tentativa, {missao.id: nome}, {"cidade": int(missao.quando.get("cidade", 0)), "cidades_abertas": 3})
				if missoes.cenas.has(missao.id):
					break
			if not missoes.cenas.has(missao.id):
				ruins.append(missao.id + "/" + nome + " não apareceu")
				continue
			if not missoes.cenas.has(missao.id) or not await falar(missao.id):
				ruins.append(missao.id + "/" + nome + " não abriu")
				continue
			vistas += 1
			var cliques := 0
			while vila.painel.visible and cliques < 8:
				await escolher(0)
				cliques += 1
			if not await esperar(livre, 300):
				ruins.append(missao.id + "/" + nome + " não soltou o controle")
	conferir("as %d conversas abrem e acabam: %s" % [vistas, ruins], ruins.is_empty())


# O jogo e ferramentas/gerar_vozes.py têm de concordar sobre quem diz cada frase.
func vozes() -> void:
	await abrir(5, 1)
	var mudas := []
	var ditas := 0
	for missao: Dictionary in missoes.tudo.missoes:
		for este: Dictionary in missao.passos.values():
			if not este.has("fala"):
				continue
			var frases: Array = [este.fala]
			for vez: Dictionary in este.get("rodadas", []):
				frases.append(vez.pede)
			for resposta: Dictionary in este.get("respostas", []) + este.get("resultados", []):
				frases.append(resposta.fim)
				if resposta.has("falha"):
					frases.append(resposta.falha.fim)
			for frase: String in frases:
				ditas += 1
				if not ResourceLoader.exists(Som.arquivo_da_fala(missoes.voz(este), frase)):
					mudas.append([missoes.voz(este), frase.left(30)])
	conferir("as %d falas das missões têm voz: %s" % [ditas, mudas], mudas.is_empty())
