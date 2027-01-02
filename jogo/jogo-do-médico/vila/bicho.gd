extends Node3D
# Os bichos da rua, do terreiro e do mato. O corpo é montado com formas simples,
# e o comportamento é uma máquina de estados: um estado por vez.

const Movimento = preload("res://regras/movimento.gd")
const Habilidades = preload("res://regras/habilidades.gd")
const Bichos = preload("res://regras/bichos.gd")
const Feras = preload("res://regras/feras.gd")
const Despojos = preload("res://regras/despojos.gd")

signal mordeu(quem: Node3D)
signal avisou(quem: Node3D)  # chegou perto de um bicho perigoso
signal maltratado(quem: Node3D)  # levou um golpe do médico, e tem dono
signal caiu(quem: Node3D)  # um bicho do mato perdeu a briga

# Velocidades em metros por segundo. "medo" é a distância que faz fugir.
const JEITOS := {
	"calango": {"andar": 2.6, "correr": 6.5, "medo": 2.4, "passeio": 1.6, "pausa": 3.5},
	"cachorro": {"andar": 1.3, "correr": 4.6, "medo": 0.0, "passeio": 6.0, "pausa": 4.0},
	"gato": {"andar": 0.9, "correr": 5.5, "medo": 2.0, "passeio": 4.0, "pausa": 7.0},
	"galinha": {"andar": 0.7, "correr": 3.6, "medo": 1.5, "passeio": 2.5, "pausa": 2.5},
	"cabra": {"andar": 0.8, "correr": 4.0, "medo": 0.0, "passeio": 3.0, "pausa": 6.0},
	"jumento": {"andar": 0.7, "correr": 3.0, "medo": 0.0, "passeio": 3.0, "pausa": 12.0},
	"caititu": {"andar": 1.1, "correr": 6.0, "medo": 6.0, "passeio": 5.0, "pausa": 4.0},
	"asa_branca": {"andar": 0.4, "correr": 7.0, "medo": 6.0, "passeio": 1.5, "pausa": 3.0},
	"urubu": {"andar": 4.0, "correr": 4.0, "medo": 0.0, "passeio": 0.0, "pausa": 1.0},
	"bode": {"andar": 0.9, "correr": 4.5, "medo": 0.0, "passeio": 4.0, "pausa": 5.0},
	"ovelha": {"andar": 0.7, "correr": 4.0, "medo": 1.6, "passeio": 3.0, "pausa": 7.0},
	"porco": {"andar": 0.7, "correr": 4.2, "medo": 0.0, "passeio": 3.0, "pausa": 6.0},
	"onca": {"andar": 1.2, "correr": 5.4, "medo": 0.0, "passeio": 6.0, "pausa": 8.0},
	"cobra": {"andar": 0.4, "correr": 2.6, "medo": 0.0, "passeio": 1.5, "pausa": 12.0},
	"raposa": {"andar": 1.4, "correr": 6.5, "medo": 7.0, "passeio": 6.0, "pausa": 4.0},
	"tatu": {"andar": 0.6, "correr": 4.0, "medo": 4.0, "passeio": 3.0, "pausa": 4.0},
	"pintada": {"andar": 1.2, "correr": 5.8, "medo": 0.0, "passeio": 6.0, "pausa": 8.0},
	"jacare": {"andar": 0.5, "correr": 4.0, "medo": 0.0, "passeio": 1.5, "pausa": 14.0},
	"teiu": {"andar": 0.9, "correr": 5.0, "medo": 0.0, "passeio": 3.0, "pausa": 5.0},
	"veado": {"andar": 1.2, "correr": 8.5, "medo": 10.0, "passeio": 6.0, "pausa": 5.0},
}
const PASSOS := {"calango": 26.0, "cachorro": 8.0, "gato": 13.0, "galinha": 16.0, "jumento": 3.5, "cabra": 9.0, "caititu": 12.0, "asa_branca": 18.0, "urubu": 0.0,
	"bode": 6.5, "ovelha": 8.0, "porco": 11.0, "onca": 5.0, "cobra": 9.0, "raposa": 10.0, "tatu": 16.0, "veado": 4.5,
	"pintada": 4.6, "jacare": 7.0, "teiu": 12.0}
const ALTO := 5.0  # metros que a asa-branca sobe quando foge
const PERTO_DO_DONO := 1.7
const NADAR := 1.4  # o médico nada a 1,7: o cachorro fica um pouco para trás
const BOIA := 0.3  # metros de água: daqui para o fundo as patas dele não alcançam
const MOLHA := 0.1  # com mais água que isto, ninguém se abaixa para fazer carinho
const BOCA := 1.1  # metros: a distância da mordida
const PACIENCIA := 15.0  # segundos até ele voltar a pensar em atacar
const PERSEGUE := 5.0  # segundos correndo atrás
const DESISTE := 18.0  # metros: de mais longe a fera larga a briga
const CANSA := 45.0  # e com tantos segundos também
const ALEM := 7.0  # metros que ela sai do seu canto quando está brigando
const SUSTO := 4.0  # o gato só foge de quem chega mais rápido que isto

@export_enum("calango", "cachorro", "gato", "galinha", "jumento", "cabra", "caititu", "asa_branca", "urubu", "bode", "ovelha", "porco", "onca", "cobra", "raposa", "tatu", "veado", "pintada", "jacare", "teiu") var tipo := "calango"
@export var cor := Color("7a6a45")

