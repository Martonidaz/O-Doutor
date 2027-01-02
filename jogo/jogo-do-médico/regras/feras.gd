extends RefCounted
# Como briga cada bicho do mato: quanta vida tem, quanto demora para dar o bote e quando desiste.
# Só números, para dar para testar sem abrir o jogo. Quem corre e morde é vila/bicho.gd.

# "ronda": a quantos metros ele gira em volta do médico. "espera": segundos girando até resolver pular.
# "arma": segundos abaixado antes do pulo, que é o aviso. "bote": metros por segundo no pulo.
# "larga": com esta vida ele desiste e foge. O que ele deixa está em regras/despojos.gd.
const LISTA := {
	"cobra": {"vida": 2, "ronda": 1.8, "espera": Vector2(1.2, 2.2), "arma": 0.6, "bote": 6.0, "larga": 0},
	"teiu": {"vida": 2, "ronda": 1.8, "espera": Vector2(1.0, 2.0), "arma": 0.45, "bote": 6.0, "larga": 1},
	"caititu": {"vida": 3, "ronda": 3.0, "espera": Vector2(1.0, 2.2), "arma": 0.55, "bote": 8.0, "larga": 1},
	"jacare": {"vida": 7, "ronda": 2.4, "espera": Vector2(1.6, 3.0), "arma": 0.7, "bote": 7.0, "larga": 2},
	"onca": {"vida": 6, "ronda": 3.4, "espera": Vector2(1.2, 2.6), "arma": 0.5, "bote": 9.5, "larga": 1},
	"pintada": {"vida": 9, "ronda": 3.6, "espera": Vector2(1.0, 2.2), "arma": 0.45, "bote": 10.5, "larga": 1},
}

# Dois bichos da mesma espécie não são iguais. O porte muda a briga, a conversa e o que ele deixa.
# "vida" soma. "dano", "espera" e "arma" multiplicam. "tamanho" é o do corpo. "teima" sai da chance de qualquer conversa.
const PORTES := {
	"mirrado": {"vida": -1, "dano": 0.75, "espera": 0.85, "arma": 1.2, "tamanho": 0.84, "teima": -10},
	"comum": {"vida": 0, "dano": 1.0, "espera": 1.0, "arma": 1.0, "tamanho": 1.0, "teima": 0},
	"grande": {"vida": 2, "dano": 1.25, "espera": 1.15, "arma": 0.95, "tamanho": 1.18, "teima": 12},
}
const SORTE_DO_PORTE: Array[String] = ["comum", "mirrado", "comum", "grande", "comum", "mirrado"]  # de cada seis, três são comuns

# Com bicho também se conversa. Cada número é a chance, em cem, no primeiro nível. Quem não tem o jeito não entende dele:
# a cobra não escuta grito nem quer carne, e por isso o que serve é ficar parado.
const CONVERSA := {
	"cobra": {"acalmar": 70},
	"teiu": {"espantar": 70, "acalmar": 25, "distrair": 55},
	"caititu": {"espantar": 45, "acalmar": 15, "distrair": 40},
	"jacare": {"espantar": 10, "acalmar": 20, "distrair": 60},
	"onca": {"espantar": 50, "acalmar": 10, "distrair": 55},
	"pintada": {"espantar": 20, "acalmar": 5, "distrair": 45},
}
const ISCA := "caca"  # o que se joga para distrair: uma carne da despensa
const POR_NIVEL := 8  # bichos ensina a acalmar e a distrair. Intimidação ensina a espantar
const FERIDO := 20  # com metade da vida ele pensa em ir embora


# Sai do nome do bicho: é sorteado uma vez, e o mesmo bicho tem sempre o mesmo porte.
static func porte_de(nome: String) -> String:
	return SORTE_DO_PORTE[absi(hash(nome)) % SORTE_DO_PORTE.size()]


# Os números da espécie, já com o porte deste bicho.
static func ficha(tipo: String, porte: String) -> Dictionary:
	var dele: Dictionary = LISTA[tipo]
	var muda: Dictionary = PORTES[porte]
	var vida := maxi(1, int(dele.vida) + int(muda.vida))
	return dele.merged({
		"vida": vida,
		"espera": dele.espera * float(muda.espera),
		"arma": float(dele.arma) * float(muda.arma),
		"larga": mini(int(dele.larga), vida - 1),
	}, true)


static func dano(quanto: int, porte: String) -> int:
	return roundi(quanto * float(PORTES[porte].dano))


static func entende(tipo: String, jeito: String) -> bool:
	return CONVERSA.has(tipo) and CONVERSA[tipo].has(jeito)


# "nivel" é o da habilidade que serve para este jeito. "medo" é o da arma que está na mão, e só pesa para espantar.
static func chance(jeito: String, tipo: String, porte: String, nivel: int, medo := 0, ferido := false) -> int:
	if not entende(tipo, jeito):
		return 0
	var soma: int = int(CONVERSA[tipo][jeito]) + POR_NIVEL * (nivel - 1) - int(PORTES[porte].teima)
	if jeito == "espantar":
		soma += roundi(medo / 2.0)
	if ferido:
		soma += FERIDO
	return clampi(soma, 5, 95)


# Quem aparece no caminho. A onça-pintada só vem para quem já está na estrada há uma semana.
static func quem_vem(dia: int, no_mato: bool, na_agua: bool, sorte: float) -> String:
	if na_agua:
		return "jacare"
	if dia < 2:
		return "teiu" if sorte < 0.4 else "caititu"
	var fila := ["caititu", "caititu", "onca", "cobra", "teiu"] if no_mato else ["onca", "onca", "caititu"]
	if dia >= 7:
		fila.append("pintada")
	return fila[mini(floori(sorte * fila.size()), fila.size() - 1)]
