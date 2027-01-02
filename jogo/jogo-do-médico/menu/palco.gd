extends SubViewportContainer
# Um pedaço de mundo à parte, com sol e câmera, para mostrar bonecos dentro de um menu.

const Pessoa = preload("res://vila/pessoa.tscn")

var mundo := SubViewport.new()
var camera := Camera3D.new()


func _init() -> void:
	stretch = true
	mouse_filter = MOUSE_FILTER_IGNORE
	mundo.own_world_3d = true
	mundo.transparent_bg = true
	mundo.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(mundo)
	var ar := WorldEnvironment.new()
	ar.environment = Environment.new()
	ar.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ar.environment.ambient_light_color = Color("fff0d8")
	ar.environment.ambient_light_energy = 0.55
	mundo.add_child(ar)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-35, 25, 0)
	sol.light_energy = 0.9
	mundo.add_child(sol)
	camera.fov = 27.0
	mundo.add_child(camera)


# Escondido, não gasta a placa.
func ligar(sim: bool) -> void:
	mundo.render_target_update_mode = SubViewport.UPDATE_ALWAYS if sim else SubViewport.UPDATE_DISABLED


func por(x := 0.0) -> Node3D:
	var novo: Node3D = Pessoa.instantiate()
	novo.cor_chapeu = Color("1d1a1a")
	novo.cor_pele = Color("c08d66")
	novo.position.x = x
	mundo.add_child(novo)
	return novo
