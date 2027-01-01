extends PanelContainer
# Antes de a história começar: homem ou mulher, e o nome de cada um. Os dois irmãos aparecem de corpo inteiro.

signal escolheu(quem: int, nomes: Array)
signal fechou

const Dupla = preload("res://regras/dupla.gd")
const Pessoa = preload("res://vila/pessoa.tscn")
const Figurino = preload("res://vila/figurino.gd")
const TINTA := Color("1d1512")
const LARGURA := 600.0
const NA_FRENTE := 0.9  # metros: quem foi escolhido dá um passo

var textos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/dupla.json")).tela
var quem: int = Dupla.ELE
var botoes: Array[Button] = []
var campos: Array[LineEdit] = []
var bonecos: Array[Node3D] = []
var comecar := Button.new()
var palco: SubViewport


func _ready() -> void:
	theme = preload("res://menu/tema_cordel.tres")
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 10)
	coluna.custom_minimum_size.x = LARGURA
	add_child(coluna)
	escrever(coluna, textos.titulo, 28).add_theme_font_override("font", preload("res://varal/alfa_slab_one.woff2"))
	escrever(coluna, textos.texto, 18)
	coluna.add_child(montar_o_palco())
	var lados := HBoxContainer.new()
	lados.add_theme_constant_override("separation", 14)
	coluna.add_child(lados)
	var grupo := ButtonGroup.new()
	for i in 2:
		var lado := VBoxContainer.new()
		lado.size_flags_horizontal = SIZE_EXPAND_FILL
		lados.add_child(lado)
		var botao := Button.new()
		botao.text = [textos.ele, textos.ela][i]
		botao.toggle_mode = true
		botao.button_group = grupo
		botao.pressed.connect(escolher.bind(i))
		lado.add_child(botao)
		botoes.append(botao)
		escrever(lado, [textos.nome_dele, textos.nome_dela][i], 16)
		campos.append(campo(lado, i))
	comecar.pressed.connect(func() -> void: escolheu.emit(quem, nomes()))
	coluna.add_child(comecar)
	var voltar := Button.new()
	voltar.text = textos.voltar
	voltar.pressed.connect(fechar)
	coluna.add_child(voltar)


func abrir() -> void:
	show()
	palco.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for i in 2:
		campos[i].text = Dupla.NOMES[i]
	escolher(quem)
	botoes[quem].grab_focus()


func fechar() -> void:
	hide()
	palco.render_target_update_mode = SubViewport.UPDATE_DISABLED  # escondido, não gasta a placa
	fechou.emit()


func escolher(qual: int) -> void:
	quem = qual
	botoes[qual].button_pressed = true
	for i in 2:
		create_tween().set_trans(Tween.TRANS_SINE).tween_property(bonecos[i], "position:z", NA_FRENTE if i == qual else 0.0, 0.3)
		vestir(i)
	atualizar()


# Quem começa já está com o paletó e a mala do doutor.
func vestir(qual: int) -> void:
	var roupa: Dictionary = Dupla.corpo_novo(qual, qual == quem).aparencia
	Figurino.arrumar(bonecos[qual], roupa.merged({"ela": qual == Dupla.ELA}))
	bonecos[qual].tem_maleta = qual == quem


func nomes() -> Array:
	return [0, 1].map(func(i: int) -> String: return Dupla.limpar_nome(campos[i].text, i))


func atualizar() -> void:
	comecar.text = textos.comecar.format({"nome": Dupla.proteger(nomes()[quem], Partida.meu_nome())})


# --- As peças da folha -------------------------------------------------------

func montar_o_palco() -> SubViewportContainer:
	var janela := SubViewportContainer.new()
	janela.stretch = true
	janela.custom_minimum_size.y = 230
	janela.mouse_filter = MOUSE_FILTER_IGNORE
	palco = SubViewport.new()
	palco.own_world_3d = true
	palco.transparent_bg = true
	palco.render_target_update_mode = SubViewport.UPDATE_DISABLED
	janela.add_child(palco)
	var mundo := WorldEnvironment.new()
	mundo.environment = Environment.new()
	mundo.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	mundo.environment.ambient_light_color = Color("fff0d8")
	mundo.environment.ambient_light_energy = 0.55
	palco.add_child(mundo)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-35, 25, 0)
	sol.light_energy = 0.9
	palco.add_child(sol)
	var camera := Camera3D.new()
	camera.fov = 27.0
	camera.position = Vector3(0, 1.15, 5.4)
	camera.rotation_degrees.x = -2.5
	palco.add_child(camera)
	for i in 2:
		var novo: Node3D = Pessoa.instantiate()
		novo.cor_chapeu = Color("1d1a1a")
		novo.cor_pele = Color("c08d66")
		novo.position.x = [-0.95, 0.95][i]
		palco.add_child(novo)
		bonecos.append(novo)
	return janela


func escrever(pai: Node, texto: String, corpo: int) -> Label:
	var novo := Label.new()
	novo.text = texto
	novo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	novo.add_theme_font_size_override("font_size", corpo)
	pai.add_child(novo)
	return novo


# Papel claro com letra escura, como em "Jogar junto".
func campo(pai: Node, qual: int) -> LineEdit:
	var novo := LineEdit.new()
	novo.max_length = Dupla.LETRAS_DO_NOME
	novo.placeholder_text = Dupla.NOMES[qual]
	novo.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED  # nome de gente não se traduz
	novo.custom_minimum_size.y = 44
	var papel := StyleBoxFlat.new()
	papel.bg_color = Color("fbf4e0")
	papel.border_color = TINTA
	papel.set_border_width_all(2)
	papel.set_content_margin_all(8)
	novo.add_theme_stylebox_override("normal", papel)
	var marcado: StyleBoxFlat = papel.duplicate()
	marcado.border_color = Color("9c2a20")
	marcado.draw_center = false
	novo.add_theme_stylebox_override("focus", marcado)
	for cor: String in ["font_color", "caret_color"]:
		novo.add_theme_color_override(cor, TINTA)
	novo.add_theme_color_override("font_placeholder_color", Color(TINTA, 0.55))
	novo.text_changed.connect(func(_texto: String) -> void: atualizar())
	pai.add_child(novo)
	return novo
