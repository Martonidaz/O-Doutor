extends SceneTree
# Joga o mapa novo: as cinco cidades, o mapa grande, os animais de montar, as casas de fé, as missões e os finais.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar_mapa.gd
# Com "-- animais", "-- missoes" ou "-- finais" no fim, joga só aquela parte.

const Cidades = preload("res://regras/cidades.gd")
const Lugares = preload("res://regras/lugares.gd")
const Regras = preload("res://regras/jornada.gd")
const Descoberta = preload("res://regras/descoberta.gd")
const Som = preload("res://som/som.gd")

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
	partida.vida_ligada = false
	partida.dia = 8
	partida.cidades_abertas = 5
	partida.cidades_vistas = 5
	partida.fama = 95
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


func tecla(acao: String) -> void:
	for apertada: bool in [true, false]:
		var evento := InputEventAction.new()
		evento.action = acao
		evento.pressed = apertada
		Input.parse_input_event(evento)
		await quadros(2)


func jogar() -> void:
	await process_frame
	partida = root.get_node("Partida")
	partida.arquivo = "user://teste_mapa_%d/partida.save" % OS.get_process_id()
	partida.acasos_ligados = false
	DirAccess.make_dir_recursive_absolute(partida.arquivo.get_base_dir())
	var partes := {"mundo": testar_mundo, "animais": testar_animais, "missoes": testar_missoes, "finais": testar_finais}
	var pedido := OS.get_cmdline_user_args()
	for parte: String in partes:
		if pedido.is_empty() or parte in pedido:
			await partes[parte].call()
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


# --- O mundo e o mapa --------------------------------------------------------

func testar_mundo() -> void:
	await abrir(func() -> void: partida.ano = 1881)  # depois da seca, o rio corre
	for i in Cidades.LISTA.size():
		await ir(Cidades.LISTA[i].centro + Vector3(1.5, 0, 5))
		conferir("o consultório atende em %s" % Cidades.LISTA[i].nome, partida.cidade == i and vila.tonho.global_position.distance_to(vila.jogador.global_position) < 30.0)
	# Andar mesmo, e não aparecer lá: a ponte aguenta e o rio molha.
	await ir(Vector3(0, 0, Lugares.RIO))
	conferir("a ponte passa por cima da água", vila.jogador.arredores.fundura(vila.jogador.global_position) == 0.0)
	await ir(Vector3(20, 0, Lugares.RIO))
	conferir("fora da ponte, é rio", vila.jogador.arredores.fundura(vila.jogador.global_position) > 0.5)
	await ir(Vector3(10, 0, 632))
	conferir("no mar se nada", vila.jogador.nadando)
	await ir(Vector3(-14, 0, 625))
	conferir("no píer, não", not vila.jogador.nadando)
	var presos: Array[String] = []
	for id: String in vila.jornada.gente:
		var alguem: Node3D = vila.jornada.gente[id]
		await ir(alguem.global_position + alguem.global_basis.z.normalized() * 1.4)
		var alvo: Dictionary = vila.alvo_perto()
		if alvo.get("no") != alguem or absf(vila.jogador.global_position.y) > 0.3:
			presos.append(id)
	conferir("dá para chegar a todos os que esperam %s" % [presos], presos.is_empty())

	partida.mapa_visto = Descoberta.novo()
	await ir(Vector3(0, 0, 5))
	await quadros(40)
	var antes: int = Descoberta.por_cento(partida.mapa_visto)
	conferir("andar descobre o mapa (%d%%)" % antes, antes > 0 and antes < 10)
	conferir("o que não foi visto fica escuro", not Descoberta.visto(partida.mapa_visto, Vector3(0, 0, 540)))
	await tecla("mapa")
	conferir("Tab abre o mapa e o médico para", vila.mapa_grande.visible and not vila.jogador.ativo)
	await tecla("mapa")
	conferir("Tab fecha o mapa", not vila.mapa_grande.visible and vila.jogador.ativo)
	await tecla("mapa")
	await tecla("menu")
	conferir("a tecla do menu também fecha, sem abrir o menu", not vila.mapa_grande.visible and not vila.get_node("Interface/Menu").visible)
	var folha: Rect2 = vila.mapa_grande.folha()
	conferir("o papel mostra do norte ao mar", folha.has_point(vila.mapa_grande.no_papel(Vector3(-57, 0, -40))) and folha.has_point(vila.mapa_grande.no_papel(Vector3(57, 0, 640))))
	partida.guardar()
	var guardado: PackedByteArray = partida.mapa_visto.duplicate()
	partida.comecar()
	partida.carregar()
	conferir("o mapa visto fica guardado", partida.mapa_visto == guardado)

	await abrir(func() -> void:
		partida.fama = 90
		partida.cidades_abertas = 4)
	await ir(Vector3(0, 0, Cidades.PORTEIRAS[3] - 1.5))
	vila.alvo_perto().acao.call()
	conferir("a porteira de Fortaleza pede a carta", "carta" in vila.noticias.text)


# --- Animais de montar -------------------------------------------------------

func animal(tipo: String) -> Node3D:
	return vila.montarias.animais.filter(func(um: Node3D) -> bool: return um.tipo == tipo)[0]


