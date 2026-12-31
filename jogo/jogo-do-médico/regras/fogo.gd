extends RefCounted
# O fogo e as pessoas: quem consegue sair, quanto o doutor aguenta, por que pegou fogo e o que cada um diz depois.
# Só contas e textos. Quem corre, grita e carrega está em vila/socorro.gd, e as frases em textos/incendio.json.
#
# Uma pessoa é um id: "Rita" para quem tem casa, e "loja:bodega" para quem tem balcão.

const Vida = preload("res://regras/vida.gd")
const Borboleta = preload("res://regras/borboleta.gd")
const Sentimentos = preload("res://regras/sentimentos.gd")
const ARQUIVO := "res://textos/incendio.json"

# --- Quem está dentro
# Quantos segundos, em média, a pessoa leva para perceber o fogo e correr. Quem dorme demora mais.
const PERCEBE := {"manha": 12.0, "tarde": 12.0, "noite": 20.0, "madrugada": 45.0}
const COM_CACHACA := 1.6
const PASSAGEM := 0.15  # de estrago: daqui em diante a fumaça fecha a porta
const ROUPA_PEGA := 0.06  # quem sai depois disto sai com a roupa queimando
const VIZINHO_ENTRA := 0.45  # quando alguém arromba a porta por quem a história não pode perder
const MORRE := 0.6  # o telhado cai. É o mesmo número de Borboleta.PERDEU_TUDO

# --- O doutor
const RESPIRA := 26.0  # segundos de ar, com o fogo no máximo
const FUMACA_TIRA := 9.0  # de vida por segundo, sem ar
const CHAMA_TIRA := 5.0  # de vida por segundo, com a roupa queimando: a vida cheia dura 20 segundos
const ENCOSTA := 0.55  # metros da parede que queima
const ESQUENTA := 0.8  # por segundo, encostado: em 1 a roupa pega fogo
const ESFRIA := 0.5
const ROLAR := 0.4  # quanto cada rolada no chão apaga
const PESO := 0.62  # da velocidade, com uma pessoa nas costas
const TELHADO := 35  # de vida, se ele cai com o doutor embaixo

# --- Depois
const LEMBRAM := 30  # dias em que ainda se fala do incêndio
const QUEM_VE := 22.0  # metros

static var tudo := {}


static func ler() -> Dictionary:
	if tudo.is_empty():
		tudo = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO))
	return tudo


# --- Quem está dentro --------------------------------------------------------

# Quantos segundos esta pessoa vai levar. "sorte" vai de 0 a 1.
# Esperas assim, em que cada segundo tem a mesma chance de ser o segundo, seguem a curva exponencial.
static func demora(periodo: String, sorte: float, bebe := false) -> float:
	return -media(periodo, bebe) * log(maxf(1.0 - sorte, 0.0001))


static func media(periodo: String, bebe := false) -> float:
	return PERCEBE[periodo] * (COM_CACHACA if bebe else 1.0)


# A chance de ainda estar lá dentro quando a fumaça fecha a porta, "segundos" depois do começo.
static func chance_de_ficar(periodo: String, segundos: float, bebe := false) -> float:
	return exp(-segundos / media(periodo, bebe))


# A história ainda precisa destes. Alguém sempre os tira a tempo, feridos.
static func da_historia(p: Object, id: String) -> bool:
	if id.begins_with("loja:"):
		return herdou(p, id)  # quem herdou o balcão já perdeu o que tinha de perder
	return id == "Inacia" or id in Vida.NAO_SAEM or Vida.ficha(id).get("fica", false) or Vida.ficha(id).has("parte") or not Vida.ler().gente.has(id) and not Vida.ler().vindos.has(id)


# --- Por que pegou fogo ------------------------------------------------------

