extends Node3D
# O efeito borboleta que se vê: casas em obra, fogo, pedradas, cacos, gente que chega e o que a vila ganhou ou perdeu.
# As contas estão em regras/borboleta.gd e os textos em textos/borboleta.json.

const Borboleta = preload("res://regras/borboleta.gd")
const Convivio = preload("res://regras/convivio.gd")
const Pessoa = preload("res://vila/pessoa.tscn")
const Casa = preload("res://vila/casa.tscn")
const Aparencia = preload("res://vila/aparencia.gd")
const Materiais = preload("res://vila/materiais.gd")
const Plantas = preload("res://vila/plantas.gd")
const ObjetoSolto = preload("res://vila/objeto_solto.gd")
const Luta = preload("res://vila/luta.gd")
const Obra = preload("res://vila/obra.gd")
const Incendio = preload("res://vila/incendio.gd")
const Socorro = preload("res://vila/socorro.gd")
const Fogo = preload("res://regras/fogo.gd")

const CASA_NOVA := Vector3(13.5, 0, -28.5)  # o terreno vazio atrás da rua
const POCO_NOVO := Vector3(22.9, 0, -11.2)
const CRUZEIRO := Vector3(3.6, 0, -23.6)
const LAMPARINA := Vector3(5.4, 0.2, 16.0)
const PAVIO := 25.0  # segundos de rua até o incêndio do dia começar
const DEMORA_PARA_VARRER := 12.0
const DESISTE := 16.0  # segundos: quem não chegou até aqui ficou preso em algum canto
const PAREDE_DA_CASA := Vector3(5.0, 3.0, 4.0)
const PAREDE_DA_LOJA := Vector3(4.4, 3.0, 3.0)
const FOGO_ALCANCA := 6.5  # metros da casa: a que distância a água do balde chega

var vila: Node3D
var textos: Dictionary
var casas: Array[Node]
var obras := {}  # a chave de Partida.obras e o nó que a desenha
var fogos: Array[Node3D] = []
var correndo: Array[Dictionary] = []  # quem está levando água ou vindo varrer
var montes: Array[Dictionary] = []  # cacos no chão, à espera da vassoura
var pocos: Array[Node3D] = []
var visitantes: Node3D  # quem ou o que o acaso trouxe hoje
var zenobia: Node3D
var balde: Node3D  # cheio, na mão do médico
var pavio := PAVIO
var socorro := Socorro.new()  # as pessoas no fogo, e o doutor também


func comecar(dona: Node3D) -> void:
	vila = dona
	textos = Borboleta.textos()
	casas = vila.get_node("Casas").get_children()
	add_child(socorro)
	socorro.comecar(vila, self)
	add_to_group("borboleta")  # é assim que um objeto solto avisa onde bateu
	pocos = [vila.get_node("Poco")]
	enfeitar()
	for lugar: String in Partida.obras:
		montar_obra(lugar)
	receber_o_acaso()
	var lamparina := ObjetoSolto.new()
	lamparina.tipo = "lamparina"
	lamparina.position = LAMPARINA
	vila.get_node("Soltos").add_child(lamparina)
	vila.get_node("Mapa").so_de_perto(self)
	recolher()


# As notícias desta manhã, uma por linha.
func noticia() -> String:
	return "".join(Partida.ecos.map(func(eco: String) -> String: return "\n" + eco))


# O que quem passa na rua comenta: o que aconteceu nos últimos três dias.
func boatos() -> Array:
	return textos.boatos.keys().filter(func(o_que: String) -> bool: return Partida.aconteceu(o_que, "", 3) > 0) \
		.map(func(o_que: String) -> String: return textos.boatos[o_que])


func no_mapa() -> Array:
	var pontos := []
	if visitantes and Partida.acaso_de_hoje.get("aberto", false):
		pontos.append([visitantes.global_position, Color("ffb347")])
	for fogo in fogos:
		pontos.append([fogo.global_position, Color("ff6a1a")])
	return pontos


# A cada doente atendido a hora anda, e as obras andam com ela.
func recolher() -> void:
	var chove: bool = vila.tempo_de_hoje() == "chuva"
	for obra: Node3D in obras.values():
		obra.hora = vila.hora_de_agora()
		obra.chove = chove
	for solto in vila.get_node("Soltos").get_children():
		if solto is ObjetoSolto:
			solto.molhar(chove)


# --- O que E faz -------------------------------------------------------------

func alvos() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for lugar: String in obras:
		lista.append({"no": obras[lugar].pilha, "dica": textos.obras.dica, "acao": abrir_obra.bind(lugar), "alcance": 3.0, "cede": 0.4})
	if visitantes and visitantes.visible and Partida.acaso_de_hoje.get("aberto", false):
		lista.append({"no": visitantes, "dica": Borboleta.acaso(Partida.acaso_de_hoje.id).dica, "acao": ouvir_o_acaso, "alcance": 3.0, "cede": -1.0})
	if zenobia:
		lista.append({"no": zenobia, "dica": textos.rua.falar.format({"nome": "Zenóbia"}), "acao": func() -> void: vila.prosear(zenobia, "Zenóbia", textos.rua.zenobia)})
	for monte in montes:
		lista.append({"no": monte.no, "dica": textos.rua.varrer, "acao": varrer.bind(monte), "alcance": 1.8, "cede": 0.5})
	lista.append_array(socorro.alvos())
	if not fogos.is_empty() or socorro.queima > 0:
		for poco in pocos:
			lista.append({"no": poco, "dica": textos.rua.encher, "acao": encher, "alcance": 2.8, "cede": -1.0})
		for fogo in fogos:
			lista.append({"no": fogo, "dica": textos.rua.jogar_agua if balde else textos.rua.sem_balde, "acao": jogar_agua.bind(fogo), "alcance": FOGO_ALCANCA, "cede": -6.0 if balde else 3.0})
	return lista


