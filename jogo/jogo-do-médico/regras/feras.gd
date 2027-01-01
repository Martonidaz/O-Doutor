extends RefCounted
# Como briga cada bicho do mato: quanta vida tem, quanto demora para dar o bote e quando desiste.
# Só números, para dar para testar sem abrir o jogo. Quem corre e morde é vila/bicho.gd.

# "ronda": a quantos metros ele gira em volta do médico. "espera": segundos girando até resolver pular.
# "arma": segundos abaixado antes do pulo, que é o aviso. "bote": metros por segundo no pulo.
# "larga": com esta vida ele desiste e foge. "couro": quantas moedas paga o curtume.
const LISTA := {
	"cobra": {"vida": 2, "ronda": 1.8, "espera": Vector2(1.2, 2.2), "arma": 0.6, "bote": 6.0, "larga": 0, "couro": 3},
	"teiu": {"vida": 2, "ronda": 1.8, "espera": Vector2(1.0, 2.0), "arma": 0.45, "bote": 6.0, "larga": 1, "couro": 2},
	"caititu": {"vida": 3, "ronda": 3.0, "espera": Vector2(1.0, 2.2), "arma": 0.55, "bote": 8.0, "larga": 1, "couro": 5},
	"jacare": {"vida": 7, "ronda": 2.4, "espera": Vector2(1.6, 3.0), "arma": 0.7, "bote": 7.0, "larga": 2, "couro": 12},
	"onca": {"vida": 6, "ronda": 3.4, "espera": Vector2(1.2, 2.6), "arma": 0.5, "bote": 9.5, "larga": 1, "couro": 15},
	"pintada": {"vida": 9, "ronda": 3.6, "espera": Vector2(1.0, 2.2), "arma": 0.45, "bote": 10.5, "larga": 1, "couro": 30},
}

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
