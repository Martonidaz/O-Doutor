extends PanelContainer
# Uma escolha com o jogo andando: a rua não para, o médico anda, corre e bate enquanto decide.
# As teclas de 1 a 9 escolhem, o dedo toca no botão, o direcional do controle marca e o A confirma, e quem demora deixa o outro decidir.

const LARGURA := 900.0
const LETRA := 16
const COMO_ESCOLHER := "     (direcional: marcar     A: confirmar)"
const PASSOS := {JOY_BUTTON_DPAD_LEFT: Vector2i(-1, 0), JOY_BUTTON_DPAD_RIGHT: Vector2i(1, 0), JOY_BUTTON_DPAD_UP: Vector2i(0, -1), JOY_BUTTON_DPAD_DOWN: Vector2i(0, 1)}
const EMBAIXO := 26.0  # pontos até a borda da tela
const EM_CIMA_DO_FOLEGO := 92.0  # numa briga, a barra de fôlego continua à vista
const DIRECIONAL := 262.0  # no celular, a caixa fica entre o direcional, à esquerda...
const BOTOES := 418.0  # ...e os botões de briga, à direita. Só em tela larga cabe tudo

var vila: Node3D
var opcoes: Array[Dictionary] = []
var marcada := -1  # a opção marcada pelo controle; -1 é nenhuma, para o A de outra coisa não responder sem querer
var falta := INF  # segundos para decidir
var toda := 1.0
var ao_cansar: Callable
var vigia: Callable  # quando isto deixa de ser verdade, a escolha some e vale o que está em ao_cansar
var titulo := Label.new()
var fala := Label.new()
var botoes := GridContainer.new()
var tempo := ProgressBar.new()


func _ready() -> void:
	var fundo := StyleBoxFlat.new()
	fundo.bg_color = Color(0.1, 0.07, 0.05, 0.8)
	fundo.set_corner_radius_all(6)
	fundo.set_content_margin_all(10)
	add_theme_stylebox_override("panel", fundo)
	custom_minimum_size.x = LARGURA
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 5)
	add_child(coluna)
	titulo.add_theme_color_override("font_color", Color("ffd257"))
	titulo.add_theme_font_size_override("font_size", LETRA + 1)
	fala.add_theme_font_size_override("font_size", LETRA)
	fala.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fala.custom_minimum_size.x = LARGURA - 20
	botoes.add_theme_constant_override("h_separation", 6)
	botoes.add_theme_constant_override("v_separation", 5)
	tempo.custom_minimum_size.y = 6
	tempo.show_percentage = false
	tempo.max_value = 1.0
	tempo.step = 0.0
	for peca: Control in [titulo, fala, botoes, tempo]:
		peca.mouse_filter = MOUSE_FILTER_IGNORE
		coluna.add_child(peca)
	hide()


# As opções são como as do painel: "texto", "acao" e "ativa".
func mostrar(nome: String, texto: String, novas: Array[Dictionary], segundos := INF, cansou := Callable(), enquanto := Callable()) -> void:
	opcoes = novas
	marcada = -1
	titulo.text = nome + (Controle.no_aparelho(tr(COMO_ESCOLHER)) if Controle.ligado else "")
	fala.text = texto
	fala.visible = texto != ""
	ao_cansar = cansou
	vigia = enquanto
	falta = INF if Preferencias.valores.conversas == "calma" else segundos
	toda = segundos
	tempo.visible = falta != INF
	botoes.columns = 1 if novas.size() == 1 else 2
	for antigo in botoes.get_children():
		botoes.remove_child(antigo)
		antigo.queue_free()
	for i in novas.size():
		var botao := Button.new()
		botao.text = novas[i].texto if no_toque() or Controle.ligado else "%d   %s" % [i + 1, novas[i].texto]  # sem teclado, sem número
		botao.disabled = not novas[i].get("ativa", true)
		botao.focus_mode = FOCUS_NONE  # Enter e espaço são do jogo, não do botão
		botao.alignment = HORIZONTAL_ALIGNMENT_LEFT
		botao.add_theme_font_size_override("font_size", LETRA)
		botao.size_flags_horizontal = SIZE_EXPAND_FILL
		botao.clip_text = true
		botao.pressed.connect(escolher.bind(i))
		botoes.add_child(botao)
	if vila.legenda.text != "":  # a frase anterior dá lugar à pergunta
		vila.frase_atual += 1
		vila.legenda.text = ""
	reset_size()
	show()
	vila.controles.hide()
	centrar()


