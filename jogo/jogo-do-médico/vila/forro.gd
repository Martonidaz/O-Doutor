extends Node3D
# O forró: fogueira, sanfoneiro, triângulo e os pares dançando dois para lá, dois para cá.

const Pessoa = preload("res://vila/pessoa.tscn")
const Boneco = preload("res://vila/pessoa.gd")
const Aparencia = preload("res://vila/aparencia.gd")
const Cavalo = preload("res://vila/cavalo.gd")
const Plantas = preload("res://vila/plantas.gd")
const Materiais = preload("res://vila/materiais.gd")
const Trilha = preload("res://regras/trilha.gd")
const VOLUME := 8.0  # decibéis a mais que a trilha: na praça, a festa ganha do vento e dos grilos
const CORES: Array[String] = ["c8503c", "e0a03a", "4f8a7a", "8a4a72", "3f6f9a", "d07a8a", "6f8a3f", "b8643a"]

var vila: Node3D
var salao := Node3D.new()
var pares: Array[Node3D] = []
var convidados: Array[Node3D] = []  # quem está sem par, esperando alguém chamar
var ligado := false
var debandada := false  # os pares correm da praça: ninguém mais dança
var tempo := 0.0
var batidas := 0.0
var contadas := 0.0  # as batidas que já tinham passado quando esta música começou
var musica: Dictionary
var som: AudioStreamPlayer3D  # a música sai do lugar dos músicos
var silencio := 0.0  # segundos até a próxima música
var cantor: Node3D
var boi: Node3D


func _ready() -> void:
	add_child(salao)


func comecar(lugar: Vector3) -> void:
	if ligado:
		return
	ligado = true
	tempo = 0.0
	batidas = 0.0
	salao.global_position = lugar
	vila.fogueira(salao, Vector3.ZERO)
	for i in 5:
		var angulo := TAU * (i + 0.5) / 5
		par(Vector3(cos(angulo), 0, sin(angulo)) * 2.7, CORES[i], CORES[(i + 3) % CORES.size()])
	musico(Vector3(-1.1, 0, -4.4), Color("7a4038"), "sanfona")
	musico(Vector3(0.1, 0, -4.6), Color("5f8a94"), "zabumba")
	musico(Vector3(1.2, 0, -4.4), Color("e0a03a"), "triangulo")
	if not vila.cena.tocando:  # nas cenas da história, este lugar é do elenco
		convidado("uma moça", Vector3(-1.3, 0, 6.3))
		convidado("um vaqueiro", Vector3(1.3, 0, 6.3))
	bandeirinhas()
	bumba_meu_boi()
	som = AudioStreamPlayer3D.new()
	som.bus = "Forro"
	som.volume_db = VOLUME
	som.max_db = VOLUME + 3.0
	som.unit_size = 10.0  # a 10 metros, volume cheio; a 20, metade
	som.max_distance = 60.0  # daí em diante não se ouve
	som.position = Vector3(0, 1.4, -4.4)
	salao.add_child(som)
	proxima_musica()


func proxima_musica() -> void:
	tocar(Som.sortear_forro())


func tocar(ficha: Dictionary) -> void:
	musica = ficha
	# A batida 1 da gravação cai num passo inteiro dos pares, e ninguém troca de pé no susto.
	contadas = ceilf(batidas - Trilha.batida(musica, 0.0))
	som.stream = musica.som
	som.play()
	silencio = 3.0


func parar() -> void:
	if not ligado:
		return
	ligado = false
	debandada = false
	pares.clear()
	if vila.legenda.text.begins_with("♪"):
		vila.legenda.text = ""
	convidados.clear()
	salao.queue_free()
	salao = Node3D.new()
	add_child(salao)


func convidado(quem: String, lugar: Vector3) -> void:
	var pessoa := Pessoa.instantiate()
	salao.add_child(pessoa)
	pessoa.position = lugar
	pessoa.rotation.y = PI  # de frente para a fogueira
	Aparencia.vestir(pessoa, quem)
	pessoa.ficar_na_rua()
	pessoa.prosa = quem
	convidados.append(pessoa)


