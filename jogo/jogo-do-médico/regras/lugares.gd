extends RefCounted
# Os lugares abertos em volta da primeira vila. O mapa constrói, o minimapa desenha o
# ícone, e "textos/vila.json" conta o que você vê ao chegar.

# "raio" é o espaço que o mato deixa livre, em metros.
const LISTA := {
	"acude": {"centro": Vector3(-46, 0, -5), "raio": 12.0},
	"roca": {"centro": Vector3(-46, 0, 26), "raio": 10.0},
	"cemiterio": {"centro": Vector3(-46, 0, -32), "raio": 9.0},
	"feira": {"centro": Vector3(46, 0, 25), "raio": 12.0},
	"curral": {"centro": Vector3(46, 0, -9), "raio": 11.0},
}
# Um pedaço de chão limpo para cada encontro no mato: o toco da Caipora e o canto da Comadre.
const CLAREIRAS: Array[Vector3] = [Vector3(-32, 0, 37), Vector3(50, 0, -34)]
const TRILHA := 37.0  # a que distância da rua principal passam as trilhas
const TRAVESSAS: Array[float] = [-19.75, 14.5]  # as ruas que ligam a vila às trilhas


static func livre(ponto: Vector3) -> bool:
	for id: String in LISTA:
		if ponto.distance_to(LISTA[id].centro) < LISTA[id].raio:
			return false
	for clareira in CLAREIRAS:
		if ponto.distance_to(clareira) < 3.5:
			return false
	if ponto.z > 32 or absf(ponto.x) > TRILHA + 2:
		return true
	return absf(absf(ponto.x) - TRILHA) > 2.2 and TRAVESSAS.all(func(z: float) -> bool: return absf(ponto.z - z) > 2.2)
