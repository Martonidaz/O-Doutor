extends Node3D
# O povo reunido para a missa, o culto, o toque e as outras reuniões, e o médico no meio deles.
# Dias, horas e efeitos estão em regras/ritos.gd. As falas, em textos/ritos.json.

const Regras = preload("res://regras/ritos.gd")
const Lugares = preload("res://regras/lugares.gd")
const Cidades = preload("res://regras/cidades.gd")
const Pessoa = preload("res://vila/pessoa.tscn")
const Aparencia = preload("res://vila/aparencia.gd")
const POVO := 8  # quantas pessoas vão, além de quem conduz
const ACORDA := 60.0  # metros
const RODA := 2.6  # o raio da roda de dança, em metros
const VOLTA := 14.0  # segundos para a roda dar uma volta
const COMPASSO := 2.4  # segundos: a duração do som do atabaque

var vila: Node3D
var textos: Dictionary
var reunidos := {}  # o id do rito e o nó com o povo dele
var tempo := 0.0
var batida := 0.0
var na_roda := ""  # em que roda o médico está


func comecar(dona: Node3D) -> void:
	vila = dona
	textos = JSON.parse_string(FileAccess.get_file_as_string("res://textos/ritos.json"))
	reunir()
	anunciar()


# De manhã, a cidade conta o que vai haver hoje.
func anunciar() -> void:
	for id: String in Regras.LISTA:
		if Regras.Folclore.dia_da_semana(Partida.data) == Regras.LISTA[id].dia and Cidades.onde_estou(lugar_de(id).z) == Partida.cidade:
			var rito: Dictionary = textos.ritos[id]
			vila.noticias.text += "\n" + textos.hoje.format({"titulo": rito.titulo.left(1).to_lower() + rito.titulo.substr(1), "hora": rito.hora})


# O chão onde o povo fica. Nas casas de fé, é o terreiro na frente da porta.
func lugar_de(id: String) -> Vector3:
	var rito: Dictionary = Regras.LISTA[id]
	return rito.onde if rito.casa == "" else Lugares.SAGRADOS[rito.casa] + Vector3(0, 0, 7.6)


# Chega gente quando dá a hora, e vai embora quando passa.
func reunir() -> void:
	for id: String in Regras.LISTA:
		var agora: bool = Regras.e_agora(id, Partida.data, vila.hora_de_agora()) and aberta(id)
		if agora and not reunidos.has(id):
			reunidos[id] = juntar(id)
		elif not agora and reunidos.has(id):
			reunidos[id].queue_free()
			reunidos.erase(id)


# Cidade com a porteira fechada não gasta desenho.
func aberta(id: String) -> bool:
	return Cidades.onde_estou(lugar_de(id).z) < Partida.cidades_abertas


func juntar(id: String) -> Node3D:
	var rito: Dictionary = Regras.LISTA[id]
	var povo := Node3D.new()
	povo.name = id
	povo.position = lugar_de(id)
	povo.rotation.y = deg_to_rad(rito.get("giro", 0.0))
	add_child(povo)
	for i in POVO:
		var alguem := pessoa("fiel de %s %d" % [id, i], {"usa_saia": i % 2 == 0, "idade": "velho" if i % 5 == 0 else "adulto"}, 500 + i + 20 * Regras.LISTA.keys().find(id))
		alguem.set_meta("vaga", i)
		povo.add_child(alguem)
		por_no_lugar(alguem, i, rito)
		alguem.ficar_na_rua()
	if rito.casa == "":
		# Nas duas igrejas, o padre vem para a porta.
		var padre := pessoa("Padre Elias" if id == "missa" else textos.ritos[id].quem, {"usa_saia": false, "idade": "velho", "cor_roupa": "1f1c1e", "cor_calca": "1f1c1e"}, 77)
		padre.position = Vector3(0, 0, -1.6)
		padre.name = "Lider"
		povo.add_child(padre)
	vila.get_node("Mapa").so_de_perto(povo)
	return povo


