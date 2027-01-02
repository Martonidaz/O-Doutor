extends RefCounted
# O preconceito de certas pessoas da vila contra quem joga, e como ele muda.
# Só números: as falas estão em textos/preconceito.json, e quem mostra são vila/preconceito.gd e telas/desconfianca.gd.
#
# É de alguns, não da vila: cada um tem o seu motivo, o seu tamanho e o ponto até onde consegue melhorar.
# O jogo nunca dá razão a ele. Quem cura continua curando, e é por isso que quase todos mudam.

const Criacao = preload("res://regras/criacao.gd")

# [onde começa, até onde desce], de 0 a 100. Quem desce a 0 aprende; quem para no meio só se cala.
const GENTE := {
	"cor": {"Honorio": [85, 40], "Perpetua": [70, 5], "Ambrosio": [65, 10], "Belmira": [60, 0], "Januario": [55, 10], "Damasio": [52, 0]},
	"sexo": {"Honorio": [75, 40], "Firmino": [65, 0], "Ambrosio": [60, 10], "Damasio": [60, 0], "Salustiano": [60, 30],
		"Januario": [55, 5], "Osorio": [55, 0], "Elias": [40, 10], "Quiteria": [35, 0]},
	"gordo": {"Osorio": [60, 0], "Salustiano": [55, 25]},
	"magro": {"Osorio": [60, 0], "Belmira": [55, 0]},
}
# Quem se reconhece no doutor, ou já passou por isso, e compra a briga.
const DEFENSORES := {
	"cor": ["Rita", "Bastiao", "Tiao", "Firmino", "Luzia"],
	"sexo": ["Luzia", "Zefa", "Celeste", "Rita", "Socorro"],
	"gordo": ["Zefa", "Juca"],
	"magro": ["Zefa", "Juca"],
}
const SIMPATIA := 8  # o que os defensores sentem no primeiro dia
const DEFENDE := 15  # de afinidade, daqui para cima

const ABERTO := 50  # daqui para cima diz na cara e pode recusar o atendimento
const FRIO := 20  # daqui até lá, desconfia calado. Abaixo disto, passou
const DIAS_CALADO := 4  # entre uma piada e outra da mesma pessoa
const DIAS_DE_RESPEITO := 12  # depois de ouvir um "me respeite" que funcionou

# O que cada notícia da manhã faz com o grau de quem se tratou.
const NOTICIA := {"certo": -18, "milagre": -12, "serviu": -10, "errado": 10, "doente": 5, "veneno": 25}
const DESCOBERTO := 12  # quem desconfiava e foi enganado acha que estava certo

# As respostas no consultório. "fica": a pessoa ainda é atendida. "desconfia": conta menos do que sente.
const NO_CONSULTORIO := {
	"firme": {"jeito": "convencer",
		"sim": {"grau": -12, "fama": 1, "fica": true}, "nao": {"fica": true, "desconfia": true}},
	"ignorar": {"sim": {"honra": 1, "fica": true, "desconfia": true}},
	"respeito": {"jeito": "intimidar",
		"sim": {"grau": -4, "intimidade": -4, "fica": true}, "nao": {"fama": -2, "intimidade": -4}},
	"recusar": {"sim": {"fama": -2, "intimidade": -3}},
}
# E as da rua, quando é piada.
const NA_RUA := {
	"firme": {"jeito": "convencer", "sim": {"grau": -8, "fama": 2}, "nao": {"fama": -1}},
	"ignorar": {"sim": {"honra": 1}},
	"respeito": {"jeito": "intimidar", "sim": {"grau": -3, "intimidade": -5, "sossego": true}, "nao": {"fama": -1, "suspeita": 4}},
	"defensor": {"sim": {"grau": -6}},
}
# Quando a pessoa reconhece o erro e pede desculpa.
const DESCULPA := {
	"aceitar": {"sim": {"grau": -15, "intimidade": 12, "honra": 1}},
	"na_feira": {"jeito": "convencer", "sim": {"grau": -15, "intimidade": 6, "fama": 5}, "nao": {"intimidade": -2}},
	"nao_aceitar": {"sim": {"intimidade": -6}},
}
const VOLTOU := -22  # quem foi mandado embora e teve de voltar
const CALADO_POR_NOITE := 1  # com fama e honra altas, a desconfiança de todos cai um pouco por noite
const FAMA_QUE_CALA := 70
const HONRA_QUE_CALA := 25


