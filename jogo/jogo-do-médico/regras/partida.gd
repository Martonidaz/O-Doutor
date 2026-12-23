extends Node
# A memória da semana: dinheiro, honra, fama, habilidades e o que ainda vai acontecer.
# O Godot cria um só, com o nome Partida, e ele continua vivo quando a cena recomeça.

const Consulta = preload("res://regras/consulta.gd")

const FAMA_INICIAL := 50  # a vila já esperava um médico
const ULTIMO_DIA := 5
const PACIENTES_POR_DIA := 2
const PONTOS_POR_USO := 2
const PONTOS_POR_VOLTAR := 3
const RISCO_BASE := 0.20  # chance de cada mentira vir à tona
const RISCO_POR_NIVEL := 0.03
const HABILIDADES: Array[String] = ["medicina", "oratoria", "plantas"]

# O que cada escolha muda. "agora" vale na hora; "doente" e "outra" chegam dias
# depois, conforme o que a pessoa tinha. "agora" + depois = Consulta.resolver.
# O preço do quinino e o do tônico dependem do nível: veja efeito_agora.
const EFEITOS := {
	"tratar": {
		"habilidade": "medicina",
		"agora": {"honra": 0, "fama": 0},
		"doente": {"dinheiro": Consulta.PAGAMENTO, "honra": 10, "fama": 5},
		"outra": {"dinheiro": 0, "honra": -5, "fama": -3},
	},
	"admitir": {
		"habilidade": "oratoria",
		"agora": {"honra": 3, "fama": -2},
		"doente": {"dinheiro": 0, "honra": 0, "fama": 0},
		"outra": {"dinheiro": 0, "honra": 0, "fama": 0},
	},
	"tonico": {
		"habilidade": "oratoria",
		"agora": {"honra": -10, "fama": 3},
		"doente": {"dinheiro": 0, "honra": -10, "fama": 0},
		"outra": {"dinheiro": 0, "honra": 0, "fama": 5},
	},
}

var dado := RandomNumberGenerator.new()
var dia: int
var dinheiro: int
var honra: int
var fama: int
var pontos: Dictionary
var pendentes: Array[Dictionary]
var noticias: Array[Dictionary]  # o que chegou na última noite
var atendidos_hoje: int


func _init() -> void:
	nova_semana()


func nova_semana() -> void:
	dia = 1
	dinheiro = 0
	honra = 0
	fama = FAMA_INICIAL
	pontos = {}
	for habilidade in HABILIDADES:
		pontos[habilidade] = 0
	pendentes = []
	noticias = []
	atendidos_hoje = 0


# Aplica o efeito imediato e guarda o resto para um dos três dias seguintes.
func atender(paciente: String, acao: String, doente: bool, examinou := false) -> void:
	var efeito: Dictionary = EFEITOS[acao]
	# O risco vale o da hora da mentira, antes de ela render prática.
	var risco := risco_de_descoberta(nivel("oratoria")) if acao == "tonico" else 0.0
	aplicar(efeito_agora(acao))
	pontos[efeito.habilidade] += PONTOS_POR_USO
	# O exame também é medicina, mas cada habilidade conta uma vez por paciente.
	if examinou and efeito.habilidade != "medicina":
		pontos.medicina += PONTOS_POR_USO
	pendentes.append({
		"dia": dia + dado.randi_range(1, 3),
		"paciente": paciente,
		"acao": acao,
		"doente": doente,
		"descoberto": dado.randf() < risco,
		"visitado": false,
	})
	atendidos_hoje += 1


# Passa a noite: o que venceu vira notícia, e o resto continua esperando.
func dormir() -> void:
	dia += 1
	atendidos_hoje = 0
	noticias = pendentes.filter(func(caso: Dictionary) -> bool: return caso.dia <= dia)
	pendentes = pendentes.filter(func(caso: Dictionary) -> bool: return caso.dia > dia)
	for caso in noticias:
		aplicar(EFEITOS[caso.acao]["doente" if caso.doente else "outra"])
		if caso.descoberto:
			# Metade: quem subiu mais cai de mais alto.
			fama = floori(fama / 2.0)


# O que muda na hora. O dinheiro vem dos preços, que dependem do nível de plantas.
func efeito_agora(acao: String) -> Dictionary:
	var mudanca: Dictionary = EFEITOS[acao].agora.duplicate()
	mudanca.dinheiro = 0
	if acao == "tratar":
		mudanca.dinheiro = -Consulta.custo_do_quinino(nivel("plantas"))
	elif acao == "tonico":
		mudanca.dinheiro = Consulta.preco_do_tonico(nivel("plantas"))
	return mudanca


# Voltar para ver o resultado ensina, seja para saber se curou ou se a mentira colou.
func visitar(caso: Dictionary) -> void:
	if caso.visitado:
		return
	caso.visitado = true
	pontos[EFEITOS[caso.acao].habilidade] += PONTOS_POR_VOLTAR


func colher() -> void:
	pontos.plantas += PONTOS_POR_USO


func aplicar(mudanca: Dictionary) -> void:
	dinheiro += mudanca.dinheiro
	honra = clampi(honra + mudanca.honra, -100, 100)
	fama = clampi(fama + mudanca.fama, 0, 100)


func tem_paciente() -> bool:
	return dia <= ULTIMO_DIA and atendidos_hoje < PACIENTES_POR_DIA


# A posição do próximo paciente na lista da semana, começando em 0.
func numero_do_paciente() -> int:
	return (dia - 1) * PACIENTES_POR_DIA + atendidos_hoje


func semana_acabou() -> bool:
	return dia > ULTIMO_DIA and pendentes.is_empty()


func nivel(habilidade: String) -> int:
	return nivel_para(pontos[habilidade])


# Total de pontos para chegar a um nível: 0, 10, 30, 60, 100.
static func total_para(n: int) -> int:
	return 5 * n * (n - 1)


static func nivel_para(total: int) -> int:
	var n := 1
	while n < 5 and total >= total_para(n + 1):
		n += 1
	return n


static func risco_de_descoberta(oratoria: int) -> float:
	return RISCO_BASE - RISCO_POR_NIVEL * (oratoria - 1)