# O tamanho muda com o texto, e a caixa cresce para cima.
func centrar() -> void:
	var tela := get_viewport_rect().size
	var folga := EM_CIMA_DO_FOLEGO if vila.perigo.briga.adversario() else EMBAIXO
	position = Vector2((tela.x - size.x) / 2, tela.y - folga - size.y)
	var entre_os_dedos := tela.x - BOTOES - size.x
	if no_toque() and entre_os_dedos >= DIRECIONAL:
		position.x = minf(position.x, entre_os_dedos)


func no_toque() -> bool:
	return Toque.get_node("Controles").ligado


func fechar() -> void:
	opcoes = []
	falta = INF
	ao_cansar = Callable()
	vigia = Callable()
	hide()
	vila.controles.show()


func escolher(i: int) -> void:
	if i < 0 or i >= opcoes.size() or not opcoes[i].get("ativa", true):
		return
	if vigia.is_valid() and not vigia.call():
		desistir()  # quem ouviria a resposta já não está aqui
		return
	var acao: Callable = opcoes[i].acao
	fechar()
	acao.call()


# Fecha e faz o que aconteceria se ninguém respondesse.
func desistir() -> void:
	var acao := ao_cansar
	fechar()
	if acao.is_valid():
		acao.call()


func _process(delta: float) -> void:
	if opcoes.is_empty():
		return
	if vila.perigo.encerrado:
		fechar()
		return
	# Uma cena ou um painel tapou a rua: a escolha espera, sem gastar tempo.
	visible = not vila.conversando
	if not visible:
		return
	centrar()
	if vigia.is_valid() and not vigia.call():
		desistir()
		return
	falta -= delta
	tempo.value = falta / toda
	if falta <= 0:
		desistir()


func _input(evento: InputEvent) -> void:
	if not visible or get_tree().paused:
		return
	if evento is InputEventKey and evento.pressed and not evento.echo:
		var numero: int = evento.physical_keycode - KEY_1
		if numero >= 0 and numero < opcoes.size():
			get_viewport().set_input_as_handled()
			escolher(numero)
	elif evento is InputEventJoypadButton and evento.pressed:
		if evento.button_index in PASSOS:
			get_viewport().set_input_as_handled()  # senão o direcional também poria o médico para dormir
			marcar(PASSOS[evento.button_index])
		elif evento.button_index == JOY_BUTTON_A and marcada >= 0:
			get_viewport().set_input_as_handled()
			escolher(marcada)


# Anda pelas opções na direção apertada, pulando as que não se pode escolher.
func marcar(passo: Vector2i) -> void:
	var nova := marcada + passo.x + passo.y * botoes.columns if marcada >= 0 else 0
	var pulo := passo.x + passo.y * botoes.columns if marcada >= 0 else 1
	while nova >= 0 and nova < opcoes.size() and not opcoes[nova].get("ativa", true):
		nova += pulo
	if nova < 0 or nova >= opcoes.size():
		return
	if marcada >= 0:
		botoes.get_child(marcada).remove_theme_stylebox_override("normal")
	marcada = nova
	var botao: Button = botoes.get_child(marcada)
	var realce: StyleBoxFlat = StyleBoxFlat.new()
	realce.bg_color = Color("8a4b20")
	realce.border_color = Color("ffd257")
	realce.set_border_width_all(2)
	realce.set_corner_radius_all(4)
	realce.set_content_margin_all(5)
	botao.add_theme_stylebox_override("normal", realce)


# O dedo na tela: na rua, quem ouve o dedo primeiro é toque/toque.gd, e ele pergunta aqui.
func tocar(lugar: Vector2) -> bool:
	if not visible:
		return false
	for i in botoes.get_child_count():
		if botoes.get_child(i).get_global_rect().has_point(lugar):
			escolher(i)
			return true
	return false
