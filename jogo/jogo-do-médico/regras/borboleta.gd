extends RefCounted
# O efeito borboleta: o que o doutor faz, ou deixa de fazer, volta dias depois em outro lugar.
#
# Para anotar um acontecimento, de qualquer parte do jogo:
#     Partida.anotar("curou", "Rita")             o que aconteceu e com quem
#     Partida.aconteceu("curou", "Rita") > 0      já aconteceu alguma vez?
#     Partida.aconteceu("pedrada", "", 3)         quantas vezes nos últimos 3 dias, com qualquer um
# Um nome novo não precisa ser cadastrado. Para ele ter consequência, basta uma linha em "ondas",
# no arquivo textos/borboleta.json. Este arquivo só tem contas: quem desenha é vila/borboleta.gd.

const Vida = preload("res://regras/vida.gd")
const ARQUIVO := "res://textos/borboleta.json"
const LEMBRA := 300  # acontecimentos guardados: o mais antigo sai
const NA_TEIA := 60  # ligações de causa e efeito que o menu mostra
const CHANCE_DE_ACASO := 0.55  # de o dia trazer algo que ninguém chamou
const DESCANSO := 12  # dias até o mesmo acaso poder voltar
const SO_CHAMUSCOU := 0.15  # de dano, de 0 a 1: abaixo disso não há o que consertar
const PERDEU_TUDO := 0.6
const ADIA := 4  # noites que a doença da noiva empurra o casamento
const CASAS := 31  # as da primeira vila, na ordem de $Casas
const CASA_DO_BENTO := 6

# Quantos dias de trabalho leva refazer cada coisa do zero. Um copo ou um pote não entram aqui:
# alguém varre os cacos na hora, em vila/borboleta.gd.
const DIAS := {"janela": 1.0, "loja": 6.0, "casa": 8.0, "casa_nova": 7.0}
const POR_AJUDA := 0.5  # dia de obra que o doutor adianta com o martelo
const POR_MOEDAS := 1.0  # e com uma doação
const DOACAO := 10  # moedas

# O desfecho de uma consulta, nas palavras da crônica.
const DESFECHOS := {"certo": "curou", "serviu": "curou", "milagre": "milagre", "errado": "piorou", "doente": "piorou", "veneno": "envenenou", "outra": "sarou"}

static var tudo := {}


static func textos() -> Dictionary:
	if tudo.is_empty():
		tudo = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO))
	return tudo


# --- A crônica ---------------------------------------------------------------

static func anotar(p: Object, o_que: String, quem := "", nome := "") -> void:
	p.cronica.append({"dia": p.dia, "o_que": o_que, "quem": quem})
	if p.cronica.size() > LEMBRA:
		p.cronica.pop_front()
	for onda: Dictionary in textos().ondas:
		if onda.quando == o_que and onda.get("quem", quem) == quem and serve(p, onda, quem):
			var demora: Array = onda.get("demora", [1, 2])
			p.ondas.append({"dia": p.dia + p.acaso.randi_range(int(demora[0]), int(demora[1])), "id": onda.id, "quem": quem, "nome": nome, "de": p.dia})


static func aconteceu(p: Object, o_que: String, quem := "", dias := 9999) -> int:
	return p.cronica.filter(func(fato: Dictionary) -> bool:
		return fato.o_que == o_que and (quem == "" or fato.quem == quem) and p.dia - fato.dia < dias).size()


# "vezes" é quantas vezes precisa ter acontecido. Uma onda só passa uma vez por pessoa, a não ser que tenha "sempre".
static func serve(p: Object, onda: Dictionary, quem: String) -> bool:
	var chave := chave_da_onda(onda, quem)
	if not onda.get("sempre", false) and chave in p.passaram:
		return false
	if onda.has("se") and not (onda.se in p.marcas or onda.se in p.mudancas):
		return false
	if onda.has("se_nao") and (onda.se_nao in p.marcas or onda.se_nao in p.mudancas):
		return false
	if aconteceu(p, onda.quando, onda.get("quem", ""), int(onda.get("dias", 9999))) < int(onda.get("vezes", 1)):
		return false
	if p.acaso.randf() >= float(onda.get("chance", 1.0)):
		return false
	if not onda.get("sempre", false):
		p.passaram.append(chave)
	return true


# As que contam vezes são da vila inteira. As outras são de cada pessoa.
static func chave_da_onda(onda: Dictionary, quem: String) -> String:
	return "onda:" + onda.id + ("" if onda.has("vezes") else ":" + quem)