# --- Quanto ------------------------------------------------------------------

# De 0 a 1: quanto aquele motivo vale para quem está jogando agora.
static func forca(p: Object, motivo: String) -> float:
	match motivo:
		"cor": return Criacao.cor(p)
		"sexo": return 1.0 if p.e_ela() else 0.0
		"gordo": return maxf(0.0, Criacao.peso(p))
		"magro": return maxf(0.0, -Criacao.peso(p))
	return 0.0


static func grau(p: Object, quem: String, motivo: String) -> int:
	if not GENTE[motivo].has(quem):
		return 0
	var f := forca(p, motivo)
	if f == 0.0:
		return 0
	var dele: Array = GENTE[motivo][quem]
	return roundi(clampf(dele[0] * f + p.relacoes.mudou.get(quem + ":" + motivo, 0), dele[1] * f, 100.0))


# O motivo que mais pesa para aquela pessoa, ou "" se ela não tem nenhum contra quem joga.
static func motivo(p: Object, quem: String) -> String:
	var maior := ""
	for este: String in GENTE:
		if grau(p, quem, este) > (grau(p, quem, maior) if maior else 0):
			maior = este
	return maior


static func maior_grau(p: Object, quem: String) -> int:
	var este := motivo(p, quem)
	return grau(p, quem, este) if este else 0


# "aberto", "frio" ou "".
static func estado(p: Object, quem: String) -> String:
	var quanto := maior_grau(p, quem)
	return "aberto" if quanto >= ABERTO else "frio" if quanto >= FRIO else ""


# Quem desconfia se deixa convencer menos, e abre menos a porta.
static func desconto(p: Object, quem: String, jeito := "convencer") -> int:
	return roundi(maior_grau(p, quem) / 5.0) if jeito in ["convencer", "mentir"] else 0


static func na_porta(p: Object, quem: String) -> int:
	return -roundi(maior_grau(p, quem) / 4.0)


# No primeiro dia, quem conhece aquele peso simpatiza com quem chega debaixo dele.
static func simpatizar(p: Object) -> void:
	for este: String in DEFENSORES:
		for quem: String in DEFENSORES[este]:
			var ganha := roundi(SIMPATIA * forca(p, este))
			if ganha > 0:
				p.intimidade[quem] = clampi(p.afinidade(quem) + ganha, -100, 100)


static func defensor(p: Object, este: String) -> String:
	var melhor := ""
	for quem: String in DEFENSORES[este]:
		if p.vivo(quem) and p.afinidade(quem) >= DEFENDE and (melhor == "" or p.afinidade(quem) > p.afinidade(melhor)):
			melhor = quem
	return melhor


# --- Mudar -------------------------------------------------------------------

# Soma ao grau e vê se a pessoa passou de um degrau para outro. Devolve "desculpa", "calou", "aprendeu" ou "".
static func mudar(p: Object, quem: String, este: String, quanto: int) -> String:
	var antes := grau(p, quem, este)
	if antes == 0 or quanto == 0:
		return ""
	var dele: Array = GENTE[este][quem]
	var f := forca(p, este)
	# Guarda só o que coube entre o piso e o teto: senão um excesso teria de ser desfeito depois.
	p.relacoes.mudou[quem + ":" + este] = clampf(dele[0] * f + p.relacoes.mudou.get(quem + ":" + este, 0) + quanto, dele[1] * f, 100.0) - dele[0] * f
	var agora := grau(p, quem, este)
	var chave := quem + ":" + este
	if antes >= FRIO and agora < FRIO:
		p.relacoes.deve.erase(chave)
		return "aprendeu"
	if antes >= ABERTO and agora < ABERTO:
		if dele[1] >= FRIO:
			return "calou"  # este não vai pedir desculpa nunca. Parar de falar já é o máximo dele
		if not chave in p.relacoes.deve:
			p.relacoes.deve.append(chave)
		return "desculpa"
	return ""


