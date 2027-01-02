extends RefCounted
# Os tipos de atendimento: além do doente de todo dia, males demorados, feridas, nervos, bebedeira, bichos e pedidos.
# Aqui só há tabelas e contas. Quem guarda o que aconteceu é a Partida, e os textos estão em textos/atendimentos.json.
# Os números são inventados para o jogo, e os tratamentos também: nada aqui serve como informação médica.

const Doencas = preload("res://regras/doencas.gd")

# "peso": a frequência do tipo entre quem chega. "dia": a partir de quando aparece.
# "conta" é a habilidade que dá perguntas, e "pratica", a que o atendimento também ensina.
# Em "exames", cada um pede um nível de examinar ou um item comprado.
const TIPOS := {
	"doente": {"peso": 48, "dia": 1, "doencas": Doencas.DOENCAS, "sinais": Doencas.SINAIS, "perguntas": Doencas.PERGUNTAS,
		"remedios": ["quinino", "soro", "xarope", "limao", "repouso"]},
	"demorado": {"peso": 13, "dia": 3,
		"doencas": {
			"amarelao": {"nome": "amarelão", "chance": 0.38, "remedio": "ferro"},
			"barriga_dagua": {"nome": "barriga-d'água", "chance": 0.24, "remedio": "vermifugo"},
			"beriberi": {"nome": "beribéri", "chance": 0.20, "remedio": "feijao"},
			"lazaro": {"nome": "mal de Lázaro", "chance": 0.10, "remedio": "cuidado"},
			"engasgo": {"nome": "mal de engasgo", "chance": 0.08, "remedio": "caldo"},
		},
		"sinais": {
			"palidez": {"amarelao": 0.92, "barriga_dagua": 0.45, "beriberi": 0.30, "lazaro": 0.10, "engasgo": 0.35},
			"barriga_alta": {"amarelao": 0.25, "barriga_dagua": 0.90, "beriberi": 0.15, "lazaro": 0.03, "engasgo": 0.10},
			"dormencia": {"amarelao": 0.05, "barriga_dagua": 0.05, "beriberi": 0.88, "lazaro": 0.70, "engasgo": 0.05},
			"engolir": {"amarelao": 0.03, "barriga_dagua": 0.05, "beriberi": 0.05, "lazaro": 0.03, "engasgo": 0.95},
			"mancha": {"amarelao": 0.05, "barriga_dagua": 0.05, "beriberi": 0.05, "lazaro": 0.92, "engasgo": 0.03},
			"reflexo": {"amarelao": 0.05, "barriga_dagua": 0.05, "beriberi": 0.90, "lazaro": 0.30, "engasgo": 0.05},
			"ovos": {"amarelao": 0.85, "barriga_dagua": 0.80, "beriberi": 0.15, "lazaro": 0.15, "engasgo": 0.15},
		},
		"perguntas": ["palidez", "barriga_alta", "dormencia", "engolir"],
		"exames": {"mancha": {"nivel": 2, "item": "lupa"}, "reflexo": {"item": "martelo_de_reflexo"}, "ovos": {"item": "microscopio"}},
		"remedios": ["ferro", "vermifugo", "feijao", "cuidado", "caldo", "repouso"]},
	# A queixa é uma só, a perna que dói, e a pista é onde: no dedão, na batata da perna ou pulando de junta em junta.
	# "Enchente" é a leptospirose, que só foi descrita em 1886. Em 1878 ela não tinha este nome, nem remédio.
	"pernas": {"peso": 9, "dia": 2,
		"doencas": {
			"gota": {"nome": "gota", "chance": 0.38, "remedio": "colchico", "grave": false},
			"enchente": {"nome": "febre da enchente", "chance": 0.27, "remedio": "agua_e_vigia"},
			"reumatismo": {"nome": "reumatismo", "chance": 0.35, "remedio": "salgueiro", "grave": false},
		},
		"sinais": {
			"dedao": {"gota": 0.90, "enchente": 0.04, "reumatismo": 0.12},
			"batata_da_perna": {"gota": 0.08, "enchente": 0.90, "reumatismo": 0.20},
			"agua_suja": {"gota": 0.12, "enchente": 0.88, "reumatismo": 0.15},
			"pula_de_junta": {"gota": 0.10, "enchente": 0.10, "reumatismo": 0.88},
			"olho_de_gema": {"gota": 0.03, "enchente": 0.75, "reumatismo": 0.04},
			"sopro": {"gota": 0.05, "enchente": 0.06, "reumatismo": 0.55},
		},
		"perguntas": ["dedao", "batata_da_perna", "agua_suja", "pula_de_junta"],
		"exames": {"olho_de_gema": {"nivel": 1}, "sopro": {"nivel": 2}},
		"remedios": ["colchico", "agua_e_vigia", "salgueiro", "sangria", "repouso"]},
	"nervos": {"peso": 11, "dia": 2, "pratica": "carisma", "leves": true,
		"doencas": {
			"luto": {"nome": "tristeza de luto", "chance": 0.32, "remedio": "conversa"},
			"susto": {"nome": "nervoso de susto", "chance": 0.28, "remedio": "respirar"},
			"sem_sono": {"nome": "falta de sono", "chance": 0.18, "remedio": "sono"},
			"vozes": {"nome": "o mal de ouvir vozes", "chance": 0.12, "remedio": "companhia"},
			"delirio": {"nome": "delírio de maleita", "chance": 0.10, "remedio": "quinino", "grave": true},
		},
		"sinais": {
			"perda": {"luto": 0.95, "susto": 0.20, "sem_sono": 0.15, "vozes": 0.25, "delirio": 0.10},
			"aperto": {"luto": 0.35, "susto": 0.90, "sem_sono": 0.25, "vozes": 0.30, "delirio": 0.30},
			"noites": {"luto": 0.60, "susto": 0.55, "sem_sono": 0.97, "vozes": 0.60, "delirio": 0.70},
			"escuta": {"luto": 0.10, "susto": 0.05, "sem_sono": 0.08, "vozes": 0.95, "delirio": 0.75},
			"testa": {"luto": 0.03, "susto": 0.08, "sem_sono": 0.05, "vozes": 0.05, "delirio": 0.95},
		},
		"perguntas": ["perda", "aperto", "noites", "escuta"],
		"exames": {"testa": {"nivel": 1}},
		"remedios": ["conversa", "respirar", "sono", "companhia", "quinino", "asilo"]},
	"bebado": {"peso": 7, "dia": 2,
		"doencas": {
			"bebedeira": {"nome": "bebedeira, e só", "chance": 0.52, "remedio": "repouso", "grave": false},
			"sol": {"nome": "fome e sol na cabeça", "chance": 0.20, "remedio": "soro"},
			"pancada": {"nome": "pancada na cabeça", "chance": 0.16, "remedio": "vigia"},
			"falta": {"nome": "tremor de quem parou de beber", "chance": 0.12, "remedio": "caldo"},
		},
		"sinais": {
			"bafo": {"bebedeira": 0.97, "sol": 0.30, "pancada": 0.55, "falta": 0.08},
			"galo": {"bebedeira": 0.12, "sol": 0.10, "pancada": 0.88, "falta": 0.10},
			"prato": {"bebedeira": 0.35, "sol": 0.92, "pancada": 0.25, "falta": 0.50},
			"mao_treme": {"bebedeira": 0.20, "sol": 0.25, "pancada": 0.15, "falta": 0.95},
			"pupila": {"bebedeira": 0.04, "sol": 0.04, "pancada": 0.85, "falta": 0.05},
		},
		"perguntas": ["bafo", "galo", "prato", "mao_treme"],
		"exames": {"pupila": {"nivel": 3, "item": "lampiao_de_exame"}},
		"remedios": ["repouso", "soro", "vigia", "caldo", "sangria"]},
	"bicho": {"peso": 11, "dia": 2, "conta": "animais", "pratica": "animais",
		"doencas": {
			"colica": {"nome": "cólica", "chance": 0.32, "remedio": "andar"},
			"bicheira": {"nome": "bicheira", "chance": 0.28, "remedio": "limpar_ferida"},
			"espinho": {"nome": "espinho no pé", "chance": 0.20, "remedio": "tirar_espinho", "grave": false},
			"verme": {"nome": "verme", "chance": 0.14, "remedio": "vermifugo"},
			"raiva": {"nome": "raiva", "chance": 0.06, "remedio": "isolar"},
		},
		"sinais": {
			"olha_a_barriga": {"colica": 0.93, "bicheira": 0.10, "espinho": 0.08, "verme": 0.40, "raiva": 0.10},
			"mosca": {"colica": 0.10, "bicheira": 0.95, "espinho": 0.20, "verme": 0.10, "raiva": 0.15},
			"manca": {"colica": 0.10, "bicheira": 0.30, "espinho": 0.95, "verme": 0.10, "raiva": 0.40},
			"magro": {"colica": 0.15, "bicheira": 0.25, "espinho": 0.10, "verme": 0.92, "raiva": 0.35},
			"baba": {"colica": 0.08, "bicheira": 0.03, "espinho": 0.02, "verme": 0.05, "raiva": 0.97},
		},
		"perguntas": ["olha_a_barriga", "mosca", "manca", "magro"],
		"exames": {"baba": {"nivel": 1}},
		"remedios": ["andar", "limpar_ferida", "tirar_espinho", "vermifugo", "isolar"]},
	# Na ferida não há o que adivinhar: ela está à vista. O que decide é o que se faz, e em que ordem.
	"ferida": {"peso": 12, "dia": 2,
		"doencas": {
			"corte": {"nome": "um corte de facão", "remedio": "curativo", "base": 30,
				"passos": {"apertar": 15, "limpar": 20, "costurar": 15, "gole": 5, "tala": -5, "garrote": -10}},
			"queimadura": {"nome": "uma queimadura", "remedio": "curativo", "base": 35,
				"passos": {"refrescar": 25, "limpar": 10, "quieto": 10, "gole": 5, "apertar": -15, "banha": -20}},
			"osso": {"nome": "um braço quebrado", "remedio": "curativo", "base": 30,
				"passos": {"tala": 30, "quieto": 10, "gole": 10, "limpar": 0, "apertar": -10, "puxao": -20}},
			"cobra": {"nome": "uma picada de cobra", "remedio": "curativo", "base": 10, "fase": 2,
				"passos": {"quieto": 25, "limpar": 10, "refrescar": 0, "gole": -15, "garrote": -25, "chupar": -20}},
			"bala": {"nome": "um tiro", "remedio": "curativo", "base": -20, "fase": 2,
				"passos": {"apertar": 15, "pinca": 25, "limpar": 15, "costurar": 5, "gole": 5, "garrote": -10}},
		},
		"sinais": {}, "perguntas": [], "remedios": ["curativo", "malfeito"]},
	"pedido": {"peso": 10, "dia": 3, "doencas": {}, "sinais": {}, "perguntas": [], "remedios": []},
}

