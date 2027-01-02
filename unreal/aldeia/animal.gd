extends RefCounted
# Um bicho da rua ou do terreiro: passeia, foge de quem chega perto e segue o dono. As contas são as de vila/bicho.gd.
# As feras, a mordida e a briga vêm com a etapa das lutas. Até lá elas passeiam longe da vila, e não atacam.

const Movimento = preload("res://regras/movimento.gd")
const Habilidades = preload("res://regras/habilidades.gd")
# recorta vila/bicho.gd: JEITOS PASSOS
const ALTO := 5.0  # metros que a asa-branca sobe quando foge
const PERTO_DO_DONO := 1.7
const SUSTO := 4.0  # o gato só foge de quem chega mais rápido que isto

var nome := ""
var tipo := ""
var centro := Vector3.ZERO  # o meio da cidade onde ele mora
var cercado := 0.0  # se for maior que zero, ele não se afasta do centro mais que isto
var onde := Vector3.ZERO
var rumo := 0.0
var estado := "parado"
var destino := Vector3.ZERO
var falta := 0.0  # segundos até decidir de novo
var velocidade := 0.0
var fase := 0.0
var tempo := 0.0
var contente := 0.0
var voo := 0.0  # de 0 (no chão) a 1 (lá em cima)
var dado: RandomNumberGenerator


func passar(segundos: float, doutor: Vector3, pressa: float) -> void:
	tempo += segundos
	if tipo == "urubu":
		planar()
		return
	falta -= segundos
	contente -= segundos
	decidir(doutor, pressa)
	mover(segundos, doutor)
	fase += velocidade * segundos * PASSOS[tipo]
	if tipo == "asa_branca":
		var foge := estado == "fugindo"
		voo = move_toward(voo, 1.0 if foge else 0.0, segundos * (0.8 if foge else 0.25))


func amigo() -> bool:
	return nome in Partida.amigos


func na_rua(ponto: Vector3) -> Vector3:
	if tipo == "cachorro" and amigo():  # larga a rua dele e vai aonde você for
		return ponto
	if cercado > 0.0:
		return centro + (ponto - centro).limit_length(cercado)
	return centro + Movimento.dentro_da_rua(ponto - centro)


func decidir(doutor: Vector3, pressa: float) -> void:
	if estado == "carinho" and falta > 0:
		return
	var jeito: Dictionary = JEITOS[tipo]
	var ate_ele := doutor - onde
	ate_ele.y = 0
	var longe := ate_ele.length()
	if longe < Habilidades.distancia_do_medo(jeito.medo, Partida.nivel("animais")) and (tipo != "gato" or pressa > SUSTO):
		if estado != "fugindo" or falta <= 0:
			fugir(0.8, ate_ele, 5.0)
	elif tipo == "cachorro" and amigo() and longe < 25.0:
		estado = "seguindo" if longe > PERTO_DO_DONO else "parado"
		destino = na_rua(doutor)
		falta = 1.0
	elif falta <= 0:
		if estado == "parado":
			estado = "andando"
			var passeio: Vector3 = Vector3(dado.randf_range(-1, 1), 0, dado.randf_range(-1, 1)) * jeito.passeio
			destino = na_rua(onde + passeio)
			falta = 6.0
		else:
			estado = "parado"
			falta = dado.randf_range(0.4, 1.0) * jeito.pausa


# Para o lado oposto, com um desvio sorteado.
func fugir(segundos: float, de_quem: Vector3, metros: float) -> void:
	estado = "fugindo"
	falta = segundos
	destino = na_rua(onde - de_quem.normalized().rotated(Vector3.UP, dado.randf_range(-0.7, 0.7)) * metros)


func receber_carinho() -> void:
	estado = "carinho"
	falta = 4.0
	contente = 8.0


