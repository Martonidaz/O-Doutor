extends Node3D
# Uma fogueira feita de lenha, partículas e uma luz que treme.

var luz := OmniLight3D.new()
var tempo := randf() * 10.0


func _ready() -> void:
	for i in 6:
		var acha := MeshInstance3D.new()
		acha.mesh = CapsuleMesh.new()
		acha.mesh.radius = 0.07
		acha.mesh.height = 0.95
		acha.mesh.radial_segments = 8
		acha.mesh.rings = 2
		acha.material_override = preload("res://vila/materiais.gd").madeira(Color("3a2519"))
		acha.rotation = Vector3(1.05, TAU * i / 6, 0)
		acha.position = Vector3(sin(TAU * i / 6), 0, cos(TAU * i / 6)) * -0.22 + Vector3.UP * 0.22
		add_child(acha)
	chama(46, 0.8, 1.7, 0.34, Color("ff8a2a90"), Color("c0300800"))
	chama(14, 2.4, 1.5, 0.035, Color("ffd080"), Color("ff502000"))
	luz.light_color = Color("ff9a45")
	luz.omni_range = 11.0
	luz.position.y = 1.1
	# A sombra desta luz redesenha tudo em volta dela: no celular não há, e de longe se apaga.
	luz.shadow_enabled = not OS.has_feature("mobile")
	luz.distance_fade_enabled = true
	luz.distance_fade_begin = 50.0
	luz.distance_fade_shadow = 25.0
	add_child(luz)


func chama(quantas: int, vida: float, sobe: float, tamanho: float, de: Color, ate: Color) -> void:
	var fogo := CPUParticles3D.new()
	fogo.amount = quantas
	fogo.lifetime = vida
	fogo.mesh = disco(tamanho)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	fogo.material_override = material
	fogo.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	fogo.emission_sphere_radius = 0.2
	fogo.direction = Vector3.UP
	fogo.spread = 14.0
	fogo.gravity = Vector3.ZERO
	fogo.initial_velocity_min = sobe * 0.6
	fogo.initial_velocity_max = sobe
	fogo.scale_amount_curve = Curve.new()
	fogo.scale_amount_curve.add_point(Vector2(0, 1))
	fogo.scale_amount_curve.add_point(Vector2(1, 0.15))
	fogo.color_ramp = Gradient.new()
	fogo.color_ramp.set_color(0, de)
	fogo.color_ramp.set_color(1, ate)
	fogo.position.y = 0.25
	add_child(fogo)


# Um disco que some na borda, sem imagem: a cor de cada ponto já traz a transparência.
static func disco(largura: float) -> ArrayMesh:
	var malha := SurfaceTool.new()
	malha.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 14:
		for k: int in [i + 1, i]:
			var angulo := TAU * k / 14
			malha.set_color(Color(1, 1, 1, 0))
			malha.add_vertex(Vector3(cos(angulo), sin(angulo), 0) * largura / 2)
		malha.set_color(Color.WHITE)
		malha.add_vertex(Vector3.ZERO)
	return malha.commit()


# Duas ondas de ritmos diferentes somadas parecem acaso.
func _process(delta: float) -> void:
	tempo += delta
	luz.light_energy = 2.2 + 0.35 * sin(tempo * 9.0) + 0.25 * sin(tempo * 23.7)
