extends Node3D
# A festa junina no terreiro: comidas, barraca do beijo, pescaria, pau de sebo e o casamento matuto.
# A fogueira, os músicos e os pares são os do forró. O calendário está em regras/festa.gd.

const Festa = preload("res://regras/festa.gd")
const Comercio = preload("res://regras/comercio.gd")
const Pessoa = preload("res://vila/pessoa.tscn")
const Aparencia = preload("res://vila/aparencia.gd")
const Materiais = preload("res://vila/materiais.gd")
const Plantas = preload("res://vila/plantas.gd")
const COMIDAS := Vector3(-5.8, 0, -5.6)
const BEIJO := Vector3(7.4, 0, -1.6)
const PESCARIA := Vector3(6.4, 0, 6.0)
const PAU := Vector3(-8.2, 0, 0.4)
const ALTAR := Vector3(-6.4, 0, 6.4)
const PREMIO := 12  # as moedas na ponta do pau de sebo
const PRECO_DO_BEIJO := 2
const PUXADAS := 3  # pescarias por noite
const COMO_FICAR := {"beijo": {"usa_saia": true, "idade": "adulto", "cor_roupa": "d07a8a", "cor_calca": "d07a8a"},
	"pescaria": {"usa_saia": false, "idade": "velho", "cor_roupa": "3f7f8f", "usa_chapeu": true},
	"valdemar": {"usa_saia": false, "idade": "adulto", "cor_roupa": "8a5a34", "usa_chapeu": true},
	"pureza": {"usa_saia": true, "idade": "velho", "cor_roupa": "8a7ab0", "cor_calca": "8a7ab0"}}

var vila: Node3D
var textos: Dictionary
var ligada := false
var arraial := Node3D.new()  # tudo o que só existe nas noites de festa
var beijoqueiros := {}
var pescador: Node3D
var noivos := {}
var casados := false


func comecar(dona: Node3D) -> void:
	vila = dona
	textos = JSON.parse_string(FileAccess.get_file_as_string("res://textos/festa.json"))
	add_child(arraial)


# Uma cena da história que espera no terreiro vem antes da festa.
func e_hoje() -> bool:
	var cena: Dictionary = vila.cena.cena
	var peste: bool = String(cena.get("id", "")).begins_with("peste")
	var ocupado: bool = vila.cena.espera_na_rua() and cena.lugar in ["venda", "estrada"]
	return not ocupado and Festa.e_noite(Partida.dia, Partida.data, vila.tempo_de_hoje(), peste)


func e_agora() -> bool:
	return not Partida.tem_paciente() and e_hoje()


func noticia() -> String:
	return "\n" + textos.avisos[Festa.santo(Partida.data)] if e_hoje() else ""


# --- Armar e desarmar --------------------------------------------------------

func armar() -> void:
	if ligada:
		return
	ligada = true
	casados = false
	arraial.global_position = Festa.TERREIRO
	vila.forro.comecar(Festa.TERREIRO)
	var comidas := barraca(COMIDAS, Color("e0a03a"), vila.comercio.textos.lojas.festa.placa)
	pratos(comidas)
	vila.comercio.contratar("festa", comidas, Vector3(1.75, 0, 0.7))
	var beijo := barraca(BEIJO, Color("d07a8a"), textos.beijo.placa)
	coracao(beijo)
	beijoqueiros.marialva = figurante("beijo", textos.beijo.voz, beijo, Vector3(-0.2, 0, -0.5))
	beijoqueiros.valdemar = figurante("valdemar", textos.beijo.gente.valdemar.nome, beijo, Vector3(-1.0, 0, -0.55))
	beijoqueiros.pureza = figurante("pureza", textos.beijo.gente.pureza.nome, beijo, Vector3(0.65, 0, -0.55))
	var pesca := barraca(PESCARIA, Color("3f7f8f"), textos.pescaria.placa)
	peixes(pesca)
	pescador = figurante("pescaria", textos.pescaria.voz, pesca, Vector3(-1.75, 0, 0.7))
	pau_de_sebo()
	altar()
	varais()


func desarmar() -> void:
	if not ligada:
		return
	ligada = false
	beijoqueiros.clear()
	noivos.clear()
	pescador = null
	vila.comercio.donos.erase("festa")
	arraial.queue_free()
	arraial = Node3D.new()
	add_child(arraial)


