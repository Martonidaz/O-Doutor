extends RefCounted
# O coração do doutor: querer ou não querer, namorar, noivar e casar. Só contas; o que muda mora em Partida.coracao.
# Quem não quer não vê nada disto no jogo. Os textos estão em textos/caminhos.json, na parte "namoro".

const Vida = preload("res://regras/vida.gd")
const Caminhos = preload("res://regras/caminhos.gd")

const ADULTO := 21  # só se namora gente feita
const COMECA := 20  # de amor, de 0 a 100
const PARA_PEDIR := 60
const AO_CASAR := 80
const NOIVADO := 3  # noites entre o sim e a capela
const ESPERA := 1  # e mais um dia no altar, para quem se atrasou
const SAUDADE := -3  # por noite sem um gesto
const DE_CASADO := -1  # depois de casar esfria mais devagar
const RECUSA := -15
const PESA_A_IDEIA := 0.5  # quanto o caminho escolhido aumenta ou diminui cada gesto
const HONRA_QUE_AFASTA := -40
const VERGONHA := -4  # por noite, para quem casou com alguém que a vila teme
const DOTE := 2  # moedas por noite: são dois trabalhando
const CUIDADO := 10  # de vida por noite

const GESTOS := {
	"passeio": {"amor": 8},
	"presente": {"amor": 14, "custo": 5},
	"verso": {"amor": 12, "erra": -3},  # este pode dar errado: a chance é a de convencer
}


static func novo() -> Dictionary:
	return {"quer": "", "com": "", "fase": "", "amor": 0, "dia": 0, "gesto": 0, "foram": []}


# --- Querer ------------------------------------------------------------------

# "sim", "nao" ou "" para quem ainda não disse. Quem já tem alguém precisa terminar antes de dizer não.
static func decidir(p: Object, quer: bool) -> bool:
	if not quer and p.coracao.com != "":
		return false
	p.coracao.quer = "sim" if quer else "nao"
	p.marcas.erase("viveu_so")
	if not quer:
		p.marcas.append("viveu_so")  # o fim da história lembra
	return true


static func e_o_par(p: Object, id: String) -> bool:
	return id != "" and p.coracao.com == id


static func casado(p: Object) -> bool:
	return p.coracao.fase == "casado"


# Gente adulta, livre, sem luto e que a vila já conta entre os que casam.
static func livre(p: Object, id: String) -> bool:
	if not p.povo.get("gente", {}).has(id) or not Vida.mora(p, id):
		return false
	var dela: Dictionary = p.povo.gente[id]
	return Vida.ficha(id).get("casa_se", false) and dela.estado in ["solteiro", "viuvo"] and dela.luto == 0 \
		and Vida.idade(p, id) >= ADULTO and not Vida.em_cena(p, id)


static func pode_cortejar(p: Object, id: String) -> bool:
	return p.coracao.quer == "sim" and p.coracao.com == "" and not id in p.coracao.foram \
		and p.tem_afinidade(id, "amigo") and livre(p, id) and not p.comprometidos.has(id)


static func cortejar(p: Object, id: String) -> bool:
	if not pode_cortejar(p, id):
		return false
	p.coracao.merge({"com": id, "fase": "namoro", "amor": COMECA, "dia": p.dia, "gesto": p.dia}, true)
	p.anotar("namorou", id)
	return true


# --- Gestos ------------------------------------------------------------------

# De -1 a 1: o cosseno entre o que a pessoa pensa e o que o caminho do doutor diz dele.
# É a mesma conta de Vida.afinidade_de_ideias, com o caminho no lugar do segundo morador.
static func combina(p: Object, id: String) -> float:
	var a: Array = Vida.ficha(id).opina
	var b: Array = Caminhos.LISTA[p.caminho.qual].opina
	var u := Vector3(a[0], a[1], a[2])
	var v := Vector3(b[0], b[1], b[2])
	return 0.0 if u.is_zero_approx() else u.dot(v) / (u.length() * v.length())


# Um gesto vale mais para quem aprova a sua vida, e menos para quem não aprova.
static func quanto_vale(p: Object, gesto: String) -> int:
	return roundi(GESTOS[gesto].amor * (1.0 + PESA_A_IDEIA * combina(p, p.coracao.com)))