func opcao(texto: String, acao: Callable, ativa := true) -> Dictionary:
	return {"texto": texto, "acao": acao, "ativa": ativa}


# --- Obras -------------------------------------------------------------------

# Onde fica cada chave de Partida.obras. Nulo se a construção não existe.
func no_de(lugar: String) -> Node3D:
	match Borboleta.tipo_de(lugar):
		"casa", "janela":
			return casas[int(lugar.get_slice(":", 1))]
		"loja":
			return vila.comercio.get_node_or_null(lugar.get_slice(":", 1))
	return null


func montar_obra(lugar: String) -> void:
	var ficha: Dictionary = Partida.obras[lugar]
	var construcao := no_de(lugar)
	if Borboleta.tipo_de(lugar) == "janela":
		quebrar_janela(construcao, ficha.get("lado", "E"))
		return
	if obras.has(lugar):
		obras[lugar].queue_free()
	var nova := Obra.new()
	var medidas := Vector2(PAREDE_DA_CASA.x, PAREDE_DA_CASA.z)
	var cor := Color("efe6d2")
	if construcao == null:  # uma casa que ainda não existia
		add_child(nova)
		nova.position = CASA_NOVA
		nova.rotation.y = PI / 2
	else:
		# Some o que se via. As paredes que seguram o corpo continuam, para ninguém atravessar a obra.
		for parte in construcao.get_children():
			if parte is VisualInstance3D or lugar.begins_with("loja"):
				parte.hide()
		construcao.add_child(nova)
		if lugar.begins_with("loja"):
			medidas = Vector2(PAREDE_DA_LOJA.x, PAREDE_DA_LOJA.z)
		else:
			cor = construcao.cor_parede
	nova.hora = vila.hora_de_agora()
	nova.chove = vila.tempo_de_hoje() == "chuva"
	var dono := Callable()
	if vila.moradas.fichas.has(ficha.quem) and Partida.vivo(ficha.quem):
		dono = vila.moradas.boneco_de.bind(ficha.quem)
	nova.montar(ficha, medidas, cor, dono, vila.jogador)
	obras[lugar] = nova
	socorro.velar(ficha, nova)


func abrir_obra(lugar: String) -> void:
	var obra: Dictionary = Partida.obras[lugar]
	var frases: Dictionary = textos.obras
	var nome: String = Borboleta.nome_da_obra(lugar, obra)
	vila.abrir_painel()
	var falta: int = Borboleta.dias_que_faltam(Partida, obra)
	var texto: String = frases.parada.format({"nome": nome})
	var opcoes: Array[Dictionary] = []
	if obra.vai:
		texto = frases.andando.format({"nome": nome, "feito": floori(obra.feito / obra.total * 10), "dias": frases.um_dia if falta == 1 else frases.dias.format({"n": falta})})
		var ja: bool = "obra:" + lugar in Partida.feito_hoje
		opcoes.append(opcao(frases.ajudou_hoje if ja else frases.ajudar, martelar.bind(lugar), not ja))
		opcoes.append(opcao(frases.doar, func() -> void:
			Borboleta.ajudar(Partida, lugar, true)
			Som.tocar("moeda")
			contar(nome, frases.doou), Partida.dinheiro >= Borboleta.DOACAO))
	else:
		opcoes.append(opcao(frases.animar.format({"chance": Partida.chance_de_convencer()}), animar.bind(lugar), not "animar:" + lugar in Partida.feito_hoje))
	opcoes.append_array(socorro.da_obra(lugar))
	opcoes.append(opcao(frases.fechar, vila.fechar_painel))
	vila.painel.mostrar(frases.titulo, texto + socorro.pista(lugar), opcoes)


# O narrador diz o fim e sobra o botão de sair.
func contar(titulo: String, texto: String) -> void:
	Som.falar("Narrador", texto)
	vila.painel.mostrar(titulo.left(1).to_upper() + titulo.substr(1), texto, [opcao(textos.obras.fechar, vila.fechar_painel)] as Array[Dictionary])


func martelar(lugar: String) -> void:
	vila.fechar_painel()
	var pilha: Node3D = obras[lugar].pilha
	await vila.agir(func() -> void:
		await vila.gestos.chegar(pilha.global_position, 1.1)
		for i in 4:
			await vila.gestos.braco(vila.jogador.boneco, "E", "chapeu", 0.22)
			await vila.gestos.braco(vila.jogador.boneco, "E", "estender", 0.1)
			Som.tocar("madeira", pilha, 1.4)
		await vila.gestos.braco(vila.jogador.boneco, "E", "solto", 0.2))
	Borboleta.ajudar(Partida, lugar, false)
	vila.noticias.text = textos.obras.martelou
	Som.falar("Narrador", textos.obras.martelou)


func animar(lugar: String) -> void:
	Partida.feito_hoje.append("animar:" + lugar)
	var foi: bool = Partida.convencer()
	if foi:
		Borboleta.recomecar(Partida, lugar)
		montar_obra(lugar)
	contar(textos.obras.titulo, textos.obras.animou if foi else textos.obras.nao_animou)


# --- Pedrada -----------------------------------------------------------------

