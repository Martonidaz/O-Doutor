extends SceneTree
# Vive cada festa do ano diante da capela, e vê o enfeite, a dica e o que muda no médico.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar_festejos.gd
# Com "-- pasta" no fim, e sem --headless, guarda imagens nessa pasta.

const Ritos = preload("res://regras/ritos.gd")
const Festejos = preload("res://regras/festejos.gd")

var falhas := 0
var pasta := ""
var partida: Node
var vila: Node3D


func _init() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		pasta = OS.get_cmdline_user_args()[0]
		RenderingServer.render_loop_enabled = false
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


func foto(nome: String, onde: Vector3, olhar: Vector3) -> void:
	if pasta == "":
		return
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.global_position = onde
	camera.look_at(olhar)
	camera.make_current()
	RenderingServer.render_loop_enabled = true
	for i in 4:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
	RenderingServer.render_loop_enabled = false
	camera.queue_free()
	await process_frame


func jogar() -> void:
	await process_frame
	partida = root.get_node("Partida")
	partida.arquivo = "user://teste_festejos/partida.save"
	DirAccess.make_dir_recursive_absolute("user://teste_festejos")
	for id: String in Ritos.FESTAS:
		await testar_festa(id)
	await abrir()
	conferir("num dia comum não há festa na praça", not Ritos.FESTAS.keys().any(func(id: String) -> bool: return vila.ritos.reunidos.has(id)))
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func testar_festa(id: String) -> void:
	await abrir(func() -> void:
		while not id in Festejos.no_dia(partida.data):
			partida.data += 1
		if Ritos.ficha(id).de >= 14.0:
			partida.atendidos_hoje = partida.vagas)
	conferir("%s: o povo se reúne" % id, vila.ritos.reunidos.has(id))
	if not vila.ritos.reunidos.has(id):
		return
	var povo: Node3D = vila.ritos.reunidos[id]
	conferir("%s: a manhã avisa" % id, vila.ritos.textos.ritos[id].hora in vila.noticias.text)
	conferir("%s: tem enfeite e quem conduz" % id, povo.has_node("Enfeite") and povo.has_node("Lider"))
	for alguem in vila.get_node("Gente").get_children() + vila.get_node("Bichos").get_children():
		alguem.queue_free()  # quem passeia ao acaso ficaria com o botão de falar
	partida.vida = 60
	partida.honra = 0
	var fama: int = partida.fama
	await ir(vila.ritos.lugar_de(id) + Vector3(0, 0, 3.6))
	await quadros(150)
	await foto("festa-" + id, povo.to_global(Vector3(2.6, 2.9, 6.4)), povo.to_global(Vector3(0, 1.1, 0)))
	var dica: String = await agir()
	conferir("%s: E chega perto (%s)" % [id, dica], "chegar perto" in dica)
	partida.corpo.seed = 1
	conferir("%s: dá para participar" % id, await escolher("Participar"))
	conferir("%s: acaba e conta como foi" % id, await esperar(func() -> bool: return vila.painel.visible and botoes().any(func(b: Button) -> bool: return "Seguir" in b.text)))
	conferir("%s: muda a honra ou a fama" % id, (partida.honra > 0 or partida.fama > fama) and "rito_" + id in partida.feito_hoje)
	await escolher("Seguir")
	conferir("%s: o médico volta a andar" % id, vila.jogador.ativo and not vila.jogador.boneco.posando and vila.jogador.boneco.agachado < 0.01)


func botoes() -> Array:
	return vila.painel.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree())