var centro := Vector3.ZERO  # o meio da cidade onde ele mora
var cercado := 0.0  # se for maior que zero, ele não se afasta do centro mais que isto
var medico: CharacterBody3D
var estado := "parado"
var destino := Vector3.ZERO
var falta := 0.0  # segundos até decidir de novo
var velocidade := 0.0
var fase := 0.0
var tempo := randf() * 10.0
var contente := 0.0
var corpo := Node3D.new()
var cabeca := Node3D.new()
var rabo := Node3D.new()
var patas: Array[Node3D] = []
var asas: Array[Node3D] = []
var agua := 0.0  # metros de água onde ele está
var altura := 0.0  # do chão até o meio do corpo, em pé
var sacudindo := 0.0  # segundos que faltam para acabar de se sacudir
var calma := 0.0  # segundos até poder atacar de novo
var vigia := false  # o médico está dentro da distância dele
var aneis: Array[Node3D] = []  # os pedaços da cobra
# A briga de um bicho do mato: ronda, arma o bote, pula e recua. As medidas estão em regras/feras.gd.
var vida := 1
var porte := "comum"  # "mirrado", "comum" ou "grande": regras/feras.gd
var ouviu: Array[String] = []  # os jeitos de conversa que já não deram certo com ele
var brigando := false
var passo := ""  # "ronda", "arma", "bote" ou "recua"
var conta := 0.0  # segundos que faltam para o passo seguinte
var briga_ha := 0.0
var volta := 1.0  # para que lado ela gira
var empurrao := Vector3.ZERO
var de_passagem := false  # veio de fora, e vai embora quando a briga acaba

var voo := 0.0  # de 0 (no chão) a 1 (lá em cima)


func _ready() -> void:
	add_child(corpo)
	match tipo:
		"calango":
			montar_calango()
		"cachorro":
			montar_quadrupede(0.34, 0.12, 0.62, 0.16)
		"gato":
			montar_quadrupede(0.2, 0.075, 0.38, 0.1)
		"jumento":
			montar_quadrupede(0.72, 0.21, 1.15, 0.3)
		"cabra":
			montar_quadrupede(0.42, 0.15, 0.7, 0.18)
		"caititu":
			montar_quadrupede(0.32, 0.15, 0.62, 0.2)
		"bode":
			montar_quadrupede(0.52, 0.15, 0.78, 0.19)
		"ovelha":
			montar_quadrupede(0.48, 0.21, 0.72, 0.16)
		"porco":
			montar_quadrupede(0.34, 0.2, 0.82, 0.22)
		"onca":
			montar_quadrupede(0.52, 0.2, 1.2, 0.27)
		"raposa":
			montar_quadrupede(0.32, 0.09, 0.56, 0.15)
		"veado":
			montar_quadrupede(0.74, 0.13, 0.85, 0.17)
		"tatu":
			montar_quadrupede(0.14, 0.08, 0.34, 0.09)
		"pintada":
			montar_quadrupede(0.54, 0.24, 1.32, 0.32)
		"cobra":
			montar_cobra()
		"teiu":
			montar_calango()
			corpo.scale = Vector3.ONE * 3.6
			corpo.position.y = 0.15
		"jacare":
			montar_jacare()
		"galinha":
			montar_ave(0.17, 0.09, Color("c03a2a"))
		"asa_branca":
			montar_ave(0.1, 0.055, Color("5a4a44"))
			add_to_group("asa_branca")
		"urubu":
			montar_ave(0.0, 0.13, Color("4a3a3a"))
	altura = corpo.position.y
	if Feras.LISTA.has(tipo) or Despojos.FOLEGO.has(tipo):
		porte = Feras.porte_de(String(name))
		scale = Vector3.ONE * float(Feras.PORTES[porte].tamanho)
	vida = folego()
	if Feras.LISTA.has(tipo):
		set_meta("vida_cheia", vida)


func manso() -> bool:
	return tipo in ["cachorro", "gato", "jumento", "bode", "ovelha", "porco"]


# Molhado ele não recebe carinho, e o médico dentro da água não faz.
func quer_carinho() -> bool:
	return manso() and agua <= MOLHA and medico.arredores.fundura(medico.global_position) <= MOLHA


func nadando() -> bool:
	return agua > BOIA


func receber_carinho(quem: CharacterBody3D) -> void:
	estado = "carinho"
	falta = 4.0
	contente = 8.0
	medico = quem


# Alguém assobiou: ele larga o que fazia e vem ver.
func atender(quem: CharacterBody3D) -> void:
	medico = quem
	estado = "andando"
	var volta := global_position - quem.global_position
	volta.y = 0
	destino = na_rua(quem.global_position + volta.normalized() * 1.2)
	falta = 6.0
	contente = 4.0


func amigo() -> bool:
	return String(name) in Partida.amigos


func na_rua(ponto: Vector3) -> Vector3:
	# O cachorro amigo larga a rua dele e vai aonde você for.
	if tipo == "cachorro" and amigo():
		return ponto
	if cercado > 0.0:
		return centro + (ponto - centro).limit_length(cercado + (ALEM if brigando else 0.0))
	return centro + Movimento.dentro_da_rua(ponto - centro)


# --- Decidir -----------------------------------------------------------------

func _process(delta: float) -> void:
	if medico and global_position.distance_to(medico.global_position) > 45.0:
		return  # daqui para longe ele não é desenhado
	tempo += delta
	if tipo == "urubu":
		return planar()
	falta -= delta
	calma -= delta
	contente -= delta
	if tipo == "cachorro" and medico:
		molhar(delta)
	if estado == "caido":
		return
	if brigando:
		brigar(delta)
	else:
		decidir()
	mover(delta)
	animar(delta)