# Chamada por vila/objeto_solto.gd quando algo arremessado bate no mundo.
func bateu_em(solto: RigidBody3D, outro: Node, onde: Vector3) -> void:
	var qual := casas.find(outro)
	if qual < 0 or qual == Borboleta.CASA_DO_BENTO or solto.tipo == "lamparina":
		return
	var id: Variant = vila.moradas.portas.find_key(outro)
	if id == null or obras.has("casa:%d" % qual):
		return
	apedrejar(id, qual, outro.to_local(onde))


func apedrejar(id: String, qual: int, ponto: Vector3) -> void:
	Partida.anotar("pedrada", id)
	var moradas: Node3D = vila.moradas
	var ficha: Dictionary = moradas.fichas[id]
	var quem := {"em_casa": moradas.em_casa(id), "briga": ficha.get("briga", false), "santo": "santo" in ficha.get("enfeites", []),
		"jeito": int(ficha.jeito), "intimidade": Partida.intimidade.get(id, 0), "pedradas": Partida.aconteceu("pedrada", id, 1)}
	var resposta := Borboleta.resposta_da_casa(quem, moradas.quando(), randf())
	var lado := janela_em(ponto)
	var janela := "janela:%d" % qual
	var quebrou: bool = lado != "" and not Partida.obras.has(janela)
	if quebrou:
		Borboleta.danificar(Partida, janela, "pedra", 1.0, id)
		Partida.obras[janela].lado = lado
		quebrar_janela(casas[qual], lado)
	Borboleta.pagar_pela_pedra(Partida, id, resposta, quebrou)
	var frases: Dictionary = textos.pedrada[resposta]
	vila.noticias.text = (textos.rua.janela + " " if quebrou else "") + frases.conta.format({"nome": ficha.apelido})
	if frases.has("fala"):
		sair_na_porta(id, frases.fala, resposta)
	vila.perigo.policiar()


# "E" ou "D" se o ponto cai numa das janelas da frente, com um palmo de folga. As medidas são de vila/casa.tscn.
static func janela_em(ponto: Vector3) -> String:
	if ponto.z < 1.7 or absf(ponto.y - 1.65) > 0.75 or absf(absf(ponto.x) - 1.6) > 0.7:
		return ""
	return "E" if ponto.x > 0 else "D"


func quebrar_janela(casa: Node3D, lado: String) -> void:
	var folha: Node3D = casa.get_node("%Janela" + lado)
	if not folha.visible:
		return
	folha.hide()
	casa.get_node("Vao" + lado).hide()
	var escuro := vila.get_node("Mapa").bloco(Vector3(0.95, 1.05, 0.03), folha.position - Vector3(0, 0, 0.01), Materiais.madeira(Color("1a1410")), false, casa) as Node3D
	# Uma tábua torta, pregada enquanto não chega a janela nova.
	var tabua: Node3D = vila.get_node("Mapa").bloco(Vector3(1.15, 0.16, 0.04), Vector3(0, 0.1, 0.04), Materiais.madeira(Color("9a7a50")), false, escuro)
	tabua.rotation.z = 0.35
	Som.tocar("quebra", folha)


# A porta abre, a pessoa diz o que pensa, e o resto depende dela.
func sair_na_porta(id: String, fala: String, resposta: String) -> void:
	var casa: Node3D = vila.moradas.casa_de(id)
	var folha: Node3D = casa.get_node("%Porta")
	var voz: String = vila.moradas.fichas[id].voz
	if folha.esta_aberta():
		return  # já está na porta
	Som.tocar("porta_abre", folha)
	folha.mover(folha.ABERTA, 0.3)
	var pessoa: Node3D = vila.moradas.boneco_de(id)
	casa.add_child(pessoa)
	pessoa.position = Vector3(0, 0, 2.3)
	vila.legenda.text = vila.textos.disse.format({"nome": vila.moradas.fichas[id].apelido, "frase": fala})
	var segundos := maxf(Som.falar(voz, fala), 2.5)
	vila.gestos.falar(pessoa)
	if resposta == "tiro":
		Som.tocar("tiro", casa)
		vila.jogador.tremer()
	elif resposta == "sai_para_brigar" and Partida.valentoes_ligados and vila.perigo.briga.adversario() == null:
		var bravo: CharacterBody3D = vila.perigo.chamar("valentao", casa.get_node("Frente").global_position, Partida.cidade)
		Aparencia.copiar(pessoa, bravo.boneco)
		vila.perigo.briga.preparar(bravo, "bravo")
		vila.perigo.briga.partir(bravo, true)
		pessoa.hide()
	await get_tree().create_timer(segundos, false).timeout
	vila.legenda.text = ""
	vila.gestos.calar(pessoa)
	pessoa.queue_free()
	Som.tocar("porta_fecha", folha)
	folha.mover(0.0)


# --- Cacos -------------------------------------------------------------------

func quebrou(cacos: Array, onde: Vector3) -> void:
	var no := Node3D.new()
	add_child(no)
	no.global_position = Vector3(onde.x, 0, onde.z)
	montes.append({"no": no, "cacos": cacos, "falta": DEMORA_PARA_VARRER})


func varrer(monte: Dictionary) -> void:
	await vila.agir(func() -> void:
		await vila.gestos.chegar(monte.no.global_position, 0.8)
		await vila.gestos.abaixar(1.0, 0.3)
		Som.tocar("folhas", monte.no, 1.3)
		await vila.gestos.esperar(0.6)
		await vila.gestos.abaixar(0.0, 0.3))
	if monte in montes:  # um vizinho pode ter sido mais rápido
		juntar(monte)
		Partida.anotar("varreu")
		vila.noticias.text = textos.rua.varreu


