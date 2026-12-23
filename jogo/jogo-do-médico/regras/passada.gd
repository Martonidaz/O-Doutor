extends RefCounted
# A matemática do jeito de andar. Aqui não há boneco: só ângulos e medidas.

# abre: quanto a perna vai para a frente, em radianos, andando a 1,4 m/s
# bracos: quanto os braços acompanham (1 é igual às pernas)
# ginga: o tronco pende para a perna de apoio, em radianos
# torce: os ombros giram contra o quadril
# inclina: o corpo vai para a frente (ou para trás, se negativo)
# pula: metros a mais para cima em cada passo
# manca: de 0 a 1, quanto a perna direita abre menos e o corpo cai para o lado dela
# arqueia: as pernas abertas para os lados, em radianos
# tomba: o corpo balança devagar, fora do ritmo dos passos
const JEITOS := {
	"comum": {"abre": 0.40, "bracos": 0.8, "ginga": 0.02, "torce": 0.05},
	"firme": {"abre": 0.46, "bracos": 1.2, "ginga": 0.0, "torce": 0.03, "inclina": -0.03},
	"altivo": {"abre": 0.38, "bracos": 0.45, "ginga": 0.015, "torce": 0.03, "inclina": -0.08},
	"pesado": {"abre": 0.30, "bracos": 0.6, "ginga": 0.085, "torce": 0.06, "inclina": -0.04, "arqueia": 0.05},
	"miudo": {"abre": 0.22, "bracos": 0.5, "ginga": 0.03, "torce": 0.02, "inclina": 0.04},
	"arrastado": {"abre": 0.17, "bracos": 0.35, "ginga": 0.04, "torce": 0.02, "inclina": 0.10},
	"manco": {"abre": 0.34, "bracos": 0.6, "ginga": 0.03, "torce": 0.05, "manca": 1.0},
	"gingado": {"abre": 0.40, "bracos": 1.1, "ginga": 0.07, "torce": 0.17, "inclina": -0.03},
	"apressado": {"abre": 0.36, "bracos": 1.1, "ginga": 0.01, "torce": 0.06, "inclina": 0.11},
	"saltitante": {"abre": 0.50, "bracos": 1.3, "ginga": 0.03, "torce": 0.08, "pula": 0.07},
	"vaqueiro": {"abre": 0.36, "bracos": 0.7, "ginga": 0.075, "torce": 0.08, "arqueia": 0.13},
	"leve": {"abre": 0.36, "bracos": 0.6, "ginga": 0.045, "torce": 0.10},
	"bebado": {"abre": 0.30, "bracos": 0.9, "ginga": 0.06, "torce": 0.10, "tomba": 0.13},
}


# Quanto a perna abre nesta velocidade. Correr abre mais, até um limite.
static func abertura(jeito: Dictionary, velocidade: float) -> float:
	return jeito.abre * clampf(velocidade / 1.4, 0.0, 1.75)


# Quantos radianos o ciclo avança por metro, para o pé não escorregar no chão.
# A perna é um compasso: aberto em "a" para cada lado, um passo cobre 2 × perna × sen(a).
# Um ciclo (TAU radianos) são dois passos, ou 4 × perna × sen(a) metros.
static func cadencia(perna: float, a: float) -> float:
	return TAU / (4.0 * perna * sin(maxf(a, 0.08)))


# Quanto o quadril desce com as pernas abertas: a perna inclinada alcança menos altura.
static func queda(perna: float, a: float) -> float:
	return perna * (1.0 - cos(a))