# Só o cachorro amigo entra no açude, atrás do dono. Ao sair, ele se sacode.
func molhar(delta: float) -> void:
	var antes := agua
	agua = medico.arredores.fundura(global_position)
	if antes <= BOIA and nadando():
		Som.tocar("liquido", self, 1.2)
	elif antes > 0.0 and agua == 0.0:
		sacudindo = 1.2
	sacudindo = maxf(0.0, sacudindo - delta)


func decidir() -> void:
	if medico == null or estado == "carinho" and falta > 0:
		return
	var jeito: Dictionary = JEITOS[tipo]
	var ate_ele := medico.global_position - global_position
	ate_ele.y = 0
	var longe := ate_ele.length()
	if Bichos.GUARDA.has(tipo) and vigiar(longe):
		destino = na_rua(medico.global_position)
		return
	var assustou: bool = longe < Habilidades.distancia_do_medo(jeito.medo, Partida.nivel("animais")) and (tipo != "gato" or medico.velocity.length() > SUSTO)
	if assustou:
		if estado != "fugindo" or falta <= 0:
			estado = "fugindo"
			falta = 0.8
			# Foge para o lado oposto, com um desvio sorteado.
			var fuga := -ate_ele.normalized().rotated(Vector3.UP, randf_range(-0.7, 0.7))
			destino = na_rua(global_position + fuga * 5.0)
	elif tipo == "cachorro" and amigo() and longe < 25.0:
		estado = "seguindo" if longe > PERTO_DO_DONO else "parado"
		destino = na_rua(medico.global_position)
		falta = 1.0
	elif falta <= 0:
		if estado == "parado":
			estado = "andando"
			var passeio: Vector3 = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * jeito.passeio
			destino = na_rua(global_position + passeio)
			falta = 6.0
		else:
			estado = "parado"
			falta = randf_range(0.4, 1.0) * jeito.pausa


# Decide se avança. Um sorteio cada vez que o médico entra na distância dele, e não um por quadro:
# senão, em sessenta quadros por segundo, até uma chance de 1% viraria certeza.
func vigiar(longe: float) -> bool:
	if estado == "atacando":
		if longe < BOCA and calma <= 0.0:
			calma = PACIENCIA
			mordeu.emit(self)
			fugir(1.5)
		elif falta <= 0.0 or longe > 14.0:
			estado = "parado"
			calma = PACIENCIA
		return estado == "atacando"
	var perto: bool = longe < Bichos.GUARDA[tipo]
	if perto and not vigia and pode_atacar():
		if tipo in ["onca", "cobra", "pintada", "jacare"]:
			avisou.emit(self)
		if Bichos.avanca(Partida, String(name), tipo):
			if Feras.LISTA.has(tipo):
				encarar()
				return true
			estado = "atacando"
			falta = PERSEGUE
	# A folga de um metro impede que ele sorteie de novo a cada passo em cima da linha.
	vigia = longe < Bichos.GUARDA[tipo] + 1.0 if vigia else perto
	return estado == "atacando"


# "valentoes_ligados" é a mesma chave que os testes usam para a rua ficar em paz.
func pode_atacar() -> bool:
	if not Partida.valentoes_ligados or calma > 0.0 or amigo() or not medico.ativo:
		return false
	if medico.cavalo and not tipo in ["onca", "pintada"] or medico.nadando:
		return false
	return Bichos.amizade(Partida, String(name)) < Bichos.AMIGO


# --- A briga dos bichos do mato ----------------------------------------------

func folego() -> int:
	return Feras.ficha(tipo, porte).vida if Feras.LISTA.has(tipo) else Despojos.FOLEGO.get(tipo, 1)


# Dá para acertar este bicho agora? Quem voa está alto demais.
func apanha() -> bool:
	return visible and tipo != "urubu" and voo < 0.3 and not estado in ["caido", "carinho"]


func ate_o_medico() -> Vector3:
	var ate := medico.global_position - global_position
	ate.y = 0
	return ate


# Os mesmos argumentos de vila/gente.gd. Devolve se o golpe pegou.
func apanhar(com: Vector3, dano := 1, _fura := false, _de: Node3D = null) -> bool:
	if not apanha() or medico == null:
		return false
	empurrao = com * 0.8
	if Bichos.manso(tipo):
		maltratado.emit(self)  # o susto, a queixa e a fuga são de vila/perigo.gd
		return true
	Som.tocar("golpe", self)
	if not Feras.LISTA.has(tipo) and not Despojos.FOLEGO.has(tipo):
		fugir(4.0)
		return true
	vida -= dano
	if vida <= 0:
		cair()
	elif not Feras.LISTA.has(tipo):  # veado, raposa e tatu não revidam
		fugir(4.0)
	elif vida <= Feras.ficha(tipo, porte).larga:
		largar(6.0)
	else:
		if not brigando:
			encarar()
		recuar(0.8)
	return true


func encarar() -> void:
	brigando = true
	ouviu.clear()
	briga_ha = 0.0
	volta = [-1.0, 1.0].pick_random()
	rondar()


func rondar() -> void:
	var espera: Vector2 = Feras.ficha(tipo, porte).espera
	estado = "atacando"
	passo = "ronda"
	conta = randf_range(espera.x, espera.y)


func recuar(segundos: float) -> void:
	estado = "fugindo"
	passo = "recua"
	conta = segundos


