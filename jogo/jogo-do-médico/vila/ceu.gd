extends Node3D
# Pinta o céu, move o sol e faz chover. As contas estão em regras/tempo.gd.

const Fogueira = preload("res://vila/fogueira.gd")
const Tempo = preload("res://regras/tempo.gd")
const Cidades = preload("res://regras/cidades.gd")

var hora := 7.5
var hora_certa := 7.5  # para onde a hora caminha, devagar
var tempo := "estio"
var ambiente: Environment
var sol: DirectionalLight3D
var caatinga: Node3D
var jogador: Node3D
var chuva := CPUParticles3D.new()
var poeira := CPUParticles3D.new()
var pocas := MultiMeshInstance3D.new()
var proximo_raio := 6.0
var clarao := 0.0


func comecar(vila: Node3D) -> void:
	ambiente = vila.get_node("Clima").environment
	sol = vila.get_node("Sol")
	caatinga = vila.get_node("Mapa").caatinga
	jogador = vila.get_node("Jogador")
	var gota := BoxMesh.new()
	gota.size = Vector3(0.012, 0.55, 0.012)
	gota.material = tinta(Color(0.8, 0.87, 0.95, 0.35))
	particulas(chuva, gota, 900, 0.7, Vector3.DOWN, 20.0)
	empocar()
	var areia := tinta(Color(0.95, 0.78, 0.52, 0.8))
	areia.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	areia.vertex_color_use_as_albedo = true
	areia.cull_mode = BaseMaterial3D.CULL_DISABLED
	poeira.material_override = areia
	particulas(poeira, Fogueira.disco(0.05), 130, 6.0, Vector3(1, 0.05, 0.3), 1.6)


func tinta(cor: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = cor
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material


func particulas(quais: CPUParticles3D, forma: Mesh, quantas: int, vida: float, rumo: Vector3, rapidez: float) -> void:
	quais.mesh = forma
	quais.amount = quantas
	quais.lifetime = vida
	quais.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	quais.emission_box_extents = Vector3(12, 1, 12) if rumo == Vector3.DOWN else Vector3(14, 3, 14)
	quais.direction = rumo
	quais.spread = 2.0 if rumo == Vector3.DOWN else 25.0
	quais.gravity = Vector3.ZERO
	quais.initial_velocity_min = rapidez * 0.8
	quais.initial_velocity_max = rapidez
	quais.preprocess = vida  # começa com todas no ar: as que ainda não nasceram apareciam juntas, num ponto preto
	quais.emitting = false
	add_child(quais)


# Poças nas ruas principais: uma forma só, desenhada 20 vezes por cidade, de uma vez.
func empocar() -> void:
	var forma := CylinderMesh.new()
	forma.top_radius = 1.0
	forma.bottom_radius = 1.0
	forma.height = 0.004
	forma.radial_segments = 14
	forma.rings = 0
	var agua := StandardMaterial3D.new()
	agua.albedo_color = Color("5d6a70")
	agua.roughness = 0.08
	agua.metallic = 0.4
	forma.material = agua
	var todas := MultiMesh.new()
	todas.transform_format = MultiMesh.TRANSFORM_3D
	todas.mesh = forma
	todas.instance_count = 20 * Cidades.LISTA.size()
	var dado := RandomNumberGenerator.new()
	dado.seed = 1880
	for i in todas.instance_count:
		var tamanho := Vector3(dado.randf_range(0.25, 0.9), 1, dado.randf_range(0.2, 0.6))
		var centro: Vector3 = Cidades.LISTA[i % Cidades.LISTA.size()].centro
		todas.set_instance_transform(i, Transform3D(Basis(Vector3.UP, dado.randf() * TAU).scaled_local(tamanho),
			centro + Vector3(dado.randf_range(-3.5, 3.5), 0.014, dado.randf_range(-22, 16))))
	pocas.multimesh = todas
	pocas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pocas)


