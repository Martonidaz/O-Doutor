extends RefCounted
# Os caminhos de vida: doutor, comerciante, coronel, santo, cangaceiro, bandido e vendedor de veneno.
# Só contas, para dar para testar sem abrir o jogo. O que muda mora em Partida.caminho, e os textos, em textos/caminhos.json.
#
# Quem escolhe um caminho troca parte dos doentes do dia por trabalho: cada trabalho gasta a vez de um doente.
# Cada trabalho que dá certo é um "feito", e os feitos fazem subir de degrau.

const Tempo = preload("res://regras/tempo.gd")
const DOUTOR := "doutor"
const DEGRAUS: Array[int] = [3, 8, 16]  # quantos feitos pede cada degrau
const POR_NIVEL := 7  # o que cada nível da habilidade soma à chance
const POR_DEGRAU := 4  # e cada degrau do caminho
const SAIR_CUSTA := 3  # de fama: a vila repara em quem muda de vida

# "opina" é a mesma flecha dos moradores em textos/vida.json: igreja, coronel e ciência. Serve para o namoro.
# "exige" é o que se pede de quem quer entrar. "noite" é o que cada degrau rende ou custa ao dormir.
# Em "trabalhos", "chance" é de 0 a 100 antes da habilidade ("usa"), "custo" são moedas pagas antes de saber
# se deu certo, e "sim" e "nao" são o que acontece. "degrau" é a partir de quando o trabalho aparece.
const LISTA := {
	"doutor": {"opina": [0, 0, 1], "exige": {}, "noite": {}, "trabalhos": {}},
	"comerciante": {
		"opina": [0, 0.5, 0.5],
		"exige": {"dinheiro": 20},
		"noite": {"dinheiro": 3},
		"trabalhos": {
			"sal": {"chance": 75, "usa": "carisma", "custo": 10, "sim": {"dinheiro": 16}, "nao": {"dinheiro": 4}},
			"couro": {"degrau": 1, "chance": 60, "usa": "carisma", "custo": 25, "sim": {"dinheiro": 48, "fama": 1}, "nao": {"dinheiro": 8}},
			"algodao": {"degrau": 2, "chance": 55, "usa": "oratoria", "custo": 60, "sim": {"dinheiro": 100, "fama": 2}, "nao": {"dinheiro": 20}},
		},
	},
	"coronel": {
		"opina": [0, 1, 0],
		"exige": {"fama": 60, "dinheiro": 40},
		"noite": {"dinheiro": 5, "honra": -1, "suspeita": -4},
		"trabalhos": {
			"foro": {"chance": 60, "usa": "intimidacao", "sim": {"dinheiro": 12, "honra": -4}, "nao": {"dinheiro": 3, "fama": -3}},
			"obra": {"chance": 70, "usa": "oratoria", "custo": 20, "sim": {"honra": 3, "fama": 5}, "nao": {"fama": -2}},
			"cerca": {"degrau": 1, "chance": 55, "usa": "intimidacao", "custo": 15, "sim": {"dinheiro": 40, "honra": -7, "suspeita": 5}, "nao": {"honra": -4, "suspeita": 15}},
		},
	},
	"santo": {
		"opina": [1, 0, 0],
		"exige": {"honra": 15},
		"noite": {"honra": 1, "fama": 1},
		"trabalhos": {
			"rezar": {"chance": 70, "usa": "carisma", "sim": {"honra": 3, "fama": 2}, "nao": {"honra": 1}},
			"repartir": {"chance": 90, "usa": "oratoria", "custo": 8, "sim": {"honra": 6, "fama": 3}, "nao": {"honra": 3}},
			"milagre": {"degrau": 1, "chance": 35, "usa": "carisma", "sim": {"honra": 2, "fama": 12}, "nao": {"fama": -6}},
		},
	},
	"cangaceiro": {
		"crime": "roubo",
		"opina": [0, -1, 0],
		"exige": {"vitorias": 1},
		"noite": {"dinheiro": 3, "suspeita": 4},
		"trabalhos": {
			"tropa": {"chance": 55, "usa": "intimidacao", "sim": {"dinheiro": 22, "honra": -4, "suspeita": 15}, "nao": {"vida": -20, "suspeita": 20}},
			"farinha": {"chance": 85, "usa": "carisma", "custo": 12, "sim": {"honra": 7, "fama": 5}, "nao": {"honra": 2}},
			"volante": {"degrau": 1, "luta": "frio", "crime": "briga", "sim": {"dinheiro": 25, "fama": 6, "suspeita": 10}, "nao": {"fama": -3}},
		},
	},
	"bandido": {
		"crime": "roubo",
		"opina": [-0.5, -0.5, 0],
		"exige": {"honra_ate": 0},
		"noite": {"dinheiro": 2, "suspeita": 3},
		"trabalhos": {
			"bolso": {"chance": 55, "usa": "oratoria", "sim": {"dinheiro": 9, "honra": -3, "suspeita": 6}, "nao": {"honra": -3, "suspeita": 18}},
			"arrombar": {"degrau": 1, "chance": 45, "usa": "vigor", "sim": {"dinheiro": 38, "honra": -7, "suspeita": 18}, "nao": {"honra": -5, "vida": -10, "suspeita": 30}},
			"cobrador": {"degrau": 1, "luta": "bravo", "crime": "briga", "sim": {"dinheiro": 20, "honra": -3, "suspeita": 5}, "nao": {"dinheiro": -5}},
		},
	},
	"veneneiro": {
		"crime": "charlatanismo",
		"opina": [-1, 0, -0.5],
		"exige": {"alquimia": 2},
		"noite": {"venenos": 1, "suspeita": 2},
		"trabalhos": {
			"agua": {"chance": 60, "usa": "oratoria", "sim": {"dinheiro": 14, "honra": 2}, "nao": {"fama": -4, "vida": -15}},
			"ratos": {"venenos": 1, "chance": 85, "usa": "alquimia", "sim": {"dinheiro": 11, "suspeita": 2}, "nao": {"dinheiro": 11, "honra": -4, "suspeita": 12}},
			"fregues": {"degrau": 1, "venenos": 1, "chance": 65, "usa": "oratoria", "sim": {"dinheiro": 26, "honra": -7, "suspeita": 8}, "nao": {"dinheiro": 26, "honra": -14, "suspeita": 35}},
		},
	},
}
const HONRA_DO_SANTO := 0  # abaixo disto, o povo apaga a vela
const FAMA_DO_CORONEL := 30  # abaixo disto, ninguém obedece


