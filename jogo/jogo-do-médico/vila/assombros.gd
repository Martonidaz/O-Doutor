extends Node3D
# As assombrações: um sinal na noite, e três saídas. Viver, procurar a causa ou ir embora.
# A chance está em regras/assombros.gd e os textos em textos/assombros.json.

const Regras = preload("res://regras/assombros.gd")
const Tempo = preload("res://regras/tempo.gd")
const Pessoa = preload("res://vila/pessoa.tscn")
const Materiais = preload("res://vila/materiais.gd")
const CHEGA := 80.0  # metros: mais longe que isto, nada existe
const SOME := 100.0
const REPARA := 26.0  # daqui você percebe o sinal
const CORDA := 2.4  # metros
const FILA := 9  # as almas da procissão
const RUA := [20.0, -8.5]  # de onde até onde anda a última da fila; a primeira chega à capela
const GALOPE := 13.0  # metros por segundo
const PASSOS := 16  # pegadas acesas, do seco até a água

var vila: Node3D
var textos: Dictionary
var atual := {}  # o id e o nó de cada uma que está por perto
var reparou := {}
var relogios := {}
var espera := 0.0


func comecar(dona: Node3D) -> void:
	vila = dona
	textos = JSON.parse_string(FileAccess.get_file_as_string("res://textos/assombros.json"))


func a_solta() -> Array[String]:
	if not Preferencias.valores.assombros or not Tempo.de_noite(vila.ceu.hora_certa) or vila.ceu.tempo == "chuva":
		return []
	var cem := Regras.chance(Partida.marcas, Partida.embriaguez > 0.2, Partida.fraco())
	return Regras.da_noite(Partida.data, Partida.marcas, cem).filter(func(id: String) -> bool:
		return not "assombro_" + id in Partida.feito_hoje and not (id == "procissao" and vila.forro.ligado))


func _process(delta: float) -> void:
	if vila == null:
		return
	visible = not vila.cena.tocando and not vila.tiroteio.ligado and not vila.casa.visible and vila.moradas.dentro == ""
	if not visible:
		return
	espera -= delta
	if espera <= 0 and not vila.conversando:
		espera = 0.5
		var lista := a_solta()
		for id in Regras.IDS:
			var longe: float = vila.jogador.global_position.distance_to(Regras.LUGARES[id])
			var deve := id in lista and longe < (SOME if atual.has(id) else CHEGA)
			if deve and not atual.has(id):
				chegar(id)
			elif atual.has(id) and not deve:
				sumir(id)
			elif deve and longe < REPARA and not reparou.has(id):
				reparou[id] = true
				vila.noticias.text = textos.assombros[id].sinal
	for id: String in atual:
		relogios[id] += delta
		call("mexer_" + id, atual[id], delta)


func chegar(id: String) -> void:
	var no := Node3D.new()
	no.name = id
	no.position = Regras.LUGARES[id]
	add_child(no)
	atual[id] = no
	relogios[id] = 0.0
	call("montar_" + id, no)


func sumir(id: String) -> void:
	atual[id].queue_free()
	atual.erase(id)


# --- O que E faz -------------------------------------------------------------

func alvos() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for id: String in atual:
		if atual[id].visible:
			lista.append({"no": atual[id], "dica": textos.assombros[id].dica, "alcance": 3.2, "acao": encontrar.bind(id)})
	return lista


func encontrar(id: String) -> void:
	var ficha: Dictionary = textos.assombros[id]
	vila.abrir_painel()
	await vila.gestos.aproximar(atual[id])
	vila.painel.mostrar(ficha.titulo, ficha.encontro, [
		{"texto": ficha.viveu.texto, "acao": escolher.bind(id, Regras.VIVEU)},
		{"texto": ficha.explicou.texto, "acao": escolher.bind(id, Regras.EXPLICOU)},
		{"texto": textos.ir_embora, "acao": deixar.bind(id)}] as Array[Dictionary])
	Som.falar(ficha.voz, ficha.encontro)


# Não viver também é uma escolha: não custa nada, e ela pode voltar outra noite.
func deixar(id: String) -> void:
	Partida.feito_hoje.append("assombro_" + id)
	acabar(id, textos.assombros[id].titulo, textos.foi, "Narrador")


