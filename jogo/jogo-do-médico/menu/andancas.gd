extends PanelContainer
# O caderno de andanças: os lugares descobertos, as folhas do cordel para reler, os bichos desenhados e os jogos de rua.
# Quem guarda é a Partida, em "andancas" e "jogos". As contas estão em regras/andancas.gd.

signal fechou

const Regras = preload("res://regras/andancas.gd")
const Passatempos = preload("res://regras/passatempos.gd")
const Mesas = preload("res://regras/mesas.gd")
const Cidades = preload("res://regras/cidades.gd")
const LETRA_GROSSA = preload("res://varal/alfa_slab_one.woff2")
const TAMANHO := Vector2(780, 400)

var textos: Dictionary
var jogos: Dictionary
var abas := HBoxContainer.new()
var rolagem := ScrollContainer.new()
var folha := VBoxContainer.new()
var voltar := Button.new()


func _ready() -> void:
	theme = preload("res://menu/tema_cordel.tres")
	textos = JSON.parse_string(FileAccess.get_file_as_string("res://textos/andancas.json"))
	jogos = JSON.parse_string(FileAccess.get_file_as_string("res://textos/passatempos.json"))
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 12)
	add_child(coluna)
	var titulo := escrever(coluna, textos.caderno.titulo, 28)
	titulo.add_theme_font_override("font", LETRA_GROSSA)
	coluna.add_child(abas)
	for i: int in textos.caderno.abas.size():
		var aba := Button.new()
		aba.text = textos.caderno.abas[i]
		aba.toggle_mode = true
		aba.size_flags_horizontal = SIZE_EXPAND_FILL
		aba.pressed.connect(mostrar.bind(i))
		abas.add_child(aba)
	rolagem.custom_minimum_size = TAMANHO
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rolagem.follow_focus = true
	rolagem.focus_mode = FOCUS_ALL  # no controle, a página rola quando está escolhida
	coluna.add_child(rolagem)
	folha.size_flags_horizontal = SIZE_EXPAND_FILL
	folha.add_theme_constant_override("separation", 10)
	rolagem.add_child(folha)
	voltar.text = textos.caderno.voltar
	voltar.pressed.connect(fechar)
	coluna.add_child(voltar)


func abrir() -> void:
	show()
	mostrar(0)
	abas.get_child(0).grab_focus()


func fechar() -> void:
	hide()
	fechou.emit()


func escrever(onde: Control, texto: String, tamanho := 18) -> Label:
	var novo := Label.new()
	novo.text = texto
	novo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	novo.add_theme_font_size_override("font_size", tamanho)
	onde.add_child(novo)
	return novo


func mostrar(qual: int) -> void:
	for i in abas.get_child_count():
		abas.get_child(i).button_pressed = i == qual
	for no in folha.get_children():
		folha.remove_child(no)
		no.queue_free()
	rolagem.scroll_vertical = 0
	[lugares, folhas, bichos, passatempos][qual].call()


func lugares() -> void:
	var t: Dictionary = textos.caderno
	if Regras.COLECOES.all(func(colecao: String) -> bool: return Regras.quantos(Partida, colecao) == 0):
		escrever(folha, t.vazio)
	for id: String in Regras.LUGARES:
		if not id in Partida.andancas.lugares:
			escrever(folha, t.lugar_escuro.format({"cidade": Cidades.LISTA[Regras.LUGARES[id].cidade].nome}))
			continue
		var daqui := Regras.achados_de(id)
		var vistos := daqui.filter(func(achado: String) -> bool: return achado in Partida.andancas.achados)
		escrever(folha, t.lugar.format({"nome": maiuscula(textos.lugares[id].nome), "vistos": vistos.size(), "total": daqui.size()}), 21)
		for achado: String in vistos:
			escrever(folha, textos.achados[achado].titulo + ". " + textos.achados[achado].texto, 16)


static func maiuscula(texto: String) -> String:
	return texto.left(1).to_upper() + texto.substr(1)


func folhas() -> void:
	for i in Regras.FOLHAS.size():
		escrever(folha, textos.folhas[i] if i in Partida.andancas.folhas else textos.caderno.folha_perdida.format({"n": i + 1}))


func bichos() -> void:
	if not "caderno_de_campo" in Partida.itens and Partida.andancas.desenhos.is_empty():
		escrever(folha, textos.caderno.sem_lapis)
		return
	for tipo: String in Partida.andancas.desenhos:
		escrever(folha, textos.bichos[tipo].nome, 21)
		escrever(folha, textos.bichos[tipo].texto, 16)
	var faltam: int = Regras.BICHOS.size() - Partida.andancas.desenhos.size()
	if faltam > 0:
		escrever(folha, textos.caderno.bicho_perdido.format({"n": faltam}))


func passatempos() -> void:
	for id: String in Passatempos.LISTA:
		var ficha: Dictionary = Passatempos.LISTA[id]
		var conta := Mesas.historico(id, Partida)
		var frase: String = textos.caderno.jogo if conta.ganhas + conta.perdidas > 0 else textos.caderno.jogo_novo
		escrever(folha, frase.format({"rival": jogos.lugares[id].rival, "jogo": jogos.nomes[ficha.jogo], "cidade": Cidades.LISTA[ficha.cidade].nome}.merged(conta)))
