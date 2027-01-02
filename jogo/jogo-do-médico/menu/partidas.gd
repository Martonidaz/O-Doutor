extends PanelContainer
# As três partidas guardadas e, com a vila aberta, a do doutor que só joga com os outros. Tocar numa delas continua a história; tocar num lugar vazio começa outra.

signal continuou(lugar: int)
signal comecou(lugar: int)
signal fechou

const LARGURA := 600.0

var titulo := Label.new()
var linhas := VBoxContainer.new()
var voltar := Button.new()
var apagando := 0  # o lugar que já recebeu o primeiro toque em Apagar


func _ready() -> void:
	theme = preload("res://menu/tema_cordel.tres")
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 16)
	coluna.custom_minimum_size.x = LARGURA
	add_child(coluna)
	titulo.add_theme_font_override("font", preload("res://varal/alfa_slab_one.woff2"))
	titulo.add_theme_font_size_override("font_size", 26)
	titulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(titulo)
	linhas.add_theme_constant_override("separation", 10)
	coluna.add_child(linhas)
	voltar.text = "Voltar"
	voltar.pressed.connect(fechar)
	coluna.add_child(voltar)


# Quem veio por "Novo jogo" já encontra escolhido o primeiro lugar vazio. Quem veio continuar, a última partida.
func abrir(para_comecar: bool) -> void:
	show()
	apagando = 0
	var vazios := range(1, Partida.LUGARES_DE_GUARDAR + 1).filter(func(lugar: int) -> bool: return lugar not in Partida.ocupados())
	titulo.text = nome_da_folha()
	if para_comecar:
		titulo.text = "Onde guardar o novo jogo?" if vazios else "Os três lugares estão ocupados. Apague uma partida para começar outra."
	var foco: int = vazios[0] if para_comecar and vazios else Partida.ultima()
	if Rede.junto() and (foco == 0 or Partida.esta_ocupado(Partida.LUGAR_DE_JUNTO)):
		foco = Partida.LUGAR_DE_JUNTO
	mostrar(foco)


func nome_da_folha() -> String:
	return "Com qual doutor você joga aqui?" if Rede.junto() else "Partidas guardadas"


# O doutor de jogar junto fica escondido de quem está sozinho, para ninguém abrir por engano o do mundo dos amigos.
func lugares() -> Array:
	return range(1, Partida.LUGARES_DE_GUARDAR + 1) + ([Partida.LUGAR_DE_JUNTO] if Rede.junto() else [])


func mostrar(foco: int) -> void:
	for antiga in linhas.get_children():
		linhas.remove_child(antiga)
		antiga.queue_free()
	for lugar: int in lugares():
		linhas.add_child(linha_do(lugar))
	var escolhido: Button = botao_do(maxi(foco, 1))
	(voltar if escolhido.disabled else escolhido).grab_focus()


func botao_do(lugar: int) -> Button:
	return linhas.get_child(lugar - 1).get_node("Abrir")


func linha_do(lugar: int) -> HBoxContainer:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 8)
	var abrir_esta := Button.new()
	abrir_esta.name = "Abrir"
	abrir_esta.alignment = HORIZONTAL_ALIGNMENT_LEFT
	abrir_esta.custom_minimum_size.y = 76
	abrir_esta.size_flags_horizontal = SIZE_EXPAND_FILL
	linha.add_child(abrir_esta)
	var so_junto := lugar == Partida.LUGAR_DE_JUNTO
	if not Partida.esta_ocupado(lugar):
		abrir_esta.text = "Um doutor só para jogar junto\nComeçar outra vida, sem mexer nas suas partidas" if so_junto else "%d.  Lugar vazio\nComeçar uma partida nova" % lugar
		abrir_esta.pressed.connect(func() -> void: comecou.emit(lugar))
		return linha
	var resumo: Dictionary = Partida.resumo(lugar)
	if resumo.is_empty():
		abrir_esta.text = "%d.  Esta partida não abre mais" % lugar
		abrir_esta.disabled = true
	else:
		abrir_esta.text = "%d.  %s, dia %d da história\n%s, %d moedas" % [lugar, Partida.Dupla.proteger(resumo.nome, Partida.meu_nome()), resumo.dia, resumo.cidade, resumo.dinheiro]
		if so_junto:
			abrir_esta.text = "Só para jogar junto. " + abrir_esta.text.trim_prefix("%d.  " % lugar)
		abrir_esta.pressed.connect(func() -> void: continuou.emit(lugar))
	var apagar_esta := Button.new()
	apagar_esta.name = "Apagar"
	apagar_esta.text = "Apagar mesmo?" if apagando == lugar else "Apagar"
	apagar_esta.custom_minimum_size.x = 170
	apagar_esta.pressed.connect(apagar.bind(lugar))
	linha.add_child(apagar_esta)
	return linha


# Uma partida só é apagada no segundo toque.
func apagar(lugar: int) -> void:
	if apagando == lugar:
		Partida.apagar(lugar)
		apagando = 0
		titulo.text = nome_da_folha()
		mostrar(lugar)
		return
	apagando = lugar
	mostrar(lugar)
	linhas.get_child(lugar - 1).get_node("Apagar").grab_focus()


func fechar() -> void:
	hide()
	fechou.emit()
