extends Node
# Quem anda na rua da mesma vila. Cada pessoa tem um aparelho só que pensa por ela: o do dono da vila, para quem passa,
# e o do doutor que ela procura, para quem veio brigar. Nos outros aparelhos anda o vulto dela (rede/vulto.gd),
# que copia os movimentos e leva de volta as pancadas. Este nó vive dentro de Rede, com o nome Vultos.

const Regras = preload("res://regras/rede.gd")
const Contas = preload("res://regras/vila_junta.gd")
const Vulto = preload("res://rede/vulto.gd")
const Briga = preload("res://regras/briga.gd")
const POR_SEGUNDO := 10.0
const ALCANCE := 55.0  # metros: mais longe que isto de um doutor, a pessoa não é contada a ele
const SUMIU := 1.5  # segundos sem notícia até o vulto ir embora
const TROCA := 4.0  # metros: quanto outro doutor precisa estar mais perto para o inimigo ir atrás dele
const PROCURA := 45.0
const PASSAM: Array[String] = ["capanga", "valentao"]  # estes vão atrás de quem bate neles
const A_SOLTA: Array[String] = ["valentao"]  # e estes, atrás do doutor mais perto. O capanga e o matador só querem quem lhes mandaram
const MARCAS: Array[String] = ["nome", "fala", "mata", "exige", "ficha"]  # o que se guarda num inimigo, além do corpo

var rede: Node
var desde := 0.0
var desde_a_troca := 0.0
var proximo := 1
var fichas := {}  # número de cada um dos meus: a última ficha que os outros receberam
var vultos := {}  # "aparelho:número": o boneco


func _ready() -> void:
	rede = get_parent()


func _process(delta: float) -> void:
	if not rede.junto():
		return
	var aqui: Node3D = rede.vila()
	if aqui == null or aqui.perigo.vila == null:
		return
	for chave: String in vultos.keys():
		var vulto: Variant = vultos[chave]
		if is_instance_valid(vulto):
			vulto.sem_noticia += delta
		if not is_instance_valid(vulto) or vulto.sem_noticia > SUMIU:
			if is_instance_valid(vulto):
				vulto.queue_free()
			vultos.erase(chave)
	desde += delta
	desde_a_troca += delta
	if rede.outros.is_empty():
		return
	if desde >= 1.0 / POR_SEGUNDO:
		desde = 0.0
		contar(aqui)
	if desde_a_troca >= 1.0:
		desde_a_troca = 0.0
		passar_adiante(aqui)


func largar() -> void:
	for vulto: Variant in vultos.values():
		if is_instance_valid(vulto):
			vulto.queue_free()
	vultos.clear()
	fichas.clear()


# --- Os meus, para os outros -------------------------------------------------

func meus(aqui: Node3D) -> Array:
	return aqui.get_node("Gente").get_children().filter(func(alguem: Node) -> bool:
		return not alguem is Vulto and not alguem.is_queued_for_deletion() and alguem.papel != "brigao")  # este briga dentro de casa


# A vila pergunta isto antes de adormecer quem está longe: pode estar perto do outro doutor.
func alguem_perto(lugar: Vector3, metros := ALCANCE) -> bool:
	return rede.corpos.values().any(func(corpo: Variant) -> bool:
		return is_instance_valid(corpo) and corpo.tem_foto and corpo.global_position.distance_to(lugar) < metros)


func contar(aqui: Node3D) -> void:
	var numeros := PackedInt32Array()
	var bytes := PackedByteArray()
	var novas := {}
	for alguem: Node3D in meus(aqui):
		if not alguem_perto(alguem.global_position):
			continue
		if not alguem.has_meta("numero"):
			alguem.set_meta("numero", proximo)
			proximo += 1
		var numero: int = alguem.get_meta("numero")
		var ficha := {"papel": alguem.papel, "quem": alguem.quem, "roupa": alguem.get_meta("roupa", {}), "arma": alguem.arma, "caido": alguem.estado == "caido"}
		if fichas.get(numero) != ficha:
			fichas[numero] = ficha
			novas[numero] = ficha
		numeros.append(numero)
		bytes.append_array(Contas.encolher(rede.fotografar(alguem)))
	if not novas.is_empty():
		receber_fichas.rpc(novas)
	if not numeros.is_empty():
		receber_fotos.rpc(numeros, bytes)


