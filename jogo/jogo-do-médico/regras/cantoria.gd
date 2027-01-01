extends RefCounted
# Quem canta na rua, o quê e quando. Só contas, para dar para testar sem abrir o jogo.
# As letras estão em textos/cantorias.json. Quem põe a pessoa para tocar é vila/cantoria.gd.

const ESPERA := Vector2(60.0, 150.0)  # segundos entre uma cantoria e outra, sorteados
const PRIMEIRA := Vector2(20.0, 50.0)  # e até a primeira do dia


# A música serve para esta pessoa, a esta hora? "lida" é o trabalho que ela faz, ou "" para quem só passa.
static func serve(musica: Dictionary, mulher: bool, lida: String, periodo: String) -> bool:
	if not periodo in musica.horas:
		return false
	if musica.quem != "qualquer" and (musica.quem == "mulher") != mulher:
		return false
	if lida == "tocar":
		return musica.instrumento == "rabeca"  # já está com a rabeca na mão
	return lida in musica.get("na_lida", [""])


# O que esta pessoa pode cantar agora. Nunca a que acabou de tocar, se houver outra.
static func repertorio(musicas: Array, mulher: bool, lida: String, periodo: String, ultima := "") -> Array:
	var lista := musicas.filter(func(musica: Dictionary) -> bool: return serve(musica, mulher, lida, periodo))
	var novas := lista.filter(func(musica: Dictionary) -> bool: return musica.arquivo != ultima)
	return lista if novas.is_empty() else novas


# De 0 a 1: quanto as mãos estão abertas. Zero na batida, quando elas se encontram.
static func abertura(batida: float) -> float:
	return absf(sin(PI * batida))
