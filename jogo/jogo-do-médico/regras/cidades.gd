extends RefCounted
# As cidades do mapa. A fama abre a porteira da próxima, e o mapa cresce para o sul.

# "centro" é a distância da primeira vila, em metros. "fama" é quanta fama abre a porteira.
# "paga" multiplica o que o paciente paga: quem mora longe paga melhor.
const LISTA: Array[Dictionary] = [
	{"id": "olho_dagua", "nome": "Olho d'Água", "centro": Vector3(0, 0, 0), "fama": 0, "paga": 1.0},
	{"id": "pedra_branca", "nome": "Pedra Branca", "centro": Vector3(0, 0, 130), "fama": 65, "paga": 1.5},
	{"id": "serra_dourada", "nome": "Serra Dourada", "centro": Vector3(0, 0, 265), "fama": 85, "paga": 2.0},
]
# Onde ficam as porteiras: uma antes de cada cidade, menos da primeira.
const PORTEIRAS: Array[float] = [42.0, 175.0]
const FIM_DO_MUNDO := 310.0
const LARGURA := 58.0  # do meio da rua até a cerca


# A cidade mais perto de quem está nesta altura da estrada.
static func onde_estou(z: float) -> int:
	var melhor := 0
	for i in LISTA.size():
		if absf(z - LISTA[i].centro.z) < absf(z - LISTA[melhor].centro.z):
			melhor = i
	return melhor


# Quantas cidades a fama já abriu. Uma cidade aberta nunca mais fecha.
static func abertas_com(fama: int, antes: int) -> int:
	var abertas := antes
	while abertas < LISTA.size() and fama >= LISTA[abertas].fama:
		abertas += 1
	return abertas