# A guarda em cima da hora deixa a fera zonza, como deixa gente.
func ficar_tonto(segundos: float) -> void:
	if brigando:
		recuar(segundos + 0.6)


# Desiste e corre. A paciência dela volta depois, a coragem é que demora.
func largar(segundos: float) -> void:
	brigando = false
	passo = ""
	fugir(segundos)
	calma = PACIENCIA * 3.0


func cair() -> void:
	brigando = false
	estado = "caido"
	passo = ""
	velocidade = 0.0
	corpo.rotation = Vector3(0, 0, 1.45)
	corpo.position.y = altura * 0.35
	caiu.emit(self)


func levantar() -> void:
	vida = folego()
	corpo.rotation = Vector3.ZERO
	corpo.position.y = altura
	largar(6.0)


# Um passo de cada vez, sempre na mesma ordem. É a ordem que deixa o jogador aprender a hora de se defender.
func brigar(delta: float) -> void:
	var ficha := Feras.ficha(tipo, porte)
	var ate := ate_o_medico()
	conta -= delta
	briga_ha += delta
	if ate.length() > DESISTE or briga_ha > CANSA or medico.nadando and tipo != "jacare":
		largar(3.0)
		return
	match passo:
		"ronda":
			# Um ponto do círculo em volta do médico, sempre um pouco adiante de onde ela já está.
			var raio := -ate.normalized().rotated(Vector3.UP, volta * 0.6) * float(ficha.ronda)
			destino = na_rua(medico.global_position + raio)
			if conta <= 0.0 and medico.ativo and ate.length() < float(ficha.ronda) + 1.2:
				passo = "arma"
				conta = ficha.arma
				avisou.emit(self)
		"arma":
			destino = global_position
			if conta <= 0.0:
				passo = "bote"
				conta = 0.5
				# Mira onde o médico está agora. Quem sai do lugar na hora certa vê a onça passar.
				destino = na_rua(medico.global_position + ate.normalized() * 1.2)
		"bote":
			if ate.length() < BOCA:
				mordeu.emit(self)
				if passo == "bote":  # aparado, ele já saiu tonto por ficar_tonto()
					recuar(1.0)
			elif conta <= 0.0:
				recuar(1.2)  # errou: é a hora de bater
		"recua":
			destino = na_rua(global_position - ate.normalized() * 3.0)
			if conta <= 0.0:
				rondar()


func rapidez_da_fera() -> float:
	var ficha: Dictionary = Feras.LISTA[tipo]
	match passo:
		"arma":
			return 0.0
		"bote":
			return ficha.bote
		"recua":
			return JEITOS[tipo].correr * 0.5
	return JEITOS[tipo].correr if ate_o_medico().length() > float(ficha.ronda) + 1.5 else JEITOS[tipo].correr * 0.4


func fugir(segundos: float) -> void:
	estado = "fugindo"
	falta = segundos
	calma = maxf(calma, PACIENCIA)
	var longe := global_position - medico.global_position
	longe.y = 0
	destino = na_rua(global_position + longe.normalized().rotated(Vector3.UP, randf_range(-0.5, 0.5)) * 7.0)


func mover(delta: float) -> void:
	var jeito: Dictionary = JEITOS[tipo]
	var caminho := destino - global_position
	caminho.y = 0
	var quer := 0.0
	if estado in ["fugindo", "atacando"] or estado == "seguindo" and caminho.length() > 4.0:
		quer = jeito.correr
	elif estado == "andando" or estado == "seguindo":
		quer = jeito.andar if caminho.length() < 2.5 else jeito.andar * 2.0
	if brigando:
		quer = rapidez_da_fera()
	if empurrao.length() > 0.05:
		global_position = na_rua(global_position + empurrao * delta)
		empurrao = empurrao.move_toward(Vector3.ZERO, 14.0 * delta)
	if nadando():
		quer = minf(quer, NADAR)
	if caminho.length() < 0.1:
		quer = 0.0
		if estado == "andando":
			falta = 0.0
	velocidade = move_toward(velocidade, quer, (60.0 if passo == "bote" else 14.0) * delta)
	if velocidade > 0.01 and caminho.length() > 0.02:
		# minf: nunca passa do ponto.
		global_position += caminho.normalized() * minf(velocidade * delta, caminho.length())
		global_position = na_rua(global_position)
		var rumo := ate_o_medico() if brigando and passo != "bote" else caminho  # rondando, ela não tira o olho
		rotation.y = lerp_angle(rotation.y, Movimento.giro_para(rumo), Movimento.suavizar(10.0, delta))
	elif estado == "carinho":
		rotation.y = lerp_angle(rotation.y, Movimento.giro_para(medico.global_position - global_position),
			Movimento.suavizar(6.0, delta))


# O urubu não bate asa: sobe na coluna de ar quente e gira nela. Onze segundos por volta.
func planar() -> void:
	var angulo := tempo * TAU / 11.0
	position = centro + Vector3(cos(angulo) * cercado, 13.0 + cercado * 0.4 + sin(tempo * 0.3), sin(angulo) * cercado)
	rotation = Vector3(0, -angulo, 0.35)


# --- Corpo -------------------------------------------------------------------

