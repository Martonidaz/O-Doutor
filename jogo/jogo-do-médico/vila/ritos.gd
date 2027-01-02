extends Node3D
# O povo reunido para a missa, o culto, o toque e as outras reuniões, e o médico no meio deles.
# Dias, horas e efeitos estão em regras/ritos.gd. As falas, em textos/ritos.json.

const Regras = preload("res://regras/ritos.gd")
const Lugares = preload("res://regras/lugares.gd")
const Cidades = preload("res://regras/cidades.gd")
const Pessoa = preload("res://vila/pessoa.tscn")
const Aparencia = preload("res://vila/aparencia.gd")
const Materiais = preload("res://vila/materiais.gd")
const POVO := 8  # quantas pessoas vão, além de quem conduz
const ACORDA := 60.0  # metros
const RODA := 2.6  # o raio da roda de dança, em metros
const VOLTA := 14.0  # segundos para a roda dar uma volta
const BATINA := {"usa_saia": false, "idade": "velho", "cor_roupa": "1f1c1e", "cor_calca": "1f1c1e"}
const VESTE := {
	"Seu Epaminondas": {"usa_saia": false, "idade": "velho", "cor_roupa": "2c2f3a"},
	"Filó": {"usa_saia": true, "idade": "adulto", "cor_roupa": "c8a04a", "cor_calca": "c8a04a"},
	"Vintém": {"usa_saia": false, "idade": "crianca", "cor_roupa": "8a6a4a"},
	"Mestre Venâncio": {"usa_saia": false, "idade": "velho", "cor_roupa": "7a3a3a", "usa_chapeu": true},
}
const LIMAS := ["d8a83a", "3f8a6a", "c0503a", "e0d8c0"]  # as cores das limas de cheiro
const VOO := 0.7  # segundos que uma lima passa no ar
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
	for id: String in Regras.ids():
		if Regras.e_hoje(id, Partida.data) and Cidades.onde_estou(lugar_de(id).z) == Partida.cidade:
			var rito: Dictionary = textos.ritos[id]
			vila.noticias.text += "\n" + textos.hoje.format({"titulo": rito.titulo.left(1).to_lower() + rito.titulo.substr(1), "hora": rito.hora})


# O chão onde o povo fica. Nas casas de fé, é o terreiro na frente da porta.
func lugar_de(id: String) -> Vector3:
	var rito: Dictionary = Regras.ficha(id)
	return rito.onde if rito.casa == "" else Lugares.SAGRADOS[rito.casa] + Vector3(0, 0, 7.6)


# Chega gente quando dá a hora, e vai embora quando passa.
func reunir() -> void:
	for id: String in Regras.ids():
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
	var rito: Dictionary = Regras.ficha(id)
	var povo := Node3D.new()
	povo.name = id
	povo.position = lugar_de(id)
	povo.rotation.y = deg_to_rad(rito.get("giro", 0.0))
	add_child(povo)
	for i in POVO:
		var alguem := pessoa("fiel de %s %d" % [id, i], {"usa_saia": i % 2 == 0, "idade": "velho" if i % 5 == 0 else "adulto"}, 500 + i + 20 * Regras.ids().find(id))
		alguem.set_meta("vaga", i)
		povo.add_child(alguem)
		por_no_lugar(alguem, i, rito)
		alguem.ficar_na_rua()
	if rito.casa == "":
		# Nas duas igrejas, o padre vem para a porta. Nas festas, pode ser outro: a roupa dele está em VESTE.
		var padre := pessoa(textos.ritos[id].quem, VESTE.get(textos.ritos[id].quem, BATINA), 77)
		padre.position = Vector3(0, 0, -1.6)
		padre.name = "Lider"
		povo.add_child(padre)
	if rito.has("enfeite"):
		enfeitar(povo, rito.enfeite)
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
	if Regras.ficha(id).casa != "":
		return vila.jornada.gente.get(Regras.ficha(id).casa)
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
		if not perto or not Regras.ficha(id).get("roda", false):
			continue
		girar(povo, id)
		if batida <= 0.0:
			batida = COMPASSO
			if Regras.ficha(id).get("enfeite", "") == "limas":
				atirar_limas(povo)
			elif Regras.ficha(id).get("batida", false):
				Som.tocar("atabaque", povo, 1.0, -3.0)


# --- Os enfeites das festas --------------------------------------------------