func juntar(monte: Dictionary) -> void:
	montes.erase(monte)
	for caco: Node in monte.cacos.filter(is_instance_valid):
		caco.queue_free()
	monte.no.queue_free()


# --- Fogo --------------------------------------------------------------------

# A lamparina quebrou. O querosene pega na casa em que bateu, no que é de madeira por perto, ou só no chão.
func derramou(onde: Vector3, em_que: Node) -> void:
	if vila.tempo_de_hoje() == "chuva":
		return
	var lugar := ""
	var qual := casas.find(em_que)
	if qual >= 0 and qual != Borboleta.CASA_DO_BENTO and qual < Borboleta.CASAS:
		lugar = "casa:%d" % qual
	elif em_que:
		for id: String in textos.obras.lojas:
			var loja: Node3D = vila.comercio.get_node_or_null(id)
			if loja and loja.is_ancestor_of(em_que):
				lugar = "loja:" + id
	if lugar != "":
		incendiar(lugar, true)
		return
	for solto in vila.get_node("Soltos").get_children():
		if solto is ObjetoSolto and solto.pega_fogo() and solto.global_position.distance_to(onde) < 1.6:
			queimar_solto(solto)
	acender(self, onde, Vector3(0.7, 0.4, 0.7), 9.0)
	vila.noticias.text = textos.rua.fogo_na_mao


func acender(pai: Node3D, onde: Vector3, tamanho: Vector3, pressa := 1.0) -> Node3D:
	var fogo := Incendio.new()
	fogo.tamanho = tamanho
	fogo.pressa = pressa
	fogo.chove = vila.tempo_de_hoje() == "chuva"
	pai.add_child(fogo)
	fogo.global_position = Vector3(onde.x, 0, onde.z)
	fogos.append(fogo)
	fogo.acabou.connect(terminou.bind(fogo))
	return fogo


func queimar_solto(solto: RigidBody3D) -> void:
	var fogo := acender(self, solto.global_position, Vector3(0.6, 0.7, 0.6), 6.0)
	fogo.acabou.connect(func() -> void:
		if not is_instance_valid(solto):
			return
		if fogo.dano >= 1:
			var cinza: Node3D = vila.get_node("Mapa").bloco(Vector3(0.8, 0.03, 0.8), Vector3(solto.global_position.x, 0.02, solto.global_position.z), Materiais.areia(Color("2a2523")), false, self)
			cinza.rotation.y = randf() * TAU
			solto.queue_free()
		else:
			solto.molhar(true))


func incendiar(lugar: String, de_proposito := false) -> Node3D:
	for outro in fogos:
		if outro.lugar == lugar:
			return outro
	var construcao := no_de(lugar)
	var dono: String = "" if lugar.begins_with("loja") or not construcao in vila.moradas.portas.values() else String(vila.moradas.portas.find_key(construcao))
	var fogo := acender(construcao, construcao.global_position, PAREDE_DA_LOJA if lugar.begins_with("loja") else PAREDE_DA_CASA)
	fogo.rotation = Vector3.ZERO
	fogo.lugar = lugar
	fogo.dono = dono
	fogo.de_proposito = de_proposito
	if de_proposito:
		Partida.anotar("ateou_fogo", dono)
	vila.noticias.text = textos.rua.fogo.format({"nome": chamar_de(lugar, dono)})
	Som.tocar("sino", null, 1.4)
	socorro.comecou(fogo)
	chamar_ajuda(fogo)
	return fogo


func chamar_de(lugar: String, dono: String) -> String:
	return Borboleta.nome_da_obra(lugar, {"quem": dono, "causa": "fogo"})


# Quantos vizinhos largam tudo para carregar água. De madrugada, quase ninguém acorda.
static func ajudantes(fama: int, periodo: String) -> int:
	return 1 if periodo == "madrugada" else 2 + fama / 34


func chamar_ajuda(fogo: Node3D) -> void:
	var livres: Array = vila.perigo.do_papel("passante").filter(func(alguem: Node3D) -> bool:
		return alguem.estado == "passear" and alguem.global_position.distance_to(fogo.global_position) < 60.0 and not ocupado(alguem))
	livres.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return a.global_position.distance_to(fogo.global_position) < b.global_position.distance_to(fogo.global_position))
	for alguem: Node3D in livres.slice(0, ajudantes(Partida.fama, vila.moradas.quando())):
		correndo.append({"quem": alguem, "fogo": fogo, "cheio": false, "tempo": 0.0})


func ocupado(alguem: Node3D) -> bool:
	return correndo.any(func(tarefa: Dictionary) -> bool: return is_same(tarefa.quem, alguem))


func poco_perto(de: Vector3) -> Node3D:
	var perto := pocos.duplicate()
	perto.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_to(de) < b.global_position.distance_to(de))
	return perto[0]


func encher() -> void:
	if balde:
		vila.noticias.text = textos.rua.balde
		return
	await vila.agir(func() -> void:
		await vila.gestos.chegar(poco_perto(vila.jogador.global_position).global_position, 1.35)
		await vila.gestos.abaixar(0.6, 0.25)
		Som.tocar("liquido")
		await vila.gestos.abaixar(0.0, 0.25))
	balde = fazer_balde()
	vila.jogador.boneco.get_node("%CotoveloD").add_child(balde)
	vila.noticias.text = textos.rua.encheu


func fazer_balde() -> Node3D:
	var novo := Node3D.new()
	novo.position = Vector3(0, -0.5, 0.05)
	for item: Array in [[0.15, 0.11, 0.24, 0.0, Color("7a5a3c")], [0.14, 0.14, 0.01, 0.11, Color("6f97a8")]]:
		var forma := CylinderMesh.new()
		forma.top_radius = item[0]
		forma.bottom_radius = item[1]
		forma.height = item[2]
		var parte := MeshInstance3D.new()
		parte.mesh = forma
		parte.position.y = item[3]
		parte.material_override = Materiais.madeira(item[4])
		novo.add_child(parte)
	return novo