func bloco(tamanho: Vector3, onde: Vector3, material: Material, pai: Node3D, solido := false) -> MeshInstance3D:
	return vila.get_node("Mapa").bloco(tamanho, onde, material, solido, pai)


# Toda barraca olha para a fogueira.
func barraca(onde: Vector3, cor: Color, nome: String) -> Node3D:
	var nova := Node3D.new()
	arraial.add_child(nova)
	nova.position = onde
	nova.rotation.y = atan2(-onde.x, -onde.z)
	var madeira := Materiais.madeira(Color("7a5638"))
	for x: float in [-1.4, 1.4]:
		for z: float in [-0.95, 0.75]:
			bloco(Vector3(0.09, 2.5, 0.09), Vector3(x, 1.25, z), madeira, nova)
	bloco(Vector3(2.9, 1.9, 0.05), Vector3(0, 1.3, -0.95), Materiais.pano(cor.darkened(0.35)), nova, true)
	bloco(Vector3(2.7, 0.92, 0.5), Vector3(0, 0.46, 0.35), madeira, nova, true)
	bloco(Vector3(2.8, 0.7, 0.03), Vector3(0, 0.5, 0.62), Materiais.pano(cor), nova)  # a toalha
	vila.comercio.toldo(nova, cor, Vector3(0, 2.6, 0.25), 3.1)
	vila.comercio.placa(nova, nome, Vector3(0, 2.95, 0.7), 0.8)
	var luz := OmniLight3D.new()
	luz.light_color = Color("ffc27a")
	luz.light_energy = 0.9
	luz.omni_range = 4.5
	luz.position = Vector3(0, 2.1, 1.0)
	nova.add_child(luz)
	return nova


func figurante(papel: String, nome: String, onde: Node3D, lugar: Vector3) -> Node3D:
	var novo := Pessoa.instantiate()
	onde.add_child(novo)
	novo.position = lugar
	Aparencia.vestir(novo, nome, COMO_FICAR[papel].merged({"bengala": false}))
	novo.ficar_na_rua()
	return novo


func pratos(onde: Node3D) -> void:
	for i in 7:
		var x := -1.1 + 0.36 * i
		vila.comercio.tubo(onde, 0.15, 0.1, 0.05, Materiais.cal(Color("e6dfcd")), Vector3(x, 0.95, 0.35))
		var cor := Color(["e8c45a", "f0e8d0", "a8b84a", "8a5a2a", "e0b040", "e8c45a", "9a3a2a"][i])
		vila.comercio.tubo(onde, 0.05, 0.12, 0.12, Materiais.cal(cor), Vector3(x, 1.03, 0.35))


# Dois círculos e um losango: de longe, um coração.
func coracao(onde: Node3D) -> void:
	var tinta := Materiais.pano(Color("c8263c"))
	for lado: float in [-1.0, 1.0]:
		vila.comercio.tubo(onde, 0.17, 0.17, 0.05, tinta, Vector3(0.115 * lado, 0.68, 0.66)).rotation.x = PI / 2
	bloco(Vector3(0.325, 0.325, 0.05), Vector3(0, 0.55, 0.66), tinta, onde).rotation.z = PI / 4


func peixes(onde: Node3D) -> void:
	bloco(Vector3(2.3, 0.03, 0.4), Vector3(0, 0.94, 0.35), Materiais.areia(Color("e8d3a4")), onde)
	for i in 6:
		var peixe := bloco(Vector3(0.2, 0.12, 0.03), Vector3(-0.95 + 0.38 * i, 1.03, 0.35 + 0.08 * (i % 2)), Materiais.pano(Color(vila.forro.CORES[i])), onde)
		peixe.rotation.y = 0.5 * (i % 3)
	bloco(Vector3(0.03, 0.03, 1.5), Vector3(1.2, 1.35, 0.9), Materiais.madeira(Color("9a7248")), onde).rotation.x = 0.5


