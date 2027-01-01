extends Translation
# Quem joga pode ser homem ou mulher e ter qualquer nome. Por dentro, os textos continuam escritos para o Bento.
# Isto acerta a frase na hora de mostrar, sempre nesta ordem: o idioma, o tratamento, os comandos e o nome.

const Idioma = preload("res://regras/idioma.gd")
const Dupla = preload("res://regras/dupla.gd")
const LEMBRA := 2000
# Em inglês o que muda é pouco: quase todo o resto serve para os dois.
const EM_INGLES := {
	"\\bSir\\b": "Ma'am", "\\bsir\\b": "ma'am", "\\bgood man\\b": "good woman",
}

static var dela: Translation  # a tabela do feminino, lida uma vez só: são quase duas mil frases

var lingua: Translation  # nenhuma em português
var comandos: Translation
var ela := false
var nome: String = Dupla.NOMES[Dupla.ELE]
var memoria := {}
var procura_nome := RegEx.create_from_string("\\b%s\\b" % Dupla.NOMES[Dupla.ELE])
var em_ingles := {}


# Diz se há alguma coisa para acertar. Bento em português não precisa de nada.
static func precisa(quem_e_ela: bool, como_se_chama: String) -> bool:
	return quem_e_ela or como_se_chama != Dupla.NOMES[Dupla.ELE]


func _init(quem_e_ela := false, como_se_chama: String = Dupla.NOMES[Dupla.ELE], outra: Translation = null) -> void:
	ela = quem_e_ela
	nome = como_se_chama
	lingua = outra
	locale = outra.locale if outra else "pt"
	if ela and dela == null:
		dela = Idioma.criar("ela")
	for procura: String in EM_INGLES:
		em_ingles[RegEx.create_from_string(procura)] = EM_INGLES[procura]


# Devolver vazio diz ao Godot "não tenho tradução", e ele mostra o texto original.
func _get_message(original: StringName, _contexto: StringName) -> StringName:
	if not memoria.has(original):
		if memoria.size() >= LEMBRA:
			memoria.clear()
		var pronto := acertar(String(original))
		memoria[original] = &"" if pronto == String(original) else StringName(pronto)
	return memoria[original]


func acertar(texto: String) -> String:
	var pronto: String = lingua.traduzir(texto) if lingua else texto
	if ela:
		if pronto == texto:  # em português, ou uma frase que ninguém traduziu
			pronto = dela.traduzir(texto)
		else:
			for regra: RegEx in em_ingles:
				pronto = regra.sub(pronto, em_ingles[regra], true)
	if comandos:
		pronto = comandos.trocar(pronto)
	if nome != Dupla.NOMES[Dupla.ELE]:
		pronto = procura_nome.sub(pronto, nome.replace("$", ""), true)
	return pronto.replace(Dupla.MARCA, "")
