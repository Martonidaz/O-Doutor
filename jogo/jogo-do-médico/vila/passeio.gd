extends Node3D
# O passeio pela casa e pelo consultório: seis planos, com o narrador contando o que se faz em cada lugar.
# Toca sozinho uma vez por partida, e pode ser visto de novo no menu, em "Como avançar".

const Cidades = preload("res://regras/cidades.gd")
const MARCA := "viu_o_passeio"
const RESPIRO := 0.6  # segundos entre uma fala e a próxima
const LETRAS_POR_SEGUNDO := 15.0  # para as falas sem gravação
const ESCONDE: Array[String] = ["Objetivo", "Noticias", "Dica", "Controles", "Minimapa"]
# Cada plano: a câmera sai de "de", desliza até "ate" e olha para "alvo".
# "casa" conta os metros a partir do meio da sala do Bento; os outros, do meio da vila.
const PLANOS: Array[Dictionary] = [
	{"de": Vector3(-3.0, 2.6, -3.6), "ate": Vector3(-1.6, 2.2, -5.0), "alvo": Vector3(6.4, 1.6, -8.0)},
	{"de": Vector3(2.9, 1.7, -6.6), "ate": Vector3(3.5, 1.6, -7.2), "alvo": Vector3(6.3, 1.25, -9.0)},
	{"placa": true, "de": Vector3(-1.4, 2.6, -13.0), "ate": Vector3(-0.2, 2.2, -14.4), "alvo": Vector3(5.6, 1.6, -16.6)},
	{"casa": true, "de": Vector3(2.3, 1.9, 0.9), "ate": Vector3(1.5, 1.7, -0.5), "alvo": Vector3(-0.1, 1.2, -3.4)},
	{"casa": true, "de": Vector3(-1.9, 2.0, 1.2), "ate": Vector3(-0.8, 1.8, 0.2), "alvo": Vector3(3.0, 0.5, -2.6)},
	{"letra": true, "de": Vector3(1.6, 1.9, -5.6), "ate": Vector3(2.8, 2.0, -7.0), "alvo": Vector3(6.1, 1.9, -8.8)},
]

var vila: Node3D
var textos: Dictionary
var falas: Array
var tocando := false
var tela := Label.new()  # a dica de como avançar
var tempo := 0.0
var dura := 0.0  # segundos do plano de agora. Zero é nenhum
var plano: Dictionary
var pulou := false

signal passou


func comecar(dona: Node3D) -> void:
	vila = dona
	textos = JSON.parse_string(FileAccess.get_file_as_string("res://textos/guia.json"))
	falas = textos.passeio
	tela.text = textos.adiantar
	tela.theme_type_variation = vila.objetivo.theme_type_variation
	tela.add_theme_font_size_override("font_size", 16)
	tela.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	tela.add_theme_constant_override("outline_size", 6)
	tela.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tela.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 24)
	tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tela.hide()
	vila.get_node("Interface").add_child(tela)


func do_mundo(ponto: Vector3) -> Vector3:
	if plano.has("casa"):
		return vila.casa.to_global(ponto)
	return ponto + Cidades.LISTA[Partida.cidade].centro


func enquadrar() -> void:
	var t := smoothstep(0.0, 1.0, clampf(tempo / dura, 0.0, 1.0))
	var olho := do_mundo(plano.de.lerp(plano.ate, t))
	vila.gestos.camera.h_offset = 0.0
	vila.gestos.camera.global_transform = Transform3D(Basis.IDENTITY, olho).looking_at(do_mundo(plano.alvo))


func _process(delta: float) -> void:
	if dura <= 0.0:
		return
	tempo += delta
	enquadrar()
	if tempo >= dura:
		acabar_o_plano()


func acabar_o_plano() -> void:
	dura = 0.0
	passou.emit()


# E, Enter, clique ou toque passam para o próximo plano. Esc e M pulam o passeio inteiro.
func _input(evento: InputEvent) -> void:
	if not tocando:
		return
	var sai: bool = evento.is_action_pressed("ui_cancel") or evento.is_action_pressed("menu")
	var clicou: bool = evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT
	if not (sai or clicou or evento.is_action_pressed("falar") or evento.is_action_pressed("ui_accept")):
		return
	get_viewport().set_input_as_handled()
	pulou = pulou or sai
	if dura > 0.0:
		acabar_o_plano()


func tocar() -> void:
	if tocando or vila.conversando:
		return
	tocando = true
	pulou = false
	if not MARCA in Partida.marcas:
		Partida.marcas.append(MARCA)
	vila.abrir_painel()
	var escondidos: Array = ESCONDE.map(func(nome: String) -> Control: return vila.get_node("Interface/" + nome)).filter(
		func(no: Control) -> bool: return no.visible)
	await vila.escurecer(1.0)
	for no: Control in escondidos:
		no.hide()
	tela.show()
	vila.gestos.camera.make_current()
	for i in PLANOS.size():
		if pulou:
			break
		plano = PLANOS[i]
		tempo = 0.0
		dura = 1.0
		enquadrar()
		vila.legenda.text = falas[i]
		dura = maxf(Som.falar("Narrador", falas[i]), falas[i].length() / LETRAS_POR_SEGUNDO) + RESPIRO
		if vila.cortina.modulate.a > 0.0:
			vila.escurecer(0.0)
		await passou
	Som.calar()
	vila.legenda.text = ""
	await vila.escurecer(1.0)
	tela.hide()
	for no: Control in escondidos:
		no.show()
	tocando = false
	vila.fechar_painel()
	await vila.escurecer(0.0)


# Dentro de casa, a sala precisa aparecer mesmo com o doutor na rua. A letra do doente só aparece no último plano.
func mostra_a_casa() -> bool:
	return tocando and plano.has("casa")


func mostra_a_placa() -> bool:
	return tocando and plano.has("placa")


func mostra_a_letra() -> bool:
	return tocando and plano.has("letra")