func escolher(id: String, como: String) -> void:
	var ficha: Dictionary = textos.assombros[id]
	var escolha: Dictionary = ficha[como]
	Partida.marcas.append(Regras.marca(id, como))
	Partida.aplicar({"dinheiro": 0, "honra": int(escolha.get("honra", 0)), "fama": int(escolha.get("fama", 0))})
	Partida.vida = clampi(Partida.vida + int(escolha.get("vida", 0)), 10, 100)
	if escolha.has("medicina"):
		Partida.praticar("medicina", int(escolha.medicina))
	Partida.recados.append(escolha.manha)  # a noite deixa um rastro de manhã
	acabar(id, ficha.titulo, escolha.fim, ficha.voz)


func acabar(id: String, titulo: String, texto: String, voz: String) -> void:
	vila.painel.mostrar(titulo, texto, [{"texto": textos.seguir, "acao": seguir.bind(id)}] as Array[Dictionary])
	Som.falar(voz, texto)


func seguir(id: String) -> void:
	if not atual.has(id) or not vila.painel.visible:
		return  # segundo toque no mesmo botão
	var como := Regras.fecho(Partida.marcas)
	if como != "" and not "assombros_fecho" in Partida.marcas:
		Partida.marcas.append("assombros_fecho")
		acabar(id, textos.fechos.titulo, textos.fechos[como], "Narrador")
		return
	vila.painel.hide()
	await vila.escurecer(1.0)
	sumir(id)
	vila.fechar_painel()
	await vila.escurecer(0.0)


# As folhas que entram no caderno das lendas.
func paginas() -> Array[String]:
	var folhas: Array[String] = []
	for id in Regras.IDS:
		for como: String in [Regras.VIVEU, Regras.EXPLICOU]:
			if Regras.marca(id, como) in Partida.marcas:
				folhas.append("%s\n\n%s\n\n%s" % [textos.assombros[id].titulo, textos.caderno[como], textos.assombros[id][como].manha])
	var fecho := Regras.fecho(Partida.marcas)
	if fecho != "":
		folhas.append("%s\n\n%s" % [textos.fechos.titulo, textos.fechos[fecho]])
	return folhas


# --- Peças -------------------------------------------------------------------