# O peso de cada causa nesta casa, nesta hora e com este tempo. Só entram as que podem ter acontecido.
static func pesos(enfeites: Array, bebe: bool, periodo: String, tempo: String) -> Dictionary:
	var escuro := periodo in ["noite", "madrugada"]
	var chances := {"candeeiro": 5.0 if escuro else 0.5, "fogao": 4.0 if periodo == "manha" else 2.0, "gato": 1.0}
	if tempo == "seca" and not escuro:
		chances.palha = 4.0
	if "santo" in enfeites:
		chances.vela = 4.0 if escuro else 2.5
	if "ferro" in enfeites:
		chances.forja = 5.0
	if bebe or "garrafas" in enfeites:
		chances.cachimbo = 4.0
	return chances


# Um sorteio em que cada causa ocupa um pedaço da régua do tamanho do seu peso. "sorte" aponta um lugar da régua.
static func causa(chances: Dictionary, sorte: float) -> String:
	var ponto: float = sorte * chances.values().reduce(func(soma: float, x: float) -> float: return soma + x, 0.0)
	for qual: String in chances:
		ponto -= chances[qual]
		if ponto < 0:
			return qual
	return chances.keys().back()


# --- O que fica escrito ------------------------------------------------------

static func anotar(p: Object, lugar: String, porque: String, gente: Array) -> Dictionary:
	p.incendios[lugar] = {"causa": porque, "dia": p.dia, "gente": gente, "mortos": [], "dano": 0.0, "salvos": []}
	return p.incendios[lugar]


# O incêndio de que esta pessoa pode falar, ou {} se ela não perdeu nada nele. O mais novo vale.
static func de_quem(p: Object, id: String) -> Dictionary:
	var achou := {}
	for lugar: String in p.incendios:
		var ele: Dictionary = p.incendios[lugar]
		if id in ele.gente and not id in ele.mortos and p.dia - ele.dia <= LEMBRAM and (achou.is_empty() or ele.dia >= achou.dia):
			achou = ele.merged({"lugar": lugar})
	return achou


static func esquecer_os_velhos(p: Object) -> void:
	for lugar: String in p.incendios.keys():
		if p.dia - p.incendios[lugar].dia > LEMBRAM and not p.obras.has(lugar):
			p.incendios.erase(lugar)


# O fogo acabou: guarda o estrago e deixa o recado para a manhã.
static func fechar(p: Object, lugar: String, dano: float) -> void:
	var ele: Dictionary = p.incendios[lugar]
	ele.dano = dano
	if ele.causa != "viram":  # disso o doutor já sabe
		p.recados.append(ler().manha.causa.format({"lugar": nome_do_lugar(p, lugar, ele), "causa": ler().causas[ele.causa].aviso}))


static func nome_do_lugar(p: Object, lugar: String, ele: Dictionary) -> String:
	var dono: String = "" if lugar.begins_with("loja") else ele.gente[0] if not ele.gente.is_empty() else ""
	return Borboleta.nome_da_obra(lugar, p.obras.get(lugar, {"quem": dono, "causa": "fogo"}))


# Morreu no fogo. O velório é na manhã seguinte: hoje a vila ainda está com o balde na mão.
static func matar(p: Object, lugar: String, id: String) -> void:
	var ele: Dictionary = p.incendios[lugar]
	var nome := nome_de(p, id)
	ele.mortos.append(id)
	p.recados.append(ler().manha.morreram.format({"quem": nome}))
	if id.begins_with("loja:"):
		p.recados.append(ler().manha.herdeiro.format({"nome": loja(id).herdeiro, "lugar": Borboleta.nome_da_obra(lugar, {"causa": "fogo", "quem": ""})}))
		p.mudancas.append("herdou:" + id)
		return
	Vida.sair(p, id, "morreu", true)
	for cena: Dictionary in p.povo.cenas:
		if cena.quem == id and cena.tipo == "velorio":
			cena.data = p.data + 1
	p.obitos.append(id)


# --- Quem é quem -------------------------------------------------------------

static func loja(id: String) -> Dictionary:
	return ler().lojas[id.get_slice(":", 1)]


static func herdou(p: Object, id: String) -> bool:
	return "herdou:" + id in p.mudancas


