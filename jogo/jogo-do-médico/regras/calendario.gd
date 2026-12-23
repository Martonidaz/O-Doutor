extends RefCounted
# A folhinha do jogo. Cada dia é um número só, e assim somar um dia é somar 1.
# O computador conta os dias a partir de 1º de janeiro de 1970. Antes disso, o número é negativo.

const SEGUNDOS_POR_DIA := 86400  # 24 horas x 60 minutos x 60 segundos
# 20 de março de 1878, o dia seguinte ao de São José. Diz o povo que, sem chuva em São José,
# o ano é de seca. No jogo, a chuva só volta em outro São José, o de 1880.
const INICIO := -33524
const SEM_DATA := 0


# De "1880-06-23" para o número do dia.
static func ler(texto: String) -> int:
	return int(Time.get_unix_time_from_datetime_string(texto)) / SEGUNDOS_POR_DIA


# Do número para {"year", "month", "day", "weekday"}. O Godot já sabe dos anos bissextos.
static func partes(data: int) -> Dictionary:
	return Time.get_date_dict_from_unix_time(data * SEGUNDOS_POR_DIA)


# Dia, mês e ano, como se escreve no Brasil. %02d põe um zero na frente quando falta.
static func escrever(data: int) -> String:
	var hoje := partes(data)
	return "%02d/%02d/%d" % [hoje.day, hoje.month, hoje.year]


# De 7.5 para "07:30". A parte depois da vírgula é um pedaço de hora: 0,5 x 60 = 30 minutos.
static func escrever_hora(hora: float) -> String:
	var minutos := posmod(int(hora * 60), 24 * 60)
	return "%02d:%02d" % [minutos / 60, minutos % 60]


# Uma partida guardada antes de haver folhinha: parte da última cena vivida que tem data.
static func recontar(cenas: Array, marcas: Array, dia: int) -> int:
	var data := INICIO + dia - 1
	for cena: Dictionary in cenas:
		if cena.has("data") and "cena_" + String(cena.id) in marcas:
			data = ler(cena.data) + maxi(0, dia - int(cena.dia))
	return data