func par(lugar: Vector3, dela: String, dele: String) -> void:
	var eixo := Node3D.new()
	eixo.position = lugar
	eixo.set_meta("lugar", lugar)
	salao.add_child(eixo)
	for lado: float in [1.0, -1.0]:
		var pessoa := Pessoa.instantiate()
		eixo.add_child(pessoa)
		pessoa.position.z = 0.27 * lado
		pessoa.rotation.y = PI if lado > 0 else 0.0
		# Roupa de festa, na cor do par. O corpo é sorteado, e quem dança tem perna boa.
		var festa := {"cor_roupa": dela if lado > 0 else dele, "usa_saia": lado > 0, "usa_chapeu": lado < 0, "bengala": false, "postura": 0.0, "idade": ["jovem", "adulto"].pick_random()}
		if lado > 0:
			festa.cor_calca = dela
		Aparencia.por(pessoa, Aparencia.sortear(randi() % 1000, 0, festa))
		pessoa.posando = true
		pessoa.ficar_na_rua("quem dança")
		# Uma mão junta com a do par, a outra nas costas.
		pessoa.get_node("%BracoE").rotation_degrees = Vector3(-62, 0, 38)
		pessoa.get_node("%CotoveloE").rotation_degrees.x = -45
		pessoa.get_node("%BracoD").rotation_degrees = Vector3(-55, 0, 12)
		pessoa.get_node("%CotoveloD").rotation_degrees.x = -50
	pares.append(eixo)


func musico(lugar: Vector3, cor: Color, instrumento: String) -> void:
	var tocador := Pessoa.instantiate()
	salao.add_child(tocador)
	tocador.position = lugar
	Aparencia.por(tocador, Aparencia.sortear(70 + pares.size(), 0, {"cor_roupa": cor.to_html(false), "usa_saia": false, "usa_chapeu": true, "bengala": false, "idade": "adulto"}))
	tocador.posando = true
	tocador.ficar_na_rua("um músico")
	for lado: String in ["E", "D"]:
		tocador.get_node("%Braco" + lado).rotation_degrees = Vector3(-38, 0, 12 if lado == "E" else -12)
		tocador.get_node("%Cotovelo" + lado).rotation_degrees.x = -72
	tocador.set_meta("instrumento", instrumento)
	if instrumento == "sanfona":
		cantor = tocador
	var malha: Mesh
	var material: Material
	match instrumento:
		"sanfona":
			malha = BoxMesh.new()
			malha.size = Vector3(0.42, 0.36, 0.2)
			material = Materiais.pano(Color("9a2a2a"))
		"zabumba":
			malha = CylinderMesh.new()
			malha.top_radius = 0.24
			malha.bottom_radius = 0.24
			malha.height = 0.22
			material = Materiais.madeira(Color("a8743c"))
		"triangulo":
			malha = TorusMesh.new()
			malha.inner_radius = 0.1
			malha.outer_radius = 0.115
			malha.rings = 3  # um anel de três lados é um triângulo
			material = Materiais.cal(Color("c8ccd0"))
	var peca := MeshInstance3D.new()
	peca.name = "Instrumento"
	peca.mesh = malha
	peca.material_override = material
	peca.position = Vector3(0, 1.16, 0.33)
	if instrumento == "triangulo":
		peca.rotation.x = PI / 2
	tocador.add_child(peca)
	pares.append(tocador)