func pau_de_sebo() -> void:
	var tronco := Node3D.new()
	tronco.name = "Pau"
	arraial.add_child(tronco)
	tronco.position = PAU
	vila.comercio.tubo(tronco, 0.09, 0.14, 5.2, Materiais.cal(Color("c9a468")), Vector3(0, 2.6, 0)).visibility_range_end = 60.0
	vila.comercio.tubo(tronco, 0.42, 0.42, 0.05, Materiais.madeira(Color("6b4a30")), Vector3(0, 5.1, 0)).visibility_range_end = 60.0
	for i in 6:
		var angulo := TAU * i / 6
		bloco(Vector3(0.1, 0.36, 0.02), Vector3(cos(angulo) * 0.4, 4.9, sin(angulo) * 0.4), Materiais.pano(Color(vila.forro.CORES[i])), tronco)
	vila.get_node("Mapa").parede(Vector3(0.3, 5, 0.3), Vector3(0, 2.5, 0), tronco)


func altar() -> void:
	var lugar := Node3D.new()
	lugar.name = "Altar"
	arraial.add_child(lugar)
	lugar.position = ALTAR
	lugar.rotation.y = atan2(-ALTAR.x, -ALTAR.z)
	var madeira := Materiais.madeira(Color("6b4a30"))
	bloco(Vector3(4.6, 0.06, 3.2), Vector3(0.3, 0.03, -0.5), Materiais.madeira(Color("9a7248")), lugar)
	for x: float in [-1.5, 1.5]:
		bloco(Vector3(0.1, 2.9, 0.1), Vector3(x, 1.45, -1.8), madeira, lugar)
	bloco(Vector3(3.2, 0.1, 0.1), Vector3(0, 2.85, -1.8), madeira, lugar)
	# O arco de folhas, com flores de papel.
	for i in 15:
		var angulo := PI * i / 14.0
		var onde := Vector3(-cos(angulo) * 1.55, 1.9 + sin(angulo) * 1.05, -1.8)
		vila.comercio.tubo(lugar, 0.02, 0.2, 0.34, Materiais.planta(Color("5f8a45")), onde)
		if i % 2 == 0:
			var flor := SphereMesh.new()
			flor.radius = 0.09
			flor.height = 0.16
			vila.comercio.peca(lugar, flor, Materiais.pano(Color(vila.forro.CORES[i % 8])), onde + Vector3(0, 0, 0.14))
	var luz := OmniLight3D.new()
	luz.light_color = Color("ffc27a")
	luz.light_energy = 1.2
	luz.omni_range = 6.0
	luz.position = Vector3(0.3, 2.4, 1.6)
	lugar.add_child(luz)
	vila.comercio.placa(lugar, textos.casamento.placa, Vector3(0, 3.3, -1.75), 0.8)
	for papel: String in textos.elenco:
		var ficha: Dictionary = textos.elenco[papel]
		var ator := Pessoa.instantiate()
		lugar.add_child(ator)
		ator.position = Vector3(ficha.lugar[0], 0, ficha.lugar[2])
		Aparencia.vestir(ator, ficha.nome, ficha.fixo.merged({"bengala": false}))
		ator.ficar_na_rua()
		noivos[papel] = ator
	noivos.noivo.rotation.y = PI / 2
	noivos.noiva.rotation.y = -PI / 2
	noivos.pai.rotation.y = -PI / 2
	enfeitar_os_noivos()
	var fugiu: String = roteiro().ausente
	if fugiu != "" and not "casamento" in Partida.feito_hoje:
		noivos[fugiu].hide()


# O véu, a barriga de travesseiro e a espingarda, que é de pau.
func enfeitar_os_noivos() -> void:
	var branco := Materiais.pano(Color("fbf8ee"))
	var barriga := SphereMesh.new()
	barriga.radius = 0.2
	barriga.height = 0.36
	vila.comercio.peca(noivos.noiva, barriga, branco, Vector3(0, 1.0, 0.15))
	bloco(Vector3(0.42, 0.7, 0.03), Vector3(0, 1.36, -0.2), branco, noivos.noiva).rotation.x = 0.12
	for i in 5:
		var flor := SphereMesh.new()
		flor.radius = 0.045
		flor.height = 0.09
		vila.comercio.peca(noivos.noiva, flor, Materiais.pano(Color("e8788a") if i % 2 else Color("f3d060")), Vector3(-0.12 + 0.06 * i, 1.74, 0.05))
	bloco(Vector3(0.05, 1.2, 0.05), Vector3(0.3, 1.0, 0.15), Materiais.madeira(Color("4a3222")), noivos.pai).rotation.z = 0.12


