extends RefCounted
# O baú do Bento: o que existe para vestir e o que ele já viveu para ganhar cada peça.
# Roupa do baú não muda conta nenhuma do jogo. Só o pijama muda, e ele não mora no baú: veja regras/estado.gd. Os nomes e os textos estão em textos/guarda_roupa.json.

const Estado = preload("res://regras/estado.gd")
const Dupla = preload("res://regras/dupla.gd")

# Com estas o jogo começa: a aparência que Bento tem na abertura.
const NO_COMECO := {"roupa": "anselmo", "chapeu": "preto", "barba": "limpo", "pescoco": "sem_pescoco", "lembranca": "sem_lembranca", "cabelo": "curto"}

# Uma regra vazia vale desde o primeiro dia. "marcas" pede uma delas, e não todas.
const PECAS := {
	"roupa": {
		"anselmo": {},
		"camisa": {},
		"linho": {"item": "paleto"},
		"guarda_po": {"marcas": ["bexiga_isolou"]},
		"gibao": {"marcas": ["sereno_vive"]},
		"casaca": {"marcas": ["politica_aceitou"]},
		"xadrez": {"item": "camisa_xadrez"},
		"colete": {"item": "colete"},
		"poncho": {"item": "poncho"},
		"fraque": {"item": "fraque"},
		"gibao_de_veado": {"item": "gibao_de_veado"},
		"vestido": {},
	},
	"chapeu": {
		"preto": {},
		"sem_chapeu": {},
		"coco": {"marcas": ["bode_verdade"]},
		"palha": {"marcas": ["retirantes_acolhidos"]},
		"couro": {"marcas": ["damiao_vive", "damiao_calou"]},
		"cartola": {"item": "cartola"},
		"panama": {"item": "panama"},
		"boina": {"item": "boina"},
		"cascavel": {"item": "chapeu_de_couro"},
	},
	"barba": {
		"limpo": {},
		"bigode": {"dia": 4},
		"cavanhaque": {"dia": 7},
		"cheia": {"dia": 10},
		"comprida": {"ano": 1885},
	},
	"pescoco": {
		"sem_pescoco": {},
		"rabiola": {"marcas": ["pipa_defendeu", "pipa_subiu"]},
		"lenco": {"marcas": ["cravina_nome"]},
		"saquinho": {"marcas": ["bexiga_vendeu"]},
		"rosario": {"marcas": ["defunto_milagre", "capela_mandou"]},
		"gravata": {"item": "gravata"},
		"chita": {"item": "lenco_de_chita"},
		"dente": {"item": "dente_no_cordao"},
	},
	"lembranca": {
		"sem_lembranca": {},
		"estrela": {"marcas": ["meninos_amigos", "meninos_igreja"]},
		"corrente": {"marcas": ["mapa_assinou", "sereno_traido"]},
		"luto": {"marcas": ["cena_dose"]},
		"oculos": {"marcas": ["clara_verdade", "clara_heroi"]},
		"flor": {"item": "flor"},
		"monoculo": {"item": "monoculo"},
	},
	"cabelo": {
		"curto": {},
		"raspado": {},
		"cheio": {"dia": 5},
		"trancas": {"dia": 8},
		"grisalho": {"ano": 1885},
		"rabo": {},
		"coque": {},
		"comprido": {},
	},
}

# O vestido é dela, e a barba é dele. O resto do baú serve para os dois.
const SO_DELA: Array[String] = ["vestido"]
const SO_DELE: Array[String] = ["barba"]

# Nestas cenas alguém fala do paletó do doutor Anselmo. Bento vai com ele, seja qual for a roupa do dia.
const CENAS_DO_PALETO: Array[String] = ["pipa", "retirantes", "damiao", "capela", "porta"]


static func ganhou(regra: Dictionary, partida: Object) -> bool:
	if partida.dia < regra.get("dia", 1) or partida.ano < regra.get("ano", 0):
		return false
	if regra.has("item") and not regra.item in partida.itens:
		return false
	return not regra.has("marcas") or regra.marcas.any(func(marca: String) -> bool: return marca in partida.marcas)


