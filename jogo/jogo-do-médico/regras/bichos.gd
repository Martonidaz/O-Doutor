extends RefCounted
# O temperamento de cada bicho, a fome e a amizade. Só contas: quem desenha é vila/bicho.gd e vila/cavalo.gd.
# As chances de aceitar carinho e de atacar vêm de regras/habilidades.gd, com o nível de "animais" do médico.

# "arisco" é quanto ele foge da mão, e "bravo" é quanto ele avança: os dois vão de 0 a 100.
# "dano" é quanto dói. "fome" é quanto ela cresce por noite. "custo" são as moedas de uma refeição.
# As outras colunas são quanto cada agrado aproxima: cada espécie gosta de uma coisa.
const JEITO := {
	"cavalo": {"arisco": 20, "bravo": 8, "dano": 15, "fome": 20, "custo": 1, "carinho": 5, "comida": 8, "escova": 10},
	"jumento": {"arisco": 5, "bravo": 5, "dano": 12, "fome": 10, "custo": 0, "carinho": 10, "comida": 6, "escova": 4},
	"boi": {"arisco": 15, "bravo": 10, "dano": 20, "fome": 20, "custo": 1, "carinho": 4, "comida": 10, "escova": 6},
	"cachorro": {"arisco": 25, "bravo": 30, "dano": 8, "fome": 25, "custo": 1, "carinho": 20, "comida": 15},
	"gato": {"arisco": 45, "bravo": 10, "dano": 3, "fome": 10, "custo": 1, "carinho": 10, "comida": 20},
	"bode": {"arisco": 20, "bravo": 35, "dano": 10, "fome": 0, "custo": 0, "carinho": 10, "comida": 10},
	"ovelha": {"arisco": 40, "bravo": 0, "dano": 0, "fome": 0, "custo": 0, "carinho": 12, "comida": 10},
	"porco": {"arisco": 50, "bravo": 15, "dano": 8, "fome": 0, "custo": 0, "carinho": 8, "comida": 15},
	"onca": {"arisco": 100, "bravo": 85, "dano": 22},
	"cobra": {"arisco": 100, "bravo": 90, "dano": 18},
	"caititu": {"arisco": 100, "bravo": 55, "dano": 10},
	"pintada": {"arisco": 100, "bravo": 95, "dano": 26},
	"jacare": {"arisco": 100, "bravo": 80, "dano": 20},
	"teiu": {"arisco": 100, "bravo": 40, "dano": 7},
}
# Quem tem nome tem gênio próprio. Baleia e Alazão conhecem Bento desde o primeiro dia.
const GENIO := {
	"Baleia": {"arisco": 0, "bravo": 0},
	"Piaba": {"arisco": 15, "bravo": 0},
	"Mimi": {"arisco": 20, "bravo": 0},
	"alazao": {"arisco": 0, "bravo": 0},
	"mansinha": {"arisco": 0, "bravo": 0},
	"corisco": {"arisco": 60, "bravo": 55},
}
# A quantos metros cada um avança. Quem não está aqui só ataca quando é tocado.
const GUARDA := {"onca": 7.0, "cobra": 1.6, "cachorro": 3.0, "bode": 1.8, "caititu": 5.0, "pintada": 8.0, "jacare": 4.0, "teiu": 2.2}
const AMIGO := 20  # com esta amizade o cachorro segue o médico e ninguém mais o morde
const FOME_INICIAL := 20
const COM_FOME := 50  # daqui para cima ele pede comida
const FRACO := 80  # daqui para cima ele anda mais devagar
const MAGOA := 15  # a amizade que se perde em cada noite de barriga vazia
const PRESSA_COM_FOME := 0.7
# Os que têm dono ou vivem na rua com a gente. Bater num deles é crime; os outros são do mato.
const MANSOS: Array[String] = ["cachorro", "gato", "galinha", "jumento", "cabra", "bode", "ovelha", "porco", "cavalo", "boi"]
const APANHOU := 40  # a amizade que se perde com um golpe

# Os bichos do mato e do terreiro: [tipo, cor, onde, até onde ele se afasta].
const NO_MAPA := [
	["onca", "b98a55", Vector3(-46, 0, 327), 9.0],
	["onca", "a87c4a", Vector3(44, 0, 336), 9.0],
	["cobra", "7a6238", Vector3(-22, 0, 98), 2.0],
	["cobra", "6b5a34", Vector3(26, 0, 162), 2.0],
	["cobra", "7d6a40", Vector3(-30, 0, 338), 2.0],
	["raposa", "a08468", Vector3(20, 0, 104), 7.0],
	["raposa", "8f7660", Vector3(-28, 0, 424), 7.0],
	["tatu", "7a6a58", Vector3(32, 0, 150), 5.0],
	["tatu", "6d5f50", Vector3(-27, 0, 236), 5.0],
	["veado", "a4774c", Vector3(-40, 0, 338), 8.0],
	["veado", "966b43", Vector3(36, 0, 330), 8.0],
	["bode", "e8e0d0", Vector3(21, 0, 222), 3.0],
	["bode", "5a4638", Vector3(-17, 0, 118), 4.0],
	["ovelha", "efe8d8", Vector3(20, 0, 208), 3.0],
	["ovelha", "e2d8c4", Vector3(21, 0, 206), 3.0],
	["pintada", "c8944a", Vector3(-44, 0, 206), 8.0],
	["caititu", "4a423a", Vector3(30, 0, 88), 6.0],
	["caititu", "5a5046", Vector3(31, 0, 90), 6.0],
	["caititu", "4a423a", Vector3(-34, 0, 470), 6.0],
	["teiu", "4a4a3c", Vector3(-24, 0, 58), 4.0],
	["teiu", "56503e", Vector3(24, 0, 196), 4.0],
	["cobra", "7a6238", Vector3(24, 0, 60), 2.0],
	["porco", "3c3430", Vector3(-17, 0, 402), 3.0],
	["porco", "c8a08c", Vector3(-15, 0, 404), 3.0],
]


