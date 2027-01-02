extends Node3D
# As missões secundárias em cena: quem espera na rua, o painel da conversa, a carta, quem anda junto,
# quem é seguido, a emboscada e o que aparece no canto da tela.
# As contas estão em regras/missoes.gd, o segredo em regras/segredo.gd e os textos em textos/missoes.json.

const Regras = preload("res://regras/missoes.gd")
const Companheiro = preload("res://vila/companheiro.gd")
const Pessoa = preload("res://vila/pessoa.tscn")
const Aparencia = preload("res://vila/aparencia.gd")
const Materiais = preload("res://vila/materiais.gd")
const Letreiro = preload("res://vila/letreiro.gd")
const Andancas = preload("res://regras/andancas.gd")
const Cidades = preload("res://regras/cidades.gd")
const CORES := {"estranho": Color("ffd23f"), "pedido": Color("8fe0ff"), "trama": Color("ff9a5c"), "rival": Color("c9a0ff"), "segredo": Color("ff7a7a")}
const CHEGOU := 3.5  # metros: a que distância do fim do caminho a pessoa já está entregue
const LONGE_DA_BRIGA := 36.0
const NA_TELA := 3  # quantas missões cabem no canto

var vila: Node3D
var tudo: Dictionary
var textos: Dictionary
var fichas := {}  # o id de cada missão e ela inteira
var cenas := {}  # o id de cada missão na rua agora e o que ela pôs lá
var espera := 0.0
var placar := Label.new()
var ultima_luta := Vector3.ZERO  # onde caiu o último homem da emboscada


func comecar(dona: Node3D) -> void:
	vila = dona
	tudo = JSON.parse_string(FileAccess.get_file_as_string("res://textos/missoes.json"))
	textos = tudo.textos
	for missao: Dictionary in tudo.missoes:
		fichas[missao.id] = missao
	montar_placar()
	amanhecer()
	arrumar()


func montar_placar() -> void:
	placar.name = "Missoes"
	placar.theme_type_variation = vila.objetivo.theme_type_variation
	placar.add_theme_font_size_override("font_size", 17)
	placar.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	placar.add_theme_constant_override("outline_size", 6)
	placar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	placar.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	placar.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	placar.offset_left = -420
	placar.offset_right = -104  # as folhas de ervas, tônicos e doses ficam na beirada
	placar.offset_top = 196
	placar.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vila.get_node("Interface").add_child(placar)
	vila.get_node("Interface").move_child(placar, 0)  # atrás dos painéis


# --- O dia muda --------------------------------------------------------------

# O que esperou o bastante anda. O que tinha hora marcada e ficou para trás falha.
func amanhecer() -> void:
	for id: String in Partida.missoes.keys():
		if not fichas.has(id):
			continue  # uma missão que saiu do jogo numa versão nova
		var estado: Dictionary = Partida.missoes[id]
		if estado.passo == "" or not fichas[id].passos.has(estado.passo):
			continue
		var passo: Dictionary = fichas[id].passos[estado.passo]
		if Regras.esperou(passo, estado, Partida.dia):
			avancar(id, passo.vai)
		elif passo.has("prazo") and Partida.dia > int(estado.dia):
			avancar(id, passo.falhou)
		elif estado.get("lutou", false):  # caiu no meio da emboscada, e o dia acabou ali
			avancar(id, passo.perdeu)


func retrato() -> Dictionary:
	return Regras.retrato(Partida, vila.moradas.quando(), vila.ceu.tempo)


# Muda de passo e resolve, na hora, os passos que só decidem o caminho.
func avancar(id: String, para: String, como := "") -> void:
	limpar(id)
	Regras.ir_para(Partida, id, para, como)
	if para == "":
		return
	var passo: Dictionary = fichas[id].passos[para]
	if passo.tipo == "desvio":
		avancar(id, passo.sim if Regras.pode(passo.quando, retrato()) else passo.nao)
	elif passo.has("aviso"):
		vila.noticias.text += "\n" + passo.aviso


# --- Quem está na rua agora --------------------------------------------------