# Cavalga para o sul pela estrada e devolve quantos metros por segundo.
func galopar(quem: Node3D) -> float:
	await ir(Vector3(0, 0, 50))
	quem.global_position = Vector3(1, 0, 50)
	vila.jogador.montar(quem)
	vila.jogador.braco.rotation.y = PI
	Input.action_press("frente")
	await quadros(100)
	var de: float = vila.jogador.global_position.z
	await quadros(60)
	Input.action_release("frente")
	return vila.jogador.global_position.z - de


func testar_animais() -> void:
	await abrir()
	var velozes := {}
	for tipo: String in ["cavalo", "jumento"]:
		velozes[tipo] = await galopar(animal(tipo))
		vila.jogador.apear()
		await quadros(3)
	conferir("o cavalo corre mais que o jumento (%.1f e %.1f m/s)" % [velozes.cavalo, velozes.jumento], velozes.cavalo > velozes.jumento and velozes.jumento > 4.0)
	conferir("o jumento fica do tamanho dele depois de montado", is_equal_approx(animal("jumento").scale.y, 0.84))
	var burro := animal("jumento")
	burro.carregar("carga", burro.barris())
	conferir("a carga atrasa o jumento só um pouco", burro.fator() < 1.5 and burro.fator() > 1.3)
	burro.descarregar()
	conferir("sem a noite de quinta, não há outra mula", vila.montarias.mula == null)

	# Quinta-feira à noite: a data muda até cair no dia certo.
	await abrir(func() -> void:
		partida.marcas.append("viu_mula")
		partida.itens.append("freio")
		while vila.montarias.Folclore.dia_da_semana(partida.data) != vila.montarias.Folclore.QUINTA:
			partida.data += 1
		partida.atendidos_hoje = partida.vagas)
	vila.ceu.marcar(20.0, "verde", true)
	conferir("quinta à noite, a mula aparece no mato", await esperar(func() -> bool: return vila.montarias.mula != null, 200))
	var mula: Node3D = vila.montarias.mula
	if mula == null:
		return
	vila.montarias.montar(mula)
	if partida.pontos.has("montaria"):
		conferir("quem monta mal não monta na mula", vila.jogador.cavalo == null)
		partida.pontos.montaria = 30
	else:
		partida.pontos["montaria"] = 0
		vila.montarias.montar(mula)
		conferir("quem monta mal não monta na mula", vila.jogador.cavalo == null)
		partida.pontos["montaria"] = 30
	var pontos: int = partida.pontos.montaria
	var veloz := await galopar(mula)
	conferir("a mula é o animal mais rápido (%.1f m/s)" % veloz, veloz > velozes.cavalo)
	Input.action_press("frente")
	await quadros(400)
	Input.action_release("frente")
	conferir("cavalgar ensina a montar", partida.pontos.montaria > pontos)
	vila.jogador.apear()


# --- Missões -----------------------------------------------------------------

func gravada(quem: String, texto: String) -> bool:
	return ResourceLoader.exists(Som.arquivo_da_fala(quem, texto))


# Conversa com quem espera na missão e escolhe a resposta que tem esta marca, ou a de número n.
func escolher(id: String, n: int) -> void:
	var m: Dictionary = vila.jornada.missao(id)
	var agora: Dictionary = vila.jornada.etapa(m)
	if agora.is_empty():
		conferir("a missão %s está aberta" % id, false)
		return
	var alguem: Node3D = vila.jornada.gente[id]
	if vila.jogador.cavalo:
		vila.jogador.apear()
	await ir(alguem.global_position + alguem.global_basis.z.normalized() * 1.4)
	var alvo: Dictionary = vila.alvo_perto()
	conferir("%s: %s atende" % [id, agora.quem], alvo.get("no") == alguem)
	vila.jornada.conversar(m)
	if not await esperar(func() -> bool: return vila.painel.visible):
		conferir("%s: a conversa abre" % id, false)
		return
	vila.jornada.escolher(m, agora.respostas[n])
	await quadros(2)
	if agora.respostas[n].has("final"):
		vila.jornada.acabar(m, agora.respostas[n])
		await esperar(func() -> bool: return not vila.conversando or vila.perigo.encerrado, 4000)
	else:
		vila.jornada.fechar(m)
	await quadros(3)


# Põe o que espera no animal, monta e leva até quem está esperando.
func levar(id: String, tipo: String) -> void:
	var quem := animal(tipo)
	conferir("%s: quem vai viajar espera na rua" % id, vila.montarias.volume != null)
	if vila.montarias.volume == null:
		return
	quem.global_position = vila.montarias.volume.global_position + Vector3(1.5, 0, 0)
	vila.montarias.subir()
	conferir("%s: subiu no animal" % id, quem.leva != "" and vila.montarias.volume == null)
	var m: Dictionary = vila.jornada.missao(id)
	vila.jornada.conversar(m)
	conferir("%s: de longe não vale" % id, not vila.painel.visible)
	# Dormir no meio do caminho não perde ninguém.
	partida.guardar()
	partida.carregar()
	await recomecar()
	quem = animal(tipo)
	conferir("%s: continua no animal no dia seguinte" % id, quem.leva != "")
	vila.jogador.montar(quem)
	await ir(vila.jornada.gente[id].global_position + Vector3(2.5, 0, 2.5))
	vila.jogador.apear()