func jogar_agua(fogo: Node3D) -> void:
	if balde == null:
		vila.noticias.text = textos.rua.sem_balde
		return
	await vila.agir(func() -> void:
		await vila.gestos.virar(vila.jogador.boneco, fogo.global_position)
		await vila.gestos.braco(vila.jogador.boneco, "D", "exibir", 0.18)
		espirrar(vila.jogador.global_position + Vector3.UP * 1.2, fogo.global_position)
		await vila.gestos.braco(vila.jogador.boneco, "D", "solto", 0.25))
	balde.queue_free()
	balde = null
	if is_instance_valid(fogo) and not fogo.apagado:
		fogo.baldes += 1
		fogo.molhar(Incendio.BALDE)


# Gotas numa parábola, uma vez só.
func espirrar(de: Vector3, ate: Vector3) -> void:
	var agua := CPUParticles3D.new()
	var gota := SphereMesh.new()
	gota.radius = 0.04
	gota.height = 0.1
	gota.radial_segments = 6
	gota.rings = 3
	gota.material = vila.ceu.tinta(Color(0.75, 0.87, 0.95, 0.6))
	agua.mesh = gota
	agua.amount = 40
	agua.lifetime = 0.9
	agua.one_shot = true
	agua.explosiveness = 0.9
	agua.direction = ((ate - de) * Vector3(1, 0, 1)).normalized() + Vector3.UP * 0.5
	agua.spread = 14.0
	agua.initial_velocity_min = 5.0
	agua.initial_velocity_max = 8.0
	add_child(agua)
	agua.global_position = de
	agua.finished.connect(agua.queue_free)


# O fogo acabou: por água, por chuva ou porque não havia mais o que queimar.
func terminou(fogo: Node3D) -> void:
	fogos.erase(fogo)
	if fogo.lugar == "":
		return
	var nome := {"nome": chamar_de(fogo.lugar, fogo.dono)}
	socorro.acertar(fogo)  # se quem morava aqui morreu, o dono já é outro
	if fogo.dono != "" and not fogo.de_proposito:
		if fogo.baldes > 0:
			Partida.anotar("apagou_fogo", fogo.dono)
		elif fogo.visto:
			Partida.anotar("ignorou_fogo", fogo.dono)
	if fogo.lugar == "casa:%d" % Partida.acaso_de_hoje.get("casa", -1):
		Partida.acaso_de_hoje.erase("casa")
	var frase: String = textos.rua.apagou if fogo.baldes > 0 else textos.rua.apagou_sozinho
	if fogo.dano >= Borboleta.PERDEU_TUDO:
		frase = textos.rua.perdeu.format(nome)
	elif fogo.dano >= Borboleta.SO_CHAMUSCOU:
		frase += " " + textos.rua.queimou.format(nome)
	else:
		frase += " " + textos.rua.chamuscou
	if Borboleta.danificar(Partida, fogo.lugar, "fogo", fogo.dano, fogo.dono):
		montar_obra(fogo.lugar)
	vila.noticias.text = frase + socorro.terminou(fogo)
	vila.moradas.recolher()
	socorro.arrumar()
	vila.comercio.recolher()


# As paredes escurecem em cinco passos, e no meio do caminho cai o telhado.
func escurecer_parede(fogo: Node3D) -> void:
	var casa := no_de(fogo.lugar)
	if fogo.lugar.begins_with("loja") or obras.has(fogo.lugar):
		return
	casa.get_node("%Parede").material_override = Materiais.cal(casa.cor_parede.lerp(Color("1c1715"), snappedf(fogo.dano, 0.2)))
	casa.get_node("%Telhado").visible = fogo.dano < 0.5


# O médico foi dormir. O que estava aceso queima mais um pouco, e a rua apaga o resto.
func fim_do_dia() -> void:
	for fogo: Node3D in fogos.duplicate():
		if fogo.lugar != "":
			fogo.dano = clampf(fogo.dano + 0.45 * fogo.forca, 0.0, 1.0)
			fogo.apagar()
	if Partida.acaso_de_hoje.has("casa"):  # o dia inteiro longe da vila
		var lugar := "casa:%d" % Partida.acaso_de_hoje.casa
		var dono: String = Borboleta.dono_da(Partida, int(Partida.acaso_de_hoje.casa))
		Borboleta.danificar(Partida, lugar, "fogo", 0.4, dono)
		if dono != "" and vila.moradas.fichas.has(dono):
			var ficha: Dictionary = vila.moradas.fichas[dono]
			Fogo.anotar(Partida, lugar, Fogo.causa(Fogo.pesos(ficha.get("enfeites", []), ficha.get("cachaca", false), "tarde", vila.tempo_de_hoje()), Partida.acaso.randf()), socorro.moradores(lugar, dono))
			Fogo.fechar(Partida, lugar, 0.4)
		Partida.recados.append(textos.rua.longe.format({"nome": chamar_de(lugar, dono)}))
		Partida.acaso_de_hoje.erase("casa")


# --- A cada quadro -----------------------------------------------------------

