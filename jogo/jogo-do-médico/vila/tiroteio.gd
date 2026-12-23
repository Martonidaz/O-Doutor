extends Node3D
# Tiroteio na praça. Você não tem arma: tem uma mala. Bandidos de um lado, soldados do outro,
# e três feridos no meio. As balas são retas de verdade, e um barril no caminho protege.

const Pessoa = preload("res://vila/pessoa.tscn")
const TEMPO_DE_VIDA := 50.0  # segundos que cada ferido aguenta
const DANO := 14

signal acabou

var vila: Node3D
var ligado := false
var arena := Node3D.new()
var atiradores: Array[Node3D] = []
var feridos: Array[Dictionary] = []
var salvos := 0


func _ready() -> void:
	add_child(arena)


func comecar(lugar: Vector3) -> void:
	arena.global_position = lugar
	salvos = 0
	var couro := {"cor_roupa": Color("6a4428"), "cor_calca": Color("3d2b1d"), "cor_chapeu": Color("5b3820"), "cangaco": true}
	var farda := {"cor_roupa": Color("2f4468"), "cor_calca": Color("2a3148"), "cor_chapeu": Color("1f2a44")}
	for x: float in [-3.0, 0.3, 3.2]:
		atirador(Vector3(x, 0, -13), couro, 0.0)
		atirador(Vector3(x * 0.9, 0, 11.5), farda, PI)
	ferido("Um soldado", Vector3(-2.2, 0, 4.0), farda, Color.WHITE)
	ferido("Um cangaceiro", Vector3(2.4, 0, -6.0), couro, Color.WHITE)
	ferido("Filó", Vector3(0.4, 0, -1.0), {"cor_roupa": Color("d0607a"), "cor_calca": Color("d0607a"), "usa_saia": true, "usa_chapeu": false}, Color.WHITE)
	Partida.vida = maxi(Partida.vida, 60)
	vila.legenda.text = vila.textos.tiroteio.comeca
	Som.musica("perseguicao")
	ligado = true
	await acabou
	ligado = false
	vila.legenda.text = vila.textos.tiroteio.fim[salvos]
	Partida.aplicar({"dinheiro": 0, "honra": 4 * salvos, "fama": 2 * salvos})
	Partida.marcas.append("salvou_%d_no_tiroteio" % salvos)
	await get_tree().create_timer(3.0).timeout
	vila.legenda.text = ""
	arena.queue_free()
	arena = Node3D.new()
	add_child(arena)
	atiradores.clear()
	feridos.clear()


func boneco(lugar: Vector3, veste: Dictionary) -> Node3D:
	var novo := Pessoa.instantiate()
	arena.add_child(novo)
	for campo: String in veste:
		novo.set(campo, veste[campo])
	novo.position = lugar
	novo.posando = true
	return novo


func atirador(lugar: Vector3, veste: Dictionary, giro: float) -> void:
	var novo := boneco(lugar, veste)
	novo.rotation.y = giro
	novo.get_node("%BracoE").rotation_degrees.x = -88
	novo.get_node("%BracoD").rotation_degrees = Vector3(-80, 0, -25)
	var cano := MeshInstance3D.new()
	cano.mesh = BoxMesh.new()
	cano.mesh.size = Vector3(0.045, 0.06, 1.0)
	cano.material_override = preload("res://vila/materiais.gd").madeira(Color("3a2a1e"))
	cano.position = Vector3(-0.2, 1.38, 0.65)
	novo.add_child(cano)
	novo.set_meta("falta", randf_range(0.3, 2.0))
	atiradores.append(novo)


func ferido(nome: String, lugar: Vector3, veste: Dictionary, _cor: Color) -> void:
	var novo := boneco(lugar + Vector3(0, 0.15, 0.85), veste)
	novo.rotation.x = -PI / 2
	var conta := Label3D.new()
	conta.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	conta.font_size = 64
	conta.outline_size = 16
	conta.pixel_size = 0.004
	arena.add_child(conta)
	conta.position = lugar + Vector3.UP * 1.1
	var ponto := Marker3D.new()
	arena.add_child(ponto)
	ponto.position = lugar
	feridos.append({"nome": nome, "boneco": novo, "conta": conta, "no": ponto, "falta": TEMPO_DE_VIDA + 12.0 * feridos.size(), "pronto": false})