static func novo() -> Dictionary:
	return {"qual": DOUTOR, "desde": 1, "feitos": {}, "tinha": 0}


# --- Em que pé está ----------------------------------------------------------

# Do doutor quem conta é a medicina: cada cura é um feito, desde o primeiro dia do jogo.
static func feitos(p: Object, qual: String) -> int:
	return p.acertos if qual == DOUTOR else int(p.caminho.feitos.get(qual, 0))


# De 0 a 3. O caminho largado guarda os feitos: quem volta não recomeça do zero.
static func degrau(p: Object, qual := "") -> int:
	var tem := feitos(p, qual if qual else p.caminho.qual)
	return DEGRAUS.filter(func(pede: int) -> bool: return tem >= pede).size()


# Quantos feitos faltam para o próximo, ou 0 para quem já chegou ao fim.
static func falta(p: Object, qual := "") -> int:
	var onde := degrau(p, qual)
	return 0 if onde == DEGRAUS.size() else DEGRAUS[onde] - feitos(p, qual if qual else p.caminho.qual)


# --- Escolher ----------------------------------------------------------------

# O que ainda falta a quem quer entrar: a chave e o número pedido. Vazio é "pode vir".
static func o_que_falta(p: Object, qual: String) -> Dictionary:
	var falta_ := {}
	var exige: Dictionary = LISTA[qual].exige
	for chave: String in exige:
		var pede: int = exige[chave]
		var serve := false
		match chave:
			"dinheiro", "fama", "honra":
				serve = p.get(chave) >= pede
			"honra_ate":
				serve = p.honra <= pede
			"vitorias":
				serve = p.brigas.get("venceu", 0) >= pede
			_:
				serve = p.nivel(chave) >= pede
		if not serve:
			falta_[chave] = pede
	return falta_