func _process(delta: float) -> void:
	if vila == null:
		return
	if visitantes:
		visitantes.visible = not vila.cena.tocando and not vila.tiroteio.ligado
	if vila.conversando or vila.cena.tocando or vila.tiroteio.ligado:
		return
	if Partida.acaso_de_hoje.has("casa") and Partida.cidade == 0 and esta_por_perto() and fogos.is_empty():
		pavio -= delta
		if pavio <= 0:
			incendiar("casa:%d" % Partida.acaso_de_hoje.casa)
	for fogo: Node3D in fogos.duplicate():
		fogo.arder(delta)
		if fogo.lugar != "" and not fogo.apagado:
			fogo.visto = fogo.visto or vila.distancia(fogo) < 35.0 and vila.jogador.global_position.x < 60
			escurecer_parede(fogo)
	socorro.passo(delta)
	for monte: Dictionary in montes.duplicate():
		esperar_vassoura(monte, delta)
	for tarefa: Dictionary in correndo.duplicate():
		levar(tarefa, delta)


# Na rua, ou de visita na casa que vai pegar fogo. No meio de uma briga na sala, o fogo espera.
func esta_por_perto() -> bool:
	return vila.jogador.global_position.x < 60 or vila.moradas.brigao == null and vila.moradas.dentro != "" \
		and Borboleta.lugar_de(vila.moradas.dentro, Partida) == "casa:%d" % Partida.acaso_de_hoje.casa


# Quem está passando mais perto vem varrer, sem ninguém pedir.
func esperar_vassoura(monte: Dictionary, delta: float) -> void:
	monte.falta -= delta
	if monte.falta > 0 or monte.has("vem"):
		return
	monte.vem = true
	var perto: Array = vila.perigo.do_papel("passante").filter(func(alguem: Node3D) -> bool:
		return alguem.estado == "passear" and alguem.global_position.distance_to(monte.no.global_position) < 40.0 and not ocupado(alguem))
	if perto.is_empty():
		juntar(monte)
		return
	perto.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return a.global_position.distance_to(monte.no.global_position) < b.global_position.distance_to(monte.no.global_position))
	correndo.append({"quem": perto[0], "monte": monte, "tempo": 0.0})


# Um passante com uma tarefa: correr até lá, fazer e, se for água, voltar ao poço.
func levar(tarefa: Dictionary, delta: float) -> void:
	var alguem: Variant = tarefa.quem
	var acabou: bool = tarefa.monte not in montes if tarefa.has("monte") else not is_instance_valid(tarefa.fogo) or tarefa.fogo.apagado
	if not is_instance_valid(alguem) or alguem.estado == "caido" or alguem.papel != "passante" or acabou and not tarefa.has("varrendo"):
		dispensar(tarefa)
		return
	if tarefa.has("varrendo"):
		return
	tarefa.tempo += delta
	var meta: Node3D = tarefa.monte.no if tarefa.has("monte") else tarefa.fogo
	if tarefa.has("fogo") and not tarefa.cheio:
		meta = poco_perto(alguem.global_position)
	var alcance := 1.4 if tarefa.has("monte") else 2.2 if meta in pocos else 5.0
	var longe: float = Vector2(alguem.global_position.x - meta.global_position.x, alguem.global_position.z - meta.global_position.z).length()
	if longe > alcance and tarefa.tempo < DESISTE:
		alguem.estado = "fugir"  # é o único estado em que um passante corre
		alguem.falta = 2.0
		alguem.destino = meta.global_position
		return
	tarefa.tempo = 0.0
	if tarefa.has("monte"):
		passar_vassoura(tarefa)
	elif tarefa.cheio:
		espirrar(alguem.global_position + Vector3.UP * 1.2, meta.global_position)
		tarefa.cheio = false
		tarefa.fogo.molhar(Incendio.BALDE / 3)
	else:
		tarefa.cheio = true
		Som.tocar("liquido", alguem, 1.0, -8.0)


func passar_vassoura(tarefa: Dictionary) -> void:
	tarefa.varrendo = true
	var alguem: Node3D = tarefa.quem
	alguem.estado = "conversa"  # para onde está
	Luta.empunhar(alguem.boneco, "cacete")
	var gesto: Tween = Luta.comecar(alguem.boneco, 1)
	for i in 4:
		Luta.ir(gesto, alguem.boneco, {"e": [Vector3(-34, 24, 20), -20.0], "d": [Vector3(-40, 10, 10), -40.0], "t": 22.0, "c": 0.3}, 0.3)
		Luta.ir(gesto, alguem.boneco, {"e": [Vector3(-34, -24, -10), -20.0], "d": [Vector3(-40, -10, -4), -40.0], "t": -22.0, "c": 0.3}, 0.3)
		gesto.tween_callback(func() -> void: Som.tocar("folhas", alguem, 1.2, -8.0))
	await gesto.finished
	if tarefa.monte in montes:
		juntar(tarefa.monte)
		vila.noticias.text = textos.rua.varreram.format({"nome": "Uma vizinha" if alguem.boneco.usa_saia else "Um vizinho"})
	dispensar(tarefa)


func dispensar(tarefa: Dictionary) -> void:
	correndo.erase(tarefa)
	if is_instance_valid(tarefa.quem) and tarefa.quem.papel == "passante" and tarefa.quem.estado in ["fugir", "conversa"]:
		if tarefa.has("varrendo"):
			Luta.empunhar(tarefa.quem.boneco, "")
			Luta.soltar(tarefa.quem.boneco)
		tarefa.quem.estado = "passear"
		tarefa.quem.destino = Vector3.INF


# --- O acaso do dia ----------------------------------------------------------

