extends Control
# A mesa dos jogos: madeira ao fundo, o tabuleiro à esquerda e, à direita, um papel com quem joga,
# o que está acontecendo e os botões. O xadrez, a bisca, o dominó e a pescaria nascem daqui.

signal terminou(resultado: int)  # 1 ganhou, -1 perdeu, 0 empatou

# Peças de xadrez e naipes. São 16 quadrados de 64 pontos, em quatro linhas de quatro.
const FOLHA = preload("res://telas/pecas.svg")
const TEMA = preload("res://menu/tema_cordel.tres")
const TINTA := Color("1d1512")
const PAPEL := Color("f4ead0")
const VERMELHO := Color("a3271b")
const TABUA := Color("5a3a24")
const LARGURA_DO_PAPEL := 330.0

var textos: Dictionary  # as frases deste jogo, de textos/jogos.json
var rival := ""  # o nome de quem joga contra
var descuido := 0.0  # a chance de o rival jogar sem pensar
var dado := RandomNumberGenerator.new()
var acabou := false
var resultado := -1
var area := Control.new()  # onde cada jogo desenha a mesa
var recado := Label.new()
var placar := Label.new()
var botoes := VBoxContainer.new()
var sair := Button.new()


func _ready() -> void:
	dado.randomize()
	theme = TEMA
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	var fundo := ColorRect.new()
	fundo.color = Color("2a1a11")
	fundo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	fundo.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(fundo)
	var margem := MarginContainer.new()
	margem.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for lado: String in ["left", "top", "right", "bottom"]:
		margem.add_theme_constant_override("margin_" + lado, 20)
	add_child(margem)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 20)
	margem.add_child(linha)
	area.size_flags_horizontal = SIZE_EXPAND_FILL
	linha.add_child(area)
	var papel := PanelContainer.new()
	papel.custom_minimum_size.x = LARGURA_DO_PAPEL
	linha.add_child(papel)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 12)
	papel.add_child(coluna)
	var titulo := rotulo(textos.titulo, 28)
	titulo.add_theme_font_override("font", TEMA.get_font("font", "Button"))
	coluna.add_child(titulo)
	placar.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(placar)
	recado.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	recado.size_flags_vertical = SIZE_EXPAND_FILL
	coluna.add_child(recado)
	botoes.add_theme_constant_override("separation", 8)
	coluna.add_child(botoes)
	sair.text = textos.desistir
	sair.pressed.connect(fechar)
	coluna.add_child(sair)
	# O tabuleiro só sabe o tamanho que tem depois do primeiro arranjo da tela.
	await get_tree().process_frame
	comecar()


# Cada jogo escreve o seu.
func comecar() -> void:
	pass


static func rotulo(texto: String, tamanho := 20) -> Label:
	var novo := Label.new()
	novo.text = texto
	novo.add_theme_font_size_override("font_size", tamanho)
	novo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return novo


func botao(texto: String, acao: Callable) -> Button:
	var novo := Button.new()
	novo.text = texto
	novo.pressed.connect(acao)
	botoes.add_child(novo)
	return novo


# Um botão liso, que o jogo desenha por cima: uma casa, uma carta ou uma pedra.
func casa(tamanho: Vector2, desenhar: Callable, acao: Callable) -> Button:
	var nova := Button.new()
	nova.custom_minimum_size = tamanho
	nova.size = tamanho
	for estado: String in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		nova.add_theme_stylebox_override(estado, StyleBoxEmpty.new())
	nova.draw.connect(desenhar)
	for sinal: Signal in [nova.mouse_entered, nova.mouse_exited]:
		sinal.connect(nova.queue_redraw)
	nova.pressed.connect(acao)
	return nova


func esperar(segundos: float) -> void:
	await get_tree().create_timer(segundos).timeout


# Desenha um dos 16 quadrados da folha.
static func figura(onde: CanvasItem, qual: int, lugar: Rect2, cor := Color.WHITE) -> void:
	var lado := FOLHA.get_width() / 4.0
	onde.draw_texture_rect_region(FOLHA, lugar, Rect2(qual % 4 * lado, qual / 4 * lado, lado, lado), cor)


# O jogo acabou: diz o resultado e troca "Desistir" por "Levantar da mesa".
func encerrar(como: int, frase: String) -> void:
	acabou = true
	resultado = como
	recado.text = frase
	sair.text = textos.levantar
	for no: Node in botoes.get_children():
		no.queue_free()
	Som.tocar("moeda" if como > 0 else "madeira")
	sair.grab_focus()


# Quem levanta antes do fim perde.
func fechar() -> void:
	sair.disabled = true
	terminou.emit(resultado if acabou else -1)