func _process(delta: float) -> void:
	if vila == null:
		return
	visible = not vila.cena.tocando and not vila.tiroteio.ligado and not entre_paredes()
	placar.visible = visible and not vila.conversando
	if not visible or vila.conversando or vila.perigo.encerrado:
		congelar(true)
		return
	congelar(false)
	espera -= delta
	if espera <= 0.0:
		espera = 0.5  # duas vezes por segundo basta, e poupa o celular
		arrumar()
	for id: String in cenas.keys():
		vigiar(id, delta)
	escrever_placar()


func entre_paredes() -> bool:
	return vila.jogador.global_position.x > 60


# Durante uma conversa ou dentro de casa, ninguém desta parte do jogo sai andando, e os sinais somem.
func congelar(sim: bool) -> void:
	for cena: Dictionary in cenas.values():
		for alguem: Node in cena.gente:
			if is_instance_valid(alguem) and alguem is CharacterBody3D:
				alguem.set_physics_process(not sim)
			elif is_instance_valid(alguem) and alguem.has_meta("letra"):
				alguem.visible = not sim  # de perto, a letra taparia o rosto de quem fala
			elif is_instance_valid(alguem) and alguem is Marker3D:
				alguem.get_child(0).visible = not sim


# Põe na rua as missões em andamento e as ofertas do dia, e tira o que já não vale.
func arrumar() -> void:
	if vila.cena.tocando:
		return
	var agora := retrato()
	var devem := {}
	for id: String in Partida.missoes:
		if fichas.has(id) and Regras.andando(Partida.missoes, id):
			devem[id] = Partida.missoes[id].passo
	for missao: Dictionary in Regras.ofertas(tudo.missoes, agora):
		if not "missao:" + missao.id in Partida.feito_hoje:
			devem[missao.id] = Regras.COMECO
	for id: String in cenas.keys():
		# Quem já está na rua não some porque a hora mudou: espera o médico sair de perto.
		if devem.get(id, "") != cenas[id].passo and not (cenas[id].oferta and not Partida.missoes.has(id) and not "missao:" + id in Partida.feito_hoje and perto_de(cenas[id])):
			limpar(id)
	for id: String in devem:
		if not cenas.has(id):
			var passo: Dictionary = fichas[id].passos[devem[id]]
			if (not passo.has("periodo") or agora.periodo in passo.periodo) and da_para_achar(passo):
				montar(id, devem[id], passo)


# Uma letra numa porta onde ninguém atende só engana. Quem está no forró ou viajando fica para outra hora.
func da_para_achar(passo: Dictionary) -> bool:
	if not passo.has("com") or passo.has("gente") or not vila.moradas.fichas.has(passo.com):
		return true
	return lugar_do_morador(passo.com).name != "Frente" or vila.moradas.em_casa(passo.com)


func perto_de(cena: Dictionary) -> bool:
	return cena.alvo and is_instance_valid(cena.alvo) and vila.distancia(cena.alvo) < 12.0


func ponto(lugar: Array) -> Vector3:
	return Vector3(lugar[0], 0, lugar[1])


