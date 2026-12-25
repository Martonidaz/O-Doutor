extends RefCounted
# Quando Bento está parado, em que ele pensa? As frases estão em textos/ocio.json.

const PRIMEIRO := 9.0  # segundos parado até o primeiro gesto
const ENTRE := [10.0, 17.0]  # daí em diante, um gesto a cada tantos segundos
const CHANCE_DE_PENSAR := 0.55  # os outros gestos são calados
const APERTA := 70  # a mesma medida de fome e sede de regras/habilidades.gd
const POUCA_VIDA := 40


# Tudo o que é verdade agora, do mais urgente ao mais comum. "sempre" fecha a lista.
static func situacoes(agora: Dictionary) -> Array[String]:
	var lista: Array[String] = []
	var provas := {
		"bebado": agora.embriaguez > 0.35,
		"doente": agora.doente != "",
		"ferido": agora.vida < POUCA_VIDA,
		"sede": agora.sede >= APERTA,
		"fome": agora.fome >= APERTA,
		"procurado": agora.procurado > 0,
		"chuva": agora.tempo == "chuva" and not agora.em_casa,
		"noite": agora.noite,
		"doentes": agora.espera_gente,
		"honra_baixa": agora.honra <= -15,
		"honra_alta": agora.honra >= 15,
		"seca": agora.tempo == "seca" and not agora.noite and not agora.em_casa,
		"verde": agora.tempo == "verde" and not agora.noite and not agora.em_casa,
	}
	for nome: String in provas:
		if provas[nome]:
			lista.append(nome)
	lista.append("sempre")
	return lista


# O primeiro pensamento ainda não dito hoje. Quando todos já foram ditos, {}: Bento fica calado.
# Cada frase vira {"gesto", "fala"}, e "ditas" é a lista das que já saíram.
static func pensar(pensamentos: Array, agora: Dictionary, ditas: Array) -> Dictionary:
	for situacao in situacoes(agora):
		for ficha: Dictionary in pensamentos:
			if ficha.quando != situacao:
				continue
			for fala: String in ficha.falas:
				if fala not in ditas:
					return {"gesto": ficha.gesto, "fala": fala}
	return {}
