extends Translation
# Quem joga no celular não tem teclado. Isto troca, na hora de mostrar, as frases que falam de teclas.
# O Godot chama _get_message para cada texto da tela, como faria para trocar de idioma.

# O que procurar e o que pôr no lugar. A ordem importa: o mais específico vem antes.
const TROCAS := {
	"^E {2,}": "",
	"Aperte F ou clique": "Toque em Lançar",
	"^F ou clique: bater": "Toque em Soco para bater",
	"^Segure C ou o botão direito: defender": "Segure Defender para se defender",
	"\\nEspaço: esquivar": "\nToque em Esquiva para saltar de lado",
	"saia do caminho: Espaço": "saia do caminho: toque em Esquiva",
	"tecla \\S+, ou toque": "toque",
	"Aperte N": "Toque em Dormir",
	"aperte N": "toque em Dormir",
	"Aperte E": "Toque no botão da ação",
	"aperte E": "toque no botão da ação",
	"^E ou clique: avançar.*$": "Toque na tela para avançar",
	"^E ou Enter: pular$": " ",
	"\\nF3 esconde$": "",
	"^Tab, Esc ou clique": "Toque na tela",
	"voz do computador": "voz do celular",
}

var regras := {}


func _init() -> void:
	locale = TranslationServer.get_locale()
	for procura: String in TROCAS:
		regras[RegEx.create_from_string(procura)] = TROCAS[procura]


# Devolver vazio diz ao Godot "não tenho tradução", e ele mostra o texto original.
func _get_message(texto: StringName, _contexto: StringName) -> StringName:
	var novo := String(texto)
	for regra: RegEx in regras:
		novo = regra.sub(novo, regras[regra], true)
	return &"" if novo == String(texto) else StringName(novo)
