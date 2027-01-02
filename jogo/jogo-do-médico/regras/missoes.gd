extends RefCounted
# As contas das missões: quando cada uma se oferece, o que cada escolha muda e quando uma tarefa falha.
# Aqui não há tela nem boneco. O texto está em textos/missoes.json, e quem encena é vila/missoes.gd.

const Vida = preload("res://regras/vida.gd")
const COMECO := "inicio"
const ESTRANHOS_POR_DIA := 2
const PEDIDOS_POR_DIA := 2
const CORRENDO := 4.0  # metros por segundo: o médico anda a 3 e corre a 6
const RACHA := 0.55  # quanto o barro racha por segundo de corrida; 1 é quebrado
const DESCONFIA := 0.8  # quanto a desconfiança sobe por segundo à vista
const ESQUECE := 0.2  # quanto ela desce por segundo fora da vista
const LONGE_DEMAIS := 34.0  # metros: daí em diante o médico perde quem está seguindo


# --- Quando uma missão aparece -----------------------------------------------

# "agora" é o retrato da partida feito por retrato(). Cada chave de "quando" é uma exigência, e todas têm de valer.
static func pode(quando: Dictionary, agora: Dictionary) -> bool:
	for chave: String in quando:
		var pede: Variant = quando[chave]
		match chave:
			"dia", "boato", "rival":  # pelo menos isto
				if agora[chave] < int(pede):
					return false
			"honra", "fama", "ano":  # uma faixa: [de, até]
				if agora[chave] < int(pede[0]) or agora[chave] > int(pede[1]):
					return false
			"cidade":
				if agora.cidade != int(pede):
					return false
			"periodo", "tempo":
				if not agora[chave] in pede:
					return false
			"se":
				if not pede.all(func(marca: String) -> bool: return marca in agora.marcas):
					return false
			"se_alguma":
				if not pede.any(func(marca: String) -> bool: return marca in agora.marcas):
					return false
			"se_nao":
				if pede.any(func(marca: String) -> bool: return marca in agora.marcas):
					return false
			"intimidade":
				for quem: String in pede:
					if agora.intimidade.get(quem, 0) < int(pede[quem]):
						return false
			"sabe":
				if not agora.sabem.has(pede):
					return false
			"alguem_ataca":
				if not "ataca" in agora.sabem.values():
					return false
			"apos":  # {"id da missão": dias desde que acabou}
				for id: String in pede:
					if not acabou(agora.missoes, id) or agora.dia - int(agora.missoes[id].dia) < int(pede[id]):
						return false
			_:
				push_error("Exigência que ninguém conhece: " + chave)
				return false
	return true


static func retrato(partida: Object, periodo: String, tempo: String) -> Dictionary:
	return {"dia": partida.dia, "ano": partida.ano, "honra": partida.honra, "fama": partida.fama, "cidade": partida.cidade,
		"marcas": partida.marcas, "intimidade": partida.intimidade, "missoes": partida.missoes, "sabem": partida.sabem,
		"boato": partida.boato, "rival": partida.rival, "periodo": periodo, "tempo": tempo, "partida": partida}


static func acabou(missoes: Dictionary, id: String) -> bool:
	return missoes.has(id) and missoes[id].passo == ""


static func andando(missoes: Dictionary, id: String) -> bool:
	return missoes.has(id) and missoes[id].passo != ""


static var gente := {}  # o id de cada missão e de quem ela precisa


static func gente_de(id: String) -> Array:
	if gente.is_empty():
		for missao: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://textos/missoes.json")).missoes:
			gente[missao.id] = [missao.get("quem", "")] + missao.passos.values().map(func(passo: Dictionary) -> String: return passo.get("com", ""))
	return gente.get(id, [])


# Quem morreu, foi embora ou já casou não pode mais fazer a parte dele.
static func ha_gente(partida: Object, id: String) -> bool:
	return gente_de(id).all(partida.vivo) and Vida.sao_solteiros(partida, id)


# Há uma missão em andamento que ainda passa por esta pessoa?
static func precisam_de(partida: Object, quem: String) -> bool:
	return partida.missoes.keys().any(func(id: String) -> bool: return andando(partida.missoes, id) and quem in gente_de(id))


static func perder(partida: Object, quem: String) -> void:
	for id: String in partida.missoes.keys():
		if andando(partida.missoes, id) and quem in gente_de(id):
			ir_para(partida, id, "", "morreu")


# As que se oferecem agora. As tramas aparecem sempre que podem. Estranhos e pedidos, só alguns por dia:
# a ordem sai de uma conta com o nome e o dia, então é a mesma o dia inteiro e outra amanhã.
static func ofertas(lista: Array, agora: Dictionary) -> Array:
	var livres := lista.filter(func(missao: Dictionary) -> bool:
		if andando(agora.missoes, missao.id) or not ha_gente(agora.partida, missao.id):
			return false
		if acabou(agora.missoes, missao.id):
			var volta := int(missao.get("repete", 0))
			if volta == 0 or agora.dia - int(agora.missoes[missao.id].dia) < volta:
				return false
		return pode(missao.quando, agora))
	var escolhidas := []
	for tipo: String in ["estranho", "pedido"]:
		var deste := livres.filter(func(missao: Dictionary) -> bool: return missao.tipo == tipo)
		deste.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return sorte(a.id, agora.dia) < sorte(b.id, agora.dia))
		escolhidas += deste.slice(0, ESTRANHOS_POR_DIA if tipo == "estranho" else PEDIDOS_POR_DIA)
	return livres.filter(func(missao: Dictionary) -> bool: return not missao.tipo in ["estranho", "pedido"]) + escolhidas


