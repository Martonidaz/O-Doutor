extends RefCounted
# Quando cada ser aparece. Aqui só há perguntas de sim ou não: quem desenha é vila/seres.gd.

const Calendario = preload("res://regras/calendario.gd")
const IDS: Array[String] = ["saci", "caipora", "fulozinha", "mula", "lobisomem", "fogo", "mae_dagua", "botija",
	"moca", "papa_figo", "mae_da_lua", "cabriola", "corpo_seco", "mae_do_ouro", "labatut"]
# O que cada um dá a quem o trata bem. Fica em Partida.itens, como o que se compra na loja.
const TESOUROS := {"saci": "assobio", "caipora": "cipo", "fulozinha": "fita", "mula": "freio",
	"lobisomem": "figa", "fogo": "lamparina", "mae_dagua": "concha", "botija": "caco",
	"moca": "xale", "papa_figo": "saco", "mae_da_lua": "pena", "cabriola": "chocalho", "corpo_seco": "terra", "mae_do_ouro": "peso", "labatut": "botao"}
# O que Nicolau só põe à venda depois que você ouve a história de quem quer aquilo.
const ENCOMENDAS := {"peneira": "saci", "fumo": "caipora", "mingau": "fulozinha"}
const ERVAS_DEMAIS := 3  # moitas colhidas no mesmo dia
const QUINTA := 4  # no Godot, domingo é 0
const SEXTA := 5
const SOL_BAIXO := 16.5  # a hora em que as sombras esticam e o corpo-seco acorda

# Da lua nova à lua nova passam, em média, 29,53 dias. Esse ciclo se chama mês sinódico.
const MES_DA_LUA := 29.530589
# Uma lua nova conhecida, 6 de janeiro de 2000 às 18h14 de Greenwich, contada em dias desde 1970.
const LUA_NOVA := 10962.76
const FOLGA_DA_LUA := 1.5  # dias antes e depois em que ela ainda parece cheia


# Quantos dias a lua tem na noite desta data. fposmod é o resto da divisão, e nunca dá negativo.
static func idade_da_lua(data: int) -> float:
	return fposmod(data + 0.95 - LUA_NOVA, MES_DA_LUA)  # 0,95: oito da noite no Ceará são quase 23h em Greenwich


static func lua_cheia(data: int) -> bool:
	return absf(idade_da_lua(data) - MES_DA_LUA / 2) <= FOLGA_DA_LUA


# Que parte da lua está acesa, de 0 (nova) a 1 (cheia). O cosseno sobe e desce uma vez por ciclo:
# vale 1 na lua nova e -1 na cheia. A conta vira isso ao contrário e encolhe para caber entre 0 e 1.
static func luz_da_lua(data: int) -> float:
	return (1.0 - cos(TAU * idade_da_lua(data) / MES_DA_LUA)) / 2.0


static func lua_clara(data: int) -> bool:
	return luz_da_lua(data) >= 0.5


static func dia_da_semana(data: int) -> int:
	return Calendario.partes(data).weekday


static func noite_de_lobisomem(data: int) -> bool:
	return dia_da_semana(data) == SEXTA or lua_cheia(data)


# "agora" diz como está a vila: hora, noite, tempo, dia, data, ervas, cavalo, festa e marcas.
static func aparece(id: String, agora: Dictionary) -> bool:
	if "viu_" + id in agora.marcas:
		return false  # cada um aparece até haver um acerto
	match id:
		"saci":
			return agora.dia >= 2 and agora.hora >= 10.0 and agora.hora <= 16.5 and agora.tempo != "chuva"
		"caipora":
			return not agora.noite and agora.ervas >= ERVAS_DEMAIS
		"fulozinha":
			return not agora.noite and agora.cavalo
		"mula":
			return agora.noite and dia_da_semana(agora.data) == QUINTA and not agora.festa
		"lobisomem":
			return agora.noite and agora.dia >= 2 and noite_de_lobisomem(agora.data)
		"fogo":
			return agora.noite and agora.tempo != "chuva"
		"mae_dagua":
			return agora.noite and agora.tempo in ["verde", "chuva"]
		"botija":
			return agora.noite and "sonhou_botija" in agora.marcas
		"moca":
			return agora.noite and agora.cavalo
		"papa_figo":
			return agora.noite and agora.tempo != "chuva"
		"mae_da_lua":
			return agora.noite and agora.tempo != "chuva" and lua_clara(agora.data)
		"mae_do_ouro":
			return agora.noite and agora.tempo != "chuva" and not lua_clara(agora.data)
		"cabriola", "labatut":
			return agora.noite
		"corpo_seco":
			return agora.noite or agora.hora >= SOL_BAIXO
	return false


# O assobio da Comadre engana: longe é perto, e perto é longe. Devolve o volume em decibéis.
static func volume_do_assobio(metros: float) -> float:
	return lerpf(-26.0, 0.0, clampf((metros - 6.0) / 54.0, 0.0, 1.0))


# Onde está a luz da mãe do ouro no voo, com "parte" de 0 (saiu) a 1 (chegou).
# Para os lados ela anda em linha reta. Para cima, 4 x (1 - x) vale 0 nas pontas e 1 no meio: uma parábola.
static func voo(de: Vector3, para: Vector3, parte: float, altura: float) -> Vector3:
	return de.lerp(para, parte) + Vector3.UP * altura * 4.0 * parte * (1.0 - parte)


# Guarda a escolha feita num encontro. Devolve falso se a conversa pode continuar depois.
static func viver(partida: Object, id: String, resposta: Dictionary) -> bool:
	if resposta.has("precisa"):
		partida.itens.erase(resposta.precisa)
	if resposta.has("volta"):
		if resposta.volta == "amanha":
			partida.feito_hoje.append("ser_" + id)
		return false
	partida.aplicar({"dinheiro": maxi(int(resposta.get("dinheiro", 0)), -partida.dinheiro),
		"honra": int(resposta.get("honra", 0)), "fama": int(resposta.get("fama", 0))})
	partida.vida = clampi(partida.vida + int(resposta.get("vida", 0)), 10, 100)
	partida.praticar("medicina", int(resposta.get("medicina", 0)))
	if resposta.get("ervas", "") == "metade":
		partida.mala.ervas = floori(partida.mala.ervas / 2.0)
	if resposta.has("tesouro"):
		partida.itens.append(resposta.tesouro)
	partida.marcas.append_array(["viu_" + id, resposta.marca])
	return true


# O que o morador tem para hoje: "causo", "conto" ou nada.
static func assunto(id: String, marcas: Array) -> String:
	if "contou_" + id in marcas:
		return ""
	if "viu_" + id in marcas:
		return "conto"
	return "" if "ouviu_" + id in marcas else "causo"
