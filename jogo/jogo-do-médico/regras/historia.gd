extends RefCounted
# Decide qual cena da história vem agora. As cenas estão em textos/historia.json.


# A primeira cena que ainda não aconteceu, se já chegou o dia dela. Só uma por dia.
static func proxima(cenas: Array, partida: Object) -> Dictionary:
	if not partida.historia_ligada or partida.ultima_cena == partida.dia:
		return {}
	var cena := primeira(cenas, partida.marcas)
	return cena if cena and partida.dia >= int(cena.dia) else {}


# Começa a procurar depois da última cena vivida: quem tem uma partida antiga
# não volta a 1878 por causa de uma cena que só entrou no jogo depois.
static func primeira(cenas: Array, marcas: Array) -> Dictionary:
	var vividas := 0
	for i in cenas.size():
		if "cena_" + String(cenas[i].id) in marcas:
			vividas = i + 1
	for cena: Dictionary in cenas.slice(vividas):
		if vale(cena, marcas):  # algumas só existem num dos caminhos
			return cena
	return {}


# A cena que começa assim que esta acaba, sem esperar outro dia.
# "emenda" é a lista das cenas depois das quais ela pode vir.
static func emenda(cenas: Array, marcas: Array, acabou: String) -> Dictionary:
	var cena := primeira(cenas, marcas)
	return cena if acabou in cena.get("emenda", []) else {}


# A conversa de fim de tarde que alguém quer ter hoje: uma por dia, depois do último doente.
# "depois_de" é a marca que abre a conversa, e "ate" a que fecha, para as que têm prazo.
static func tarde(conversas: Array, partida: Object) -> Dictionary:
	if not partida.historia_ligada or partida.tem_paciente() or "tarde" in partida.feito_hoje:
		return {}
	for conversa: Dictionary in conversas:
		var abriu: bool = conversa.depois_de in partida.marcas
		var fechou: bool = "cena_" + String(conversa.id) in partida.marcas or conversa.get("ate", "") in partida.marcas
		# A última de Seu João só vem para quem ouviu a verdade dele e virou compadre.
		var pode: bool = conversa.get("exige", []).all(func(marca: String) -> bool: return marca in partida.marcas) \
			and (not conversa.has("compadre") or partida.tem_afinidade(conversa.compadre, "compadre"))
		if abriu and not fechou and pode:
			return conversa
	return {}


# As respostas que Inácia pode ter anotado no caderno.
static func anotadas(conversas: Array, marcas: Array) -> Array[String]:
	var frases: Array[String] = []
	for conversa: Dictionary in conversas:
		for escolha: Dictionary in conversa.escolhas:
			if escolha.marca in marcas:
				frases.append(escolha.caderno)
	return frases


# --- A peste -----------------------------------------------------------------

const VILA := 400  # pessoas em Olho d'Água
const PASSA_PARA := 3.0  # cada doente passa a bexiga para três, se os três puderem pegar


# Se só uma parte da vila pode pegar, cada doente passa para 3 vezes essa parte.
# Para dar menos de um, essa parte tem de ser menor que 1/3. Ou seja: 2/3 protegidos.
static func precisa_proteger() -> int:
	return ceili(VILA * (1.0 - 1.0 / PASSA_PARA))


static func vila_depois(protegidos: int) -> String:
	if protegidos >= precisa_proteger():
		return "peste_salva"
	return "peste_ferida" if protegidos >= 150 else "peste_morta"


# Como a vila recebe a verdade. Vale como uma marca, mas muda com a honra e a fama.
static func humor(honra: int, fama: int) -> String:
	if fama >= 85:
		return "vila_descre"
	if honra >= 15:
		return "vila_ri"
	return "vila_pedra" if honra <= -15 else "vila_cala"


# Uma fala, uma pessoa ou uma escolha pode depender do que você fez antes.
static func vale(parte: Dictionary, marcas: Array) -> bool:
	if parte.has("se_nao") and parte.se_nao in marcas:
		return false
	return not parte.has("se") or parte.se in marcas


static func filtrar(partes: Array, marcas: Array) -> Array:
	return partes.filter(func(parte: Dictionary) -> bool: return vale(parte, marcas))


# Inácia atende como viu você atender a vida inteira. "conta" diz quantas vezes foi cada
# jeito, e "sorte" é um número de 0 a 1: cada jeito ocupa um pedaço do tamanho da conta.
static func heranca(conta: Dictionary, sorte: float) -> String:
	var total := 0
	for jeito: String in conta:
		total += conta[jeito]
	if total == 0:
		return "herdou_tratar"
	var resto := sorte * total
	for jeito: String in conta:
		resto -= conta[jeito]
		if resto < 0:
			return "herdou_" + jeito
	return "herdou_tratar"
