extends Node3D
# A história de Bento, ou de Teresa, em quatro cenas. No fim, o jogo começa.

const Aparencia = preload("res://vila/aparencia.gd")
const VILA := "res://vila/vila.tscn"
const Casa = preload("res://vila/casa.tscn")
const Figurino = preload("res://vila/figurino.gd")
const Dupla = preload("res://regras/dupla.gd")
const Movimento = preload("res://regras/movimento.gd")

signal avancou

var textos: Dictionary
var camera := Camera3D.new()
var andando: Array = []  # quem está andando nesta cena, a velocidade e quantos metros ainda anda
var pessoas: Array[Node3D] = []
var objetos: Array[Node3D] = []
var chama: OmniLight3D
var tempo := 0.0
var acabou := false

@onready var palco: Node3D = $Palco
@onready var gestos: Node3D = $Gestos


func _ready() -> void:
	textos = JSON.parse_string(FileAccess.get_file_as_string("res://textos/abertura.json"))
	var dos_dois: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/dupla.json"))
	textos.estrada.insert(2, dos_dois.abertura_dela if Partida.e_ela() else dos_dois.abertura_dele)
	%Pular.text = textos.pular
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	camera.fov = 42.0
	add_child(camera)
	camera.make_current()
	Som.musica("estrada")
	await estrada()
	Som.musica("luto")
	await fogueira()
	await cova()
	Som.musica("olho_dagua")  # a mesma da vila, que continua quando o jogo começa
	await chegada()
	await escurecer(1.0)
	terminar()


func _process(delta: float) -> void:
	tempo += delta
	for item: Array in andando:
		var quem: Node3D = item[0]
		# O narrador pode falar por mais tempo que a caminhada: quem chegou espera parado.
		var passo: float = minf(item[1] * delta, item[2])
		item[2] -= passo
		quem.animar(passo / delta, delta)
		quem.position += quem.basis.z * passo
	if chama:
		# A luz do fogo treme: duas ondas que não combinam.
		chama.light_energy = 2.6 + 0.5 * sin(tempo * 11.0) + 0.3 * sin(tempo * 17.3)


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("ui_cancel"):
		terminar()
	elif evento.is_action_pressed("falar") or evento.is_action_pressed("ui_accept") or (
			evento is InputEventMouseButton and evento.pressed):
		avancou.emit()


func terminar() -> void:
	if acabou:
		return
	acabou = true
	Som.calar()
	get_tree().change_scene_to_file(VILA)


# --- Ajudantes ---------------------------------------------------------------

func dizer(texto: String) -> void:
	if acabou:
		return
	%Fala.text = texto
	var fala := Som.falar(Dupla.NOMES[Dupla.ELA] if Partida.e_ela() else "Narrador", texto)  # é a história dela: ela mesma conta
	# Tempo para ler: cerca de 14 letras por segundo, e nunca menos de 3 segundos.
	# O narrador fala com calma: a cena espera ele terminar.
	var espera := get_tree().create_timer(maxf(fala + 0.8, maxf(3.0, texto.length() / 14.0 + 1.0)))
	espera.timeout.connect(avancou.emit)
	await avancou
	# Se o jogador avançou antes, o relógio velho não pode avançar a próxima fala.
	if espera.timeout.is_connected(avancou.emit):
		espera.timeout.disconnect(avancou.emit)


func dizer_todas(cena: String) -> void:
	for texto: String in textos[cena]:
		await dizer(texto)


func escurecer(opacidade: float) -> void:
	var animacao := create_tween()
	animacao.tween_property(%Cortina, "modulate:a", opacidade, 0.7)
	await animacao.finished


func limpar() -> void:
	andando = []
	chama = null
	for no in pessoas + objetos:
		no.queue_free()
	pessoas = []
	objetos = []
	%Fala.text = ""


func ator(lugar: Vector3, giro: float, aparencia: Dictionary) -> Node3D:
	var novo: Node3D = palco.pessoa(lugar, giro, aparencia)
	pessoas.append(novo)
	return novo


# Quem o jogador escolheu, ou quem ficou para a segunda metade da viagem.
func irmao(lugar: Vector3, giro: float, aparencia: Dictionary, ela: bool) -> Node3D:
	var novo := ator(lugar, giro, aparencia)
	novo.set_meta("figurino", [])
	var roupa: Dictionary = Partida.aparencia if ela == Partida.e_ela() else Partida.dupla.outro.aparencia
	var corpo: Dictionary = roupa.get("corpo", {})
	Figurino.dar_corpo(novo, ela, corpo)
	Figurino.por_barriga(novo, corpo)
	if ela or corpo:
		Figurino.pentear(novo, roupa.cabelo)
	return novo


# A câmera desliza devagar entre dois lugares durante a cena.
func filmar(de: Vector3, ate: Vector3, alvo: Vector3, segundos: float) -> void:
	camera.position = de
	camera.look_at(alvo)
	var viagem := create_tween()
	viagem.tween_method(func(t: float) -> void:
		camera.position = de.lerp(ate, t)
		camera.look_at(alvo), 0.0, 1.0, segundos)


