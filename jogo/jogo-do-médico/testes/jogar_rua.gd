extends SceneTree
# Testa a rua viva: física, cavalo, polícia, capanga, devoto, tratos, cidades e menu.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar_rua.gd

const LIMITE := 1500

var falhas := 0
var vila: Node3D
var jogador: CharacterBody3D
var partida: Node


func _init() -> void:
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


func tocar(acao: String) -> void:
	for apertada: bool in [true, false]:
		var evento := InputEventAction.new()
		evento.action = acao
		evento.pressed = apertada
		Input.parse_input_event(evento)
		await process_frame
		await process_frame


func livre() -> bool:
	return jogador.ativo and not vila.conversando


func botoes() -> Array[Node]:
	return vila.painel.get_node("%Opcoes").get_children()


func abrir_vila() -> void:
	change_scene_to_file("res://vila/vila.tscn")
	await scene_changed
	vila = current_scene
	jogador = vila.jogador
	await quadros(30)


# Espera a vila recomeçar sozinha, depois de preso ou caído.
func esperar_outro_dia() -> void:
	var antiga := vila.get_instance_id()
	await esperar(func() -> bool: return current_scene != null and current_scene.get_instance_id() != antiga)
	vila = current_scene
	jogador = vila.jogador
	await quadros(30)


func do_papel(papel: String) -> Array:
	return vila.perigo.do_papel(papel)


func jogar() -> void:
	await process_frame
	partida = root.get_node("Partida")
	partida.vida_ligada = false
	partida.valentoes_ligados = false
	partida.casos_ligados = false
	partida.acasos_ligados = false
	partida.visitas_ligadas = false
	partida.arquivo = "user://teste_rua/partida.save"
	partida.historia_ligada = false
	DirAccess.remove_absolute(partida.arquivo)
	await testar_inicio()
	await abrir_vila()
	await testar_avisos()
	await testar_arredores()
	await testar_fisica()
	await testar_cavalo()
	await testar_cidades()
	await testar_policia()
	await testar_pedra()
	await testar_capanga()
	await testar_devoto()
	await testar_trato()
	partida.comecar()
	await abrir_vila()
	testar_aparencias()
	await testar_corpos()
	await testar_conversas_de_rua()
	await testar_danca()
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func testar_inicio() -> void:
	change_scene_to_file("res://menu/inicio.tscn")
	await scene_changed
	var inicio := current_scene
	conferir("sem partida guardada, não há Continuar", not inicio.get_node("%Continuar").visible)
	conferir("há um botão para sair do jogo", inicio.get_node("%Sair").visible)
	await testar_opcoes(inicio)
	await testar_partidas(inicio)
	inicio.get_node("%Novo").pressed.emit()
	conferir("Novo jogo pergunta quem chega à vila", inicio.get_node("%Quem").visible)
	inicio.get_node("%Quem").comecar.pressed.emit()
	await scene_changed
	conferir("Novo jogo começa pela abertura", current_scene.name == "Abertura")
	await quadros(60)
	conferir("a abertura mostra a primeira frase", "1878" in current_scene.get_node("%Fala").text)
	# scene_changed só vale para a próxima troca, então espera pelo nome.
	for i in 12:
		if current_scene.pessoas.size() == 5:  # a chegada: aqui a cena corre no tempo dela
			break
		current_scene.avancou.emit()
		for espera in 260:
			await process_frame
			if current_scene == null or current_scene.name != "Abertura":
				break
		if current_scene == null or current_scene.name != "Abertura":
			break
	var mais_perto := INF
	while current_scene != null and current_scene.name == "Abertura":
		var elenco: Array = current_scene.pessoas
		for outro: Node3D in elenco.slice(1):
			mais_perto = minf(mais_perto, elenco[0].global_position.distance_to(outro.global_position))
		await process_frame
	conferir("na chegada, Bento não atravessa ninguém (%.2f m)" % mais_perto, mais_perto > 1.2 and mais_perto < 2.5)
	conferir("a abertura termina na vila", await esperar(func() -> bool: return current_scene != null and current_scene.name == "Vila"))
	partida.dinheiro = 77
	partida.pontos.medicina = 12
	partida.guardar()
	partida.comecar()
	conferir("carregar devolve a partida guardada", partida.carregar() and partida.dinheiro == 77 and partida.nivel("medicina") == 2)
	partida.comecar()


