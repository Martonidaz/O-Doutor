extends Node3D
# Os animais de montar e os veículos: onde cada um espera, de quem é, quem vai na garupa e a mula das noites de quinta.
# As contas estão em regras/montaria.gd, posse.gd e bichos.gd. Os corpos, em vila/cavalo.gd e vila/carro.gd.

const Montaria = preload("res://regras/montaria.gd")
const Folclore = preload("res://regras/folclore.gd")
const Tempo = preload("res://regras/tempo.gd")
const Cavalo = preload("res://vila/cavalo.gd")
const Seres = preload("res://vila/seres.gd")
const Pessoa = preload("res://vila/pessoa.tscn")
const Aparencia = preload("res://vila/aparencia.gd")
const Posse = preload("res://regras/posse.gd")
const Bichos = preload("res://regras/bichos.gd")
const Feras = preload("res://regras/feras.gd")
const Carro = preload("res://vila/carro.gd")
const PASTO_DA_MULA := Vector3(-16, 0, 70)
const PERTO := 5.0  # metros entre o animal e o que ele vai levar
const MAR_DE_DENTRO := 613.0
const MAR_DE_FORA := 636.0
const Vista = preload("res://regras/vista.gd")
const ENTRE_GOLPES := 0.5  # segundos: um clique repetido não vale por dois golpes
const GOLPE_NA_MONTARIA := 2.2  # o cavalo é comprido
const GOLPE_NA_GENTE := 2.0
const SUSTO := 8.0  # metros: até onde o fogo da mula espanta a rua

var vila: Node3D
var textos: Dictionary
var donos: Dictionary  # textos/animais.json: o dono, o empréstimo e o cuidado
var animais: Array[Node3D] = []
var mula: Node3D
var volume: Node3D  # quem ou o que espera para subir
var cavalgado := 0.0  # metros desde o último ponto de montaria
var antes := Vector3.INF
var espera := 0.0
var descanso := 0.0  # segundos até o próximo golpe num bicho contar


func comecar(dona: Node3D) -> void:
	vila = dona
	textos = vila.jornada.textos.montaria
	donos = JSON.parse_string(FileAccess.get_file_as_string("res://textos/animais.json"))
	animais.append(vila.cavalo)
	var chegada: Vector3 = vila.cavalo.global_position
	var vagas := 0  # os que são do médico esperam atrás do Alazão, dois a dois: em fila, eles entravam na roda de capoeira
	for id: String in Posse.LISTA:
		if id == "alazao":
			continue
		var novo := criar(id)
		novo.position = Posse.LISTA[id].pasto
		if Posse.e_seu(id, Partida) and not novo.flutua:
			vagas += 1
			@warning_ignore("integer_division")
			novo.position = chegada + Vector3(-0.4 + 2.2 * ((vagas - 1) / 2), 0, 3.4 * ((vagas - 1) % 2 + 1))
		vila.add_child(novo)
		vila.get_node("Mapa").so_de_perto(novo)
		animais.append(novo)
	# Quem ia na garupa ontem continua hoje. O animal amanhece onde o médico dormiu.
	if Partida.levando.get("animal", "") != "":
		var quem: Node3D = de_id(Partida.levando.get("id", "canela" if Partida.levando.animal == "jumento" else "alazao"))
		if quem == null:  # a carroça foi vendida de madrugada, e a carga ficou com o Alazão
			quem = vila.cavalo
		if quem != vila.cavalo and not Posse.e_seu(quem.id, Partida):
			quem.global_position = chegada + Vector3(2.4, 0, 0)
			if Posse.LISTA.has(quem.id):
				Partida.emprestados.append(quem.id)
		por_em(quem)
	quem_espera()
	for bicho: Node3D in vila.get_node("Bichos").get_children():
		bicho.mordeu.connect(morder)
		bicho.avisou.connect(avisar)
	vila.jogador.atacou.connect(espantar)


func criar(id: String) -> Node3D:
	var ficha: Dictionary = Posse.LISTA[id]
	var novo: Node3D
	if Posse.especie(id) == "veiculo":
		novo = Carro.novo(ficha.tipo)
	elif ficha.tipo == "jumento":
		novo = Cavalo.jumento(Color(ficha.cor))
	else:
		novo = Cavalo.new()
		novo.cor = Color(ficha.cor)
	novo.id = id
	novo.rotation.y = 1.2 * animais.size()
	if novo.flutua:
		novo.rotation.y = PI / 2
	return novo


