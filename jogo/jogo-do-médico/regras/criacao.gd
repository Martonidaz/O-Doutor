extends RefCounted
# O personagem que o jogador cria: o corpo, e de onde a pessoa vem antes da estrada.
# Só números e listas, para dar para testar sem abrir o jogo. Quem desenha o corpo é vila/figurino.gd,
# e quem pergunta é menu/criar.gd. Os nomes e as histórias estão em textos/criacao.json.
#
# O corpo mora em Partida.aparencia.corpo. Sem ele, o boneco é o de sempre: assim ficam Bento, Teresa
# e todas as partidas de antes.

const Dupla = preload("res://regras/dupla.gd")

const ALTURA := Vector2(1.50, 1.95)  # metros, a menor e a maior
const PASSO_DA_ALTURA := 0.05
const ALTURA_DE_SEMPRE: Array[float] = [1.79, 1.70]  # a dele e a dela
const PESOS: Array[float] = [-1.0, -0.5, 0.0, 0.5, 1.0]  # de muito magro a muito gordo; 0 é o meio
const ROSTOS: Array[float] = [0.92, 1.0, 1.08]  # fino, comum e largo
const NARIZES: Array[float] = [0.8, 1.0, 1.25]
const OLHOS: Array[String] = ["150f0c", "4a2c17", "6f5a2c", "4f6b45", "4d6a80"]
const CABELOS_COR: Array[String] = ["1b1411", "3a2417", "6b4526", "a8834e", "8c4322", "8d8680"]
const PENTEADOS: Array[String] = ["curto", "raspado", "cheio", "trancas", "rabo", "coque", "comprido"]
const TONS := 10  # os de vila/aparencia.gd, do mais claro (0) ao mais escuro (9)

# O que cada passado ensinou e quem já simpatiza com ele. "pontos" são os de Partida.praticar(),
# e "gente" é a afinidade do primeiro dia. Bento e Teresa têm os deles; quem cria escolhe um dos outros.
const ORIGENS := {
	"bento": {"pontos": {"vigor": 6, "oratoria": 6}, "gente": {"Bastiao": 12, "Tiao": 10, "Chico": 10, "Juca": 8, "Firmino": 6, "Honorio": -6}},
	"teresa": {"pontos": {"plantas": 6, "carisma": 6}, "gente": {"Zefa": 12, "Rita": 10, "Celeste": 8, "Luzia": 8, "Socorro": 6, "Salustiano": -6}},
	"botica": {"pontos": {"alquimia": 8, "plantas": 4}, "gente": {"Nicolau": 10, "Zefa": 6, "Salustiano": -8}},
	"enfermaria": {"pontos": {"medicina": 8, "vigor": 4}, "gente": {"Celeste": 8, "Tonho": 8, "Venancio": 6}},
	"fazenda": {"pontos": {"montaria": 6, "animais": 6}, "gente": {"Tonho": 10, "Damasio": 8, "Bastiao": 6}},
	"feira": {"pontos": {"oratoria": 8, "carisma": 4}, "gente": {"Belmira": 8, "Juca": 8, "Nicolau": 6, "Elias": -4}},
	"irmas": {"pontos": {"carisma": 6, "medicina": 6}, "gente": {"Celeste": 12, "Elias": 8, "Quiteria": 6, "Ze": -4}},
}
const PARA_ESCOLHER: Array[String] = ["botica", "enfermaria", "fazenda", "feira", "irmas"]


# O corpo de quem acabou de abrir a tela, antes de mexer em nada.
static func corpo_novo(quem: int) -> Dictionary:
	return {"pele": 4, "altura": ALTURA_DE_SEMPRE[quem], "peso": 0.0, "rosto": 1.0, "nariz": 1.0, "olhos": OLHOS[0], "cabelo": CABELOS_COR[0]}


# O que veio de um arquivo ou da rede pode estar errado: o que não presta vira o comum. Sem corpo, devolve vazio.
static func limpar(vindo: Variant) -> Dictionary:
	if not vindo is Dictionary or vindo.is_empty():
		return {}
	var limpo := corpo_novo(Dupla.ELE)
	limpo.pele = clampi(int(numero(vindo, "pele", limpo.pele)), 0, TONS - 1)
	limpo.altura = clampf(numero(vindo, "altura", limpo.altura), ALTURA.x, ALTURA.y)
	limpo.peso = clampf(numero(vindo, "peso", 0.0), -1.0, 1.0)
	limpo.rosto = clampf(numero(vindo, "rosto", 1.0), ROSTOS[0], ROSTOS[-1])
	limpo.nariz = clampf(numero(vindo, "nariz", 1.0), NARIZES[0], NARIZES[-1])
	for campo: String in ["olhos", "cabelo"]:
		if vindo.get(campo) is String and Color.html_is_valid(vindo[campo]):
			limpo[campo] = vindo[campo]
	return limpo


static func numero(de: Dictionary, campo: String, comum: float) -> float:
	var valor: Variant = de.get(campo)
	return float(valor) if (valor is int or valor is float) and is_finite(valor) else comum


# O irmão de quem foi criado: outro corpo, com a pele um tom ao lado e o mesmo cabelo.
static func corpo_do_irmao(corpo: Dictionary, quem: int) -> Dictionary:
	var outro := corpo_novo(quem)
	outro.pele = corpo.pele - 1 if corpo.pele >= 5 else corpo.pele + 1 if corpo.pele < 3 else corpo.pele
	outro.cabelo = corpo.cabelo
	outro.olhos = corpo.olhos
	return outro


# Põe na partida recém-começada o que a tela decidiu: {"origem": ..., "corpo": {...}, "cabelo": ...}.
# Vazia, a partida fica como sempre foi: é o que fazem os testes.
static func comecar(partida: Object, ficha: Dictionary) -> void:
	if ficha.is_empty():
		return
	var origem: Dictionary = ORIGENS[ficha.origem]
	partida.relacoes.origem = ficha.origem
	for habilidade: String in origem.pontos:
		partida.praticar(habilidade, origem.pontos[habilidade])
	for quem: String in origem.gente:
		partida.intimidade[quem] = origem.gente[quem]
	if ficha.has("corpo"):
		var quem: int = partida.dupla.agora
		partida.aparencia.corpo = limpar(ficha.corpo)
		partida.aparencia.cabelo = ficha.get("cabelo", partida.aparencia.cabelo)
		partida.dupla.outro.aparencia.corpo = corpo_do_irmao(partida.aparencia.corpo, 1 - quem)


# --- Perguntas ---------------------------------------------------------------

static func corpo_de(partida: Object) -> Dictionary:
	return partida.aparencia.get("corpo", {})


# De 0 a 1: quanto a vila de 1878 vê cor em quem joga. Bento e Teresa ficam no tom que ninguém comenta.
# Não é sim ou não. Naquela época, como depois, a pele mais escura era tratada pior: a conta sobe com o tom.
static func cor(partida: Object) -> float:
	var corpo := corpo_de(partida)
	return clampf((corpo.pele - 3) / 3.0, 0.0, 1.0) if corpo else 0.0


static func peso(partida: Object) -> float:
	return corpo_de(partida).get("peso", 0.0)
