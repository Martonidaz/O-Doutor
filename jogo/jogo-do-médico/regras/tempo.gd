extends RefCounted
# A hora do dia, o tempo que faz e os anos que passam.

# As cores do céu em cada hora. Entre duas horas, a cor é misturada.
# "altura" é o ângulo do sol acima do chão, em graus. De noite, quem ilumina é a lua.
const HORAS: Array[Dictionary] = [
	{"hora": 0.0, "alto": "0d1530", "horizonte": "26324f", "luz": "9db4e8", "forca": 0.16, "ambiente": "4a5a88", "altura": 50.0},
	{"hora": 4.8, "alto": "1d2a50", "horizonte": "6a5570", "luz": "9db4e8", "forca": 0.12, "ambiente": "56608a", "altura": 25.0},
	{"hora": 6.0, "alto": "5f86b0", "horizonte": "f2b27c", "luz": "ffc58a", "forca": 0.42, "ambiente": "c39a86", "altura": 14.0},
	{"hora": 8.0, "alto": "4f88b8", "horizonte": "dfd9cc", "luz": "ffeed6", "forca": 0.44, "ambiente": "c9b6a0", "altura": 40.0},
	{"hora": 12.0, "alto": "3f7fbc", "horizonte": "cfdbe0", "luz": "fff6e6", "forca": 0.5, "ambiente": "cbbca8", "altura": 72.0},
	{"hora": 15.5, "alto": "4f88b8", "horizonte": "e2d6c2", "luz": "ffe6c0", "forca": 0.45, "ambiente": "c9b49a", "altura": 38.0},
	{"hora": 17.5, "alto": "546a9a", "horizonte": "f08a4a", "luz": "ff9a55", "forca": 0.46, "ambiente": "c08a78", "altura": 11.0},
	{"hora": 18.6, "alto": "232a54", "horizonte": "8a4a5a", "luz": "b0a0d8", "forca": 0.14, "ambiente": "64587e", "altura": 20.0},
	{"hora": 24.0, "alto": "0d1530", "horizonte": "26324f", "luz": "9db4e8", "forca": 0.16, "ambiente": "4a5a88", "altura": 50.0},
]

# O que cada tempo faz com a cena. "verde" vai para as plantas.
const TEMPOS := {
	"estio": {"verde": 0.35, "nevoa": "d3c9ba", "longe": 150.0, "tinge": "ffffff", "sol": 1.0},
	"seca": {"verde": 0.0, "nevoa": "cbb596", "longe": 110.0, "tinge": "f4e3cd", "sol": 1.0},
	"chuva": {"verde": 0.6, "nevoa": "8f97a0", "longe": 60.0, "tinge": "8d99a8", "sol": 0.4},
	"verde": {"verde": 1.0, "nevoa": "cbd6cf", "longe": 170.0, "tinge": "eef6ff", "sol": 1.0},
	"lembranca": {"verde": 0.3, "nevoa": "d9b98a", "longe": 45.0, "tinge": "e8c48c", "sol": 1.1},
	"sangue": {"verde": 0.2, "nevoa": "5a1c1c", "longe": 60.0, "tinge": "c04038", "sol": 0.9},
}


# Mistura as duas linhas da tabela em volta da hora pedida.
static func ceu(hora: float) -> Dictionary:
	hora = fposmod(hora, 24.0)
	var i := 0
	while HORAS[i + 1].hora < hora:
		i += 1
	var de := HORAS[i]
	var ate := HORAS[i + 1]
	var t: float = (hora - de.hora) / (ate.hora - de.hora)
	var agora := {}
	for campo: String in de:
		if de[campo] is String:
			agora[campo] = Color(de[campo]).lerp(Color(ate[campo]), t)
		else:
			agora[campo] = lerpf(de[campo], ate[campo], t)
	return agora


# O relógio da vila anda sozinho: um minuto de verdade é uma hora na vila.
# As horas depois da meia-noite contam 24, 25, 26... até amanhecer, porque ainda são a noite do mesmo dia.
const HORAS_POR_SEGUNDO := 1.0 / 60.0
const COMECO := 7.5
const ANOITECE := 18.2  # quem ainda esperava o doutor vai para casa
const TARDE_DEMAIS := 26.0  # duas da madrugada: o jogo avisa que o dia está para virar
const AMANHECE := 29.5  # cinco e meia: quem não dormiu vê o outro dia começar
const CONSULTA := 1.0  # o menos que uma consulta gasta do dia, em horas


# Cada doente leva um pedaço do dia. O último sai no fim da tarde.
static func hora_do_dia(atendidos: int, total: int) -> float:
	return lerpf(7.5, 17.4, clampf(float(atendidos) / total, 0.0, 1.0))


# A Grande Seca foi de 1877 a 1880. Antes de o ano virar, chuva é notícia rara:
# uma trovoada por semana, que não salva a roça. O dia seguinte ainda amanhece com alguma folha.
static func tempo_do_dia(dia: int, ano: int) -> String:
	if ano >= 1880:
		return ["verde", "verde", "chuva"][dia % 3]
	if dia % 7 == 6:
		return "chuva"
	return "estio" if dia <= 3 or dia % 7 == 0 else "seca"


static func de_noite(hora: float) -> bool:
	return hora < 5.5 or hora > 18.2


# De noite ninguém diz "bom dia".
static func saudar(frase: String, hora: float) -> String:
	if not de_noite(hora):
		return frase
	if frase.begins_with("Dia, "):
		frase = "Noite, " + frase.trim_prefix("Dia, ")
	return frase.replace("Bom dia", "Boa noite").replace("Boa tarde", "Boa noite")
