extends Node3D
# Os animais de montar: onde cada um espera, quem vai na garupa e a mula das noites de quinta.
# As contas estão em regras/montaria.gd e o corpo dos animais em vila/cavalo.gd.

const Montaria = preload("res://regras/montaria.gd")
const Folclore = preload("res://regras/folclore.gd")
const Tempo = preload("res://regras/tempo.gd")
const Cavalo = preload("res://vila/cavalo.gd")
const Seres = preload("res://vila/seres.gd")
const Pessoa = preload("res://vila/pessoa.tscn")
const Aparencia = preload("res://vila/aparencia.gd")
const JUMENTOS: Array[Vector3] = [Vector3(38.6, 0, -4), Vector3(-15, 0, 266), Vector3(13.5, 0, 386)]
const PASTO_DA_MULA := Vector3(-16, 0, 70)
const PERTO := 5.0  # metros entre o animal e o que ele vai levar
const SUSTO := 8.0  # metros: até onde o fogo da mula espanta a rua

var vila: Node3D
var textos: Dictionary
var animais: Array[Node3D] = []
var mula: Node3D
var volume: Node3D  # quem ou o que espera para subir
var cavalgado := 0.0  # metros desde o último ponto de montaria
var antes := Vector3.INF
var espera := 0.0


func comecar(dona: Node3D) -> void:
	vila = dona
	textos = vila.jornada.textos.montaria
	animais.append(vila.cavalo)
	for i in JUMENTOS.size():
		var novo := Cavalo.jumento(Color(["8a8078", "6b5a4a", "9a8c7c"][i]))
		novo.position = JUMENTOS[i]
		novo.rotation.y = 1.2 * i
		vila.add_child(novo)
		vila.get_node("Mapa").so_de_perto(novo)
		animais.append(novo)
	# Quem ia na garupa ontem continua hoje. O jumento amanhece onde o médico dormiu.
	if Partida.levando.get("animal", "") != "":
		var quem: Node3D = vila.cavalo
		if Partida.levando.animal == "jumento":
			quem = animais[1]
			quem.global_position = vila.cavalo.global_position + Vector3(2.4, 0, 0)
		por_em(quem)
	quem_espera()


# Põe na rua, ao lado de quem pediu, a pessoa ou a carga que ainda vai subir no animal.
func quem_espera() -> void:
	if volume:
		volume.queue_free()
		volume = null
	if Partida.levando.is_empty() or Partida.levando.animal != "":
		return
	var m: Dictionary = vila.jornada.missao(Partida.levando.missao)
	var onde: Array = m.etapas[int(Partida.jornada[m.id]) - 1].onde
	volume = passageiro() if Partida.levando.tipo == "pessoa" else Cavalo.barris()
	volume.position = Vector3(onde[0] + 1.4, 0.0 if Partida.levando.tipo == "pessoa" else 0.26, onde[1] + 0.6)
	add_child(volume)


func passageiro() -> Node3D:
	var alguem := Pessoa.instantiate()
	Aparencia.vestir(alguem, Partida.levando.nome, vila.jornada.textos.passageiros[Partida.levando.nome])
	return alguem


func por_em(animal: Node3D) -> void:
	var peso: Node3D = Cavalo.barris()
	if Partida.levando.tipo == "pessoa":
		peso = passageiro()
		peso.posando = true
	animal.carregar(Partida.levando.tipo, peso)
	if Partida.levando.tipo == "pessoa":
		# Quem é pequeno tem o quadril mais baixo: sobe a diferença, para sentar em cima e não dentro.
		peso.position.y += peso.QUADRIL * (1.0 - peso.scale.y * animal.scale.y) / animal.scale.y
		peso.get_node("%PernaE").rotation = Vector3(-0.75, 0, 0.55)
		peso.get_node("%PernaD").rotation = Vector3(-0.75, 0, -0.55)
		peso.get_node("%Saia").hide.call_deferred()  # sentada, ela passaria por dentro do cavalo. O corpo é montado no fim do quadro
	Partida.levando.animal = animal.tipo


func quem_leva() -> Node3D:
	for animal in animais:
		if animal.leva != "":
			return animal
	return null