# Os lugares do corpo que quem está jogando pode mudar.
static func lugares(partida: Object) -> Array:
	return PECAS.keys().filter(func(lugar: String) -> bool: return not (partida.e_ela() and lugar in SO_DELE))


# Tudo o que existe para aquele lugar do corpo, já ganho ou não.
static func pecas_de(lugar: String, partida: Object) -> Array:
	return PECAS[lugar].keys().filter(func(peca: String) -> bool: return partida.e_ela() or not peca in SO_DELA)


# O que já dá para vestir naquele lugar do corpo.
static func no_bau(lugar: String, partida: Object) -> Array:
	return pecas_de(lugar, partida).filter(func(peca: String) -> bool:
		return ganhou(PECAS[lugar][peca], partida) or lugar == "cabelo" and partida.aparencia.cabelo == peca)  # quem criou o personagem já chega penteado


static func usar(lugar: String, peca: String, partida: Object) -> void:
	if not peca in no_bau(lugar, partida) or partida.aparencia[lugar] == peca:
		return
	partida.aparencia[lugar] = peca
	partida.feito_hoje.append("vestiu_" + peca)  # a vila só estranha no dia em que é novidade


# Tira o chapéu e lembra qual era, ou põe de volta o último. Não é roupa nova: a vila não comenta.
static func mudar_chapeu(partida: Object) -> void:
	if partida.aparencia.chapeu != "sem_chapeu":
		partida.chapeu_tirado = partida.aparencia.chapeu
		partida.aparencia.chapeu = "sem_chapeu"
	else:
		# O que foi trocado na feira não volta: fica o preto, que todo baú tem.
		partida.aparencia.chapeu = partida.chapeu_tirado if partida.chapeu_tirado in no_bau("chapeu", partida) else NO_COMECO.chapeu


# As peças que chegaram desde a última vez. Cada uma é anunciada uma vez só.
static func novas(partida: Object) -> Array:
	var chegaram := []
	for lugar: String in lugares(partida):
		for peca: String in no_bau(lugar, partida):
			if PECAS[lugar][peca] and ganhou(PECAS[lugar][peca], partida) and not peca in partida.pecas_vistas:
				partida.pecas_vistas.append(peca)
				chegaram.append(peca)
	return chegaram


# O que se vê no corpo agora. O pijama tapa a roupa escolhida, que continua guardada para depois.
static func no_corpo(partida: Object) -> Dictionary:
	return vestido(Dupla.corpo_de_agora(partida), partida.e_ela(), partida.meu_nome())


# O mesmo, para quem ficou esperando.
static func no_corpo_do_outro(partida: Object) -> Dictionary:
	return vestido(partida.dupla.outro, not partida.e_ela(), Dupla.nome_de(1 - partida.dupla.agora, partida.dupla))


# A roupa escolhida, sem o pijama: é com ela que se entra numa cena da história.
static func de_rua(partida: Object) -> Dictionary:
	return partida.aparencia.merged({"ela": partida.e_ela(), "letra": partida.meu_nome().left(1).to_upper()})


# "letra" é a que Cravina borda no lenço.
static func vestido(de_quem: Dictionary, ela: bool, nome: String) -> Dictionary:
	var corpo: Dictionary = de_quem.aparencia.merged({"ela": ela, "letra": nome.left(1).to_upper()})
	if de_quem.de_pijama:
		corpo.merge({"roupa": "pijama", "chapeu": "touca", "pescoco": "sem_pescoco", "lembranca": "sem_lembranca"}, true)
	corpo.barba_por_fazer = Estado.passou(de_quem.asseio, "barba")
	corpo.cabelo_grande = Estado.passou(de_quem.asseio, "cabelo")
	return corpo


static func para_a_cena(aparencia: Dictionary, cena: String) -> Dictionary:
	return aparencia.merged({"roupa": "anselmo"}, true) if cena in CENAS_DO_PALETO else aparencia