func pessoa(nome: String, veste: Dictionary, semente: int) -> Node3D:
	var nova := Pessoa.instantiate()
	Aparencia.vestir(nova, nome, veste, semente)
	return nova


# Em filas de quatro, com um corredor no meio, ou em círculo.
func por_no_lugar(alguem: Node3D, i: int, rito: Dictionary) -> void:
	if rito.get("roda", false):
		var angulo := TAU * i / (POVO + 1)
		alguem.position = Vector3(sin(angulo), 0, cos(angulo)) * RODA
		alguem.rotation.y = angulo + PI
	else:
		alguem.position = Vector3([-2.0, -1.0, 1.0, 2.0][i % 4], 0, 0.9 + 1.2 * (i / 4))
		alguem.rotation.y = PI


func lider(id: String) -> Node3D:
	if Regras.LISTA[id].casa != "":
		return vila.jornada.gente.get(Regras.LISTA[id].casa)
	return reunidos[id].get_node_or_null("Lider") if reunidos.has(id) else null


func _process(delta: float) -> void:
	if vila == null:
		return
	tempo += delta
	batida -= delta
	for id: String in reunidos:
		var povo: Node3D = reunidos[id]
		var perto: bool = povo.global_position.distance_to(vila.jogador.global_position) < ACORDA
		povo.process_mode = PROCESS_MODE_INHERIT if perto else PROCESS_MODE_DISABLED
		povo.visible = perto and not vila.cena.tocando
		if not perto or not Regras.LISTA[id].get("roda", false):
			continue
		girar(povo, id)
		if batida <= 0.0:
			batida = COMPASSO
			Som.tocar("atabaque", povo, 1.0, -3.0)


# Cada um anda no círculo, e pisa forte duas vezes por compasso.
func girar(povo: Node3D, id: String) -> void:
	for alguem: Node3D in povo.get_children():
		if alguem.has_meta("vaga"):
			dancar(alguem, povo, alguem.get_meta("vaga"))
	if na_roda == id:
		dancar(vila.jogador.boneco, povo, POVO)


func dancar(boneco: Node3D, povo: Node3D, vaga: int) -> void:
	var angulo := TAU * vaga / (POVO + 1) + TAU * tempo / VOLTA
	var pisada := TAU * tempo / (COMPASSO / 2)
	boneco.posando = true
	var onde := povo.global_position + Vector3(sin(angulo), 0, cos(angulo)) * RODA
	if boneco == vila.jogador.boneco:
		vila.jogador.global_position = Vector3(onde.x, vila.jogador.global_position.y, onde.z)
		boneco.position.y = 0.05 * absf(sin(pisada))
	else:
		boneco.global_position = onde + Vector3.UP * 0.05 * absf(sin(pisada))
	boneco.global_rotation.y = angulo + PI / 2  # de lado para o meio, na direção em que anda
	boneco.get_node("%PernaE").rotation.x = 0.5 * sin(pisada)
	boneco.get_node("%PernaD").rotation.x = -0.5 * sin(pisada)
	boneco.get_node("%BracoE").rotation.x = -0.5 - 0.3 * sin(pisada)
	boneco.get_node("%BracoD").rotation.x = -0.5 + 0.3 * sin(pisada)


# --- Participar --------------------------------------------------------------

func alvos() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for id: String in reunidos:
		lista.append({"no": reunidos[id], "dica": textos.dica.format(textos.ritos[id]), "alcance": 5.0, "cede": 1.5, "acao": abrir.bind(id)})
	return lista