# Três lugares. A partida de quem já jogava, no arquivo antigo, é a do lugar 1.
func testar_partidas(inicio: Node) -> void:
	var painel: Control = inicio.partidas
	var primeiro: String = partida.arquivo
	conferir("o lugar 1 é o arquivo de sempre", partida.arquivo_da(1) == primeiro and primeiro.get_file() == "partida.save")
	partida.comecar()
	partida.dinheiro = 31
	partida.guardar()
	inicio.novo_jogo()
	await quadros(2)
	conferir("Novo jogo com uma partida guardada mostra os lugares", painel.visible and not inicio.get_node("%Coluna").visible and current_scene == inicio)
	conferir("e já deixa escolhido o primeiro lugar vazio", painel.botao_do(2).has_focus())
	conferir("a tela mostra o dinheiro da partida guardada", "31 moedas" in painel.botao_do(1).text and "Olho d'Água" in painel.botao_do(1).text)
	partida.escolher(2)
	partida.dinheiro = 52
	partida.guardar()
	partida.escolher(3)
	FileAccess.open(partida.arquivo, FileAccess.WRITE).store_string("isto não é uma partida")
	painel.abrir(true)
	await quadros(2)
	conferir("com os três ocupados, Novo jogo pede para apagar uma", "Apague" in painel.titulo.text)
	conferir("uma partida estragada avisa e não abre", painel.botao_do(3).disabled and "não abre" in painel.botao_do(3).text)
	painel.apagar(3)
	conferir("o primeiro toque em Apagar só pergunta", FileAccess.file_exists(partida.arquivo_da(3)))
	painel.apagar(3)
	conferir("o segundo apaga só aquela", partida.ocupados() == [1, 2])
	partida.escolher(1)
	conferir("cada lugar guarda a sua: a 1", partida.carregar() and partida.dinheiro == 31)
	partida.escolher(2)
	conferir("cada lugar guarda a sua: a 2", partida.carregar() and partida.dinheiro == 52)
	partida.apagar(1)
	partida.apagar(2)
	partida.escolher(1)
	painel.fechar()
	conferir("sem partidas, fechar traz o varal sem Continuar", inicio.get_node("%Coluna").visible and not inicio.get_node("%Continuar").visible)


func testar_opcoes(inicio: Node) -> void:
	var preferencias := root.get_node("Preferencias")
	var antes: Dictionary = preferencias.valores.duplicate()
	inicio.get_node("%AbrirOpcoes").pressed.emit()
	conferir("as opções abrem no lugar do varal", inicio.opcoes.visible and not inicio.get_node("%Coluna").visible)
	for pagina: String in inicio.opcoes.PAGINAS:
		inicio.opcoes.mostrar(pagina)
		await quadros(2)
		conferir("a página %s cabe no painel" % pagina, inicio.opcoes.conteudo.get_child_count() > 1
			and inicio.opcoes.conteudo.size.y <= inicio.opcoes.conteudo.custom_minimum_size.y + 1)
	for nome: String in preferencias.LISTAS:
		var primeiro: Variant = preferencias.valores[nome]
		for i in preferencias.LISTAS[nome].size():
			preferencias.proximo(nome)
		conferir("a lista %s dá a volta e recomeça" % nome, preferencias.valores[nome] == primeiro)
	conferir("sem nada mudado, o filtro da tela nem existe", not preferencias.filtro.visible)
	preferencias.mudar("daltonico", "protanopia")
	conferir("o modo daltônico liga o filtro", preferencias.filtro.visible)
	preferencias.mudar("daltonico", "nao")
	preferencias.mudar("idioma", "en")
	conferir("em inglês, o menu muda na hora", inicio.opcoes.abas["Som"].atr("Som") == "Sound" and inicio.opcoes.abas["Som"].text == "Som")
	preferencias.mudar("idioma", "pt")
	conferir("e volta ao português", inicio.tr("Som") == "Som")
	preferencias.mudar("qualidade", 0.5)
	preferencias.mudar("quadros", 30)
	conferir("a nitidez e o limite de quadros chegam ao motor", root.scaling_3d_scale == 0.5 and Engine.max_fps == 30)
	inicio.opcoes.restaurar()
	conferir("restaurar volta ao original", preferencias.valores == preferencias.de_fabrica and Engine.max_fps == preferencias.de_fabrica.quadros)
	for nome: String in antes:
		preferencias.mudar(nome, antes[nome])
	inicio.opcoes.fechar()
	conferir("e fechar traz o varal de volta", inicio.get_node("%Coluna").visible)