func objeto(forma: Mesh, cor: Color, lugar: Vector3, graus := Vector3.ZERO) -> MeshInstance3D:
	var novo := MeshInstance3D.new()
	novo.mesh = forma
	novo.material_override = palco.Materiais.madeira(cor)
	novo.position = lugar
	novo.rotation_degrees = graus
	palco.add_child(novo)
	objetos.append(novo)
	return novo


static func caixa(tamanho: Vector3) -> BoxMesh:
	var forma := BoxMesh.new()
	forma.size = tamanho
	return forma


# --- As cenas ----------------------------------------------------------------

func estrada() -> void:
	palco.hora("tarde")
	Som.fundo("ambiente_dia", -6.0)
	var doutor := ator(Vector3(0.5, 0, -1.2), PI, palco.DOUTOR)
	Aparencia.vestir(doutor, "Doutor Anselmo", {"tem_maleta": false})  # quem leva a maleta é o Bento
	var bento := irmao(Vector3(-0.4, 0, 0.8), PI, palco.BENTO, Partida.e_ela())
	var outro := irmao(Vector3(0.9, 0, 1.3), PI, palco.BENTO.merged({"cor_roupa": Color("8a7050"), "tem_maleta": false}, true), not Partida.e_ela())
	andando = [[doutor, 1.3, INF], [bento, 1.3, INF], [outro, 1.3, INF]]
	filmar(Vector3(4.4, 1.3, -3), Vector3(3.8, 1.7, -17), Vector3(0, 1.2, -8), 16.0)
	await escurecer(0.0)
	await dizer_todas("estrada")
	await escurecer(1.0)
	limpar()


func fogueira() -> void:
	palco.hora("noite")
	Som.fundo("ambiente_noite", 0.0)
	var doutor := ator(Vector3(-0.9, 0.16, 0.2), PI / 2, palco.DOUTOR)
	Aparencia.vestir(doutor, "Doutor Anselmo", {"tem_maleta": false, "usa_chapeu": false})
	doutor.rotation = Vector3(-PI / 2, PI / 2, 0)  # deitado de costas
	doutor.tremor = 1.0
	var bento := irmao(Vector3(-0.3, 0, -0.75), 0.0, palco.BENTO, Partida.e_ela())
	bento.tem_maleta = false
	bento.posando = true
	bento.agachado = 1.0
	bento.curvatura = 0.35
	bento.get_node("%Pescoco").rotation_degrees.x = 18
	objeto(caixa(Vector3(0.44, 0.3, 0.16)), Color("5a3522"), Vector3(-1.1, 0.15, -0.95))
	for i in 5:
		objeto(caixa(Vector3(0.09, 0.09, 0.7)), Color("3a2418"), Vector3(1.5, 0.08, 0.5), Vector3(12, 72 * i, 0))
	chama = OmniLight3D.new()
	chama.light_color = Color("ff9a45")
	chama.omni_range = 9.0
	chama.shadow_enabled = true
	chama.position = Vector3(1.5, 0.7, 0.5)
	palco.add_child(chama)
	objetos.append(chama)
	palco.add_child(fogo(Vector3(1.5, 0.15, 0.5)))
	filmar(Vector3(3.4, 1.5, 3.4), Vector3(2.3, 1.2, 2.7), Vector3(-0.4, 0.55, 0), 16.0)
	await escurecer(0.0)
	await dizer(textos.fogueira[0])
	gestos.braco(bento, "E", "estender", 0.8)
	Som.tocar("vidro")
	await dizer(textos.fogueira[1])
	gestos.braco(bento, "E", "peito", 1.2)
	doutor.tremor = 0.0
	create_tween().tween_property(bento.get_node("%Pescoco"), "rotation_degrees:x", 34.0, 2.0)
	await dizer(textos.fogueira[2])
	await escurecer(1.0)
	limpar()


func fogo(lugar: Vector3) -> CPUParticles3D:
	var novo := CPUParticles3D.new()
	var forma := QuadMesh.new()
	forma.size = Vector2(0.3, 0.42)
	var brilho := StandardMaterial3D.new()
	brilho.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	brilho.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	brilho.vertex_color_use_as_albedo = true
	brilho.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	brilho.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	# Uma mancha redonda: branca no meio, transparente na borda.
	var mancha := GradientTexture2D.new()
	mancha.fill = GradientTexture2D.FILL_RADIAL
	mancha.fill_from = Vector2(0.5, 0.5)
	mancha.fill_to = Vector2(0.5, 0.0)
	mancha.gradient = Gradient.new()
	mancha.gradient.set_color(0, Color(1, 1, 1, 0.55))
	mancha.gradient.set_color(1, Color(1, 1, 1, 0))
	brilho.albedo_texture = mancha
	forma.material = brilho
	novo.mesh = forma
	novo.amount = 40
	novo.lifetime = 0.8
	novo.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	novo.emission_sphere_radius = 0.16
	novo.direction = Vector3.UP
	novo.spread = 12.0
	novo.gravity = Vector3(0, 1.2, 0)
	novo.initial_velocity_min = 0.4
	novo.initial_velocity_max = 0.9
	var some := Curve.new()
	some.add_point(Vector2(0, 1))
	some.add_point(Vector2(1, 0))
	novo.scale_amount_curve = some
	var cores := Gradient.new()
	cores.set_color(0, Color(1, 0.75, 0.3, 0.9))
	cores.set_color(1, Color(0.9, 0.2, 0.05, 0))
	novo.color_ramp = cores
	novo.position = lugar
	objetos.append(novo)
	return novo


