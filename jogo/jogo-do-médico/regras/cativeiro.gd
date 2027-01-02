extends RefCounted
# As contas de quem vive cativo na vila e quer ser livre: o preço, o juiz, a fuga, a ação de liberdade e o castigo.
# Gente não se compra para o jogador em lugar nenhum deste arquivo. O que se paga aqui é a liberdade, e ela vai para quem a pediu.
# Os textos estão em textos/cativeiro.json, e quem põe as pessoas na rua é vila/cativeiro.gd.

const Calendario = preload("res://regras/calendario.gd")

# "valor" é o que um avaliador honesto diria, em mil-réis (1 moeda). "peculio" é o que a pessoa já juntou, e "noite",
# o que ela junta por noite. "aceita" são os caminhos que ela quer. "com" é quem só sai junto: a lei de 1871 proíbe separar.
const GENTE := {
	"isidora": {"senhor": "Honorio", "cidade": 0, "valor": 600, "peculio": 520, "noite": 2, "aceita": ["completar", "juiz", "conversa"]},
	"filomena": {"senhor": "Teodorico", "cidade": 1, "valor": 1200, "peculio": 1060, "noite": 3, "com": "evaristo", "aceita": ["completar", "juiz", "conversa", "fuga"]},
	"evaristo": {"senhor": "Teodorico", "cidade": 1, "conta_de": "filomena", "com": "filomena"},
	"malaquias": {"senhor": "Hermengarda", "cidade": 2, "valor": 0, "peculio": 40, "noite": 0, "aceita": ["acao"]},
	"jeronimo": {"senhor": "Florencio", "cidade": 3, "valor": 800, "peculio": 660, "noite": 3, "aceita": ["completar", "juiz", "conversa", "fuga"]},
}
const CAMINHOS: Array[String] = ["completar", "juiz", "conversa", "fuga"]
const PROVAS: Array[String] = ["navio", "batismo", "anuncio"]  # as da ação de Malaquias
const PEDE_A_MAIS := 1.5  # o senhor pede metade a mais do que vale
const PARADOS := 0.7  # e aceita menos, quando ninguém pega na enxada
const PETICAO := 15  # moedas de papel selado e escrivão
const DIAS_DO_JUIZ := 3
const DIAS_DA_ACAO := 4
const DIAS_ENTRE_PEDIDOS := 5
const PRIMEIRO_CASTIGO := 4  # o dia
const DIAS_ENTRE_CASTIGOS := 3
const BASTA := 3  # castigos impedidos até o povo cruzar os braços
const SUSPENSO := 10  # dias sem feitor depois da queixa
const SUSPEITA_DA_FUGA := 12
const ABOLICAO := -31327  # 25 de março de 1884, no Ceará
const GREVE := -32480  # 27 de janeiro de 1881, a praia de Fortaleza
const PRAIA: Array[String] = ["vicente", "gregorio", "germana"]  # os jangadeiros a convencer
# O que cada jeito de ajudar muda no nome do doutor.
const PAGA := {
	"completar": {"honra": 8, "fama": 3}, "juiz": {"honra": 8, "fama": 4}, "conversa": {"honra": 6, "fama": 4},
	"fuga": {"honra": 10, "fama": 0}, "acao": {"honra": 12, "fama": 6},
}
const LEMBRANCAS := {"sabinada": ["sab_forte", "sab_decreto", "sab_fogo"], "quebra_quilos": ["qq_feira", "qq_livro"]}


static func novo() -> Dictionary:
	var gente := {}
	for id: String in GENTE:
		gente[id] = {"situacao": "cativo", "como": "", "peculio": int(GENTE[id].get("peculio", 0)), "ferido": false, "conhece": false}
	return {"gente": gente, "processos": {}, "precos": {}, "pediu": {}, "provas": [], "castigo": {}, "ultimo": 0, "impedidos": 0,
		"queixa": false, "suspenso_ate": 0, "parou": false, "praia": []}


# --- Quem é quem -------------------------------------------------------------

static func cativo(p: Node, id: String) -> bool:
	return p.cativeiro.gente[id].situacao == "cativo"


# De quem é a conta: a de Evaristo está com Filomena.
static func conta_de(id: String) -> String:
	return GENTE[id].get("conta_de", id)


static func junto_de(id: String) -> Array[String]:
	var lista: Array[String] = [id]
	if GENTE[id].has("com"):
		lista.append(GENTE[id].com)
	return lista


static func aceita(id: String, caminho: String) -> bool:
	return caminho in GENTE[conta_de(id)].aceita


# --- O preço -----------------------------------------------------------------

static func peculio(p: Node, id: String) -> int:
	return int(p.cativeiro.gente[conta_de(id)].peculio)