func montar(id: String, nome: String, passo: Dictionary) -> void:
	var cena := {"passo": nome, "ficha": passo, "gente": [], "alvo": null, "oferta": not Regras.andando(Partida.missoes, id),
		"tempo": float(passo.get("prazo", 0)), "rachadura": 0.0, "achou": {}, "lutando": false}
	if passo.tipo == "emboscada" and cena.oferta and vila.forro.ligado:
		return  # no meio da festa ninguém ataca
	cenas[id] = cena
	match passo.tipo:
		"conversa":
			cena.alvo = por_pessoa(id, cena, passo.com)
			for i in passo.get("roda", []).size():  # quem veio ver fica em meia-lua, atrás
				var volta: float = PI * (0.12 + 0.76 * i / (passo.roda.size() - 1))
				boneco_novo(cena, passo.roda[i], cena.alvo.global_position + Vector3(cos(volta) * 3.4, 0, -sin(volta) * 2.6), {})
		"jogo":
			cena.alvo = vila.passatempos.rivais[passo.jogo]  # o rival de sempre, onde ele já está
			letreiro(cena, id, cena.alvo, false)
		"conduzir":
			var junto := por_andarilho(cena, passo.leva, vila.jogador.global_position + lado_livre())
			if passo.has("com"):
				cena.alvo = por_pessoa(id, cena, passo.com)
			else:
				cena.alvo = marca_no_chao(cena, ponto(passo.ate))
			cena.junto = junto
		"seguir":
			var rota: Array[Vector3] = []
			for lugar: Array in passo.rota:
				rota.append(ponto(lugar))
			var andarilho := por_andarilho(cena, passo.quem, rota[0])
			andarilho.rota = rota
			andarilho.set_physics_process(false)
			andarilho.chegou.connect(ouvir_escondido.bind(id))
			andarilho.desconfiou.connect(foi_visto.bind(id))
			andarilho.perdeu_de_vista.connect(limpar.bind(id))  # volta ao começo da rota
			cena.alvo = andarilho
		"procurar":
			var lugares: Array = passo.lugares
			if passo.get("onde_lutou", false):
				var la: Vector3 = ultima_luta if ultima_luta != Vector3.ZERO else vila.jogador.global_position
				lugares = [[la.x, la.z]]
			# O lugar certo sai de uma conta, e não de um sorteio: sair e voltar não muda a resposta.
			cena.certo = Regras.sorte(id, Partida.dia) % lugares.size()
			cena.lugares = []
			for lugar: Array in lugares:
				cena.lugares.append(marca_no_chao(cena, ponto(lugar)))
			cena.alvo = cena.lugares[0]


# Ao lado do médico, do lado que não tem parede.
func lado_livre() -> Vector3:
	var espaco: PhysicsDirectSpaceState3D = vila.jogador.get_world_3d().direct_space_state
	var daqui: Vector3 = vila.jogador.global_position + Vector3.UP
	for i in 8:
		var para := Vector3(1.4, 0, 0).rotated(Vector3.UP, TAU * i / 8)
		if espaco.intersect_ray(PhysicsRayQueryParameters3D.create(daqui, daqui + para * 1.5, 1)).is_empty():
			return para
	return Vector3.ZERO


# Quem mora na vila é procurado onde está: na rua ou na porta de casa. Os outros ganham um boneco.
func por_pessoa(id: String, cena: Dictionary, quem: String) -> Node3D:
	if vila.moradas.fichas.has(quem) and not cena.ficha.has("gente"):
		var no := lugar_do_morador(quem)
		letreiro(cena, id, no, no == vila.moradas.casa_de(quem).get_node("Frente"))
		return no
	var ficha := ficha_de(quem, cena.ficha)
	var boneco := boneco_novo(cena, quem, ponto(ficha.lugar), ficha)
	letreiro(cena, id, boneco, false)
	return boneco


func ficha_de(quem: String, passo := {}) -> Dictionary:
	if passo.has("gente"):
		return passo.gente
	if passo.has("jogo"):
		return {"nome": vila.passatempos.textos.lugares[passo.jogo].rival}
	if tudo.gente.has(quem):
		return tudo.gente[quem]
	return {"nome": vila.moradas.fichas[quem].nome}


func nome_de(quem: String, passo := {}) -> String:
	return ficha_de(quem, passo).nome


func lugar_do_morador(quem: String) -> Node3D:
	var na_rua: Node3D = vila.moradas.na_rua(quem)
	if na_rua and na_rua.is_visible_in_tree() and na_rua.global_position.x < 60:
		return na_rua
	return vila.moradas.casa_de(quem).get_node("Frente")


func vestir(boneco: Node3D, quem: String, ficha: Dictionary) -> void:
	if ficha.has("como") and vila.moradas.fichas.has(ficha.como) or ficha.is_empty():
		var id: String = ficha.get("como", quem)
		var modelo: Node3D = vila.moradas.na_rua(id)
		if modelo:
			Aparencia.copiar(modelo, boneco)
		else:
			Aparencia.vestir(boneco, vila.moradas.fichas[id].nome, vila.moradas.fichas[id].get("fixo", {}))
	else:
		Aparencia.vestir(boneco, ficha.get("como", ficha.nome), ficha.get("veste", {}))