func cova() -> void:
	palco.hora("manha")
	Som.fundo("ambiente_dia", -4.0)
	var monte := SphereMesh.new()
	monte.radius = 0.5
	monte.height = 0.5
	var terra := objeto(monte, Color("7d5638"), Vector3(-0.8, 0, 0))
	terra.scale = Vector3(1.0, 0.8, 2.0)
	objeto(caixa(Vector3(0.07, 1.0, 0.07)), Color("5b3d27"), Vector3(-0.8, 0.5, -1.05))
	objeto(caixa(Vector3(0.6, 0.07, 0.07)), Color("5b3d27"), Vector3(-0.8, 0.72, -1.05), Vector3(0, 0, 4))
	var bento := irmao(Vector3(0.5, 0, 0.1), -PI / 2, palco.BENTO, Partida.e_ela())
	bento.tem_maleta = false
	bento.posando = true
	gestos.braco(bento, "E", "peito", 0.01)
	bento.get_node("%Pescoco").rotation_degrees.x = 26
	objeto(caixa(Vector3(0.44, 0.3, 0.16)), Color("5a3522"), Vector3(1.0, 0.15, 0.6), Vector3(0, 40, 0))
	filmar(Vector3(3.0, 1.2, 2.8), Vector3(2.4, 1.5, 3.4), Vector3(-0.1, 0.8, 0), 12.0)
	await escurecer(0.0)
	await dizer(textos.cova[0])
	# Veste o que era do doutor.
	await gestos.braco(bento, "E", "chapeu", 0.6)
	bento.cor_roupa = palco.DOUTOR.cor_roupa
	bento.cor_chapeu = palco.DOUTOR.cor_chapeu
	bento.usa_chapeu = true
	gestos.braco(bento, "E", "solto", 0.6)
	create_tween().tween_property(bento.get_node("%Pescoco"), "rotation_degrees:x", 0.0, 0.8)
	await dizer(textos.cova[1])
	await escurecer(1.0)
	limpar()


func chegada() -> void:
	palco.hora("dia")
	for dados: Array in [[Vector3(-6.5, 0, -9), PI / 2, "e9d9b0", "8a4b32"], [Vector3(-6.8, 0, -16), PI / 2, "efe6d2", "3f6f8f"], [Vector3(7.2, 0, -11), -PI / 2, "d9a58a", "4d6b57"], [Vector3(6.8, 0, -19), -PI / 2, "efe6d2", "5b7f58"]]:
		var casa := Casa.instantiate()
		casa.position = dados[0]
		casa.rotation.y = dados[1]
		casa.cor_parede = Color(dados[2])
		casa.cor_detalhe = Color(dados[3])
		palco.add_child(casa)
		objetos.append(casa)
	var novo: Dictionary = palco.BENTO.merged(palco.DOUTOR, true)
	novo.usa_chapeu = true
	var bento := irmao(Vector3(0, 0, -1), PI, novo, Partida.e_ela())
	var tonho := ator(Vector3(-0.7, 0, -8.6), 0.0, {"tem_febre": true})
	Aparencia.vestir(tonho, "Seu Tonho")
	var inacia := ator(Vector3(0.0, 0, -8.8), 0.0, {})
	Aparencia.vestir(inacia, "Inácia")
	Aparencia.vestir(ator(Vector3(1.6, 0, -10.2), -0.2, {}), "Seu Juca")
	Aparencia.vestir(ator(Vector3(-2.2, 0, -10.0), 0.3, {}), "Dona Zefa")
	# Os três param com um metro e meio entre eles, seja qual for o tamanho da fala.
	andando = [[bento, 1.2, 4.6], [tonho, 0.35, 1.4], [inacia, 0.35, 1.4]]
	filmar(Vector3(2.6, 1.7, 1.2), Vector3(1.8, 1.6, -3.4), Vector3(-0.3, 1.2, -8), 14.0)
	await escurecer(0.0)
	await dizer(textos.vila[0])
	andando = []
	for quem: Node3D in [bento, tonho, inacia]:
		quem.animar(0.0, 0.0)
	gestos.falar(inacia)
	await dizer(textos.vila[1])
	gestos.calar(inacia)
	filmar(Vector3(0.9, 1.55, -7.4), Vector3(0.6, 1.6, -6.9), bento.position + Vector3(0.55, 1.35, 0), 6.0)
	await dizer(textos.vila[2])
	%Fala.text = ""
	%Titulo.text = textos.titulo
	Som.tocar("sino")
	create_tween().tween_property(%Titulo, "modulate:a", 1.0, 1.0)
	await get_tree().create_timer(3.0).timeout
