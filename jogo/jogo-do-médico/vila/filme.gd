extends Node3D
# O filme do tiroteio: o que acontece antes da escolha, o que vê quem se esconde e como tudo acaba.
# Cada filme é uma fila (um Tween) de planos. Adiantar é fazer a fila andar um minuto de uma vez.

const Luta = preload("res://vila/luta.gd")
const LENTO := 0.3  # no primeiro tiro, um segundo do relógio vale 0,3 segundo de cena

var tiroteio: Node3D
var roteiro: Tween
var pulando := false  # adiantado, o filme não toca sons nem falas


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func passando() -> bool:
	return roteiro != null and roteiro.is_running()


func _input(evento: InputEvent) -> void:
	if passando() and (evento.is_action_pressed("falar") or evento.is_action_pressed("ui_accept")):
		get_viewport().set_input_as_handled()
		pular()


func pular() -> void:
	pulando = true
	roteiro.custom_step(60.0)
	pulando = false


# --- As peças de um filme ----------------------------------------------------

func abrir() -> void:
	roteiro = create_tween().set_trans(Tween.TRANS_SINE)


func acontece(o_que: Callable) -> void:
	roteiro.tween_callback(o_que)


# Um plano: a câmera corta para "de" e, enquanto o plano dura, desliza até "ate" olhando para "alvo".
func plano(de: Vector3, ate: Vector3, alvo: Vector3, segundos: float) -> void:
	acontece(func() -> void:
		tiroteio.vila.gestos.camera.v_offset = 0.0
		tiroteio.vila.gestos.filmar(olhando(de, alvo), 0.0, 0.0))
	roteiro.tween_method(func(t: float) -> void:
		tiroteio.vila.gestos.camera.global_transform = olhando(de.lerp(ate, t), alvo), 0.0, 1.0, segundos)


# Os pontos do filme são contados a partir do meio da praça.
func olhando(de: Vector3, alvo: Vector3) -> Transform3D:
	var praca: Vector3 = tiroteio.arena.global_position
	return Transform3D(Basis.IDENTITY, praca + de).looking_at(praca + alvo)


func dizer(numero: int) -> void:
	acontece(func() -> void:
		if pulando:
			return
		var fala: Dictionary = tiroteio.vila.textos.tiroteio.filme[numero]
		tiroteio.vila.legenda.text = fala.fala
		Som.falar(fala.quem, fala.fala))


func calar() -> void:
	acontece(func() -> void:
		tiroteio.vila.legenda.text = ""
		if not pulando:
			Som.calar())


func soar(som: String, tom := 1.0, volume := 0.0) -> void:
	if not pulando:
		Som.tocar(som, null, tom, volume)


# Caminha ou corre até um ponto da praça, enquanto o plano que vem depois acontece.
func levar(quem: Node3D, ate: Vector3, segundos: float, larga := 0.45) -> void:
	acontece(func() -> void:
		var de := quem.position
		var passos := de.distance_to(ate) * 3.4
		quem.rotation.y = atan2(ate.x - de.x, ate.z - de.z)
		var vai := quem.create_tween()
		vai.tween_method(func(t: float) -> void:
			quem.position = de.lerp(ate, t)
			quem.get_node("%PernaE").rotation.x = larga * sin(passos * t)
			quem.get_node("%PernaD").rotation.x = -larga * sin(passos * t), 0.0, 1.0, segundos)
		vai.tween_callback(func() -> void:
			for perna: String in ["%PernaE", "%PernaD"]:
				quem.get_node(perna).rotation.x = 0.0)
		if pulando:
			vai.custom_step(60.0))


# Os canos descem ou sobem, como nas outras cenas armadas.
func apontar(quem: Node3D, sobe: bool, tempo: float) -> void:
	var gesto := quem.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	gesto.tween_property(quem.get_node("%BracoE"), "rotation_degrees", Vector3(-88 if sobe else -38, 0, 0), tempo)
	gesto.tween_property(quem.get_node("%BracoD"), "rotation_degrees", Vector3(-80, 0, -25) if sobe else Vector3(-42, 0, -25), tempo)
	gesto.tween_property(quem.get_node("Cano"), "position", Vector3(-0.2, 1.38, 0.65) if sobe else Vector3(-0.1, 0.92, 0.42), tempo)
	gesto.tween_property(quem.get_node("Cano"), "rotation:x", 0.0 if sobe else 0.9, tempo)
	if pulando:
		gesto.custom_step(60.0)