func receber_o_acaso() -> void:
	var caso := Borboleta.acaso(Partida.acaso_de_hoje.get("id", ""))
	if not caso.has("lugar"):
		return
	visitantes = Node3D.new()
	add_child(visitantes)
	visitantes.position = Vector3(caso.lugar[0], 0, caso.lugar[1])
	var i := 0
	for quem: Dictionary in caso.get("gente", []):
		var alguem := Pessoa.instantiate()
		alguem.scale = Vector3.ONE * float(quem.get("escala", 1.0))
		visitantes.add_child(alguem)
		var veste: Dictionary = quem.veste.duplicate()
		for peca: String in veste:
			if peca.begins_with("cor_"):
				veste[peca] = Color(veste[peca])
		Aparencia.vestir(alguem, quem.nome, veste)
		alguem.position = Vector3(0.85 * i - 0.4, 0, 0.3 * i)
		# Quem está à esquerda da rua olha para a direita, e os dois de uma briga se encaram.
		alguem.rotation.y = -signf(caso.lugar[0]) * PI / 2 if caso.id != "cerca" else PI / 2 - PI * i
		alguem.ficar_na_rua()
		i += 1
	match caso.get("objeto", ""):
		"boi":
			visitantes.add_child(fazer_boi())
		"carta":
			vila.get_node("Mapa").bloco(Vector3(0.3, 0.02, 0.2), Vector3(0, 0.02, 0), Materiais.cal(Color("f4ecd4")), false, visitantes).rotation.y = 0.5
		"caixa":
			var mapa: Node3D = vila.get_node("Mapa")
			var madeira := Materiais.madeira(Color("5a3a26"))
			mapa.bloco(Vector3(0.45, 0.4, 0.35), Vector3(0, 1.1, 0.9), madeira, false, visitantes)
			for x: float in [-0.14, 0.14]:
				mapa.bloco(Vector3(0.05, 0.92, 0.05), Vector3(x, 0.46, 0.9), madeira, false, visitantes)


# Cada parte: o raio, o comprimento, o lugar e quantos graus deita.
func fazer_boi() -> Node3D:
	var boi := Node3D.new()
	var couro := Materiais.pele(Color("d9cbb4"))
	var escuro := Materiais.pele(Color("5a4636"))
	for item: Array in [[0.4, 1.75, Vector3(0, 1.05, 0), 90.0, couro], [0.24, 0.62, Vector3(0, 1.42, 0.45), 90.0, couro], [0.21, 0.7, Vector3(0, 1.22, 0.95), 60.0, couro],
			[0.17, 0.52, Vector3(0, 1.22, 1.32), 125.0, couro], [0.11, 0.24, Vector3(0, 1.08, 1.5), 125.0, escuro], [0.03, 0.8, Vector3(0, 0.9, -0.88), 8.0, escuro]]:
		pedaco(boi, item[0], item[1], item[2], item[4]).rotation_degrees.x = item[3]
	for lado: float in [-1.0, 1.0]:
		for z: float in [-0.58, 0.55]:
			pedaco(boi, 0.09, 0.85, Vector3(0.22 * lado, 0.42, z), couro)
			pedaco(boi, 0.095, 0.2, Vector3(0.22 * lado, 0.1, z), escuro)
		pedaco(boi, 0.035, 0.4, Vector3(0.26 * lado, 1.5, 1.18), escuro).rotation_degrees.z = -42 * lado
		pedaco(boi, 0.05, 0.26, Vector3(0.24 * lado, 1.3, 1.14), couro).rotation_degrees.z = 75 * lado
	return boi


func pedaco(onde: Node3D, raio: float, comprido: float, lugar: Vector3, tinta: Material) -> MeshInstance3D:
	var forma := CapsuleMesh.new()
	forma.radius = raio
	forma.height = comprido
	forma.radial_segments = 14
	forma.rings = 4
	var novo := MeshInstance3D.new()
	novo.mesh = forma
	novo.position = lugar
	novo.material_override = tinta
	onde.add_child(novo)
	return novo


func ouvir_o_acaso() -> void:
	var caso := Borboleta.acaso(Partida.acaso_de_hoje.id)
	vila.abrir_painel()
	var opcoes: Array[Dictionary] = []
	for resposta: Dictionary in caso.respostas:
		var preco: int = -int(resposta.get("efeito", {}).get("dinheiro", 0))
		opcoes.append(opcao(resposta.texto, responder.bind(caso, resposta), Partida.dinheiro >= preco))
	opcoes.append(opcao(textos.obras.fechar, vila.fechar_painel))
	Som.falar(voz_do(caso), caso.texto)
	vila.painel.mostrar(caso.titulo, caso.texto, opcoes)


static func voz_do(caso: Dictionary) -> String:
	return caso.gente[0].get("voz", caso.gente[0].nome) if caso.has("gente") else "Narrador"


func responder(caso: Dictionary, resposta: Dictionary) -> void:
	Borboleta.responder(Partida, resposta)
	if resposta.get("efeito", {}).has("dinheiro"):
		Som.tocar("moeda")
	Som.falar(voz_do(caso), resposta.fim)
	vila.painel.mostrar(caso.titulo, resposta.fim, [opcao(textos.obras.fechar, vila.fechar_painel)] as Array[Dictionary])
	if caso.has("objeto") and not caso.has("gente"):
		visitantes.queue_free()  # a carta foi para a mão, e o boi foi embora
		visitantes = null


# --- O que a vila ganhou -----------------------------------------------------

