extends RefCounted
# O quadro de cada doença: o que ela faz com a cara, o corpo, o andar e a voz de quem a tem.
# Aqui só há números, de 0 (nada) a 1 (muito). Quem os desenha é vila/rosto.gd e vila/corpo.gd, quem os
# faz andar é vila/jeitos.gd, e quem os faz soar é som/som.gd.
# São sinais que qualquer livro de clínica descreve, exagerados para se verem de longe. Não servem para diagnosticar ninguém.

# Na pele: palidez, rubor (febre), amarelo (icterícia), azulado (falta de ar), suor, olheira, olhos_fundos, olho_vermelho,
#   olho_amarelo, nariz_vermelho, labio_seco, gengiva (sangra), lagrima, inchaco (no rosto), manchas.
# No corpo: magreza, barriga, pernas (inchadas), tremor, curva (das costas), fraqueza (o passo encurta).
# juntas: os nós das mãos inchados. perna: o mal que se vê na perna nua.
# mao: onde a mão vai sozinha. tique: o que o corpo faz de tempos em tempos. andar: o passo que a doença impõe.
# voz: tom (1 é o de sempre), rouca, entupida e baixa (em decibéis).
const QUADROS := {
	"maleita": {"amarelo": 0.35, "palidez": 0.3, "rubor": 0.45, "suor": 1.0, "olheira": 0.5, "tremor": 1.0, "curva": 0.2, "fraqueza": 0.6,
		"mao": "abraca", "tique": "calafrio", "voz": {"tom": 0.95, "baixa": 4.0}},
	"resfriado": {"palidez": 0.45, "nariz_vermelho": 1.0, "olho_vermelho": 0.4, "olheira": 0.65, "suor": 0.6, "curva": 0.1, "fraqueza": 0.3,
		"mao": "", "tique": "espirrar", "voz": {"tom": 0.93, "entupida": 1.0, "rouca": 0.45}},
	"disenteria": {"palidez": 0.65, "olhos_fundos": 1.0, "olheira": 0.9, "labio_seco": 1.0, "magreza": 0.5, "suor": 0.25, "curva": 0.38, "fraqueza": 0.75,
		"mao": "barriga", "tique": "colica", "andar": "miudo", "voz": {"tom": 1.03, "baixa": 7.0}},
	"pneumonia": {"rubor": 0.85, "azulado": 0.75, "suor": 0.8, "olheira": 0.5, "curva": 0.26, "fraqueza": 0.7,
		"mao": "peito", "tique": "tossir", "andar": "arrastado", "voz": {"tom": 0.9, "rouca": 0.8, "baixa": 5.0}},
	"escorbuto": {"palidez": 0.5, "gengiva": 1.0, "manchas": 0.7, "olheira": 0.35, "magreza": 0.4, "curva": 0.1, "fraqueza": 0.5,
		"mao": "", "tique": "boca", "andar": "arrastado", "voz": {"tom": 0.97, "baixa": 3.0}},
	# Males demorados.
	"amarelao": {"palidez": 1.0, "amarelo": 0.5, "labio_seco": 0.4, "olheira": 0.6, "magreza": 0.35, "curva": 0.16, "fraqueza": 0.85,
		"mao": "", "tique": "ofegar", "andar": "arrastado", "voz": {"tom": 0.94, "baixa": 6.0}},
	"barriga_dagua": {"barriga": 1.0, "magreza": 0.9, "palidez": 0.4, "amarelo": 0.4, "olho_amarelo": 0.5, "olheira": 0.4, "curva": -0.1, "fraqueza": 0.45,
		"mao": "apoia", "tique": "ofegar", "andar": "pesado", "voz": {"tom": 0.96, "baixa": 3.0}},
	"beriberi": {"pernas": 1.0, "inchaco": 0.45, "palidez": 0.3, "olheira": 0.3, "curva": 0.06, "fraqueza": 0.8,
		"mao": "", "tique": "cambalear", "andar": "pisa_algodao", "voz": {"tom": 0.95, "rouca": 0.3, "baixa": 2.0}},
	"lazaro": {"manchas": 1.0, "inchaco": 0.75, "sem_sobrancelha": 1.0, "curva": 0.12, "fraqueza": 0.2,
		"mao": "esconde", "tique": "desviar", "voz": {"tom": 0.86, "rouca": 0.9, "baixa": 4.0}},
	"engasgo": {"magreza": 1.0, "olhos_fundos": 0.8, "palidez": 0.4, "labio_seco": 0.5, "olheira": 0.4, "fraqueza": 0.45,
		"mao": "garganta", "tique": "engolir", "voz": {"tom": 1.05, "rouca": 0.35, "baixa": 3.0}},
	# A perna que dói.
	"gota": {"dor": 0.9, "rubor": 0.25, "suor": 0.2, "barriga": 0.25, "curva": 0.06, "fraqueza": 0.2, "perna": "gota",
		"mao": "", "tique": "levantar_o_pe", "andar": "manco", "voz": {"tom": 1.02}},
	"enchente": {"olho_vermelho": 1.0, "amarelo": 1.3, "olho_amarelo": 0.8, "rubor": 0.4, "suor": 0.7, "labio_seco": 0.6, "olheira": 0.3, "curva": 0.3, "fraqueza": 0.75,
		"mao": "coxas", "tique": "apertar_a_perna", "andar": "miudo", "voz": {"tom": 0.95, "rouca": 0.35, "baixa": 4.0}},
	"reumatismo": {"palidez": 0.35, "dor": 0.55, "olheira": 0.3, "curva": 0.34, "fraqueza": 0.6, "juntas": 1.0,
		"mao": "cadeiras", "tique": "esfregar_a_junta", "andar": "duro", "voz": {"tom": 0.98, "baixa": 2.0}},
	# Nervos: o corpo não tem nada, e mostra tudo.
	"luto": {"olho_vermelho": 0.9, "lagrima": 1.0, "olheira": 0.8, "palidez": 0.2, "curva": 0.3, "fraqueza": 0.4,
		"mao": "peito", "tique": "solucar", "andar": "arrastado", "voz": {"tom": 0.95, "entupida": 0.3, "baixa": 6.0}},
	"susto": {"palidez": 0.6, "suor": 0.7, "olho_aberto": 1.0, "tremor": 0.4, "curva": 0.05, "fraqueza": 0.0,
		"mao": "peito", "tique": "sobressalto", "andar": "apressado", "voz": {"tom": 1.1}},
	"sem_sono": {"olheira": 1.0, "olho_vermelho": 0.7, "palidez": 0.3, "pesada": 1.0, "curva": 0.16, "fraqueza": 0.35,
		"mao": "", "tique": "bocejar", "andar": "arrastado", "voz": {"tom": 0.9, "baixa": 3.0}},
	"vozes": {"olho_aberto": 0.6, "olheira": 0.4, "curva": 0.1, "fraqueza": 0.0,
		"mao": "cabeca", "tique": "escutar", "voz": {"tom": 1.0, "baixa": 8.0}},
	"delirio": {"rubor": 1.0, "suor": 1.0, "olho_vermelho": 0.5, "olho_aberto": 0.5, "amarelo": 0.25, "tremor": 0.7, "curva": 0.14, "fraqueza": 0.5,
		"mao": "", "tique": "delirar", "andar": "bebado", "voz": {"tom": 1.05, "rouca": 0.3}},
	# Quem chega trocando as pernas.
	"bebedeira": {"rubor": 0.6, "nariz_vermelho": 0.8, "olho_vermelho": 0.7, "pesada": 0.7, "suor": 0.3, "curva": 0.1, "fraqueza": 0.2,
		"mao": "", "tique": "solucinho", "andar": "bebado", "voz": {"tom": 0.92, "rouca": 0.25}},
	"sol": {"rubor": 0.9, "labio_seco": 1.0, "olhos_fundos": 0.7, "magreza": 0.6, "curva": 0.24, "fraqueza": 0.7,
		"mao": "testa", "tique": "cambalear", "andar": "bebado", "voz": {"tom": 0.97, "rouca": 0.5, "baixa": 5.0}},
	"pancada": {"galo": 1.0, "palidez": 0.5, "pesada": 0.35, "curva": 0.14, "fraqueza": 0.3,
		"mao": "cabeca", "tique": "enjoo", "andar": "bebado", "voz": {"tom": 0.94, "baixa": 4.0}},
	"falta": {"tremor": 1.0, "suor": 1.0, "palidez": 0.55, "olheira": 0.6, "olho_aberto": 0.4, "curva": 0.12, "fraqueza": 0.25,
		"mao": "abraca", "tique": "calafrio", "andar": "apressado", "voz": {"tom": 1.02, "rouca": 0.3}},
	# Feridas.
	"corte": {"palidez": 0.5, "suor": 0.4, "dor": 0.7, "curva": 0.2, "fraqueza": 0.25, "ferida": "corte",
		"mao": "segura", "tique": "gemer", "voz": {"tom": 1.03, "baixa": 1.0}},
	"queimadura": {"rubor": 0.4, "suor": 0.6, "dor": 1.0, "curva": 0.12, "fraqueza": 0.1, "ferida": "queimadura",
		"mao": "estende", "tique": "soprar", "andar": "apressado", "voz": {"tom": 1.08}},
	"osso": {"palidez": 0.65, "suor": 0.5, "dor": 0.9, "curva": 0.16, "fraqueza": 0.25, "ferida": "osso",
		"mao": "segura", "tique": "gemer", "andar": "miudo", "voz": {"tom": 1.02, "baixa": 2.0}},
	"cobra": {"palidez": 0.75, "suor": 0.9, "dor": 0.8, "pesada": 0.5, "labio_seco": 0.4, "curva": 0.26, "fraqueza": 0.7, "ferida": "cobra",
		"mao": "", "tique": "enjoo", "andar": "manco", "voz": {"tom": 0.95, "rouca": 0.3, "baixa": 5.0}},
	"bala": {"palidez": 1.0, "azulado": 0.35, "suor": 0.9, "dor": 1.0, "pesada": 0.4, "curva": 0.42, "fraqueza": 0.9, "ferida": "bala",
		"mao": "segura", "tique": "gemer", "andar": "arrastado", "voz": {"tom": 0.92, "rouca": 0.4, "baixa": 7.0}},
}
# O que cada resposta acrescenta: quem tosse tosse, seja qual for a doença. É isto que separa dois doentes do mesmo mal.
const DOS_SINAIS := {
	"calafrio": {"tremor": 0.5, "suor": 0.35}, "barriga": {"curva": 0.1, "magreza": 0.15}, "tosse": {"azulado": 0.15},
	"gengiva": {"gengiva": 0.6}, "palidez": {"palidez": 0.45}, "barriga_alta": {"barriga": 0.5}, "dormencia": {"fraqueza": 0.15},
	"engolir": {"magreza": 0.3}, "perda": {"lagrima": 0.5, "olho_vermelho": 0.3}, "aperto": {"suor": 0.25}, "noites": {"olheira": 0.4},
	"bafo": {"nariz_vermelho": 0.4, "rubor": 0.2}, "galo": {"galo": 0.8}, "prato": {"magreza": 0.3}, "mao_treme": {"tremor": 0.5},
	"dedao": {"dor": 0.2}, "batata_da_perna": {"fraqueza": 0.15}, "agua_suja": {"olho_vermelho": 0.2}, "pula_de_junta": {"juntas": 0.4},
}
const PALAVRAS: Array[String] = ["mao", "tique", "andar", "ferida", "perna", "voz"]
const SARA := [1.0, 0.55, 0.3, 0.12]  # quanto sobra da doença em cada dia depois do remédio certo
const LAVRA := [1.0, 1.1, 1.2, 1.3]  # e quanto ela cresce sem ele


