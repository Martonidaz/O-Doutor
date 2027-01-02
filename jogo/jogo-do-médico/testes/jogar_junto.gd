extends SceneTree
# Dois jogos de verdade, um ligado ao outro neste computador. Este abre a vila e chama o segundo, que é a visita.
#   godot --headless --path . --script res://testes/jogar_junto.gd
# Sem --fixed-fps: a rede corre no relógio de verdade, e as esperas daqui também.

const PASTA := "user://teste_rede/"
const LIMITE := 20000  # milésimos de segundo

var falhas := 0
var visita := "visita" in OS.get_cmdline_user_args()
var rede: Node
var partida: Node
var vila: Node3D


func _init() -> void:
	jogar()


func conferir(nome: String, passou: bool) -> void:
	print("ok     " if passou else "FALHOU ", nome)
	if not passou:
		falhas += 1


func esperar(condicao: Callable, limite := LIMITE) -> bool:
	var fim := Time.get_ticks_msec() + limite
	while Time.get_ticks_msec() < fim:
		if condicao.call():
			return true
		await process_frame
	return false


# Os dois combinam os passos por arquivos: um escreve "pronto", o outro espera.
func avisar(passo: String, texto := "sim") -> void:
	var arquivo := FileAccess.open(PASTA + passo, FileAccess.WRITE)
	arquivo.store_string(texto)


func aviso(passo: String) -> bool:
	return FileAccess.get_file_as_string(PASTA + passo) != "" if FileAccess.file_exists(PASTA + passo) else false


func preparar(nome: String) -> void:
	await process_frame
	rede = root.get_node("Rede")
	partida = root.get_node("Partida")
	rede.arquivo = PASTA + nome + ".cfg"
	rede.nome = nome
	partida.arquivo = PASTA + nome + ".save"
	partida.valentoes_ligados = false
	partida.casos_ligados = false
	partida.vida_ligada = false
	partida.acasos_ligados = false
	partida.visitas_ligadas = false
	partida.historia_ligada = false
	partida.acorda_em_casa = false
	change_scene_to_file("res://vila/vila.tscn")
	await scene_changed
	vila = current_scene


func jogar() -> void:
	if visita:
		await ser_visita()
		return
	DirAccess.make_dir_recursive_absolute(PASTA)
	for velho in DirAccess.get_files_at(PASTA):
		DirAccess.remove_absolute(PASTA + velho)
	await preparar("Ana")
	for alguem: Node in vila.perigo.rua.get_children():
		alguem.queue_free()  # quem passa na rua pode parar na frente da visita e encurtar o passo dela
	conferir("abre a vila", rede.abrir())
	var outro := OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"),
		"--script", "res://testes/jogar_junto.gd", "--", "visita"])
	conferir("a visita chega", await esperar(func() -> bool: return not rede.outros.is_empty(), 60000))
	if rede.outros.is_empty():
		OS.kill(outro)
		quit(1)
		return
	conferir("a visita achou a vila sozinha, pelo nome", FileAccess.get_file_as_string(PASTA + "achou") == "Ana")
	var quem: int = rede.outros.keys()[0]
	conferir("o nome dela vem junto", rede.outros[quem].nome == "Beto")
	conferir("ela aparece na rua", await esperar(func() -> bool: return is_instance_valid(rede.corpos.get(quem)) and rede.corpos[quem].visible))
	await esperar(aviso.bind("parada"))
	var parada := str_to_var(FileAccess.get_file_as_string(PASTA + "parada")) as Vector3
	conferir("no mesmo lugar em que ela está", await esperar(func() -> bool: return rede.corpos[quem].global_position.distance_to(parada) < 0.1))
	conferir("com a roupa dela", rede.outros[quem].roupa.chapeu == "sem_chapeu" and not rede.corpos[quem].boneco.usa_chapeu)
	conferir("sem tapar o caminho", rede.corpos[quem].find_children("*", "CollisionObject3D", true, false).all(func(peca: CollisionObject3D) -> bool: return peca.collision_layer == 0))

	avisar("ande")
	var passada := [0.0, 0.0, Time.get_ticks_usec(), rede.corpos[quem].global_position]
	# Na ordem: a maior velocidade, medida a cada 50 ms, a maior abertura das pernas, e a hora e o lugar da última medida.
	await esperar(func() -> bool:
		var agora: Vector3 = rede.corpos[quem].global_position
		var durou: float = (Time.get_ticks_usec() - passada[2]) / 1e6
		if durou >= 0.05:
			passada[0] = maxf(passada[0], agora.distance_to(passada[3]) / durou)
			passada[2] = Time.get_ticks_usec()
			passada[3] = agora
		passada[1] = maxf(passada[1], absf(rede.corpos[quem].boneco.get_node("%PernaE").rotation.x))
		return aviso("andou"))
	var chegou := str_to_var(FileAccess.get_file_as_string(PASTA + "andou")) as Vector3
	conferir("anda até onde ela andou (%.1f m)" % chegou.distance_to(parada), chegou.distance_to(parada) > 2.0
		and await esperar(func() -> bool: return rede.corpos[quem].global_position.distance_to(chegou) < 0.1))
	conferir("mexendo as pernas (%.2f)" % passada[1], passada[1] > 0.3)
	conferir("sem dar trancos (até %.1f m/s)" % passada[0], passada[0] < 6.0)

	vila.jogador.global_position = chegou + Vector3(1, 0, 0)
	await process_frame
	conferir("a tecla E oferece conversa", vila.alvos().any(func(alvo: Dictionary) -> bool: return alvo.no == rede.corpos[quem] and "Beto" in alvo.dica))
	rede.conversar(quem)
	conferir("dá para dar, trocar e interceder", vila.painel.visible and vila.painel.get_node("%Opcoes").get_child_count() == 6)
	vila.painel.get_node("%Opcoes").get_child(0).pressed.emit()
	conferir("as frases aparecem", vila.painel.visible and vila.painel.get_node("%Opcoes").get_child_count() == rede.textos.frases.size() + 1)
	vila.painel.get_node("%Opcoes").get_child(1).pressed.emit()
	conferir("a frase chega lá e a resposta volta", await esperar(func() -> bool: return "Beto: " in vila.noticias.text))
	conferir("em cima da cabeça dela também", rede.corpos[quem].fala.text == rede.textos.frases[5])

	await esperar(aviso.bind("montou"))
	conferir("montada, vem com o cavalo", await esperar(func() -> bool: return rede.corpos[quem].animal != null and rede.corpos[quem].montaria == "cavalo"))
	paused = true
	avisar("entre")
	conferir("dentro de casa, some da rua, mesmo com o meu menu aberto", await esperar(func() -> bool: return not rede.corpos[quem].visible))
	conferir("e não dá para ir até ela", rede.impedimento(quem) != "")
	paused = false
	avisar("volte")
	await esperar(func() -> bool: return rede.corpos[quem].visible)
	conferir("de volta à rua, dá para ir", rede.impedimento(quem) == "")
	vila.jogador.global_position = Vector3(-3, 0, -20)
	rede.ir_ate(quem)
	conferir("ir até ela chega ao lado", await esperar(func() -> bool: return vila.jogador.global_position.distance_to(rede.corpos[quem].global_position) < 1.6))
	await esperar(func() -> bool: return not vila.conversando)

	# O cavalo dela, montado, também não segura ninguém.
	conferir("nada nela esbarra", rede.corpos[quem].find_children("*", "CollisionObject3D", true, false).all(func(peca: CollisionObject3D) -> bool: return peca.collision_layer == 0))
	reload_current_scene()
	await scene_changed
	vila = current_scene
	conferir("na manhã seguinte ela continua na vila", await esperar(func() -> bool: return is_instance_valid(rede.corpos.get(quem)) and rede.corpos[quem].is_inside_tree() and rede.corpos[quem].visible))
	rede.mover.rpc_id(quem, PackedFloat32Array([NAN]))
	rede.dizer.rpc_id(quem, 999)
	rede.apresentar.rpc_id(quem, rede.Regras.VERSAO, {"nome": 5, "roupa": "x"})
	avisar("saia")
	conferir("ela sai e o boneco vai embora", await esperar(func() -> bool: return rede.outros.is_empty() and rede.corpos.is_empty()))
	conferir("a visita também passou", await esperar(aviso.bind("fim")) and FileAccess.get_file_as_string(PASTA + "fim") == "0")
	rede.sair()
	conferir("fechar devolve o jogo de um só", rede.estado == rede.SOZINHO and not multiplayer_ligado())
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func multiplayer_ligado() -> bool:
	return rede.multiplayer.multiplayer_peer is ENetMultiplayerPeer