# Alguém acabou de chegar, ou montou a vila de novo, e não conhece ninguém.
func esquecer_o_que_contei() -> void:
	fichas.clear()


@rpc("any_peer", "call_remote", "reliable")
func quem_sao_todos() -> void:
	esquecer_o_que_contei()


# --- Os dos outros, aqui -----------------------------------------------------

@rpc("any_peer", "call_remote", "reliable")
func receber_fichas(novas: Dictionary) -> void:
	var quem := multiplayer.get_remote_sender_id()
	var aqui: Node3D = rede.vila()
	if aqui == null or not rede.outros.has(quem) or novas.size() > 200:
		return
	for numero: Variant in novas:
		var ficha: Variant = novas[numero]
		if not numero is int or not ficha is Dictionary or not ficha.get("roupa") is Dictionary:
			continue
		var chave := "%d:%d" % [quem, numero]
		if not is_instance_valid(vultos.get(chave)):
			var novo := Vulto.new()
			novo.medico = aqui.jogador
			novo.de_quem = quem
			novo.numero = numero
			aqui.get_node("Gente").add_child(novo)
			novo.foi_atingido.connect(aqui.perigo.atingir)
			vultos[chave] = novo
		vultos[chave].conhecer(ficha)


@rpc("any_peer", "call_remote", "unreliable_ordered", 2)
func receber_fotos(numeros: PackedInt32Array, bytes: PackedByteArray) -> void:
	if bytes.size() != numeros.size() * Contas.BYTES_DO_VULTO:
		return
	var quem := multiplayer.get_remote_sender_id()
	var falta := false
	for i in numeros.size():
		var vulto: Variant = vultos.get("%d:%d" % [quem, numeros[i]])
		if not is_instance_valid(vulto):
			falta = true
			continue
		var foto := Contas.esticar(bytes, i * Contas.BYTES_DO_VULTO)
		if Regras.foto_serve(foto):
			vulto.receber(foto)
	# A vila foi montada de novo, e os vultos foram embora com a antiga.
	if falta and rede.vila() and Time.get_ticks_msec() > proxima_pergunta:
		proxima_pergunta = Time.get_ticks_msec() + 1000
		quem_sao_todos.rpc_id(quem)


var proxima_pergunta := 0


# --- Pancadas que atravessam a rede ------------------------------------------

func bater(vulto: Node, empurrao: Vector3, dano: int, fura: bool) -> void:
	levar_pancada.rpc_id(vulto.de_quem, vulto.numero, empurrao, dano, fura)


@rpc("any_peer", "call_remote", "reliable")
func levar_pancada(numero: int, empurrao: Vector3, dano: int, fura: bool) -> void:
	var quem := multiplayer.get_remote_sender_id()
	var aqui: Node3D = rede.vila()
	if aqui == null or not empurrao.is_finite() or not is_instance_valid(rede.corpos.get(quem)):
		return
	for alguem: Node3D in meus(aqui):
		if alguem.get_meta("numero", 0) != numero or alguem.global_position.distance_to(rede.corpos[quem].global_position) > 30.0:
			continue
		empurrao = empurrao.limit_length(12.0)
		dano = clampi(dano, 1, 6)
		# O inimigo que ainda não está brigando vai atrás de quem bateu nele.
		if pode_passar(alguem):
			entregar(alguem, quem, {"empurrao": empurrao, "dano": dano, "fura": fura})
			return
		# Quem responde pela pancada é quem a deu: lá, e não aqui.
		alguem.foi_atingido.disconnect(aqui.perigo.atingir)
		alguem.apanhar(empurrao, dano, fura)
		alguem.foi_atingido.connect(aqui.perigo.atingir)
		return


