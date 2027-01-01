extends Node
# O controle de videogame. As ações dele moram no project.godot, ao lado das teclas; aqui só se descobre
# se é ele que está na mão, para os textos falarem de A e B em vez de E e Esc.

const FOLGA := 0.5  # a alavanca parada treme um pouco: só vale acima disto
# As mesmas trocas que toque/traducao.gd faz para o dedo. A ordem importa: o mais específico vem antes.
const TROCAS := {
	"^E {2,}": "A   ",
	"Aperte F ou clique": "Aperte X",
	"^F ou clique: bater": "X: bater",
	"Segure C ou o botão direito: defender": "Segure LT: defender",
	"\\nEspaço: esquivar": "\nB: esquivar",
	"saia do caminho: Espaço": "saia do caminho: B",
	"no chão: tecla Espaço": "no chão: B",
	"tecla 1, ou toque no nome dele na tela": "direcional para a esquerda",
	"tecla 2, ou toque no nome dele na tela": "direcional para cima",
	"tecla 3, ou toque no nome dele na tela": "direcional para a direita",
	"Aperte N": "Aperte o direcional para baixo",
	"aperte N": "aperte o direcional para baixo",
	"Aperte E": "Aperte A",
	"aperte E": "aperte A",
	"^E ou clique: avançar     Esc": "A: avançar     B",
	"^E ou Enter: pular$": "A: pular",
	"^1 a \\d+: responder     Esc": "A: responder     B",
	"\\nF3 esconde$": "",
	"^Tab, Esc ou clique": "B",
	"^E ou toque: contar": "A: contar",
	"^W A S D: andar.*$": "Alavancas: andar e câmera     LB: correr     A: agir     X: bater     LT: defender     B: esquivar     Y: arma     RB: trocar     RS: maleta     View: mapa     Menu: menu",
}
# As mesmas, para quando o jogo está em inglês. As frases são as de idiomas/en.
const TROCAS_EM_INGLES := {
	"^E {2,}": "A   ",
	"Press F or click": "Press X",
	"^F or click: hit": "X: hit",
	"Hold C or the right mouse button: block": "Hold LT: block",
	"\\nSpace: dodge": "\nB: dodge",
	"out of the way: Space": "out of the way: B",
	"on the ground: Space key": "on the ground: B",
	"key 1, or tap its name on the screen": "D-pad left",
	"key 2, or tap its name on the screen": "D-pad up",
	"key 3, or tap its name on the screen": "D-pad right",
	"Press N": "Press down on the D-pad",
	"press N": "press down on the D-pad",
	"Press E": "Press A",
	"press E": "press A",
	"^E or click: next     Esc": "A: next     B",
	"^E or Enter: skip$": "A: skip",
	"^1 to \\d+: answer     Esc": "A: answer     B",
	"\\nF3 hides$": "",
	"^Tab, Esc or click": "B",
	"^E or tap: count": "A: count",
	"^W A S D: walk.*$": "Sticks: walk and camera     LB: run     A: act     X: hit     LT: block     B: dodge     Y: weapon     RB: switch     RS: bag     View: map     Menu: menu",
}
# O que a página de comandos das opções mostra.
const BOTOES := [["Alavanca esquerda", "Andar"], ["Alavanca direita", "Girar a câmera. Apertar: maleta. Segurar: chapéu"], ["LB", "Correr"], ["A", "Falar, usar, confirmar"],
	["X", "Bater ou arremessar"], ["LT", "Defender"], ["B", "Esquivar, ou voltar"], ["Y", "Trocar de arma"], ["RB", "Trocar de personagem"],
	["Direcional para baixo", "Dormir"], ["Os outros lados dele", "Golpes de capoeira"], ["View", "Abrir o mapa"], ["Menu", "Abrir o menu"]]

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
	Preferencias.usar("controle", sim)
