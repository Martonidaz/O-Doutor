extends SceneTree
# Desenha a vila de novo, só com mundo.json e mundo.bin, e guarda imagens para comparar com a do jogo.
#   FOTOS=/tmp/fotos xvfb-run godot --path jogo/* --rendering-method gl_compatibility --script unreal/testes/ver_mundo.gd
# Sem ORIGINAL, as imagens são dos arquivos exportados. Com ORIGINAL=1, são da vila de verdade.

const PASTA := "res://../../unreal/ODoutor/Content/Dados/"
const VISTAS := {"praca": [Vector3(4, 3, 22), Vector3(0, 1.5, 0)], "consultorio": [Vector3(3, 2.2, 14), Vector3(0, 1.2, 6)],
	"alto": [Vector3(0, 45, 60), Vector3(0, 0, 10)], "pedra_branca": [Vector3(4, 4, 145), Vector3(0, 1, 110)]}

var mundo: Dictionary
var numeros: PackedByteArray
var malhas := {}
var tintas := {}


func _init() -> void:
	ver()


func ver() -> void:
	RenderingServer.render_loop_enabled = false
	await process_frame
	var cena: Node3D
	if OS.has_environment("ORIGINAL"):
		root.get_node("Partida").vida_ligada = false
		change_scene_to_file("res://vila/vila.tscn")
		await scene_changed
		cena = current_scene
		for i in 20:
			await process_frame
		cena.get_node("Interface").hide()
	else:
		cena = montar()
		root.add_child(cena)
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.fov = 65
	for nome: String in VISTAS:
		camera.look_at_from_position(VISTAS[nome][0], VISTAS[nome][1])
		camera.make_current()
		RenderingServer.render_loop_enabled = true  # sem placa de vídeo cada desenho é lento: só os necessários
		for i in 2:
			await process_frame
		RenderingServer.render_loop_enabled = false
		root.get_texture().get_image().save_png("%s/%s-%s.png" % [OS.get_environment("FOTOS"), nome, "jogo" if OS.has_environment("ORIGINAL") else "exportado"])
	quit()


func montar() -> Node3D:
	mundo = JSON.parse_string(FileAccess.get_file_as_string(PASTA + "mundo.json"))
	numeros = FileAccess.get_file_as_bytes(PASTA + "mundo.bin")
	var tudo := Node3D.new()
	for peca: Dictionary in mundo.pecas:
		tudo.add_child(pedaco(peca.m, peca.c, lugar(peca.t)))
	for grupo: Dictionary in mundo.multidoes:
		var copias := MultiMesh.new()
		copias.transform_format = MultiMesh.TRANSFORM_3D
		copias.mesh = malha(grupo.m)
		copias.instance_count = int(grupo.n)
		for i in int(grupo.n):
			var t := []
			for k in 12:
				t.append(numeros.decode_float(int(grupo.p) + (i * 12 + k) * 4))
			copias.set_instance_transform(i, lugar(t))
		var no := MultiMeshInstance3D.new()
		no.multimesh = copias
		if grupo.c >= 0:
			no.material_override = tinta(grupo.c)
		tudo.add_child(no)
	var nomes: Array = mundo.pessoas.keys()
	for i in mini(nomes.size(), 36):  # uma parte da gente em fila, na rua
		var boneco := pessoa(mundo.pessoas[nomes[i]])
		boneco.position = Vector3(-3 + (i % 9) * 0.8, 0, 12 - i / 9 * 1.5)
		tudo.add_child(boneco)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, 30, 0)
	tudo.add_child(sol)
	var clima := WorldEnvironment.new()
	clima.environment = Environment.new()
	clima.environment.background_mode = Environment.BG_COLOR
	clima.environment.background_color = Color(0.94, 0.81, 0.61)
	clima.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	clima.environment.ambient_light_color = Color(0.85, 0.7, 0.55)
	clima.environment.ambient_light_energy = 0.6
	tudo.add_child(clima)
	return tudo


func pessoa(ficha: Dictionary) -> Node3D:
	var boneco := Node3D.new()
	boneco.scale = Vector3(ficha.tamanho[0], ficha.tamanho[1], ficha.tamanho[2])
	var juntas: Array[Node3D] = []
	for junta: Dictionary in ficha.juntas:
		var no: Node3D = pedaco(junta.m, junta.c, lugar(junta.t)) if junta.has("m") else Node3D.new()
		no.transform = lugar(junta.t)
		(boneco if junta.pai < 0 else juntas[junta.pai]).add_child(no)
		juntas.append(no)
	return boneco


func pedaco(qual: int, coberto: int, onde: Transform3D) -> MeshInstance3D:
	var no := MeshInstance3D.new()
	no.mesh = malha(qual)
	no.transform = onde
	if coberto >= 0:
		no.material_override = tinta(coberto)
	return no


func lugar(t: Array) -> Transform3D:
	return Transform3D(Vector3(t[0], t[1], t[2]), Vector3(t[3], t[4], t[5]), Vector3(t[6], t[7], t[8]), Vector3(t[9], t[10], t[11]))


func malha(qual: int) -> ArrayMesh:
	if malhas.has(qual):
		return malhas[qual]
	var nova := ArrayMesh.new()
	for s: Dictionary in mundo.malhas[qual].s:
		var partes := []
		partes.resize(Mesh.ARRAY_MAX)
		var pontos := PackedVector3Array()
		var normais := PackedVector3Array()
		var cores := PackedColorArray()
		for i in int(s.n):
			var p := int(s.p) + i * 36
			pontos.append(Vector3(numeros.decode_float(p), numeros.decode_float(p + 4), numeros.decode_float(p + 8)))
			normais.append(Vector3(numeros.decode_float(p + 12), numeros.decode_float(p + 16), numeros.decode_float(p + 20)))
			cores.append(Color(numeros[p + 24] / 255.0, numeros[p + 25] / 255.0, numeros[p + 26] / 255.0, numeros[p + 27] / 255.0))
		partes[Mesh.ARRAY_VERTEX] = pontos
		partes[Mesh.ARRAY_NORMAL] = normais
		partes[Mesh.ARRAY_COLOR] = cores
		partes[Mesh.ARRAY_INDEX] = numeros.slice(int(s.i), int(s.i) + int(s.k) * 4).to_int32_array()
		nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, partes)
		nova.surface_set_material(nova.get_surface_count() - 1, tinta(s.t))
	malhas[qual] = nova
	return nova


func tinta(qual: int) -> StandardMaterial3D:
	if tintas.has(qual):
		return tintas[qual]
	var ficha: Dictionary = mundo.materiais[qual]
	var nova := StandardMaterial3D.new()
	nova.albedo_color = Color(ficha.cor[0], ficha.cor[1], ficha.cor[2], ficha.cor[3])
	nova.roughness = ficha.aspereza
	nova.vertex_color_use_as_albedo = ficha.has("pintada")
	if ficha.has("transparente"):
		nova.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if ficha.has("dois_lados"):
		nova.cull_mode = BaseMaterial3D.CULL_DISABLED
	if ficha.has("textura"):
		nova.albedo_texture = ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(PASTA + "texturas/%s.png" % ficha.textura)))
		nova.uv1_triplanar = true
		nova.uv1_world_triplanar = ficha.no_mundo == 1
		nova.uv1_scale = Vector3(ficha.escala[0], ficha.escala[1], ficha.escala[2])
	tintas[qual] = nova
	return nova