# Cada aviso aparece, dá tempo de ler e some. O texto continua guardado para o menu.
func testar_avisos() -> void:
	var aviso: Label = vila.noticias
	var guardado := aviso.text
	aviso.text = "Primeira notícia.\nSegunda notícia."
	await quadros(3)
	conferir("uma notícia de cada vez", aviso.frase.text == "Primeira notícia." and aviso.frase.visible)
	conferir("texto maior fica mais tempo", aviso.tempo_de_ler("a".repeat(130)) > aviso.tempo_de_ler("a".repeat(13)))
	vila.conversando = true
	await quadros(3)
	var parado: float = aviso.falta
	await quadros(20)
	conferir("a conversa esconde o aviso e para o relógio", not aviso.frase.visible and aviso.falta == parado)
	vila.conversando = false
	aviso.falta = 0.0
	await quadros(3)
	conferir("depois vem a segunda", aviso.frase.text == "Segunda notícia.")
	aviso.text += "\nTerceira."
	aviso.falta = 0.0
	await quadros(3)
	conferir("uma linha a mais não repete as outras", aviso.frase.text == "Terceira.")
	aviso.falta = 0.0
	await quadros(3)
	conferir("e no fim a tela fica limpa", aviso.frase.text == "" and "Terceira." in aviso.text)
	conferir("o menu guarda o que passou", "Terceira." in vila.get_node("Interface/Menu").agora())
	aviso.text = guardado


func testar_arredores() -> void:
	const Lugares = preload("res://regras/lugares.gd")
	for lugar: Node3D in vila.get_node("Mapa").arredores.get_children():
		var nome := String(lugar.name)
		jogador.global_position = lugar.global_position + Vector3(0, 0.1, 0.8)
		await quadros(10)
		# O ícone que falta sairia trocado, porque find devolve -1.
		conferir("%s tem ícone, chão e algo para ver" % nome,
			nome in vila.get_node("%Minimapa").ICONES and absf(jogador.global_position.y) < 0.6 and vila.alvo_perto().get("no") == lugar)
		await tocar("falar")
		conferir("%s conta o que se vê na seca" % nome, vila.noticias.text == vila.textos.lugares[nome].seca)
	var agua: Node3D = vila.get_node("Mapa").arredores.agua
	var pouca := agua.scale.x
	vila.ceu.marcar(12, "chuva", true)
	conferir("a chuva enche o açude", agua.scale.x > pouca)
	vila.ceu.marcar(12, "seca", true)
	var sem_limite: Array = vila.get_node("Mapa").find_children("*", "MeshInstance3D", true, false).filter(
		func(peca: MeshInstance3D) -> bool: return peca.visibility_range_end == 0.0)
	conferir("tudo o que o mapa constrói some de longe", sem_limite.is_empty())
	conferir("o mato não nasce dentro do açude nem no meio da trilha",
		not Lugares.livre(Vector3(-46, 0, -5)) and not Lugares.livre(Vector3(37, 0, 0)) and Lugares.livre(Vector3(20, 0, 100)))
	await abrir_vila()


func testar_fisica() -> void:
	for alguem in do_papel("passante"):
		alguem.queue_free()  # quem passa pode parar na frente do que se quer empurrar ou pegar
	# Perto dos barris, longe de paredes: empurra com o corpo.
	var barril: RigidBody3D = null
	for solto in vila.get_node("Soltos").get_children():
		if solto.tipo == "caixote" and barril == null:
			barril = solto
	barril.global_position = Vector3(0, 0.3, 4)
	await quadros(20)
	var antes := barril.global_position
	jogador.global_position = Vector3(0, 0, 6)
	jogador.braco.rotation.y = 0.0
	Input.action_press("frente")
	await quadros(75)
	Input.action_release("frente")
	conferir("o médico empurra o caixote (%.2f m)" % antes.distance_to(barril.global_position), antes.distance_to(barril.global_position) > 0.3)
	barril.global_position = Vector3(3.9, 0.3, -3)
	var pote: RigidBody3D = null
	for solto in vila.get_node("Soltos").get_children():
		if solto.tipo == "pote" and pote == null:
			pote = solto
	for bicho in vila.get_node("Bichos").get_children():
		bicho.queue_free()  # um gato mais perto que o pote ganharia o carinho
	pote.global_position = Vector3(1, 0.2, 10)
	pote.linear_velocity = Vector3.ZERO
	await quadros(30)
	jogador.global_position = pote.global_position * Vector3(1, 0, 1) + Vector3(-0.9, 0, 0)
	await quadros(3)
	await tocar("falar")
	await esperar(livre)
	conferir("E pega o pote", vila.na_mao == pote and pote.freeze)
	jogador.global_position = Vector3(0, 0, 9)
	jogador.braco.rotation.y = 0.0
	var numero := pote.get_instance_id()
	await tocar("atacar")
	conferir("o pote arremessado quebra no chão", await esperar(func() -> bool: return not is_instance_id_valid(numero)))
	conferir("a mão fica vazia", vila.na_mao == null)