func boneco_novo(cena: Dictionary, quem: String, lugar: Vector3, ficha: Dictionary) -> Node3D:
	var novo := Pessoa.instantiate()
	add_child(novo)
	novo.position = lugar
	vestir(novo, quem, ficha)
	novo.ficar_na_rua()
	# Olha para o meio da rua, que é de onde o médico vem.
	novo.rotation.y = atan2(-lugar.x, 0.01) if absf(lugar.x) > 1.0 else 0.0
	vila.get_node("Mapa").so_de_perto(novo)
	cena.gente.append(novo)
	return novo


# Alguém anda com o médico, ou é seguido por ele: não é hora de trocar de personagem.
func leva_alguem() -> bool:
	return get_children().any(func(quem: Node) -> bool: return quem is Companheiro and not quem.acabou)


func por_andarilho(cena: Dictionary, quem: String, lugar: Vector3) -> CharacterBody3D:
	var novo := Companheiro.new()
	novo.medico = vila.jogador
	novo.nome_dele = nome_de(quem)
	add_child(novo)
	novo.global_position = lugar
	vestir(novo.boneco, quem, {} if vila.moradas.fichas.has(quem) else ficha_de(quem))
	vila.get_node("Mapa").so_de_perto(novo)
	cena.gente.append(novo)
	return novo


func marca_no_chao(cena: Dictionary, lugar: Vector3) -> Node3D:
	var marca := Marker3D.new()
	add_child(marca)
	marca.position = lugar
	var seta := texto_no_ar("▼", Color("8fe0ff"), 150)
	seta.position.y = 1.7
	marca.add_child(seta)
	cena.gente.append(marca)
	return marca


func texto_no_ar(texto: String, cor: Color, tamanho: int) -> Label3D:
	var letra := Label3D.new()
	letra.text = texto
	letra.font_size = tamanho
	letra.pixel_size = 0.005
	letra.modulate = cor
	letra.outline_size = tamanho / 6
	letra.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	return letra


# A letra é a inicial de quem espera. Disco vazado é história para começar; cheio, uma já começada.
func letreiro(cena: Dictionary, id: String, onde: Node3D, na_porta: bool) -> void:
	var letra := Letreiro.criar(nome_de(cena.ficha.com, cena.ficha), CORES[fichas[id].tipo], not cena.oferta)
	add_child(letra)
	letra.global_position = onde.global_position + Vector3.UP * (2.9 if na_porta else 2.35)
	cena.letra = letra
	cena.gente.append(letra)


func limpar(id: String) -> void:
	if not cenas.has(id):
		return
	for alguem: Node in cenas[id].gente:
		if is_instance_valid(alguem):
			alguem.queue_free()
	for homem: Variant in cenas[id].get("homens", []):
		if is_instance_valid(homem) and not homem.is_queued_for_deletion():
			homem.queue_free()
	cenas.erase(id)


# --- Vigiar o que pode dar errado --------------------------------------------

func vigiar(id: String, delta: float) -> void:
	if not cenas.has(id):
		return
	var cena: Dictionary = cenas[id]
	var passo: Dictionary = cena.ficha
	if passo.has("com") and not passo.has("gente") and vila.moradas.fichas.has(passo.com):
		var onde := lugar_do_morador(passo.com)
		cena.alvo = onde
		cena.letra.global_position = onde.global_position + Vector3.UP * (2.9 if onde.name == "Frente" else 2.35)
	if cena.oferta and passo.tipo != "emboscada":
		return
	if passo.has("prazo"):
		cena.tempo -= delta
		if cena.tempo <= 0.0:
			falhar(id)
			return
	if passo.get("fragil", false):
		var chao := Vector2(vila.jogador.velocity.x, vila.jogador.velocity.z)
		cena.rachadura = Regras.rachar(cena.rachadura, chao.length(), delta)
		if cena.rachadura >= 1.0:
			Som.tocar("vidro")
			vila.jogador.tremer()
			falhar(id)
			return
	match passo.tipo:
		"conduzir":
			var metros: float = cena.junto.global_position.distance_to(cena.alvo.global_position)
			if metros < CHEGOU and vila.distancia(cena.alvo) < CHEGOU:
				abrir(id)
		"seguir":
			# Ele só sai quando o médico está por perto, para ninguém perder o começo.
			cena.saiu = cena.get("saiu", false) or vila.distancia(cena.alvo) < 20.0
			if not cena.saiu:
				cena.alvo.set_physics_process(false)
		"emboscada":
			vigiar_emboscada(id, cena)
		"juntar":
			if Andancas.tem(Partida, passo.pede):
				avancar(id, passo.vai)
				Som.tocar("folhas")
				vila.noticias.text += "\n" + fichas[id].passos[passo.vai].objetivo


