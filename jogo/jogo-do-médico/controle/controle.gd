extends Node
# O controle de videogame. As ações dele moram no project.godot, ao lado das teclas; aqui só se descobre
# se é ele que está na mão, para os textos falarem de A e B em vez de E e Esc.

const Traducao = preload("res://toque/traducao.gd")
const FOLGA := 0.5  # a alavanca parada treme um pouco: só vale acima disto
# As mesmas trocas que toque/traducao.gd faz para o dedo. A ordem importa: o mais específico vem antes.
const TROCAS := {
	"^E {2,}": "A   ",
	"Aperte F ou clique": "Aperte X",
	"^F ou clique: bater": "X: bater",
	"^Segure C ou o botão direito: defender": "Segure LT: defender",
	"\\nEspaço: esquivar": "\nB: esquivar",
	"Aperte N": "Aperte o direcional para baixo",
	"aperte N": "aperte o direcional para baixo",
	"Aperte E": "Aperte A",
	"aperte E": "aperte A",
	"^E ou clique: avançar     Esc": "A: avançar     B",
	"^E ou Enter: pular$": "A: pular",
	"^1 a \\d+: responder     Esc": "A: responder     B",
	"\\nF3 esconde$": "",
	"^Tab, Esc ou clique": "B",
	"^W A S D: andar.*$": "Alavancas: andar e câmera     LB: correr     A: agir     X: bater     LT: defender     B: esquivar     Y: arma     View: mapa     Menu: menu",
}
# O que a página de comandos das opções mostra.
const BOTOES := [["Alavanca esquerda", "Andar"], ["Alavanca direita", "Girar a câmera"], ["LB", "Correr"], ["A", "Falar, usar, confirmar"],
	["X", "Bater ou arremessar"], ["LT", "Defender"], ["B", "Esquivar, ou voltar"], ["Y", "Trocar de arma"],
	["Direcional para baixo", "Dormir"], ["View", "Abrir o mapa"], ["Menu", "Abrir o menu"]]

var traducao := Traducao.new(TROCAS)
var ligado := false


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS


# Vale o que foi usado por último, como no toque.
func _input(evento: InputEvent) -> void:
	if mexeu(evento):
		ligar(true)
	elif (evento is InputEventKey or evento is InputEventMouseButton or evento is InputEventScreenTouch) and evento.pressed:
		ligar(false)


static func mexeu(evento: InputEvent) -> bool:
	return (evento is InputEventJoypadButton and evento.pressed) or (evento is InputEventJoypadMotion and absf(evento.axis_value) > FOLGA)


func ligar(sim: bool) -> void:
	if sim == ligado:
		return
	ligado = sim
	if sim:
		TranslationServer.add_translation(traducao)
	else:
		TranslationServer.remove_translation(traducao)
	get_tree().root.propagate_notification(NOTIFICATION_TRANSLATION_CHANGED)
