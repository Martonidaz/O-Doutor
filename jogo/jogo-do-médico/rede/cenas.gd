extends Node
# A história em grupo. Quem chega ao ponto da cena chama os outros, e cada um aceita ou segue a própria vida.
# Quem aceita vê a mesma cena no próprio aparelho: as falas andam juntas, e a resposta é votada.
# O aparelho do dono da vila faz a mesa: junta as respostas ao convite, conta os votos e guarda o que aconteceu,
# mesmo quando o doutor dele não quis entrar. As contas do voto estão em regras/companhia.gd.
# Este nó vive dentro de Rede, com o nome Cenas.

const Companhia = preload("res://regras/companhia.gd")
const Historia = preload("res://regras/historia.gd")
const DO_CONVITE := 15.0  # segundos para responder ao convite
const DA_FALA := 7.0  # depois que o primeiro terminou de ler, quanto os outros ainda têm
const PARA_COMBINAR := 15.0  # com respostas diferentes, quanto ainda dá para mudar de ideia
const DO_VOTO := 45.0  # desde o primeiro voto, o máximo de espera por quem não votou
const TIPOS: Array[String] = ["rua", "tarde", "noite"]

var rede: Node
var textos: Dictionary
var historia: Dictionary

# A mesa, só no aparelho do dono.
var mesa := {}
var ultimos: Array = []  # quem estava na cena que acabou de passar: a que emenda nela não pergunta de novo
var ultima_cena := ""

# Em cada aparelho.
var plano := {}  # a cena em grupo de que este doutor participa
var proximo := {}  # a que está para começar
var convite := {}  # o convite que está na tela, ou à espera de ela ficar livre
var esperando := false  # eu chamei, e a mesa ainda não respondeu
var cursor := 0  # quantas falas o grupo já passou
var votos := {}
var novidade := 0  # aumenta a cada voto, para a tela se redesenhar
var decisao := {}


func _ready() -> void:
	rede = get_parent()
	textos = rede.textos.cenas
	historia = JSON.parse_string(FileAccess.get_file_as_string("res://textos/historia.json"))


func cena_de(id: String) -> Dictionary:
	for cena: Dictionary in historia.cenas + historia.tardes:
		if cena.id == id:
			return cena
	return {}


func eu() -> int:
	return multiplayer.get_unique_id()


func sou_o_guia() -> bool:
	return not plano.is_empty() and plano.gente.front() == eu()


# --- A cada quadro -----------------------------------------------------------

func _process(delta: float) -> void:
	if not rede.junto():
		return
	if rede.estado == rede.DONO and not mesa.is_empty():
		cuidar_da_mesa(delta)
	var aqui: Node3D = rede.vila()
	if aqui == null:
		return
	if not convite.is_empty():
		convite.falta -= delta
		if convite.falta <= 0.0:
			responder_ao_convite(false)
		elif not convite.na_tela and rede.junta.livre(aqui) and aqui.moradas.dentro == "" and aqui.perigo.briga.adversario() == null:
			mostrar_convite(aqui)
	if not proximo.is_empty() and not aqui.cena.tocando and aqui.is_inside_tree():
		plano = proximo
		proximo = {}
		cursor = 0
		votos = {}
		decisao = {}
		aqui.cena.tocar_junto(plano)


# --- Chamar e responder ------------------------------------------------------

# Devolve verdadeiro se a cena vai começar. Quem a começa é o _process daqui, em todos os aparelhos.
func chamar(tipo: String, id: String, lembrancas: Array, heranca: String) -> bool:
	esperando = true
	var pedido := {"tipo": tipo, "id": id, "lembrancas": lembrancas, "heranca": heranca}
	pedir.rpc_id(1, pedido)
	var limite := Time.get_ticks_msec() + int((DO_CONVITE + 5.0) * 1000)
	while esperando and rede.junto() and proximo.is_empty() and plano.is_empty() and Time.get_ticks_msec() < limite:
		await get_tree().process_frame
	esperando = false
	return not proximo.is_empty() or not plano.is_empty()


@rpc("any_peer", "call_local", "reliable")
func recusar() -> void:
	esperando = false