# Os animais e também o que o seleiro vendeu: a carroça, a charrete e o velocípede são de vila/propriedade.gd.
func todos() -> Array[Node3D]:
	var lista := animais.duplicate()
	lista.append_array(vila.propriedade.estacionados.values())
	return lista


func de_id(id: String) -> Node3D:
	for animal in todos():
		if animal.id == id:
			return animal
	return null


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
	Partida.levando.id = animal.id


func quem_leva() -> Node3D:
	for animal in todos():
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
			lista.append_array(alvos_de(animal))
	if volume:
		lista.append({"no": volume, "dica": textos[Partida.levando.tipo].format(Partida.levando), "alcance": 3.4, "cede": -4.0, "acao": subir})
	return lista


# De lado se monta. Pela frente, onde fica a cabeça, se cuida dele.
func alvos_de(animal: Node3D) -> Array[Dictionary]:
	if animal == mula:
		return [{"no": animal, "dica": textos.mula, "acao": montar.bind(animal)}]
	var nome := {"nome": Posse.LISTA[animal.id].nome}
	var longe := 3.2 if animal is Carro else 2.2
	if not Posse.pode_usar(animal.id, Partida):
		return [{"no": animal, "dica": donos.dicas.de_outro.format(nome), "alcance": longe, "cede": 0.4, "acao": falar_do_dono.bind(animal)}]
	var lista: Array[Dictionary] = [{"no": animal, "dica": donos.dicas.montar[animal.tipo].format(nome), "alcance": longe, "acao": montar.bind(animal)}]
	if Posse.come(animal.id) != "":
		var cabeca: Node3D = animal.parelha[0].pescoco if animal is Carro else animal.pescoco
		lista.append({"no": cabeca, "dica": donos.dicas.cuidar.format(nome), "alcance": 1.7, "cede": 0.25, "acao": cuidar.bind(animal)})
	return lista


func montar(animal: Node3D) -> void:
	if animal == mula:
		if Montaria.nivel(Partida) < int(Montaria.ANIMAIS.mula.nivel):
			vila.noticias.text = textos.sem_nivel
			return
	elif not Posse.pode_usar(animal.id, Partida):
		falar_do_dono(animal)
		return
	elif not Partida.aceita_sela(Posse.LISTA[animal.id].exige):
		derrubar(animal)
		return
	vila.jogador.montar(animal)
	if animal == mula:
		Som.tocar("cavalo", mula, 0.7, 4.0)
		vila.noticias.text = textos.montou_na_mula
	elif Bichos.fome(Partida, animal.id) >= Bichos.FRACO and Posse.e_seu(animal.id, Partida):
		vila.noticias.text = donos.fraco.format(Posse.LISTA[animal.id])


# Quem monta sem saber vai ao chão. O tombo ensina um pouco.
func derrubar(animal: Node3D) -> void:
	Som.tocar("cavalo", animal, 1.2)
	Partida.praticar("montaria", 1)
	vila.noticias.text = donos.derrubou.format(Posse.LISTA[animal.id])
	vila.perigo.sofrer(int(Bichos.jeito(animal.id, animal.tipo).get("dano", 10)))


# --- De quem é ---------------------------------------------------------------

func falar_do_dono(animal: Node3D) -> void:
	var ficha: Dictionary = Posse.LISTA[animal.id]
	vila.abrir_painel()
	vila.gestos.virar(vila.jogador.boneco, animal.global_position)
	var pediu: bool = "pediu:" + animal.id in Partida.feito_hoje
	var opcoes: Array[Dictionary] = []
	if Posse.missao_espera(Partida, Montaria.ANIMAIS[animal.tipo].leva):
		opcoes.append({"texto": donos.dono.missao, "acao": usar.bind(animal, donos.dono.deu_a_missao, 0)})
	opcoes.append({"texto": donos.dono.pedir.format({"chance": Partida.chance_de_convencer(ficha.dono)}), "ativa": not pediu, "acao": pedir.bind(animal)})
	opcoes.append({"texto": donos.dono.alugar.format(ficha), "ativa": Partida.dinheiro >= ficha.aluguel, "acao": usar.bind(animal, donos.dono.alugou, ficha.aluguel)})
	opcoes.append({"texto": vila.perigo.textos.crimes.furtar, "acao": furtar.bind(animal)})
	opcoes.append({"texto": donos.dono.deixar, "acao": vila.fechar_painel})
	var texto: String = donos.dono.texto.format(ficha)
	if ficha.preco > 0:
		texto += " " + donos.dono.a_venda.format(ficha)
	if ficha.exige > 1:
		texto += " " + donos.dono.exige.format(ficha)
	vila.painel.mostrar(titulo(ficha.nome), texto, opcoes)