static func nome_de(p: Object, id: String) -> String:
	if id.begins_with("loja:"):
		return loja(id).herdeiro if herdou(p, id) else loja(id).dono
	return "Inácia" if id == "Inacia" else Borboleta.nome_de(id)


# "triste", "resiliente", "otimista" ou "pessimista". Quem não está na lista tem o do seu nome, e sempre o mesmo.
static func jeito(id: String) -> String:
	if id.begins_with("loja:"):
		return loja(id).jeito
	return ler().quem.get(id, ler().jeitos.keys()[Sentimentos.costume(id, 4)])


static func costume(id: String, lista: Array) -> String:
	return lista[Sentimentos.costume(id, lista.size())]


# "logo" no dia e no seguinte, "obra" enquanto se levanta a parede, "erguida" depois. O luto passa na frente de tudo.
static func fase(p: Object, id: String, ele: Dictionary) -> String:
	if not ele.mortos.is_empty():
		return "luto"
	if p.dia - ele.dia <= 1:
		return "logo"
	return "obra" if p.obras.has(ele.lugar) else "erguida"


# O que a pessoa diz quando o doutor pergunta: primeiro a causa, depois o que ela fez com aquilo por dentro.
static func depoimento(p: Object, id: String) -> Array:
	var ele := de_quem(p, id)
	if ele.is_empty():
		return []
	return [costume(id, ler().causas[ele.causa].falas), costume(id, ler().jeitos[jeito(id)][fase(p, id, ele)])]


# --- O doutor ----------------------------------------------------------------

# Quanto ar resta depois de "delta" segundos. O fogo mais forte come mais ar.
static func respirar(ar: float, forca: float, delta: float) -> float:
	return clampf(ar - (0.35 + 0.65 * forca) * delta / RESPIRA, 0.0, 1.0)


# A distância de um ponto até uma caixa no chão, medida de fora. Dentro dela, é zero.
static func distancia_da_parede(ponto: Vector3, tamanho: Vector3) -> float:
	return Vector2(maxf(absf(ponto.x) - tamanho.x / 2, 0.0), maxf(absf(ponto.z) - tamanho.z / 2, 0.0)).length()


# Pôs fogo e foi visto: a suspeita, a raiva e, se alguém morreu, a jura.
static func acusar(p: Object, lugar: String) -> void:
	var ele: Dictionary = p.incendios[lugar]
	p.levantar_suspeita(35, "destruicao")
	p.aplicar({"dinheiro": 0, "honra": -10 - 15 * ele.mortos.size(), "fama": -5})
	for id: String in ele.gente:
		if id.begins_with("loja:") or id in ele.mortos:
			continue
		p.aproximar(id, -50)
		if not ele.mortos.is_empty():
			p.jurar(id, "fogo")
	p.recados.append(ler().manha.acusou.format({"lugar": nome_do_lugar(p, lugar, ele)}))


# O doutor confessou na cara de quem perdeu. Dói menos na honra do que na amizade.
static func confessar(p: Object, id: String) -> void:
	p.incendios[de_quem(p, id).lugar].causa = "viram"
	p.aplicar({"dinheiro": 0, "honra": 6, "fama": -4})
	p.levantar_suspeita(15, "destruicao")
	if not id.begins_with("loja:"):
		p.aproximar(id, -35)


static func consolar(p: Object, id: String) -> void:
	p.feito_hoje.append("consolou:" + id)
	p.aplicar({"dinheiro": 0, "honra": 2, "fama": 0})
	if not id.begins_with("loja:"):
		p.aproximar(id, 8)
	var lugar: String = de_quem(p, id).lugar
	if p.obras.has(lugar) and p.acaso.randf() < 0.4:
		Borboleta.recomecar(p, lugar)


static func salvou(p: Object, lugar: String, id: String) -> void:
	p.incendios[lugar].salvos.append(id)
	p.aplicar({"dinheiro": 0, "honra": 10, "fama": 8})
	p.praticar("vigor", p.PONTOS_POR_USO)
	if not id.begins_with("loja:"):
		p.aproximar(id, 45)
	p.anotar("salvou_do_fogo", id)