# Bandeirinhas do meio do terreiro até cada barraca.
func varais() -> void:
	var forma := PrismMesh.new()
	forma.size = Vector3(0.2, 0.24, 0.01)
	var pontas: Array[Vector3] = [COMIDAS, BEIJO, PESCARIA, PAU, ALTAR]
	var todas := MultiMesh.new()
	todas.transform_format = MultiMesh.TRANSFORM_3D
	todas.use_colors = true
	todas.mesh = forma
	var por_fio := 18
	todas.instance_count = pontas.size() * por_fio
	for linha in pontas.size():
		var de := pontas[linha] + Vector3.UP * 3.9
		var ate := pontas[(linha + 1) % pontas.size()] + Vector3.UP * 3.9
		var ao_longo := (ate - de).normalized()
		for i in por_fio:
			var t := i / float(por_fio - 1)
			var barriga := 0.6 * (1.0 - pow(2.0 * t - 1.0, 2.0))
			var base := Basis(Vector3.UP, atan2(-ao_longo.z, ao_longo.x)) * Basis(Vector3.BACK, PI)
			todas.set_instance_transform(linha * por_fio + i, Transform3D(base, de.lerp(ate, t) + Vector3.DOWN * barriga))
			todas.set_instance_color(linha * por_fio + i, Color(vila.forro.CORES[(i + linha) % 8]))
	var varal := MultiMeshInstance3D.new()
	varal.multimesh = todas
	varal.material_override = Plantas.tinta(Color.WHITE)
	varal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arraial.add_child(varal)


# --- O que E faz na festa ----------------------------------------------------

func alvos() -> Array[Dictionary]:
	if not ligada:
		return []
	var lista: Array[Dictionary] = [
		{"no": beijoqueiros.marialva, "dica": textos.beijo.dica, "acao": chegar_no_beijo, "alcance": 3.0},
		{"no": pescador, "dica": textos.pescaria.dica, "acao": chegar_na_pescaria},
		{"no": arraial.get_node("Pau"), "dica": textos.pau.dica, "acao": mostrar_o_pau, "alcance": 1.8}]
	if casados or "casamento" in Partida.feito_hoje:
		lista.append({"no": noivos.noiva, "dica": textos.casamento.dica, "acao": func() -> void: vila.noticias.text = textos.casamento.esperar})
	else:
		lista.append({"no": noivos.noiva, "dica": textos.casamento.dica, "acao": casar, "alcance": 3.6})
	return lista


func dizer(quem: String, frase: String) -> String:
	Som.falar(quem, frase)
	return "\"%s\"" % frase


func fechar(quem: Node3D = null) -> void:
	if quem:
		vila.gestos.calar(quem)
	vila.fechar_painel()


func painel(titulo: String, texto: String, opcoes: Array[Dictionary], quem: Node3D = null) -> void:
	opcoes.append({"texto": textos.sair, "acao": fechar.bind(quem)})
	vila.painel.mostrar(titulo, texto, opcoes)


# Chega perto de uma barraca sem dar a volta no balcão.
func parar_diante(quem: Node3D, metros: float) -> void:
	vila.abrir_painel()
	var frente := quem.global_position + quem.global_basis.z.normalized() * metros
	await vila.jogador.caminhar_ate(frente)
	await vila.gestos.virar(vila.jogador.boneco, quem.global_position)
	vila.comercio.filmar_de_frente(quem, Vector3(1.5, 1.9, 4.2), Vector3(0, 1.2, 0), 1.6)
	await vila.gestos.esperar(0.3)
	vila.gestos.falar(quem)


# --- A barraca do beijo ------------------------------------------------------

func chegar_no_beijo() -> void:
	var dona: Node3D = beijoqueiros.marialva
	await parar_diante(dona, 1.7)
	mostrar_o_beijo(dizer(textos.beijo.voz, textos.beijo.convite))


func mostrar_o_beijo(frase: String) -> void:
	var opcoes: Array[Dictionary] = []
	for id: String in textos.beijo.gente:
		var ja: bool = "beijo_" + id in Partida.feito_hoje
		var texto: String = textos.beijo.gente[id].opcao
		opcoes.append({"texto": texto if not ja else texto.get_slice("     ", 0) + "     (%s)" % textos.ja_foi,
			"ativa": not ja and Partida.dinheiro >= PRECO_DO_BEIJO, "acao": beijar.bind(id)})
	opcoes.append({"texto": textos.beijo.ajudar, "ativa": not "ajudou_na_barraca" in Partida.feito_hoje, "acao": ajudar})
	painel(textos.beijo.placa, frase + "\n\n" + textos.beijo.texto.format({"dinheiro": Partida.dinheiro}), opcoes, beijoqueiros.marialva)