func testar_cavalo() -> void:
	jogador.global_position = vila.cavalo.global_position + Vector3(1, 0, 0)
	await quadros(3)
	await tocar("falar")
	conferir("E monta no cavalo", jogador.cavalo == vila.cavalo)
	jogador.global_position = Vector3(0, 0, 38)
	jogador.braco.rotation.y = 0.0
	Input.action_press("correr")
	Input.action_press("frente")
	await quadros(100)
	var antes := jogador.global_position
	await quadros(60)
	var andou := antes.distance_to(jogador.global_position)
	Input.action_release("frente")
	Input.action_release("correr")
	conferir("o cavalo galopa a 12,6 m/s (andou %.1f)" % andou, absf(andou - 12.6) < 0.8)
	await quadros(60)
	await tocar("falar")
	conferir("E apeia, e o cavalo fica na rua", jogador.cavalo == null and vila.cavalo.get_parent() == vila)


func testar_cidades() -> void:
	jogador.global_position = Vector3(0, 0, 39)
	jogador.braco.rotation.y = PI
	Input.action_press("frente")
	await quadros(90)
	conferir("a porteira fechada segura", jogador.global_position.z < 42.0)
	partida.aplicar({"dinheiro": 0, "honra": 0, "fama": 20})
	vila.get_node("Mapa").atualizar_porteiras()
	await quadros(90)
	Input.action_release("frente")
	conferir("com fama 70 a porteira abre", partida.cidades_abertas == 2 and jogador.global_position.z > 42.5)
	partida.fama = 10
	partida.aplicar({"dinheiro": 0, "honra": 0, "fama": 0})
	conferir("perder a fama não fecha a cidade", partida.cidades_abertas == 2)
	jogador.global_position = Vector3(4.4, 0, 122)
	await quadros(10)
	conferir("o doente espera em Pedra Branca", partida.cidade == 1 and vila.pode_falar() and "Pedra Branca" in vila.objetivo.text)
	partida.fama = 50
	jogador.global_position = Vector3(0, 0, 10)
	await quadros(5)


func testar_policia() -> void:
	# O pote arremessado antes pode ter pegado em alguém que passava, e isso levanta suspeita.
	partida.suspeita = 0
	vila.perigo.policiar()
	conferir("sem suspeita, sem soldado", partida.procurado() == 0 and do_papel("soldado").is_empty())
	partida.levantar_suspeita(30)
	vila.perigo.policiar()
	await quadros(3)
	conferir("com 30 de suspeita, um soldado", do_papel("soldado").size() == 1 and vila.perigo.estrelas.text == "★☆☆")
	var soldado: Node3D = do_papel("soldado")[0]
	for alguem in do_papel("passante"):
		alguem.queue_free()
	soldado.global_position = Vector3(0, 0, 3)
	soldado.boneco.rotation.y = PI
	jogador.global_position = Vector3(0, 0, 9)
	await quadros(30)
	conferir("de costas, o soldado não vê", soldado.estado != "perseguir")
	soldado.boneco.rotation.y = 0.0
	soldado.falta = 5.0
	soldado.destino = Vector3.INF
	conferir("de frente, ele vê e corre atrás", await esperar(func() -> bool: return soldado.estado == "perseguir"))
	conferir("ao alcançar, a conversa abre", await esperar(func() -> bool: return vila.painel.visible))
	var dia: int = partida.dia
	partida.dinheiro = 20
	botoes()[0].pressed.emit()
	await process_frame
	botoes()[0].pressed.emit()
	await esperar_outro_dia()
	conferir("entregar-se custa um dia e metade das moedas", partida.dia == dia + 1 and partida.dinheiro == 10 and partida.suspeita == 0)


