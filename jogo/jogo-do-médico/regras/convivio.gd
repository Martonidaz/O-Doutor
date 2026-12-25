extends RefCounted
# Como a vila recebe o médico em casa: as contas de intimidade, horário e reputação.
# Só números e listas, para dar para testar sem abrir o jogo.

# Quanto cada período do dia pesa na porta. Chamar de madrugada custa caro até para um conhecido.
const PESO_DA_HORA := {"manha": 0, "tarde": 0, "noite": -10, "madrugada": -45}
const COMECO_DO_SERAO := 19.2
const HORA_POR_VISITA := 0.8  # depois do último doente, cada casa visitada gasta 48 minutos
const FIM_DO_SERAO := 23.6


static func periodo(hora: float) -> String:
	if hora < 11.0:
		return "manha"
	if hora <= 18.2:
		return "tarde"
	return "noite" if hora < 21.5 else "madrugada"


static func hora_do_serao(visitas: int) -> float:
	return minf(COMECO_DO_SERAO + HORA_POR_VISITA * visitas, FIM_DO_SERAO)


# Os degraus da afinidade, do pior ao melhor, e o menor número de cada um. Vão de -100 a 100.
const DEGRAUS := {"inimigo": -100, "estranho": -15, "conhecido": 15, "amigo": 45, "compadre": 75}


# O que a pessoa sente por você em uma palavra.
static func nivel(intimidade: int) -> String:
	var degrau := "inimigo"
	for nome: String in DEGRAUS:
		if intimidade >= DEGRAUS[nome]:
			degrau = nome
	return degrau


# "amigo" ou mais: vale para amigo e para compadre.
static func alcanca(intimidade: int, degrau: String) -> bool:
	return intimidade >= DEGRAUS[degrau]


# A soma que decide a porta. A intimidade pesa inteira; a fama e a honra são só o que se ouviu dizer.
static func acolhida(intimidade: int, jeito: int, fama: int, honra: int, quando: String, bebado := false) -> int:
	return intimidade + jeito + roundi((fama - 50) / 2.5) + roundi(honra / 10.0) + int(PESO_DA_HORA[quando]) - (20 if bebado else 0)


static func reacao(soma: int) -> String:
	if soma >= 30:
		return "convida"
	return "porta" if soma >= 0 else "frio"


# Uma vez ou outra a pessoa está em casa e não ouve. A conta é fixa: chamar de novo não muda a sorte.
static func ocupado(id: String, dia: int, quando: String) -> bool:
	return absi(hash("%s %d %s" % [id, dia, quando])) % 100 < 22


# As cenas que podem acontecer agora nesta casa, ainda não vividas. As da própria pessoa vêm primeiro.
static func cenas_para(cenas: Array, id: String, como: String, quando: String, marcas: Array, vividas: Array) -> Array:
	var servem := cenas.filter(func(cena: Dictionary) -> bool:
		return cena.como == como and cena.get("quem", id) == id and not cena.id in vividas \
			and quando in cena.get("quando", [quando]) and not cena.get("senao", "") in marcas)
	var proprias := servem.filter(func(cena: Dictionary) -> bool: return cena.has("quem"))
	return servem if proprias.is_empty() else proprias


static func favor_de(favores: Array, id: String, intimidade: int, marcas: Array, feitos: Array) -> Dictionary:
	for favor: Dictionary in favores:
		if favor.quem == id and not favor.id in feitos and intimidade >= int(favor.get("intimidade", 8)) \
				and not favor.get("senao", "") in marcas:
			return favor
	return {}
