extends RefCounted
# Quando há festa junina e o que ela rende. As frases estão em textos/festa.json.

const Calendario = preload("res://regras/calendario.gd")
const TERREIRO := Vector3(13, 0, 30)  # o descampado ao sul da primeira vila
const CADA := 6  # fora de junho, uma festa a cada seis dias, começando no quarto
const PRIMEIRA := 4


# De Santo Antônio (véspera, 12 de junho) a São Pedro (29 de junho), toda noite é noite de festa.
static func em_junho(data: int) -> bool:
	var hoje := Calendario.partes(data)
	return hoje.month == 6 and hoje.day >= 12 and hoje.day <= 29


# Fora de junho, a vila paga adiantado a promessa que fez aos santos. Com chuva não há fogueira,
# e nos dias da bexiga ninguém tem o que festejar.
static func e_noite(dia: int, data: int, tempo: String, peste: bool) -> bool:
	if tempo == "chuva" or peste:
		return false
	return em_junho(data) or dia % CADA == PRIMEIRA


# O santo de cada noite, para o aviso da manhã.
static func santo(data: int) -> String:
	var hoje := Calendario.partes(data)
	if hoje.month != 6:
		return "promessa"
	if hoje.day in [12, 13]:
		return "antonio"
	if hoje.day in [23, 24]:
		return "joao"
	return "pedro" if hoje.day in [28, 29] else "junho"


# O que a barraca do beijo rende quando é você quem fica nela: a fama enche a fila.
static func fila_do_beijo(fama: int) -> int:
	return 1 + fama / 12


# As cenas do casamento desta noite, sempre as mesmas para o mesmo dia.
static func roteiro(textos: Dictionary, dia: int) -> Dictionary:
	return textos.casamentos[dia / CADA % textos.casamentos.size()]


const TOMBO := 4  # de vida, a cada queda do pau de sebo
# A chance de chegar ao alto, em 100. Cada queda leva embora um pouco do sebo.
static func chance_no_pau(quedas: int) -> int:
	return mini(75, 12 + 9 * quedas)