static func onda_de(id: String) -> Dictionary:
	for onda: Dictionary in textos().ondas:
		if onda.id == id:
			return onda
	return {}


# --- A noite -----------------------------------------------------------------

# Primeiro o que ficou sem resposta, depois as ondas que chegaram, as obras e o acaso de amanhã.
static func passar_a_noite(p: Object, de_ontem: Array = []) -> void:
	p.ecos.clear()
	for caso: Dictionary in de_ontem:
		if not caso.get("visitado", false) and caso.desfecho in ["errado", "doente"]:
			anotar(p, "nao_visitou", caso.paciente)
	for caso: Dictionary in p.noticias:
		anotar(p, DESFECHOS.get(caso.desfecho, caso.desfecho), caso.paciente)
		if caso.get("descoberto", false):
			anotar(p, "enganou", caso.paciente)
	if p.acaso_de_hoje.get("aberto", false):
		anotar(p, "ignorou", p.acaso_de_hoje.id)
	var chegaram: Array = p.ondas.filter(func(onda: Dictionary) -> bool: return onda.dia <= p.dia)
	p.ondas = p.ondas.filter(func(onda: Dictionary) -> bool: return onda.dia > p.dia)
	for onda: Dictionary in chegaram:
		quebrar_onda(p, onda)
	trabalhar(p)
	if p.acasos_ligados:
		sortear(p)
	else:
		p.acaso_de_hoje = {}


# A onda chega à praia: muda o que tem de mudar e vira notícia.
static func quebrar_onda(p: Object, chegou: Dictionary) -> void:
	var onda := onda_de(chegou.id)
	if onda.is_empty():
		return  # era de uma versão antiga do jogo
	if perdeu_a_vez(p, onda, chegou.quem) or onda.has("casamento") and p.vida_ligada and mexer_no_casamento(p, onda, chegou):
		return
	var nome: String = chegou.nome if chegou.nome != "" else nome_de(chegou.quem)
	aplicar(p, onda.efeito, chegou.quem)
	var frase: String = onda.get("noticia", "").format({"nome": nome})
	if frase != "":
		p.ecos.append(frase)
		ligar(p, chegou.de, onda.causa.format({"nome": nome}), frase)


# A onda conta o que alguém fez, e esse alguém já morreu ou foi embora. A do sino é a única que é de quem morreu.
static func perdeu_a_vez(p: Object, onda: Dictionary, quem: String) -> bool:
	if onda.quando == "morreu":
		return false
	return not p.vivo(quem) or onda.efeito.get("sente", {}).keys().any(func(id: String) -> bool:
		return id != "ele" and not p.vivo(id) and nome_de(id).get_slice(" ", nome_de(id).get_slice_count(" ") - 1) in onda.get("noticia", ""))


# O dia do casamento quem marca é regras/vida.gd. Aqui a notícia espera por ele, ou o empurra para a frente.
# Devolve true se a onda não quebra hoje.
static func mexer_no_casamento(p: Object, onda: Dictionary, chegou: Dictionary) -> bool:
	var casou: bool = p.povo.gente[chegou.quem].estado == "casado"
	if onda.casamento == "adia":
		for par: Dictionary in p.povo.noivos:
			if par.quem == chegou.quem:
				par.falta += ADIA
		return casou
	if not casou:
		p.ondas.append(chegou.merged({"dia": p.dia + 1}, true))
	return not casou


static func ligar(p: Object, de: int, causa: String, efeito: String) -> void:
	p.teia.append({"de": de, "causa": causa, "dia": p.dia, "efeito": efeito})
	if p.teia.size() > NA_TEIA:
		p.teia.pop_front()