# --- Inimigos em comum -------------------------------------------------------

func pode_passar(alguem: Node) -> bool:
	return alguem.papel in PASSAM and not alguem.brigando and alguem.estado == "passear" and not alguem.has_meta("bando") and not alguem.tem_rival()


# Uma vez por segundo, cada inimigo à solta olha quem está mais perto: eu ou outro doutor.
func passar_adiante(aqui: Node3D) -> void:
	var na_rua: bool = aqui.jogador.global_position.x < 60
	for alguem: Node3D in meus(aqui):
		if not pode_passar(alguem) or not alguem.papel in A_SOLTA or alguem.has_meta("mata"):
			continue
		var melhor := 0
		var menor: float = alguem.ate_o_medico().length() - TROCA if na_rua else INF
		for quem: int in rede.corpos:
			var corpo: Variant = rede.corpos[quem]
			if not is_instance_valid(corpo) or not corpo.tem_foto or rede.outros[quem].onde != "rua":
				continue
			var metros: float = alguem.ate(corpo).length()
			if metros < menor and metros < PROCURA:
				menor = metros
				melhor = quem
		if melhor != 0:
			entregar(alguem, melhor)


func entregar(alguem: Node3D, para: int, pancada := {}) -> void:
	var marcas := {}
	for marca in MARCAS:
		if alguem.has_meta(marca):
			marcas[marca] = alguem.get_meta(marca)
	receber_inimigo.rpc_id(para, {"papel": alguem.papel, "quem": alguem.quem, "humor": alguem.humor, "arma": alguem.arma,
		"vida": alguem.vida, "voz": alguem.voz, "roupa": alguem.get_meta("roupa", {}), "lugar": alguem.global_position,
		"marcas": marcas, "pancada": pancada})
	alguem.queue_free()


@rpc("any_peer", "call_remote", "reliable")
func receber_inimigo(vindo: Dictionary) -> void:
	var aqui: Node3D = rede.vila()
	if aqui == null or not rede.outros.has(multiplayer.get_remote_sender_id()) or not serve(vindo):
		return
	var perigo: Node3D = aqui.perigo
	var novo: CharacterBody3D = perigo.chamar(vindo.papel, vindo.lugar * Vector3(1, 0, 1), Partida.cidade)
	novo.quem = vindo.quem
	novo.voz = vindo.voz
	novo.vestir(vindo.roupa)
	for marca in MARCAS:
		if vindo.marcas.has(marca):
			novo.set_meta(marca, vindo.marcas[marca])
	if vindo.papel == "capanga":
		novo.golpeou.connect(perigo.sofrer)  # o valentão liga o seu em briga.preparar
	novo.empunhar(vindo.arma)
	perigo.briga.preparar(novo, vindo.humor)
	novo.vida = clampi(vindo.vida, 1, 12)
	var pancada: Dictionary = vindo.pancada
	if pancada.get("empurrao") is Vector3 and pancada.get("dano") is int:
		perigo.briga.partir(novo, true)
		novo.apanhar(pancada.empurrao.limit_length(12.0), clampi(pancada.dano, 1, 6), pancada.get("fura") == true)


func serve(vindo: Dictionary) -> bool:
	return vindo.get("papel") in PASSAM and vindo.get("humor") is String and Briga.HUMORES.has(vindo.humor) \
		and vindo.get("arma") is String and Vulto.DANO_DA_ARMA.has(vindo.arma) and vindo.get("vida") is int \
		and vindo.get("quem") is String and vindo.get("voz") is String and vindo.get("roupa") is Dictionary \
		and vindo.get("marcas") is Dictionary and vindo.get("pancada") is Dictionary \
		and vindo.get("lugar") is Vector3 and vindo.lugar.is_finite()
