extends RefCounted
# As mesas de jogo: quem espera em cada uma, quanto sabe jogar e quanto dinheiro põe na mesa.
# As frases estão em textos/jogos.json, e as telas, em telas/.

const Cidades = preload("res://regras/cidades.gd")

# "descuido" é a chance de o rival jogar sem pensar, de 0 a 1. "fundo" é quantos lances ele vê no xadrez.
# "apostas" são as moedas que ele aceita pôr na mesa. "giro" é para onde ele olha, como nas lojas.
const LISTA := {
	"praca": {"jogo": "xadrez", "cidade": 0, "onde": Vector3(6.5, 0, -23.5), "giro": -1.0, "descuido": 0.3, "fundo": 2, "apostas": [2, 5]},
	"bodega": {"jogo": "bisca", "cidade": 0, "onde": Vector3(5.2, 0, 24), "giro": -1.0, "descuido": 0.3, "apostas": [2, 5, 10]},
	"feira": {"jogo": "domino", "cidade": 0, "onde": Vector3(42, 0, 31), "giro": 1.0, "descuido": 0.3, "apostas": [2, 5]},
	"pedra_branca": {"jogo": "bisca", "cidade": 1, "onde": Vector3(5.4, 0, 151), "giro": -1.0, "descuido": 0.08, "apostas": [5, 10, 20]},
	"serra_dourada": {"jogo": "xadrez", "cidade": 2, "onde": Vector3(5.4, 0, 286), "giro": -1.0, "descuido": 0.05, "fundo": 3, "apostas": [10, 20]},
}
const A_DINHEIRO := 2  # partidas valendo dinheiro em cada mesa, por dia
const APRENDE := 0.03  # quanto o rival fica mais atento a cada vitória sua
const APANHADO := 25  # em cada 100 vezes que se usa o baralho marcado, alguém percebe


static func aposta_hoje(mesa: String, partida: Object) -> bool:
	return partida.feito_hoje.count("aposta_" + mesa) < A_DINHEIRO


static func historico(mesa: String, partida: Object) -> Dictionary:
	return partida.jogos.get(mesa, {"ganhas": 0, "perdidas": 0})


# Quem perde presta mais atenção na próxima. Nunca chega a zero: todo mundo se distrai.
static func descuido(mesa: String, partida: Object) -> float:
	return maxf(0.03, LISTA[mesa].descuido - APRENDE * historico(mesa, partida).ganhas)


# Fecha a conta da mesa. "resultado" é 1, 0 ou -1. Devolve o que aconteceu: "apanhado", "ganhou", "perdeu" ou "empatou".
static func fechar_a_conta(mesa: String, resultado: int, aposta: int, marcado: bool, partida: Object) -> String:
	if aposta > 0:
		partida.feito_hoje.append("aposta_" + mesa)
	if marcado:
		if partida.dado.randi_range(1, 100) <= APANHADO:
			partida.aplicar({"dinheiro": -aposta, "honra": -6, "fama": -4})
			partida.levantar_suspeita(10)
			partida.itens.erase("baralho_marcado")  # o rival rasga
			return "apanhado"
		partida.aplicar({"dinheiro": 0, "honra": -2, "fama": 0})
	var conta := historico(mesa, partida).duplicate()
	conta.ganhas += int(resultado > 0)
	conta.perdidas += int(resultado < 0)
	partida.jogos[mesa] = conta
	# A primeira vitória do dia em cada mesa corre a vila.
	var chave := "venceu_" + mesa
	var novidade: bool = resultado > 0 and not chave in partida.feito_hoje
	if novidade:
		partida.feito_hoje.append(chave)
	partida.aplicar({"dinheiro": aposta * resultado, "honra": 0, "fama": int(novidade)})
	return {1: "ganhou", -1: "perdeu", 0: "empatou"}[resultado]


static func livre(ponto: Vector3) -> bool:
	return LISTA.values().all(func(mesa: Dictionary) -> bool: return ponto.distance_to(mesa.onde) > 3.0)