# Bumba meu boi: o boi de pano que morre, ressuscita e dança a noite toda.
func bumba_meu_boi() -> void:
	boi = Cavalo.new()
	boi.cor = Color("1f1a1c")
	boi.de_sela = false
	salao.add_child(boi)
	boi.scale = Vector3(0.85, 0.72, 0.62)
	for lado: float in [-1.0, 1.0]:
		var chifre := MeshInstance3D.new()
		chifre.mesh = CylinderMesh.new()
		chifre.mesh.top_radius = 0.012
		chifre.mesh.bottom_radius = 0.05
		chifre.mesh.height = 0.5
		chifre.material_override = Materiais.cal(Color("efe6d2"))
		boi.pescoco.add_child(chifre)
		chifre.position = Vector3(0.2 * lado, 0.85, 0.3)
		chifre.rotation_degrees.z = -48 * lado
		# A manta bordada cobre as patas, porque dentro do boi vai uma pessoa.
		for i in 7:
			var fita := MeshInstance3D.new()
			fita.mesh = BoxMesh.new()
			fita.mesh.size = Vector3(0.02, 0.85, 0.19)
			fita.material_override = Materiais.pano(Color(CORES[i % CORES.size()]))
			fita.position = Vector3(0.33 * lado, 0.72, -0.62 + 0.2 * i)
			fita.rotation.z = 0.12 * lado
			boi.add_child(fita)


# Um varal de bandeirinhas. A corda pendurada faz uma curva: o meio é o ponto mais baixo.
# São 68 iguais, então a placa recebe um pedido só, com o lugar e a cor de cada uma (MultiMesh).
func bandeirinhas() -> void:
	var forma := PrismMesh.new()
	forma.size = Vector3(0.2, 0.24, 0.01)
	var todas := MultiMesh.new()
	todas.transform_format = MultiMesh.TRANSFORM_3D
	todas.use_colors = true
	todas.mesh = forma
	todas.instance_count = 4 * 17
	for linha in 4:
		for i in 17:
			var t := i / 16.0
			var barriga := 0.7 * (1.0 - pow(2.0 * t - 1.0, 2.0))
			var lugar := Vector3(lerpf(-4.4, 4.4, t), 3.9 - barriga, -4.0 + linha * 2.4)
			todas.set_instance_transform(linha * 17 + i, Transform3D(Basis(Vector3.BACK, PI), lugar))
			todas.set_instance_color(linha * 17 + i, Color(CORES[(i + linha) % CORES.size()]))
	var varal := MultiMeshInstance3D.new()
	varal.multimesh = todas
	varal.material_override = Plantas.tinta(Color.WHITE)
	varal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	salao.add_child(varal)


# A música para no meio de um compasso, e cada um corre para longe da fogueira.
func debandar() -> void:
	if not ligado or debandada:
		return
	debandada = true
	som.stop()
	if vila.legenda.text.begins_with("♪"):
		vila.legenda.text = ""
	var foge := boi.create_tween()  # o boi também é gente, por baixo do pano
	foge.tween_property(boi, "position", boi.position + Vector3(-9.0, 0, 1.0), 2.4)
	foge.tween_callback(boi.hide)
	boi.rotation.y = -PI / 2
	for pessoa: Node3D in salao.find_children("*", "Node3D", true, false).filter(func(no: Node) -> bool: return no is Boneco):
		if pessoa.has_meta("instrumento"):
			pessoa.create_tween().tween_property(pessoa, "agachado", 1.0, 0.3)  # os músicos se abaixam onde estão
			continue
		var de := pessoa.global_position
		var rumo := (de - salao.global_position) * Vector3(1, 0, 0.35)  # para as casas, e não para os canos
		if absf(rumo.x) < 0.6:
			rumo.x = 1.0 if randf() < 0.5 else -1.0
		rumo = rumo.normalized().rotated(Vector3.UP, randf_range(-0.25, 0.25))
		pessoa.rotation.z = 0.0
		for lado: String in ["E", "D"]:
			pessoa.get_node("%Cotovelo" + lado).rotation_degrees.x = -85
		var corre := pessoa.create_tween()
		corre.tween_interval(randf_range(0.0, 0.5))  # cada um demora um pouco para entender
		corre.tween_method(func(t: float) -> void:
			pessoa.global_position = de + rumo * 15.0 * t
			pessoa.global_rotation.y = atan2(rumo.x, rumo.z)
			var passada := sin(t * 30.0)
			pessoa.get_node("%PernaE").rotation.x = 0.85 * passada
			pessoa.get_node("%PernaD").rotation.x = -0.85 * passada
			pessoa.get_node("%BracoE").rotation.x = -0.9 * passada - 0.3
			pessoa.get_node("%BracoD").rotation.x = 0.9 * passada - 0.3, 0.0, 1.0, 2.9)
		corre.tween_callback(pessoa.hide)


