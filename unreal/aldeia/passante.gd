extends RefCounted
# Quem passa na rua. Vai de ponto em ponto, para um pouco e segue: o mesmo passeio de vila/gente.gd.
# Aqui só se decide para onde ir. Quem esbarra nas paredes é o motor, que devolve o lugar certo por ficou_em().

const Movimento = preload("res://regras/movimento.gd")
const Tempo = preload("res://regras/tempo.gd")
const ANDAR := 1.4  # metros por segundo
const PERTO := 4.0  # metros: daqui ele comenta alguma coisa com o doutor

var nome := ""  # o do corpo, em mundo.json
var voz := ""
var onde := Vector3.ZERO
var rumo := 0.0  # para onde olha, em radianos
var velocidade := Vector3.ZERO
var caminhos: Array = []
var destino := Vector3.INF
var falta := 0.0  # segundos até voltar a andar
var calado := 0.0  # segundos até poder falar de novo
var dado: RandomNumberGenerator
var parede := Vector3.ZERO  # para onde aponta o último obstáculo tocado
var bateu := false
var lado := 0.0  # por que lado dá a volta nele: 1, -1, ou 0 se ainda não escolheu
var solto := 99.0  # segundos desde que encostou nele
var travado := 0.0


func passar(segundos: float) -> void:
	falta -= segundos
	calado -= segundos
	var quer := Vector3.ZERO
	if passear():
		quer = desviar((destino - onde).normalized(), segundos)
		rumo = lerp_angle(rumo, Movimento.giro_para(quer), Movimento.suavizar(9.0, segundos))
	bateu = false
	velocidade = velocidade.move_toward(quer * ANDAR, 12.0 * segundos)
	onde += velocidade * segundos


# Verdadeiro enquanto há para onde andar.
func passear() -> bool:
	if falta > 0:
		return false
	if destino == Vector3.INF:
		destino = proximo_ponto()
	if onde.distance_to(destino) < 0.6:
		destino = Vector3.INF
		falta = dado.randf_range(0.5, 4.0)
		return false
	return true


# Um dos quatro pontos mais próximos, para andar pela rua e não atravessar casas.
func proximo_ponto() -> Vector3:
	var perto := caminhos.duplicate()
	perto.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_to(onde) < b.distance_to(onde))
	return perto[dado.randi_range(1, mini(4, perto.size() - 1))]


# Contra um obstáculo, anda ao longo dele em vez de empurrar. Escolhe um lado e não troca, senão ficaria indo e voltando.
func desviar(direcao: Vector3, segundos: float) -> Vector3:
	solto += segundos
	if bateu:
		solto = 0.0
		if lado == 0.0:
			lado = 1.0 if ao_longo().dot(direcao) >= 0 else -1.0
	elif solto > 1.0:
		lado = 0.0
	if solto >= 0.3:
		travado = 0.0
		return direcao
	travado += segundos
	if travado > 2.5:
		travado = 0.0
		destino = Vector3.INF
	return ao_longo() * lado + parede * (0.2 if solto == 0.0 else 0.0)


# A parede aponta para fora dela. Um quarto de volta dá a direção em que ela corre.
func ao_longo() -> Vector3:
	return Vector3(-parede.z, 0, parede.x)


func ficou_em(ponto: Vector3, encostou: Vector3) -> void:
	onde = ponto
	if encostou != Vector3.ZERO:
		bateu = true
		parede = encostou
