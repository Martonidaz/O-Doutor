extends PanelContainer
# "A sua vida": o caminho que o doutor segue, o próximo degrau, e se o amor entra na história.
# As contas estão em regras/caminhos.gd e regras/namoro.gd. As frases quem monta é vila/caminhos.gd.

signal fechou

const Namoro = preload("res://regras/namoro.gd")
const LETRA_GROSSA = preload("res://varal/alfa_slab_one.woff2")
const LARGURA := 760.0

var titulo := Label.new()
var texto := Label.new()
var sim := Button.new()
var nao := Button.new()
var voltar := Button.new()


func _ready() -> void:
	theme = preload("res://menu/tema_cordel.tres")
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 12)
	add_child(coluna)
	titulo.add_theme_font_override("font", LETRA_GROSSA)
	titulo.add_theme_font_size_override("font_size", 28)
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.custom_minimum_size.x = LARGURA
	texto.add_theme_font_size_override("font_size", 18)
	for no: Control in [titulo, texto, sim, nao, voltar]:
		coluna.add_child(no)
	sim.pressed.connect(decidir.bind(true))
	nao.pressed.connect(decidir.bind(false))
	voltar.pressed.connect(fechar)


func abrir() -> void:
	show()
	escrever()
	voltar.grab_focus()


func escrever() -> void:
	var caminhos: Node3D = get_tree().current_scene.caminhos
	var t: Dictionary = caminhos.textos
	var qual: String = Partida.caminho.qual
	var ficha: Dictionary = t.caminhos[qual]
	titulo.text = t.menu.titulo
	var linhas: Array[String] = [ficha.nome, caminhos.situacao(), ficha.resumo]
	if ficha.has("mestre"):
		linhas.append(t.menu.mestre.format(ficha))
	linhas.append_array([t.menu.placa, ("" if Partida.coracao.com else t.namoro.pergunta + " ") + caminhos.sobre_o_coracao()])
	texto.text = "\n\n".join(linhas)
	sim.text = t.namoro.sim
	nao.text = t.namoro.nao
	voltar.text = t.menu.voltar
	sim.visible = Partida.coracao.quer != "sim"
	nao.visible = Partida.coracao.quer != "nao" and Partida.coracao.com == ""


func decidir(quer: bool) -> void:
	Namoro.decidir(Partida, quer)
	escrever()
	voltar.grab_focus()


func fechar() -> void:
	hide()
	fechou.emit()
