extends RefCounted
# Decide que música combina com o momento. As listas de músicas estão em textos/musicas.json.

const Cidades = preload("res://regras/cidades.gd")


# A ordem importa: a primeira resposta que serve ganha. Vazio é silêncio.
static func do_momento(agora: Dictionary) -> String:
	if agora.consulta:
		return "consulta"
	if agora.perseguido:
		return "perseguicao"
	if agora.em_casa:
		return "casa"
	if agora.forro:
		return ""  # quem toca são os músicos da praça, e a trilha não toca por cima deles
	if agora.noite:
		return "noite"
	if agora.tempo in ["chuva", "verde"]:
		return "verde"
	return Cidades.LISTA[agora.cidade].id


# Uma música da lista, menos a que acabou de tocar.
static func sortear(lista: Array, anterior: Variant) -> Variant:
	var outras := lista.filter(func(item: Variant) -> bool: return item != anterior)
	return lista.front() if outras.is_empty() else outras.pick_random()