# Em moedas. Os cinco remédios do começo têm o preço em regras/partida.gd.
const CUSTOS := {"ferro": 2, "vermifugo": 2, "feijao": 1, "cuidado": 1, "caldo": 1, "limpar_ferida": 1, "colchico": 2, "salgueiro": 2, "agua_e_vigia": 1}
# O que só se faz com a maleta: os vidros, o metal e a linha. O resto sai das mãos, da cozinha ou da conversa.
const REMEDIOS_DA_MALETA: Array[String] = ["quinino", "xarope", "ferro", "vermifugo", "cuidado", "limpar_ferida", "tirar_espinho", "sangria", "colchico", "salgueiro"]
const EXAMES_DA_MALETA: Array[String] = ["pulmao", "sopro", "mancha", "reflexo", "ovos", "pupila"]
const PASSOS_DA_MALETA: Array[String] = ["costurar", "pinca", "gole"]
# Remédios que nunca servem, e o que fazem à honra na hora.
const CRUEIS := {"asilo": -8, "sangria": -3}
const PASSOS_POSSIVEIS := 4  # o que dá tempo de fazer antes que o sangue decida sozinho
const COSTURA_SUJA := -15  # fechar a ferida antes de limpar
const FASE_FINAL := 3
const BICHOS: Array[String] = ["cabra", "jumento", "cachorro"]
# Quem tem papel na história ou na feira não morre: é levado para a capital, e volta outro dia.
const NAO_MORREM: Array[String] = ["Tonho", "Luzia", "Januario", "Tiao", "Filo", "Iria", "Venancio", "Belmira", "Osorio"]


