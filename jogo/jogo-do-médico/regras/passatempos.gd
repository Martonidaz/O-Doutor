extends RefCounted
# Os passatempos de rua: a queda de braço, a malha, o badoque, o coco, as adivinhas e as argolinhas a cavalo.
# Aqui só há contas: quem espera em cada lugar, a física de cada jogo e quantos pontos o rival faz.
# O dinheiro é o das mesas (regras/mesas.gd), as frases estão em textos/passatempos.json e as telas, em telas/.

# "descuido" é a chance de o rival errar, de 0 a 1. "giro" é para onde ele olha, em quartos de volta.
const LISTA := {
	"queda": {"jogo": "queda", "cidade": 0, "onde": Vector3(33, 0, 19.5), "giro": 1.0, "descuido": 0.35, "apostas": [2, 5]},
	"malha": {"jogo": "malha", "cidade": 0, "onde": Vector3(-32.5, 0, 31.5), "giro": 1.0, "descuido": 0.4, "apostas": [2, 5]},
	"badoque": {"jogo": "badoque", "cidade": 0, "onde": Vector3(33, 0, -24.5), "giro": -1.0, "descuido": 0.45, "apostas": [1, 3]},
	"adivinhas": {"jogo": "adivinhas", "cidade": 0, "onde": Vector3(-11, 0, -9), "giro": 1.0, "descuido": 0.4, "apostas": [1, 3]},
	"argolinhas": {"jogo": "argolinhas", "cidade": 1, "onde": Vector3(5.6, 0, 55.5), "giro": -1.0, "descuido": 0.4, "apostas": [5, 10]},
	"coco": {"jogo": "coco", "cidade": 1, "onde": Vector3(12, 0, 136), "giro": -1.0, "descuido": 0.3, "apostas": [2, 5]},
	"queda_da_mina": {"jogo": "queda", "cidade": 2, "onde": Vector3(12, 0, 271.5), "giro": -1.0, "descuido": 0.12, "apostas": [10, 20]},
	"coco_da_barra": {"jogo": "coco", "cidade": 3, "onde": Vector3(12, 0, 418.5), "giro": -1.0, "descuido": 0.15, "apostas": [5, 10]},
}
const G := 9.8  # metros por segundo ao quadrado: quanto a Terra apressa o que cai


# Quantas vezes o rival acerta em "tentativas", se erra uma parte delas igual a "descuido".
# É a distribuição binomial feita à mão: cada tentativa é uma moeda torta, e soma-se quantas deram cara.
# A média é tentativas x (1 - descuido).
static func acertos(tentativas: int, descuido: float, dado: RandomNumberGenerator) -> int:
	var certos := 0
	for i in tentativas:
		certos += int(dado.randf() >= descuido)
	return certos


# Quem fez mais ponto: 1 é o doutor, -1 o rival, 0 empate.
static func quem_ganhou(meus: float, dele: float) -> int:
	return int(meus > dele) - int(meus < dele)


# --- Queda de braço ----------------------------------------------------------

# A mão vai de -1 (a sua na mesa) a 1 (a dele). O ponteiro balança de -1 a 1, e o meio é a hora boa.
const EMPURRAO := 0.26
const PESO_DO_RIVAL := 0.085  # quanto ele empurra por segundo
const ARRANCO := 2.6  # no arranco, ele empurra estas vezes mais
const ENTRE_ARRANCOS := 5.0  # segundos
const DURA_O_ARRANCO := 1.4


# Apertar no meio vale o empurrão inteiro; a meio caminho da ponta não vale nada; na ponta, faz perder.
static func empurrao(ponteiro: float, vigor: int) -> float:
	return EMPURRAO * (1.0 + 0.06 * (vigor - 1)) * (1.0 - 2.0 * absf(ponteiro))


static func no_arranco(tempo: float) -> bool:
	return tempo - floorf(tempo / ENTRE_ARRANCOS) * ENTRE_ARRANCOS > ENTRE_ARRANCOS - DURA_O_ARRANCO


static func forca_do_rival(tempo: float, descuido: float) -> float:
	return PESO_DO_RIVAL * (1.5 - descuido) * (ARRANCO if no_arranco(tempo) else 1.0)


# --- Malha -------------------------------------------------------------------