# Um número de 0 a 99 que parece ao acaso, mas é sempre o mesmo para o mesmo nome e o mesmo dia.
# hash() sozinho não serve: de um dia para o outro todos os nomes andam juntos, e a ordem quase não muda.
# rand_from_seed() embaralha o número, e a fila de amanhã não tem nada a ver com a de hoje.
static func sorte(nome: String, dia: int) -> int:
	return rand_from_seed(hash("%s no dia %d" % [nome, dia]))[0] % 100


# --- O que uma escolha muda --------------------------------------------------

# Mentir é convencer com o risco de já ser conhecido como mentiroso. Quem gosta de você acredita mais.
static func chance_de_mentir(convencer: int, intimidade: int, boato: int) -> int:
	return clampi(convencer + roundi(intimidade / 5.0) - roundi(boato / 4.0), 5, 95)


# Só mete medo quem tem fama de ruim.
static func chance_de_intimidar(honra: int, suspeita: int) -> int:
	return clampi(30 - roundi(honra / 2.5) + roundi(suspeita / 5.0), 5, 90)


static func chance(jeito: String, partida: Object, quem: String) -> int:
	match jeito:
		"mentir":
			return chance_de_mentir(partida.chance_de_convencer(), partida.intimidade.get(quem, 0), partida.boato)
		"intimidar":
			if partida.has_method("chance_de_intimidar"):
				return partida.chance_de_intimidar()
			return chance_de_intimidar(partida.honra, partida.suspeita)
	return partida.chance_de_convencer()


# Dá para pagar o que a resposta e a falha dela custam?
static func pode_escolher(partida: Object, resposta: Dictionary) -> bool:
	var custo := maxi(-int(resposta.get("dinheiro", 0)), -int(resposta.get("falha", {}).get("dinheiro", 0)))
	return partida.dinheiro >= custo and partida.mala.ervas >= -int(resposta.get("ervas", 0)) \
		and (not resposta.has("se") or resposta.se in partida.marcas)


static func aplicar(partida: Object, resposta: Dictionary) -> void:
	partida.aplicar({"dinheiro": maxi(int(resposta.get("dinheiro", 0)), -partida.dinheiro),
		"honra": int(resposta.get("honra", 0)), "fama": int(resposta.get("fama", 0))})
	partida.levantar_suspeita(int(resposta.get("suspeita", 0)))
	if resposta.has("vida"):  # uma missão machuca, mas não derruba
		partida.vida = clampi(partida.vida + int(resposta.vida), mini(partida.vida, 10), 100)
	partida.mala.ervas = maxi(0, partida.mala.ervas + int(resposta.get("ervas", 0)))
	for quem: String in resposta.get("intimidade", {}):
		partida.aproximar(quem, int(resposta.intimidade[quem]))
	if resposta.has("pratica"):
		partida.praticar(resposta.pratica, partida.PONTOS_POR_USO)
	if resposta.has("marca"):
		partida.marcas.append(resposta.marca)
	if resposta.has("item") and not resposta.item in partida.itens:
		partida.itens.append(resposta.item)
	if resposta.has("recado"):
		partida.recados.append(resposta.recado)
	if resposta.has("boato"):
		partida.boato = clampi(partida.boato + int(resposta.boato), 0, 100)
	if resposta.has("rival") and partida.rival >= 0:
		partida.rival = clampi(partida.rival + int(resposta.rival), 0, 100)
	if resposta.has("rival_chega"):
		partida.rival = int(resposta.rival_chega)
	if resposta.has("rival_sai"):
		partida.rival = -1
	for quem: String in resposta.get("sabe", {}):
		partida.sabem[quem] = resposta.sabe[quem]
	if resposta.has("esquece"):
		partida.sabem.erase(resposta.esquece)


# --- Andar na missão ---------------------------------------------------------

# Vai para o passo seguinte ou, com "" , acaba. O dia guardado é o do começo do passo.
static func ir_para(partida: Object, id: String, passo: String, como := "") -> void:
	partida.missoes[id] = {"passo": passo, "dia": partida.dia, "fim": como}


# Um passo de espera acabou?
static func esperou(passo: Dictionary, estado: Dictionary, dia: int) -> bool:
	return passo.tipo == "esperar" and dia - int(estado.dia) >= int(passo.dias)


# Uma carta escrita ou um desafio de versos: cada rodada vale pontos, e a soma escolhe o resultado.
# "resultados" vem do que pede mais pontos para o que pede menos.
static func resultado(resultados: Array, pontos: int) -> Dictionary:
	for candidato: Dictionary in resultados:
		if pontos >= int(candidato.minimo):
			return candidato
	return resultados.back()


# --- Tarefas que podem dar errado --------------------------------------------

# O barro aguenta passo. Corrida, não: cada segundo correndo abre mais a rachadura, e ela não fecha.
static func rachar(rachadura: float, velocidade: float, delta: float) -> float:
	return minf(1.0, rachadura + (RACHA * delta if velocidade > CORRENDO else 0.0))


# Quem é seguido desconfia aos poucos e esquece mais devagar ainda.
static func desconfiar(quanto: float, viu: bool, delta: float) -> float:
	return clampf(quanto + (DESCONFIA if viu else -ESQUECE) * delta, 0.0, 1.0)
