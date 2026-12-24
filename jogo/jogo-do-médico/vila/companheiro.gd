extends "res://vila/gente.gd"
# Alguém de uma missão que anda: ou acompanha o médico, a pé e na garupa, ou caminha por uma rota
# sem saber que é seguido. O corpo e o desvio de obstáculos vêm de vila/gente.gd.

const Missoes = preload("res://regras/missoes.gd")
const PERTO := 2.0  # metros: dali em diante quem acompanha para
const SOBE := 3.2  # metros: a que distância do cavalo a pessoa monta
const PERDIDO := 26.0
const OLHA_PARA_TRAS := 0.35  # a chance de se virar em cada parada da rota
const VISTA_DA_NOITE := 11.0

signal chegou  # ao fim da rota
signal desconfiou  # viu quem o segue
signal perdeu_de_vista

var nome_dele := ""
var rota: Array[Vector3] = []  # vazia para quem acompanha
var parada := 0
var desconfianca := 0.0
var na_garupa := false
var parado_por := 0.0
var de_costas := false
var acabou := false


func _physics_process(delta: float) -> void:
	falta -= delta
	if acabou or not medico:
		andar(0.0, delta)
	elif rota.is_empty():
		acompanhar(delta)
	else:
		caminhar(delta)


# --- Acompanhar --------------------------------------------------------------

func perdido() -> bool:
	return not na_garupa and ate_o_medico().length() > PERDIDO


func acompanhar(delta: float) -> void:
	var longe := ate_o_medico().length()
	if na_garupa:
		if medico.cavalo == null:
			descer()
		else:
			sentar()
		return
	if medico.cavalo and medico.cavalo.leva == "" and longe < SOBE:
		subir()
		return
	destino = medico.global_position
	var rapidez := 0.0
	if longe > PERTO and not perdido():
		rapidez = 5.2 if longe > 6.0 else 3.0
	andar(rapidez, delta)


func subir() -> void:
	na_garupa = true
	collision_layer = 0
	collision_mask = 0
	velocity = Vector3.ZERO
	boneco.posando = true
	boneco.get_node("%Saia").hide()  # sentada, ela passaria por dentro do cavalo
	boneco.get_node("%PernaE").rotation = Vector3(-0.75, 0, 0.55)
	boneco.get_node("%PernaD").rotation = Vector3(-0.75, 0, -0.55)
	sentar()


# Atrás do médico, na altura em que ele está sentado.
func sentar() -> void:
	var frente: Vector3 = medico.boneco.global_basis.z.normalized()
	global_position = medico.global_position - frente * 0.55
	boneco.rotation.y = medico.boneco.rotation.y
	boneco.position.y = medico.boneco.position.y


func descer() -> void:
	na_garupa = false
	collision_layer = 4
	collision_mask = 7
	boneco.posando = false
	boneco.get_node("%Saia").visible = boneco.usa_saia
	boneco.position.y = 0.0
	boneco.get_node("%PernaE").rotation = Vector3.ZERO
	boneco.get_node("%PernaD").rotation = Vector3.ZERO
	global_position = medico.global_position - medico.boneco.global_basis.x.normalized() * 1.1


# --- Ser seguido -------------------------------------------------------------

func ve_o_medico() -> bool:
	return ate_o_medico().length() < VISTA_DA_NOITE and enxerga()


func caminhar(delta: float) -> void:
	desconfianca = Missoes.desconfiar(desconfianca, ve_o_medico(), delta)
	if desconfianca >= 1.0:
		acabou = true
		desconfiou.emit()
		return
	# Longe demais, o médico já não vê para onde ele foi.
	sem_ver = sem_ver + delta if ate_o_medico().length() > Missoes.LONGE_DEMAIS else 0.0
	if sem_ver > 6.0:
		acabou = true
		perdeu_de_vista.emit()
		return
	if parado_por > 0.0:
		parado_por -= delta
		velocity = Vector3(0, velocity.y - 9.8 * delta, 0)
		move_and_slide()
		boneco.animar(0.0, delta)
		if de_costas:  # olha devagar por cima do ombro: dá tempo de sair da frente
			var costas: Vector3 = rota[maxi(parada - 1, 0)] - global_position
			boneco.rotation.y = lerp_angle(boneco.rotation.y, Movimento.giro_para(costas), Movimento.suavizar(3.0, delta))
		return
	destino = rota[parada]
	var reta := destino - global_position
	if Vector2(reta.x, reta.z).length() < 0.9:
		parada += 1
		if parada == rota.size():
			acabou = true
			chegou.emit()
			return
		parado_por = 1.8
		de_costas = parada > 1 and randf() < OLHA_PARA_TRAS
		return
	andar(2.3, delta)
