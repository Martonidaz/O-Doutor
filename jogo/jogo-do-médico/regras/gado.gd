extends RefCounted
# O gado do coronel e quem cuida dele: a que horas a boiada vai para onde, e o que dá errado em cada dia.
# Aqui só há contas. Os bois e os vaqueiros estão em vila/gado.gd.

# O caminho: do curral, por trás dos animais de sela, para a trilha do leste, a rua do meio inteira, a trilha do oeste e o açude.
# A barriga no meio da rua é para dar a volta no cavalo do doutor.
const CAMINHO: Array[Vector3] = [Vector3(34.9, 0, -9), Vector3(34.9, 0, 1), Vector3(37, 0, 5), Vector3(37, 0, 14.5), Vector3(3, 0, 14.5), Vector3(0.5, 0, 16.4),
	Vector3(-6, 0, 16.4), Vector3(-8.5, 0, 14.5), Vector3(-37, 0, 14.5), Vector3(-37, 0, -5)]
const PASSO := 0.9  # metros por segundo: boi não tem pressa
const FILA := 2.3  # metros entre um boi e o de trás
const BOIS := 5
const MANHA := 6.0
const MEIO_DO_DIA := 10.0
const TARDE := 15.0
const NOITE := 18.2

const LEITE := 1
const PRECO_DO_BEZERRO := 5
const PAGA_DO_TRATO := 6  # o que o coronel paga por vaca curada
const PRECO_DO_TONICO := 10
# De seis em seis dias a rotina se repete, sem cair sempre no mesmo dia da semana.
const ACASOS := {2: "bezerro", 5: "vaca"}
# Onde o bezerro perdido pode estar. Todos a menos de uma rua do caminho.
const SUMIDOUROS: Array[Vector3] = [Vector3(-30, 0, -14), Vector3(33, 0, -29), Vector3(-31, 0, 8), Vector3(12, 0, 46)]


# O comprimento de cada trecho somado: dá uns 118 metros, dois minutos de boi.
static func comprimento() -> float:
	var metros := 0.0
	for i in CAMINHO.size() - 1:
		metros += CAMINHO[i].distance_to(CAMINHO[i + 1])
	return metros


# O ponto a tantos metros do curral, andando pelo caminho. Antes do começo e depois do fim, segue reto.
static func ponto(metros: float) -> Vector3:
	for i in CAMINHO.size() - 1:
		var trecho: float = CAMINHO[i].distance_to(CAMINHO[i + 1])
		if metros <= trecho or i == CAMINHO.size() - 2:
			return CAMINHO[i] + (CAMINHO[i + 1] - CAMINHO[i]) / trecho * metros
		metros -= trecho
	return CAMINHO[0]


# De onde a boiada sai e aonde quer chegar nesta hora, de 0 (curral) a 1 (açude).
static func rumo(hora: float) -> Dictionary:
	if hora >= MANHA and hora < MEIO_DO_DIA:
		return {"de": 0.0, "ate": 1.0, "faz": "indo"}
	if hora >= MEIO_DO_DIA and hora < TARDE:
		return {"de": 1.0, "ate": 1.0, "faz": "bebendo"}
	if hora >= TARDE and hora < NOITE:
		return {"de": 1.0, "ate": 0.0, "faz": "voltando"}
	return {"de": 0.0, "ate": 0.0, "faz": "dormindo"}


# "bezerro", "vaca" ou "" se hoje está tudo em paz. O que já foi resolvido não volta no mesmo dia.
static func acaso(partida: Object) -> String:
	var qual: String = ACASOS.get(partida.dia % 6, "")
	return "" if qual == "" or "gado_" + qual in partida.feito_hoje else qual


static func sumidouro(dia: int) -> Vector3:
	return SUMIDOUROS[floori(dia / 6.0) % SUMIDOUROS.size()]


static func trazer_bezerro(partida: Object) -> void:
	partida.feito_hoje.append("gado_bezerro")
	partida.aplicar({"dinheiro": PRECO_DO_BEZERRO, "honra": 3, "fama": 2})
	partida.praticar("animais", partida.PONTOS_POR_USO * 2)


static func pode_tratar(partida: Object) -> bool:
	return partida.mala.ervas > 0


# A chance de a vaca sarar: metade para quem não entende de bicho, e 12% a mais por nível.
static func chance_do_trato(animais: int) -> int:
	return mini(50 + 12 * (animais - 1), 95)


# "erva" gasta uma erva, "tonico" vende garrafa a boi e "nao_sei" é a verdade. O resto se sabe de manhã.
static func tratar_vaca(como: String, partida: Object) -> void:
	partida.feito_hoje.append("gado_vaca")
	match como:
		"erva":
			partida.mala.ervas -= 1
			partida.campo.gado.vaca = "erva"
			partida.praticar("animais", partida.PONTOS_POR_USO)
		"tonico":
			partida.mala.garrafas -= 1
			partida.campo.gado.vaca = "tonico"
			partida.aplicar({"dinheiro": PRECO_DO_TONICO, "honra": -6, "fama": 0})
		"nao_sei":
			partida.aplicar({"dinheiro": 0, "honra": 2, "fama": 0})


# O vaqueiro volta para contar. Boi não acredita em remédio: por isso o tônico não cura nenhum.
static func amanhecer(partida: Object, sorte: float) -> Array[String]:
	var como: String = partida.campo.gado.vaca
	partida.campo.gado.vaca = ""
	if como == "":
		return []
	if como == "tonico":
		partida.aplicar({"dinheiro": 0, "honra": -2, "fama": -6})
		return ["vaca_tonico"]
	if sorte * 100 < chance_do_trato(partida.nivel("animais")):
		partida.aplicar({"dinheiro": PAGA_DO_TRATO, "honra": 5, "fama": 4})
		return ["vaca_sarou"]
	return ["vaca_piorou"]


# Pelo que o gado comeu na sua roça: receber as moedas ou perdoar.
static func acertar(perdoa: bool, partida: Object) -> void:
	var deve: int = partida.campo.roca.deve
	partida.campo.roca.deve = 0
	partida.aplicar({"dinheiro": 0 if perdoa else deve, "honra": 3 if perdoa else 0, "fama": 1 if perdoa else 0})