# O que E faz perto de um ferido. A vila junta isto aos outros alvos.
func alvos() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	if ligado:
		for alguem in feridos:
			if not alguem.pronto:
				lista.append({"no": alguem.no, "dica": vila.textos.tiroteio.socorrer.format(alguem), "acao": socorrer.bind(alguem)})
	return lista


func socorrer(alguem: Dictionary) -> void:
	await vila.agir(func() -> void:
		await vila.gestos.socorrer(alguem.no.global_position))
	if alguem.pronto or not ligado:
		return
	alguem.pronto = true
	alguem.conta.text = "♥"
	alguem.conta.modulate = Color("9be07a")
	salvos += 1
	Som.tocar("moeda", null, 1.4)


func _physics_process(delta: float) -> void:
	if not ligado:
		return
	for alguem in feridos:
		if alguem.pronto:
			continue
		alguem.falta -= delta
		alguem.conta.text = "%d" % ceili(alguem.falta)
		alguem.conta.modulate = Color("ff6a50") if alguem.falta < 15 else Color.WHITE
		if alguem.falta <= 0:
			alguem.pronto = true
			alguem.conta.text = "†"
	for quem in atiradores:
		var falta: float = quem.get_meta("falta") - delta
		if falta <= 0:
			atirar(quem)
			falta = randf_range(1.4, 3.4)
		quem.set_meta("falta", falta)
	if feridos.all(func(alguem: Dictionary) -> bool: return alguem.pronto) or Partida.vida <= 0:
		acabou.emit()


# A bala é uma reta: sai do cano, erra um pouco e para na primeira coisa que encontra.
func atirar(quem: Node3D) -> void:
	var cano := quem.global_transform * Vector3(-0.2, 1.38, 1.2)
	var frente := quem.global_basis.z.normalized()
	var fim := cano + frente * 26.0 + Vector3(randf_range(-4.5, 4.5), randf_range(-1.0, 0.4), 0)
	var reta := PhysicsRayQueryParameters3D.create(cano, fim, 3)
	var batida := get_world_3d().direct_space_state.intersect_ray(reta)
	if batida:
		fim = batida.position
		if batida.collider == vila.jogador and not vila.perigo.encerrado:
			Partida.vida = maxi(0, Partida.vida - DANO)
			vila.jogador.tremer()
			Som.tocar("golpe")
			if Partida.vida == 0:
				vila.perigo.cair_ou_levantar()
		elif batida.collider is RigidBody3D:
			# O empurrão da bala. Um pote atingido quebra.
			batida.collider.apply_impulse(frente * 6.0, batida.position - batida.collider.global_position)
			if batida.collider.tipo == "pote":
				batida.collider.quebrar()
	Som.tocar("tiro", quem, 1.0, 2.0)
	rastro(cano, fim)


func rastro(de: Vector3, ate: Vector3) -> void:
	var risco := MeshInstance3D.new()
	risco.mesh = BoxMesh.new()
	risco.mesh.size = Vector3(0.02, 0.02, de.distance_to(ate))
	var fogo := StandardMaterial3D.new()
	fogo.albedo_color = Color("ffe9a0")
	fogo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	risco.material_override = fogo
	arena.add_child(risco)
	risco.global_position = (de + ate) / 2
	risco.look_at(ate)
	var clarao := OmniLight3D.new()
	clarao.light_color = Color("ffd080")
	clarao.light_energy = 3.0
	clarao.omni_range = 5.0
	arena.add_child(clarao)
	clarao.global_position = de
	await get_tree().create_timer(0.07).timeout
	if is_instance_valid(risco):
		risco.queue_free()
		clarao.queue_free()