# Errar o alvo não pode fazer a próxima pedra valer por duas.
func testar_pedra() -> void:
	partida.suspeita = 0
	await abrir_vila()
	for alguem in do_papel("passante"):
		alguem.queue_free()
	var pedra: RigidBody3D = vila.get_node("Soltos").get_children().filter(func(solto: Node) -> bool: return solto.tipo == "pedra")[0]
	jogador.global_position = Vector3(0, 0, 9)
	for vez in 2:
		vila.na_mao = pedra
		pedra.reparent(vila)
		pedra.freeze = true
		await vila.atacar()
		await quadros(120)
	conferir("a pedra que errou não guarda alvo", pedra.acertou.get_connections().is_empty())


func testar_capanga() -> void:
	partida.inimigos.append("Firmino")
	await abrir_vila()
	conferir("quem jurou vingança manda alguém", do_papel("capanga").size() == 1)
	var capanga: Node3D = do_papel("capanga")[0]
	for alguem in do_papel("passante"):
		alguem.queue_free()
	jogador.global_position = Vector3(0, 0, 4)
	capanga.global_position = Vector3(0, 0, 0)
	vila.abrir_loja()
	vila.perigo.sofrer(25)
	conferir("ninguém bate em quem está conversando", partida.vida == 100)
	vila.fechar_painel()
	conferir("ele chega e pergunta antes de bater", await esperar(func() -> bool: return vila.perigo.escolha.visible) and partida.vida == 100)
	vila.perigo.escolha.escolher(vila.perigo.escolha.opcoes.size() - 2)  # brigar
	capanga.dificultar(capanga.Dificuldade.NEUTRA)  # a força dele é sorteada, e aqui a conta é de quem é comum
	capanga.vida = capanga.PAPEIS.capanga.vida
	capanga.guarda = 0.0  # aqui quem se testa é o soco
	conferir("o golpe tira vida", await esperar(func() -> bool: return partida.vida == 75))
	jogador.boneco.rotation.y = atan2(capanga.global_position.x - jogador.global_position.x, capanga.global_position.z - jogador.global_position.z)
	for i in 3:
		await quadros(35)
		var ate: Vector3 = capanga.global_position - jogador.global_position
		jogador.boneco.rotation.y = atan2(ate.x, ate.z)
		await tocar("atacar")
		await quadros(10)
	conferir("três socos derrubam o capanga", capanga.estado == "caido")
	conferir("e a rua espera a decisão do médico", await esperar(func() -> bool: return vila.perigo.escolha.visible))
	vila.perigo.escolha.escolher(vila.perigo.escolha.opcoes.size() - 1)
	await esperar(livre)
	await quadros(260)
	conferir("depois dela o capanga vai embora, mas quem o mandou não esquece", do_papel("capanga").is_empty() and partida.inimigos.size() == 1)
	await abrir_vila()
	capanga = do_papel("capanga")[0]
	partida.vida = 25
	capanga.global_position = jogador.global_position + Vector3(0, 0, 2)
	vila.perigo.briga.partir(capanga, false)
	partida.dinheiro = 30
	var dia: int = partida.dia
	await esperar(func() -> bool: return vila.perigo.encerrado)
	await tocar("menu")
	await quadros(320)  # mais que os 4,5 segundos do cartão
	conferir("com o menu aberto, o dia novo espera", paused and partida.dia == dia)
	await tocar("menu")
	await esperar_outro_dia()
	conferir("e o dia novo não começa parado", not paused)
	conferir("cair custa um dia e metade das moedas", partida.dia == dia + 1 and partida.dinheiro == 15 and partida.vida == 100)
	conferir("depois disso ele se dá por satisfeito", partida.inimigos.is_empty())


