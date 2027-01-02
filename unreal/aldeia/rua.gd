extends RefCounted
# Quem se mexe na rua sem ninguém mandar: os bichos e quem passa. Aqui se decide para onde cada um vai; o motor mostra.

const Animal = preload("animal.gd")
const Passante = preload("passante.gd")
const Tempo = preload("res://regras/tempo.gd")
const LONGE := 75.0  # metros: bicho mais longe que isto espera parado
const PASSEIAM := 9  # quanta gente anda na rua de dia
const DE_NOITE := 3

var bichos: Array = []
var gente: Array = []
var dado := RandomNumberGenerator.new()
var antes := Vector3.INF  # onde o doutor estava no quadro anterior
var calado := 6.0  # segundos até alguém comentar


func comecar(lugares: Dictionary) -> void:
	dado.seed = 1878
	for ficha: Dictionary in lugares.get("bichos", []):
		var novo := Animal.new()
		novo.nome = ficha.nome
		novo.tipo = ficha.tipo
		novo.centro = Vector3(ficha.centro[0], ficha.centro[1], ficha.centro[2])
		novo.cercado = ficha.cercado
		novo.onde = Vector3(ficha.onde[0], ficha.onde[1], ficha.onde[2])
		novo.rumo = dado.randf() * TAU
		novo.tempo = dado.randf() * 10.0
		novo.dado = dado
		bichos.append(novo)
	var pontos: Array = lugares.get("caminhos", []).map(func(p: Array) -> Vector3: return Vector3(p[0], p[1], p[2]))
	for i: int in mini(PASSEIAM, lugares.get("passantes", []).size()):
		var alguem := Passante.new()
		alguem.nome = lugares.passantes[i].nome
		alguem.voz = lugares.passantes[i].voz
		alguem.caminhos = pontos
		alguem.onde = pontos[(i * 7) % pontos.size()]  # 7 e o número de pontos não têm divisor comum: cada um nasce num ponto só seu
		alguem.falta = dado.randf_range(0.0, 4.0)
		alguem.dado = dado
		gente.append(alguem)


func passar(segundos: float, doutor: Vector3, hora: float) -> void:
	var pressa := antes.distance_to(doutor) / maxf(segundos, 0.001) if antes != Vector3.INF else 0.0
	antes = doutor
	for bicho in bichos:
		if bicho.onde.distance_to(doutor) < LONGE:
			bicho.passar(segundos, doutor, pressa)
	for alguem in na_rua(hora):
		alguem.passar(segundos)


# De noite quase todo mundo está em casa.
func na_rua(hora: float) -> Array:
	return gente.slice(0, DE_NOITE) if Tempo.de_noite(fposmod(hora, 24.0)) else gente


# Quem está perto comenta alguma coisa, de vez em quando. Devolve quem falou, ou null.
func quem_comenta(segundos: float, doutor: Vector3, hora: float) -> RefCounted:
	calado -= segundos
	if calado > 0:
		return null
	for alguem in na_rua(hora):
		if alguem.onde.distance_to(doutor) < 4.0:
			calado = dado.randf_range(14.0, 30.0)
			return alguem
	return null


func mais_perto(doutor: Vector3) -> Array:
	return bichos.filter(func(b: RefCounted) -> bool: return b.onde.distance_to(doutor) < LONGE)


func ficou_em(nome: String, ponto: Vector3, parede: Vector3) -> void:
	for alguem in gente:
		if alguem.nome == nome:
			alguem.ficou_em(ponto, parede)
