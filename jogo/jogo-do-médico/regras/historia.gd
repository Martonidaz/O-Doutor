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


# Como a vila recebe a verdade. Vale como uma marca, mas muda com a honra e a fama.
static func humor(honra: int, fama: int) -> String:
	if fama >= 85:
		return "vila_descre"
	if honra >= 15:
		return "vila_ri"
	return "vila_pedra" if honra <= -15 else "vila_cala"


# Uma fala, uma pessoa ou uma escolha pode depender do que você fez antes.
static func vale(parte: Dictionary, marcas: Array) -> bool:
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
