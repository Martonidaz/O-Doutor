extends Label
# Um texto de passagem: aparece quando muda, dá tempo de ler e some.
# O jogo continua escrevendo em "text", como antes. Quem decide o que se vê é o Label de dentro.

const LETRAS_POR_SEGUNDO := 13.0  # leitura calma, em voz baixa
const FOLEGO := 2.0  # segundos a mais, para o olho achar o texto
const SUMIR := 0.6  # segundos

@export var so_no_primeiro_dia := false
var lido := ""  # o que já entrou na fila
var fila: Array[String] = []
var falta := 0.0  # segundos de tela da frase atual
var frase := Label.new()


func _ready() -> void:
	# self_modulate esconde só as letras deste Label, e não o que está dentro dele.
	self_modulate.a = 0.0
	frase.set_anchors_preset(PRESET_FULL_RECT)
	frase.horizontal_alignment = horizontal_alignment
	frase.autowrap_mode = autowrap_mode
	for cor: String in ["font_color", "font_outline_color"]:
		frase.add_theme_color_override(cor, get_theme_color(cor))
	frase.add_theme_constant_override("outline_size", get_theme_constant("outline_size"))
	frase.add_theme_font_size_override("font_size", get_theme_font_size("font_size"))
	add_child(frase)


func _process(delta: float) -> void:
	if text != lido:
		receber(text)
	if Preferencias.valores.textos == "sempre":
		frase.text = text
		frase.modulate.a = 1.0
		frase.show()
		return
	# Durante uma conversa ou uma cena, o relógio para: ninguém perde um aviso por estar ocupado.
	frase.visible = not ocupado()
	if not frase.visible:
		return
	falta -= delta
	if falta <= 0:
		frase.text = "" if fila.is_empty() else fila.pop_front()
		falta = tempo_de_ler(frase.text) if frase.text != "" else 0.0
	frase.modulate.a = clampf(falta / SUMIR, 0.0, 1.0)


# Se o texto novo só acrescenta uma linha, as anteriores não são lidas de novo.
func receber(novo: String) -> void:
	var resto := novo
	if lido != "" and novo.begins_with(lido):
		resto = novo.trim_prefix(lido)
	else:
		fila.clear()
		falta = 0.0
	lido = novo
	if so_no_primeiro_dia and Partida.dia > 1:
		return
	for linha in resto.split("\n", false):
		fila.append(linha)


static func tempo_de_ler(texto: String) -> float:
	return FOLEGO + texto.length() / LETRAS_POR_SEGUNDO


func ocupado() -> bool:
	var vila := owner
	return vila.conversando or not vila.get_node("%Varal").aparece()
