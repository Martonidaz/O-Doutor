extends RefCounted
# As contas de quem joga acompanhado: interceder pelo outro, decidir uma cena em grupo e de quem cada morador gosta mais.
# Nada daqui abre conexão nem mostra tela. Quem fala com a rede é rede/tratos.gd e rede/cenas.gd.

const AMIGO := 45  # o mesmo "amigo" de regras/convivio.gd: a partir desta afinidade um morador pode ter preferência por alguém
const POR_APOIO := 5  # pontos de chance a mais para cada colega que defende a mesma resposta
const DO_PREFERIDO := 10  # e para quem fala com uma pessoa que o prefere
const MAIOR_CHANCE := 95


# --- Interceder --------------------------------------------------------------

# Só ajuda quem tem mais nome do que o outro: ninguém melhora a fama alheia com uma fama pior.
static func pode_falar_bem(minha_fama: int, fama_dele: int) -> bool:
	return minha_fama > fama_dele


# Quanto mais nome e mais honra, mais o povo escuta. Quanto mais procurado ele é, menos.
static func chance_de_falar_bem(minha_fama: int, minha_honra: int, suspeita_dele: int) -> int:
	return clampi(roundi(40 + 0.4 * minha_fama + 0.2 * minha_honra - 0.4 * suspeita_dele), 10, 90)


# Se o povo escuta: um quarto da diferença vira fama dele, e a polícia esfria um pouco.
static func ganho_de_fama(minha_fama: int, fama_dele: int) -> int:
	return clampi(roundi((minha_fama - fama_dele) / 4.0), 1, 15)


static func alivio(ganho: int) -> int:
	return 10 + ganho


# Emprestar o nome custa, dando certo ou não: 1, e mais 1 a cada 25 de suspeita dele.
static func custo_de_falar_bem(suspeita_dele: int) -> int:
	return 1 + floori(maxi(0, suspeita_dele) / 25.0)


# Assumir a culpa é certo: metade da suspeita dele passa para você.
static func culpa_que_passa(suspeita_dele: int) -> int:
	return ceili(maxi(0, suspeita_dele) / 2.0)


# --- O preferido -------------------------------------------------------------

# "afinidades" é {número do doutor: quanto a pessoa gosta dele}. Devolve 0 se não há amigo, ou se há empate.
static func preferido(afinidades: Dictionary) -> int:
	var melhor := 0
	var maior := AMIGO - 1
	for quem: int in afinidades:
		if afinidades[quem] > maior:
			maior = afinidades[quem]
			melhor = quem
		elif afinidades[quem] == maior and melhor != 0:
			melhor = -absi(melhor)  # empate no alto: ninguém é o preferido, até aparecer um maior
	return maxi(melhor, 0)


# --- Decidir uma cena --------------------------------------------------------

# "votos" é {número do doutor: {"escolha": a resposta, "chance": quanto ele convence}}.
# Ganha a mais votada. No empate, a resposta de quem a pessoa da cena prefere; se não há, a de quem chamou para a cena.
# Quem fala por todos é quem tem a maior chance entre os que defendem a resposta.
static func decidir(votos: Dictionary, prefere: int, chamou: int) -> Dictionary:
	if votos.is_empty():
		return {}
	var conta := {}
	for quem: int in votos:
		conta[votos[quem].escolha] = conta.get(votos[quem].escolha, 0) + 1
	var maior: int = conta.values().max()
	var na_frente: Array = conta.keys().filter(func(escolha: int) -> bool: return conta[escolha] == maior)
	var escolha: int = na_frente.min()
	for quem: int in [chamou, prefere]:  # o último da lista manda mais
		if votos.has(quem) and votos[quem].escolha in na_frente:
			escolha = votos[quem].escolha
	var apoiaram: Array = votos.keys().filter(func(quem: int) -> bool: return votos[quem].escolha == escolha)
	apoiaram.sort()
	var fala: int = apoiaram[0]
	for quem: int in apoiaram:
		if chance_em_grupo(votos[quem].chance, 1, quem == prefere) > chance_em_grupo(votos[fala].chance, 1, fala == prefere):
			fala = quem
	return {"escolha": escolha, "apoiaram": apoiaram, "fala": fala,
		"chance": chance_em_grupo(votos[fala].chance, apoiaram.size(), fala == prefere)}


# A chance de quem fala, mais os apoios e a preferência. Nunca passa de 95, e nunca fica abaixo da dele.
static func chance_em_grupo(chance: int, apoiam: int, e_o_preferido: bool) -> int:
	return maxi(chance, mini(MAIOR_CHANCE, chance + POR_APOIO * (apoiam - 1) + (DO_PREFERIDO if e_o_preferido else 0)))