func _process(delta: float) -> void:
	if not ligado or debandada:
		return
	tempo += delta
	# "batidas" cresce 1 a cada batida da música, então o pé cai junto com a zabumba.
	var compasso := floori(batidas / 4)
	var passo_a_passo: float = delta * musica.bpm / 60.0
	if som.playing and musica.has("pulsos"):  # a do jogador não tem andamento fixo: os pares vão atrás da gravação
		batidas = move_toward(batidas, contadas + Trilha.batida(musica, som.get_playback_position()), passo_a_passo * 2.0)
	else:
		batidas += passo_a_passo
	for i in pares.size():
		var quem := pares[i]
		if quem.has_meta("instrumento"):
			quem.rotation.z = 0.05 * musica.get("animo", 1.0) * sin(PI * batidas)
			if quem.get_meta("instrumento") == "sanfona":
				quem.get_node("Instrumento").scale.x = 1.0 + 0.28 * sin(PI * batidas / 2)
			else:
				quem.get_node("%CotoveloE").rotation_degrees.x = -72 + 22 * sin(TAU * batidas)
			continue
		var passo := sin(PI * batidas / 2 + i)
		quem.rotation.y = i * 1.3 + batidas * 0.22
		quem.position = quem.get_meta("lugar") + quem.global_basis.x * passo * 0.28 + Vector3.UP * absf(sin(PI * batidas)) * 0.03
		for pessoa in quem.get_children():
			pessoa.get_node("%PernaE").rotation.x = 0.3 * sin(PI * batidas)
			pessoa.get_node("%PernaD").rotation.x = -0.3 * sin(PI * batidas)
			pessoa.rotation.z = 0.06 * passo
	# O boi vai e vem entre os pares e quem assiste, girando. A volta inteira atropelaria os músicos.
	var volta := PI / 2 + 0.7 * sin(tempo * 0.45)
	var raio := 4.3 + 0.5 * sin(tempo * 1.3)
	boi.position = Vector3(cos(volta), 0, sin(volta)) * raio + Vector3.UP * absf(sin(PI * batidas)) * 0.07
	boi.rotation.y = tempo * 0.9 + 0.35 * sin(PI * batidas / 2)
	boi.pescoco.rotation.x = 0.3 * sin(PI * batidas / 2)
	# Numa perseguição, os músicos param de tocar até ela acabar.
	som.volume_db = move_toward(som.volume_db, -60.0 if Som.musica_atual == "perseguicao" else VOLUME + musica.get("ganho", 0.0), delta * 60.0)
	if not som.playing:
		silencio -= delta
		# A música nova espera o compasso virar, e assim ninguém perde o passo.
		if silencio <= 0 and floori(batidas / 4) != compasso:
			proxima_musica()
	legendar()


# A letra aparece junto com a voz. Quem manda é a posição da gravação, e não um relógio à parte.
func legendar() -> void:
	var agora := som.get_playback_position()
	var numero := -1 if musica.letra.is_empty() else Trilha.verso(musica, agora)
	var cantando := som.playing and Trilha.canta(musica, agora)
	cantor.get_node("%Pescoco").rotation.x = -0.12 if cantando else 0.05
	cantor.get_node("Tronco/Pescoco/Boca").scale.x = 1.0 + 2.5 * Trilha.boca(musica, agora) if cantando else 1.0
	var na_tela: String = vila.legenda.text
	if vila.conversando or not (na_tela == "" or na_tela.begins_with("♪")):
		return  # um recado com hora marcada é mais importante que a letra
	var frase := ""
	if som.playing:
		frase = "♪ " + (musica.titulo if numero < 0 else musica.letra[numero])
	if na_tela != frase:
		vila.legenda.text = frase
