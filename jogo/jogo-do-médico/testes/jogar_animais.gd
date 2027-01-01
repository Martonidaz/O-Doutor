extends SceneTree
# Joga os animais, os veículos, o trem e os ritos.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar_animais.gd
# Com "-- donos", "-- bichos", "-- trem" ou "-- ritos" no fim, joga só aquela parte.

const Posse = preload("res://regras/posse.gd")
const Bichos = preload("res://regras/bichos.gd")
const Trem = preload("res://regras/trem.gd")
const Ritos = preload("res://regras/ritos.gd")

var falhas := 0
var partida: Node
var vila: Node3D


func _init() -> void:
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


func abrir(mudar := Callable()) -> void:
	partida.comecar()
	partida.historia_ligada = false
	partida.casos_ligados = false
	partida.vida_ligada = false
	partida.acasos_ligados = false
	partida.valentoes_ligados = false
	partida.visitas_ligadas = false
	partida.acorda_em_casa = false  # o dia começa na rua, ao lado do Alazão
	partida.dia = 8
	partida.cidades_abertas = 5
	partida.cidades_vistas = 5
	partida.fama = 95
	partida.dinheiro = 40
	if mudar:
		mudar.call()
	await recomecar()


func recomecar() -> void:
	change_scene_to_file("res://vila/vila.tscn")
	await scene_changed
	vila = current_scene
	await quadros(20)


func ir(lugar: Vector3) -> void:
	vila.jogador.global_position = Vector3(lugar.x, 0.1, lugar.z)
	vila.jogador.velocity = Vector3.ZERO
	await quadros(4)


# Aperta E e devolve a dica que estava na tela.
func agir() -> String:
	var alvo: Dictionary = vila.alvo_perto()
	if alvo.is_empty():
		return ""
	alvo.acao.call()
	await quadros(4)
	return alvo.dica


func escolher(trecho: String) -> bool:
	await quadros(2)
	for botao: Button in vila.painel.find_children("*", "Button", true, false):
		if trecho in botao.text and botao.is_visible_in_tree() and not botao.disabled:
			botao.pressed.emit()
			await quadros(3)
			return true
	return false


func animal(id: String) -> Node3D:
	return vila.montarias.de_id(id)


func jogar() -> void:
	await process_frame
	partida = root.get_node("Partida")
	partida.arquivo = "user://teste_animais/partida.save"
	DirAccess.make_dir_recursive_absolute("user://teste_animais")
	var pedido := OS.get_cmdline_user_args()
	for parte: String in ["donos", "bichos", "trem", "ritos"]:
		if pedido.is_empty() or parte in pedido:
			await call("testar_" + parte)
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


# --- De quem é, e quem cuida -------------------------------------------------