func animar(delta: float) -> void:
	# Bicho pequeno dá mais passos por metro.
	fase += velocidade * delta * PASSOS[tipo]
	var passada := clampf(velocidade / 2.0, 0.0, 1.0)
	for i in patas.size():
		# Patas em diagonal andam juntas: 0 com 3, 1 com 2.
		var lado := 1.0 if i in [0, 3] else -1.0
		if tipo in ["calango", "teiu"]:
			patas[i].rotation.y = sin(fase) * 0.6 * lado * passada
		else:
			patas[i].rotation.x = sin(fase) * 0.6 * lado * passada
	if Feras.LISTA.has(tipo):
		# Abaixada, ela vai pular. No pulo, estica.
		var baixo := {"arma": 0.62, "bote": 1.12}.get(passo, 1.0) as float
		corpo.position.y = lerpf(corpo.position.y, altura * baixo, minf(delta * 14.0, 1.0))
		corpo.rotation.x = lerpf(corpo.rotation.x, {"arma": 0.12, "bote": -0.22}.get(passo, 0.0), minf(delta * 14.0, 1.0))
	if tipo == "cobra":
		# Cada anel repete o que o da frente fez um pouco antes: é isso que faz a onda correr pelo corpo.
		for i in aneis.size():
			aneis[i].position.x = 0.09 * sin(fase + tempo * 0.8 - i * 0.75)
		cabeca.position.y = lerpf(cabeca.position.y, 0.3 if vigia else 0.05, minf(delta * 6.0, 1.0))
	elif tipo in ["teiu", "jacare"]:
		rabo.rotation.y = sin(fase * 0.5 + tempo) * (0.15 + 0.4 * passada)
	elif tipo == "calango":
		rabo.rotation.y = sin(fase * 0.5) * 0.5 * passada
		# Parado, o calango balança a cabeça para cima e para baixo.
		var aceno := maxf(0.0, sin(tempo * 1.3)) * (1.0 - passada)
		corpo.rotation.x = -0.18 * aceno * absf(sin(tempo * 9.0))
	elif tipo == "cachorro":
		rabo.rotation.y = sin(tempo * (16.0 if contente > 0 else 5.0)) * (0.7 if contente > 0 else 0.25)
		cabeca.rotation.x = -0.25 if contente > 0 else 0.05 * sin(tempo)
		nadar_ou_andar()
	elif tipo in ["galinha", "asa_branca"]:
		# Parada, ela bica o chão. Assustada, a asa-branca sobe e a galinha só bate as asas.
		cabeca.rotation.x = 1.5 * maxf(0.0, sin(tempo * 1.4)) * absf(sin(tempo * 7.0)) * (1.0 - passada)
		var foge := estado == "fugindo"
		if tipo == "asa_branca":
			voo = move_toward(voo, 1.0 if foge else 0.0, delta * (0.8 if foge else 0.25))
			corpo.position.y = 0.1 + ALTO * smoothstep(0.0, 1.0, voo)
		for i in asas.size():
			var aberta := foge or voo > 0.05
			asas[i].rotation.z = (0.9 * sin(tempo * 26.0) if aberta else -1.35) * (1.0 if i == 0 else -1.0)
			asas[i].scale.x = 1.0 if aberta else 0.45  # dobrada, a asa cabe ao lado do corpo
	else:
		rabo.rotation.z = sin(tempo * 1.7) * 0.35
		cabeca.rotation.y = sin(tempo * 0.6) * 0.5 * (1.0 - passada)


# O chão continua plano: quem desce é o corpo, até boiar com o lombo e a cabeça de fora.
func nadar_ou_andar() -> void:
	corpo.position.y = altura - minf(agua, BOIA)
	corpo.rotation.x = -0.2 if nadando() else 0.0  # nada de focinho para cima
	corpo.rotation.z = 0.3 * sin(tempo * 45.0) * minf(sacudindo, 1.0)
	if nadando():
		corpo.position.y += 0.02 * sin(tempo * 3.0)
		# As patas remam mesmo quando ele não sai do lugar.
		for i in patas.size():
			patas[i].rotation.x = 0.8 * sin(tempo * 9.0 + (0.0 if i in [0, 3] else PI))


func peca(forma: Mesh, tinta: Color, lugar: Vector3, graus := Vector3.ZERO, pai: Node3D = corpo) -> void:
	var nova := MeshInstance3D.new()
	nova.mesh = forma
	var material := StandardMaterial3D.new()
	material.albedo_color = tinta
	material.roughness = 0.9
	nova.material_override = material
	nova.position = lugar
	nova.rotation_degrees = graus
	# A mesma conta do mapa: some quando ficaria com menos de 4 pontos na tela. Olho de cachorro, só de perto.
	nova.visibility_range_end = clampf(141.0 * forma.get_aabb().size.length(), 8.0, 15.0 if tipo == "calango" else 45.0)
	if tipo in ["calango", "galinha", "asa_branca", "urubu"]:
		nova.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(nova)


static func bola(raio: float) -> SphereMesh:
	var forma := SphereMesh.new()
	forma.radius = raio
	forma.height = raio * 2
	forma.radial_segments = 12
	forma.rings = 6
	return forma


static func capsula(raio: float, altura: float) -> CapsuleMesh:
	var forma := CapsuleMesh.new()
	forma.radius = raio
	forma.height = altura
	forma.radial_segments = 10
	forma.rings = 3
	return forma


static func cone(raio: float, altura: float) -> CylinderMesh:
	var forma := CylinderMesh.new()
	forma.top_radius = 0.0
	forma.bottom_radius = raio
	forma.height = altura
	forma.radial_segments = 8
	return forma