@rpc("any_peer", "call_local", "reliable")
func convidar(vindo: Dictionary) -> void:
	if not vindo.get("id") is String or cena_de(vindo.id).is_empty() or not vindo.get("quem") is String:
		return
	convite = {"id": vindo.id, "quem": vindo.quem, "falta": DO_CONVITE, "na_tela": false}
	rede.anunciar(textos.chamou.format({"nome": vindo.quem, "cena": cena_de(vindo.id).titulo}))


func mostrar_convite(aqui: Node3D) -> void:
	convite.na_tela = true
	aqui.abrir_painel()
	aqui.painel.mostrar(cena_de(convite.id).titulo, textos.convite.format({"nome": convite.quem}), [
		{"texto": textos.participar, "acao": responder_ao_convite.bind(true)},
		{"texto": textos.seguir_a_vida, "acao": responder_ao_convite.bind(false), "sai": true}] as Array[Dictionary])


func responder_ao_convite(sim: bool) -> void:
	var aqui: Node3D = rede.vila()
	if aqui and convite.get("na_tela", false):
		aqui.fechar_painel()
		if sim:
			aqui.noticias.text = textos.esperando_os_outros
	convite = {}
	responder.rpc_id(1, sim)


@rpc("any_peer", "call_local", "reliable")
func comecar(vindo: Dictionary) -> void:
	convite = {}
	if multiplayer.get_remote_sender_id() == 1 and plano_serve(vindo):
		proximo = vindo


func plano_serve(vindo: Dictionary) -> bool:
	return vindo.get("tipo") in TIPOS and vindo.get("id") is String and not cena_de(vindo.id).is_empty() \
		and vindo.get("gente") is Array and eu() in vindo.gente and vindo.get("heranca") is String and lembrancas_servem(vindo.get("lembrancas"))


func lembrancas_servem(lista: Variant) -> bool:
	return lista is Array and lista.size() < 5000 and lista.all(func(marca: Variant) -> bool: return marca is String)


# --- Durante a cena ----------------------------------------------------------

func em_grupo() -> bool:
	return not plano.is_empty() and rede.junto()


@rpc("any_peer", "call_local", "reliable")
func adiante(quanto: int) -> void:
	if multiplayer.get_remote_sender_id() != 1 or not em_grupo():
		return
	cursor = quanto
	var aqui: Node3D = rede.vila()
	if aqui and aqui.cena.lendo:
		aqui.cena.avancou.emit()


@rpc("any_peer", "call_local", "reliable")
func contar_votos(todos: Dictionary) -> void:
	if multiplayer.get_remote_sender_id() == 1:
		votos = todos
		novidade += 1


@rpc("any_peer", "call_local", "reliable")
func decidir(qual: Dictionary) -> void:
	if multiplayer.get_remote_sender_id() == 1 and qual.get("escolha") is int and qual.get("apoiaram") is Array and qual.get("fala") is int and qual.get("deu") is bool:
		decisao = qual


func terminar() -> void:
	acabei.rpc_id(1)
	plano = {}
	votos = {}
	decisao = {}


# O nome de um doutor, para mostrar ao lado do voto dele.
func nome_de(quem: int) -> String:
	return textos.voce if quem == eu() else rede.tratos.nome_de(quem)


# A primeira pessoa da cena que tem um doutor preferido: {"quem": o nome dela, "doutor": o número dele}.
func quem_prefere(cena: Dictionary, lembrancas: Array) -> Dictionary:
	for ficha: Dictionary in Historia.filtrar(cena.elenco, lembrancas):
		var id: String = ficha.get("como", sem_acento(ficha.nome))
		var doutor: int = rede.tratos.preferido(id)
		if doutor != 0:
			return {"quem": ficha.nome, "doutor": doutor}
	return {"quem": "", "doutor": 0}


# "Damião" vira "Damiao", que é como as fichas chamam cada um.
static func sem_acento(nome: String) -> String:
	var certo := nome.get_slice(",", 0)
	for troca: String in ["áa", "ãa", "âa", "ée", "êe", "íi", "óo", "ôo", "õo", "úu", "çc"]:
		certo = certo.replace(troca[0], troca[1])
	return certo


