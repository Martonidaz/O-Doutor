extends RefCounted
# O catálogo de doenças, os sinais de cada uma e a conta de Bayes com várias doenças.
# Os números são inventados para o jogo; não são dados médicos.

# "chance": de cada 100 pessoas que procuram o consultório, quantas têm a doença.
const DOENCAS := {
	"maleita": {"nome": "maleita", "chance": 0.25, "remedio": "quinino"},
	"resfriado": {"nome": "um resfriado forte", "chance": 0.35, "remedio": "repouso"},
	"disenteria": {"nome": "disenteria", "chance": 0.18, "remedio": "soro"},
	"pneumonia": {"nome": "pneumonia", "chance": 0.12, "remedio": "xarope"},
	"escorbuto": {"nome": "escorbuto", "chance": 0.10, "remedio": "limao"},
}

# De cada 100 pessoas com a doença, quantas têm o sinal.
const SINAIS := {
	"calafrio": {"maleita": 0.90, "resfriado": 0.20, "disenteria": 0.15, "pneumonia": 0.35, "escorbuto": 0.05},
	"barriga": {"maleita": 0.20, "resfriado": 0.10, "disenteria": 0.90, "pneumonia": 0.10, "escorbuto": 0.20},
	"tosse": {"maleita": 0.10, "resfriado": 0.60, "disenteria": 0.05, "pneumonia": 0.90, "escorbuto": 0.10},
	"gengiva": {"maleita": 0.05, "resfriado": 0.03, "disenteria": 0.05, "pneumonia": 0.03, "escorbuto": 0.85},
	"baco": {"maleita": 0.70, "resfriado": 0.05, "disenteria": 0.10, "pneumonia": 0.05, "escorbuto": 0.05},
	"pulmao": {"maleita": 0.05, "resfriado": 0.10, "disenteria": 0.03, "pneumonia": 0.85, "escorbuto": 0.05},
}
const PERGUNTAS: Array[String] = ["calafrio", "barriga", "tosse", "gengiva"]


# A chance de cada doença antes de qualquer pergunta. Na chuva a água empoça, o mosquito
# nasce e a maleita pesa o dobro. A água que sobe também lava a toca do rato, e a febre da enchente dobra com ela. Dividir pelo total faz a soma voltar a ser 1.
# "doencas" e "sinais" são os do consultório de todo dia. Os outros tipos de atendimento, em regras/casos.gd,
# passam as suas tabelas e usam a mesma conta.
static func de_saida(chove := false, doencas := DOENCAS) -> Dictionary:
	var pesos := {}
	var total := 0.0
	for doenca: String in doencas:
		pesos[doenca] = doencas[doenca].chance * (2.0 if chove and doenca in ["maleita", "enchente"] else 1.0)
		total += pesos[doenca]
	for doenca: String in pesos:
		pesos[doenca] /= total
	return pesos


# Sorteia a doença e depois cada sinal, que depende dela.
static func sortear(dado: RandomNumberGenerator, chove := false, doencas := DOENCAS, tabela := SINAIS) -> Dictionary:
	var saida := de_saida(chove, doencas)
	var doenca := ""
	var sorteio := dado.randf()
	for candidata: String in doencas:
		doenca = candidata
		sorteio -= saida[candidata]
		if sorteio < 0:
			break
	return {"doenca": doenca, "sinais": sinais_de(doenca, dado, tabela)}


static func sinais_de(doenca: String, dado: RandomNumberGenerator, tabela := SINAIS) -> Dictionary:
	var sinais := {}
	for sinal: String in tabela:
		sinais[sinal] = dado.randf() < tabela[sinal][doenca]
	return sinais


# A chance de cada doença, dadas as respostas já ouvidas: {"tosse": true, ...}.
# "riscadas" são as doenças cujo remédio já falhou neste doente: a chance delas é zero.
static func chances(respostas: Dictionary, chove := false, doencas := DOENCAS, tabela := SINAIS, riscadas := []) -> Dictionary:
	var pesos := de_saida(chove, doencas)
	var total := 0.0
	for doenca: String in doencas:
		var peso: float = 0.0 if doenca in riscadas else pesos[doenca]
		for sinal: String in respostas:
			var parte: float = tabela[sinal][doenca]
			peso *= parte if respostas[sinal] else 1.0 - parte
		pesos[doenca] = peso
		total += peso
	for doenca: String in pesos:
		pesos[doenca] /= total
	return pesos


# O resfriado passa sozinho. As outras pioram sem o remédio certo.
static func e_grave(doenca: String) -> bool:
	return doenca != "resfriado"