func descarregar() -> void:
	var animal := quem_leva()
	if animal:
		animal.descarregar()


# --- O que E faz aqui --------------------------------------------------------

func alvos() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var montado: Node3D = vila.jogador.cavalo
	if montado:
		lista.append({"no": montado, "dica": vila.textos.apear, "acao": vila.jogador.apear})
	else:
		for animal in animais:
			lista.append({"no": animal, "dica": textos[animal.tipo], "acao": montar.bind(animal)})
	if volume:
		lista.append({"no": volume, "dica": textos[Partida.levando.tipo].format(Partida.levando), "alcance": 3.4, "cede": -4.0, "acao": subir})
	return lista


func montar(animal: Node3D) -> void:
	if Montaria.nivel(Partida) < int(Montaria.ANIMAIS[animal.tipo].nivel):
		vila.noticias.text = textos.sem_nivel
		return
	vila.jogador.montar(animal)
	if animal == mula:
		Som.tocar("cavalo", mula, 0.7, 4.0)
		vila.noticias.text = textos.montou_na_mula


# Escolhe o animal mais perto que aceite o que há para levar.
func subir() -> void:
	var melhor: Node3D
	var perto := false
	for animal in animais:
		if animal.global_position.distance_to(volume.global_position) > PERTO:
			continue
		perto = true
		if Montaria.aceita(animal.tipo, Partida.levando.tipo) and animal.leva == "":
			melhor = animal
	if melhor == null:
		vila.noticias.text = (textos.nao_aceita if perto else textos.sem_animal).format(Partida.levando)
		return
	por_em(melhor)
	quem_espera()
	Som.tocar("folhas")
	vila.noticias.text = textos.subiu[Partida.levando.tipo].format(Partida.levando)


# --- A mula ------------------------------------------------------------------

# Depois que Luzimar foi embora, outra mula pasta sozinha. Esta ninguém sabe quem é.
func noite_da_mula() -> bool:
	return "viu_mula" in Partida.marcas and Folclore.dia_da_semana(Partida.data) == Folclore.QUINTA and Tempo.de_noite(vila.ceu.hora_certa)


func chegar_a_mula() -> void:
	mula = Cavalo.new()
	mula.tipo = "mula"
	mula.cor = Color("2c2422")
	mula.position = PASTO_DA_MULA
	vila.add_child(mula)
	for i in mula.pescoco.get_child_count():
		mula.pescoco.get_child(i).visible = i == 0  # só o pescoço, sem a cabeça
	var fogo := Seres.Chama.new()
	fogo.cor = Color("ff7a22")
	fogo.position = Vector3(0, 0.5, 0.32)
	mula.pescoco.add_child(fogo)
	if "freio" in Partida.itens:
		animais.append(mula)
	vila.noticias.text += "\n" + (textos.aviso_da_mula if "freio" in Partida.itens else textos.mula_sem_freio)


func _process(delta: float) -> void:
	if vila == null:
		return
	if mula == null and noite_da_mula() and not vila.conversando:
		chegar_a_mula()
	var montado: Node3D = vila.jogador.cavalo
	var agora: Vector3 = vila.jogador.global_position
	if montado and antes != Vector3.INF:
		var passo := agora.distance_to(antes)
		if passo < 2.0:  # mais que isto num quadro é uma cena mudando o médico de lugar
			cavalgado += passo
		if cavalgado >= Montaria.METROS_POR_PONTO:
			cavalgado = 0.0
			if Partida.pontos.has("montaria"):
				Partida.praticar("montaria", 1)
	antes = agora
	espera -= delta
	if espera > 0:
		return
	espera = 0.4
	for animal in animais:
		if animal != montado and animal != mula and agora.distance_to(animal.global_position) < 30.0:
			animal.animar(0.0, 0.4)  # parado, só mexe o rabo e o pescoço
	if mula and montado == mula:
		for alguem: Node3D in vila.get_node("Gente").get_children():
			if alguem.papel == "passante" and alguem.global_position.distance_to(agora) < SUSTO:
				alguem.assustar()