# O que o senhor pede. Se o juiz já disse o preço, é o do juiz, e o senhor não pode recusar.
static func preco(p: Node, id: String) -> int:
	var qual := conta_de(id)
	if p.cativeiro.precos.has(qual):
		return int(p.cativeiro.precos[qual])
	return ceili(GENTE[qual].valor * PEDE_A_MAIS * (PARADOS if p.cativeiro.parou else 1.0))


static func falta(p: Node, id: String) -> int:
	return maxi(0, preco(p, id) - peculio(p, id))


# Três avaliadores. O do senhor exagera para cima, o de quem quer ser livre, para baixo, e o do cartório fica perto.
static func laudos(valor: int, sorte: float) -> Array[int]:
	return [ceili(valor * PEDE_A_MAIS), roundi(valor * lerpf(0.9, 1.1, sorte)), roundi(valor * 0.7)]


# O do meio. Quem exagera não muda a conta: só troca de lugar na fila.
static func mediana(numeros: Array[int]) -> int:
	var em_ordem := numeros.duplicate()
	em_ordem.sort()
	return em_ordem[em_ordem.size() / 2]


# --- Os caminhos -------------------------------------------------------------

static func pode_completar(p: Node, id: String) -> bool:
	return cativo(p, id) and aceita(id, "completar") and p.dinheiro >= falta(p, id)


static func completar(p: Node, id: String) -> bool:
	if not pode_completar(p, id):
		return false
	p.dinheiro -= falta(p, id)
	libertar(p, id, "juiz" if p.cativeiro.precos.has(conta_de(id)) else "completar")
	return true


static func dias_do_papel(p: Node, id: String) -> int:
	var papel: Dictionary = p.cativeiro.processos.get(conta_de(id), {})
	return maxi(1, int(papel.dia) - p.dia) if papel else 0


static func pode_ir_ao_juiz(p: Node, id: String) -> bool:
	var qual := conta_de(id)
	return cativo(p, id) and aceita(id, "juiz") and p.dinheiro >= PETICAO and not p.cativeiro.processos.has(qual) and not p.cativeiro.precos.has(qual)


static func ir_ao_juiz(p: Node, id: String) -> bool:
	if not pode_ir_ao_juiz(p, id):
		return false
	p.dinheiro -= PETICAO
	p.cativeiro.processos[conta_de(id)] = {"tipo": "preco", "dia": p.dia + DIAS_DO_JUIZ}
	return true


# Pedir de graça o que o outro cobra é difícil: metade da chance de uma conversa comum.
# O Coronel Florêncio fala tanto de liberdade em público que fica com menos onde se esconder.
static func chance_da_conversa(p: Node, id: String) -> int:
	var senhor: String = GENTE[id].senhor
	return clampi(p.chance_do_jeito("convencer", senhor) / 2 + (15 if senhor == "Florencio" else 0) + (10 if p.cativeiro.parou else 0), 5, 75)


static func dias_para_pedir(p: Node, id: String) -> int:
	return maxi(0, int(p.cativeiro.pediu.get(conta_de(id), -DIAS_ENTRE_PEDIDOS)) + DIAS_ENTRE_PEDIDOS - p.dia)


static func conversar(p: Node, id: String) -> bool:
	if not cativo(p, id) or not aceita(id, "conversa") or dias_para_pedir(p, id) > 0:
		return false
	var chance := chance_da_conversa(p, id)  # antes de a prática mudar o nível
	p.cativeiro.pediu[conta_de(id)] = p.dia
	p.praticar("oratoria", p.PONTOS_POR_USO)
	if p.dado.randf() * 100 >= chance:
		return false
	libertar(p, id, "conversa")
	return true


static func pode_fugir(p: Node, id: String) -> bool:
	return cativo(p, id) and aceita(id, "fuga") and not junto_de(id).any(func(outro: String) -> bool: return p.cativeiro.gente[outro].ferido)


static func fugir(p: Node, id: String) -> void:
	libertar(p, id, "fuga")
	p.levantar_suspeita(SUSPEITA_DA_FUGA)


# Malaquias: 25 sem prova nenhuma, e mais 20 por prova.
static func chance_da_acao(provas: int) -> int:
	return 25 + 20 * provas


# A lei de 1871 manda o próprio juiz recorrer quando a sentença é contra a liberdade. São duas chances,
# e só se perde perdendo as duas: 1 - (1 - p) x (1 - p).
static func chance_com_recurso(provas: int) -> int:
	var perde := 1.0 - chance_da_acao(provas) / 100.0
	return roundi((1.0 - perde * perde) * 100)


static func pode_abrir_acao(p: Node) -> bool:
	return cativo(p, "malaquias") and p.dinheiro >= PETICAO and not p.cativeiro.processos.has("malaquias")