# O quadro de um doente: a doença, o que ele respondeu e a fase (1 a 3). "quem" faz cada um sofrer do seu jeito.
static func de(doenca: String, sinais: Dictionary, fase: int, quem: String, quanto := 1.0) -> Dictionary:
	if not QUADROS.has(doenca) or quanto <= 0.0:
		return {}
	var base: Dictionary = QUADROS[doenca]
	var forca := quanto * (0.7 + 0.15 * fase)  # 0,85 no começo, 1 na segunda fase e 1,15 na última
	var quadro := {"doenca": doenca, "quanto": quanto}
	for campo: String in base:
		if not campo in PALAVRAS:
			quadro[campo] = float(base[campo]) * forca * vezes(quem, campo)
	for sinal: String in sinais:
		if sinais[sinal] and DOS_SINAIS.has(sinal):
			var mais: Dictionary = DOS_SINAIS[sinal]
			for campo: String in mais:
				quadro[campo] = minf(float(quadro.get(campo, 0.0)) + float(mais[campo]) * forca * vezes(quem, campo), 1.3)
	for campo in PALAVRAS:
		if base.has(campo):
			quadro[campo] = base[campo]
	if quadro.has("voz"):
		quadro.voz = quadro.voz.duplicate()  # a tabela é fixa, e na vila em comum quem visita muda o atendimento no lugar
	if sinais.get("tosse", false) and not doenca in ["pneumonia", "resfriado"]:
		quadro.tique = "tossir"
	# Quase bom, o corpo já não dobra nem para: some o passo da doença, e depois o tique.
	if quanto < 0.5:
		quadro.erase("andar")
		quadro.erase("mao")
	if quanto < 0.2:
		quadro.erase("tique")
	return quadro


