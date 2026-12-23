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
	var parou := false
	for i in 200:
		await process_frame
		parou = parou or soando().is_empty()
	conferir("no fim da música há um silêncio", parou and not som.descanso.is_stopped())
	som.descanso.start(0.1)
	await quadros(100)
	conferir("depois vem outra música: %s" % [soando()], soando().size() == 1 and soando() != primeira)

	# Entrar e sair depressa de uma perseguição não pode deixar o jogo mudo.
	som.musica("perseguicao")
	som.musica("olho_dagua")
	await quadros(150)
	conferir("duas trocas seguidas deixam uma música só", soando().size() == 1)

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
	await quadros(300)
	conferir("depois vem outro forró", forro.som.playing and forro.musica.arquivo != tocada)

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