# O gênio dele: o da espécie, e por cima o que é só dele.
static func jeito(nome: String, tipo: String) -> Dictionary:
	return JEITO.get(tipo, {"arisco": 100, "bravo": 0, "dano": 0}).merged(GENIO.get(nome, {}), true)


# A ficha guardada na partida. Só passa a existir quando o médico mexe com o bicho.
static func ficha(partida: Object, nome: String) -> Dictionary:
	if not partida.bichos.has(nome):
		partida.bichos[nome] = {"amizade": 0, "fome": FOME_INICIAL}
	return partida.bichos[nome]


static func amizade(partida: Object, nome: String) -> int:
	return partida.bichos.get(nome, {"amizade": 0}).amizade


static func fome(partida: Object, nome: String) -> int:
	return partida.bichos.get(nome, {"fome": FOME_INICIAL}).fome


# Quanto a amizade cresce, até 100. Só o primeiro agrado de cada tipo no dia conta.
static func agradar(partida: Object, nome: String, tipo: String, como: String) -> void:
	var dele := ficha(partida, nome)
	if como == "comida":
		dele.fome = maxi(0, dele.fome - 60)
	var ja := "%s:%s" % [como, nome]
	if not ja in partida.feito_hoje:
		partida.feito_hoje.append(ja)
		dele.amizade = mini(100, dele.amizade + int(jeito(nome, tipo).get(como, 0)))
	partida.aprender_com_bicho(nome)
	if dele.amizade >= AMIGO and tipo in ["cachorro", "gato"] and not nome in partida.amigos:
		partida.amigos.append(nome)


# Devolve "aceitou", "recusou" ou "atacou". São dois sorteios: primeiro se ele deixa, depois se ele avança.
static func fazer_carinho(partida: Object, nome: String, tipo: String) -> String:
	var dele := jeito(nome, tipo)
	var gosta := amizade(partida, nome)
	if partida.corpo.randf() * 100 < partida.chance_de_carinho(gosta, dele.arisco):
		agradar(partida, nome, tipo, "carinho")
		return "aceitou"
	return "atacou" if avanca(partida, nome, tipo) else "recusou"


static func manso(tipo: String) -> bool:
	return tipo in MANSOS


# O médico bateu nele. O bicho não entende por quê, e a vila também não.
static func maltratar(partida: Object, nome: String, visto: bool) -> void:
	var dele := ficha(partida, nome)
	dele.amizade = maxi(-100, mini(dele.amizade, 0) - APANHOU)
	partida.amigos.erase(nome)
	partida.cometer("maus_tratos", "", visto)


static func avanca(partida: Object, nome: String, tipo: String) -> bool:
	return partida.corpo.randf() * 100 < partida.chance_de_ataque(amizade(partida, nome), jeito(nome, tipo).bravo)


static func pode_dar_comida(partida: Object, nome: String, tipo: String) -> bool:
	return fome(partida, nome) > 0 and partida.dinheiro >= int(jeito(nome, tipo).get("custo", 0))


static func dar_comida(partida: Object, nome: String, tipo: String) -> bool:
	if not pode_dar_comida(partida, nome, tipo):
		return false
	partida.dinheiro -= int(jeito(nome, tipo).custo)
	agradar(partida, nome, tipo, "comida")
	return true


# Uma noite sem comida aumenta a fome. Barriga vazia de todo custa amizade.
# Depois da seca há capim na beira da estrada: o animal pasta sozinho e a fome cresce pela metade.
static func passar_a_noite(partida: Object, nome: String, tipo: String) -> void:
	var dele := ficha(partida, nome)
	var cresce: int = int(jeito(nome, tipo).get("fome", 0))
	if partida.ano >= 1880 and tipo in ["cavalo", "jumento", "boi"]:
		cresce = ceili(cresce / 2.0)
	dele.fome = mini(100, dele.fome + cresce)
	if dele.fome >= 100:
		dele.amizade = maxi(-100, dele.amizade - MAGOA)


static func pressa(partida: Object, nome: String) -> float:
	return PRESSA_COM_FOME if fome(partida, nome) >= FRACO else 1.0


# A fome e a amizade em palavras, que é como se percebe um bicho.
static func estado_da_fome(quanta: int) -> String:
	if quanta >= FRACO:
		return "faminto"
	return "com_fome" if quanta >= COM_FOME else "satisfeito"


static func estado_da_amizade(quanta: int) -> String:
	if quanta < 0:
		return "magoado"
	if quanta >= 60:
		return "seu"
	return "amigo" if quanta >= AMIGO else "estranho"
