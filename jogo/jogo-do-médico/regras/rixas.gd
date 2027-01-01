extends RefCounted
# As contas de quem briga por conta própria: o morador com raiva, o valente da cidade e a coisa que quebra.
# Só números e listas, para dar para testar sem abrir o jogo.

const ADULTO := 1.49  # metros: abaixo disto é menino, e em menino não se bate
const INACIA_CRESCE := 1885  # o ano em que ela volta moça
const FAMA_DO_VALENTE := 6
# Onde cada valente fica, contado do centro da cidade.
const LUGAR_DO_VALENTE: Array[Vector3] = [Vector3(-4.8, 0, 18.4), Vector3(-4.2, 0, 20.5), Vector3(-4.2, 0, 20.5), Vector3(-4.2, 0, 20.5), Vector3(-4.2, 0, 20.5)]


# Mulher ou homem, para escolher a frase e a voz. Batina parece saia, mas quem está dentro é o padre.
static func dela(boneco: Node3D) -> bool:
	return boneco.usa_saia and not "batina" in boneco.feicoes.get("pecas", [])


# A chance, em cem, de quem tem raiva vir tirar satisfação ao ver o doutor passar. Uma vez por dia.
# Com afinidade −15 são 25. Cada ponto a menos soma 1, até 85.
static func chance_de_cobrar(afinidade: int) -> int:
	if afinidade > -15:
		return 0
	return mini(25 + (-15 - afinidade), 85)


# O que o golpe tira de uma coisa. A mão nua contra a madeira perde metade, e a arma vale inteira.
static func estrago(dano: int, com_arma: bool) -> int:
	return dano if com_arma else maxi(1, floori(dano / 2.0))
