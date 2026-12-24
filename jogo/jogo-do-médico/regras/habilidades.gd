extends RefCounted
# A árvore das habilidades: três troncos, os ramos de cada um, e quanto cada nível muda no jogo.
# Aqui só há contas. Quem guarda os pontos é a Partida, e os textos estão em textos/habilidades.json.
# No nível 1 nenhuma conta muda nada: todo mundo começa no jogo de sempre.

const ARVORE := {
	"comunicacao": ["oratoria", "intimidacao", "carisma"],
	"medicina": ["medicina", "prescrever", "plantas", "alquimia"],
	"corpo": ["saude", "vigor", "montaria", "animais"],
}
# Nomes que também valem em Partida.nivel() e Partida.praticar(). A persuasão se chama "oratoria"
# desde o passo 3, e é assim que está nas partidas guardadas.
const TAMBEM := {"persuasao": "oratoria", "examinar": "medicina", "ervas": "plantas", "farmacia": "alquimia"}

# Os jeitos de receitar. "vezes" multiplica o pagamento de quem sarou; "nivel" é o de prescrever que abre o jeito.
const JEITOS := {
	"simples": {"nivel": 1, "vezes": 1.0, "honra": 0, "fama": 0},
	"graca": {"nivel": 1, "vezes": 0.0, "honra": 4, "fama": 2, "pratica": "carisma"},
	"explicar": {"nivel": 2, "vezes": 1.0, "honra": 2, "fama": 1, "pratica": "oratoria"},
	"caro": {"nivel": 3, "vezes": 2.0, "honra": -4, "fama": -2, "pratica": "intimidacao"},
}

# A chance de pegar a doença de quem você atendeu. Maleita e escorbuto não passam de pessoa para pessoa.
const CONTAGIO := {"resfriado": 0.12, "disenteria": 0.08, "pneumonia": 0.08}
const MALEITA_NA_CHUVA := 0.06  # por noite: quem passa é o mosquito
const AGUA_DO_ACUDE := 0.15
const APERTA := 70  # daqui para cima, a fome e a sede atrapalham
const ENFRAQUECE := 0.6  # o que sobra do fôlego com fome, com sede ou doente


static func todas() -> Array[String]:
	var lista: Array[String] = []
	for tronco: String in ARVORE:
		lista.append_array(ARVORE[tronco])
	return lista


static func chave(nome: String) -> String:
	return TAMBEM.get(nome, nome)


# --- Comunicação -------------------------------------------------------------

# Quem já tem fama de mau assusta mais: cada 10 pontos de honra negativa valem 1.
static func chance_de_intimidar(intimidacao: int, vigor: int, honra: int) -> int:
	return mini(25 + 12 * (intimidacao - 1) + 4 * (vigor - 1) + roundi(maxi(0, -honra) / 10.0), 95)


# Quem é querido compra mais barato: 3% a menos por nível, e nunca de graça.
static func preco_para(moedas: int, carisma: int) -> int:
	return maxi(mini(moedas, 1), roundi(moedas * (1.0 - 0.03 * (carisma - 1))))


# Só aumenta o que é bom. A antipatia continua inteira.
static func simpatia(quanto: int, carisma: int) -> int:
	return roundi(quanto * (1.0 + 0.1 * (carisma - 1))) if quanto > 0 else quanto


# --- Medicina ----------------------------------------------------------------

# O olho treinado vê um sinal antes de perguntar no nível 4, e dois no nível 5.
static func sinais_de_vista(medicina: int) -> int:
	return maxi(0, medicina - 3)


static func jeitos_para(prescrever: int) -> Array[String]:
	var lista: Array[String] = []
	for jeito: String in JEITOS:
		if prescrever >= JEITOS[jeito].nivel:
			lista.append(jeito)
	return lista


# O que chega dias depois de um tratamento, conforme o jeito de receitar e o nível de quem receitou.
static func efeito_da_receita(efeito: Dictionary, desfecho: String, jeito: String, prescrever: int) -> Dictionary:
	var novo := efeito.duplicate()
	if desfecho == "certo":
		novo.dinheiro = roundi((novo.dinheiro + prescrever - 1) * JEITOS[jeito].vezes)
	elif desfecho == "errado":
		# Quem foi avisado do risco cobra menos. Quem pagou caro cobra o dobro.
		var peso := 2.0 if jeito == "caro" else 0.5 if jeito == "explicar" or prescrever >= 4 else 1.0
		novo.honra = roundi(novo.honra * peso)
		novo.fama = roundi(novo.fama * peso)
	return novo


# --- Corpo -------------------------------------------------------------------

# Cada nível de saúde tira 15% do risco. Quem está fraco adoece uma vez e meia mais.
static func chance_de_adoecer(base: float, saude: int, fraco: bool) -> float:
	return base * (1.0 - 0.15 * (saude - 1)) * (1.5 if fraco else 1.0)


static func dias_de_cama(saude: int) -> int:
	return 4 if saude < 3 else 3 if saude < 5 else 2


# Quantos segundos dá para correr sem parar.
static func folego_total(vigor: int, fraco: bool) -> float:
	return (14.0 + 4.0 * (vigor - 1)) * (ENFRAQUECE if fraco else 1.0)


static func dano_sofrido(dano: int, vigor: int) -> int:
	return roundi(dano * (1.0 - 0.06 * (vigor - 1)))


static func pressa(vigor: int) -> float:
	return 1.0 + 0.03 * (vigor - 1)


# --- Bichos ------------------------------------------------------------------
# "amizade" vai de 0 a 100 e é daquele bicho. "arisco" e "bravo" também vão de 0 a 100 e são do jeito dele.

# Um bicho manso (arisco 0) aceita sempre. Cada nível soma 15 pontos, e a amizade vale a metade.
static func chance_de_carinho(animais: int, amizade: int, arisco: int) -> int:
	return clampi(100 - arisco + 15 * (animais - 1) + roundi(amizade / 2.0), 0, 100)


# A chance de um bicho bravo avançar em quem chega perto demais. Bicho manso (bravo 0) nunca avança.
static func chance_de_ataque(animais: int, amizade: int, bravo: int) -> int:
	return clampi(bravo - 10 * (animais - 1) - roundi(amizade / 2.0), 0, 100)


# "exige" é o nível de montaria que o animal pede. Quem entende de bicho (nível 3) monta um degrau acima.
static func aceita_sela(montaria: int, animais: int, exige: int) -> bool:
	return montaria + (1 if animais >= 3 else 0) >= exige


# Quem sabe chegar assusta menos: o bicho foge de uma distância 15% menor por nível.
static func distancia_do_medo(metros: float, animais: int) -> float:
	return metros * (1.0 - 0.15 * (animais - 1))