# A frente é +Z, como nas pessoas.
func montar_calango() -> void:
	corpo.position.y = 0.045
	peca(capsula(0.035, 0.2), cor, Vector3.ZERO, Vector3(90, 0, 0))
	peca(capsula(0.012, 0.19), cor.lightened(0.35), Vector3(0, 0.027, 0), Vector3(90, 0, 0))
	cabeca.position = Vector3(0, 0.012, 0.12)
	corpo.add_child(cabeca)
	peca(capsula(0.026, 0.085), cor.darkened(0.1), Vector3(0, 0, 0.02), Vector3(90, 0, 0), cabeca)
	for lado: float in [1.0, -1.0]:
		peca(bola(0.008), Color.BLACK, Vector3(0.02 * lado, 0.014, 0.03), Vector3.ZERO, cabeca)
	rabo.position = Vector3(0, 0, -0.09)
	corpo.add_child(rabo)
	peca(cone(0.026, 0.26), cor.darkened(0.15), Vector3(0, 0, -0.13), Vector3(-90, 0, 0), rabo)
	for z: float in [0.07, -0.06]:
		for lado: float in [1.0, -1.0]:
			var pata := Node3D.new()
			pata.position = Vector3(0.03 * lado, -0.01, z)
			corpo.add_child(pata)
			patas.append(pata)
			peca(capsula(0.009, 0.08), cor, Vector3(0.035 * lado, -0.012, 0), Vector3(0, 0, 65 * lado), pata)


func montar_quadrupede(altura: float, grossura: float, comprimento: float, craneo: float) -> void:
	var gato := tipo in ["gato", "onca", "pintada", "raposa"]  # orelha em pé, focinho curto e rabo comprido
	corpo.position.y = altura
	peca(capsula(grossura, comprimento), cor, Vector3.ZERO, Vector3(90, 0, 0))
	cabeca.position = Vector3(0, grossura * 1.3, comprimento * 0.55)
	corpo.add_child(cabeca)
	peca(bola(craneo * 0.62), cor, Vector3.ZERO, Vector3.ZERO, cabeca)
	peca(capsula(craneo * 0.28, craneo * (0.8 if gato else 1.3)), cor.lightened(0.12),
		Vector3(0, -craneo * 0.18, craneo * 0.6), Vector3(90, 0, 0), cabeca)
	peca(bola(craneo * 0.13), Color.BLACK, Vector3(0, -craneo * 0.1, craneo * (0.98 if gato else 1.25)), Vector3.ZERO, cabeca)
	for lado: float in [1.0, -1.0]:
		peca(bola(craneo * 0.09), Color.BLACK, Vector3(craneo * 0.27 * lado, craneo * 0.18, craneo * 0.52), Vector3.ZERO, cabeca)
		if gato:
			peca(cone(craneo * 0.22, craneo * 0.45), cor.darkened(0.15), Vector3(craneo * 0.33 * lado, craneo * 0.65, 0), Vector3.ZERO, cabeca)
		elif tipo == "cachorro":
			peca(capsula(craneo * 0.17, craneo * 0.75), cor.darkened(0.3), Vector3(craneo * 0.6 * lado, 0, -craneo * 0.05), Vector3(0, 0, 14 * lado), cabeca)
	detalhes(grossura, comprimento, craneo)
	rabo.position = Vector3(0, grossura * 0.5, -comprimento * 0.45)
	corpo.add_child(rabo)
	if tipo == "jumento":
		# Orelha comprida em pé e a cruz escura no lombo, que todo jumento nordestino tem.
		peca(capsula(grossura * 0.62, 0.62), cor, Vector3(0, -0.2, -0.2), Vector3(42, 0, 0), cabeca)
		for lado: float in [1.0, -1.0]:
			peca(capsula(0.045, 0.34), cor.darkened(0.25), Vector3(0.1 * lado, 0.28, -0.04), Vector3(0, 0, -14 * lado), cabeca)
		peca(capsula(0.03, 0.9), cor.darkened(0.55), Vector3(0, grossura * 0.93, 0), Vector3(90, 0, 0))
		peca(capsula(0.03, 0.4), cor.darkened(0.55), Vector3(0, grossura * 0.93, 0.25), Vector3(0, 0, 90))
	elif tipo == "cabra":
		# Chifre para trás, barbicha e o rabo curto de pé.
		rabo.scale = Vector3.ONE * 0.35
		peca(capsula(0.07, 0.3), cor, Vector3(0, -0.1, -0.1), Vector3(40, 0, 0), cabeca)
		peca(cone(0.02, 0.09), cor.darkened(0.35), Vector3(0, -0.12, 0.13), Vector3(180, 0, 0), cabeca)
		for lado: float in [1.0, -1.0]:
			peca(cone(0.022, 0.17), Color("5a5046"), Vector3(0.045 * lado, 0.14, -0.05), Vector3(-35, 0, -10 * lado), cabeca)
			peca(capsula(0.025, 0.13), cor.darkened(0.2), Vector3(0.11 * lado, 0.02, -0.02), Vector3(0, 0, 65 * lado), cabeca)
	elif tipo == "caititu":
		# O colar de pelo claro no pescoço dá o outro nome dele: porco-do-mato-de-coleira.
		rabo.scale = Vector3.ONE * 0.25
		peca(capsula(grossura * 1.04, grossura * 2.3), Color("cfc6b0"), Vector3(0, 0.02, comprimento * 0.3), Vector3(35, 0, 0))
	var tamanho := comprimento * (0.85 if gato else 0.5)
	var inclinado := Vector3(-20 if gato else -45, 0, 0)
	if tipo in ["onca", "pintada", "raposa", "tatu", "porco"]:
		# Rabo caído. O da raposa é uma escova, com a ponta escura.
		var cheio := 0.55 if tipo == "raposa" else 0.3
		peca(capsula(grossura * cheio, tamanho), cor, Vector3(0, -tamanho * 0.28, -tamanho * 0.36), Vector3(52, 0, 0), rabo)
		peca(bola(grossura * cheio * 1.05), cor.darkened(0.6), Vector3(0, -tamanho * 0.52, -tamanho * 0.68), Vector3.ZERO, rabo)
	else:
		peca(capsula(grossura * 0.24, tamanho), cor, Vector3(0, tamanho * 0.4, -tamanho * (0.15 if gato else 0.35)), inclinado, rabo)
	for z: float in [0.32, -0.32]:
		for lado: float in [1.0, -1.0]:
			var pata := Node3D.new()
			pata.position = Vector3(grossura * 0.6 * lado, 0, comprimento * z)
			corpo.add_child(pata)
			patas.append(pata)
			peca(capsula(grossura * 0.3, altura), cor.darkened(0.08), Vector3(0, -altura * 0.5, 0), Vector3.ZERO, pata)