func testar_devoto() -> void:
	partida.fieis.append("Quiteria")
	partida.levantar_suspeita(30)
	await abrir_vila()
	for alguem in do_papel("passante"):
		alguem.queue_free()
	var devoto: Node3D = do_papel("devoto")[0]
	jogador.global_position = Vector3(0, 0, 5)
	conferir("o devoto vem atrás", await esperar(func() -> bool: return devoto.ate_o_medico().length() < 3.0))
	var soldado: Node3D = do_papel("soldado")[0]
	soldado.global_position = Vector3(0, 0, -8)
	devoto.global_position = Vector3(0, 0, 3)  # entre os dois: de lado, às vezes o soldado passa antes
	soldado.boneco.rotation.y = 0.0
	soldado.falta = 5.0
	soldado.destino = Vector3.INF
	conferir("o devoto segura o soldado", await esperar(func() -> bool: return soldado.preso))
	soldado.queue_free()
	partida.suspeita = 0
	await esperar(func() -> bool: return not vila.painel.visible)
	var moedas: int = partida.dinheiro
	for vez in 2:
		vila.perigo.abordar(devoto)
		await esperar(func() -> bool: return vila.painel.visible)
		if vez == 0:
			botoes()[1].pressed.emit()
			await process_frame
			botoes()[0].pressed.emit()
			await process_frame
	conferir("a oferenda é uma por dia", partida.dinheiro == moedas + 8 and botoes()[1].disabled)
	botoes()[0].pressed.emit()
	await process_frame
	botoes()[0].pressed.emit()
	conferir("mandar o devoto para casa", partida.fieis.is_empty() and livre())


func testar_trato() -> void:
	partida.vendas_ontem = 1
	partida.atendidos_ontem = 2
	await abrir_vila()
	var celeste: Node3D = vila.get_node("Moradores/Celeste")
	conferir("depois de um dia de tônico, a freira espera na chegada", celeste.global_position.z > 9.0)
	conferir("ela fala do que você fez ontem", "garrafa" in vila.argumento("Celeste"))
	vila.propor("Celeste")
	await esperar(func() -> bool: return vila.painel.visible)
	botoes()[0].pressed.emit()
	conferir("aceitar guarda a promessa", partida.promessa == "verdade")
	await process_frame
	botoes()[0].pressed.emit()
	var honra: int = partida.honra
	partida.atender("Tonho", "admitir", "resfriado")
	partida.pendentes.clear()
	partida.dormir()
	conferir("cumprir o trato rende honra e ervas", partida.honra == honra + 9 and partida.mala.ervas == 2 and "verdade_sim" in partida.avisos)


# Ninguém passa por dentro de ninguém: nem quem anda, nem quem está parado, nem o cavalo.
func testar_corpos() -> void:
	var gente := do_papel("passante")
	var um: Node3D = gente[0]
	var outro: Node3D = gente[1]
	um.global_position = Vector3(0, 0, 0)
	outro.global_position = Vector3(0, 0, 4)
	for alguem: Node3D in [um, outro]:
		alguem.falta = 0.0
		alguem.frases = []
	um.destino = Vector3(0, 0, 8)
	outro.destino = Vector3(0, 0, -4)
	for alguem: Node3D in gente.slice(2):
		alguem.queue_free()
	jogador.global_position = Vector3(3, 0, 9)
	var menor := INF
	for i in 300:
		await physics_frame
		menor = minf(menor, um.global_position.distance_to(outro.global_position))
	conferir("dois que se cruzam desviam (%.2f m)" % menor, menor > 0.5 and menor < 1.5 and um.global_position.z > outro.global_position.z)
	um.queue_free()
	outro.queue_free()
	for alvo: Node3D in [vila.get_node("Moradores/Juca"), vila.get_node("Moradores/Zefa"), vila.tonho, vila.cultura.ze, vila.cavalo]:
		jogador.global_position = alvo.global_position * Vector3(1, 0, 1) + Vector3(0, 0, 2)
		jogador.braco.rotation.y = 0.0
		await quadros(2)
		menor = INF
		Input.action_press("frente")
		for i in 70:
			await physics_frame
			menor = minf(menor, vila.distancia(alvo))
		Input.action_release("frente")
		conferir("o médico não atravessa %s (%.2f m)" % [alvo.name, menor], menor > 0.5)
	await abrir_vila()


