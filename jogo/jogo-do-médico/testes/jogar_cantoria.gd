extends SceneTree
# Quem canta na rua: quem pode, o que toca, quem para para ouvir, e o que faz a música acabar.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar_cantoria.gd
# Com "-- pasta" no fim, e sem --headless, guarda imagens nessa pasta.

const Regras = preload("res://regras/cantoria.gd")

var falhas := 0
var pasta := ""
var vila: Node3D
var cantoria: Node3D
var partida: Node


func _init() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		pasta = OS.get_cmdline_user_args()[0]
		RenderingServer.render_loop_enabled = false
	jogar()


func conferir(nome: String, passou: bool) -> void:
	print("ok     " if passou else "FALHOU ", nome)
	if not passou:
		falhas += 1


func quadros(quantos: int) -> void:
	for i in quantos:
		await physics_frame


# O som anda no relógio de verdade, e os quadros do teste correm mais que ele.
func esperar(condicao: Callable) -> bool:
	var limite := Time.get_ticks_msec() + 10000
	while Time.get_ticks_msec() < limite:
		if condicao.call():
			return true
		await process_frame
	return false


func foto(nome: String, quem: Node3D) -> void:
	if pasta == "":
		return
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.global_position = quem.global_position + cantoria.boneco.global_basis.z * 2.6 + Vector3(0.9, 1.7, 0)
	camera.look_at(quem.global_position + Vector3.UP * 1.1)
	camera.make_current()
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
	RenderingServer.render_loop_enabled = false
	camera.queue_free()


func ficha(arquivo: String) -> Dictionary:
	return cantoria.textos.musicas.filter(func(m: Dictionary) -> bool: return m.arquivo == arquivo)[0]


# Uma pessoa que passa, parada a seis metros do doutor, na rua.
func passante(mulher: bool) -> Dictionary:
	for alguem in vila.perigo.do_papel("passante"):
		if alguem.estado == "passear" and alguem.boneco.usa_saia == mulher:
			alguem.global_position = vila.jogador.global_position + Vector3(0, 0, -6)
			alguem.destino = Vector3.INF
			return {"quem": alguem, "boneco": alguem.boneco, "id": "", "lida": ""}
	return {}