static func pode_o_gesto(p: Object, gesto: String) -> bool:
	return p.coracao.com != "" and not "gesto:" + gesto in p.feito_hoje and p.dinheiro >= GESTOS[gesto].get("custo", 0)


static func fazer(p: Object, gesto: String) -> bool:
	if not pode_o_gesto(p, gesto):
		return false
	p.feito_hoje.append("gesto:" + gesto)
	p.dinheiro -= GESTOS[gesto].get("custo", 0)
	p.coracao.gesto = p.dia
	var deu: bool = not GESTOS[gesto].has("erra") or p.convencer(p.coracao.com)
	mudar(p, quanto_vale(p, gesto) if deu else int(GESTOS[gesto].erra))
	if deu:
		p.aproximar(p.coracao.com, 2)
	return deu


static func mudar(p: Object, quanto: int) -> void:
	p.coracao.amor = clampi(p.coracao.amor + quanto, 0, 100)


# --- Noivar e casar ----------------------------------------------------------

static func chance_do_pedido(p: Object) -> int:
	return clampi(p.coracao.amor + roundi(20 * combina(p, p.coracao.com)), 5, 95)


static func pode_pedir(p: Object) -> bool:
	return p.coracao.fase == "namoro" and p.coracao.amor >= PARA_PEDIR and "alianca" in p.itens and not "gesto:pedido" in p.feito_hoje


static func pedir(p: Object) -> bool:
	if not pode_pedir(p):
		return false
	p.feito_hoje.append("gesto:pedido")
	p.coracao.gesto = p.dia
	if p.rumo.randf() * 100 >= chance_do_pedido(p):
		mudar(p, RECUSA)  # a aliança continua no bolso, para outro dia
		return false
	p.itens.erase("alianca")
	p.coracao.fase = "noivado"
	p.coracao.dia = p.dia + NOIVADO
	return true


static func e_o_dia(p: Object) -> bool:
	return p.coracao.fase == "noivado" and p.dia >= p.coracao.dia


static func casar(p: Object) -> void:
	if not e_o_dia(p):
		return
	p.coracao.fase = "casado"
	p.coracao.gesto = p.dia
	p.coracao.amor = maxi(p.coracao.amor, AO_CASAR)
	p.povo.gente[p.coracao.com].estado = "casado"
	if not "bento_casou" in p.marcas:
		p.marcas.append("bento_casou")
	p.anotar("casou", p.coracao.com)
	p.aplicar({"dinheiro": 0, "honra": 3, "fama": 4})


# "como" é "terminou", "altar" (o doutor não foi), "cansou" ou "morreu".
static func terminar(p: Object, como: String) -> void:
	var com: String = p.coracao.com
	if com == "":
		return
	if casado(p):
		if p.dupla.outro.coracao.fase != "casado":
			p.marcas.erase("bento_casou")  # o outro irmão ainda pode estar casado, e a marca é dos dois
		if p.povo.gente.has(com):
			p.povo.gente[com].estado = "solteiro"
	if como != "morreu":
		p.aproximar(com, -40 if como == "altar" else -15)
		p.aplicar({"dinheiro": 0, "honra": -5 if como == "altar" else 0, "fama": -6 if como == "altar" else -1})
	p.coracao.foram.append(com)
	p.coracao.merge({"com": "", "fase": "", "amor": 0, "dia": p.dia}, true)


# --- A noite -----------------------------------------------------------------

static func amanhecer(p: Object) -> void:
	var com: String = p.coracao.com
	if com == "":
		return
	if not Vida.mora(p, com):
		terminar(p, "morreu")
		p.avisos.append("namoro_morreu:" + com)
		return
	if p.coracao.gesto < p.dia - 1:
		mudar(p, DE_CASADO if casado(p) else SAUDADE)
	if casado(p) and p.honra <= HONRA_QUE_AFASTA:
		mudar(p, VERGONHA)
	if p.coracao.fase == "noivado" and p.dia > p.coracao.dia + ESPERA:
		terminar(p, "altar")
		p.avisos.append("namoro_altar:" + com)
	elif p.coracao.amor <= 0:
		terminar(p, "cansou")
		p.avisos.append("namoro_cansou:" + com)
	elif casado(p):
		p.dinheiro += DOTE
		p.vida = mini(100, p.vida + CUIDADO)
	elif p.coracao.fase == "noivado":
		p.avisos.append(("namoro_hoje:" if e_o_dia(p) else "namoro_falta:") + com)