static func abrir_acao(p: Node) -> bool:
	if not pode_abrir_acao(p):
		return false
	p.dinheiro -= PETICAO
	p.cativeiro.processos.malaquias = {"tipo": "acao", "dia": p.dia + DIAS_DA_ACAO, "recurso": false}
	return true


static func falta_prova(p: Node, qual: String) -> bool:
	return cativo(p, "malaquias") and not p.cativeiro.processos.has("malaquias") and not qual in p.cativeiro.provas


static func provar(p: Node, qual: String) -> void:
	if not qual in p.cativeiro.provas:
		p.cativeiro.provas.append(qual)


# "como" diz por onde. "propria" é quem se libertou sem o doutor, e "lei", quem a lei de 1884 alcançou.
static func libertar(p: Node, id: String, como: String) -> void:
	for quem: String in junto_de(id):
		var dela: Dictionary = p.cativeiro.gente[quem]
		dela.situacao = "fugiu" if como == "fuga" else "livre"
		dela.como = como
		dela.ferido = false
		if p.cativeiro.castigo.get("quem", "") == quem:
			p.cativeiro.castigo = {}
	p.cativeiro.processos.erase(conta_de(id))
	if PAGA.has(como):
		p.aplicar({"dinheiro": 0, "honra": PAGA[como].honra, "fama": PAGA[como].fama})
		p.marcas.append("livre_" + conta_de(id))


# --- O castigo ---------------------------------------------------------------

static func pode_ser_castigado(p: Node, id: String) -> bool:
	return cativo(p, id) and GENTE[id].cidade < p.cidades_abertas and not p.cativeiro.gente[id].ferido and not p.cativeiro.processos.has(conta_de(id))


# A mesma partida, no mesmo dia, marca sempre a mesma pessoa: carregar o jogo não troca o sorteio.
static func marcar_castigo(p: Node) -> void:
	var c: Dictionary = p.cativeiro
	if c.parou or p.dia < PRIMEIRO_CASTIGO or p.dia < int(c.suspenso_ate) or p.dia - int(c.ultimo) < DIAS_ENTRE_CASTIGOS:
		return
	var sorte := absi(hash([p.semente, "feitor", p.dia]))
	if sorte % 100 >= 50:
		return
	var quem: Array = GENTE.keys().filter(func(id: String) -> bool: return pode_ser_castigado(p, id))
	if quem.is_empty():
		return
	c.castigo = {"quem": quem[(sorte / 100) % quem.size()], "dia": p.dia}
	c.ultimo = p.dia


static func chance_do_povo(p: Node) -> int:
	return clampi(roundi(p.fama / 2.0) + 10 * int(p.cativeiro.impedidos) + 10 * revoltas(p), 10, 90)


static func chance_de_tomar(p: Node) -> int:
	return clampi(25 + 12 * p.nivel("vigor"), 10, 90)


static func chance_de_impedir(p: Node, jeito: String) -> int:
	match jeito:
		"medico":
			return p.chance_na_cena("medicina")
		"povo":
			return chance_do_povo(p)
		"medo":
			return p.chance_de_intimidar()
		"tomar":
			return chance_de_tomar(p)
	return 100  # o corpo na frente sempre para


# Devolve se parou. Ficar na frente nunca falha, mas custa: o empurrão é certo.
static func impedir(p: Node, jeito: String) -> bool:
	var deu: bool = p.dado.randf() * 100 < chance_de_impedir(p, jeito)
	match jeito:
		"medico":
			p.praticar("medicina", p.PONTOS_POR_USO)
		"povo":
			p.praticar("oratoria", p.PONTOS_POR_USO)
		"medo":
			p.praticar("intimidacao", p.PONTOS_POR_USO)
		"tomar":
			p.praticar("vigor", p.PONTOS_POR_USO)
	if jeito == "frente" or jeito == "tomar" and not deu:
		p.vida = maxi(10, p.vida - 15)
	if not deu:
		return false
	p.aplicar({"dinheiro": 0, "honra": 5, "fama": 4 if jeito == "povo" else 2})
	p.levantar_suspeita({"frente": 3, "medo": 5, "tomar": 8}.get(jeito, 0))
	p.cativeiro.castigo = {}
	p.cativeiro.impedidos += 1
	if p.cativeiro.impedidos >= BASTA:
		parar(p)
	return true


# Quem trabalha para de trabalhar, todos no mesmo dia. O doutor não manda nisso: ele só deu tempo.
static func parar(p: Node) -> void:
	p.cativeiro.parou = true
	p.cativeiro.castigo = {}
	p.marcas.append("enxada_parada")