# De pé vira ferido: cai de costas, no mesmo lugar em que o jogo vai deixá-lo.
func derrubar(alguem: Dictionary) -> void:
	acontece(func() -> void:
		var quem: Node3D = alguem.boneco
		quem.rotation.y = 0.0
		soar("golpe", 0.8)
		var queda := quem.create_tween().set_parallel().set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		queda.tween_property(quem, "rotation:x", -PI / 2, 0.7)
		queda.tween_property(quem, "position", alguem.deitado, 0.7)
		queda.tween_property(quem.get_node("%BracoE"), "rotation_degrees", Vector3(-20, 0, 58), 0.35)
		queda.tween_property(quem.get_node("%BracoD"), "rotation_degrees", Vector3(-10, 0, -50), 0.35)
		if pulando:
			queda.custom_step(60.0))


func disparar(de: Vector3, ate: Vector3) -> void:
	if pulando:
		return
	var praca: Vector3 = tiroteio.arena.global_position
	Som.tocar("tiro", null, 1.0, 2.0)
	tiroteio.rastro(praca + de, praca + ate)
	tiroteio.fumaca(praca + de, Color("d8d4cc"), 0.8)


# --- Antes da escolha --------------------------------------------------------

func comeco(praca: Vector3) -> void:
	tiroteio.montar(praca)
	var vila: Node3D = tiroteio.vila
	var forro: Node3D = vila.forro
	var soldados: Array = tiroteio.atiradores.filter(func(quem: Node3D) -> bool: return quem.position.z < 0)
	var bando: Array = tiroteio.atiradores.filter(func(quem: Node3D) -> bool: return quem.position.z > 0)
	var soldado: Dictionary = tiroteio.feridos[0]
	var cangaceiro: Dictionary = tiroteio.feridos[1]
	var filo: Dictionary = tiroteio.feridos[2]
	for alguem: Dictionary in tiroteio.feridos:
		alguem.deitado = alguem.boneco.position
		alguem.boneco.rotation.x = 0.0
		alguem.boneco.position.y = 0.0
	soldado.boneco.position = Vector3(-4.4, 0, -12.0)
	cangaceiro.boneco.position = Vector3(4.2, 0, 10.0)
	cangaceiro.boneco.rotation.y = PI
	filo.boneco.hide()
	for z: float in [-9.0, 7.6]:
		# Uma luz fraca de cada lado: no escuro, não se saberia quem é quem.
		var luz := OmniLight3D.new()
		luz.light_color = Color("ffd0a0")
		luz.light_energy = 1.1
		luz.omni_range = 9.0
		tiroteio.arena.add_child(luz)
		luz.position = Vector3(1.0, 2.6, z)
	var chegada := {}
	for quem: Node3D in soldados + bando:
		chegada[quem] = quem.position
		quem.position.z *= 1.32
		apontar(quem, false, 0.0)

	abrir()
	# 1. Os soldados saem de trás da igreja.
	for quem: Node3D in soldados:
		levar(quem, chegada[quem], 2.6, 0.4)
	dizer(0)
	plano(Vector3(-1.5, 0.8, -9.4), Vector3(-1.1, 0.95, -9.8), Vector3(0.1, 1.2, -13.4), 2.4)
	acontece(func() -> void:
		for quem: Node3D in soldados:
			apontar(quem, true, 0.5))
	roteiro.tween_interval(1.0)
	# 2. O bando desce do telhado da venda.
	for quem: Node3D in bando:
		levar(quem, chegada[quem], 1.7, 0.6)
	dizer(1)
	plano(Vector3(1.7, 0.8, 7.7), Vector3(1.3, 0.95, 8.1), Vector3(0.0, 1.2, 12.0), 1.6)
	acontece(func() -> void:
		for quem: Node3D in bando:
			apontar(quem, true, 0.35))
	roteiro.tween_interval(1.1)
	calar()
	# 3. A sanfona não para, até que para.
	var sanfona := Vector3(-1.1, 1.16, -8.57)
	plano(Vector3(-2.5, 1.5, -7.75), Vector3(-2.2, 1.45, -7.8), sanfona + Vector3.UP * 0.15, 1.7)
	acontece(func() -> void:
		disparar(Vector3(4.2, 1.6, -1.0), sanfona)
		if not pulando:
			Engine.time_scale = LENTO
		if forro.ligado and not forro.debandada:
			cair_sanfona(forro)
		forro.debandar()
		if not pulando:
			Som.musica(""))
	roteiro.tween_interval(0.55)
	acontece(func() -> void: Engine.time_scale = 1.0)
	# 4. A praça se esvazia, vista de cima.
	var palco: Node3D = vila.cena.palco
	var atores: Dictionary = vila.cena.atores
	acontece(func() -> void:
		tiroteio.atirando = true
		if not pulando:
			Som.musica("tiroteio")
		for id: String in atores:
			vila.gestos.calar(atores[id])
			atores[id].get_node("%Pescoco").rotation.y = 0.0
		atores.Filo.hide()
		filo.boneco.position = atores.Filo.position
		filo.boneco.show())
	levar(atores.Januario, Vector3(-12, 0, -3.0), 3.4, 0.8)
	levar(atores.Pe, Vector3(5.5, 0, 9.5), 3.4, 0.45)
	levar(atores.Ze, Vector3(-5.3, 0, 2.0), 1.6, 0.8)
	plano(Vector3(6.4, 5.6, 6.2), Vector3(5.4, 4.9, 5.2), Vector3(-0.5, 0.4, -3.2), 2.9)
	acontece(func() -> void:
		atores.Ze.agachado = 1.0
		atores.Januario.hide()
		atores.Pe.hide())
	# 5. Um de cada lado cai no meio da praça.
	levar(soldado.boneco, soldado.deitado * Vector3(1, 0, 1), 0.9, 0.8)
	levar(cangaceiro.boneco, cangaceiro.deitado * Vector3(1, 0, 1), 1.9, 0.8)
	acontece(func() -> void:
		disparar(Vector3(0.3, 1.4, 11.0), Vector3(-2.2, 1.2, -4.4)))
	plano(Vector3(-0.2, 1.3, -0.9), Vector3(-0.5, 1.2, -1.3), Vector3(-2.3, 0.8, -4.8), 0.95)
	derrubar(soldado)
	roteiro.tween_interval(0.9)
	acontece(func() -> void:
		disparar(Vector3(0.3, 1.4, -12.0), Vector3(2.4, 1.2, 4.6)))
	plano(Vector3(0.6, 1.2, 1.2), Vector3(0.8, 1.1, 1.5), Vector3(2.5, 0.7, 4.8), 0.3)
	derrubar(cangaceiro)
	roteiro.tween_interval(1.1)
	# 6. Filó volta para buscar alguém, e não devia.
	levar(filo.boneco, filo.deitado * Vector3(1, 0, 1), 1.0, 0.4)
	plano(Vector3(2.9, 1.2, 2.2), Vector3(2.5, 1.1, 1.8), Vector3(0.2, 0.75, -0.3), 1.05)
	acontece(func() -> void:
		disparar(Vector3(3.2, 1.4, -12.0), Vector3(0.4, 1.0, -0.2)))
	derrubar(filo)
	roteiro.tween_interval(1.3)
	# 7. Bento, no chão, com a mala.
	var bento: Node3D = vila.jogador.boneco
	acontece(func() -> void:
		bento.posando = true
		var abaixa := bento.create_tween().set_parallel()
		abaixa.tween_property(bento, "agachado", 1.0, 0.3)
		abaixa.tween_property(bento, "curvatura", 0.45, 0.3)
		bento.get_node("%Pescoco").rotation.y = 0.0)
	var dele: Vector3 = vila.cena.lugar_do_medico()
	plano(dele + Vector3(1.9, 0.9, -1.5), dele + Vector3(1.35, 0.95, -1.0), dele + Vector3(0, 0.95, 0), 2.2)
	await terminar()
	vila.cena.plano_atual = ""  # o próximo plano é um corte novo