func falhar(id: String) -> void:
	var proximo: String = cenas[id].ficha.falhou
	avancar(id, proximo)
	vila.noticias.text = fichas[id].passos[proximo].objetivo


func foi_visto(id: String) -> void:
	Som.tocar("latido", cenas[id].alvo)
	falhar(id)


# Chegaram. O médico escuta de onde está, e quem falava nem percebe.
func ouvir_escondido(id: String) -> void:
	abrir(id)


# --- Emboscada ---------------------------------------------------------------

func vigiar_emboscada(id: String, cena: Dictionary) -> void:
	if not cena.lutando:
		# Espera o médico estar na rua, a pé e fora de confusão.
		cena.tempo += get_process_delta_time()
		if cena.tempo < 4.0 or vila.jogador.cavalo or vila.perigo.perseguido() or vila.cena.espera_na_rua():
			return
		atacar(id, cena)
		return
	var de_pe := 0
	var perto := false
	for homem: Variant in cena.homens:
		if not is_instance_valid(homem) or homem.is_queued_for_deletion() or homem in cena.caidos:
			continue
		if homem.estado in ["caido", "rendido"]:
			cena.caidos.append(homem)
			ultima_luta = homem.global_position
			homem.set_physics_process(false)  # este não se levanta para a segunda volta
			continue
		de_pe += 1
		perto = perto or homem.ate_o_medico().length() < LONGE_DA_BRIGA
	if de_pe == 0:
		terminar_luta(id, "venceu")
	elif not perto:
		terminar_luta(id, "fugiu")


func atacar(id: String, cena: Dictionary) -> void:
	if cena.oferta:
		Regras.ir_para(Partida, id, cena.passo)
		cena.oferta = false
	Partida.missoes[id].lutou = true
	cena.lutando = true
	cena.homens = []
	cena.caidos = []
	var costas: Vector3 = -vila.jogador.boneco.global_basis.z.normalized()
	for i in int(cena.ficha.quantos):
		var homem: CharacterBody3D = vila.perigo.chamar("capanga", vila.jogador.global_position + costas * 9.0 + Vector3(1.6 * i, 0, 0), Partida.cidade)
		homem.quem = cena.ficha.de
		homem.vestir(Aparencia.uniforme("capanga", hash(id) + i))
		homem.golpeou.connect(vila.perigo.sofrer)
		homem.empunhar("cacete")
		homem.falta = 1.5
		cena.homens.append(homem)
	vila.noticias.text = cena.ficha.grito
	Som.tocar("latido")


func terminar_luta(id: String, como: String) -> void:
	var proximo: String = cenas[id].ficha[como]
	# Quem caiu vai embora sozinho; limpar() só tira o que ainda está na lista.
	for homem: Variant in cenas[id].homens:
		if is_instance_valid(homem) and not homem.is_queued_for_deletion():
			homem.set_physics_process(false)
			get_tree().create_timer(3.0).timeout.connect(func() -> void:
				if is_instance_valid(homem):
					homem.queue_free())
	cenas[id].homens = []
	avancar(id, proximo, "" if proximo else como)
	vila.noticias.text = textos[como]


# --- O que E faz -------------------------------------------------------------

func alvos() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	if not visible:
		return lista
	for id: String in cenas:
		var cena: Dictionary = cenas[id]
		var passo: Dictionary = cena.ficha
		if not is_instance_valid(cena.alvo):
			continue  # saiu do trabalho agora mesmo: vigiar() acha onde a pessoa está
		match passo.tipo:
			"conversa", "jogo":
				lista.append({"no": cena.alvo, "dica": passo.get("dica", textos.falar.format({"nome": nome_de(passo.com, passo)})),
					"acao": abrir.bind(id), "alcance": 1.8 if cena.alvo.name == "Frente" else 2.6, "cede": -0.7})
			"procurar":
				for i in cena.lugares.size():
					if not cena.achou.has(i):
						lista.append({"no": cena.lugares[i], "dica": passo.get("dica", textos.procurar), "acao": procurar.bind(id, i), "alcance": 2.0, "cede": -0.7})
	return lista