func testar_donos() -> void:
	await abrir()
	var canela := animal("canela")
	await ir(canela.global_position + Vector3(0.2, 0, 1.3))  # do lado de lá do caminho dos vaqueiros
	conferir("o jumento dos outros diz que tem dono", "de quem" in await agir())
	conferir("o painel dá o nome do dono", "Gerôncio" in vila.painel.get_node("%Texto").text if vila.painel.has_node("%Texto") else vila.painel.visible)
	vila.fechar_painel()
	vila.montarias.montar(canela)
	await quadros(3)
	conferir("sem licença ninguém monta", vila.jogador.cavalo == null)
	var antes: int = partida.dinheiro
	conferir("o aluguel vale na hora", await escolher("aluguel") and partida.dinheiro == antes - 1 and "canela" in partida.emprestados)
	vila.fechar_painel()
	vila.montarias.montar(canela)
	conferir("alugado, monta", vila.jogador.cavalo == canela)
	vila.jogador.apear()

	var corisco := animal("corisco")
	conferir("comprar passa o cavalo para o doutor", Posse.comprar("corisco", partida) and Posse.e_seu("corisco", partida))
	partida.vida = 100
	await ir(corisco.global_position + Vector3(1.3, 0, 0))
	vila.montarias.montar(corisco)
	await quadros(3)
	conferir("quem não sabe montar vai ao chão", vila.jogador.cavalo == null and partida.vida < 100)
	partida.pontos.montaria = 60
	conferir("com nível 3 ele aceita (nível %d)" % partida.nivel("montaria"), partida.nivel("montaria") >= 3)
	vila.montarias.montar(corisco)
	conferir("e corre mais que o Alazão", vila.jogador.cavalo == corisco and corisco.fator() > vila.cavalo.fator())
	vila.jogador.apear()

	# Cuidar: pela frente do Alazão.
	partida.bichos.alazao.fome = 90
	conferir("com fome ele anda mais devagar", is_equal_approx(vila.cavalo.fator() / 0.7, corisco.fator() / 1.2))
	var frente: Vector3 = vila.cavalo.global_position + vila.cavalo.global_basis.z.normalized() * 1.9
	await ir(frente)
	conferir("pela frente se cuida", "Cuidar" in await agir())
	antes = partida.dinheiro
	conferir("o milho custa uma moeda e mata a fome", await escolher("milho") and partida.dinheiro == antes - 1 and partida.bichos.alazao.fome == 30)
	var gosta: int = partida.bichos.alazao.amizade
	conferir("a escova aproxima", await escolher("Escovar") and partida.bichos.alazao.amizade > gosta)
	conferir("a segunda escova do dia não conta", not await escolher("Escovar"))
	vila.fechar_painel()

	# O carro de boi e a jangada.
	for id: String in ["carro_de_boi", "jangada"]:
		var carro := animal(id)
		partida.emprestados.append(id)
		vila.jogador.global_position = carro.global_position + Vector3(0, 0.1, 0)
		vila.montarias.montar(carro)
		conferir("sobe: " + id, vila.jogador.cavalo == carro)
		vila.jogador.braco.rotation.y = PI if id == "carro_de_boi" else -PI / 2
		var de: Vector3 = vila.jogador.global_position
		Input.action_press("frente")
		await quadros(180)
		Input.action_release("frente")
		var andou: float = vila.jogador.global_position.distance_to(de)
		conferir("e anda (%.1f m): %s" % [andou, id], andou > 5.0)
		if id == "jangada":
			conferir("a jangada não encalha nem afunda", vila.jogador.global_position.z >= 612.9 and vila.jogador.boneco.position.y > 0.2)
		else:
			conferir("as rodas giram", absf(carro.rodas[0].rotation.x) > 5.0)
		vila.jogador.apear()
		await quadros(3)

	# O que o seleiro vende também serve nas missões.
	partida.levando = {"missao": "menina", "tipo": "pessoa", "nome": "Rosinha", "animal": ""}
	partida.jornada.menina = 1
	partida.veiculos.append("charrete")
	vila.propriedade.estacionar("charrete")
	vila.montarias.quem_espera()
	var charrete := animal("charrete")
	charrete.global_position = vila.montarias.volume.global_position + Vector3(2, 0, 0)
	vila.montarias.subir()
	conferir("a menina sobe na charrete", charrete.leva == "pessoa" and partida.levando.id == "charrete")
	partida.guardar()
	partida.carregar()
	await recomecar()
	charrete = animal("charrete")
	conferir("e no dia seguinte continua nela, ao lado do doutor", charrete.leva == "pessoa" and charrete.global_position.distance_to(vila.cavalo.global_position) < 4.0)
	vila.jogador.montar(charrete)
	await quadros(10)
	vila.jogador.apear()
	partida.veiculos.erase("charrete")
	vila.propriedade.mudou_de_dono()
	conferir("vendida a charrete, a menina volta a esperar", vila.montarias.volume != null and partida.levando.animal == "")
	partida.levando = {}
	partida.jornada.erase("menina")
	vila.montarias.quem_espera()

	partida.dormir()
	conferir("de noite o emprestado volta", partida.emprestados.is_empty() and Posse.e_seu("corisco", partida))
	partida.guardar()
	partida.comecar()
	conferir("a posse e a amizade ficam guardadas", partida.carregar() and Posse.e_seu("corisco", partida) and partida.bichos.has("corisco"))
	await recomecar()
	conferir("o cavalo comprado amanhece ao lado do Alazão", animal("corisco").global_position.distance_to(vila.cavalo.global_position) < 6.0)
	# Quem tem de tudo ainda acha a roda de capoeira livre.
	await abrir(func() -> void:
		partida.posses.append_array(Posse.LISTA.keys().filter(func(id: String) -> bool: return Posse.LISTA[id].preco > 0))
		partida.veiculos.append_array(["carroca", "velocipede", "charrete"]))
	conferir("nada estacionado dentro da roda", vila.montarias.todos().all(func(quem: Node3D) -> bool:
		return quem.global_position.distance_to(vila.perigo.roda.LUGAR) > 4.0))