# Um beijo no rosto, e só. O dinheiro vai para os retirantes, então rende um pouco de honra.
func beijar(id: String) -> void:
	if Partida.embriaguez > 0.6:
		mostrar_o_beijo(dizer(textos.beijo.voz, textos.beijo.bebado))
		return
	vila.painel.hide()
	vila.gestos.calar(beijoqueiros.marialva)
	Partida.feito_hoje.append("beijo_" + id)
	Partida.aplicar({"dinheiro": -PRECO_DO_BEIJO, "honra": 1, "fama": 0})
	Comercio.sentir({"pratica": "carisma", "pontos": 2}, Partida)
	Som.tocar("moeda")
	var quem: Node3D = beijoqueiros[id]
	var boneco: Node3D = vila.jogador.boneco
	await vila.jogador.caminhar_ate(quem.global_position + quem.global_basis.z.normalized() * 1.45)
	await vila.gestos.virar(boneco, quem.global_position)
	vila.comercio.filmar_de_frente(quem, Vector3(2.3, 1.75, 1.9), Vector3(0, 1.4, 0.7), 0.0)
	var de := quem.position
	var chega := create_tween().set_trans(Tween.TRANS_SINE)
	chega.tween_property(quem, "position:z", de.z + 0.4, 0.3)
	chega.parallel().tween_property(quem, "curvatura", 0.42, 0.35)
	chega.parallel().tween_property(boneco, "curvatura", 0.42, 0.35)
	chega.tween_callback(func() -> void:
		Som.tocar("vidro", null, 2.2, -10.0)
		subir_coracoes(quem.global_position + Vector3.UP * 1.9))
	chega.tween_interval(0.5)
	chega.tween_property(quem, "curvatura", 0.0, 0.3)
	chega.parallel().tween_property(boneco, "curvatura", 0.0, 0.3)
	chega.parallel().tween_property(quem, "position:z", de.z, 0.3)
	await chega.finished
	mostrar_o_beijo(dizer(textos.beijo.gente[id].nome, textos.beijo.gente[id].fim))


func subir_coracoes(onde: Vector3) -> void:
	for i in 5:
		var letra := Label3D.new()
		letra.text = "♥"
		letra.font_size = 90
		letra.pixel_size = 0.003
		letra.modulate = Color("ff5a78")
		letra.outline_size = 14
		letra.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		arraial.add_child(letra)
		letra.global_position = onde + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3))
		var voo := letra.create_tween().set_parallel()
		voo.tween_property(letra, "position:y", letra.position.y + randf_range(0.7, 1.3), 1.3)
		voo.tween_property(letra, "modulate:a", 0.0, 1.3)
		voo.chain().tween_callback(letra.queue_free)


func ajudar() -> void:
	Partida.feito_hoje.append("ajudou_na_barraca")
	var pessoas := Festa.fila_do_beijo(Partida.fama)
	Partida.aplicar({"dinheiro": 0, "honra": 1 + pessoas / 3, "fama": 1})
	vila.painel.hide()
	await vila.escurecer(1.0)
	await vila.escurecer(0.0)
	var conta: String = textos.beijo.fila_curta
	if pessoas > 1:
		conta = textos.beijo.fila.format({"pessoas": pessoas, "moedas": pessoas * PRECO_DO_BEIJO})
	mostrar_o_beijo(conta + "\n\n" + dizer(textos.beijo.voz, textos.beijo.render))


# --- A pescaria --------------------------------------------------------------

func chegar_na_pescaria() -> void:
	vila.abrir_painel()
	await vila.gestos.aproximar(pescador)
	vila.comercio.filmar_de_frente(pescador, Vector3(1.6, 1.9, 3.8), Vector3(0.6, 1.1, 0), 1.5)
	vila.gestos.falar(pescador)
	var cansou: bool = Partida.feito_hoje.count("pescaria") >= PUXADAS
	mostrar_a_pescaria(dizer(textos.pescaria.voz, textos.pescaria.chega if cansou else textos.pescaria.convite))


