extends RefCounted
# O que fica de cada bicho: couro, pele, escama, dente, carne e sebo. Tudo vai para a despensa.
# O preço de cada coisa e o que se faz com ela estão em regras/oficio.gd, e os nomes, em textos/propriedade.json.
#
# Para um bicho novo: uma linha em DEIXA, com a chave igual ao "tipo" dele em vila/bicho.gd ou ao nome em regras/caca.gd.

const DEIXA := {
	# Os que brigam, de regras/feras.gd.
	"cobra": {"couro_de_cobra": 1},
	"teiu": {"couro_de_teiu": 1, "sebo": 1, "caca": 1},
	"caititu": {"couro_de_caititu": 1, "caca": 2},
	"jacare": {"couro_de_jacare": 1, "caca": 2},
	"onca": {"pele_de_onca": 1, "dente": 1},
	"pintada": {"pele_de_pintada": 1, "dente": 1},
	# Os que só fogem.
	"veado": {"couro_de_veado": 1, "caca": 3},
	"raposa": {"pele_de_raposa": 1},
	"tatu": {"casco_de_tatu": 1, "caca": 1},
	# A caça miúda, de regras/caca.gd.
	"prea": {"caca": 1, "couro_miudo": 1},
	"moco": {"caca": 2, "couro_miudo": 1},
	"cutia": {"caca": 2, "couro_miudo": 1, "sebo": 1},
}
# Quantos golpes de dano 1 aguenta quem não briga. A garrucha tira 4: um tiro certo derruba qualquer um destes.
const FOLEGO := {"veado": 4, "raposa": 2, "tatu": 2}
# O bicho grande deixa mais, e o mirrado deixa menos. Cada número soma ao de DEIXA. O couro é um só: bicho nenhum tem dois.
const PORTE := {
	"grande": {
		"cobra": {"sebo": 1}, "teiu": {"sebo": 1, "caca": 1}, "caititu": {"caca": 2}, "jacare": {"caca": 2, "sebo": 1},
		"onca": {"dente": 1, "sebo": 1}, "pintada": {"dente": 2, "sebo": 1},
		"veado": {"caca": 2}, "raposa": {"sebo": 1}, "tatu": {"caca": 1},
	},
	"mirrado": {
		"teiu": {"sebo": -1}, "caititu": {"caca": -1}, "jacare": {"caca": -1}, "onca": {"dente": -1}, "veado": {"caca": -1}, "tatu": {"caca": -1},
	},
}
# Cangati e jundiá são de couro liso. Agulha e cavala têm escama miúda demais para servir.
const COM_ESCAMA: Array[String] = ["piaba", "piau", "traira", "curimata", "cioba", "garoupa"]


# O que sai deste bicho, já com o porte. O que dá zero não entra na lista.
static func de(bicho: String, porte := "comum") -> Dictionary:
	var muda: Dictionary = PORTE.get(porte, {}).get(bicho, {})
	var lista := {}
	for coisa: String in DEIXA[bicho].keys() + muda.keys():
		var quantos: int = int(DEIXA[bicho].get(coisa, 0)) + int(muda.get(coisa, 0))
		if quantos > 0:
			lista[coisa] = quantos
	return lista


static func levar(bicho: String, partida: Object, porte := "comum") -> void:
	var lista := de(bicho, porte)
	for coisa: String in lista:
		partida.Oficio.por(coisa, lista[coisa], partida)


# Um punhado de escamas para cada posta do peixe.
static func escamas(peixe: String, postas: int) -> int:
	return postas if peixe in COM_ESCAMA else 0