func procurar(id: String, qual: int) -> void:
	var cena: Dictionary = cenas[id]
	cena.achou[qual] = true
	await vila.agir(func() -> void:
		await vila.gestos.abaixar(1.0, 0.5)
		Som.tocar(cena.ficha.get("som", "folhas"))
		await vila.gestos.esperar(0.5)
		await vila.gestos.abaixar(0.0, 0.4))
	if qual == cena.certo:
		abrir(id)
	else:
		cena.lugares[qual].hide()
		vila.noticias.text = textos.nada_aqui


# --- A conversa --------------------------------------------------------------

func opcao(texto: String, acao: Callable, ativa := true) -> Dictionary:
	return {"texto": texto, "acao": acao, "ativa": ativa}


# Quem fala neste passo. Vazio é o narrador: o médico só vê ou escuta.
func quem_fala(passo: Dictionary) -> String:
	return "" if passo.tipo in ["procurar", "seguir"] else passo.get("chega", passo.get("com", ""))


func voz(passo: Dictionary) -> String:
	var quem := quem_fala(passo)
	if quem == "":
		return "Narrador"
	return vila.moradas.fichas[quem].voz if vila.moradas.fichas.has(quem) else nome_de(quem, passo)


func abrir(id: String) -> void:
	if not cenas.has(id) or vila.conversando:
		return
	var cena: Dictionary = cenas[id]
	var passo: Dictionary = cena.ficha
	var na_porta: bool = cena.alvo.name == "Frente"
	if na_porta and not vila.moradas.em_casa(passo.com):
		vila.noticias.text = textos.ausente
		return
	vila.abrir_painel()
	if passo.has("som") and passo.tipo == "conversa":
		Som.tocar(passo.som)
	if na_porta:
		await vila.moradas.abrir_a_porta(passo.com)
	elif passo.tipo in ["conversa", "conduzir", "jogo"]:
		var com_quem: Node3D = cena.junto.boneco if passo.has("chega") else cena.alvo
		if passo.tipo == "conduzir" and cena.junto.na_garupa and vila.jogador.cavalo:
			vila.jogador.apear()
			cena.junto.descer()
		await vila.moradas.chegar_perto(com_quem)
		vila.gestos.falar(com_quem)
	else:
		vila.gestos.enquadrar(vila.jogador.global_position, cena.alvo.global_position + Vector3(0.1, 0, -1.0))
	Som.falar(voz(passo), passo.fala)
	if passo.has("carta"):
		mostrar(id, passo.fala, [opcao(textos.seguir, ler_carta.bind(id))])
	elif passo.has("rodadas"):
		mostrar(id, passo.fala, [opcao(textos.seguir, rodada.bind(id, 0, 0))])
	elif passo.tipo == "jogo":
		mostrar(id, passo.fala, [opcao(passo.comecar, disputar.bind(id)), opcao(textos.voltar, adiar.bind(id))])
	else:
		mostrar(id, passo.fala, respostas(id))


# Um passatempo de rua que vale a missão. O resultado, 1, 0 ou -1, escolhe o fim como os pontos de uma carta.
func disputar(id: String) -> void:
	var passo: Dictionary = cenas[id].ficha
	var fim: int = await vila.passatempos.abrir_tela(passo.jogo, nome_de(passo.com, passo), passo.get("a_mais", 0.0))
	concluir(id, Regras.resultado(passo.resultados, fim))


func mostrar(id: String, texto: String, opcoes: Array, titulo := "") -> void:
	var lista: Array[Dictionary] = []
	lista.assign(opcoes)
	var passo: Dictionary = cenas[id].ficha
	if titulo == "":
		titulo = nome_de(quem_fala(passo), passo) if quem_fala(passo) else String(fichas[id].titulo)
	vila.painel.mostrar(titulo, texto, lista)


