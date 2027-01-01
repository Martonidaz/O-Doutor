extends SceneTree
# Confere a música em cada parte do jogo: menu, abertura, rua, consulta, forró e perseguição.
#   godot --headless --path . --fixed-fps 60 --script res://testes/ouvir.gd

var falhas := 0
var som: Node
var partida: Node


func _init() -> void:
	jogar()


func conferir(nome: String, passou: bool) -> void:
	print("ok     " if passou else "FALHOU ", nome)
	if not passou:
		falhas += 1


func quadros(quantos: int) -> void:
	for i in quantos:
		await process_frame


# O som anda no relógio de verdade, e os quadros do teste correm mais que ele. Por isso, o que
# depende do fim de uma gravação espera pela resposta, por até 10 segundos.
func esperar(condicao: Callable) -> bool:
	var limite := Time.get_ticks_msec() + 10000
	while Time.get_ticks_msec() < limite:
		if condicao.call():
			return true
		await process_frame
	return false


# Os arquivos que estão soando na trilha, com o volume acima do quase silêncio.
func soando() -> Array:
	return som.musicos.filter(func(m: AudioStreamPlayer) -> bool: return m.playing and m.volume_db > -30.0).map(
		func(m: AudioStreamPlayer) -> String: return m.stream.resource_path.get_file().trim_prefix("musica_").trim_suffix(".ogg"))


func abrir(cena: String) -> Node:
	change_scene_to_file(cena)
	await scene_changed
	await quadros(100)
	return current_scene