func aceso(cor: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = cor
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if cor.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material


func forma(malha: Mesh, material: Material, onde: Vector3, pai: Node3D) -> MeshInstance3D:
	var nova := MeshInstance3D.new()
	nova.mesh = malha
	nova.material_override = material
	nova.position = onde
	nova.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(nova)
	return nova


func cilindro(embaixo: float, em_cima: float, altura: float) -> CylinderMesh:
	var novo := CylinderMesh.new()
	novo.bottom_radius = embaixo
	novo.top_radius = em_cima
	novo.height = altura
	novo.radial_segments = 10
	novo.rings = 0
	return novo


func bola(raio: float) -> SphereMesh:
	var nova := SphereMesh.new()
	nova.radius = raio
	nova.height = raio * 2
	nova.radial_segments = 10
	nova.rings = 5
	return nova


# A mesma malha em muitos lugares, num desenho só.
func varias(malha: Mesh, material: Material, onde: Array[Transform3D], pai: Node3D) -> MultiMeshInstance3D:
	var todas := MultiMesh.new()
	todas.transform_format = MultiMesh.TRANSFORM_3D
	todas.mesh = malha
	todas.instance_count = onde.size()
	for i in onde.size():
		todas.set_instance_transform(i, onde[i])
	var no := MultiMeshInstance3D.new()
	no.multimesh = todas
	no.material_override = material
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(no)
	return no


func clarao(cor: Color, onde: Vector3, alcance: float, pai: Node3D) -> OmniLight3D:
	var luz := OmniLight3D.new()
	luz.light_color = cor
	luz.omni_range = alcance
	luz.position = onde
	pai.add_child(luz)
	return luz


# Toca de tempos em tempos. Devolve verdadeiro na hora de tocar.
func hora_de(id: String, segundos: float) -> bool:
	if relogios[id] < segundos and atual[id].has_meta("tocou"):
		return false
	atual[id].set_meta("tocou", true)
	relogios[id] = 0.0
	return true


# --- O sino ------------------------------------------------------------------

func montar_sino(no: Node3D) -> void:
	var gancho := Node3D.new()
	gancho.name = "Corda"
	gancho.position.y = 1.0 + CORDA
	no.add_child(gancho)
	var corda := Materiais.pano(Color("d8c49a"))
	forma(cilindro(0.035, 0.035, CORDA), corda, Vector3(0, -CORDA / 2, 0), gancho)
	forma(bola(0.09), corda, Vector3(0, -CORDA, 0), gancho)
	forma(cilindro(0.05, 0.05, 0.5), Materiais.madeira(Color("5a3f2a")), Vector3(0, 0, -0.2), gancho).rotation.x = PI / 2


func mexer_sino(no: Node3D, _delta: float) -> void:
	var periodo := Regras.vaivem(CORDA)
	no.get_node("Corda").rotation.z = 0.3 * sin(TAU * Time.get_ticks_msec() / 1000.0 / periodo)
	if hora_de("sino", 3.0 * periodo):  # o sino bate a cada três balanços
		Som.tocar("sino", no, 0.7, 4.0)


# --- A procissão -------------------------------------------------------------

func montar_procissao(no: Node3D) -> void:
	var mantos: Array[Transform3D] = []
	var ombros: Array[Transform3D] = []
	var cabecas: Array[Transform3D] = []
	var rostos: Array[Transform3D] = []
	var velas: Array[Transform3D] = []
	var chamas: Array[Transform3D] = []
	for i in FILA:
		var onde := Vector3(0.35 * (-1 if i % 2 else 1), 0, -1.5 * i)
		var altura := 0.9 + 0.05 * (i * 5 % 4)  # nem todas têm o mesmo tamanho
		mantos.append(Transform3D(Basis(), onde + Vector3(0, 0.7 * altura, 0)))
		ombros.append(Transform3D(Basis().scaled(Vector3(1.15, 0.75, 0.9)), onde + Vector3(0, 1.36 * altura, 0)))
		cabecas.append(Transform3D(Basis().scaled(Vector3(1, 1.2, 1.05)), onde + Vector3(0, 1.62 * altura, 0)))
		rostos.append(Transform3D(Basis().scaled(Vector3(0.95, 1.2, 1)), onde + Vector3(0, 1.6 * altura, -0.085)))
		velas.append(Transform3D(Basis(), onde + Vector3(0.24, 1.0, -0.32)))
		chamas.append(Transform3D(Basis().scaled(Vector3(1, 1.9, 1)), onde + Vector3(0.24, 1.2, -0.32)))
	# Lençol cinza, ombro caído e capuz redondo, por cima de tudo. No lugar do rosto, só escuro.
	var pano := Materiais.pano(Color("8d8a86"))
	varias(cilindro(0.34, 0.24, 1.35), pano, mantos, no)
	varias(bola(0.27), pano, ombros, no)
	varias(bola(0.19), pano, cabecas, no)
	varias(bola(0.14), aceso(Color("0b090c")), rostos, no)
	varias(cilindro(0.025, 0.025, 0.3), Materiais.cal(Color("f4ecd8")), velas, no)
	varias(bola(0.04), aceso(Color("ffd98a")), chamas, no)
	clarao(Color("ffc06a"), Vector3(0, 1.6, -1), 7.0, no)
	clarao(Color("ffc06a"), Vector3(0, 1.6, -8), 7.0, no)
	no.position.z = RUA[0]


# Na porta da capela as velas se apagam. Seis segundos depois, a fila recomeça lá embaixo.
# A última da fila é quem fala, então o ponto do nó fica nela.
func mexer_procissao(no: Node3D, delta: float) -> void:
	if not vila.conversando and vila.distancia(no) > 3.0:
		no.position.z -= 0.7 * delta
	no.position.y = 0.05 + 0.03 * sin(Time.get_ticks_msec() / 400.0)
	no.visible = no.position.z > RUA[1]
	if no.position.z < RUA[1] - 4.2:
		no.position.z = RUA[0]
	if hora_de("procissao", 7.5):
		Som.tocar("reza", no, 1.0, 3.0)


# --- O poço ------------------------------------------------------------------

func montar_poco(no: Node3D) -> void:
	forma(cilindro(0.62, 0.62, 0.02), aceso(Color(0.45, 0.95, 0.8, 0.55)), Vector3(0, 0.9, 0), no)
	clarao(Color("7fe8cc"), Vector3(0, 1.3, 0), 5.0, no).name = "Luz"


func mexer_poco(no: Node3D, _delta: float) -> void:
	no.get_node("Luz").light_energy = 0.9 + 0.5 * sin(Time.get_ticks_msec() / 700.0)
	if hora_de("poco", 6.0):
		Som.tocar("gota", no, 0.9, 4.0)


# --- O tropel ----------------------------------------------------------------

func montar_tropel(no: Node3D) -> void:
	var cavaleiro := Node3D.new()
	cavaleiro.name = "Cavaleiro"
	cavaleiro.position = Vector3(-3, 0, -40)
	no.add_child(cavaleiro)
	var poeira := CPUParticles3D.new()
	poeira.mesh = preload("res://vila/fogueira.gd").disco(0.9)
	poeira.amount = 28
	poeira.lifetime = 1.5
	poeira.local_coords = false  # a poeira fica onde o casco bateu
	poeira.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	poeira.emission_sphere_radius = 0.4
	poeira.direction = Vector3.UP
	poeira.spread = 60.0
	poeira.gravity = Vector3.ZERO
	poeira.initial_velocity_min = 0.3
	poeira.initial_velocity_max = 0.9
	var material := aceso(Color(0.75, 0.6, 0.48, 0.4))
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	poeira.material_override = material
	cavaleiro.add_child(poeira)


func mexer_tropel(no: Node3D, delta: float) -> void:
	var cavaleiro: Node3D = no.get_node("Cavaleiro")
	var rumo: float = no.get_meta("rumo", 1.0)
	cavaleiro.position.z += rumo * GALOPE * delta
	if absf(cavaleiro.position.z) > 40.0:
		cavaleiro.position.z = 40.0 * rumo
		no.set_meta("rumo", -rumo)  # esqueceu o recado, e volta
	if hora_de("tropel", 0.3):
		Som.tocar("casco", cavaleiro, 0.85, 6.0)


# --- A rede ------------------------------------------------------------------

func montar_rede(no: Node3D) -> void:
	for lado: float in [-1.0, 1.0]:
		var homem := Pessoa.instantiate()
		for campo: Array in [["cor_roupa", "4a453e"], ["cor_calca", "3a352f"], ["cor_chapeu", "2a2622"], ["cor_pele", "6a4a38"]]:
			homem.set(campo[0], Color(campo[1]))
		homem.position = Vector3(1.5 * lado, 0, 0)
		homem.rotation.y = PI / 2
		homem.posando = true
		no.add_child(homem)
		homem.get_node("%BracoE").rotation_degrees.x = -150
	var pau := forma(cilindro(0.045, 0.045, 3.6), Materiais.madeira(Color("5a3f2a")), Vector3(0, 1.62, 0.12), no)
	pau.rotation.z = PI / 2
	# A rede pende numa curva: cinco panos, os do meio mais baixos.
	var panos: Array[Transform3D] = []
	for i in 9:
		var x := -1.0 + 0.25 * i
		var inclina := atan(1.3 * x)
		panos.append(Transform3D(Basis(Vector3.BACK, inclina), Vector3(x, 0.8 + 0.65 * x * x, 0.12)))
	var pano := BoxMesh.new()
	pano.size = Vector3(0.34, 0.26, 0.42)
	varias(pano, Materiais.pano(Color("e8e2d4")), panos, no)


func mexer_rede(no: Node3D, _delta: float) -> void:
	if hora_de("rede", 8.0):
		Som.tocar("madeira", no, 0.6, 2.0)


# --- As pegadas --------------------------------------------------------------

func montar_pegadas(no: Node3D) -> void:
	var pes: Array[Transform3D] = []
	for i in PASSOS:
		var lado := -1.0 if i % 2 else 1.0
		pes.append(Transform3D(Basis().scaled(Vector3(0.75, 1, 1.5)), Vector3(0.16 * lado, 0.04, -3.0 + 0.42 * i)))
	var luzes := varias(cilindro(0.13, 0.13, 0.01), aceso(Color("6fd8ff")), pes, no)
	luzes.name = "Pes"
	luzes.multimesh.visible_instance_count = 0
	clarao(Color("6fd8ff"), Vector3(0, 0.5, 0), 4.0, no).name = "Luz"


func mexer_pegadas(no: Node3D, _delta: float) -> void:
	# Um passo a cada meio segundo. No fim elas esperam, e a onda apaga tudo.
	var quantas := int(relogios.pegadas / 0.5)
	no.get_node("Pes").multimesh.visible_instance_count = mini(quantas, PASSOS)
	no.get_node("Luz").position.z = -3.0 + 0.42 * mini(quantas, PASSOS)
	if relogios.pegadas > 0.5 * PASSOS + 5.0:
		relogios.pegadas = 0.0