static func ja_mudou_hoje(p: Object) -> bool:
	return "caminho:mudou" in p.feito_hoje


# Uma mudança de vida por dia. Voltar à medicina nunca pede nada.
static func pode_escolher(p: Object, qual: String) -> bool:
	return qual != p.caminho.qual and not ja_mudou_hoje(p) and o_que_falta(p, qual).is_empty()


static func escolher(p: Object, qual: String) -> bool:
	if not pode_escolher(p, qual):
		return false
	if p.caminho.qual != DOUTOR:
		p.aplicar({"dinheiro": 0, "honra": 0, "fama": -SAIR_CUSTA})
	p.feito_hoje.append("caminho:mudou")
	comecar_em(p, qual)
	return true


static func comecar_em(p: Object, qual: String) -> void:
	p.caminho.qual = qual
	p.caminho.desde = p.dia
	p.caminho.tinha = degrau(p, qual)
	p.anotar("caminho_" + qual)


# --- Trabalhar ---------------------------------------------------------------

static func trabalho(p: Object, id: String) -> Dictionary:
	return LISTA[p.caminho.qual].trabalhos[id]


# A conta que vai escrita no botão, de 5 a 95.
static func chance(p: Object, id: String) -> int:
	var qual := trabalho(p, id)
	return clampi(int(qual.chance) + POR_NIVEL * (p.nivel(qual.usa) - 1) + POR_DEGRAU * degrau(p), 5, 95)


# Quanto o trabalho rende em média, em moedas, se for repetido muitas vezes: é o valor esperado.
# Cada resultado pesa o tamanho da sua chance, e o custo sai sempre.
static func media(p: Object, id: String) -> float:
	var qual := trabalho(p, id)
	var parte := chance(p, id) / 100.0
	return parte * qual.sim.get("dinheiro", 0) + (1.0 - parte) * qual.nao.get("dinheiro", 0) - qual.get("custo", 0)


# Um trabalho gasta a vez de um doente. Depois do último ainda cabe um, no serão.
# Com mais de um doutor na vila, a fila é de quem quiser atender, e o dia de cada um é só dele:
# a conta das vezes fica em feito_hoje, e trabalhar não tira o doente do colega.
const VEZ := "caminho:vez"


static func vezes_que_sobram(p: Object) -> int:
	if p.em_companhia():
		return maxi(0, p.doentes_por_dia() + 1 - p.feito_hoje.count(VEZ))
	return p.vagas - p.atendidos_hoje


static func tem_tempo(p: Object) -> bool:
	if p.em_companhia():
		return vezes_que_sobram(p) > 0
	return p.tem_paciente() or not "caminho:serao" in p.feito_hoje


static func pode_trabalhar(p: Object, id: String) -> bool:
	var qual := trabalho(p, id)
	return tem_tempo(p) and degrau(p) >= qual.get("degrau", 0) and p.dinheiro >= qual.get("custo", 0) \
		and p.mala.venenos >= qual.get("venenos", 0)


# O que se gasta antes de saber o fim: a hora, as moedas e o vidro.
static func pagar(p: Object, id: String) -> void:
	var qual := trabalho(p, id)
	gastar_a_vez(p)
	p.dinheiro -= qual.get("custo", 0)
	p.mala.venenos -= qual.get("venenos", 0)


