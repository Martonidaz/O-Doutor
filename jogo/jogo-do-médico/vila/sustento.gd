extends Node3D
# O que sustenta o corpo do doutor: o fogão e o pote de água em casa, a água do açude e o fio de fôlego na tela.
# As contas ficam em regras/habilidades.gd e regras/partida.gd.

const Materiais = preload("res://vila/materiais.gd")
const FOGAO := Vector3(3.5, 0, 0.5)
const POTE := Vector3(3.55, 0, 2.5)
const AGUA_DO_POTE := 80
const COM_SEDE := 35  # antes disso ninguém bebe água de açude

var vila: Node3D
var textos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/sustento.json"))
var fogao := Marker3D.new()
var pote := Marker3D.new()
var fio := Control.new()  # a barra do fôlego


func comecar(dona: Node3D) -> void:
	vila = dona
	mobiliar(vila.casa)
	fio.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	fio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fio.draw.connect(desenhar_fio)
	vila.get_node("Interface").add_child(fio)
	vila.get_node("Interface").move_child(fio, 0)  # atrás dos painéis e da cortina
	vila.jogador.cansou.connect(func() -> void:
		vila.noticias.text = textos.cansou_fraco if Partida.fraco() else textos.cansou)


func mobiliar(casa: Node3D) -> void:
	var mapa: Node3D = vila.get_node("Mapa")
	mapa.bloco(Vector3(0.9, 0.8, 1.3), FOGAO + Vector3(0, 0.4, 0), Materiais.cal(Color("a8603a")), true, casa)
	var brasa := StandardMaterial3D.new()
	brasa.albedo_color = Color("ff8a3c")
	brasa.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mapa.bloco(Vector3(0.03, 0.22, 0.45), FOGAO + Vector3(-0.46, 0.35, 0), brasa, false, casa)
	redondo(casa, 0.24, 0.17, 0.26, FOGAO + Vector3(0, 0.93, -0.2), Color("3c3a3c"))  # a panela do feijão
	redondo(casa, 0.22, 0.32, 0.7, POTE + Vector3(0, 0.35, 0), Color("a8603a"))
	redondo(casa, 0.25, 0.25, 0.05, POTE + Vector3(0, 0.73, 0), Color("6d4a2e"))  # a tampa de madeira
	for par: Array in [[fogao, FOGAO], [pote, POTE]]:
		casa.add_child(par[0])
		par[0].position = par[1] + Vector3(-0.8, 0, 0)


func redondo(casa: Node3D, em_cima: float, embaixo: float, altura: float, lugar: Vector3, cor: Color) -> void:
	var peca := MeshInstance3D.new()
	peca.mesh = CylinderMesh.new()
	peca.mesh.top_radius = em_cima
	peca.mesh.bottom_radius = embaixo
	peca.mesh.height = altura
	peca.material_override = Materiais.cal(cor)
	peca.position = lugar
	casa.add_child(peca)


func alvos() -> Array[Dictionary]:
	var lista: Array[Dictionary] = [
		{"no": fogao, "dica": textos.comer, "acao": comer, "alcance": 1.3},
		{"no": pote, "dica": textos.beber, "acao": beber, "alcance": 1.3}]
	# Quem está com sede bebe. Quem não está, só olha a paisagem.
	if Partida.sede >= COM_SEDE and vila.jogador.arredores.fundura(vila.jogador.global_position) > 0.0:
		lista.append({"no": vila.jogador, "dica": textos.beber_do_acude, "acao": beber_do_acude, "cede": 2.0})
	return lista


func comer() -> void:
	if not Partida.pode_comer_em_casa():
		vila.noticias.text = textos.sem_fome if Partida.fome == 0 else textos.sem_moeda
		return
	Partida.comer_em_casa()
	Som.tocar("moeda")
	await vila.agir(vila.gestos.beber.bind(fogao.global_position + Vector3(0.8, 0, 0)))
	vila.noticias.text = textos.comeu


func beber() -> void:
	if Partida.sede == 0:
		vila.noticias.text = textos.sem_sede
		return
	Partida.alimentar(0, AGUA_DO_POTE)
	Som.tocar("liquido")
	await vila.agir(vila.gestos.beber.bind(pote.global_position + Vector3(0.8, 0, 0)))
	vila.noticias.text = textos.bebeu


# Mata a sede do mesmo jeito, mas a água parada pode dar disenteria. O corpo só avisa de manhã.
func beber_do_acude() -> void:
	Partida.alimentar(0, AGUA_DO_POTE)
	Partida.arriscar("disenteria", Partida.Habilidades.AGUA_DO_ACUDE)
	Som.tocar("liquido", null, 0.8)
	vila.noticias.text = textos.bebeu_do_acude


func _process(_delta: float) -> void:
	if vila:
		fio.visible = Partida.folego < 1.0 and vila.jogador.ativo
		fio.queue_redraw()


func desenhar_fio() -> void:
	var todo := Rect2(-90, -66, 180, 8)
	fio.draw_rect(todo.grow(3), Color(0.1, 0.07, 0.05, 0.6))
	todo.size.x *= Partida.folego
	fio.draw_rect(todo, Color("e0593f") if vila.jogador.exausto else Color("ecc65a"))