func usar(animal: Node3D, frase: String, moedas: int) -> void:
	if moedas > 0:
		if not Posse.alugar(animal.id, Partida):
			return
		Som.tocar("moeda")
	elif not animal.id in Partida.emprestados:
		Partida.emprestados.append(animal.id)
	encerrar(animal, frase)


func pedir(animal: Node3D) -> void:
	encerrar(animal, donos.dono.deixou if Posse.pedir(animal.id, Partida) else donos.dono.negou)


# Sem licença do dono. De noite o animal volta para casa sozinho, mas a queixa fica.
func furtar(animal: Node3D) -> void:
	Partida.emprestados.append(animal.id)
	Partida.cometer("roubo", "", vila.perigo.ha_testemunha(animal.global_position))
	vila.perigo.policiar()
	encerrar(animal, vila.perigo.textos.crimes.furtou)


func encerrar(animal: Node3D, frase: String) -> void:
	var ficha: Dictionary = Posse.LISTA[animal.id]
	var opcoes: Array[Dictionary] = [{"texto": donos.fechar, "acao": vila.fechar_painel}]
	vila.painel.mostrar(titulo(ficha.nome), frase.format(ficha), opcoes)


static func titulo(nome: String) -> String:
	return nome.left(1).to_upper() + nome.substr(1)


# --- Os bichos soltos --------------------------------------------------------

# Quem tem fome recebe comida antes de carinho: é assim que se faz amizade com quem morde.
func alvo_do_bicho(bicho: Node3D) -> Dictionary:
	var nome := String(bicho.name)
	if donos.dicas.comida.has(bicho.tipo) and (Bichos.fome(Partida, nome) >= Bichos.COM_FOME or bicho.estado == "atacando" or "recusou:" + nome in Partida.feito_hoje) \
			and Bichos.pode_dar_comida(Partida, nome, bicho.tipo) and not "comida:" + nome in Partida.feito_hoje:
		return {"no": bicho, "dica": donos.dicas.comida[bicho.tipo], "acao": alimentar.bind(bicho), "cede": 1.2}
	return {"no": bicho, "dica": vila.textos.afagar[bicho.tipo], "acao": afagar.bind(bicho), "cede": 1.2}


func alimentar(bicho: Node3D) -> void:
	if not Bichos.dar_comida(Partida, String(bicho.name), bicho.tipo):
		return
	Som.tocar("moeda")
	bicho.estado = "parado"
	await vila.agir(vila.gestos.afagar.bind(bicho))
	vila.noticias.text = donos.bicho.comeu[bicho.tipo]


func afagar(bicho: Node3D) -> void:
	var nome := String(bicho.name)
	var foi := Bichos.fazer_carinho(Partida, nome, bicho.tipo)
	if foi == "aceitou":
		await vila.agir(vila.gestos.afagar.bind(bicho))
		vila.noticias.text = vila.textos.afagou[bicho.tipo]
		return
	Partida.feito_hoje.append("recusou:" + nome)
	vila.gestos.virar(vila.jogador.boneco, bicho.global_position)
	if foi == "atacou":
		morder(bicho)
	else:
		vila.noticias.text = donos.bicho.recusou[bicho.tipo]
	bicho.fugir(1.5)


const VOZES := {"cachorro": "latido", "gato": "miado", "bode": "bode", "onca": "onca", "pintada": "onca", "cobra": "chocalho",
	"caititu": "grunhido", "jacare": "grunhido", "teiu": "grunhido"}


func morder(bicho: Node3D) -> void:
	Som.tocar(VOZES.get(bicho.tipo, "cavalo"), bicho)
	vila.noticias.text = donos.bicho.mordeu[bicho.tipo]
	vila.perigo.sofrer(Feras.dano(int(Bichos.jeito(String(bicho.name), bicho.tipo).dano), bicho.porte), bicho if bicho.brigando else null)


func avisar(bicho: Node3D) -> void:
	Som.tocar(VOZES[bicho.tipo], bicho)
	if not bicho.brigando:  # durante a briga, o som já diz que lá vem o bote
		vila.noticias.text = donos.bicho.aviso[bicho.tipo]


# Um golpe no ar, perto deles, já faz correr quem estava atacando.
func espantar() -> void:
	for bicho: Node3D in vila.get_node("Bichos").get_children():
		if bicho.estado == "atacando" and vila.distancia(bicho) < 3.2 and not bicho.brigando:
			bicho.fugir(3.0)
			return  # quem se defende de uma mordida não está maltratando ninguém
	bater_em_manso()


