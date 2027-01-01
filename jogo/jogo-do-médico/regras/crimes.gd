extends RefCounted
# Os crimes, as acusações que eles deixam e o preço de um soldado. Só contas: a rua fica em vila/perigo.gd.
#
# De qualquer parte do jogo:
#     Partida.cometer("roubo", "Rita", visto)     o médico fez, e "visto" diz se alguém estava olhando
#     Partida.levantar_suspeita(15, "imposto")    só a polícia, sem mexer em honra e fama

# O que cada um custa quando alguém vê.
const LISTA := {
	"briga": {"suspeita": 30, "honra": -5, "fama": -3},
	"destruicao": {"suspeita": 15, "honra": -3, "fama": -2},
	"roubo": {"suspeita": 25, "honra": -10, "fama": -4},
	"suborno": {"suspeita": 20, "honra": -4, "fama": -2},
	"maus_tratos": {"suspeita": 15, "honra": -6, "fama": -4},
}
# "queixa" é a que ninguém sabe dizer qual é: fica por último e não aparece na tela.
const TODOS: Array[String] = ["charlatanismo", "roubo", "briga", "destruicao", "maus_tratos", "suborno", "invasao", "imposto", "capoeira", "pijama", "queixa"]
# Estes deixam falta. Mesmo sem testemunha, o dono percebe e se queixa: um terço da suspeita.
const DEIXAM_FALTA: Array[String] = ["roubo", "destruicao"]
const TESTEMUNHA := 12.0  # metros: até aqui alguém vê

# O suborno, por estrelas. O índice é o nível de procurado, de 0 a 3.
const PRECO: Array[int] = [0, 12, 25, 45]
const ACEITA: Array[int] = [0, 75, 60, 45]  # de cada cem soldados, quantos pegam
const LEMBRA := 10  # dias em que um suborno ainda encarece o próximo
const MAIS_CARO := 0.5  # cada um soma metade do preço
const DESCONFIA := 10  # e tira dez pontos da chance
const POR_CARISMA := 3
const PISTA := 8.0  # metros: quem está mais perto que isto vê as moedas mudarem de mão
const RENDE_DA_CASA := Vector2i(4, 12)  # moedas numa casa vazia
const RENDE_DO_BOLSO := Vector2i(1, 6)  # e no bolso de quem caiu
const DIAS_ENTRE_ROUBOS := 10  # a mesma casa não junta moedas de um dia para o outro


# O que cobrar por um crime, visto ou não. A honra é de quem sabe o que fez: não depende de plateia.
static func custo(crime: String, visto: bool) -> Dictionary:
	var ficha: Dictionary = LISTA[crime]
	if visto:
		return ficha
	return {"suspeita": floori(ficha.suspeita / 3.0) if crime in DEIXAM_FALTA else 0, "honra": ficha.honra, "fama": 0}


# Da acusação que mais pesa para a que menos pesa. A queixa sem nome não entra.
static func nomes(acusacoes: Dictionary) -> Array[String]:
	var lista: Array[String] = []
	lista.assign(TODOS.filter(func(crime: String) -> bool: return crime != "queixa" and acusacoes.get(crime, 0) > 0))
	lista.sort_custom(func(a: String, b: String) -> bool:
		if acusacoes[a] == acusacoes[b]:
			return TODOS.find(a) < TODOS.find(b)  # sort_custom não garante a ordem dos empates
		return acusacoes[a] > acusacoes[b])
	return lista


# A que o soldado lê.
static func principal(acusacoes: Dictionary) -> String:
	var lista := nomes(acusacoes)
	return "queixa" if lista.is_empty() else lista[0]


# "recentes" é quantos subornos deram certo nos últimos LEMBRA dias: a notícia corre no quartel.
static func preco_do_suborno(estrelas: int, recentes: int) -> int:
	return roundi(PRECO[clampi(estrelas, 1, 3)] * (1.0 + MAIS_CARO * recentes))


static func chance_de_suborno(estrelas: int, recentes: int, carisma: int) -> int:
	return clampi(ACEITA[clampi(estrelas, 1, 3)] - DESCONFIA * recentes + POR_CARISMA * (carisma - 1), 10, 95)
