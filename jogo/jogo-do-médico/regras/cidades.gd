extends RefCounted
# As cidades do mapa. A fama abre a porteira da próxima, e o mapa cresce para o sul, até o mar.

# "centro" é a distância da primeira vila, em metros. "fama" é quanta fama abre a porteira.
# "paga" multiplica o que o paciente paga: quem mora longe paga melhor.
# "marca" é o que precisa ter acontecido além da fama: na capital só entra quem leva uma carta.
const LISTA: Array[Dictionary] = [
	{"id": "olho_dagua", "nome": "Olho d'Água", "centro": Vector3(0, 0, 0), "fama": 0, "paga": 1.0},
	{"id": "pedra_branca", "nome": "Pedra Branca", "centro": Vector3(0, 0, 130), "fama": 65, "paga": 1.5},
	{"id": "serra_dourada", "nome": "Serra Dourada", "centro": Vector3(0, 0, 265), "fama": 85, "paga": 2.0},
	{"id": "barra_das_almas", "nome": "Barra das Almas", "centro": Vector3(0, 0, 395), "fama": 90, "paga": 2.0},
	{"id": "fortaleza", "nome": "Fortaleza", "centro": Vector3(0, 0, 540), "fama": 0, "marca": "carta_da_capital", "paga": 2.5},
]
# Onde ficam as porteiras: uma antes de cada cidade, menos da primeira.
const PORTEIRAS: Array[float] = [42.0, 175.0, 312.0, 440.0]
const FIM_DO_MATO := 592.0  # daqui para o sul é praia
const FIM_DO_MUNDO := 640.0  # já dentro do mar
const LARGURA := 58.0  # do meio da rua até a cerca


# A cidade mais perto de quem está nesta altura da estrada.
static func onde_estou(z: float) -> int:
	var melhor := 0
	for i in LISTA.size():
		if absf(z - LISTA[i].centro.z) < absf(z - LISTA[melhor].centro.z):
			melhor = i
	return melhor


# Quantas cidades a fama já abriu. Uma cidade aberta nunca mais fecha.
static func abertas_com(fama: int, antes: int, marcas: Array = []) -> int:
	var abertas := antes
	while abertas < LISTA.size() and fama >= LISTA[abertas].fama and (not LISTA[abertas].has("marca") or LISTA[abertas].marca in marcas):
		abertas += 1
	return abertas
