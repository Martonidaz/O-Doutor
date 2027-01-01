extends Translation
# Quem joga no celular não tem teclado. Isto troca, na hora de mostrar, as frases que falam de teclas.
# O Godot chama _get_message para cada texto da tela, como faria para trocar de idioma.

# O que procurar e o que pôr no lugar. A ordem importa: o mais específico vem antes.
const TROCAS := {
	"^E {2,}": "",
	"Aperte F ou clique": "Toque em Lançar",
	"^F ou clique: bater": "Toque em Soco para bater",
	"Segure C ou o botão direito: defender": "Segure Defender para se defender",
	"\\nEspaço: esquivar": "\nToque em Esquiva para saltar de lado",
	"saia do caminho: Espaço": "saia do caminho: toque em Esquiva",
	"no chão: tecla Espaço": "no chão: toque em Esquiva",
	"tecla \\S+, ou toque": "toque",
	"Aperte N": "Toque em Dormir",
	"aperte N": "toque em Dormir",
	"Aperte E": "Toque no botão da ação",
	"aperte E": "toque no botão da ação",
	"^E ou clique: avançar.*$": "Toque na tela para avançar",
	"^E ou Enter: pular$": " ",
	"\\nF3 esconde$": "",
	"^Tab, Esc ou clique": "Toque na tela",
	"^E ou toque: contar": "Toque na tela para contar",
	"voz do computador": "voz do celular",
}

# As mesmas trocas, para quando o jogo está em inglês. As frases são as de idiomas/en.
const TROCAS_EM_INGLES := {
	"^E {2,}": "",
	"Press F or click": "Tap Throw",
	"^F or click: hit": "Tap Punch to hit",
	"Hold C or the right mouse button: block": "Hold Block to defend yourself",
	"\\nSpace: dodge": "\nTap Dodge to jump aside",
	"out of the way: Space": "out of the way: tap Dodge",
	"on the ground: Space key": "on the ground: tap Dodge",
	"key \\S+, or tap": "tap",
	"Press N": "Tap Sleep",
	"press N": "tap Sleep",
	"Press E": "Tap the action button",
	"press E": "tap the action button",
	"^E or click: next.*$": "Tap the screen to go on",
	"^E or Enter: skip$": " ",
	"\\nF3 hides$": "",
	"^Tab, Esc or click": "Tap the screen",
	"^E or tap: count": "Tap the screen to count",
}

var regras := {}


func _init(trocas := TROCAS) -> void:
	locale = "pt"
	for procura: String in trocas:
		regras[RegEx.create_from_string(procura)] = trocas[procura]


# Devolver vazio diz ao Godot "não tenho tradução", e ele mostra o texto original.
func _get_message(texto: StringName, _contexto: StringName) -> StringName:
	var novo := trocar(String(texto))
	return &"" if novo == String(texto) else StringName(novo)


func trocar(novo: String) -> String:
	for regra: RegEx in regras:
		novo = regra.sub(novo, regras[regra], true)
	return novo
