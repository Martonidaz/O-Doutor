extends RefCounted
# O segredo do Bento: quem sabe, o que cada um faz com ele, como um boato corre e quanto o rival cresce.
# Roda uma vez por noite, no fim de Partida.dormir().

# O que a pessoa já é, antes de conhecer o doutor. Entra na soma da postura.
const INDOLE := {"Zefa": 25, "Damiao": 0, "Honorio": -40, "Salustiano": -5, "Praxedes": -15, "Luzia": 10, "Memoria": 60}
# Quem descobre sozinho, e a marca da história em que isso acontece.
const DESCOBRE := {"cena_mapa": "Honorio", "damiao_vive": "Damiao", "damiao_calou": "Damiao"}
const CONTAGIO := 0.45  # cada cem pessoas que ouviram contam a mais quarenta e cinco por dia, se houver a quem contar
const ESFRIA := 4  # pontos que todo boato perde por noite, porque sempre aparece outro assunto
const BOATO_QUE_PESA := 20
const CHANCE_DE_AGIR := 40  # de cada cem noites, em quantas alguém que sabe faz alguma coisa
const CRESCE_ATE := 90


# Uma soma, como a da porta em regras/convivio.gd. A intimidade pesa inteira e a honra, um quinto.
static func postura(intimidade: int, honra: int, indole: int) -> String:
	var soma := intimidade + roundi(honra / 5.0) + indole
	if soma >= 30:
		return "ajuda"
	if soma >= 0:
		return "cala"
	return "cobra" if soma >= -35 else "ataca"


# O boato cresce depressa no meio e devagar nas pontas: no começo pouca gente conta,
# e no fim falta a quem contar. É a curva logística, a mesma de uma doença que se espalha.
static func boato_amanha(boato: int, defensores: int) -> int:
	if boato <= 0:
		return 0
	var parte := boato / 100.0
	var novos := CONTAGIO * parte * (1.0 - parte) * 100.0
	return clampi(roundi(boato + novos / (1 + defensores)) - ESFRIA, 0, 100)


# O doutor de fora toma os doentes de quem tem fama baixa e perde para quem tem fama alta.
static func rival_amanha(rival: int, fama: int) -> int:
	if rival < 0:
		return rival
	return clampi(rival + clampi(roundi((60 - fama) / 6.0), -4, 6), 5, CRESCE_ATE)


# Se ele tem mais nome que você, um dos seus doentes bate na porta dele. Um sempre fica.
static func doentes_que_sobram(vagas: int, rival: int, fama: int) -> int:
	return maxi(1, vagas - 1) if rival > fama else vagas


static func sorte(quem: String, dia: int) -> int:
	return absi(hash("%s sabe no dia %d" % [quem, dia])) % 100


# A noite inteira. "falas" são as frases da manhã, de textos/missoes.json.
static func noite(partida: Object, falas: Dictionary) -> void:
	for marca: String in DESCOBRE:
		if marca in partida.marcas and not partida.sabem.has(DESCOBRE[marca]) and not "confessou" in partida.marcas:
			partida.sabem[DESCOBRE[marca]] = "cala"
	var defensores := 0
	var agiu := false
	for quem: String in partida.sabem:
		var agora := postura(partida.intimidade.get(quem, 0), partida.honra, INDOLE.get(quem, 0))
		partida.sabem[quem] = agora
		if agora == "ajuda":
			defensores += 1
		elif agora == "ataca" and not agiu and sorte(quem, partida.dia) < CHANCE_DE_AGIR and not "confessou" in partida.marcas:
			agiu = true  # uma maldade por noite basta
			partida.boato = mini(100, partida.boato + 15)
			partida.avisos.append(falas.semeou)
	partida.boato = boato_amanha(partida.boato, defensores)
	if partida.boato >= BOATO_QUE_PESA:
		partida.aplicar({"dinheiro": 0, "honra": 0, "fama": -roundi(partida.boato / 20.0)})
		partida.avisos.append(falas.boato.format({"boato": partida.boato}))
	if partida.rival >= 0:
		partida.rival = rival_amanha(partida.rival, partida.fama)
		var sobram := doentes_que_sobram(partida.vagas, partida.rival, partida.fama)
		if sobram < partida.vagas:
			partida.vagas = sobram
			partida.avisos.append(falas.rival)