func bloco(tamanho: Vector3, onde: Vector3, cor: String, pai: Node3D) -> MeshInstance3D:
	return vila.get_node("Mapa").bloco(tamanho, onde, Materiais.cal(Color(cor)), false, pai)


func enfeitar(povo: Node3D, qual: String) -> void:
	var novo := Node3D.new()
	novo.name = "Enfeite"
	povo.add_child(novo)
	if qual != "judas":  # as outras festas entram pela noite: um lampião só, sem sombra, para o celular aguentar
		var lampiao := OmniLight3D.new()
		lampiao.light_color = Color("ffc070")
		lampiao.light_energy = 0.9 if qual == "cruz" else 1.6
		lampiao.omni_range = 9.0
		lampiao.position = Vector3(0, 3.2, 3.0)
		novo.add_child(lampiao)
	match qual:
		"limas":  # o tabuleiro de quem vende, no meio da roda
			bloco(Vector3(0.8, 0.5, 0.5), Vector3(0, 0.25, 0), "7a5536", novo)
			for i in 12:
				bloco(Vector3(0.09, 0.09, 0.09), Vector3(-0.28 + 0.11 * (i % 6), 0.55, -0.1 + 0.2 * (i / 6)), LIMAS[i % 4], novo)
		"cruz":
			bloco(Vector3(0.14, 2.6, 0.12), Vector3(0, 1.3, -0.5), "4a3020", novo)
			bloco(Vector3(1.2, 0.14, 0.12), Vector3(0, 2.0, -0.5), "4a3020", novo)
			bloco(Vector3(1.5, 0.3, 0.03), Vector3(0, 1.75, -0.42), "5a2f5f", novo)  # o pano roxo
		"judas":  # de palha, com roupa velha, pendurado num pau
			bloco(Vector3(0.12, 3.2, 0.12), Vector3(0, 1.6, 0), "5a3f28", novo)
			bloco(Vector3(0.9, 0.1, 0.1), Vector3(0.35, 3.1, 0), "5a3f28", novo)
			bloco(Vector3(0.42, 0.6, 0.26), Vector3(0.65, 1.95, 0), "3a3a44", novo)
			bloco(Vector3(0.28, 0.28, 0.28), Vector3(0.65, 2.42, 0), "d8b860", novo)
			bloco(Vector3(0.46, 0.05, 0.46), Vector3(0.65, 2.58, 0), "2a2522", novo)
			for lado: float in [-0.12, 0.12]:
				bloco(Vector3(0.15, 0.6, 0.18), Vector3(0.65 + lado, 1.35, 0), "6a5a40", novo)
				bloco(Vector3(0.5, 0.13, 0.15), Vector3(0.65 + lado * 3.4, 2.1, 0), "d8b860", novo)
			bloco(Vector3(0.03, 0.5, 0.03), Vector3(0.65, 2.85, 0), "c8b48a", novo)
		"velas":
			for i in 15:
				var lugar := Vector3(-1.4 + 0.2 * i, 0.0, -0.5 - 0.25 * (i % 2))
				bloco(Vector3(0.05, 0.16, 0.05), lugar + Vector3.UP * 0.08, "efe6cf", novo)
				chama(lugar + Vector3.UP * 0.2, novo)
		"presepio":
			bloco(Vector3(1.6, 0.5, 0.8), Vector3(2.9, 0.25, -1.0), "7a5536", novo)
			for lado: float in [-0.55, 0.55]:
				bloco(Vector3(0.06, 0.8, 0.06), Vector3(2.9 + lado, 0.9, -1.25), "5a3f28", novo)
			bloco(Vector3(1.3, 0.05, 0.6), Vector3(2.9, 1.3, -1.1), "c8a860", novo)
			bloco(Vector3(0.3, 0.1, 0.18), Vector3(2.9, 0.55, -0.85), "d8b860", novo)
			bloco(Vector3(0.16, 0.06, 0.08), Vector3(2.9, 0.62, -0.85), "f0e8dc", novo)
			bloco(Vector3(0.13, 0.34, 0.13), Vector3(2.62, 0.67, -1.0), "4a6a9a", novo)
			bloco(Vector3(0.13, 0.38, 0.13), Vector3(3.18, 0.69, -1.0), "7a4a2a", novo)
			bloco(Vector3(0.34, 0.16, 0.14), Vector3(2.45, 0.6, -0.75), "8a5a34", novo)
			chama(Vector3(2.9, 1.1, -1.0), novo)
		"boi":  # uma armação coberta de pano, com alguém embaixo
			bloco(Vector3(0.6, 0.62, 1.35), Vector3(0, 0.95, 0), "1f1c20", novo)
			bloco(Vector3(0.64, 0.5, 1.4), Vector3(0, 0.45, 0), "b8383a", novo)  # a saia de chita
			bloco(Vector3(0.38, 0.36, 0.4), Vector3(0, 1.15, 0.85), "1f1c20", novo)
			for lado: float in [-0.28, 0.28]:
				bloco(Vector3(0.24, 0.06, 0.06), Vector3(lado, 1.36, 0.82), "efe6cf", novo)
				bloco(Vector3(0.05, 0.2, 0.05), Vector3(lado * 1.4, 1.45, 0.82), "efe6cf", novo)
			for i in 10:
				bloco(Vector3(0.1, 0.1, 0.02), Vector3(-0.31 if i < 5 else 0.31, 1.0, -0.5 + 0.24 * (i % 5)), ["e0a03a", "3f8a6a", "e8e0d0"][i % 3], novo)
				novo.get_child(-1).rotation.y = PI / 2
		"bandeiras":  # a do Império: verde, com o losango amarelo e o escudo
			for lado: float in [-3.1, 3.1]:
				bloco(Vector3(0.07, 3.4, 0.07), Vector3(lado, 1.7, -0.8), "6b4a30", novo)
				bloco(Vector3(1.0, 0.7, 0.02), Vector3(lado + 0.52, 3.0, -0.8), "2f7a4a", novo)
				bloco(Vector3(0.46, 0.46, 0.03), Vector3(lado + 0.52, 3.0, -0.8), "e0b83a", novo).rotation.z = PI / 4
				bloco(Vector3(0.16, 0.2, 0.04), Vector3(lado + 0.52, 3.0, -0.8), "3a5a8a", novo)
			for i in 7:  # as luminárias acesas pela festa
				bloco(Vector3(0.1, 0.12, 0.1), Vector3(-2.4 + 0.8 * i, 0.06, -1.3), "a8603a", novo)
				chama(Vector3(-2.4 + 0.8 * i, 0.17, -1.3), novo)