func ler_carta(id: String) -> void:
	Som.tocar("folhas")
	mostrar(id, cenas[id].ficha.carta, respostas(id), fichas[id].titulo)


func respostas(id: String) -> Array:
	var passo: Dictionary = cenas[id].ficha
	var quem: String = passo.get("com", "")
	var opcoes := []
	for resposta: Dictionary in passo.respostas:
		if resposta.has("se") and not resposta.se in Partida.marcas:
			continue  # quem não viveu aquilo nem fica sabendo que havia outro caminho
		var texto: String = resposta.texto
		if resposta.has("falha"):
			texto += "     (%s: %d%%)" % [textos.jeitos[resposta.jeito], chance(resposta.jeito, quem)]
		elif int(resposta.get("dinheiro", 0)) < 0:
			texto += "     (%d moedas)" % -int(resposta.dinheiro)
		opcoes.append(opcao(texto, responder.bind(id, resposta), Regras.pode_escolher(Partida, resposta)))
	# Dá para sair do meio de qualquer conversa e voltar depois, menos das que acontecem só uma vez.
	if passo.tipo == "conversa":
		opcoes.append(opcao(textos.depois if cenas[id].oferta else textos.voltar, adiar.bind(id)))
	return opcoes


# A afinidade tem a sua própria conta para cada jeito de falar. Sem ela, vale a de regras/missoes.gd.
func chance(jeito: String, quem: String) -> int:
	if Partida.has_method("chance_do_jeito"):
		return Partida.chance_do_jeito(jeito, quem)
	return Regras.chance(jeito, Partida, quem)


func tentar(jeito: String, quem: String) -> bool:
	if Partida.has_method("tentar_jeito"):
		return Partida.tentar_jeito(jeito, quem)
	var numero := Regras.chance(jeito, Partida, quem)
	Partida.praticar("oratoria", Partida.PONTOS_POR_USO)
	return Partida.dado.randf() * 100 < numero


func responder(id: String, resposta: Dictionary) -> void:
	var valeu := resposta
	if resposta.has("falha") and not tentar(resposta.jeito, cenas[id].ficha.get("com", "")):
		valeu = resposta.falha
	concluir(id, valeu)


# Aplica, mostra o fim da escolha e, no botão, segue para o próximo passo.
func concluir(id: String, valeu: Dictionary) -> void:
	Regras.aplicar(Partida, valeu)
	if valeu.has("acaba") and Partida.has_method("anotar"):  # o registro de acontecimentos, quando o jogo tem um
		if valeu.acaba == "recusou":
			Partida.anotar("recusou", id)
		elif int(valeu.get("honra", 0)) > 0:
			Partida.anotar("ajudou", id)
	if int(valeu.get("dinheiro", 0)) != 0:
		Som.tocar("moeda")
	if int(valeu.get("vida", 0)) < 0:
		Som.tocar("golpe")
	Som.falar(voz(cenas[id].ficha), valeu.fim)
	mostrar(id, valeu.fim, [opcao(textos.seguir, despedir.bind(id, valeu))])


func adiar(id: String) -> void:
	despedir(id, {"fica": true})


func despedir(id: String, valeu: Dictionary) -> void:
	if not vila.painel.visible or not cenas.has(id):
		return  # segundo toque no mesmo botão
	var cena: Dictionary = cenas[id]
	var de_quem: String = cena.ficha.get("com", "") if cena.alvo.name == "Frente" else ""
	vila.fechar_painel()
	if de_quem != "":
		vila.moradas.fechar_a_porta(de_quem)
	if valeu.has("vai"):
		avancar(id, valeu.vai)
	elif valeu.has("acaba"):
		avancar(id, "", valeu.acaba)
	elif cena.oferta:
		Partida.feito_hoje.append("missao:" + id)
		limpar(id)
	arrumar()
	vila.perigo.policiar()


# --- Escrever cartas e responder versos --------------------------------------

func rodada(id: String, qual: int, pontos: int) -> void:
	var passo: Dictionary = cenas[id].ficha
	if qual == passo.rodadas.size():
		concluir(id, Regras.resultado(passo.resultados, pontos))
		return
	var pede: Dictionary = passo.rodadas[qual]
	Som.falar(voz(passo), pede.pede)
	var linhas: Array = pede.linhas.map(func(linha: Dictionary) -> Dictionary:
		return opcao(linha.texto, rodada.bind(id, qual + 1, pontos + int(linha.pontos))))
	mostrar(id, pede.pede, linhas)