# Ninguém se meteu, ou o doutor virou as costas.
static func aconteceu(p: Node, virou := false) -> void:
	var quem: String = p.cativeiro.castigo.get("quem", "")
	if quem == "":
		return
	p.cativeiro.castigo = {}
	p.cativeiro.gente[quem].ferido = true
	if virou:
		p.aplicar({"dinheiro": 0, "honra": -6, "fama": -2})


static func tratar(p: Node, id: String) -> void:
	p.cativeiro.gente[id].ferido = false
	p.cativeiro.queixa = not p.cativeiro.parou
	p.praticar("medicina", p.PONTOS_POR_USO)
	p.aplicar({"dinheiro": 0, "honra": 3, "fama": 1})


static func queixar(p: Node) -> void:
	p.cativeiro.queixa = false
	p.cativeiro.suspenso_ate = p.dia + SUSPENSO
	p.cativeiro.castigo = {}
	p.aplicar({"dinheiro": 0, "honra": 3, "fama": 2})


# --- As revoltas -------------------------------------------------------------

static func vividas(p: Node, qual: String) -> int:
	return LEMBRANCAS[qual].filter(func(cena: String) -> bool: return "cena_" + cena in p.marcas).size()


static func proxima_lembranca(p: Node, qual: String) -> String:
	var quantas := vividas(p, qual)
	return LEMBRANCAS[qual][quantas] if quantas < LEMBRANCAS[qual].size() else ""


# Quantas revoltas o doutor conhece por dentro, de 0 a 3.
static func revoltas(p: Node) -> int:
	return LEMBRANCAS.keys().filter(func(qual: String) -> bool: return proxima_lembranca(p, qual) == "").size() + int("cena_greve" in p.marcas)


# A greve é entre a eleição de 1880 e a cena de 1885, que já encontra o Ceará sem cativos.
static func tempo_da_greve(p: Node) -> bool:
	return "cena_eleicao" in p.marcas and not "cena_capela" in p.marcas and not "cena_greve" in p.marcas


static func praia_pronta(p: Node) -> bool:
	return PRAIA.all(func(quem: String) -> bool: return quem in p.cativeiro.praia)


# --- A noite -----------------------------------------------------------------

static func amanhecer(p: Node) -> void:
	aconteceu_ontem(p)
	if p.data >= ABOLICAO:
		chegar_a_lei(p)
		return
	julgar(p)
	for id: String in GENTE:
		if GENTE[id].get("noite", 0) == 0 or not cativo(p, id):
			continue
		p.cativeiro.gente[id].peculio += GENTE[id].noite
		if falta(p, id) == 0 and aceita(id, "completar"):
			libertar(p, id, "propria")
			p.avisos.append("cativeiro_propria:" + id)
	marcar_castigo(p)
	if p.cativeiro.castigo:
		p.avisos.append("cativeiro_castigo:" + p.cativeiro.castigo.quem)


static func aconteceu_ontem(p: Node) -> void:
	var quem: String = p.cativeiro.castigo.get("quem", "")
	if quem:
		aconteceu(p)
		p.avisos.append("cativeiro_aconteceu:" + quem)


static func julgar(p: Node) -> void:
	for id: String in p.cativeiro.processos.keys():
		var papel: Dictionary = p.cativeiro.processos[id]
		if p.dia < int(papel.dia):
			continue
		if papel.tipo == "preco":
			var tres := laudos(GENTE[id].valor, p.dado.randf())
			p.cativeiro.precos[id] = mediana(tres)
			p.cativeiro.processos.erase(id)
			p.avisos.append("cativeiro_avaliou:%s:%d:%d:%d" % [id, tres[0], tres[1], tres[2]])
		elif p.dado.randf() * 100 < chance_da_acao(p.cativeiro.provas.size()):
			libertar(p, id, "acao")
			p.avisos.append("cativeiro_venceu")
		elif not papel.recurso:
			papel.recurso = true
			papel.dia = p.dia + DIAS_DA_ACAO
			p.avisos.append("cativeiro_apelou")
		else:
			p.cativeiro.processos.erase(id)
			p.avisos.append("cativeiro_perdeu")


static func chegar_a_lei(p: Node) -> void:
	p.cativeiro.castigo = {}
	p.cativeiro.queixa = false
	p.cativeiro.processos.clear()
	if "cativeiro_lei" in p.marcas:
		return
	p.marcas.append("cativeiro_lei")
	p.avisos.append("cativeiro_lei")
	for id: String in GENTE:
		var dela: Dictionary = p.cativeiro.gente[id]
		if dela.situacao == "cativo":
			dela.como = "lei"
		dela.situacao = "livre"  # quem fugiu também pode voltar para a rua
		dela.ferido = false