func mostrar_a_pescaria(frase: String) -> void:
	var opcoes: Array[Dictionary] = [{"texto": textos.pescaria.jogar, "acao": pescar,
		"ativa": Partida.dinheiro >= 1 and Partida.feito_hoje.count("pescaria") < PUXADAS}]
	painel(textos.pescaria.placa, frase + "\n\n" + textos.beijo.texto.format({"dinheiro": Partida.dinheiro}), opcoes, pescador)


func pescar() -> void:
	Partida.feito_hoje.append("pescaria")
	Partida.dinheiro -= 1
	var pontos: int = await vila.jogos.abrir_tela("pescaria", {})
	var prenda: Dictionary = textos.pescaria.prendas.back()
	for candidata: Dictionary in textos.pescaria.prendas:
		if pontos <= int(candidata.ate):
			prenda = candidata
			break
	Comercio.sentir(prenda.efeito, Partida)
	Som.tocar("moeda" if prenda.efeito.has("dinheiro") else "folhas")
	mostrar_a_pescaria(dizer(textos.pescaria.voz, prenda.fim))


# --- O pau de sebo -----------------------------------------------------------

func mostrar_o_pau(frase := "") -> void:
	vila.abrir_painel()
	if "venceu_o_pau" in Partida.feito_hoje:
		painel(textos.pau.titulo, frase if frase else textos.pau.acabou, [])
		return
	var chance := Festa.chance_no_pau(Partida.feito_hoje.count("escorregou"))
	var texto: String = textos.pau.texto.format({"premio": PREMIO})
	painel(textos.pau.titulo, frase if frase else texto, [{"texto": textos.pau.subir.format({"chance": chance}), "acao": subir.bind(chance)}])


