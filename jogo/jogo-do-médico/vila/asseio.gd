extends Node3D
# O doutor se cuida: acorda de pijama, troca de roupa, toma banho, faz a barba e corta o cabelo.
# E o que o estado dele muda na rua e na tela. As contas ficam em regras/estado.gd e regras/partida.gd.

const Estado = preload("res://regras/estado.gd")
const Materiais = preload("res://vila/materiais.gd")
const TINA := Vector3(-3.2, 0, 1.1)  # entre dois cantos de móveis (CANTOS, em reforma.gd), debaixo da prateleira
const JOELHO := 0.35  # metros de água
const VISTO := 8.0  # metros: de mais perto que isto, dá para ver que é pijama
const ESPANTO := 9.0  # segundos entre uma pessoa espantada e a próxima
# A cor que fecha as bordas da tela, e quanto ela pesa.
const VISTAS := {"bebado": Color(0.16, 0.2, 0.05, 0.75), "doente": Color(0.5, 0.16, 0.05, 0.5), "ressaca": Color(0.85, 0.85, 0.8, 0.35)}

var vila: Node3D
var textos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/asseio.json"))
var tina := Marker3D.new()
var vista := TextureRect.new()
var falta := 2.0  # segundos até alguém reparar no pijama
var tempo := 0.0


func comecar(dona: Node3D) -> void:
	vila = dona
	mobiliar(vila.casa)
	var tinta := Gradient.new()
	tinta.set_color(0, Color(1, 1, 1, 0))
	tinta.set_color(1, Color.WHITE)
	tinta.set_offset(0, 0.45)
	var roda := GradientTexture2D.new()
	roda.gradient = tinta
	roda.fill = GradientTexture2D.FILL_RADIAL
	roda.fill_from = Vector2(0.5, 0.5)
	roda.fill_to = Vector2(1.1, 0.5)
	vista.texture = roda
	vista.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vista.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vista.modulate = Color(0, 0, 0, 0)
	vila.get_node("Interface").add_child(vista)
	vila.get_node("Interface").move_child(vista, 0)  # atrás de tudo o que se lê
	if Partida.de_pijama:
		acordar()


func mobiliar(casa: Node3D) -> void:
	var tabua := Materiais.madeira(Color("7a5632"))
	peca(casa, 0.62, 0.52, 0.55, TINA + Vector3(0, 0.275, 0), tabua)
	peca(casa, 0.64, 0.64, 0.05, TINA + Vector3(0, 0.42, 0), Materiais.madeira(Color("3c3a3c")))
	peca(casa, 0.56, 0.56, 0.02, TINA + Vector3(0, 0.55, 0), Materiais.cal(Color("7f9da3")))  # a água
	var mapa: Node3D = vila.get_node("Mapa")
	mapa.parede(Vector3(1.1, 0.6, 1.1), TINA + Vector3(0, 0.3, 0), casa)
	mapa.bloco(Vector3(0.56, 0.76, 0.04), Vector3(-0.97, 1.6, 3.97), tabua, false, casa)
	mapa.bloco(Vector3(0.44, 0.64, 0.05), Vector3(-0.97, 1.6, 3.96), Materiais.cal(Color("b9c9cc")), false, casa)  # o espelho
	casa.add_child(tina)
	tina.position = TINA + Vector3(0.95, 0, 0)


func peca(casa: Node3D, em_cima: float, embaixo: float, altura: float, lugar: Vector3, material: Material) -> void:
	var nova := MeshInstance3D.new()
	nova.mesh = CylinderMesh.new()
	nova.mesh.top_radius = em_cima
	nova.mesh.bottom_radius = embaixo
	nova.mesh.height = altura
	nova.material_override = material
	nova.position = lugar
	casa.add_child(nova)


# A vila já está montada na rua. Só o médico vai para dentro, ao lado da cama.
func acordar() -> void:
	var jogador: CharacterBody3D = vila.jogador
	jogador.global_position = vila.casa.get_node("CamaLugar").global_position
	jogador.boneco.rotation.y = -PI / 2  # de costas para a cama
	jogador.braco.rotation.y = PI / 2
	vila.noticias.text = (textos.acordou if Partida.cidade == 0 else textos.acordou_fora) + "\n" + vila.noticias.text


