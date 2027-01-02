extends RefCounted
# Missas, cultos e rituais: em que dia e em que hora cada casa se reúne, e o que muda em quem participa.
# O que se lê está em textos/ritos.json. Quem desenha é vila/ritos.gd.

const Folclore = preload("res://regras/folclore.gd")
const Festejos = preload("res://regras/festejos.gd")

# "dia" é o da semana, com domingo igual a 0. "de" e "ate" são horas.
# "casa" é a casa de fé de regras/lugares.gd, ou vazio para as duas igrejas.
# "pe" é onde fica quem conduz, e "roda" diz se o povo dança em círculo em vez de ficar em filas.
const LISTA := {
	"missa": {"casa": "", "lider": "Elias", "dia": 0, "de": 0.0, "ate": 14.0, "onde": Vector3(0, 0, -23.6), "giro": 0.0, "efeito": {"honra": 2, "fama": 2}},
	"missa_da_se": {"casa": "", "lider": "", "dia": 0, "de": 0.0, "ate": 14.0, "onde": Vector3(-17.4, 0, 540), "giro": 90.0, "efeito": {"honra": 1, "fama": 3}},
	"culto": {"casa": "crentes", "dia": 0, "de": 0.0, "ate": 24.0, "efeito": {"honra": 3, "fama": -1, "pratica": "oratoria"}},
	"toque": {"casa": "terreiro", "dia": 6, "de": 17.5, "ate": 24.0, "roda": true, "batida": true, "efeito": {"honra": 2, "vida": 25}, "batida_policial": 0.2},
	"velas": {"casa": "velas", "dia": 5, "de": 14.0, "ate": 24.0, "efeito": {"honra": 4}},
	"tore": {"casa": "aldeia", "dia": 6, "de": 17.5, "ate": 24.0, "roda": true, "batida": true, "efeito": {"honra": 3, "pratica": "vigor"}},
	"sessao": {"casa": "mesa", "dia": 2, "de": 17.5, "ate": 24.0, "efeito": {"honra": 1, "fama": 1, "pratica": "saude"}},
	"oracao": {"casa": "alufa", "dia": 5, "de": 0.0, "ate": 14.0, "efeito": {"honra": 3, "pratica": "carisma"}},
}
# As festas do ano, com as mesmas chaves. O dia vem de regras/festejos.gd, e todas são diante da capela.
# "de_pe": ninguém se ajoelha. "enfeite" é o que vila/ritos.gd constrói no meio do povo.
const PRACA := Vector3(0, 0, -23.6)
const FESTAS := {
	"entrudo": {"casa": "", "de": 14.0, "ate": 24.0, "onde": PRACA, "roda": true, "enfeite": "limas", "efeito": {"honra": 1, "fama": 3, "vida": -3}, "batida_policial": 0.2},
	"paixao": {"casa": "", "lider": "Elias", "de": 14.0, "ate": 24.0, "onde": PRACA, "enfeite": "cruz", "calado": true, "efeito": {"honra": 3}},
	"judas": {"casa": "", "de": 0.0, "ate": 14.0, "onde": PRACA, "roda": true, "enfeite": "judas", "efeito": {"honra": 1, "fama": 2}, "batida_policial": 0.2},
	"finados": {"casa": "", "lider": "Elias", "de": 14.0, "ate": 24.0, "onde": PRACA, "enfeite": "velas", "efeito": {"honra": 3}},
	"galo": {"casa": "", "lider": "Elias", "de": 17.5, "ate": 24.0, "onde": PRACA, "enfeite": "presepio", "efeito": {"honra": 3, "fama": 2, "vida": 10}},
	"boi": {"casa": "", "de": 17.5, "ate": 24.0, "onde": PRACA, "roda": true, "batida": true, "enfeite": "boi", "efeito": {"honra": 1, "fama": 4, "vida": 15, "pratica": "carisma"}},
	"constituicao": {"casa": "", "de": 14.0, "ate": 24.0, "onde": PRACA, "de_pe": true, "enfeite": "bandeiras", "efeito": {"honra": 1, "fama": 2}},
	"independencia": {"casa": "", "de": 14.0, "ate": 24.0, "onde": PRACA, "de_pe": true, "enfeite": "bandeiras", "efeito": {"honra": 1, "fama": 2}},
	"aniversario": {"casa": "", "de": 14.0, "ate": 24.0, "onde": PRACA, "de_pe": true, "enfeite": "bandeiras", "efeito": {"honra": 1, "fama": 2}},
}
const BEBADO := 0.3  # com mais que isto, todos percebem
const VEXAME := {"honra": -5, "fama": -4}
const SUSPEITA := 12  # quando a polícia bate no terreiro


static func ids() -> Array:
	return LISTA.keys() + FESTAS.keys()


static func ficha(id: String) -> Dictionary:
	return LISTA[id] if LISTA.has(id) else FESTAS[id]


static func e_hoje(id: String, data: int) -> bool:
	return id in Festejos.no_dia(data) if FESTAS.has(id) else Folclore.dia_da_semana(data) == LISTA[id].dia


static func e_agora(id: String, data: int, hora: float) -> bool:
	var rito := ficha(id)
	return e_hoje(id, data) and hora >= rito.de and hora < rito.ate


# O que aconteceu: "bem", "vexame" (chegou bêbado) ou "batida" (a polícia entrou).
static func como_foi(id: String, embriaguez: float, sorteio: float) -> String:
	if embriaguez > BEBADO:
		return "vexame"
	return "batida" if sorteio < ficha(id).get("batida_policial", 0.0) else "bem"


static func viver(partida: Object, id: String, como: String) -> void:
	partida.feito_hoje.append("rito_" + id)
	var efeito: Dictionary = VEXAME if como == "vexame" else ficha(id).efeito
	partida.aplicar({"dinheiro": 0, "honra": int(efeito.get("honra", 0)), "fama": int(efeito.get("fama", 0))})
	partida.vida = clampi(partida.vida + int(efeito.get("vida", 0)), 0, 100)
	if efeito.has("pratica"):
		partida.praticar(efeito.pratica, 2)
	if como == "batida":
		partida.levantar_suspeita(SUSPEITA)
	if como != "vexame" and not "rito_" + id in partida.marcas:
		partida.marcas.append("rito_" + id)
