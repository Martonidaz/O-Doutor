extends RefCounted
# O que a vila pensa do doutor, e o que isso muda: preços, doentes na porta, porteiras e o peso de cada consulta.
# Honra é o que você fez. Fama é o que se ouviu dizer.

const QUERIDO := 70  # de fama
const FALADO := 25  # daqui para baixo, o povo evita o consultório
const POR_PERGUNTA := 10  # minutos de consulta
const POR_EXAME := 15
const DEPRESSA := 10  # até aqui, a vila diz que o doutor nem olhou
const DEMORADO := 45  # daqui para cima, a fila reclama
const CASOS_PARA_JULGAR := 5  # antes disso ninguém sabe se o doutor acerta


# O nome que a vila dá a quem você é. A chave está em textos/vila.json.
static func nome(honra: int, fama: int) -> String:
	if fama >= 60:
		return "respeitado" if honra >= 15 else "charlatao" if honra <= -15 else "famoso"
	if honra >= 15:
		return "discreto"
	return "malvisto" if honra <= -15 or fama <= FALADO else "comum"


# Quem é querido ganha 5% de desconto. De quem tem má honra se cobra 15% a mais: é o preço da desconfiança.
static func preco(moedas: int, honra: int, fama: int) -> int:
	var vezes := 1.0 - (0.05 if fama >= QUERIDO else 0.0) + (0.15 if honra <= -30 else 0.0)
	return maxi(mini(moedas, 1), roundi(moedas * vezes))


# A mais ou a menos na fila de amanhã.
static func doentes(fama: int) -> int:
	return 1 if fama >= QUERIDO else -1 if fama <= FALADO else 0


# De -5 a 5: a palavra de quem é honrado pesa mais.
static func palavra(honra: int) -> int:
	return clampi(roundi(honra / 10.0), -5, 5)


# --- O ritmo da consulta -------------------------------------------------------

static func minutos(perguntas: int, exames: int) -> int:
	return POR_PERGUNTA * perguntas + POR_EXAME * exames


static func ritmo(quantos: int) -> String:
	if quantos <= DEPRESSA:
		return "depressa"
	return "devagar" if quantos >= DEMORADO else "normal"


# O que o ritmo soma à notícia do caso. Acertar depressa é fama. Errar depressa é descaso.
# Quem demorou e errou ao menos tentou, mas a fila contou os minutos.
static func peso(desfecho: String, como: String) -> Dictionary:
	if como == "depressa":
		return {"honra": 0, "fama": 3} if desfecho == "certo" else {"honra": -3, "fama": -3} if desfecho == "errado" else {"honra": 0, "fama": 0}
	if como == "devagar":
		return {"honra": 2 if desfecho in ["certo", "errado"] else 0, "fama": -1}
	return {"honra": 0, "fama": 0}


# A marca que a história guarda no fim: "mao_certa", "mao_errada" ou "" para quem ficou no meio.
static func mao(acertos: int, tratados: int) -> String:
	if tratados < CASOS_PARA_JULGAR:
		return ""
	var parte := float(acertos) / tratados
	return "mao_certa" if parte >= 0.75 else "mao_errada" if parte <= 0.4 else ""
