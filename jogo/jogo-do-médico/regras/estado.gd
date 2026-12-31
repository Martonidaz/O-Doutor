extends RefCounted
# Como o doutor está agora: bêbado, sóbrio, doente, limpo, de pijama. E quanto cada estado pesa no jogo.
# Aqui só há contas. Quem guarda o corpo é a Partida, e os textos estão em textos/asseio.json.

# palavra: pontos na chance de convencer.     porta: pontos na acolhida de quem abre a porta.
# honra e fama: o que cada consulta custa.     pergunta: 1 é uma pergunta a menos por consulta.
# folego: quantas vezes o fôlego normal.       risco: quantas vezes o risco normal de adoecer.
const PESOS := {
	"alegre": {"palavra": 10},  # a cachaça solta a língua
	"tonto": {"palavra": 10, "pergunta": 1, "honra": -1},
	"bebado": {"palavra": -10, "porta": -20, "pergunta": 1, "honra": -3, "fama": -3, "folego": 0.7},
	"ressaca": {"palavra": -5, "pergunta": 1, "folego": 0.8},
	"doente": {"palavra": -5, "porta": -10, "pergunta": 1, "fama": -1},
	"pijama": {"palavra": -15, "porta": -15, "fama": -3},
	"sujo": {"palavra": -10, "porta": -10, "fama": -2, "risco": 1.3},
	"desgrenhado": {"palavra": -5, "porta": -5},
	"bem": {"palavra": 5, "folego": 1.15},
}

# Quantas noites cada cuidado aguenta.
const PRAZOS := {"banho": 4, "barba": 5, "cabelo": 20}
const NOITE_NO_CHAO := 2  # a cadeia, a sarjeta e o chão da rua sujam por mais duas noites
const SEM_APERTO := 35  # de fome e de sede: até aqui o corpo não reclama

# Na rua de pijama: a primeira pessoa que vê espalha mais. Depois da última, não há mais quem se espante.
const VEXAME := {"fama": -3, "suspeita": 10}
const VEXAME_DE_NOVO := {"fama": -1, "suspeita": 6}
const VEXAMES_POR_DIA := 6


static func de_bebida(embriaguez: float) -> String:
	return "bebado" if embriaguez > 0.5 else "tonto" if embriaguez > 0.35 else "alegre" if embriaguez > 0.2 else ""


# Tudo o que vale agora. Mais de um estado pode valer junto: bêbado, sujo e de pijama.
static func quais(partida: Object) -> Array[String]:
	var lista: Array[String] = []
	var bebida := de_bebida(partida.embriaguez)
	if bebida != "":
		lista.append(bebida)
	for par: Array in [["ressaca", partida.ressaca], ["doente", partida.doente != ""], ["pijama", partida.de_pijama],
			["sujo", passou(partida.asseio, "banho")],
			["desgrenhado", passou(partida.asseio, "barba") or passou(partida.asseio, "cabelo")]]:
		if par[1]:
			lista.append(par[0])
	# Só quem não tem nada disso, tomou banho hoje e está alimentado se sente bem.
	if lista.is_empty() and partida.asseio.banho == 0 and partida.fome <= SEM_APERTO and partida.sede <= SEM_APERTO:
		lista.append("bem")
	return lista


static func passou(asseio: Dictionary, cuidado: String) -> bool:
	return asseio.get(cuidado, 0) >= PRAZOS[cuidado]  # ela não tem "barba" na lista


# Pontos se somam.
static func soma(estados: Array[String], campo: String) -> int:
	var total := 0
	for estado in estados:
		total += int(PESOS[estado].get(campo, 0))
	return total


# Vezes se multiplicam. Sem nenhum estado, dá 1, que não muda nada.
static func vezes(estados: Array[String], campo: String) -> float:
	var total := 1.0
	for estado in estados:
		total *= float(PESOS[estado].get(campo, 1.0))
	return total


# O que as pessoas comentam primeiro, da coisa que mais chama a atenção para a que menos chama.
static func comentario(estados: Array[String]) -> String:
	for estado: String in ["pijama", "bebado", "sujo"]:
		if estado in estados:
			return estado
	return ""