# --- Procurar nas tabelas ----------------------------------------------------

static func ficha_da(doenca: String) -> Dictionary:
	for tipo: String in TIPOS:
		if TIPOS[tipo].doencas.has(doenca):
			return TIPOS[tipo].doencas[doenca]
	return {}


static func remedio_de(doenca: String) -> String:
	return ficha_da(doenca).remedio


static func nome_de(doenca: String) -> String:
	return ficha_da(doenca).nome


# Grave é o que piora sem o remédio certo. Nos nervos, quase nada mata; no resto, quase tudo.
static func grave(doenca: String) -> bool:
	if Doencas.DOENCAS.has(doenca):
		return Doencas.e_grave(doenca)
	return ficha_da(doenca).get("grave", not TIPOS.nervos.doencas.has(doenca))


# --- Quem chega --------------------------------------------------------------

# Sorteia uma chave de {"nome": peso}, com um número de 0 a 1.
static func sortear_por_peso(pesos: Dictionary, sorte: float) -> String:
	var total := 0.0
	for nome: String in pesos:
		total += pesos[nome]
	var resto := sorte * total
	for nome: String in pesos:
		resto -= pesos[nome]
		if resto < 0:
			return nome
	return pesos.keys()[-1]


# O mesmo tipo especial não vem duas vezes seguidas.
static func pesos_dos_tipos(dia: int, anterior := "") -> Dictionary:
	var pesos := {}
	for tipo: String in TIPOS:
		if dia >= TIPOS[tipo].dia and (tipo == "doente" or tipo != anterior):
			pesos[tipo] = TIPOS[tipo].peso
	return pesos