# Uma resposta do jogador. "onde" é uma das três tabelas de cima. Devolve o que mudou, com "deu" e "virou".
static func responder(p: Object, quem: String, este: String, onde: Dictionary, como: String) -> Dictionary:
	var regra: Dictionary = onde[como]
	var deu: bool = not regra.has("jeito") or p.dado.randf() * 100 < p.chance_do_jeito(regra.jeito, quem)
	if regra.has("jeito"):
		p.praticar("intimidacao" if regra.jeito == "intimidar" else "oratoria", 2)
	var efeito: Dictionary = regra["sim" if deu else "nao"]
	p.conviver(quem, efeito)
	if efeito.get("sossego", false):
		p.relacoes.sossego[quem] = p.dia + DIAS_DE_RESPEITO
	return efeito.merged({"deu": deu, "virou": anunciar(p, quem, este, mudar(p, quem, este, efeito.get("grau", 0)))})


# Quem aprendeu fala bem de você. Quem calou é notícia por não falar.
static func anunciar(p: Object, quem: String, este: String, virou: String) -> String:
	if virou == "aprendeu":
		p.aplicar({"dinheiro": 0, "honra": 0, "fama": 4})
		p.aproximar(quem, 8)
	if virou in ["aprendeu", "calou"]:
		p.recados.append("preconceito:%s:%s:%s" % [virou, quem, este])
	return virou


# --- No consultório ----------------------------------------------------------

# O motivo que vai ser dito antes da consulta, ou "" se não há nada a dizer.
static func na_consulta(p: Object, quem: String, vez: Dictionary) -> String:
	if vez.has("atitude") or not vez.tipo in ["doente", "demorado", "nervos", "bebado", "ferida"] or vez.volta:
		return ""
	var este := motivo(p, quem)
	return este if este and grau(p, quem, este) >= ABERTO else ""


# A pessoa foi embora sem consulta. A vila não tem outro doutor: amanhã ela volta, na frente da fila.
static func mandar_embora(p: Object, quem: String, este: String, doenca: String, vez: Dictionary) -> void:
	p.retornos = p.retornos.filter(func(outro: Dictionary) -> bool: return outro.ficha != p.fila[0])
	p.retornos.append({"paciente": quem, "ficha": p.fila[0], "tipo": vez.tipo, "doenca": doenca, "fase": vez.fase, "riscadas": vez.riscadas, "humilde": este})
	p.andar_a_fila()


static func voltou(p: Object, quem: String, este: String) -> void:
	for retorno: Dictionary in p.retornos:
		if retorno.paciente == quem:
			retorno.erase("humilde")  # abrir a partida de novo não conta a volta duas vezes
	anunciar(p, quem, este, mudar(p, quem, este, VOLTOU))


# --- A noite -----------------------------------------------------------------

# Cada caso que vira notícia também muda o que a pessoa pensa de quem a tratou.
static func noticia(p: Object, caso: Dictionary) -> void:
	if caso.acao == "admitir" or not p.vivo(caso.paciente):
		return
	var quanto: int = NOTICIA.get(caso.desfecho, 0) + (DESCOBERTO if caso.descoberto else 0)
	for este: String in GENTE:
		anunciar(p, caso.paciente, este, mudar(p, caso.paciente, este, quanto))


static func amanhecer(p: Object) -> void:
	if p.fama < FAMA_QUE_CALA or p.honra < HONRA_QUE_CALA:
		return
	for este: String in GENTE:
		for quem: String in GENTE[este]:
			if p.vivo(quem):
				anunciar(p, quem, este, mudar(p, quem, este, -CALADO_POR_NOITE))


# --- Na rua ------------------------------------------------------------------

# Quem tem uma desculpa para pedir agora: {"quem", "motivo"}, ou vazio.
static func quem_deve(p: Object) -> Dictionary:
	for chave: String in p.relacoes.deve:
		var quem := chave.get_slice(":", 0)
		if p.vivo(quem) and forca(p, chave.get_slice(":", 1)) > 0:
			return {"quem": quem, "motivo": chave.get_slice(":", 1)}
	return {}


static func vai_provocar(p: Object, quem: String) -> bool:
	return estado(p, quem) == "aberto" and p.dia >= p.relacoes.disse.get(quem, 0) and p.dia >= p.relacoes.sossego.get(quem, 0) and p.vivo(quem)


static func provocou(p: Object, quem: String) -> void:
	p.relacoes.disse[quem] = p.dia + DIAS_CALADO
	p.feito_hoje.append("provocou")