# O golpe pegou um animal de montar? Os bichos soltos levam o golpe por vila/briga.gd. Só quando não há gente na frente: aí o soco é da pessoa.
func bater_em_manso() -> void:
	var jogador: CharacterBody3D = vila.jogador
	if vila.conversando or vila.na_mao or jogador.nadando or Partida.arma == "garrucha" or descanso > 0:
		return
	var frente: Vector3 = jogador.boneco.global_basis.z.normalized()
	if vila.perigo.briga.alvo_do_golpe(frente, GOLPE_NA_GENTE):
		return
	var melhor: Node3D = null
	var menor := INF
	for bicho: Node3D in animais:
		if bicho is Carro or bicho.get("flutua") or bicho == mula or not Bichos.manso(bicho.tipo) or not bicho.is_visible_in_tree():
			continue
		var ate := bicho.global_position - jogador.global_position
		ate.y = 0
		if ate.length() < menor and Vista.no_cone(ate, frente, GOLPE_NA_MONTARIA, 60.0):
			menor = ate.length()
			melhor = bicho
	if melhor:
		descanso = ENTRE_GOLPES
		vila.perigo.maltratou(melhor)


# --- Cuidar ------------------------------------------------------------------

func cuidar(animal: Node3D) -> void:
	vila.abrir_painel()
	vila.gestos.virar(vila.jogador.boneco, animal.global_position)
	mostrar_cuidado(animal, "")


func mostrar_cuidado(animal: Node3D, aconteceu: String) -> void:
	var especie := Posse.come(animal.id)
	var ficha: Dictionary = Posse.LISTA[animal.id]
	var custo: int = Bichos.JEITO[especie].custo
	var texto: String = aconteceu + ("\n\n" if aconteceu else "")
	texto += donos.fome[Bichos.estado_da_fome(Bichos.fome(Partida, animal.id))] + " " + donos.amizade[Bichos.estado_da_amizade(Bichos.amizade(Partida, animal.id))]
	var opcoes: Array[Dictionary] = [
		{"texto": donos.comida[especie].format({"custo": vila.comercio.em_moedas(custo)}), "ativa": Bichos.pode_dar_comida(Partida, animal.id, especie), "acao": agradar.bind(animal, "comida")},
		{"texto": donos.escovar, "ativa": not "escova:" + animal.id in Partida.feito_hoje, "acao": agradar.bind(animal, "escova")},
		{"texto": donos.carinho, "ativa": not "carinho:" + animal.id in Partida.feito_hoje, "acao": agradar.bind(animal, "carinho")},
		{"texto": donos.fechar, "acao": vila.fechar_painel}]
	vila.painel.mostrar(titulo(ficha.nome), texto, opcoes)


# Comida nenhum recusa. A escova e a mão dependem do gênio dele, e ele pode responder com um coice.
func agradar(animal: Node3D, como: String) -> void:
	var especie := Posse.come(animal.id)
	var foi := "aceitou"
	if como == "comida":
		if not Bichos.dar_comida(Partida, animal.id, especie):
			return
		Som.tocar("folhas", animal)
	else:
		foi = Bichos.fazer_carinho(Partida, animal.id, especie)
		if foi == "aceitou" and como == "escova":
			Partida.feito_hoje.erase("carinho:" + animal.id)
			Bichos.agradar(Partida, animal.id, especie, "escova")
		elif foi != "aceitou":
			Partida.feito_hoje.append(como + ":" + animal.id)
		Som.tocar("cavalo", animal, 1.0 if foi == "aceitou" else 1.3)
	if foi == "atacou":
		vila.fechar_painel()
		vila.noticias.text = donos.coice.format(Posse.LISTA[animal.id])
		vila.perigo.sofrer(int(Bichos.jeito(animal.id, especie).dano))
		return
	mostrar_cuidado(animal, (donos.feito[como] if foi == "aceitou" else donos.recusou).format(Posse.LISTA[animal.id]))


# Escolhe o animal mais perto que aceite o que há para levar.
func subir() -> void:
	var melhor: Node3D
	var perto := false
	for animal in todos():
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
	mula.id = ""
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
	descanso -= delta
	if mula == null and noite_da_mula() and not vila.conversando:
		chegar_a_mula()
	var montado: Node3D = vila.jogador.cavalo
	var agora: Vector3 = vila.jogador.global_position
	if montado and montado.flutua:
		# A jangada não anda em terra, nem passa da linha onde o mar engrossa.
		vila.jogador.global_position.z = clampf(agora.z, MAR_DE_DENTRO, MAR_DE_FORA)
		agora = vila.jogador.global_position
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
