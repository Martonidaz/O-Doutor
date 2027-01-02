extends RefCounted
# Como o dinheiro se escrevia em 1878. Por dentro, tudo continua um número inteiro: 1 é mil-réis.


# 12 vira "12$000". De mil em diante, os dois-pontos separam os contos: 1250 vira "1:250$000".
static func escrever(n: int) -> String:
	var sinal := "-" if n < 0 else ""
	n = absi(n)
	if n < 1000:
		return "%s%d$000" % [sinal, n]
	return "%s%d:%03d$000" % [sinal, floori(n / 1000.0), n % 1000]
