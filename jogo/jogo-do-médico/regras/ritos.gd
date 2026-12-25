extends RefCounted
# Missas, cultos e rituais: em que dia e em que hora cada casa se reúne, e o que muda em quem participa.
# O que se lê está em textos/ritos.json. Quem desenha é vila/ritos.gd.

const Folclore = preload("res://regras/folclore.gd")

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
const BEBADO := 0.3  # com mais que isto, todos percebem
const VEXAME := {"honra": -5, "fama": -4}
const SUSPEITA := 12  # quando a polícia bate no terreiro


static func e_agora(id: String, data: int, hora: float) -> bool:
	var rito: Dictionary = LISTA[id]
	return Folclore.dia_da_semana(data) == rito.dia and hora >= rito.de and hora < rito.ate


# O que aconteceu: "bem", "vexame" (chegou bêbado) ou "batida" (a polícia entrou).
static func como_foi(id: String, embriaguez: float, sorteio: float) -> String:
	if embriaguez > BEBADO:
		return "vexame"
	return "batida" if sorteio < LISTA[id].get("batida_policial", 0.0) else "bem"


static func viver(partida: Object, id: String, como: String) -> void:
	partida.feito_hoje.append("rito_" + id)
	var efeito: Dictionary = VEXAME if como == "vexame" else LISTA[id].efeito
	partida.aplicar({"dinheiro": 0, "honra": int(efeito.get("honra", 0)), "fama": int(efeito.get("fama", 0))})
	partida.vida = clampi(partida.vida + int(efeito.get("vida", 0)), 0, 100)
	if efeito.has("pratica"):
		partida.praticar(efeito.pratica, 2)
	if como == "batida":
		partida.levantar_suspeita(SUSPEITA)
	if como != "vexame" and not "rito_" + id in partida.marcas:
		partida.marcas.append("rito_" + id)