# Entre 0,75 e 1,25, sempre o mesmo para a mesma pessoa e o mesmo sinal.
static func vezes(quem: String, campo: String) -> float:
	return 0.75 + absi(hash(quem + campo)) % 1000 / 2000.0


# Quanto resta da doença "dias" depois da consulta. "sarou" é se o desfecho foi bom.
static func quanto_resta(dias: int, sarou: bool) -> float:
	if sarou:
		return SARA[dias] if dias < SARA.size() else 0.0
	return LAVRA[mini(dias, LAVRA.size() - 1)]


# O quadro de alguém da vila hoje, pelo que está escrito no prontuário. "casos" é a lista dos atendimentos dele.
# Antes de a notícia chegar ninguém sabe se o remédio serviu, mas o corpo sabe: o caso pendente conta o desfecho.
static func na_vila(casos: Array, pendente: Dictionary, retorno: Dictionary, hoje: int, quem: String) -> Dictionary:
	if casos.is_empty():
		return {}
	var ultimo: Dictionary = casos[-1]
	if ultimo.get("tipo", "doente") in ["bicho", "pedido"]:
		return {}
	var dias := maxi(0, hoje - int(ultimo.dia))
	var desfecho: String = ultimo.desfecho if ultimo.desfecho != "" else pendente.get("desfecho", "")
	if desfecho == "morreu":
		return {}
	var sarou := desfecho in ["certo", "serviu", "milagre", "outra"]
	if not retorno.is_empty():
		sarou = false
	elif not sarou and dias > 6:  # passou sozinho, ou foi se tratar longe
		return {}
	var fase: int = retorno.get("fase", ultimo.get("fase", 1))
	var quadro := de(ultimo.doenca, {}, fase, quem, quanto_resta(dias, sarou))
	if not quadro.is_empty() and ultimo.get("tipo", "") == "ferida":
		quadro.curativo = true
	elif quadro.is_empty() and ultimo.get("tipo", "") == "ferida" and dias <= 9:
		quadro = {"doenca": ultimo.doenca, "quanto": 0.0, "ferida": ultimo.doenca, "curativo": true}
	return quadro


# Depois do remédio: o curativo fica, a dor cede um pouco, e a cor ainda demora a voltar.
static func aliviado(antes: Dictionary, acao: String) -> Dictionary:
	var quadro := antes.duplicate()
	quadro.curativo = acao == "operar"
	for campo: String in ["suor", "dor", "tremor", "lagrima"]:
		if quadro.has(campo):
			quadro[campo] *= 0.45
	if acao == "ouvir":  # quem foi ouvido se endireita
		quadro.curva = 0.0
		quadro.erase("mao")
	return quadro
