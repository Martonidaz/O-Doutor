extends RefCounted
# Quem jura o doutor de morte, por quê, e quando vem cobrar.
# A regra mais importante: ninguém morre sem aviso. Entre a jura e o matador há sempre um dia inteiro.

const COBRANCAS := 3  # noites com o mesmo inimigo na rua até ele desistir de mandar recado
const COM_VENENO := 1  # quem perdeu alguém para o seu remédio já começa daqui
const HONRA_DO_POVO := -60  # daqui para baixo a vila inteira se junta
const PERDAO_DO_POVO := -40  # e daqui para cima ela desiste
const CHANCE_DO_POVO := 0.3  # por noite
const ODIO := -60  # a afinidade de quem jurou
const PREVINE := 1  # dias entre a jura e o primeiro matador
const DEVOLVER := 15  # moedas
const PROMESSA := 20  # o que o padre pede para falar pelo doutor
const ESPERA := Vector2(20.0, 60.0)  # segundos de rua até o matador aparecer
const ACOMPANHA := 45  # de afinidade: quem gosta tanto assim vai ao enterro


# "veneno", "odio", "engano" ou "povo": por que esta pessoa quer o doutor morto.
static func motivo(quem: String, envenenou: bool, odeia: bool) -> String:
	if quem == "povo":
		return "povo"
	if envenenou:
		return "veneno"
	return "odio" if odeia else "engano"


# De todas as juras, a que vence primeiro. "" se ninguém vem hoje.
static func quem_vem(juras: Dictionary, dia: int) -> String:
	var primeiro := ""
	for quem: String in juras:
		if juras[quem].dia <= dia and (primeiro == "" or juras[quem].dia < juras[primeiro].dia):
			primeiro = quem
	return primeiro


# O que está escrito na cruz: quem chorou, em ordem de quem gostava mais.
static func quem_chora(intimidade: Dictionary) -> Array:
	var amigos: Array = intimidade.keys().filter(func(id: String) -> bool: return intimidade[id] >= ACOMPANHA)
	amigos.sort_custom(func(a: String, b: String) -> bool: return intimidade[a] > intimidade[b])
	return amigos