# --- O que se vê na tela -----------------------------------------------------

# Uma linha por missão em andamento. O menu mostra todas; o canto da tela, as primeiras.
func diario() -> Array[String]:
	var linhas: Array[String] = []
	for id: String in Partida.missoes:
		if fichas.has(id) and Regras.andando(Partida.missoes, id):
			linhas.append("%s: %s" % [fichas[id].titulo, fichas[id].passos[Partida.missoes[id].passo].get("objetivo", "")])
	return linhas


func para_o_menu() -> String:
	var linhas := diario()
	return "" if linhas.is_empty() else "\n\n" + textos.diario + "\n" + "\n".join(linhas)


func escrever_placar() -> void:
	var linhas: Array[String] = []
	var ativas := 0
	for id: String in Partida.missoes:
		if not fichas.has(id) or not Regras.andando(Partida.missoes, id):
			continue
		var passo: Dictionary = fichas[id].passos[Partida.missoes[id].passo]
		if passo.tipo == "esperar":
			continue  # não há o que fazer hoje: fica só no menu
		ativas += 1
		if linhas.size() < NA_TELA:
			linhas.append(passo.get("objetivo", fichas[id].titulo) + detalhes(id, passo))
	if ativas > NA_TELA:
		linhas.append(textos.mais.format({"quantas": ativas - NA_TELA}))
	placar.text = "\n\n".join(linhas)


func detalhes(id: String, passo: Dictionary) -> String:
	if not cenas.has(id):
		if not da_para_achar(passo):
			return "\n(" + textos.fora + ")"
		return "\n(%s)" % " ou ".join(passo.periodo.map(func(parte: String) -> String: return textos.periodos[parte])) if passo.has("periodo") else ""
	var cena: Dictionary = cenas[id]
	var partes: Array[String] = []
	if cena.alvo and is_instance_valid(cena.alvo) and passo.tipo != "procurar":
		partes.append(textos.metros.format({"metros": roundi(vila.distancia(cena.alvo))}))
	if passo.has("prazo"):
		partes.append(textos.tempo.format({"falta": ceili(cena.tempo)}))
	if passo.get("fragil", false):
		partes.append(textos.rachadura.format({"quanto": roundi(cena.rachadura * 100)}))
	if passo.tipo == "juntar":
		for colecao: String in passo.pede:
			if passo.pede[colecao] is float:
				partes.append(textos.juntou.format({"tem": Andancas.quantos(Partida, colecao), "total": int(passo.pede[colecao])}))
	if passo.tipo == "seguir":
		partes.append(textos.desconfia.format({"quanto": roundi(cena.alvo.desconfianca * 100)}))
	if passo.tipo == "conduzir" and cena.junto.perdido():
		partes.append(textos.longe.format({"nome": cena.junto.nome_dele}))
	return "\n" + "   ".join(partes) if partes else ""


# O mapa pergunta: onde está cada uma, a cor, a letra e se ela já começou. Começada, fica presa na borda.
func no_mapa() -> Array[Dictionary]:
	var pontos: Array[Dictionary] = []
	for id: String in cenas:
		var cena: Dictionary = cenas[id]
		var marcas: Array = [cena.alvo]
		if cena.ficha.tipo == "procurar":
			marcas = range(cena.lugares.size()).filter(func(i: int) -> bool: return not cena.achou.has(i)).map(func(i: int) -> Node3D: return cena.lugares[i])
		for no: Variant in marcas:
			if is_instance_valid(no):
				pontos.append({"lugar": no.global_position, "cor": CORES[fichas[id].tipo], "letra": letra_de(cena.ficha), "prende": not cena.oferta})
	return pontos


# A inicial de quem se procura ou segue. Numa busca não há ninguém: fica o "!".
func letra_de(passo: Dictionary) -> String:
	for papel: String in ["com", "quem"]:
		if passo.has(papel):
			return Letreiro.inicial(nome_de(passo[papel], passo))
	return "!"