func jogar() -> void:
	await process_frame
	partida = root.get_node("Partida")
	partida.arquivo = "user://teste_cantoria/partida.save"
	partida.historia_ligada = false
	partida.casos_ligados = false
	partida.visitas_ligadas = false
	partida.valentoes_ligados = false
	partida.comecar()
	change_scene_to_file("res://vila/vila.tscn")
	await scene_changed
	vila = current_scene
	cantoria = vila.cantoria
	await quadros(60)
	vila.fechar_painel()
	vila.noticias.text = ""
	vila.legenda.text = ""
	vila.jogador.global_position = Vector3(0, 0, 4)

	# As regras.
	var musicas: Array = cantoria.textos.musicas
	for periodo: String in ["manha", "tarde", "noite"]:
		for mulher: bool in [true, false]:
			conferir("%s, %s: há o que tocar" % [periodo, "mulher" if mulher else "homem"], not Regras.repertorio(musicas, mulher, "", periodo).is_empty())
	conferir("de madrugada ninguém canta", Regras.repertorio(musicas, true, "", "madrugada").is_empty())
	conferir("quem só passa não canta música de trabalho", Regras.repertorio(musicas, true, "", "manha").all(func(m: Dictionary) -> bool: return not m.has("na_lida")))
	conferir("quem lava canta sem instrumento", Regras.repertorio(musicas, true, "lavar", "tarde").map(func(m: Dictionary) -> String: return m.arquivo) == ["canto_lavar"])
	conferir("quem já tem rabeca toca rabeca", Regras.repertorio(musicas, false, "tocar", "noite").map(func(m: Dictionary) -> String: return m.arquivo) == ["canto_rabeca"])
	conferir("a mesma música não vem duas vezes seguidas", Regras.repertorio(musicas, false, "", "manha", "canto_viola").all(func(m: Dictionary) -> bool: return m.arquivo != "canto_viola"))
	conferir("todo instrumento tem pose", musicas.all(func(m: Dictionary) -> bool: return m.instrumento == "" or cantoria.POSES.has(m.instrumento)))

	# O relógio: no fim da espera, alguém canta sozinho.
	passante(false)
	conferir("a rua está calma", cantoria.pode())
	cantoria.falta = 0.05
	conferir("no momento sorteado, alguém começa a cantar", await esperar(func() -> bool: return not cantoria.musica.is_empty()))
	conferir("depois vem uma espera sorteada", await acaba_em_espera())

	# Cada instrumento na mão de alguém.
	for musica: Dictionary in musicas:
		if musica.instrumento == "":
			continue
		var um := passante(musica.quem == "mulher")
		cantoria.cantar(um, musica)
		await quadros(5)
		cantoria.som.seek((musica.entrada + 1.0) * 60.0 / musica.bpm)
		var certo: String = "♪ " + (musica.titulo if musica.letra.is_empty() else musica.letra[0])
		conferir("%s: a letra, ou o nome, aparece na hora" % musica.titulo, await esperar(func() -> bool: return vila.legenda.text == certo))
		var lugar: Vector3 = um.quem.global_position
		await quadros(60)
		conferir("%s: quem toca fica parado, com o instrumento" % musica.titulo, um.quem.global_position.distance_to(lugar) < 0.1 and is_instance_valid(cantoria.peca) and um.boneco.posando)
		await foto(musica.arquivo, um.quem)
		cantoria.parar()
		await quadros(3)
		conferir("%s: no fim, guarda o instrumento e volta a andar" % musica.titulo, cantoria.peca == null and um.quem.estado == "passear" and not um.boneco.posando and vila.legenda.text == "")

	# A trilha se cala por perto, alguém para para ouvir, e dá para deixar uma moeda.
	var quem := passante(false)
	var ouvinte: Node3D = vila.perigo.do_papel("passante").filter(func(a: Node3D) -> bool: return a != quem.quem)[0]
	ouvinte.estado = "passear"
	ouvinte.global_position = quem.quem.global_position + Vector3(2.0, 0, 0)
	cantoria.cantar(quem, ficha("canto_viola"))
	await quadros(90)
	conferir("quem passa perto para e ouve", ouvinte in cantoria.coro and ouvinte.boneco.posando)
	conferir("a trilha da vila se cala", cantoria.perto and root.get_node("Som").musica_atual == "")
	await foto("ouvintes", quem.quem)
	partida.dinheiro = 5
	var honra: int = partida.honra
	cantoria.alvos()[0].acao.call()
	conferir("uma moeda para quem toca", partida.dinheiro == 4 and partida.honra == honra + 1 and cantoria.alvos().is_empty())

	# O que interrompe.
	ouvinte.assustar()
	quem.quem.assustar()
	await quadros(3)
	conferir("um susto acaba com a música", cantoria.musica.is_empty() and quem.quem.estado == "fugir" and not quem.boneco.posando)
	quem = passante(false)
	cantoria.cantar(quem, ficha("canto_sanfona"))
	vila.jogador.global_position += Vector3(0, 0, -60)
	await quadros(3)
	conferir("de longe a música acaba", cantoria.musica.is_empty())
	vila.jogador.global_position = Vector3(0, 0, 4)
	await quadros(3)
	quem = passante(false)
	cantoria.cantar(quem, ficha("canto_berimbau"))
	quem.quem.free()
	await quadros(3)
	conferir("se quem toca some, nada quebra", cantoria.musica.is_empty())

	# Quem trabalha canta sem parar o serviço.
	var id: String = ""
	for um: String in vila.vida.na_lida:
		if not Regras.repertorio(musicas, vila.vida.na_lida[um].boneco.usa_saia, vila.vida.na_lida[um].pose, vila.moradas.quando()).is_empty():
			id = um
	conferir("há alguém trabalhando que sabe cantar: " + id, id != "")
	if id != "":
		var dele: Dictionary = vila.vida.na_lida[id]
		vila.jogador.global_position = dele.boneco.global_position + Vector3(0, 0, 6)
		await quadros(5)
		var musica: Dictionary = Regras.repertorio(musicas, dele.boneco.usa_saia, dele.pose, vila.moradas.quando())[0]
		cantoria.cantar({"quem": dele.boneco, "boneco": dele.boneco, "id": id, "lida": dele.pose}, musica)
		await quadros(60)
		conferir("canta com a ferramenta na mão", cantoria.musica == musica and cantoria.peca == null and dele.boneco.posando and cantoria.alvos().is_empty())
		await foto("lida", dele.boneco)
		cantoria.parar()
		conferir("e continua trabalhando", dele.boneco.posando)
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func acaba_em_espera() -> bool:
	cantoria.parar()
	return cantoria.falta >= Regras.ESPERA.x and cantoria.falta <= Regras.ESPERA.y