# --- Carinho, recusa e ataque ------------------------------------------------

func solto(tipo: String) -> Node3D:
	for bicho: Node3D in vila.get_node("Bichos").get_children():
		if bicho.tipo == tipo:
			return bicho
	return null


func testar_bichos() -> void:
	await abrir(func() -> void: partida.corpo.seed = 7)
	var viu := {}
	for tipo: String in ["bode", "ovelha", "porco", "onca", "cobra", "raposa", "tatu", "veado"]:
		viu[tipo] = solto(tipo) != null
	conferir("há bichos novos no mapa", viu.values().all(func(tem: bool) -> bool: return tem))
	conferir("os do mato não recebem carinho", not solto("onca").manso() and not solto("veado").manso() and solto("bode").manso())
	var foi := {"aceitou": 0, "recusou": 0, "atacou": 0}
	for i in 300:
		partida.feito_hoje.clear()
		partida.bichos.erase("teste")
		partida.pontos.animais = 0
		foi[Bichos.fazer_carinho(partida, "teste", "bode")] += 1
	conferir("um bode estranho aceita, recusa ou ataca (%s)" % foi, foi.aceitou > 200 and foi.recusou > 10 and foi.atacou > 5)
	partida.amigos.erase("teste")

	# A cobra dá o bote em quem pisa perto, e um golpe espanta a onça.
	partida.valentoes_ligados = true
	var cobra := solto("cobra")
	partida.bichos[String(cobra.name)] = {"amizade": -100, "fome": 0}  # assim a chance é 100%
	partida.vida = 100
	await ir(cobra.global_position + Vector3(1.2, 0, 0))
	conferir("a cobra morde", await esperar(func() -> bool: return partida.vida < 100, 300))
	conferir("e o aviso aparece", "bote" in vila.noticias.text)
	var onca := solto("onca")
	partida.bichos[String(onca.name)] = {"amizade": -100, "fome": 0}
	partida.vida = 100
	await ir(onca.global_position + Vector3(5, 0, 0))
	conferir("a onça corre atrás", await esperar(func() -> bool: return onca.estado == "atacando", 120))
	var antes: int = onca.vida
	onca.apanhar(Vector3.ZERO, 1)
	conferir("um golpe faz a onça recuar", onca.estado == "fugindo" and onca.vida == antes - 1)
	onca.largar(1.0)
	partida.valentoes_ligados = false
	partida.visitas_ligadas = false
	partida.acorda_em_casa = false  # o dia começa na rua, ao lado do Alazão

	# Um cachorro bravo vira amigo com comida.
	var bravo := solto("cachorro")
	for bicho: Node3D in vila.get_node("Bichos").get_children():
		if bicho.tipo == "cachorro" and "pedra_branca" in String(bicho.name):
			bravo = bicho
	partida.bichos[String(bravo.name)] = {"amizade": 10, "fome": 70}
	partida.amigos.erase(String(bravo.name))
	bravo.estado = "parado"
	bravo.falta = 9.0
	await ir(bravo.global_position + Vector3(1.0, 0, 0))
	conferir("com fome, a dica oferece um osso", "osso" in vila.montarias.alvo_do_bicho(bravo).dica)
	vila.montarias.alvo_do_bicho(bravo).acao.call()
	await esperar(func() -> bool: return not vila.conversando)
	conferir("comida faz amizade", bravo.amigo())