static func gastar_a_vez(p: Object) -> void:
	if p.em_companhia():  # a hora é de todos: o trabalho de um não empurra o dia dos outros
		p.feito_hoje.append(VEZ)
		p.gastar_corpo(p.POR_DOENTE)
		return
	if p.tem_paciente():
		p.atendidos_hoje += 1  # o doente continua o primeiro da fila, para a próxima vez
	else:
		p.feito_hoje.append("caminho:serao")
	p.relogio += Tempo.CONSULTA
	p.gastar_corpo(p.POR_DOENTE)


# Fecha o consultório por hoje: quem mudou de vida não é obrigado a atender para poder dormir.
static func fechar_o_consultorio(p: Object) -> void:
	p.vagas = p.atendidos_hoje


# Sorteia, paga e conta o feito. Devolve "deu", "efeito" e "subiu" (o degrau novo, ou 0).
static func trabalhar(p: Object, id: String) -> Dictionary:
	if not pode_trabalhar(p, id):
		return {}
	var deu: bool = p.rumo.randf() * 100 < chance(p, id)  # antes de a prática mudar o nível
	pagar(p, id)
	p.praticar(trabalho(p, id).usa, p.PONTOS_POR_USO)
	return acabar(p, id, deu)


# De que o soldado acusa: o crime do trabalho ou, sem ele, o do caminho. São os de regras/crimes.gd.
static func crime(p: Object, id: String) -> String:
	return trabalho(p, id).get("crime", LISTA[p.caminho.qual].get("crime", "queixa"))


# As lutas passam direto por aqui: quem decide é a briga, e não o dado.
static func acabar(p: Object, id: String, deu: bool) -> Dictionary:
	var efeito: Dictionary = trabalho(p, id)["sim" if deu else "nao"]
	sofrer(p, efeito, 1, crime(p, id))
	var subiu := 0
	if deu:
		p.caminho.feitos[p.caminho.qual] = feitos(p, p.caminho.qual) + 1
		subiu = subir(p)
	return {"deu": deu, "efeito": efeito, "subiu": subiu}


static func sofrer(p: Object, efeito: Dictionary, vezes := 1, de_que := "queixa") -> void:
	var moedas: int = maxi(efeito.get("dinheiro", 0) * vezes, -p.dinheiro)
	p.aplicar({"dinheiro": moedas, "honra": efeito.get("honra", 0) * vezes, "fama": efeito.get("fama", 0) * vezes})
	p.levantar_suspeita(efeito.get("suspeita", 0) * vezes, de_que)
	p.mala.venenos += efeito.get("venenos", 0)  # uma leva por noite, seja qual for o degrau
	if efeito.has("vida"):
		p.vida = clampi(p.vida + efeito.vida, mini(p.vida, 10), 100)  # um trabalho machuca, mas não derruba


# Devolve o degrau novo, se houver um que ainda não foi festejado. No último, a história guarda a marca.
static func subir(p: Object) -> int:
	var agora := degrau(p)
	if agora <= int(p.caminho.tinha):
		return 0
	p.caminho.tinha = agora
	var marca: String = "caminho_" + p.caminho.qual
	if agora == DEGRAUS.size() and not marca in p.marcas:
		p.marcas.append(marca)
	return agora


# --- A noite -----------------------------------------------------------------

static func amanhecer(p: Object) -> void:
	var qual: String = p.caminho.qual
	var onde := degrau(p)
	if onde > 0:
		sofrer(p, LISTA[qual].noite, onde, LISTA[qual].get("crime", "queixa"))
	if qual == "santo" and p.honra < HONRA_DO_SANTO or qual == "coronel" and p.fama < FAMA_DO_CORONEL:
		comecar_em(p, DOUTOR)
		p.avisos.append("caiu_" + qual)
	elif qual == DOUTOR and subir(p) > 0:
		p.avisos.append("doutor_subiu_%d" % degrau(p))