func alvos() -> Array[Dictionary]:
	return [{"no": tina, "dica": textos.tina, "acao": abrir, "alcance": 1.6}]


# --- Em casa -----------------------------------------------------------------

func vestir() -> void:
	await no_escuro("folhas", func() -> void: Partida.de_pijama = false)
	vila.noticias.text = textos.vestiu


# A tela apaga, a coisa acontece e a tela volta: o que é de cada um fica com cada um.
func no_escuro(som: String, acao: Callable) -> void:
	await vila.agir(func() -> void:
		await vila.escurecer(1.0)
		Som.tocar(som, null, 0.8)
		acao.call()
		vila.bau.arrumar()
		await vila.gestos.esperar(0.5)
		await vila.escurecer(0.0))


func abrir() -> void:
	vila.abrir_painel()
	var frases := {}
	var opcoes: Array[Dictionary] = []
	for cuidado: String in Partida.asseio:
		var dias: int = Partida.asseio[cuidado]
		frases[cuidado] = textos.ha[cuidado][mini(dias, 2)].format({"dias": dias})
		opcoes.append({"texto": textos.fazer[cuidado], "ativa": dias > 0, "acao": cuidar.bind(cuidado)})
	opcoes.append({"texto": textos.fechar, "acao": vila.fechar_painel})
	vila.painel.mostrar(textos.titulo, "\n".join(frases.values()), opcoes)


func cuidar(cuidado: String) -> void:
	vila.fechar_painel()
	await no_escuro("liquido" if cuidado == "banho" else "folhas", Partida.cuidar_de_si.bind(cuidado))
	vila.noticias.text = textos.feito[cuidado]


# De pijama, a porta pergunta antes.
func perguntar_na_porta() -> void:
	var frases: Dictionary = textos.porta
	vila.abrir_painel()
	vila.painel.mostrar(frases.titulo, frases.texto, [
		{"texto": frases.vestir, "acao": func() -> void:
			vila.fechar_painel()
			await vestir()
			vila.sair()},
		{"texto": frases.assim, "acao": func() -> void:
			vila.fechar_painel()
			vila.sair(true)},
		{"texto": frases.ficar, "acao": vila.fechar_painel}] as Array[Dictionary])


# --- Na rua e na tela --------------------------------------------------------

func _process(delta: float) -> void:
	if vila == null:
		return
	tempo += delta
	olhar(delta)
	# Com água pelo joelho já dá para se lavar: na seca, o açude não tem mais que isso.
	if Partida.asseio.banho > 0 and vila.jogador.arredores.fundura(vila.jogador.global_position) > JOELHO:
		var estava_sujo := Estado.passou(Partida.asseio, "banho")
		Partida.cuidar_de_si("banho")
		if estava_sujo:
			vila.noticias.text = textos.rio
	if Partida.de_pijama and not vila.conversando and not vila.perigo.encerrado and vila.jogador.global_position.x < 60 and not vila.moradas.dentro:
		falta -= delta
		if falta <= 0 and alguem_viu():
			falta = ESPANTO
			passar_vergonha()


func alguem_viu() -> bool:
	var de_onde: Vector3 = vila.jogador.global_position
	for grupo: String in ["Gente", "Moradores"]:
		for alguem: Node3D in vila.get_node(grupo).get_children():
			if alguem.is_visible_in_tree() and alguem.global_position.distance_to(de_onde) < VISTO:
				return true
	return false


func passar_vergonha() -> void:
	var antes := "pijama" in Partida.feito_hoje
	if Partida.visto_de_pijama():
		vila.noticias.text = textos.vexame_de_novo if antes else textos.vexame
		vila.perigo.policiar()


# As bordas da tela mudam de cor com o corpo. A febre pulsa, e a cachaça vai e vem com a dose.
func olhar(delta: float) -> void:
	var cor := Color(0, 0, 0, 0)
	for estado: String in VISTAS:
		if estado in Partida.estados():
			cor = VISTAS[estado]
			cor.a *= 0.85 + 0.15 * sin(tempo * 2.2)
			break
	vista.modulate = vista.modulate.lerp(cor, minf(1.0, delta * 3.0))