# O que faz de um corpo de quatro patas um bode, uma ovelha, um porco, um tatu ou um veado.
func detalhes(grossura: float, comprimento: float, craneo: float) -> void:
	if tipo in ["bode", "ovelha", "porco", "veado", "tatu"]:
		for lado: float in [1.0, -1.0]:
			peca(cone(craneo * 0.2, craneo * (1.0 if tipo == "tatu" else 0.75)), cor.darkened(0.2), Vector3(craneo * 0.5 * lado, craneo * 0.45, -craneo * 0.1), Vector3(0, 0, -55 * lado), cabeca)
	match tipo:
		"pintada":
			peca(bola(craneo * 0.32), Color("f4ead2"), Vector3(0, -craneo * 0.25, craneo * 0.62), Vector3.ZERO, cabeca)
			peca(bola(grossura * 1.12), cor, Vector3(0, 0.03, comprimento * 0.28))
			peca(capsula(grossura * 0.86, comprimento * 0.8), cor.lightened(0.45), Vector3(0, -grossura * 0.24, 0), Vector3(90, 0, 0))
			# As pintas dão a volta no lombo: um ângulo por coluna, e as fileiras desencontradas.
			for i in 6:
				for j in 5:
					var giro := (j - 2) * 0.55 + (0.27 if i % 2 else 0.0)
					var raio := grossura * (1.0 if i > 3 else 0.88)
					peca(bola(0.035), Color("2a1c12"), Vector3(sin(giro) * raio, cos(giro) * raio, comprimento * (i * 0.15 - 0.4)))
		"onca":  # focinho branco, ombro alto e barriga clara
			peca(bola(craneo * 0.3), Color("efe2cc"), Vector3(0, -craneo * 0.25, craneo * 0.62), Vector3.ZERO, cabeca)
			peca(bola(grossura * 1.12), cor.darkened(0.06), Vector3(0, 0.03, comprimento * 0.28))
			peca(capsula(grossura * 0.86, comprimento * 0.8), cor.lightened(0.35), Vector3(0, -grossura * 0.24, 0), Vector3(90, 0, 0))
		"bode":
			for lado: float in [1.0, -1.0]:
				peca(cone(craneo * 0.17, craneo * 1.5), Color("4a4036"), Vector3(craneo * 0.25 * lado, craneo * 0.95, -craneo * 0.35), Vector3(-40, 0, -12 * lado), cabeca)
			peca(cone(craneo * 0.16, craneo * 0.7), cor.darkened(0.3), Vector3(0, -craneo * 0.75, craneo * 0.75), Vector3(180, 0, 0), cabeca)
		"ovelha":
			for i in 5:  # a lã é feita de bolas
				peca(bola(grossura * 1.12), cor, Vector3(0.05 * (i % 2) - 0.025, grossura * 0.12, comprimento * (0.3 - 0.15 * i)))
		"porco":
			peca(capsula(craneo * 0.26, craneo * 0.62), Color("d79a8c"), Vector3(0, -craneo * 0.16, craneo * 1.15), Vector3(90, 0, 0), cabeca)
			rabo.scale = Vector3.ONE * 0.4
		"tatu":
			for i in 5:  # as cintas da casca
				var cinta := grossura * (1.6 - 0.22 * absf(i - 2.0))
				peca(bola(cinta), cor if i % 2 == 0 else cor.darkened(0.2), Vector3(0, grossura * 0.25, comprimento * (0.3 - 0.15 * i)))
		"veado":
			peca(capsula(grossura * 0.55, 0.42), cor, Vector3(0, -0.16, -0.1), Vector3(35, 0, 0), cabeca)
			for lado: float in [1.0, -1.0]:
				peca(cone(0.018, 0.2), Color("5a4636"), Vector3(0.05 * lado, 0.17, -0.02), Vector3(-15, 0, -10 * lado), cabeca)
			rabo.scale = Vector3.ONE * 0.3


