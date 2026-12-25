extends Node3D
# Seu João na rua: o tamborete, onde ele está hoje, o que diz ao ver o doutor e o que sobra depois dele.
# As histórias estão em textos/conversas.json, e as contas, em regras/contador.gd.

const Contador = preload("res://regras/contador.gd")
const Cidades = preload("res://regras/cidades.gd")
const Convivio = preload("res://regras/convivio.gd")
const Materiais = preload("res://vila/materiais.gd")
const ID := Contador.QUEM
# Um lugar em cada cidade, contado a partir do centro dela, e para onde ele olha.
const LUGARES: Array[Vector3] = [Vector3(3.9, 0, 14.5), Vector3(3.8, 0, 13.5), Vector3(3.9, 0, -7.0), Vector3(3.9, 0, -7.0), Vector3(-4.2, 0, 5.0)]
const ASSENTO := 0.36  # metros: a altura do tamborete
const DESCE := 0.5  # quanto o corpo desce para o quadril encostar no assento
const PERNAS := -1.16  # radianos: esticadas para a frente, com o calcanhar no chão

var vila: Node3D
var textos: Dictionary
var boneco: Node3D
var tamborete := Node3D.new()
var chapeu := MeshInstance3D.new()  # só aparece depois que ele morre
var cidade := -1  # onde ele está
var sentado := false


func comecar(dona: Node3D) -> void:
	vila = dona
	textos = JSON.parse_string(FileAccess.get_file_as_string("res://textos/contador.json"))
	boneco = vila.get_node("Moradores").get_node(NodePath(ID))
	montar_tamborete()


# --- O lugar -----------------------------------------------------------------

# Quem já é conhecido dele encontra Seu João em toda cidade: ele chegou antes. Magoado, fica em casa.
func onde_mora_hoje() -> int:
	var segue: bool = Partida.tem_afinidade(ID, "conhecido") and not Contador.calado(Partida.contos, Partida.dia)
	return Partida.cidade if segue and not Partida.morreu(ID) else 0


func lugar(em: int) -> Vector3:
	return Cidades.LISTA[em].centro + LUGARES[em]


# Chamada de manhã, quando o relógio anda e quando o doutor muda de cidade.
func arrumar() -> void:
	if boneco == null or vila.moradas.dentro == ID:
		return
	var nova := onde_mora_hoje()
	if nova != cidade:
		if cidade >= 0 and nova > 0:
			boneco.novidade = textos.chegou[str(nova)]  # dita uma vez, ao ver o doutor
			boneco.calado = 0.0
		cidade = nova
		tamborete.global_position = lugar(nova)
		boneco.global_position = lugar(nova)
		boneco.rotation.y = -PI / 2 if LUGARES[nova].x > 0 else PI / 2
	boneco.frase = saudacao()
	boneco.evita = Contador.calado(Partida.contos, Partida.dia)
	chapeu.visible = Partida.morreu(ID)
	sentar()


# Se há história nova, ele chama por ela. Senão, cumprimenta conforme o que sente.
func saudacao() -> String:
	if Contador.calado(Partida.contos, Partida.dia):
		return vila.textos.moradores[ID].baixa
	var conversa: Dictionary = Partida.proxima_conversa(ID, vila.conversas[ID])
	if not conversa.is_empty():
		return conversa.gancho
	return vila.textos.moradores[ID].alta if Partida.tem_afinidade(ID, "amigo") else vila.textos.moradores[ID].media


# --- O tamborete -------------------------------------------------------------

func montar_tamborete() -> void:
	add_child(tamborete)
	var madeira := Materiais.madeira(Color("7a5230"))
	var assento := CylinderMesh.new()
	assento.top_radius = 0.19
	assento.bottom_radius = 0.17
	assento.height = 0.05
	assento.radial_segments = 12
	peca(assento, madeira, Vector3(0, ASSENTO - 0.025, 0))
	var pe := CylinderMesh.new()
	pe.top_radius = 0.018
	pe.bottom_radius = 0.022
	pe.height = ASSENTO - 0.05
	pe.radial_segments = 6
	# Três pés, a um terço de volta um do outro: três pontos sempre assentam, até em chão torto.
	for i in 3:
		var angulo := TAU * i / 3
		peca(pe, madeira, Vector3(cos(angulo) * 0.13, pe.height / 2, sin(angulo) * 0.13))
	var copa := CylinderMesh.new()
	copa.top_radius = 0.09
	copa.bottom_radius = 0.24
	copa.height = 0.1
	copa.radial_segments = 14
	chapeu.mesh = copa
	chapeu.material_override = Materiais.pano(Color("b99a5b"))
	chapeu.position.y = ASSENTO + 0.05
	tamborete.add_child(chapeu)


func peca(malha: Mesh, material: Material, onde: Vector3) -> void:
	var nova := MeshInstance3D.new()
	nova.mesh = malha
	nova.material_override = material
	nova.position = onde
	nova.visibility_range_end = 45.0  # de longe não se vê, e cada peça é um desenho a menos
	tamborete.add_child(nova)


func sentar() -> void:
	var pode: bool = vila.moradas.dentro != ID and not boneco.has_meta("rua")
	if pode:
		boneco.position.y = -DESCE * boneco.scale.y
	elif sentado:
		for perna: String in ["%PernaE", "%PernaD"]:
			boneco.get_node(perna).rotation.x = 0.0
	sentado = pode


func _process(_delta: float) -> void:
	if boneco == null:
		return
	tamborete.visible = chapeu.visible or boneco.visible
	if sentado == boneco.has_meta("rua"):  # a sala o trouxe para dentro, ou o devolveu à rua
		sentar()
	if sentado:
		for perna: String in ["%PernaE", "%PernaD"]:
			boneco.get_node(perna).rotation.x = PERNAS


# --- O que ele diz -----------------------------------------------------------

# Fora da história do dia: a versão dele do último acontecimento, ou a verdade seca de quem está magoado.
func frases() -> Array:
	if Contador.calado(Partida.contos, Partida.dia):
		return textos.magoado
	for i in range(Partida.marcas.size() - 1, -1, -1):
		if textos.cronicas.has(Partida.marcas[i]):
			return [textos.cronicas[Partida.marcas[i]]] + vila.textos.prosa[ID]
	return vila.textos.prosa[ID]


# No dia da desfeita ele não aceita conversa. Do outro dia em diante, basta perguntar o resto.
func espera_pergunta() -> bool:
	return not ID in Partida.feito_hoje and Partida.contos.volta > Partida.dia + 1


# --- Depois dele -------------------------------------------------------------

func alvos() -> Array[Dictionary]:
	if chapeu.visible and not "tamborete" in Partida.feito_hoje:
		return [{"no": tamborete, "dica": textos.sentar, "acao": lembrar, "alcance": 1.8}]
	return []


func lembrar() -> void:
	Partida.feito_hoje.append("tamborete")
	Partida.aplicar({"dinheiro": 0, "honra": 1, "fama": 0})
	var frase: String = textos.tamborete[Partida.dia % textos.tamborete.size()]
	vila.noticias.text = frase
	Som.falar("Narrador", frase)
