extends RefCounted
# O que a rua apronta sem avisar: roubo, assalto, emboscada, briga dos outros e bêbados que tomam partido.
# Só números e listas, para dar para testar sem abrir o jogo.

const POR_DIA := 5  # acasos, no máximo
const PRIMEIRO := Vector2(35.0, 80.0)  # segundos de rua até o primeiro do dia
const SEGUINTES := Vector2(60.0, 120.0)
const PENDE_DE_VERDADE := 15  # daqui para cima o bêbado defende; do mesmo tanto para baixo, ataca


# "ladrao" e "assalto" multiplicam: quem governa a Câmara decide quem a polícia vê.
# Quanto pesa cada acaso agora. Zero é "não acontece". A chance de cada um é o seu peso dividido pela soma.
static func pesos(dia: int, noite: bool, dinheiro: int, honra: int, mal_queridos: int, ladrao := 1, assalto := 1, no_mato := false) -> Dictionary:
	if dia < 2:
		return {"encontrao": 2, "fera": 3 if no_mato else 0}  # no primeiro dia a vila ainda está sendo educada
	return {
		# Quem mostra dinheiro chama ladrão: um ponto a cada 25 moedas, até quatro.
		"roubo": 0 if dinheiro < 5 else ladrao * (3 + mini(floori(dinheiro / 25.0), 4)),
		"assalto": 0 if dinheiro < 8 or dia < 3 else assalto * (6 if noite else 2),
		# Emboscada não é azar: é a conta do que o doutor fez.
		"emboscada": 0 if dia < 4 or (mal_queridos == 0 and honra > -20) else 2 + mini(mal_queridos, 3) + (2 if honra <= -40 else 0),
		"briga": 3,
		# Quem não é querido leva mais esbarrão: um ponto a cada 20 de honra negativa.
		"encontrao": 0 if no_mato else 4 + mini(maxi(0, floori(-honra / 20.0)), 3),
		"fera": 7 if no_mato else 3 if noite else 0,
	}


# Uma roleta: cada peso é uma fatia, e "sorte", de 0 a 1, é onde a bolinha para.
static func sortear(quanto: Dictionary, sorte: float) -> String:
	var soma := 0
	for nome: String in quanto:
		soma += int(quanto[nome])
	var onde := sorte * soma
	for nome: String in quanto:
		onde -= int(quanto[nome])
		if onde < 0:
			return nome
	return ""


static func quanto_rouba(dinheiro: int, sorte: float) -> int:
	return clampi(roundi(dinheiro * lerpf(0.15, 0.35, sorte)), mini(dinheiro, 3), 30)


# O assaltante pede mais que o ladrão leva, porque ele pede olhando nos olhos.
static func quanto_exige(dinheiro: int) -> int:
	return clampi(ceili(dinheiro * 0.4), mini(dinheiro, 8), 50)


# --- Os bêbados --------------------------------------------------------------

# Para que lado ele pende. A amizade pesa inteira, a fama vale metade e a honra, um terço.
static func pende(afinidade: int, fama: int, honra: int) -> int:
	return afinidade + roundi((fama - 50) / 2.0) + roundi(honra / 3.0)


# "defende", "ataca" ou "olha". Nem o maior amigo é certeza: ele está bêbado.
static func lado(quanto: int, sorte: float) -> String:
	if quanto >= PENDE_DE_VERDADE and sorte < minf(0.3 + quanto / 120.0, 0.95):
		return "defende"
	if quanto <= -PENDE_DE_VERDADE and sorte < minf(0.25 - quanto / 120.0, 0.9):
		return "ataca"
	return "olha"


# A chance de separar dois que brigam: ajuda quem fala bem, quem é conhecido e quem é querido dos dois.
static func chance_de_apartar(convence: int, afinidade_media: int) -> int:
	return clampi(convence + 10 + roundi(afinidade_media / 4.0), 10, 95)