# Baixo, comprido e cascudo: o corpo achatado, a boca de tábua e a serra do lombo ao rabo.
func montar_jacare() -> void:
	corpo.position.y = 0.2
	peca(capsula(0.19, 1.15), cor, Vector3.ZERO, Vector3(90, 0, 0))
	peca(capsula(0.16, 1.0), Color("cbbd86"), Vector3(0, -0.06, 0), Vector3(90, 0, 0))
	cabeca.position = Vector3(0, 0.02, 0.62)
	corpo.add_child(cabeca)
	peca(bola(0.15), cor, Vector3.ZERO, Vector3.ZERO, cabeca)
	for y: float in [0.03, -0.045]:  # as duas metades da boca
		var tabua := BoxMesh.new()
		tabua.size = Vector3(0.17, 0.06, 0.42)
		peca(tabua, cor.darkened(0.1) if y > 0 else Color("cbbd86"), Vector3(0, y, 0.27), Vector3.ZERO, cabeca)
	for lado: float in [1.0, -1.0]:
		peca(bola(0.045), cor.lightened(0.1), Vector3(0.075 * lado, 0.13, 0.05), Vector3.ZERO, cabeca)
		peca(bola(0.02), Color("d8b030"), Vector3(0.085 * lado, 0.14, 0.085), Vector3.ZERO, cabeca)
		for i in 5:
			peca(cone(0.012, 0.04), Color("efe8d8"), Vector3(0.082 * lado, -0.005, 0.14 + 0.07 * i), Vector3(180, 0, 0), cabeca)
	rabo.position = Vector3(0, 0, -0.6)
	corpo.add_child(rabo)
	peca(cone(0.16, 1.1), cor.darkened(0.1), Vector3(0, 0, -0.5), Vector3(-90, 0, 0), rabo)
	for i in 12:
		var no_rabo := i > 6
		peca(cone(0.04, 0.09), cor.darkened(0.35), Vector3(0, 0.19 - (0.022 * (i - 6) if no_rabo else 0.0), (-0.12 * (i - 6) if no_rabo else 0.42 - 0.15 * i)), Vector3.ZERO, rabo if no_rabo else corpo)
	for z: float in [0.38, -0.4]:
		for lado: float in [1.0, -1.0]:
			var pata := Node3D.new()
			pata.position = Vector3(0.17 * lado, -0.02, z)
			corpo.add_child(pata)
			patas.append(pata)
			peca(capsula(0.05, 0.24), cor.darkened(0.08), Vector3(0.05 * lado, -0.08, 0), Vector3(0, 0, 35 * lado), pata)


# Catorze anéis em fila, uma cabeça de seta e o chocalho na ponta.
func montar_cobra() -> void:
	for i in 14:
		var anel := Node3D.new()
		anel.position = Vector3(0, 0.05, 0.5 - 0.085 * i)
		corpo.add_child(anel)
		aneis.append(anel)
		peca(bola(0.055 - 0.0022 * i), cor if i % 3 else cor.darkened(0.45), Vector3.ZERO, Vector3.ZERO, anel)
	cabeca.position = Vector3(0, 0.05, 0.58)
	corpo.add_child(cabeca)
	peca(capsula(0.045, 0.16), cor.darkened(0.15), Vector3(0, 0.01, 0.03), Vector3(90, 0, 0), cabeca)
	for lado: float in [1.0, -1.0]:
		peca(bola(0.011), Color.BLACK, Vector3(0.036 * lado, 0.035, 0.06), Vector3.ZERO, cabeca)
	for i in 3:
		peca(bola(0.024 - 0.004 * i), Color("d8c79a"), Vector3(0, 0.03, -0.05 - 0.035 * i), Vector3.ZERO, aneis[13])


# Galinha, asa-branca e urubu são a mesma ave, com medidas e cores diferentes.
func montar_ave(perna: float, grossura: float, rosto: Color) -> void:
	corpo.position.y = perna + grossura
	peca(capsula(grossura, grossura * 3.0), cor, Vector3.ZERO, Vector3(72, 0, 0))
	cabeca.position = Vector3(0, grossura * 1.1, grossura * 1.3)
	corpo.add_child(cabeca)
	peca(capsula(grossura * 0.45, grossura * 1.9), cor if tipo != "urubu" else rosto, Vector3(0, grossura * 0.3, 0), Vector3(15, 0, 0), cabeca)
	peca(cone(grossura * 0.2, grossura * 0.7), Color("c9a040"), Vector3(0, grossura * 0.8, grossura * 0.75), Vector3(90, 0, 0), cabeca)
	if tipo == "galinha":
		peca(bola(grossura * 0.3), rosto, Vector3(0, grossura * 1.4, grossura * 0.2), Vector3.ZERO, cabeca)
	peca(cone(grossura * 0.75, grossura * 2.2), cor.darkened(0.3), Vector3(0, grossura * 0.5, -grossura * 1.7), Vector3(-60 if tipo == "galinha" else -95, 0, 0))
	var envergadura := grossura * (6.5 if tipo == "urubu" else 3.2)
	for lado: float in [1.0, -1.0]:
		var asa := Node3D.new()
		asa.position = Vector3(grossura * 0.7 * lado, grossura * 0.4, 0)
		corpo.add_child(asa)
		asas.append(asa)
		var pena := BoxMesh.new()
		pena.size = Vector3(envergadura, grossura * 0.15, grossura * 1.9)
		# Na asa-branca, a faixa clara só aparece de asa aberta. É dela que vem o nome.
		peca(pena, Color("f2efe6") if tipo == "asa_branca" else cor.darkened(0.15), Vector3(envergadura * 0.5 * lado, 0, -grossura * 0.2), Vector3.ZERO, asa)
		if perna > 0:
			var pata := Node3D.new()
			pata.position = Vector3(grossura * 0.45 * lado, -grossura * 0.6, 0)
			corpo.add_child(pata)
			patas.append(pata)
			peca(capsula(grossura * 0.12, perna), Color("c9a040"), Vector3(0, -perna * 0.5, 0), Vector3.ZERO, pata)
