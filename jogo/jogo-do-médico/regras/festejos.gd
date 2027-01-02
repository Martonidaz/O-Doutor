extends RefCounted
# A folhinha das festas: que dia cai o entrudo, a Paixão, o Natal e cada feriado do Império.
# As festas juninas têm regras próprias, em regras/festa.gd. O que se faz em cada festa está em regras/ritos.gd.

const Calendario = preload("res://regras/calendario.gd")

# Festas com dia certo. De mês e dia até mês e dia, contando os dois.
const FIXAS := {
	"constituicao": [[3, 25], [3, 25]],
	"independencia": [[9, 7], [9, 7]],
	"finados": [[11, 2], [11, 2]],
	"aniversario": [[12, 2], [12, 2]],
	"galo": [[12, 24], [12, 24]],
	"boi": [[12, 25], [1, 6]],
}
# Festas que andam com a Páscoa: quantos dias antes (negativo) ou depois dela.
const MOVEIS := {
	"entrudo": [-49, -47],
	"paixao": [-2, -2],
	"judas": [-1, -1],
}
# Os três dias de festa nacional que a lei de 1848 deixou.
const NACIONAIS: Array[String] = ["constituicao", "independencia", "aniversario"]
const ANO := 366  # até onde procurar a próxima festa


# O domingo de Páscoa é o primeiro depois da lua cheia que vem a partir de 21 de março.
# A conta é a de Gauss e Butcher. Só usa divisão inteira e resto: a divisão diz quantas vezes coube, e o resto, o que sobrou.
static func pascoa(ano: int) -> int:
	var lua := ano % 19  # a lua volta às mesmas datas a cada 19 anos
	var seculo := ano / 100
	var resto := ano % 100
	# "cheia" é quantos dias depois de 21 de março vem a lua cheia. O século entra por causa dos anos bissextos pulados.
	var cheia := (19 * lua + seculo - seculo / 4 - (seculo - (seculo + 8) / 25 + 1) / 3 + 15) % 30
	# "domingo" é quantos dias faltam dali até o domingo.
	var domingo := (32 + 2 * (seculo % 4) + 2 * (resto / 4) - cheia - resto % 4) % 7
	var ajuste := (lua + 11 * cheia + 22 * domingo) / 451  # duas exceções da Igreja, para não passar de 25 de abril
	var conta := cheia + domingo - 7 * ajuste + 114
	return Calendario.ler("%04d-%02d-%02d" % [ano, conta / 31, conta % 31 + 1])


# As festas de um dia, pelo nome. Quase sempre a lista vem vazia.
static func no_dia(data: int) -> Array[String]:
	var hoje := Calendario.partes(data)
	var qual: int = hoje.month * 100 + hoje.day  # 25 de dezembro vira 1225: dá para comparar com < e >
	var lista: Array[String] = []
	for id: String in FIXAS:
		var de: int = FIXAS[id][0][0] * 100 + FIXAS[id][0][1]
		var ate: int = FIXAS[id][1][0] * 100 + FIXAS[id][1][1]
		# Uma festa que vira o ano começa depois do dia em que acaba: vale de "de" em diante ou até "ate".
		if (qual >= de and qual <= ate) if de <= ate else (qual >= de or qual <= ate):
			lista.append(id)
	var depois: int = data - pascoa(hoje.year)
	for id: String in MOVEIS:
		if depois >= MOVEIS[id][0] and depois <= MOVEIS[id][1]:
			lista.append(id)
	return lista


# As repartições do governo fecham: domingo, festa nacional, Paixão, Finados e Natal.
static func feriado(data: int) -> bool:
	var hoje := Calendario.partes(data)
	if hoje.weekday == 0 or (hoje.month == 12 and hoje.day == 25):
		return true
	return no_dia(data).any(func(id: String) -> bool: return id in NACIONAIS or id in ["paixao", "finados"])


# As próximas festas, a partir de hoje: [{"id": "judas", "data": -33494}, ...]. Uma festa de vários dias conta no primeiro.
static func proximas(data: int, quantas: int) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var vistas: Array[String] = []
	for dia in range(data, data + ANO):
		for id in no_dia(dia):
			if not id in vistas:
				vistas.append(id)
				lista.append({"id": id, "data": dia})
				if lista.size() == quantas:
					return lista
	return lista
