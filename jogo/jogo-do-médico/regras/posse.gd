extends RefCounted
# De quem é cada animal de montar e cada veículo. Só monta quem é dono ou quem recebeu emprestado.
# O preço, a pechincha e as moedas são da loja: aqui só muda o nome do dono.

const Bichos = preload("res://regras/bichos.gd")

# "exige" é o nível de montaria. "preco" zero é o que não se vende. "aluguel" é por um dia.
# "pasto" é onde ele fica enquanto não é do médico.
const LISTA := {
	"alazao": {"nome": "Alazão", "tipo": "cavalo", "dono": "Bento", "exige": 1, "preco": 0, "aluguel": 0, "pasto": Vector3(-2.8, 0, 14)},
	"canela": {"nome": "Canela", "tipo": "jumento", "dono": "Seu Gerôncio", "exige": 1, "preco": 12, "aluguel": 1, "cor": "8a8078", "pasto": Vector3(38.6, 0, -4)},
	"sereno": {"nome": "Sereno", "tipo": "jumento", "dono": "Seu Crispim", "exige": 1, "preco": 0, "aluguel": 1, "cor": "6b5a4a", "pasto": Vector3(-15, 0, 266)},
	"cuia": {"nome": "Cuia", "tipo": "jumento", "dono": "Vó Jandira", "exige": 1, "preco": 0, "aluguel": 1, "cor": "9a8c7c", "pasto": Vector3(13.5, 0, 386)},
	"mansinha": {"nome": "Mansinha", "tipo": "cavalo", "dono": "Seu Gerôncio", "exige": 1, "preco": 25, "aluguel": 2, "cor": "cbbfae", "pasto": Vector3(43, 0, -13)},
	"corisco": {"nome": "Corisco", "tipo": "cavalo", "dono": "Seu Gerôncio", "exige": 3, "preco": 40, "aluguel": 4, "rapidez": 1.2, "cor": "231c1a", "pasto": Vector3(51.3, 0, -8.4)},
	"carro_de_boi": {"nome": "o carro de boi", "tipo": "carro_de_boi", "dono": "Seu Crispim", "exige": 1, "preco": 45, "aluguel": 3, "pasto": Vector3(-12.5, 0, 276)},
	"jangada": {"nome": "a jangada", "tipo": "jangada", "dono": "Mestre Libânio", "exige": 1, "preco": 35, "aluguel": 2, "pasto": Vector3(8, 0, 613.6)},
}
const VEICULOS: Array[String] = ["carro_de_boi", "jangada"]


static func especie(id: String) -> String:
	return "veiculo" if LISTA[id].tipo in VEICULOS else "animal"


# Quem puxa o carro também come. A jangada só precisa de vento.
static func come(id: String) -> String:
	return {"carro_de_boi": "boi", "jangada": ""}.get(LISTA[id].tipo, LISTA[id].tipo)


static func e_seu(id: String, partida: Object) -> bool:
	return id in partida.posses


static func pode_usar(id: String, partida: Object) -> bool:
	return e_seu(id, partida) or id in partida.emprestados


# Este animal está com a pessoa ou a carga de uma missão.
static func levando(id: String, partida: Object) -> bool:
	return partida.levando.get("animal", "") != "" and partida.levando.get("id", "") == id


# --- Para a loja: [{id, nome, preco, especie}] --------------------------------

static func a_venda(partida: Object) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for id: String in LISTA:
		if LISTA[id].preco > 0 and not e_seu(id, partida):
			lista.append({"id": id, "nome": LISTA[id].nome, "preco": int(LISTA[id].preco), "especie": especie(id)})
	return lista


static func meus(partida: Object) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for id: String in partida.posses:
		if LISTA[id].preco > 0 and not levando(id, partida):  # o que não se pode vender nem entra na lista
			lista.append({"id": id, "nome": LISTA[id].nome, "preco": int(LISTA[id].preco), "especie": especie(id)})
	return lista


static func comprar(id: String, partida: Object) -> bool:
	if not LISTA.has(id) or LISTA[id].preco <= 0 or e_seu(id, partida):
		return false
	partida.posses.append(id)
	partida.emprestados.erase(id)
	return true


# O Alazão veio com Bento e não se vende. Nem o animal que está carregando alguém.
static func vender(id: String, partida: Object) -> bool:
	if not e_seu(id, partida) or LISTA[id].preco <= 0 or levando(id, partida):
		return false
	partida.posses.erase(id)
	return true


# --- Emprestar ---------------------------------------------------------------

# Quem está com um recado de missão leva de graça. Nos outros dias o dono decide pela conversa.
static func missao_espera(partida: Object, leva: Array) -> bool:
	return not partida.levando.is_empty() and partida.levando.animal == "" and partida.levando.tipo in leva


# Uma tentativa por dia para cada animal. Devolve se o dono deixou.
static func pedir(id: String, partida: Object) -> bool:
	if "pediu:" + id in partida.feito_hoje:
		return false
	partida.feito_hoje.append("pediu:" + id)
	if partida.convencer(LISTA[id].dono):
		partida.emprestados.append(id)
		return true
	return false


static func alugar(id: String, partida: Object) -> bool:
	if partida.dinheiro < LISTA[id].aluguel or pode_usar(id, partida):
		return false
	partida.dinheiro -= LISTA[id].aluguel
	partida.emprestados.append(id)
	return true


# De noite o emprestado volta para o dono, e o que é do médico sente fome.
# Quem fica magoado demais foge para o pasto antigo, menos o Alazão.
static func passar_a_noite(partida: Object) -> void:
	partida.emprestados.clear()
	for id: String in partida.posses.duplicate():
		if come(id) == "":
			continue
		Bichos.passar_a_noite(partida, id, come(id))
		if Bichos.fome(partida, id) >= Bichos.FRACO and not "fome_no_curral" in partida.avisos:
			partida.avisos.append("fome_no_curral")
		if Bichos.amizade(partida, id) <= -45 and LISTA[id].preco > 0 and especie(id) == "animal":
			partida.posses.erase(id)
			partida.bichos.erase(id)
			partida.avisos.append("bicho_fugiu")
	for nome: String in partida.amigos.duplicate():
		var tipo := "gato" if nome.begins_with("gato") or nome in ["Mimi", "Fumaca"] else "cachorro"
		Bichos.passar_a_noite(partida, nome, tipo)
		if Bichos.amizade(partida, nome) < 0:
			partida.amigos.erase(nome)
			partida.avisos.append("amigo_se_foi")