# Vai aos poucos até a hora pedida, ou de uma vez.
func marcar(nova_hora: float, novo_tempo: String, de_uma_vez := false) -> void:
	hora_certa = nova_hora
	tempo = novo_tempo
	if de_uma_vez:
		hora = nova_hora
	caatinga.verdejar(Tempo.TEMPOS[tempo].verde)
	caatinga.get_parent().serras.verdejar(Tempo.TEMPOS[tempo].verde)
	caatinga.get_parent().arredores.encher(Tempo.TEMPOS[tempo].verde)
	chuva.emitting = tempo == "chuva"
	chuva.visible = chuva.emitting
	pocas.visible = chuva.emitting
	poeira.emitting = tempo in ["seca", "estio"]
	poeira.visible = poeira.emitting
	som_do_lugar()
	pintar()


# O relógio anda devagar: um pulinho de cada vez, com uma pintura só. Pintar a cada quadro pesaria no celular.
func acompanhar(nova_hora: float) -> void:
	hora_certa = nova_hora
	if absf(hora - nova_hora) < 0.1:  # um salto maior, como o de uma consulta, _process faz aos poucos
		hora = nova_hora
		pintar()


func som_do_lugar() -> void:
	if tempo == "chuva":
		Som.fundo("ambiente_chuva")
	else:
		Som.fundo("ambiente_noite" if Tempo.de_noite(hora_certa) else "ambiente_dia")


func _process(delta: float) -> void:
	if ambiente == null:
		return
	var antes := hora
	hora = move_toward(hora, hora_certa, delta * 0.5)
	clarao = move_toward(clarao, 0.0, delta * 3.0)
	if hora != antes or clarao > 0:
		pintar()
	for nuvem in [chuva, poeira]:
		nuvem.visible = nuvem.emitting and jogador.global_position.x < 60  # não chove dentro de casa
		nuvem.global_position = jogador.global_position + Vector3.UP * (9.0 if nuvem == chuva else 2.0)
	# As salas ficam longe da vila, para o lado, e têm teto: lá dentro a chuva só se ouve.
	chuva.visible = chuva.emitting and jogador.global_position.x < 60
	if tempo == "chuva":
		proximo_raio -= delta
		if proximo_raio <= 0:
			proximo_raio = randf_range(9.0, 22.0)
			relampago()


# Primeiro a luz, depois o som: a luz chega na hora e o som anda 340 metros por segundo.
func relampago() -> void:
	clarao = 1.0
	await get_tree().create_timer(randf_range(0.6, 2.0)).timeout
	Som.tocar("trovao", null, randf_range(0.8, 1.1), -4.0)


func pintar() -> void:
	var agora := Tempo.ceu(hora)
	var jeito: Dictionary = Tempo.TEMPOS[tempo]
	var tinge := Color(jeito.tinge)
	var pano: ProceduralSkyMaterial = ambiente.sky.sky_material
	pano.sky_top_color = agora.alto * tinge
	pano.sky_horizon_color = agora.horizonte * tinge
	pano.ground_horizon_color = agora.horizonte * tinge
	pano.ground_bottom_color = agora.horizonte.darkened(0.5)
	sol.light_color = agora.luz * tinge
	sol.light_energy = agora.forca * jeito.sol + clarao * 1.4
	if OS.has_feature("mobile"):
		# A sombra desenha tudo de novo; perto dela basta. A do luar é fraca, então basta mais perto ainda.
		sol.directional_shadow_max_distance = 10.0 if Tempo.de_noite(hora) else 25.0
	# O sol nasce de um lado e se põe do outro.
	sol.rotation_degrees = Vector3(-agora.altura, 130.0 - (hora - 6.0) * 9.0, 0)
	ambiente.ambient_light_color = agora.ambiente * tinge
	ambiente.ambient_light_energy = 0.38 + clarao * 0.5
	# De noite a névoa escurece junto com o céu.
	ambiente.fog_light_color = Color(jeito.nevoa) * clampf(agora.horizonte.v * 1.05, 0.18, 1.0) if Tempo.de_noite(hora) else Color(jeito.nevoa).lerp(agora.horizonte, 0.4)
	ambiente.fog_depth_end = jeito.longe