# --- A mesa ------------------------------------------------------------------

func todos() -> Array:
	return [1] + rede.outros.keys()


@rpc("any_peer", "call_local", "reliable")
func pedir(pedido: Dictionary) -> void:
	var quem := multiplayer.get_remote_sender_id()
	if rede.estado != rede.DONO or not quem in todos():
		return
	var id: Variant = pedido.get("id")
	if not mesa.is_empty() or not pedido.get("tipo") in TIPOS or not id is String or cena_de(id).is_empty() or "cena_" + id in Partida.marcas \
			or not pedido.get("heranca") is String or not lembrancas_servem(pedido.get("lembrancas")):
		recusar.rpc_id(quem)
		return
	mesa = {"tipo": pedido.tipo, "id": id, "lembrancas": pedido.lembrancas, "heranca": pedido.heranca, "chamou": quem,
		"gente": [quem], "faltam": {}, "fase": "convite", "tempo": 0.0, "cursor": 0, "prontos": {}, "desde_o_primeiro": -1.0,
		"votos": {}, "desde_o_voto": -1.0, "todos_votaram": -1.0, "decisao": {}, "guardada": false}
	var emenda: bool = ultima_cena != "" and ultima_cena in cena_de(id).get("emenda", [])
	for outro: int in todos():
		if outro == quem:
			continue
		if not emenda:
			mesa.faltam[outro] = true
			convidar.rpc_id(outro, {"id": id, "quem": rede.nome if quem == 1 else rede.outros[quem].nome})
		elif outro in ultimos:
			mesa.gente.append(outro)
	if mesa.faltam.is_empty():
		sentar()


@rpc("any_peer", "call_local", "reliable")
func responder(sim: bool) -> void:
	var quem := multiplayer.get_remote_sender_id()
	if mesa.get("fase") != "convite" or not mesa.faltam.has(quem):
		return
	mesa.faltam.erase(quem)
	if sim:
		mesa.gente.append(quem)
	if mesa.faltam.is_empty():
		sentar()


# Todos responderam: a cena começa para quem aceitou.
func sentar() -> void:
	mesa.fase = "cena"
	mesa.tempo = 0.0
	var pronto := {"tipo": mesa.tipo, "id": mesa.id, "lembrancas": mesa.lembrancas, "heranca": mesa.heranca, "gente": mesa.gente.duplicate()}
	for quem: int in mesa.gente:
		comecar.rpc_id(quem, pronto)


func cuidar_da_mesa(delta: float) -> void:
	mesa.tempo += delta
	if mesa.fase == "convite":
		if mesa.tempo > DO_CONVITE + 2.0:
			mesa.faltam.clear()
			sentar()
		return
	if mesa.desde_o_primeiro >= 0.0:
		mesa.desde_o_primeiro += delta
		if mesa.desde_o_primeiro > DA_FALA:
			passar()
	if mesa.decisao.is_empty() and mesa.desde_o_voto >= 0.0:
		mesa.desde_o_voto += delta
		if mesa.todos_votaram >= 0.0:
			mesa.todos_votaram += delta
		if mesa.desde_o_voto > DO_VOTO or mesa.todos_votaram > PARA_COMBINAR:
			fechar_os_votos()


@rpc("any_peer", "call_local", "reliable")
func passei(fala: int) -> void:
	var quem := multiplayer.get_remote_sender_id()
	if mesa.get("fase") != "cena" or not quem in mesa.gente or fala != mesa.cursor:
		return
	mesa.prontos[quem] = true
	if mesa.desde_o_primeiro < 0.0:
		mesa.desde_o_primeiro = 0.0
	if mesa.prontos.size() >= mesa.gente.size():
		passar()


func passar() -> void:
	mesa.cursor += 1
	mesa.prontos.clear()
	mesa.desde_o_primeiro = -1.0
	for quem: int in mesa.gente:
		adiante.rpc_id(quem, mesa.cursor)


