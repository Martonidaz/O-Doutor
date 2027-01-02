extends RefCounted
# As contas de uma conversa: os jeitos de falar, a paciência de quem espera e o que fica de cada um.
# Só números, para dar para testar sem abrir o jogo. Quem sorteia e guarda é regras/partida.gd.

const JEITOS: Array[String] = ["convencer", "mentir", "intimidar", "ignorar"]
# O que cada jeito faz com a afinidade, dê certo ou não. Uma conversa pode somar mais em cima disto.
const PESA := {
	"convencer": {"sim": 3, "nao": -1},
	"mentir": {"sim": 4, "nao": -10},
	"intimidar": {"sim": -12, "nao": -16},
	"ignorar": {"sim": -4, "nao": -4},
}
# O que se ganha e se perde numa conversa solta, sem assunto marcado.
const SOLTA := {
	"convencer": {"sim": {"fama": 2}, "nao": {}},
	"mentir": {"sim": {"fama": 4, "honra": -2}, "nao": {"fama": -3, "honra": -2}},
	"intimidar": {"sim": {"dinheiro": 5, "honra": -6}, "nao": {"honra": -4, "fama": -2}},
}
const PERDAO := 20  # quanto volta quando a desculpa é aceita
const DIAS_ENTRE_PEDIDOS := 5  # amigo ajuda, mas não todo dia
const MENTIRA_DESCOBERTA := -25  # de afinidade, quando a mentira aparece dias depois


# De 5 a 95: nada é certo, e nada é impossível. "fala" é a chance de convencer, que vem da oratória e da fama.
# "medo" é a de intimidar. Quem gosta de você escuta mais, e um amigo não tem medo de você.
# "resiste" é o quanto esta pessoa é difícil para este jeito: vem de regras/dificuldade.gd.
static func chance(jeito: String, fala: int, medo: int, afinidade: int, resiste := 0) -> int:
	var conta := 100
	match jeito:
		"convencer":
			conta = fala + roundi(afinidade / 5.0)
		"mentir":
			conta = fala + roundi(afinidade / 10.0)
		"intimidar":
			conta = medo - roundi(maxi(0, afinidade) / 5.0)
		_:
			return 100  # ignorar não depende de sorte
	return clampi(conta - resiste, 5, 95)


# Quantos segundos a pessoa espera a sua resposta, depois de acabar de falar. Um amigo espera mais.
static func paciencia(texto: String, afinidade: int) -> float:
	return clampf(12.0 + texto.length() / 15.0 + afinidade / 10.0, 10.0, 40.0)
