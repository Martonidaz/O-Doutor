extends RefCounted
# As coisas da rua que quebram: quanto aguentam, quanto custam, de quem são e onde ficam.
# Só números e listas, para dar para testar sem abrir o jogo. Quem desenha e quebra é vila/quebravel.gd.

# "vida" é quanto golpe aguenta. "raio" é até onde ela chega, em metros, do meio à beirada.
# "caixa" é o tamanho do corpo. "custo" são as moedas que o dono perde.
const TIPOS := {
	"mesa": {"vida": 3, "raio": 0.5, "caixa": Vector3(1.0, 0.8, 0.7), "custo": 4},
	"banca": {"vida": 4, "raio": 0.7, "caixa": Vector3(1.5, 0.9, 0.8), "custo": 8},
	"banco": {"vida": 3, "raio": 0.6, "caixa": Vector3(1.4, 0.5, 0.4), "custo": 3},
	"cercado": {"vida": 3, "raio": 0.8, "caixa": Vector3(2.0, 1.1, 0.15), "custo": 3},
	"vaso": {"vida": 1, "raio": 0.3, "caixa": Vector3(0.5, 0.9, 0.5), "custo": 2},
	"placa": {"vida": 2, "raio": 0.3, "caixa": Vector3(0.9, 1.7, 0.15), "custo": 2},
	"lenha": {"vida": 4, "raio": 0.6, "caixa": Vector3(1.3, 0.8, 0.6), "custo": 2},
	"varal": {"vida": 2, "raio": 0.8, "caixa": Vector3(2.2, 1.7, 0.12), "custo": 3},
	"espantalho": {"vida": 2, "raio": 0.3, "caixa": Vector3(0.5, 1.7, 0.4), "custo": 1},
	"moringa": {"vida": 2, "raio": 0.5, "caixa": Vector3(1.1, 1.3, 0.4), "custo": 6},
	"carrinho": {"vida": 3, "raio": 0.6, "caixa": Vector3(0.8, 0.7, 1.2), "custo": 5},
}
# Em cada cidade: [tipo, onde (contado do centro), giro em graus, dono]. Sem dono, ninguém cobra.
# As pessoas andam em x = -2,2 e 2,2: nada fica a menos de um metro e meio dali.
const NA_VILA := [
	["banca", Vector3(-8.6, 0, 22.7), 0.0, "Zefa"],
	["banco", Vector3(4.8, 0, 25.4), -90.0, ""],
	["cercado", Vector3(-9.5, 0, 18.5), 0.0, "Juca"],
	["vaso", Vector3(4.4, 0, -20.8), 0.0, "Celeste"],
	["placa", Vector3(3.8, 0, 21.8), 180.0, ""],
	["lenha", Vector3(8.4, 0, 22.4), 0.0, "Juca"],
	["varal", Vector3(-6.5, 0, 28.2), 0.0, "Zefa"],
	["espantalho", Vector3(9.0, 0, 27.5), 180.0, ""],
	["moringa", Vector3(-4.3, 0, -12.4), 90.0, "Nicolau"],
	["carrinho", Vector3(6.6, 0, -21.0), 30.0, "Elias"],
]
const NAS_OUTRAS := [
	["banca", Vector3(5.2, 0, -14.6), -90.0, ""],
	["moringa", Vector3(5.2, 0, -12.6), -90.0, ""],
	["carrinho", Vector3(8.6, 0, -14.8), 30.0, ""],
	["mesa", Vector3(-4.2, 0, -5.0), 90.0, ""],
	["lenha", Vector3(7.6, 0, -3.2), 0.0, ""],
	["banco", Vector3(-4.4, 0, 12.2), 90.0, ""],
	["vaso", Vector3(4.6, 0, -18.0), 0.0, ""],
	["placa", Vector3(4.8, 0, 18.6), 180.0, ""],
	["cercado", Vector3(9.0, 0, 29.6), 0.0, ""],
	["varal", Vector3(-9.0, 0, 29.6), 0.0, ""],
	["espantalho", Vector3(-9.5, 0, 32.4), 180.0, ""],
]
const NA_CAPITAL := [
	["mesa", Vector3(-7.0, 0, 1.6), 0.0, ""],
	["banca", Vector3(-9.6, 0, 1.8), 90.0, ""],
	["carrinho", Vector3(-9.0, 0, -1.0), 60.0, ""],
	["banco", Vector3(5.2, 0, 14.2), 90.0, ""],
	["moringa", Vector3(8.0, 0, 14.0), 0.0, ""],
	["lenha", Vector3(10.6, 0, 14.0), 0.0, ""],
	["vaso", Vector3(-6.0, 0, 14.0), 0.0, ""],
	["placa", Vector3(4.8, 0, 25.6), 180.0, ""],
	["varal", Vector3(-9.0, 0, 28.6), 0.0, ""],
	["cercado", Vector3(9.0, 0, 28.6), 0.0, ""],
]
const CHANCE_DE_MOEDA := 0.2


static func da_cidade(i: int, ultima: int) -> Array:
	return NA_VILA if i == 0 else NA_CAPITAL if i == ultima else NAS_OUTRAS


# As moedas escondidas entre as tábuas: de 1 a 3, uma vez em cada cinco.
static func achado(sorte: float) -> int:
	return 0 if sorte >= CHANCE_DE_MOEDA else 1 + floori(sorte / CHANCE_DE_MOEDA * 3)