@rpc("any_peer", "call_local", "reliable")
func votar(escolha: int, chance: int) -> void:
	var quem := multiplayer.get_remote_sender_id()
	if mesa.get("fase") != "cena" or not quem in mesa.gente or not mesa.decisao.is_empty() \
			or escolha < 0 or escolha >= cena_de(mesa.id).escolhas.size():
		return
	mesa.votos[quem] = {"escolha": escolha, "chance": clampi(chance, 0, 100)}
	if mesa.desde_o_voto < 0.0:
		mesa.desde_o_voto = 0.0
	olhar_os_votos()


func olhar_os_votos() -> void:
	var resumo := {}
	for quem: int in mesa.votos:
		resumo[quem] = mesa.votos[quem].escolha
	for quem: int in mesa.gente:
		contar_votos.rpc_id(quem, resumo)
	if mesa.votos.size() < mesa.gente.size() or mesa.votos.is_empty():
		return
	var primeira: int = resumo.values()[0]
	if resumo.values().all(func(escolha: int) -> bool: return escolha == primeira):
		fechar_os_votos()
	elif mesa.todos_votaram < 0.0:
		mesa.todos_votaram = 0.0


func fechar_os_votos() -> void:
	var cena := cena_de(mesa.id)
	var qual := Companhia.decidir(mesa.votos, quem_prefere(cena, mesa.lembrancas).doutor, mesa.chamou)
	qual.deu = not cena.escolhas[qual.escolha].has("convencer") or randf() * 100 < qual.chance
	mesa.decisao = qual
	for quem: int in mesa.gente:
		decidir.rpc_id(quem, qual)


@rpc("any_peer", "call_local", "reliable")
func acabei() -> void:
	var quem := multiplayer.get_remote_sender_id()
	if mesa.get("fase") == "cena" and quem in mesa.gente:
		guardar()
		levantar(quem)


# O que a cena muda na vila é escrito uma vez só, por aqui. O que muda em cada doutor, cada aparelho já escreveu no seu.
func guardar() -> void:
	if mesa.guardada or mesa.decisao.is_empty():
		return
	mesa.guardada = true
	ultimos = mesa.gente.duplicate()
	ultima_cena = mesa.id
	var cena := cena_de(mesa.id)
	var escolha: Dictionary = cena.escolhas[mesa.decisao.escolha]
	var antes: int = Partida.ultima_cena
	Partida.ano = maxi(Partida.ano, int(cena.get("ano", 0)))
	Partida.viver_na_vila(cena, escolha if mesa.decisao.deu else escolha.falha)
	if mesa.tipo == "tarde":  # a conversa da tarde não gasta a vez da história
		Partida.ultima_cena = antes
	var aconteceu: Array = Partida.marcas + [Historia.humor(Partida.honra, Partida.fama), mesa.heranca]
	for recado: Dictionary in Historia.filtrar(cena.get("recados", []), aconteceu):
		Partida.recados.append(recado.texto.format({"protegidos": Partida.protegidos, "faltam": Historia.precisa_proteger() - Partida.protegidos}))
	if rede.vila():
		rede.vila().cena.conferir_se_passou()


func levantar(quem: int) -> void:
	mesa.gente.erase(quem)
	mesa.prontos.erase(quem)
	mesa.votos.erase(quem)
	if mesa.gente.is_empty():
		guardar()
		mesa = {}
		return
	if mesa.desde_o_primeiro >= 0.0 and mesa.prontos.size() >= mesa.gente.size():
		passar()
	if mesa.decisao.is_empty() and not mesa.votos.is_empty():
		olhar_os_votos()


func partiu(quem: int) -> void:
	if mesa.is_empty():
		return
	mesa.faltam.erase(quem)
	if quem in mesa.gente:
		levantar(quem)
	if mesa.get("fase") == "convite" and mesa.faltam.is_empty():
		sentar()


func largar() -> void:
	# O dono fechou a vila no meio de uma cena já decidida: o que foi decidido vale.
	if not mesa.is_empty():
		guardar()
	mesa = {}
	ultimos.clear()
	ultima_cena = ""
	plano = {}
	proximo = {}
	convite = {}
	esperando = false
	decisao = {}
	votos = {}