func subir(chance: int) -> void:
	vila.painel.hide()
	var chegou: bool = Partida.dado.randi_range(1, 100) <= chance
	var jogador: CharacterBody3D = vila.jogador
	var boneco: Node3D = jogador.boneco
	var tronco: Vector3 = arraial.get_node("Pau").global_position
	await vila.gestos.chegar(tronco, 0.55)
	vila.gestos.filmar(Transform3D(Basis.IDENTITY, tronco + Vector3(5.2, 2.6, 4.2)).looking_at(tronco + Vector3.UP * 2.3), 0.0)
	boneco.posando = true
	jogador.set_physics_process(false)
	for lado: String in ["E", "D"]:
		boneco.get_node("%Braco" + lado).rotation_degrees = Vector3(-115, 0, 0)
		boneco.get_node("%Cotovelo" + lado).rotation_degrees.x = -35
	var ate := 3.5 if chegou else randf_range(1.2, 2.9)
	var escalada := create_tween()
	for puxada in 6:
		escalada.tween_property(boneco, "position:y", ate * (puxada + 1) / 6.0, 0.28).set_trans(Tween.TRANS_BACK)
		escalada.parallel().tween_property(boneco.get_node("%PernaE"), "rotation:x", -0.6 if puxada % 2 else 0.1, 0.28)
		escalada.parallel().tween_property(boneco.get_node("%PernaD"), "rotation:x", 0.1 if puxada % 2 else -0.6, 0.28)
	escalada.tween_interval(0.5 if chegou else 0.15)
	escalada.tween_callback(func() -> void: Som.tocar("moeda" if chegou else "folhas", null, 1.0 if chegou else 0.6))
	escalada.tween_property(boneco, "position:y", 0.0, 1.2 if chegou else 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await escalada.finished
	Som.tocar("madeira", null, 0.7)
	for peca: String in ["%PernaE", "%PernaD"]:
		boneco.get_node(peca).rotation.x = 0.0
	vila.gestos.braco(boneco, "E", "solto", 0.2)
	await vila.gestos.braco(boneco, "D", "solto", 0.2)
	jogador.set_physics_process(true)
	boneco.posando = false
	if chegou:
		Partida.feito_hoje.append("venceu_o_pau")
		Partida.aplicar({"dinheiro": PREMIO, "honra": 0, "fama": 2})
		mostrar_o_pau(textos.pau.venceu)
	else:
		Partida.feito_hoje.append("escorregou")
		Partida.vida = maxi(5, Partida.vida - Festa.TOMBO)
		mostrar_o_pau(textos.pau.caiu.pick_random())


# --- O casamento matuto ------------------------------------------------------

func roteiro() -> Dictionary:
	return Festa.roteiro(textos, Partida.dia)


func casar() -> void:
	Partida.feito_hoje.append("casamento")
	vila.abrir_painel()
	var frente: Vector3 = arraial.get_node("Altar").to_global(Vector3(-0.4, 0, 2.6))
	await vila.jogador.caminhar_ate(frente)
	await vila.gestos.virar(vila.jogador.boneco, noivos.padre.global_position)
	filmar_o_altar()
	passo(0)


# De frente para o altar, com os noivos na metade esquerda da tela, que o painel deixa livre.
func filmar_o_altar() -> void:
	var lugar: Node3D = arraial.get_node("Altar")
	var de := lugar.to_global(Vector3(1.6, 2.1, 5.4))
	vila.gestos.filmar(Transform3D(Basis.IDENTITY, de).looking_at(lugar.to_global(Vector3(0.3, 1.1, -0.2))), 1.9)


func ficha_de(papel: String) -> String:
	return textos.elenco[papel].nome


func fala_de(papel: String, frase: String) -> String:
	for ator: Node3D in noivos.values():
		vila.gestos.calar(ator)
	vila.gestos.falar(noivos[papel])
	return "%s: %s" % [ficha_de(papel), dizer(ficha_de(papel), frase)]


func passo(numero: int) -> void:
	var agora: Dictionary = roteiro().passos[numero]
	var opcoes: Array[Dictionary] = []
	for resposta: Dictionary in agora.respostas:
		var texto: String = resposta.texto
		if resposta.has("falha"):
			texto += "     (convencer: %d%%)" % Partida.chance_de_convencer(agora.quem)
		if not resposta.has("precisa") or resposta.precisa in Partida.itens:
			opcoes.append({"texto": texto, "acao": responder.bind(numero, resposta)})
	vila.painel.mostrar(roteiro().titulo, fala_de(agora.quem, agora.fala), opcoes)


func responder(numero: int, resposta: Dictionary) -> void:
	var agora: Dictionary = roteiro().passos[numero]
	var fim: Dictionary = resposta
	if resposta.has("falha") and not Partida.convencer(agora.quem):
		fim = resposta.falha
	Comercio.sentir(fim.efeito, Partida)
	if fim.get("volta", false):
		noivos.noivo.show()
	if fim.get("noivo", false):
		# O doutor toma o lugar do noivo, no palco e na foto.
		await vila.jogador.caminhar_ate(noivos.noivo.global_position)
		await vila.gestos.virar(vila.jogador.boneco, noivos.noiva.global_position)
	var ultimo: bool = numero == roteiro().passos.size() - 1
	var opcoes: Array[Dictionary] = [{"texto": textos.assistir if ultimo else textos.continuar,
		"acao": quadrilha if ultimo else passo.bind(numero + 1)}]
	vila.painel.mostrar(roteiro().titulo, fala_de(fim.get("quem", agora.quem), fim.fim), opcoes)


# "Olha a cobra!" "É mentira!" O marcador grita, e todo mundo dança em volta da fogueira.
func quadrilha() -> void:
	casados = true
	vila.painel.hide()
	Som.calar()
	for ator: Node3D in noivos.values():
		vila.gestos.calar(ator)
	vila.gestos.soltar_camera()
	var meio: Vector3 = arraial.global_position
	var jogador: CharacterBody3D = vila.jogador
	jogador.collision_mask = 1
	await jogador.caminhar_ate(meio + Vector3(-3.6, 0, 3.6))
	vila.gestos.filmar(Transform3D(Basis.IDENTITY, meio + Vector3(-1.0, 3.6, 10.0)).looking_at(meio + Vector3(0, 1.0, 0)), 0.0, 0.8)
	gritar_a_quadrilha()
	await vila.gestos.dancar(meio)
	await vila.gestos.dancar(meio)
	jogador.collision_mask = 5
	vila.festejar()
	vila.legenda.text = ""
	vila.noticias.text = textos.dancou
	vila.fechar_painel()


func gritar_a_quadrilha() -> void:
	for grito: String in textos.quadrilha:
		if not ligada or not is_inside_tree():
			return
		vila.legenda.text = grito
		await vila.gestos.esperar(maxf(Som.falar(textos.marcador, grito), 2.0))
	if vila.legenda.text == textos.quadrilha.back():
		vila.legenda.text = ""
