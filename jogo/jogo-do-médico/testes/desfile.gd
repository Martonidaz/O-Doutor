extends SceneTree
# Fotografa a gente do jogo, para conferir a aparência de cada um. Precisa de janela.
#   godot --path . --script res://testes/desfile.gd
# As imagens vão para a pasta da variável FOTOS, ou para a pasta do usuário do jogo.

const Pessoa = preload("res://vila/pessoa.tscn")
const Aparencia = preload("res://vila/aparencia.gd")
const POR_FOTO := 10

var pasta := OS.get_environment("FOTOS") if OS.has_environment("FOTOS") else OS.get_user_data_dir()
var camera := Camera3D.new()
var mundo := Node3D.new()


func _init() -> void:
	desfilar()


func desfilar() -> void:
	await process_frame
	root.add_child(mundo)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-42, 28, 0)
	sol.shadow_enabled = true
	sol.light_energy = 0.75
	mundo.add_child(sol)
	var ambiente := WorldEnvironment.new()
	ambiente.environment = Environment.new()
	ambiente.environment.background_mode = Environment.BG_COLOR
	ambiente.environment.background_color = Color("cfe0e6")
	ambiente.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.environment.ambient_light_color = Color("fff0dc")
	ambiente.environment.ambient_light_energy = 0.45
	mundo.add_child(ambiente)
	var chao := MeshInstance3D.new()
	chao.mesh = PlaneMesh.new()
	chao.mesh.size = Vector2(60, 60)
	chao.material_override = preload("res://vila/materiais.gd").areia()
	mundo.add_child(chao)
	mundo.add_child(camera)
	camera.fov = 30
	var nomes: Array = Aparencia.ler().pessoas.keys()
	# Cada processo pode cuidar de uma parte das fotos: PARTE=0, 1, 2...
	var parte := int(OS.get_environment("PARTE")) if OS.has_environment("PARTE") else -1
	for i in range(0, nomes.size(), POR_FOTO):
		if parte >= 0 and (i / POR_FOTO) % 4 != parte:
			continue
		await foto("ficha-%02d" % (i / POR_FOTO + 1), nomes.slice(i, i + POR_FOTO))
	if parte > 0:
		quit()
		return
	for i in 3:
		await foto("sorteio-%02d" % (i + 1), range(i * POR_FOTO, (i + 1) * POR_FOTO))
	await foto("andar", preload("res://regras/passada.gd").JEITOS.keys())
	quit()


func foto(nome: String, quem: Array) -> void:
	var fila: Array[Node3D] = []
	for i in quem.size():
		var alguem := Pessoa.instantiate()
		mundo.add_child(alguem)
		alguem.position = Vector3((i - (quem.size() - 1) / 2.0) * 0.98, 0, 0)
		alguem.rotation.y = 0.3 if nome != "andar" else 1.2
		if nome == "andar":
			var ficha := Aparencia.sortear(i, 0, {"andar": quem[i], "usa_saia": false, "bengala": false})
			Aparencia.por(alguem, ficha)
		elif quem[i] is String:
			Aparencia.vestir(alguem, quem[i])
		else:
			Aparencia.por(alguem, Aparencia.sortear(quem[i]))
		alguem.fase = PI / 2 if nome == "andar" else 0.0
		fila.append(alguem)
	var longe := 9.6 * quem.size() / 10.0
	camera.position = Vector3(0, 1.3, longe * 0.8)
	camera.look_at(Vector3(0, 0.98, 0))
	for i in 50:
		if nome == "andar":
			for alguem in fila:
				alguem.animar(1.4, 0.0001 if i else 1.0)
				alguem.fase = PI / 2
		await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [pasta, nome])
	# De perto, só os rostos.
	if nome != "andar":
		for parte in 2:
			camera.position = Vector3((parte * 2 - 1) * 2.45, 1.6, 4.4)
			camera.look_at(Vector3((parte * 2 - 1) * 2.45, 1.48, 0))
			await process_frame
			await process_frame
			root.get_texture().get_image().save_png("%s/%s-rosto-%d.png" % [pasta, nome, parte + 1])
	for alguem in fila:
		alguem.queue_free()