# A escolha põe Bento de pé outra vez. Antes dela, ele espera abaixado.
func levantar_bento() -> void:
	var bento: Node3D = tiroteio.vila.jogador.boneco
	bento.posando = false
	bento.agachado = 0.0
	bento.curvatura = 0.0
	bento.get_node("%PernaE").rotation.x = 0.0
	bento.get_node("%PernaD").rotation.x = 0.0


# O fole levou a bala: a sanfona escapa da mão e fica aberta no chão.
func cair_sanfona(forro: Node3D) -> void:
	var peca: Node3D = forro.cantor.get_node("Instrumento")
	peca.reparent(tiroteio.arena)
	var queda := peca.create_tween().set_parallel()
	queda.tween_property(peca, "position:y", 0.12, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	queda.tween_property(peca, "rotation", Vector3(0.2, 0.6, 1.4), 0.45)
	queda.tween_property(peca, "scale:x", 1.7, 0.45)


# --- Quem se esconde ---------------------------------------------------------

func escondido() -> void:
	var vila: Node3D = tiroteio.vila
	var bento: Node3D = vila.jogador.boneco
	var barril := Vector3(-4.6, 0, 1.4)
	abrir()
	acontece(func() -> void:
		vila.jogador.global_position = tiroteio.arena.global_position + Vector3(-5.2, 0, 1.25)
		bento.rotation.y = PI / 2
		bento.posando = true
		bento.agachado = 1.0)
	plano(barril + Vector3(2.5, 1.0, 1.7), barril + Vector3(2.0, 0.95, 1.5), barril + Vector3(-0.4, 0.75, 0.1), 0.8)
	for i in 3:
		acontece(func() -> void:
			disparar(Vector3(3.2 - i, 1.4, -12.0), barril + Vector3(0.1, 0.5 + 0.15 * i, -0.1))
			soar("madeira", 1.3))
		roteiro.tween_interval(0.55)
	acontece(func() -> void:
		tiroteio.atirando = false
		if not pulando:
			Som.musica(""))
	roteiro.tween_interval(1.2)
	dizer(2)
	plano(Vector3(3.4, 1.1, 2.6), Vector3(2.6, 0.9, 2.0), Vector3(-0.6, 0.3, -2.4), 6.4)
	calar()
	await terminar()
	bento.agachado = 0.0


# --- O fim -------------------------------------------------------------------

func fim(salvos: int) -> void:
	var vila: Node3D = tiroteio.vila
	vila.conversando = true
	vila.jogador.ativo = false
	vila.jogador.velocity = Vector3.ZERO
	vila.dica.hide()
	for alguem: Dictionary in tiroteio.feridos:
		alguem.conta.hide()
	var texto: String = vila.textos.tiroteio.fim[salvos]
	abrir()
	acontece(func() -> void:
		vila.legenda.text = texto
		if not pulando:
			Som.musica("")
			Som.falar("Narrador", texto)
		for quem: Node3D in tiroteio.atiradores:
			apontar(quem, false, 1.4))
	# Cada lado abaixa os canos, um de cada vez, e depois a câmera sobe sobre a praça.
	plano(Vector3(1.6, 1.2, -9.4), Vector3(1.2, 1.3, -9.8), Vector3(0, 1.3, -13.0), 2.0)
	plano(Vector3(-1.6, 1.2, 8.2), Vector3(-1.2, 1.3, 8.6), Vector3(0, 1.3, 11.5), 1.8)
	plano(Vector3(3.6, 1.6, 4.2), Vector3(4.2, 5.2, 6.8), Vector3(0, 0.3, -1.4), 3.4)
	await terminar()
	vila.legenda.text = ""


func terminar() -> void:
	await roteiro.finished
	roteiro = null
	Engine.time_scale = 1.0
