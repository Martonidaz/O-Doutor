extends PanelContainer
# A árvore das habilidades: uma coluna para cada tronco, um botão para cada ramo e, embaixo, o que o ramo faz.

signal fechou

const Habilidades = preload("res://regras/habilidades.gd")
const Doencas = preload("res://regras/doencas.gd")
const Varal = preload("res://varal/varal.gd")
const LETRA_GROSSA = preload("res://varal/alfa_slab_one.woff2")
const LARGURA := 980.0
const FIO := 124.0  # a largura do fio de prática, em cada botão

var textos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/habilidades.json"))
var asseio: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/asseio.json"))
var botoes := {}  # um para cada ramo
var barras := {}
var escolhido := "oratoria"
var corpo := Label.new()
var detalhe := Label.new()
var voltar := Button.new()


func _ready() -> void:
	theme = preload("res://menu/tema_cordel.tres")
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 12)
	coluna.custom_minimum_size.x = LARGURA
	add_child(coluna)
	coluna.add_child(titulo(textos.titulo, 28))
	coluna.add_child(corpo)
	var lados := HBoxContainer.new()
	lados.add_theme_constant_override("separation", 20)
	coluna.add_child(lados)
	for tronco: String in Habilidades.ARVORE:
		var galho := VBoxContainer.new()
		galho.add_theme_constant_override("separation", 8)
		galho.size_flags_horizontal = SIZE_EXPAND_FILL
		lados.add_child(galho)
		galho.add_child(titulo(textos.troncos[tronco], 22))
		for ramo: String in Habilidades.ARVORE[tronco]:
			galho.add_child(folha(ramo))
	detalhe.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detalhe.custom_minimum_size = Vector2(LARGURA, 150)  # sempre a mesma altura: o painel não pula a cada ramo
	detalhe.add_theme_font_size_override("font_size", 18)
	coluna.add_child(detalhe)
	voltar.text = textos.voltar
	voltar.pressed.connect(fechar)
	coluna.add_child(voltar)


func titulo(texto: String, corpo_da_letra: int) -> Label:
	var novo := Label.new()
	novo.text = texto
	novo.add_theme_font_override("font", LETRA_GROSSA)
	novo.add_theme_font_size_override("font_size", corpo_da_letra)
	return novo


# O botão de um ramo: a gravura, o nome, o nível e um fio que enche com a prática.
func folha(ramo: String) -> Button:
	var novo := Button.new()
	novo.name = ramo
	novo.alignment = HORIZONTAL_ALIGNMENT_LEFT
	novo.toggle_mode = true
	novo.custom_minimum_size.y = 62
	novo.add_theme_font_size_override("font_size", 17)
	novo.pressed.connect(mostrar.bind(ramo))
	novo.focus_entered.connect(mostrar.bind(ramo))
	# A gravura vai num papel claro, para aparecer também no botão escuro de quem está escolhido.
	var gravura := Control.new()
	gravura.mouse_filter = MOUSE_FILTER_IGNORE
	gravura.draw.connect(func() -> void: Varal.selo(gravura, ramo, Vector2(12, 11), 40))
	novo.add_child(gravura)
	novo.add_child(fio(Color(Varal.TINTA, 0.25)))
	barras[ramo] = fio(Color("8f1d14"))
	novo.add_child(barras[ramo])
	botoes[ramo] = novo
	return novo


func fio(cor: Color) -> ColorRect:
	var novo := ColorRect.new()
	novo.color = cor
	novo.mouse_filter = MOUSE_FILTER_IGNORE
	novo.position = Vector2(160, 40)
	novo.size = Vector2(FIO, 6)
	return novo


func abrir() -> void:
	show()
	for ramo: String in botoes:
		botoes[ramo].text = "         %s\n         %s" % [textos.ramos[ramo].nome, textos.nivel.format({"nivel": Partida.nivel(ramo)})]
		barras[ramo].size.x = FIO * Varal.caminho_andado(Partida.pontos[ramo])
	corpo.text = como_esta()
	botoes[escolhido].grab_focus()
	mostrar(escolhido)


func mostrar(ramo: String) -> void:
	escolhido = ramo
	for outro: String in botoes:
		botoes[outro].set_pressed_no_signal(outro == ramo)
	detalhe.text = descrever(ramo)


# O que o ramo faz, o que o nível de hoje dá, o que vem no próximo e como chegar lá.
func descrever(ramo: String) -> String:
	var texto: Dictionary = textos.ramos[ramo]
	var nivel: int = Partida.nivel(ramo)
	var linhas: Array[String] = [texto.nome + ". " + texto.faz, textos.agora + texto.niveis[nivel - 1]]
	if nivel < 5:
		linhas.append(textos.depois.format({"proximo": nivel + 1}) + texto.niveis[nivel])
		linhas.append(textos.pontos.format({"tem": Partida.pontos[ramo], "falta": Partida.total_para(nivel + 1), "proximo": nivel + 1}) + ".")
	else:
		linhas.append(textos.no_topo)
	linhas.append(textos.treina + texto.treina)
	return "\n".join(linhas)


# Uma linha sobre o corpo: fome, sede e doença. O menu também usa.
func como_esta() -> String:
	var frases: Dictionary = textos.corpo
	var noites := "1 noite" if Partida.cama == 1 else "%d noites" % Partida.cama
	var texto: String = (frases.bem if Partida.doente == "" else frases.mal).format({
		"fome": frases.fome[grau(Partida.fome)], "sede": frases.sede[grau(Partida.sede)], "noites": noites,
		"doenca": Doencas.DOENCAS[Partida.doente].nome.trim_prefix("um ") if Partida.doente != "" else ""})
	var nomes: Dictionary = asseio.estados
	var outros := Partida.estados().filter(func(estado: String) -> bool: return estado in nomes).map(func(estado: String) -> String: return nomes[estado])
	return "Você está %s." % texto + ("\nTambém está %s." % ", ".join(outros) if outros else "")


static func grau(quanto: int) -> int:
	return 2 if quanto >= Habilidades.APERTA else 1 if quanto >= 35 else 0


func fechar() -> void:
	hide()
	fechou.emit()
