extends RefCounted
# As contas de Seu João, o contador de histórias: quanto pesa acreditar, aumentar ou desmascarar,
# e por quantos dias ele se cala depois. As histórias estão em textos/conversas.json.
# Só números, para dar para testar sem abrir o jogo. Quem guarda é regras/partida.gd.

const QUEM := "Joao"
# Quanto cada resposta muda a afinidade. A primeira pergunta do dia já deu 6, como em qualquer conversa.
const PESA := {
	"acreditou": 4,
	"aumentou": 6,  # quem entra na história gosta mais do que quem só escuta
	"perguntou": 5,  # "E depois, Seu João?", quando ele está magoado
	"desculpou": 20,  # o jornal dos camelos
	"desmascarou": -14,
}
const MAIOR_SILENCIO := 8  # dias
const APRENDE_COM := 3  # aumentos: daqui em diante, você também sabe contar
const DESISTE_COM := 3  # desmascaradas: daqui em diante, ele para de vez, se nada mudar


static func novo() -> Dictionary:
	return {"acreditou": 0, "aumentou": 0, "desmascarou": 0, "volta": 0}


# 2, 4, 8, 8... Cada vez que você desmascara, a mágoa dobra, até o teto.
static func silencio(vezes: int) -> int:
	return mini(int(pow(2, vezes)), MAIOR_SILENCIO) if vezes > 0 else 0


# "volta" é o primeiro dia em que ele conta de novo. O dia de hoje não entra na conta do silêncio.
static func anotar(contos: Dictionary, como: String, dia: int) -> void:
	if contos.has(como):
		contos[como] += 1
	match como:
		"desmascarou":
			contos.volta = dia + silencio(contos.desmascarou) + 1
		"perguntou":
			contos.volta = mini(contos.volta, dia + 1)
		"acreditou", "aumentou", "desculpou":
			contos.erase("desistiu")
	if como == "desmascarou" and contos.desmascarou >= DESISTE_COM:
		contos.desistiu = true


static func calado(contos: Dictionary, dia: int) -> bool:
	return dia < contos.volta


# As marcas que estas contas acendem. Quem volta a acreditar apaga "joao_mudo".
static func marcas(contos: Dictionary) -> Array[String]:
	var lista: Array[String] = []
	if contos.aumentou >= APRENDE_COM:
		lista.append("joao_aprendiz")
	if contos.get("desistiu", false):
		lista.append("joao_mudo")
	return lista
