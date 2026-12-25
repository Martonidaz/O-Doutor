extends RefCounted
# O que cada pessoa sente pelo doutor, e o que ela faz por causa disso.
# Só números, para dar para testar sem abrir o jogo. As falas estão em textos/sentimentos.json.

# Estes não deixam para lá: quem chega ao ódio e mora aqui, manda alguém.
const VINGATIVOS: Array[String] = ["Juca", "Honorio", "Tonho", "Firmino", "Bastiao", "Januario", "Tiao", "Osorio", "Damasio",
	"Teodorico", "Hermengarda", "Florencio"]
# E estes não aguentam ver ninguém subir.
const INVEJOSOS: Array[String] = ["Honorio", "Nicolau", "Salustiano", "Firmino", "Belmira", "Luzia", "Ambrosio"]

const GOSTA := 15  # de afinidade, daqui para cima
const AMIGO := 45  # amigo de verdade não tem inveja
const RAIVA := -15  # daqui para baixo
const ODIO := -45
const MORTE := -75
const PAZES := -40  # onde fica quem perdoou ou já se vingou: ainda com raiva, sem ódio
const HONRA_QUE_ADMIRA := 30
const FAMA_QUE_INCOMODA := 70
const DINHEIRO_QUE_INCOMODA := 80
const VISITAS_POR_DIA := 3


# "gosta", "admira", "ignora", "inveja", "raiva", "odeia" ou "quer_matar".
# A ordem importa: a primeira linha que serve é a que vale.
static func sentimento(id: String, afinidade: int, honra: int, fama: int, dinheiro: int) -> String:
	if afinidade <= MORTE and id in VINGATIVOS:
		return "quer_matar"
	if afinidade <= ODIO:
		return "odeia"
	if afinidade < RAIVA:
		return "raiva"
	if id in INVEJOSOS and afinidade < AMIGO and (fama >= FAMA_QUE_INCOMODA or dinheiro >= DINHEIRO_QUE_INCOMODA):
		return "inveja"
	if afinidade < GOSTA:
		return "ignora"
	return "admira" if honra >= HONRA_QUE_ADMIRA else "gosta"


# Duas moedas, e mais uma a cada 25 de honra.
static func gorjeta(honra: int) -> int:
	return 2 + floori(maxi(0, honra) / 25.0)


# Cada pessoa tem o seu costume: a soma das letras do id escolhe um da lista, sempre o mesmo.
# ferramentas/gerar_vozes.py faz a mesma conta, para gravar só o que cada um vai dizer.
static func costume(id: String, quantos: int) -> int:
	var soma := 0
	for letra in id.to_utf8_buffer():
		soma += letra
	return soma % quantos