# O disco de ferro corre no chão batido até o atrito gastar a velocidade.
# Energia do começo = trabalho do atrito: m v² / 2 = μ m g d. A massa some dos dois lados, e sobra d = v² / (2 μ g).
const ATRITO := 0.45
const PINO := 11.0  # metros do risco até o pino
const FORCA_MAXIMA := 12.5  # metros por segundo
const NO_PINO := 0.22  # metros: daqui para perto o disco derruba o pino
const DISCOS := 3  # por jogador, em cada mão
const ESPALHA := 0.9  # metros: o erro comum de um rival que se descuida sempre


static func corrida_do_disco(velocidade: float) -> float:
	return velocidade * velocidade / (2.0 * ATRITO * G)


static func velocidade_para(distancia: float) -> float:
	return sqrt(2.0 * ATRITO * G * distancia)


# Onde o disco para, com o risco no zero: x é para o lado e y é para a frente.
static func onde_para(angulo: float, velocidade: float) -> Vector2:
	return Vector2(sin(angulo), cos(angulo)) * corrida_do_disco(velocidade)


# O rival mira o pino e erra para todo lado. randfn sorteia na curva do sino: erro pequeno é comum, erro grande é raro.
static func disco_do_rival(descuido: float, dado: RandomNumberGenerator) -> Vector2:
	var erro := 0.25 + ESPALHA * descuido
	return Vector2(dado.randfn(0.0, erro), PINO + dado.randfn(0.0, erro))


# Dois pontos por pino derrubado e um para o disco mais perto dele.
static func pontos_da_malha(meus: Array, dele: Array) -> Array[int]:
	var conta: Array[int] = [0, 0]
	var perto := [INF, INF]
	var lados := [meus, dele]
	for i in 2:
		for disco: Vector2 in lados[i]:
			var metros := disco.distance_to(Vector2(0, PINO))
			perto[i] = minf(perto[i], metros)
			conta[i] += 2 * int(metros <= NO_PINO)
	if perto[0] != perto[1]:
		conta[0 if perto[0] < perto[1] else 1] += 1
	return conta


# --- Badoque -----------------------------------------------------------------

# O badoque é um arco que joga bolinha de barro. Ela sai reta e cai pelo caminho: quem mira no alvo acerta embaixo.
const PELOTA := 26.0  # metros por segundo
const PELOTAS := 10
# Cada cabaça: a quantos metros está, o raio dela, quanto vale, quanto balança e com que pressa.
const CABACAS: Array[Dictionary] = [
	{"longe": 9.0, "x": -2.2, "y": 1.9, "raio": 0.34, "vale": 1, "balanca": 0.5, "pressa": 1.1},
	{"longe": 9.0, "x": 1.9, "y": 1.5, "raio": 0.3, "vale": 1, "balanca": 0.7, "pressa": 0.9},
	{"longe": 14.0, "x": -0.6, "y": 2.4, "raio": 0.3, "vale": 2, "balanca": 1.3, "pressa": 1.0},
	{"longe": 14.0, "x": 3.2, "y": 2.8, "raio": 0.28, "vale": 2, "balanca": 1.0, "pressa": 1.3},
	{"longe": 20.0, "x": -3.0, "y": 3.3, "raio": 0.28, "vale": 4, "balanca": 1.8, "pressa": 0.8},
]


static func tempo_de_voo(metros: float) -> float:
	return metros / PELOTA


# Queda livre: g t² / 2.
static func queda(metros: float) -> float:
	return G * pow(tempo_de_voo(metros), 2) / 2.0


static func cabaca(i: int, tempo: float) -> Vector2:
	var c: Dictionary = CABACAS[i]
	return Vector2(c.x + c.balanca * sin(tempo * c.pressa + i), c.y)


# A mira é uma direção: quantos metros para o lado e para cima ela anda a cada metro para a frente.
# Devolve o número da cabaça acertada ou -1. A bolinha para na primeira em que encosta, e por isso as de perto vêm antes.
static func acertou(mira: Vector2, tempo: float, quebradas: Array, altura := 1.5) -> int:
	for i in CABACAS.size():
		if i in quebradas:
			continue
		var metros: float = CABACAS[i].longe
		var chega := Vector2(0, altura) + mira * metros - Vector2(0, queda(metros))
		if chega.distance_to(cabaca(i, tempo + tempo_de_voo(metros))) <= CABACAS[i].raio:
			return i
	return -1