func feita(id: String) -> bool:
	return partida.jornada.get(id, 0) == Regras.FEITA


func testar_missoes() -> void:
	await abrir()
	var textos: Dictionary = vila.jornada.textos
	var mudas: Array[String] = []
	for m: Dictionary in textos.missoes:
		for agora: Dictionary in m.etapas:
			var ditas: Array = [agora.texto]
			for resposta: Dictionary in agora.respostas:
				ditas.append(resposta.fim)
				if resposta.has("falha"):
					ditas.append(resposta.falha.fim)
			for dita: String in ditas:
				if not gravada(agora.quem, dita):
					mudas.append(dita.left(30))
	for fim: Dictionary in textos.finais.values():
		if not gravada("Narrador", fim.texto):
			mudas.append(fim.nome)
	conferir("toda fala das missões tem gravação (faltam %d)" % mudas.size(), mudas.is_empty())

	for m: Dictionary in textos.missoes:
		if m.get("fe", false):
			await escolher(m.id, 0)
	conferir("as seis casas de fé recebem o médico", Regras.casas_de_fe(partida, textos.missoes) == 6)
	conferir("e quem visitou as seis tem a marca", "seis_portas" in partida.marcas)
	conferir("depois, a pessoa continua lá e conversa", vila.jornada.alvos().any(func(alvo: Dictionary) -> bool: return alvo.no == vila.jornada.gente.alufa))

	await escolher("menina", 0)
	await levar("menina", "cavalo")
	await escolher("menina", 0)
	conferir("menina: o cavalo volta vazio", animal("cavalo").leva == "")
	await escolher("menina", 0)
	conferir("menina: acabou", feita("menina") and "menina_salva" in partida.marcas)

	await escolher("agua", 1)
	await levar("agua", "jumento")
	await escolher("agua", 0)
	await escolher("agua", 1)
	conferir("agua: acabou", feita("agua") and "poco_aberto" in partida.marcas)

	await escolher("tambor", 0)
	conferir("tambor: acabou", feita("tambor"))

	for i in 3:
		await escolher("terra", 0)
	await escolher("terra", 0)
	conferir("terra: acabou", feita("terra") and "terra_dita" in partida.marcas)

	partida.cidades_abertas = 4
	vila.get_node("Mapa").atualizar_porteiras()
	await escolher("carta", 0)
	conferir("com a carta, Fortaleza abre", partida.cidades_abertas == 5)

	await escolher("conta", 0)
	conferir("o mapa grande conta o que está em andamento", vila.jornada.andamento().size() == 1)
	await escolher("conta", 0)
	conferir("conta: acabou", feita("conta"))

	await escolher("passageira", 0)
	await levar("passageira", "cavalo")
	await escolher("passageira", 0)
	conferir("passageira: acabou", feita("passageira") and "benedita_livre" in partida.marcas)

	partida.dinheiro = 4
	Regras.viver(partida, {"id": "teste"}, {"dinheiro": -6})
	conferir("ninguém fica devendo", partida.dinheiro == 0)


# --- Os quatro finais --------------------------------------------------------

func testar_finais() -> void:
	for caso: Array in [["licenca", 0, 0], ["aprendiz", 1, 1], ["farsa", 1, 2], ["prisao", 0, 2]]:
		await abrir(func() -> void:
			partida.marcas.append("carta_da_capital")
			partida.jornada.conta = Regras.FEITA)
		await escolher("exame", 0)
		await escolher("exame", caso[1])
		await escolher("exame", caso[1])
		var m: Dictionary = vila.jornada.missao("exame")
		if caso[0] in ["farsa", "prisao"]:  # a sorte decide: aqui ela obedece
			var resposta: Dictionary = m.etapas[3].respostas[2].duplicate()
			resposta.erase("convencer")
			if caso[0] == "prisao":
				resposta = resposta.falha
			vila.jornada.conversar(m)
			await esperar(func() -> bool: return vila.painel.visible)
			vila.jornada.escolher(m, resposta)
			vila.jornada.acabar(m, resposta)
			await esperar(func() -> bool: return not vila.conversando or vila.perigo.encerrado, 4000)
		else:
			var abertas: Array = m.etapas[3].respostas.filter(func(r: Dictionary) -> bool: return Regras.vale(partida, r))
			conferir("%s: só um dos dois finais honestos aparece" % caso[0], abertas.size() == 2 and abertas[0].final == caso[0])
			await escolher("exame", caso[2])
		conferir("final %s" % caso[0], feita("exame") and "final_" + caso[0] in partida.marcas)
		if caso[0] == "prisao":
			var dia: int = partida.dia
			conferir("a mentira descoberta acaba na cadeia", vila.perigo.encerrado and await esperar(func() -> bool: return partida.dia > dia))
			await quadros(30)
		else:
			conferir("%s: depois do fim, o jogo continua" % caso[0], vila.jogador.ativo and not vila.conversando)
