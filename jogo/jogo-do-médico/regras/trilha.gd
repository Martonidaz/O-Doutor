extends RefCounted
# Decide que música combina com o momento. As listas de músicas estão em textos/musicas.json.

const Cidades = preload("res://regras/cidades.gd")
const Minhas = preload("res://regras/minhas.gd")


# A ordem importa: a primeira resposta que serve ganha. Vazio é silêncio.
static func do_momento(agora: Dictionary) -> String:
	if agora.consulta:
		return "consulta"
	if agora.perseguido:
		return "perseguicao"
	if agora.em_casa:
		return "casa"
	if agora.forro or agora.roda:
		return ""  # quem toca são os músicos da praça, a roda de capoeira ou alguém na rua. A trilha não toca por cima deles
	if agora.noite:
		return "noite"
	if agora.tempo in ["chuva", "verde"]:
		return "verde"
	return Cidades.LISTA[agora.cidade].id


# Em que batida a gravação está neste segundo. As do jogo têm andamento fixo. A que o jogador trouxe tem uma lista com a
# hora de cada batida, em "pulsos", porque quem toca de verdade acelera e atrasa.
static func batida(musica: Dictionary, segundos: float) -> float:
	var pulsos: PackedFloat32Array = musica.get("pulsos", PackedFloat32Array())
	if pulsos.size() < 2:
		return segundos * musica.bpm / 60.0
	var i := clampi(pulsos.bsearch(segundos, false) - 1, 0, pulsos.size() - 2)
	return i + (segundos - pulsos[i]) / (pulsos[i + 1] - pulsos[i])


# Alguém está cantando agora? Depois do último verso, e num verso vazio do .lrc, não.
static func canta(musica: Dictionary, segundos: float) -> bool:
	if musica.letra.is_empty():
		return musica.has("forca")  # a do jogador, sem letra: a boca segue o som
	var numero := verso(musica, segundos)
	if musica.has("tempos"):
		return numero >= 0 and musica.letra[numero] != ""
	return numero >= 0 and batida(musica, segundos) < musica.entrada + musica.letra.size() * musica.batidas_por_verso


# De 0 a 1: quanto a boca de quem canta está aberta. Nas do jogo, abre e fecha a cada meia batida, o tempo de uma sílaba.
static func boca(musica: Dictionary, segundos: float) -> float:
	if not canta(musica, segundos):
		return 0.0
	var forca: PackedByteArray = musica.get("forca", PackedByteArray())
	if forca.is_empty():
		return absf(sin(TAU * batida(musica, segundos)))
	return forca[clampi(floori(segundos * Minhas.POR_SEGUNDO), 0, forca.size() - 1)] / 255.0


# Que verso a gravação está cantando neste segundo. Antes da voz, -1.
static func verso(musica: Dictionary, segundos: float) -> int:
	if musica.has("tempos"):
		return musica.tempos.bsearch(segundos, false) - 1
	var numero := floori((segundos * musica.bpm / 60.0 - musica.entrada) / musica.batidas_por_verso)
	return clampi(numero, -1, musica.letra.size() - 1)


# Uma música da lista, menos a que acabou de tocar.
static func sortear(lista: Array, anterior: Variant) -> Variant:
	var outras := lista.filter(func(item: Variant) -> bool: return item != anterior)
	return lista.front() if outras.is_empty() else outras.pick_random()