func mover(segundos: float, doutor: Vector3) -> void:
	var jeito: Dictionary = JEITOS[tipo]
	var caminho := destino - onde
	caminho.y = 0
	var longe := caminho.length()
	var quer := 0.0
	if estado == "fugindo" or estado == "seguindo" and longe > 4.0:
		quer = jeito.correr
	elif estado == "andando" or estado == "seguindo":
		quer = jeito.andar if longe < 2.5 else jeito.andar * 2.0
	if longe < 0.1:
		quer = 0.0
		if estado == "andando":
			falta = 0.0
	velocidade = move_toward(velocidade, quer, 14.0 * segundos)
	if velocidade > 0.01 and longe > 0.02:
		onde = na_rua(onde + caminho.normalized() * minf(velocidade * segundos, longe))  # minf: nunca passa do ponto
		rumo = lerp_angle(rumo, Movimento.giro_para(caminho), Movimento.suavizar(10.0, segundos))
	elif estado == "carinho":
		rumo = lerp_angle(rumo, Movimento.giro_para(doutor - onde), Movimento.suavizar(6.0, segundos))


# O urubu não bate asa: sobe na coluna de ar quente e gira nela. Onze segundos por volta.
func planar() -> void:
	var angulo := tempo * TAU / 11.0
	onde = centro + Vector3(cos(angulo) * cercado, 13.0 + cercado * 0.4 + sin(tempo * 0.3), sin(angulo) * cercado)
	rumo = -angulo


# --- O corpo ------------------------------------------------------------------

func de_asa_aberta() -> bool:
	return tipo == "urubu" or tipo in ["galinha", "asa_branca"] and (estado == "fugindo" or voo > 0.05)


# Quanto cada junta gira agora: [x, y, z] em radianos. A quarta medida, quando existe, é quanto ela sobe, em metros.
func pose() -> Dictionary:
	var juntas := {}
	if tipo == "urubu":
		return {"Corpo": [0.0, 0.0, 0.35]}
	var passada := clampf(velocidade / 2.0, 0.0, 1.0)
	for i in 2 if tipo in ["galinha", "asa_branca"] else 4:
		# Patas em diagonal andam juntas: 0 com 3, 1 com 2.
		var giro := sin(fase) * 0.6 * (1.0 if i in [0, 3] else -1.0) * passada
		juntas["Pata%d" % i] = [0.0, giro, 0.0] if tipo == "calango" else [giro, 0.0, 0.0]
	if tipo == "calango":
		juntas.Rabo = [0.0, sin(fase * 0.5) * 0.5 * passada, 0.0]
		# Parado, o calango balança a cabeça para cima e para baixo.
		juntas.Corpo = [-0.18 * maxf(0.0, sin(tempo * 1.3)) * (1.0 - passada) * absf(sin(tempo * 9.0)), 0.0, 0.0]
	elif tipo == "cachorro":
		juntas.Rabo = [0.0, sin(tempo * (16.0 if contente > 0 else 5.0)) * (0.7 if contente > 0 else 0.25), 0.0]
		juntas.Cabeca = [-0.25 if contente > 0 else 0.05 * sin(tempo), 0.0, 0.0]
	elif tipo in ["galinha", "asa_branca"]:
		# Parada, ela bica o chão. Assustada, a asa-branca sobe e a galinha só bate as asas.
		juntas.Cabeca = [1.5 * maxf(0.0, sin(tempo * 1.4)) * absf(sin(tempo * 7.0)) * (1.0 - passada), 0.0, 0.0]
		var asa := 0.9 * sin(tempo * 26.0) if de_asa_aberta() else 0.0
		juntas.Asa0 = [0.0, 0.0, asa]
		juntas.Asa1 = [0.0, 0.0, -asa]
		juntas.Corpo = [0.0, 0.0, 0.0, ALTO * smoothstep(0.0, 1.0, voo)]
	else:
		juntas.Rabo = [0.0, 0.0, sin(tempo * 1.7) * 0.35]
		juntas.Cabeca = [0.0, sin(tempo * 0.6) * 0.5 * (1.0 - passada), 0.0]
	return juntas
