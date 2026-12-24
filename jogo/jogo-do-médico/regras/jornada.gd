extends RefCounted
# As missões das cidades e as casas de fé: o que está aberto, em que etapa e o que uma escolha muda.
# As falas e os números estão em textos/jornada.json. Quem desenha é vila/jornada.gd.

const FEITA := -1


# Em que etapa a missão está: 0 é o começo, FEITA é acabada.
static func etapa(partida: Object, missao: Dictionary) -> int:
	return partida.jornada.get(missao.id, 0)


# "se" são marcas que precisam existir, e "depois_de" são missões acabadas antes.
# "ate_ano" fecha a missão quando a história passa daquele tempo.
static func aberta(partida: Object, missao: Dictionary) -> bool:
	if etapa(partida, missao) == FEITA:
		return false
	if etapa(partida, missao) > 0:
		return true  # quem já começou pode acabar
	if partida.ano > int(missao.get("ate_ano", 9999)):
		return false
	return (missao.get("se", []).all(func(marca: String) -> bool: return marca in partida.marcas)
		and missao.get("depois_de", []).all(func(id: String) -> bool: return partida.jornada.get(id, 0) == FEITA))


# "se" mostra a resposta quando todas as marcas existem. "se_nao" a esconde nesse mesmo caso.
static func vale(partida: Object, resposta: Dictionary) -> bool:
	var tem := func(marca: String) -> bool: return marca in partida.marcas
	if resposta.has("se_nao") and resposta.se_nao.all(tem):
		return false
	return resposta.get("se", []).all(tem)


# O que falta para poder escolher, ou vazio. A resposta aparece apagada, com o motivo ao lado.
static func falta(partida: Object, resposta: Dictionary) -> String:
	if partida.dinheiro + int(resposta.get("dinheiro", 0)) < 0:
		return "moedas"
	if resposta.has("provas"):
		var tem: Array = resposta.provas.filter(func(marca: String) -> bool: return marca in partida.marcas)
		if tem.size() < int(resposta.quantas):
			return "provas"
	return ""


# Guarda a escolha. "resultado" é a resposta ou, se a tentativa não deu certo, a falha dela.
static func viver(partida: Object, missao: Dictionary, resultado: Dictionary) -> void:
	for marca: String in resultado.get("marcas", []):
		if not marca in partida.marcas:
			partida.marcas.append(marca)
	# Ninguém fica devendo: se a pena é de seis moedas e só há quatro, vão as quatro.
	partida.aplicar({"dinheiro": maxi(int(resultado.get("dinheiro", 0)), -partida.dinheiro), "honra": int(resultado.get("honra", 0)), "fama": int(resultado.get("fama", 0))})
	partida.levantar_suspeita(int(resultado.get("suspeita", 0)))
	partida.vida = clampi(partida.vida + int(resultado.get("vida", 0)), 10, 100)
	partida.mala.ervas += int(resultado.get("ervas", 0))
	for habilidade: String in resultado.get("pratica", {}):
		if partida.pontos.has(habilidade):
			partida.praticar(habilidade, int(resultado.pratica[habilidade]))
	if resultado.get("entrega", false):
		partida.levando = {}
	if resultado.has("leva"):
		partida.levando = {"missao": missao.id, "tipo": resultado.leva.tipo, "nome": resultado.leva.nome, "animal": ""}
	if resultado.has("vai"):
		partida.jornada[missao.id] = int(resultado.vai)
	elif not resultado.get("fica", false):
		partida.jornada[missao.id] = FEITA
	else:
		partida.feito_hoje.append("jornada_" + missao.id)


# Quantas das casas de fé Bento já visitou.
static func casas_de_fe(partida: Object, todas: Array) -> int:
	return todas.filter(func(missao: Dictionary) -> bool:
		return missao.get("fe", false) and etapa(partida, missao) == FEITA).size()