func abrir(id: String) -> void:
	if "rito_" + id in Partida.feito_hoje:
		vila.noticias.text = textos.ja_foi
		return
	var rito: Dictionary = textos.ritos[id]
	vila.abrir_painel()
	var quem := lider(id)
	if quem:
		vila.gestos.virar(vila.jogador.boneco, quem.global_position)
	var opcoes: Array[Dictionary] = [
		{"texto": textos.participar, "acao": participar.bind(id)},
		{"texto": textos.olhar, "acao": fechar_com.bind(id, rito.olhou, "Narrador")},
		{"texto": textos.sair, "acao": vila.fechar_painel}]
	vila.painel.mostrar(rito.titulo, rito.texto, opcoes)
	Som.falar(rito.quem, rito.texto)


func fechar_com(id: String, frase: String, quem: String) -> void:
	var opcoes: Array[Dictionary] = [{"texto": textos.seguir, "acao": vila.fechar_painel}]
	vila.painel.mostrar(textos.ritos[id].titulo, frase, opcoes)
	Som.falar(quem, frase)


func participar(id: String) -> void:
	if na_roda != "" or "rito_" + id in Partida.feito_hoje:
		return  # segundo toque no mesmo botão
	var como := Regras.como_foi(id, Partida.embriaguez, Partida.corpo.randf())
	var rito: Dictionary = textos.ritos[id]
	Regras.viver(Partida, id, como)
	vila.fechar_painel()
	vila.conversando = true
	vila.jogador.ativo = false
	if Regras.LISTA[id].get("roda", false):
		await entrar_na_roda(id)
	else:
		await ficar_na_fila(id)
	if not is_inside_tree():
		return
	if como == "batida":
		Som.tocar("apito")
		vila.perigo.policiar()
	Partida.aproximar(quem_e(id), 6 if como == "bem" else -4 if como == "vexame" else 8)
	vila.abrir_painel()
	fechar_com(id, rito[como], rito.quem)
	Partida.guardar()


# O padre da vila é um morador, com ficha de intimidade. Os outros guardam pelo nome.
func quem_e(id: String) -> String:
	return Regras.LISTA[id].get("lider", "") if Regras.LISTA[id].get("lider", "") != "" else textos.ritos[id].quem


func entrar_na_roda(id: String) -> void:
	var jogador: CharacterBody3D = vila.jogador
	await vila.escurecer(1.0)
	na_roda = id
	jogador.set_physics_process(false)
	jogador.braco.rotation.y = 0.4
	await vila.escurecer(0.0)
	await get_tree().create_timer(7.0).timeout
	if not is_inside_tree():
		return
	await vila.escurecer(1.0)
	na_roda = ""
	soltar(jogador.boneco)
	jogador.set_physics_process(true)
	jogador.global_position = lugar_de(id) + Vector3(0, 0.1, RODA + 1.6)
	await vila.escurecer(0.0)


func soltar(boneco: Node3D) -> void:
	boneco.position.y = 0.0
	boneco.posando = false
	for parte: String in ["%PernaE", "%PernaD", "%BracoE", "%BracoD"]:
		boneco.get_node(parte).rotation = Vector3.ZERO


# Todos se ajoelham juntos, ficam um tempo e levantam.
func ficar_na_fila(id: String) -> void:
	var jogador: CharacterBody3D = vila.jogador
	var povo: Node3D = reunidos[id]
	await vila.escurecer(1.0)
	jogador.global_position = povo.to_global(Vector3(0, 0.1, 2.1))
	jogador.boneco.global_rotation.y = povo.global_rotation.y + PI
	jogador.braco.rotation.y = povo.global_rotation.y + 0.35
	await vila.escurecer(0.0)
	if Regras.LISTA[id].casa == "":
		Som.tocar("sino", povo, 1.2)
	var todos: Array = povo.get_children().filter(func(alguem: Node3D) -> bool: return alguem.has_meta("vaga"))
	todos.append(jogador.boneco)
	for quanto: float in [1.0, 0.0]:
		var gesto := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
		for alguem: Node3D in todos:
			gesto.tween_property(alguem, "agachado", quanto, 0.8)
		await gesto.finished
		await get_tree().create_timer(2.2 if quanto > 0 else 0.4).timeout
		if not is_inside_tree():
			return