# Chega perto de cada pessoa da vila e confere se a tecla E serve para ela.
func testar_conversas_de_rua() -> void:
	for quem: String in vila.conversas:
		partida.conversas[quem] = 99  # acabaram as conversas longas: sobram as frases curtas
	var pessoas: Array = vila.get_node("Moradores").get_children() + get_nodes_in_group("prosa") + do_papel("passante")
	var mudos: Array[String] = []
	for alguem: Node3D in pessoas:
		if not alguem.is_visible_in_tree():
			continue
		var responde := false
		for alvo: Dictionary in vila.alvos():
			responde = responde or alvo.no == alguem
		if not responde:
			mudos.append(alguem.name)
	conferir("ninguém é mudo entre %d pessoas %s" % [pessoas.size(), mudos], mudos.is_empty() and pessoas.size() > 25)
	for alguem: Node3D in do_papel("passante").slice(1):
		alguem.queue_free()
	do_papel("passante")[0].global_position = Vector3(0, 0, 1)  # no meio da rua, longe de tudo
	do_papel("passante")[0].falta = INF
	for bicho in vila.get_node("Bichos").get_children():
		bicho.queue_free()
	partida.marcas.append("ouviu_fulozinha")  # sem lenda para contar, Juca diz a prosa de sempre
	partida.feito_hoje.append("jeito:Juca")
	for alguem: Node3D in [vila.get_node("Moradores/Juca"), do_papel("passante")[0], get_nodes_in_group("prosa").filter(func(p: Node3D) -> bool: return p.prosa == "um feirante")[0]]:
		vila.legenda.text = ""
		jogador.global_position = alguem.global_position * Vector3(1, 0, 1) + Vector3(0.9, 0.05, 0)
		await quadros(2)
		await tocar("falar")
		conferir("E conversa com %s: %s" % [alguem.name, vila.legenda.text], jogador.ativo and "\"" in vila.legenda.text)
		conferir("e a conversa acaba", await esperar(func() -> bool: return vila.proseando == null) and alguem.get("estado") in [null, "passear"])
	for alguem: Node3D in do_papel("passante"):
		alguem.queue_free()
	await quadros(2)
	var frente: Vector3 = vila.get_node("Casas/Casa1/Frente").global_position
	jogador.global_position = frente
	await quadros(3)
	conferir("na frente da porta dá para chamar", vila.dica.visible and "Chamar" in vila.dica.text)
	jogador.global_position = frente + Vector3(1.6, 0, 0)
	await quadros(3)
	conferir("no meio da rua, não", not vila.dica.visible or not "Chamar" in vila.dica.text)


func testar_danca() -> void:
	vila.forro.comecar(Vector3(0, 0, 3.5))
	await quadros(3)
	conferir("no forró há uma moça e um vaqueiro sem par", vila.forro.convidados.size() == 2)
	var honra: int = partida.honra
	for caso: Array in [[0, 1.0, true], [1, 0.0, false], [1, 1.0, true]]:
		var par: Node3D = vila.forro.convidados[caso[0]]
		vila.textos.chamar_para_dancar[par.prosa].chance = caso[1]
		jogador.global_position = par.global_position + Vector3(0, 0, 0.9)
		await quadros(3)
		conferir("a dica convida %s" % par.prosa, "para dançar" in vila.dica.text)
		var lugar := par.global_position
		await tocar("falar")
		var dancou := false
		while not livre():
			dancou = dancou or par.global_position.distance_to(lugar) > 0.3
			await process_frame
		conferir("%s %s" % [par.prosa, "dança" if caso[2] else "recusa"], dancou == caso[2] and par.global_position.is_equal_approx(lugar) and jogador.collision_mask == 5)
	conferir("dançar rende honra uma vez por noite", partida.honra == honra + 1)
	partida.comecar()


# Cada morador tem o seu corpo, e o Bento continua com o boneco comum: quem o veste é a história.
func testar_aparencias() -> void:
	var retratos := {}
	var moradores: Array[Node] = vila.get_node("Moradores").get_children()
	for morador: Node3D in moradores:
		retratos[[morador.scale.y, morador.cor_pele, morador.feicoes.get("andar")]] = true
	conferir("os %d moradores são diferentes" % moradores.size(), retratos.size() == moradores.size())
	var peles := {}
	for passante: Node3D in do_papel("passante"):
		peles[passante.boneco.cor_pele] = true
	conferir("os %d passantes têm cada um o seu tom de pele" % peles.size(), peles.size() > 1 and peles.size() == do_papel("passante").size())
	conferir("o Bento é o boneco comum", jogador.boneco.feicoes.is_empty() and jogador.boneco.scale == Vector3.ONE)