# O tiro quase não chega a quem mal sabe examinar: a família leva para longe. A fama de mão boa é que traz.
static func pesos_das_feridas(medicina: int) -> Dictionary:
	return {"corte": 36, "queimadura": 22, "osso": 22, "cobra": 12, "bala": 4 * medicina}


# --- Feridas -----------------------------------------------------------------

# De 5 a 95. Cada passo certo soma, cada passo errado tira, e a mão treinada vale 10 pontos por nível.
static func chance_da_ferida(ferida: String, passos: Array, medicina: int, itens: Array, maca: bool, fase := 0) -> int:
	var ficha := ficha_da(ferida)
	var soma: int = ficha.base + 10 * (medicina - 1)
	for passo: String in passos:
		soma += ficha.passos[passo]
	if "costurar" in passos and not "limpar" in passos.slice(0, passos.find("costurar")):
		soma += COSTURA_SUJA
	if "pinca" in passos and "pincas" in itens:
		soma += 10
	if maca:
		soma += 5
	soma -= 10 * maxi(0, fase - int(ficha.get("fase", 1)))
	return clampi(soma, 5, 95)


# --- A doença anda -----------------------------------------------------------

# Na primeira fase, o remédio certo sempre cura. Depois, cada fase perdida custa caro.
static func chance_de_salvar(fase: int, prescrever: int) -> int:
	return 100 if fase <= 1 else mini((80 if fase == 2 else 50) + 5 * (prescrever - 1), 95)


# Quem viaja com ferida feia nem sempre chega.
static func chance_da_estrada(fase: int) -> int:
	return 100 if fase <= 1 else 65 if fase == 2 else 40


# O que acontece com o doente depois do desfecho: "" (acabou ali), "piora" ou "morre". "sorte" vai de 0 a 1.
static func depois(caso: Dictionary, sorte: float) -> String:
	var fase: int = caso.get("fase", 1)
	if caso.acao == "admitir":
		return "morre" if caso.get("tipo", "") == "ferida" and sorte * 100 >= chance_da_estrada(fase) else ""
	match caso.desfecho:
		"certo", "serviu":
			# Na ferida a sorte já foi jogada, com a chance que estava na tela.
			var cura := 100 if caso.get("tipo", "") == "ferida" else chance_de_salvar(fase, caso.get("prescrever", 1))
			return "morre" if sorte * 100 >= cura else ""
		"errado", "doente":
			if not grave(caso.doenca):
				return ""
			return "morre" if fase >= FASE_FINAL else "piora"
		"veneno":
			return "morre" if fase >= 2 else "piora"
	return ""


# --- O doente lembra ---------------------------------------------------------

# Que lembrança ficou da última vez: "boa", "ma", "franca", "enganado" ou "" para quem ainda não sabe.
static func lembranca(ultimo: Dictionary) -> String:
	if ultimo.is_empty() or ultimo.desfecho == "":
		return ""
	if ultimo.get("descoberto", false) or ultimo.desfecho == "veneno":
		return "enganado"
	if ultimo.acao == "admitir":
		return "franca"
	return "ma" if ultimo.desfecho in ["errado", "doente", "morreu"] else "boa"


# Quem saiu bom paga um quinto a mais. Quem saiu mal desconfia do preço.
static func paga(lembra: String) -> float:
	return {"boa": 1.2, "ma": 0.8, "enganado": 0.6}.get(lembra, 1.0)


# De 0 a 1. A amizade, de -100 a 100, tira ou põe até 10 pontos.
static func chance_de_pechincha(lembra: String, amizade: int) -> float:
	return clampf(0.15 + {"boa": -0.10, "ma": 0.35, "enganado": 0.55}.get(lembra, 0.0) - amizade / 1000.0, 0.02, 0.9)
