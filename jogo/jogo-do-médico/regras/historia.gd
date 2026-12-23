extends RefCounted
# Decide qual cena da história vem agora. As cenas estão em textos/historia.json.


# A primeira cena que ainda não aconteceu, se já chegou o dia dela. Só uma por dia.
static func proxima(cenas: Array, partida: Object) -> Dictionary:
	if not partida.historia_ligada or partida.ultima_cena == partida.dia:
		return {}
	for cena: Dictionary in cenas:
		if not "cena_" + String(cena.id) in partida.marcas:
			return cena if partida.dia >= int(cena.dia) else {}
	return {}


# Uma fala, uma pessoa ou uma escolha pode depender do que você fez antes.
static func vale(parte: Dictionary, marcas: Array) -> bool:
	return not parte.has("se") or parte.se in marcas


static func filtrar(partes: Array, marcas: Array) -> Array:
	return partes.filter(func(parte: Dictionary) -> bool: return vale(parte, marcas))
