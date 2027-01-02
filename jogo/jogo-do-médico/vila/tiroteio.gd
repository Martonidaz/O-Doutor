extends Node3D
# Tiroteio na praça. Você não tem arma: tem uma mala. Bandidos de um lado, soldados do outro,
# e três feridos no meio. As balas são retas de verdade, e um barril no caminho protege.

const Pessoa = preload("res://vila/pessoa.tscn")
const Aparencia = preload("res://vila/aparencia.gd")
const Filme = preload("res://vila/filme.gd")
const TEMPO_DE_VIDA := 50.0  # segundos que cada ferido aguenta
const DANO := 14

static var NUVEM := nuvem()

signal acabou

var vila: Node3D
var ligado := false
var atirando := false  # no filme há bala, mas o jogo ainda não começou
var filme := Filme.new()
var arena := Node3D.new()
var atiradores: Array[Node3D] = []
var feridos: Array[Dictionary] = []
var salvos := 0


# Um círculo que vai do branco ao transparente, do meio para a borda.
static func nuvem() -> GradientTexture2D:
	var desenho := GradientTexture2D.new()
	desenho.gradient = Gradient.new()
	desenho.gradient.set_color(0, Color.WHITE)
	desenho.gradient.set_color(1, Color(1, 1, 1, 0))
	desenho.fill = GradientTexture2D.FILL_RADIAL
	desenho.fill_from = Vector2(0.5, 0.5)
	desenho.fill_to = Vector2(1.0, 0.5)
	desenho.width = 64
	desenho.height = 64
	return desenho


func _ready() -> void:
	add_child(arena)
	filme.tiroteio = self
	add_child(filme)


# Os soldados vêm da igreja, e o bando, do telhado da venda, como Januário e Pé-de-Vento contaram.
func montar(lugar: Vector3) -> void:
	arena.global_position = lugar
	for x: float in [-3.0, 0.3, 3.2]:
		atirador(Vector3(x, 0, -13), "Um soldado", 0.0)
		atirador(Vector3(x * 0.9, 0, 11.5), "Um cangaceiro", PI)
	ferido("Um soldado", Vector3(-2.2, 0, -5.0))
	ferido("Um cangaceiro", Vector3(2.4, 0, 4.0))
	ferido("Filó", Vector3(0.4, 0, -1.0))


# Continua de onde o filme parou, sem cortina: as mesmas pessoas, nos mesmos lugares.
func comecar(lugar: Vector3) -> void:
	if feridos.is_empty():
		montar(lugar)
	salvos = 0
	for alguem in feridos:
		alguem.conta.show()
	atirando = true
	Partida.vida = maxi(Partida.vida, 60)
	vila.legenda.text = vila.textos.tiroteio.comeca
	Som.musica("tiroteio")
	ligado = true
	await acabou
	ligado = false
	atirando = false
	Partida.aplicar({"dinheiro": 0, "honra": 4 * salvos, "fama": 2 * salvos})
	if Rede.cenas.plano.is_empty() or Rede.cenas.sou_o_guia():  # em grupo, a marca é uma só
		Partida.marcas.append("salvou_%d_no_tiroteio" % salvos)
	if vila.perigo.encerrado:
		await get_tree().create_timer(3.0).timeout
		return  # caiu no meio das balas: o perigo já cuida do resto
	await filme.fim(salvos)


func desmontar() -> void:
	atirando = false
	if feridos.is_empty():
		return
	arena.queue_free()
	arena = Node3D.new()
	add_child(arena)
	atiradores.clear()
	feridos.clear()


func boneco(lugar: Vector3, quem: String) -> Node3D:
	var novo := Pessoa.instantiate()
	arena.add_child(novo)
	Aparencia.vestir(novo, quem, {}, 80 + arena.get_child_count())
	novo.position = lugar
	novo.posando = true
	return novo


func atirador(lugar: Vector3, quem: String, giro: float) -> void:
	var novo := boneco(lugar, quem)
	novo.rotation.y = giro
	novo.get_node("%BracoE").rotation_degrees.x = -88
	novo.get_node("%BracoD").rotation_degrees = Vector3(-80, 0, -25)
	var cano := MeshInstance3D.new()
	cano.mesh = BoxMesh.new()
	cano.mesh.size = Vector3(0.045, 0.06, 1.0)
	cano.material_override = preload("res://vila/materiais.gd").madeira(Color("3a2a1e"))
	cano.position = Vector3(-0.2, 1.38, 0.65)
	cano.name = "Cano"
	novo.add_child(cano)
	novo.set_meta("falta", randf_range(0.3, 2.0))
	atiradores.append(novo)


func ferido(nome: String, lugar: Vector3) -> void:
	var novo := boneco(lugar + Vector3(0, 0.15, 0.85), nome)
	novo.rotation.x = -PI / 2
	var conta := Label3D.new()
	conta.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	conta.font_size = 64
	conta.outline_size = 16
	conta.pixel_size = 0.004
	arena.add_child(conta)
	conta.position = lugar + Vector3.UP * 1.1
	conta.hide()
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
	if not atirando:
		return
	for quem in atiradores:
		var falta: float = quem.get_meta("falta") - delta
		if falta <= 0:
			atirar(quem)
			falta = randf_range(1.4, 3.4)
		quem.set_meta("falta", falta)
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
		if batida.collider == vila.jogador and ligado and not vila.perigo.encerrado:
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
		fumaca(fim, Color("b08a5a"), 0.35)  # a bala levanta terra onde bate
	Som.tocar("tiro", quem, 1.0, 2.0)
	rastro(cano, fim)
	fumaca(cano, Color("d8d4cc"), 0.8)


# Pólvora negra faz muita fumaça: uma nuvem que cresce, sobe e some.
func fumaca(onde: Vector3, cor: Color, tamanho: float) -> void:
	var nuvem := MeshInstance3D.new()
	nuvem.mesh = QuadMesh.new()
	var tinta := StandardMaterial3D.new()
	tinta.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	tinta.billboard_keep_scale = true
	tinta.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tinta.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tinta.albedo_texture = NUVEM
	tinta.albedo_color = Color(cor.darkened(0.45), 0.55)  # é noite: branca, ela brilharia
	nuvem.material_override = tinta
	nuvem.scale = Vector3.ONE * tamanho * 0.3
	arena.add_child(nuvem)
	nuvem.global_position = onde
	var some := nuvem.create_tween().set_parallel()
	some.tween_property(nuvem, "scale", Vector3.ONE * tamanho * 1.8, 1.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	some.tween_property(nuvem, "position:y", nuvem.position.y + 0.5, 1.3)
	some.tween_property(tinta, "albedo_color:a", 0.0, 1.3)
	some.chain().tween_callback(nuvem.queue_free)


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
