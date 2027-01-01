extends RefCounted
# O que fazer agora para a história andar. Só a decisão: quem mostra são o menu e a vila.


# A cena da história vem primeiro, porque só aparece uma por dia. Depois os doentes, que vão embora ao anoitecer.
static func passo(historia: bool, paciente: bool, convite: bool, missao: bool) -> String:
	if historia:
		return "historia"
	if paciente:
		return "paciente"
	if convite:
		return "convite"
	return "missao" if missao else "dormir"
