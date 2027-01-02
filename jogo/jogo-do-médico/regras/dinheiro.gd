extends RefCounted
# Como se escrevia o dinheiro no Império. A Partida guarda um número inteiro, e cada 1 vale 1 mil-réis.
# O cifrão separa os mil-réis dos réis, e os dois-pontos separam os contos: um conto são mil mil-réis.
# 12 vira "12$000", e 1250 vira "1:250$000", que se lê "um conto e duzentos e cinquenta mil-réis".

const CONTO := 1000


static func escrever(n: int) -> String:
	var sinal := "-" if n < 0 else ""
	var valor := absi(n)
	if valor < CONTO:
		return "%s%d$000" % [sinal, valor]
	# A divisão de inteiros joga o resto fora, e o % é o resto. %03d põe zeros na frente: 1005 é "1:005$000".
	return "%s%d:%03d$000" % [sinal, valor / CONTO, valor % CONTO]


# Com o sinal sempre à vista, para o que se ganha e o que se perde: "+12$000" ou "-4$000".
static func com_sinal(n: int) -> String:
	return ("+" if n >= 0 else "") + escrever(n)