# --- O trem ------------------------------------------------------------------

func testar_trem() -> void:
	await abrir()
	conferir("em 1878 a linha não chega a Serra Dourada", vila.trem.chefes[0] == null and vila.trem.chefes[1] != null)
	var chefe: Node3D = vila.trem.chefes[2]
	vila.cavalo.global_position = chefe.global_position + Vector3(-4, -0.1, 6)
	await ir(chefe.global_position + Vector3(0.6, 0, 1.0))
	conferir("o chefe da estação atende", "chefe" in await agir())
	var antes: int = partida.dinheiro
	conferir("há bilhete para Barra das Almas", await escolher("Barra das Almas") and partida.dinheiro == antes - 2)
	await esperar(func() -> bool: return vila.trem.andado > 5.0, 1200)
	conferir("o médico vai sentado no vagão", vila.jogador.global_position.distance_to(vila.trem.vagao.global_position) < 1.6 and vila.jogador.boneco.posando)
	conferir("e chega", await esperar(func() -> bool: return not vila.trem.viajando and vila.jogador.ativo, 3000))
	await quadros(60)
	conferir("na estação certa (z %.0f)" % vila.jogador.global_position.z, absf(vila.jogador.global_position.z - 398.0) < 6.0 and partida.cidade == 3)
	conferir("com o cavalo", vila.distancia(vila.cavalo) < 10.0)
	conferir("e em pé, no chão", not vila.jogador.boneco.posando and absf(vila.jogador.global_position.y) < 0.4)
	# Ninguém fica nos trilhos de graça.
	partida.vida = 100
	vila.trem.parado = 0.05
	await quadros(8)
	await ir(Vector3(53.5, 0, vila.trem.trem.position.z + 12.0 * signf(Trem.ESTACOES[vila.trem.para].z - Trem.ESTACOES[vila.trem.de].z)))
	conferir("o trem atropela quem fica na linha", await esperar(func() -> bool: return partida.vida < 100, 600))
	await abrir(func() -> void:
		partida.ano = 1883
		partida.cidades_abertas = 4)
	conferir("em 1883 há três estações", vila.trem.chefes[0] != null)
	conferir("e Fortaleza só com a porteira aberta", Trem.destinos(1, partida) == ([0] as Array[int]))


# --- Os ritos ----------------------------------------------------------------

func testar_ritos() -> void:
	for id: String in Ritos.LISTA:
		await abrir(func() -> void:
			while Ritos.Folclore.dia_da_semana(partida.data) != Ritos.LISTA[id].dia:
				partida.data += 1
			if Ritos.LISTA[id].de >= 14.0:
				partida.atendidos_hoje = partida.vagas)
		conferir("%s: o povo se reúne" % id, vila.ritos.reunidos.has(id))
		if not vila.ritos.reunidos.has(id):
			continue
		partida.vida = 60
		partida.honra = 0
		await ir(vila.ritos.lugar_de(id) + Vector3(0, 0, 3.6))
		var dica: String = await agir()
		conferir("%s: E chega perto (%s)" % [id, dica], "chegar perto" in dica)
		partida.corpo.seed = 1
		conferir("%s: dá para participar" % id, await escolher("Participar"))
		conferir("%s: acaba e conta como foi" % id, await esperar(func() -> bool: return vila.painel.visible and await_texto() != "", 1500))
		conferir("%s: mexe com a honra" % id, partida.honra > 0 and "rito_" + id in partida.feito_hoje)
		await escolher("Seguir")
		conferir("%s: o médico volta a andar" % id, vila.jogador.ativo and not vila.jogador.boneco.posando and vila.jogador.boneco.agachado < 0.01)
	conferir("de segunda-feira não há missa", not Ritos.e_agora("missa", partida.data, 23.0))
	conferir("bêbado passa vergonha", Ritos.como_foi("missa", 0.5, 0.0) == "vexame")


func await_texto() -> String:
	return " ".join(vila.painel.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree() and "Seguir" in b.text).map(func(b: Button) -> String: return b.text))