func jogar() -> void:
	await process_frame
	som = root.get_node("Som")
	partida = root.get_node("Partida")
	partida.vida_ligada = false
	partida.valentoes_ligados = false
	partida.casos_ligados = false
	partida.acasos_ligados = false
	partida.visitas_ligadas = false
	partida.arquivo = "user://teste_ouvir/partida.save"
	partida.historia_ligada = false
	partida.comecar()
	await abrir("res://menu/inicio.tscn")
	conferir("no menu toca o tema", soando() == ["tema"])
	await abrir("res://abertura/abertura.tscn")
	conferir("na abertura toca a estrada, e o tema parou", soando() == ["estrada"])
	var vila := await abrir("res://vila/vila.tscn")
	var primeira := soando()
	conferir("na vila toca música da vila: %s" % [primeira], primeira.size() == 1 and primeira[0] in som.musicas.lugares.olho_dagua)

	# Pula para o fim da música: vem um silêncio, e depois outra.
	som.musicos[0].seek(som.musicos[0].stream.get_length() - 0.2)
	conferir("no fim da música há um silêncio", await esperar(func() -> bool: return soando().is_empty() and not som.descanso.is_stopped()))
	som.descanso.start(0.1)
	await quadros(100)
	conferir("depois vem outra música: %s" % [soando()], soando().size() == 1 and soando() != primeira)

	# Entrar e sair depressa de uma perseguição não pode deixar o jogo mudo.
	som.musica("perseguicao")
	som.musica("olho_dagua")
	await quadros(150)
	conferir("duas trocas seguidas deixam uma música só", soando().size() == 1)

	# A roda de capoeira: um canta, a roda responde, e a trilha da vila se cala por perto.
	var roda: Node3D = vila.perigo.roda
	conferir("de longe a trilha toca, e a letra não aparece", not roda.perto and vila.legenda.text == "")
	vila.jogador.global_position = roda.LUGAR + Vector3(0, 0.1, 4.0)
	await quadros(100)
	roda.som.seek(0.0)
	await quadros(5)
	conferir("na roda de capoeira a trilha se cala", roda.som.playing and roda.perto and soando().is_empty())
	conferir("a música é a de olhar, e o nome aparece", roda.som.stream.resource_path.ends_with("roda_angola.ogg") and vila.legenda.text == "♪ " + roda.musica.titulo)
	for verso: int in [1, roda.musica.coro[0]]:
		roda.som.seek((roda.musica.entrada + (verso + 0.4) * roda.musica.batidas_por_verso) * 60.0 / roda.musica.bpm)
		conferir("o verso %d aparece na hora em que é cantado" % verso, await esperar(func() -> bool: return vila.legenda.text == "♪ " + roda.musica.letra[verso]))
	for ficha: Dictionary in roda.textos.musicas.olhar + roda.textos.musicas.jogar + vila.cantoria.textos.musicas:
		var letra: float = (ficha.entrada + ficha.letra.size() * ficha.batidas_por_verso) * 60.0 / ficha.bpm
		var sobra: float = som.carregar(ficha.arquivo).get_length() - letra
		conferir("%s dura a letra e mais um respiro" % ficha.titulo, sobra > 1.0 and (sobra < 2.5 or ficha.letra.is_empty()))
	var tocou: String = roda.musica.arquivo
	roda.som.seek(roda.som.stream.get_length() - 0.2)
	conferir("no fim da música a roda respira, e a trilha continua calada", await esperar(func() -> bool: return roda.silencio > 0) and roda.perto and soando().is_empty())
	conferir("depois vem outra música da roda", await esperar(func() -> bool: return roda.som.playing and roda.musica.arquivo != tocou) and roda.musica in roda.textos.musicas.olhar)
	roda.ligada = true
	roda.mudar("jogar")
	await quadros(10)
	conferir("dentro da aula a música é a rápida, sem letra na tela", roda.som.playing and roda.som.stream.resource_path.ends_with("roda_sao_bento.ogg") and vila.legenda.text == "")
	roda.ligada = false
	roda.mudar("olhar")
	await quadros(10)
	var tinha: bool = vila.legenda.text.begins_with("♪")
	vila.jogador.global_position = Vector3(0, 0.1, -20)
	await quadros(100)
	conferir("quem vai embora não leva o verso, e a trilha volta", tinha and vila.legenda.text == "" and not roda.perto and soando().size() == 1)

	await vila.abrir_consulta()
	await quadros(100)
	conferir("na consulta a música é outra", soando() == ["consulta"])
	vila.fechar_consulta(vila.lugar_da_consulta.get_child(0))
	await quadros(200)

	partida.atendidos_hoje = 9
	vila = await abrir("res://vila/vila.tscn")
	var forro: Node3D = vila.forro
	conferir("na noite de forró a trilha se cala", forro.ligado and soando().is_empty())
	conferir("e os músicos tocam", forro.som.playing and forro.som.volume_db == forro.VOLUME)
	conferir("o som sai do lugar da sanfona", forro.som.global_position.distance_to(forro.cantor.global_position) < 2.5)
	conferir("antes da voz aparece o nome da música", vila.legenda.text == "♪ " + forro.musica.titulo)
	forro.som.seek((forro.musica.entrada + 1) * 60.0 / forro.musica.bpm)
	await quadros(10)
	conferir("com a voz aparece o primeiro verso", vila.legenda.text == "♪ " + forro.musica.letra[0])
	var tocada: String = forro.musica.arquivo
	forro.som.seek(forro.som.stream.get_length() - 0.2)
	conferir("depois vem outro forró", await esperar(func() -> bool: return forro.musica.arquivo != tocada and forro.som.playing))

	partida.inimigos.append("Firmino")
	vila = await abrir("res://vila/vila.tscn")
	forro = vila.forro
	var capanga: Node3D = vila.perigo.do_papel("capanga")[0]
	capanga.global_position = vila.jogador.global_position + Vector3(4, 0, 0)
	await quadros(90)
	conferir("na perseguição os músicos param", soando() == ["perseguicao"] and forro.som.volume_db < -50.0)
	capanga.queue_free()
	await quadros(120)
	conferir("e voltam quando ela acaba", soando().is_empty() and forro.som.volume_db == forro.VOLUME)
	vila.jogador.global_position = vila.casa.get_node("Entrada").global_position
	await quadros(100)
	conferir("em casa toca a música da casa", soando() == ["casa"])
	vila.jogador.global_position = Vector3(0, 0, 10)
	partida.inimigos.clear()
	partida.dia = 2
	vila = await abrir("res://vila/vila.tscn")
	conferir("noite sem forró tem a sua música: %s" % [soando()], soando().size() == 1 and soando()[0] in som.musicas.lugares.noite)
	await abrir("res://menu/inicio.tscn")
	conferir("de volta ao menu, volta o tema", soando() == ["tema"])
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)