func chama(onde: Vector3, pai: Node3D) -> void:
	var fogo := bloco(Vector3(0.04, 0.1, 0.04), onde, "ffc860", pai)
	var brilho := StandardMaterial3D.new()
	brilho.albedo_color = Color("ffc860")
	brilho.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fogo.material_override = brilho


# A cada compasso, três pessoas da roda atiram uma lima em quem está do outro lado.
func atirar_limas(povo: Node3D) -> void:
	var gente: Array = povo.get_children().filter(func(alguem: Node3D) -> bool: return alguem.has_meta("vaga"))
	for i: int in [0, 3, 6]:
		var de: Node3D = gente[i]
		var para: Node3D = gente[(i + 4) % gente.size()]
		var lima := bloco(Vector3(0.1, 0.1, 0.1), de.position + Vector3.UP * 1.2, LIMAS[i % 4], povo)
		var meio: Vector3 = (de.position + para.position) / 2 + Vector3.UP * 2.3
		var voo := lima.create_tween()
		voo.tween_property(lima, "position", meio, VOO / 2).set_ease(Tween.EASE_OUT)
		voo.tween_property(lima, "position", para.position + Vector3.UP * 1.1, VOO / 2).set_ease(Tween.EASE_IN)
		voo.tween_callback(lima.queue_free)
	Som.tocar("gota", povo, 1.3)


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
	if Regras.ficha(id).get("roda", false):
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
	return Regras.ficha(id).get("lider", "") if Regras.ficha(id).get("lider", "") != "" else textos.ritos[id].quem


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
	if Regras.ficha(id).casa == "" and not Regras.ficha(id).get("calado", false):
		Som.tocar("sino", povo, 1.2)
	var todos: Array = povo.get_children().filter(func(alguem: Node3D) -> bool: return alguem.has_meta("vaga"))
	todos.append(jogador.boneco)
	for quanto: float in [1.0, 0.0]:
		var gesto := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
		for alguem: Node3D in todos:
			gesto.tween_property(alguem, "agachado", quanto * (0.2 if Regras.ficha(id).get("de_pe", false) else 1.0), 0.8)
		await gesto.finished
		await get_tree().create_timer(2.2 if quanto > 0 else 0.4).timeout
		if not is_inside_tree():
			return