# Tudo o que uma onda ou uma resposta pode mudar.
static func aplicar(p: Object, efeito: Dictionary, quem := "") -> void:
	p.aplicar({"dinheiro": maxi(int(efeito.get("dinheiro", 0)), -p.dinheiro), "honra": int(efeito.get("honra", 0)), "fama": int(efeito.get("fama", 0))})
	p.levantar_suspeita(int(efeito.get("suspeita", 0)), efeito.get("crime", "queixa"))
	if efeito.has("vida"):
		p.vida = clampi(p.vida + int(efeito.vida), mini(p.vida, 10), 100)
	for item: String in ["ervas", "garrafas", "doses"]:
		p.mala[item] = maxi(0, p.mala[item] + int(efeito.get(item, 0)))
	for id: String in efeito.get("sente", {}):
		p.aproximar(quem if id == "ele" else id, int(efeito.sente[id]))
	if efeito.has("pratica"):
		p.praticar(efeito.pratica, p.PONTOS_POR_USO)
	if efeito.has("marca") and not efeito.marca in p.marcas:
		p.marcas.append(efeito.marca)
	for id: String in efeito.get("muda", []):
		if not id in p.mudancas:
			p.mudancas.append(id)
	for id: String in efeito.get("desfaz", []):
		p.mudancas.erase(id)
	if efeito.has("inimigo") and not quem in p.inimigos:
		p.inimigos.append(quem)
	if efeito.has("estraga"):
		# "casa": "ele" é a casa de quem a onda conta. Senão, vem o lugar e o dono.
		var estrago: Dictionary = efeito.estraga
		var dono: String = quem if estrago.get("casa", "") == "ele" else estrago.get("dono", "")
		danificar(p, estrago.get("lugar", lugar_de(dono, p)), estrago.causa, float(estrago.dano), dono)
	if efeito.has("constroi"):
		p.obras[efeito.constroi] = nova_obra(p, efeito.constroi, "nova", "", 0.0)
	if efeito.has("anota"):  # uma onda pode levantar outra
		anotar(p, efeito.anota, quem)


# --- Quem é quem -------------------------------------------------------------

static var nomes := {}
static var casas := {}  # de quem é cada casa da primeira vila, pelo número