# --- Roda de coco ------------------------------------------------------------

const BATIDA := 0.5  # segundos: 120 batidas por minuto
const COMPASSOS := 10
const NA_HORA := 0.09  # segundos de erro: batida cheia
const QUASE := 0.19  # até aqui, meia batida
# O passo do coco: a pisada no tempo e a palma que entra no meio dele. Os números são meias batidas, de 0 a 7.
const PASSOS := {
	"marcado": {"pisada": [0, 4], "palma": [2, 6]},
	"trupe": {"pisada": [0, 3, 4], "palma": [2, 6]},
	"puxado": {"pisada": [0, 3, 6], "palma": [2, 5]},
}


# Uma lista de {"quando": segundos, "lado": "pisada" ou "palma"}, na ordem do tempo. Fica mais difícil no fim.
static func toada(dado: RandomNumberGenerator, dificil := false) -> Array[Dictionary]:
	var notas: Array[Dictionary] = []
	for compasso in COMPASSOS:
		var pode: Array = ["marcado"]
		if compasso >= 3 or dificil:
			pode = ["marcado", "trupe"]
		if compasso >= 7 or dificil and compasso >= 4:
			pode = ["trupe", "puxado"]
		var passo: Dictionary = PASSOS[pode[dado.randi() % pode.size()]]
		for meia in 8:
			for lado: String in ["pisada", "palma"]:
				if meia in passo[lado]:
					notas.append({"quando": 2.0 + (compasso * 8 + meia) * BATIDA / 2.0, "lado": lado})
	return notas


static func valor_da_batida(erro: float) -> float:
	return 1.0 if absf(erro) <= NA_HORA else (0.5 if absf(erro) <= QUASE else 0.0)


# --- Adivinhas ---------------------------------------------------------------

const PERGUNTAS := 3


# Sorteia três que ainda não caíram. Quando acabam, começa de novo.
static func sortear(quantas: int, ja_foram: Array, dado: RandomNumberGenerator) -> Array[int]:
	var novas: Array = range(quantas).filter(func(i: int) -> bool: return not i in ja_foram)
	if novas.size() < PERGUNTAS:
		novas = range(quantas)
	var saem: Array[int] = []
	for i in PERGUNTAS:
		saem.append(novas.pop_at(dado.randi() % novas.size()))
	return saem


# --- Argolinhas --------------------------------------------------------------

# A corrida da cavalhada: as argolas pendem de um cordão por cima da estrada, e o cavaleiro passa por baixo a galope.
const LARGADA := 60.0  # z do risco
const ENTRE_ARGOLAS := 8.0
const LADOS: Array[float] = [0.9, -0.9, -1.5, 0.3, 1.5, 0.6, -1.2]  # o x de cada argola
const TOLERA := 0.6  # metros para cada lado
const TEMPO_DA_CORRIDA := 14.0  # segundos
const GALOPE := 6.5  # metros por segundo: a passo, qualquer um pega argola


static func argola(i: int) -> Vector3:
	return Vector3(LADOS[i], 2.75, LARGADA + ENTRE_ARGOLAS * (i + 1))


static func fim_da_pista() -> float:
	return argola(LADOS.size() - 1).z + 4.0


# Passou pela argola entre um quadro e o outro? Procura em que ponto do caminho ele cruzou o z dela e mede o x ali.
static func pegou_argola(i: int, antes: Vector3, agora: Vector3, metros_por_segundo: float) -> bool:
	var z := argola(i).z
	if antes.z >= z or agora.z < z or metros_por_segundo < GALOPE:
		return false
	var fracao := (z - antes.z) / (agora.z - antes.z)
	return absf(lerpf(antes.x, agora.x, fracao) - LADOS[i]) <= TOLERA


# Terreno onde não nasce mato: cada passatempo pede três metros. A malha pede a cancha inteira.
static func ocupa(ponto: Vector3) -> bool:
	for id: String in LISTA:
		if ponto.distance_to(LISTA[id].onde) < (7.0 if LISTA[id].jogo == "malha" else 3.6):
			return true
	return false