func enfeitar() -> void:
	var mapa: Node3D = vila.get_node("Mapa")
	var madeira := Materiais.madeira(Color("6b4a30"))
	if "poco_novo" in Partida.mudancas:
		var poco: Node3D = vila.get_node("Poco").duplicate()
		poco.name = "PocoNovo"
		add_child(poco)
		poco.position = POCO_NOVO
		pocos.append(poco)
	if "casa_nova" in Partida.mudancas:
		morar(madeira)
	if "horta" in Partida.mudancas:
		var chico: Node3D = casas[11]
		var canteiro := Vector3(-1.7, 0, 3.0)
		mapa.bloco(Vector3(2.0, 0.14, 1.1), canteiro + Vector3(0, 0.07, 0), Materiais.areia(Color("6a4630")), false, chico)
		var pe: Mesh = Plantas.especie("erva", 0).corpo
		plantar(chico, pe, mapa.caatinga.casca, range(10).map(func(i: int) -> Transform3D:
			return Transform3D(Basis(Vector3.UP, i * 2.4) * Basis.from_scale(Vector3.ONE * (0.55 + 0.05 * (i % 3))), canteiro + Vector3(-0.8 + 0.4 * (i % 5), 0.12, -0.25 + 0.5 * (i / 5)))))
	if "escola" in Partida.mudancas:
		var luzia: Node3D = casas[15]
		for i in 3:
			mapa.bloco(Vector3(1.3, 0.09, 0.3), Vector3(2.0, 0.36, 3.6 + 0.65 * i), madeira, false, luzia)
			mapa.bloco(Vector3(0.09, 0.34, 0.26), Vector3(2.0, 0.17, 3.6 + 0.65 * i), madeira, false, luzia)
		mapa.bloco(Vector3(1.2, 0.8, 0.05), Vector3(2.0, 1.35, 2.7), Materiais.madeira(Color("22302a")), false, luzia)
		mapa.bloco(Vector3(0.08, 1.0, 0.08), Vector3(2.0, 0.5, 2.68), madeira, false, luzia)
		escrever("doutor", luzia, Vector3(2.0, 1.4, 2.74), 40, Color("e8e4d8"))
		for i in 2:
			var crianca := Pessoa.instantiate()
			crianca.scale = Vector3.ONE * 0.68
			luzia.add_child(crianca)
			Aparencia.vestir(crianca, "aluno %d" % i, {"usa_saia": i == 0, "idade": "jovem", "barba": "limpa", "pe": "descalco", "usa_chapeu": false}, 60 + i)
			crianca.position = Vector3(1.2 + 1.7 * i, 0, 3.9 + 0.5 * i)
			crianca.rotation.y = PI
			crianca.ficar_na_rua()
	if "ex_votos" in Partida.mudancas:
		mapa.bloco(Vector3(0.14, 2.4, 0.14), CRUZEIRO + Vector3(0, 1.2, 0), madeira, true, self)
		mapa.bloco(Vector3(1.2, 0.12, 0.12), CRUZEIRO + Vector3(0, 1.85, 0), madeira, false, self)
		var cores: Array[Color] = [Color("c0392b"), Color("e3b23c"), Color("2f6f8f"), Color("f0e4c8"), Color("4f7a45")]
		for i in mini(Partida.aconteceu("curou"), 10):
			mapa.bloco(Vector3(0.05, 0.5 + 0.08 * (i % 3), 0.02), CRUZEIRO + Vector3(-0.5 + 0.11 * (i * 3 % 10), 1.55, 0.08), Materiais.pano(cores[i % 5]), false, self)
	if "parede_riscada" in Partida.mudancas:
		escrever("XARLATÃO", vila.get_node("Consultorio"), Vector3(0, 2.42, 2.06), 84, Color("2a2422")).rotation.z = 0.05


# A casa dos retirantes, com gente na frente.
func morar(madeira: Material) -> void:
	var nova := Casa.instantiate()
	nova.cor_parede = Color("e6c9a0")
	nova.cor_detalhe = Color("6a7f4a")
	nova.name = "CasaDosRetirantes"
	vila.get_node("Casas").add_child(nova)  # entra no fim da lista: os números das outras não mudam
	nova.position = CASA_NOVA
	nova.rotation.y = PI / 2
	vila.get_node("Mapa").bloco(Vector3(1.3, 0.1, 0.35), Vector3(-1.6, 0.42, 2.4), madeira, false, nova)
	vila.get_node("Mapa").so_de_perto(nova)
	zenobia = Pessoa.instantiate()
	nova.add_child(zenobia)
	var veste: Dictionary = Borboleta.acaso("retirantes").gente[0].veste.duplicate()
	veste.merge({"cor_roupa": Color(veste.cor_roupa), "cor_calca": Color(veste.cor_calca)}, true)
	Aparencia.vestir(zenobia, "Zenóbia", veste)
	zenobia.position = Vector3(1.4, 0, 2.9)
	zenobia.ficar_na_rua()


func plantar(onde: Node3D, forma: Mesh, material: Material, lugares: Array) -> void:
	var muitas := MultiMesh.new()
	muitas.transform_format = MultiMesh.TRANSFORM_3D
	muitas.mesh = forma
	muitas.instance_count = lugares.size()
	for i in lugares.size():
		muitas.set_instance_transform(i, lugares[i])
	var no := MultiMeshInstance3D.new()
	no.multimesh = muitas
	no.material_override = material
	no.visibility_range_end = 60.0
	onde.add_child(no)


func escrever(texto: String, onde: Node3D, lugar: Vector3, tamanho: int, cor: Color) -> Label3D:
	var letra := Label3D.new()
	letra.text = texto
	letra.font_size = tamanho
	letra.pixel_size = 0.006
	letra.outline_size = 0
	letra.modulate = cor
	letra.position = lugar
	letra.visibility_range_end = 60.0
	onde.add_child(letra)
	return letra