static func ler(arquivo: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://textos/%s.json" % arquivo))


# A mesma conta de vila/moradas.gd: as casas que sobram são dos vizinhos, na ordem.
static func conhecer() -> void:
	if not nomes.is_empty():
		return
	for paciente: Dictionary in ler("consulta").pacientes:
		nomes[paciente.id] = paciente.nome
	nomes.merge(ler("vila").nomes, true)
	for id: String in Vida.ler().vindos:
		nomes[id] = Vida.ler().vindos[id].nome
	var moradas := ler("moradas")
	for id: String in moradas.moradores:
		casas[int(moradas.moradores[id].casa)] = id
		nomes[id] = moradas.moradores[id].get("nome", nomes.get(id, id))
	var n := 0
	for i in CASAS:
		if i == CASA_DO_BENTO or casas.has(i):
			continue
		casas[i] = "vizinho_%d" % i
		var modelo: Dictionary = moradas.vizinhos[n % moradas.vizinhos.size()]
		nomes[casas[i]] = modelo.nomes[n / moradas.vizinhos.size() % modelo.nomes.size()]
		n += 1


static func nome_de(id: String) -> String:
	conhecer()
	return String(nomes.get(id, id)).split(",")[0]


# A casa de cada morador, como "casa:8". O número é o mesmo de textos/moradas.json. Vazio se não é da primeira vila.
# Com a partida, é a de agora: quem casou mora na do outro, e quem chegou depois também tem a sua.
static func lugar_de(id: String, p: Object = null) -> String:
	conhecer()
	if p and p.povo.get("gente", {}).has(id):
		var mora: String = p.povo.gente[id].mora
		var casa := Vida.casa_de(p, mora if mora != "" else id)
		return "casa:%d" % casa if casa >= 0 else ""
	var qual: Variant = casas.find_key(id)
	return "" if qual == null else "casa:%d" % qual


# De quem é a casa hoje, ou "" se está vazia.
static func dono_da(p: Object, qual: int) -> String:
	conhecer()
	for id: String in p.povo.get("gente", {}):
		if p.vivo(id) and Vida.casa_de(p, id) == qual:
			return id
	var antigo: String = casas[qual]
	return antigo if p.vivo(antigo) and Vida.casa_de(p, antigo) == qual else ""


# --- Estragos e obras --------------------------------------------------------

static func tipo_de(lugar: String) -> String:
	return lugar.get_slice(":", 0)


# "feito" vai de 0 a "total", em dias de trabalho. "vai" é falso quando ninguém tem ânimo de recomeçar.
static func nova_obra(p: Object, lugar: String, causa: String, quem: String, dano: float) -> Dictionary:
	var total: float = DIAS[tipo_de(lugar)]
	var inteiro: float = 1.0 - dano if causa != "nova" else 0.0
	return {"causa": causa, "quem": quem, "total": total, "feito": total * inteiro, "vai": true, "ajuda": 0.0, "dia": p.dia}


# "dano" vai de 0 a 1. Uma casa meio queimada é uma obra que já começa pela metade.
static func danificar(p: Object, lugar: String, causa: String, dano: float, quem := "") -> bool:
	if lugar == "" or dano < SO_CHAMUSCOU:
		return false
	dano = minf(dano, 1.0)
	if p.obras.has(lugar):
		var velha: Dictionary = p.obras[lugar]
		velha.feito = minf(velha.feito, velha.total * (1.0 - dano))
	else:
		p.obras[lugar] = nova_obra(p, lugar, causa, quem, dano)
	if dano >= PERDEU_TUDO and tipo_de(lugar) in ["casa", "loja"]:
		p.obras[lugar].vai = p.acaso.randf() < chance_de_recomecar(p, quem)
		if quem != "" or tipo_de(lugar) == "loja":  # a casa vazia não era de ninguém
			anotar(p, "perdeu_a_casa" if tipo_de(lugar) == "casa" else "perdeu_a_loja", quem)
	return true


# Quem tem com quem contar recomeça. De 25% a 95%.
static func chance_de_recomecar(p: Object, quem: String) -> float:
	var animo: float = 0.65 + p.honra / 400.0 + p.intimidade.get(quem, 0) / 400.0
	if "ferramentas" in p.mudancas:
		animo += 0.15
	return clampf(animo, 0.25, 0.95)


# Quantos dias de obra cabem num dia.
static func ritmo(p: Object, obra: Dictionary) -> float:
	if not obra.vai:
		return 0.0
	var anda := 1.0
	if "ferramentas" in p.mudancas:
		anda += 0.5
	if "forja_fria" in p.mudancas:
		anda -= 0.3
	if p.chove():
		anda -= 0.4  # barro molhado não seca
	return anda


static func dias_que_faltam(p: Object, obra: Dictionary) -> int:
	return ceili((obra.total - obra.feito) / maxf(ritmo(p, obra), 0.3))


static func trabalhar(p: Object) -> void:
	for lugar: String in p.obras.keys():
		var obra: Dictionary = p.obras[lugar]
		if not obra.vai:
			if p.acaso.randf() < 0.07:
				recomecar(p, lugar)
				p.ecos.append(textos().obras.recomecou.format({"nome": nome_da_obra(lugar, obra)}))
			continue
		obra.feito += ritmo(p, obra)
		if obra.feito >= obra.total:
			p.obras.erase(lugar)
			if tipo_de(lugar) != "janela":
				var frase: String = textos().obras.pronta.format({"nome": nome_da_obra(lugar, obra)})
				p.ecos.append(frase)
				if obra.ajuda > 0:
					ligar(p, obra.dia, textos().obras.ajudou.format({"nome": nome_da_obra(lugar, obra)}), frase)
			if obra.causa == "nova":
				p.mudancas.append(lugar)
			anotar(p, "reergueu", obra.quem)


static func recomecar(p: Object, lugar: String) -> void:
	p.obras[lugar].vai = true


static func nome_da_obra(lugar: String, obra: Dictionary) -> String:
	var frases: Dictionary = textos().obras
	if tipo_de(lugar) == "loja":
		return frases.lojas.get(lugar.get_slice(":", 1), frases.loja)
	if obra.causa == "nova":
		return frases[lugar]
	if obra.quem == "":
		return frases.casa_vazia
	return (frases.janela_de if tipo_de(lugar) == "janela" else frases.casa_de).format({"nome": nome_de(obra.quem)})


# O doutor ajuda com as mãos, uma vez por dia em cada obra, ou com dinheiro.
static func ajudar(p: Object, lugar: String, com_moedas: bool) -> void:
	var obra: Dictionary = p.obras[lugar]
	var quanto := POR_MOEDAS if com_moedas else POR_AJUDA
	if com_moedas:
		p.dinheiro -= DOACAO
	else:
		p.feito_hoje.append("obra:" + lugar)
		p.praticar("vigor", p.PONTOS_POR_USO)
		p.gastar_corpo({"fome": 8, "sede": 12})
	obra.feito = minf(obra.feito + quanto, obra.total - 0.01)  # o último prego é do dono, à noite
	obra.ajuda += quanto
	p.aplicar({"dinheiro": 0, "honra": 2, "fama": 1})
	if obra.quem != "":
		p.aproximar(obra.quem, 8)
	anotar(p, "ajudou_na_obra", obra.quem)


# --- Pedra na casa dos outros ------------------------------------------------

# O que acontece quando uma pedra bate na parede de alguém. Depende de quem mora ali, da hora e de vocês dois.
# "quem" traz: em_casa, briga (se é de brigar), santo (se é de rezar), jeito (simpatia), intimidade e pedradas (hoje, com esta).
static func resposta_da_casa(quem: Dictionary, periodo: String, sorte: float) -> String:
	if not quem.em_casa:
		return "alguem_viu" if periodo in ["manha", "tarde"] and sorte < 0.5 else "ninguem"
	var de_noite := periodo in ["noite", "madrugada"]
	if quem.briga:
		if periodo == "madrugada":
			return "tiro"
		if quem.intimidade < -15 or quem.pedradas > 1 or de_noite:
			return "sai_para_brigar"
	if quem.intimidade >= 45 and quem.pedradas == 1:
		return "ri"
	if quem.santo and quem.pedradas == 1:
		return "reza"
	if de_noite or quem.pedradas > 2:
		return "chama_o_soldado"
	return "ri" if quem.jeito >= 25 and quem.pedradas == 1 else "reclama"


# O preço de cada resposta.
const CUSTO_DA_PEDRA := {
	"ninguem": {}, "alguem_viu": {"suspeita": 10, "fama": -1},
	"ri": {"sente": -2}, "reza": {"sente": -8, "honra": -3}, "reclama": {"sente": -10, "honra": -1, "fama": -1},
	"sai_para_brigar": {"sente": -15, "honra": -2, "fama": -1}, "tiro": {"sente": -15, "honra": -2, "suspeita": 5},
	"chama_o_soldado": {"sente": -12, "honra": -2, "suspeita": 28},
}


static func pagar_pela_pedra(p: Object, id: String, resposta: String, quebrou_janela: bool) -> void:
	var custo: Dictionary = CUSTO_DA_PEDRA[resposta]
	p.aplicar({"dinheiro": 0, "honra": int(custo.get("honra", 0)) - int(quebrou_janela), "fama": int(custo.get("fama", 0))})
	p.levantar_suspeita(int(custo.get("suspeita", 0)), "destruicao")
	if custo.has("sente"):
		p.aproximar(id, int(custo.sente))


# --- O acaso -----------------------------------------------------------------

# O que pode acontecer amanhã. "chuva" pede um dia de chuva, e "seca" um sem.
static func possiveis(p: Object) -> Array:
	return textos().acasos.filter(func(caso: Dictionary) -> bool:
		if p.dia < int(caso.get("dia", 2)) or p.dia - int(p.acasos_vistos.get(caso.id, -99)) < int(caso.get("descanso", DESCANSO)):
			return false
		if caso.has("se") and not (caso.se in p.marcas or caso.se in p.mudancas):
			return false
		if caso.has("se_nao") and (caso.se_nao in p.marcas or caso.se_nao in p.mudancas):
			return false
		return not caso.has("chuva") or caso.chuva == p.chove())


static func sortear(p: Object) -> void:
	p.acaso_de_hoje = {}
	var lista := possiveis(p)
	if lista.is_empty() or p.acaso.randf() >= CHANCE_DE_ACASO:
		return
	comecar_acaso(p, lista[p.acaso.randi_range(0, lista.size() - 1)].id)


static func comecar_acaso(p: Object, id: String) -> void:
	p.acasos_vistos[id] = p.dia
	var caso := acaso(id)
	if id == "vendaval":
		# O vento passa de noite: de manhã só resta ver o que ele levou.
		var qual := casa_ao_acaso(p)
		danificar(p, "casa:%d" % qual, "vento", p.acaso.randf_range(0.3, 0.5), dono_da(p, qual))
		p.ecos.append(caso.noticia.format({"nome": nome_da_obra("casa:%d" % qual, p.obras["casa:%d" % qual])}))
		return
	p.acaso_de_hoje = {"id": id, "aberto": not caso.get("fogo", false)}
	if caso.get("fogo", false):
		p.acaso_de_hoje.casa = casa_ao_acaso(p)
	else:
		p.ecos.append(caso.noticia)


static func acaso(id: String) -> Dictionary:
	for caso: Dictionary in textos().acasos:
		if caso.id == id:
			return caso
	return {}


# Uma das casas da primeira vila, menos a do Bento e as que já estão em obra.
static func casa_ao_acaso(p: Object) -> int:
	conhecer()
	var livres := casas.keys().filter(func(i: int) -> bool: return not p.obras.has("casa:%d" % i) and dono_da(p, i) != "")
	livres.sort()
	return livres[p.acaso.randi_range(0, livres.size() - 1)]


# Quem parou para ouvir escolheu, mesmo que tenha escolhido não ajudar.
static func responder(p: Object, resposta: Dictionary) -> void:
	var id: String = p.acaso_de_hoje.id
	p.acaso_de_hoje.aberto = false
	aplicar(p, resposta.get("efeito", {}))
	anotar(p, resposta.anota, id)