func ser_visita() -> void:
	await preparar("Beto")
	partida.aparencia.chapeu = "sem_chapeu"
	rede.procurar()
	await esperar(func() -> bool: return not rede.achadas.is_empty())
	conferir("acha a vila na rede", rede.achadas.size() == 1)  # uma só, mesmo com vários caminhos até ela
	avisar("achou", rede.achadas.values()[0].nome)
	rede.entrar(rede.achadas.keys()[0])
	conferir("entra", await esperar(func() -> bool: return rede.estado == rede.VISITA and not rede.outros.is_empty()))
	conferir("a vila de Ana toma o lugar da dela", await esperar(func() -> bool: return partida.e_visita() and rede.vila() != null and rede.vila() != vila))
	vila = current_scene
	var jogador: CharacterBody3D = vila.jogador
	jogador.global_position = Vector3(2, 0, 6)
	await create_timer(0.5).timeout  # a física pode tirá-lo de dentro de alguma coisa
	avisar("parada", var_to_str(jogador.global_position))
	await esperar(aviso.bind("ande"))
	Input.action_press("frente")
	await create_timer(1.0).timeout
	Input.action_release("frente")
	await create_timer(0.5).timeout
	avisar("andou", var_to_str(jogador.global_position))
	conferir("a frase de Ana chega", await esperar(func() -> bool: return "Ana: " in vila.noticias.text))
	rede.dizer.rpc(5)
	jogador.montar(vila.cavalo)
	avisar("montou")
	await esperar(aviso.bind("entre"))
	jogador.apear()
	var rua := jogador.global_position
	jogador.global_position = vila.casa.get_node("Entrada").global_position
	await esperar(aviso.bind("volte"))
	jogador.global_position = rua
	await esperar(aviso.bind("saia"))
	await create_timer(0.3).timeout
	conferir("o que Ana mandou errado não quebrou nada", rede.outros[1].nome == "Doutor" and rede.corpos[1].is_inside_tree())
	rede.sair()
	conferir("a vila dela volta", await esperar(func() -> bool: return rede.vila() != null and rede.vila() != vila) and not partida.e_visita() and rede.estado == rede.SOZINHO)
	avisar("fim", str(falhas))
	quit(falhas)
