extends Node3D
# A rua viva: quem passa, a polícia, quem quer vingança e quem virou devoto.
# As contas ficam em Partida. Aqui fica quem aparece e o que acontece no encontro.

const Gente = preload("res://vila/gente.gd")
const Cidades = preload("res://regras/cidades.gd")
const Tempo = preload("res://regras/tempo.gd")
const Trilha = preload("res://regras/trilha.gd")
const Aparencia = preload("res://vila/aparencia.gd")
const PASSANTES := {0: 9, 1: 5, 2: 5, 3: 5, 4: 9}
# O número do primeiro vizinho de cada cidade. Os das duas últimas começam em 40, porque
# entre 19 e 39 o sorteio repete o tom de pele de gente que já mora nas outras.
const PRIMEIRO := {0: 0, 1: 9, 2: 14, 3: 40, 4: 45}
const DORME := 95.0  # metros: quem está mais longe que isto para, e poupa o celular
# Quanto da vila sobrou depois da bexiga.
const SOBROU := {"peste_ferida": 0.67, "peste_morta": 0.34}

var vila: Node3D
var textos: Dictionary
var rua: Node3D  # o nó Gente, onde todos ficam
var frases_da_rua: Array = []
var briga := preload("res://vila/briga.gd").new()
var acasos := preload("res://vila/acasos.gd").new()
var roda := preload("res://vila/roda.gd").new()
var sina := preload("res://vila/sina.gd").new()
var escolha := preload("res://vila/escolha.gd").new()
var encerrado := false  # preso ou caído: nada mais acontece hoje

@onready var estrelas: Label = %Estrelas
@onready var aviso: Label = %Aviso


func comecar(dona: Node3D) -> void:
	vila = dona
	rua = vila.get_node("Gente")
	textos = JSON.parse_string(FileAccess.get_file_as_string("res://textos/perigo.json"))
	add_child(briga)
	escolha.vila = vila
	vila.get_node("Interface").add_child(escolha)
	vila.get_node("Interface").move_child(escolha, 1)  # atrás dos painéis e do menu
	briga.comecar(vila, textos)
	add_child(acasos)
	acasos.comecar(vila, briga)
	add_child(roda)
	roda.comecar(vila)
	add_child(sina)
	sina.comecar(vila, briga)
	# O que a rua comenta depende da fama e do tempo que faz.
	var humor: String = vila.faixa(Partida.fama, 40, 60)
	frases_da_rua = vila.textos.passantes[humor] + vila.textos.passantes.get(vila.tempo_de_hoje(), []) + vila.borboleta.boatos()
	if Partida.e_visita():  # quem passa na rua e quem quer vingança vêm do aparelho do dono: rede/vultos.gd
		policiar()
		return
	for i in Cidades.LISTA.size():
		var pontos := caminhos(i)
		pontos.shuffle()  # cada um começa num ponto só seu, para ninguém nascer dentro de ninguém
		for n in passantes(i):
			var alguem := chamar("passante", pontos[n], i)
			# Cada número é sempre a mesma pessoa: amanhã ela muda de roupa, mas não de rosto nem de voz.
			var numero: int = PRIMEIRO[i] + n
			alguem.vestir(Aparencia.sortear(numero, Partida.dia))
			alguem.voz = "passante %s %d" % ["mulher" if alguem.boneco.usa_saia else "homem", numero % 3 + 1]
			alguem.falta = randf_range(0.0, 4.0)
			alguem.frases = frases_da_rua
	for nome in Partida.fieis:
		var devoto := chamar("devoto", vila.jogador.global_position + Vector3(randf_range(-3, 3), 0, 3), Partida.cidade)
		devoto.quem = nome
		devoto.vestir(Aparencia.uniforme("devoto", hash(nome)))
	for nome in Partida.inimigos:
		var capanga := chamar("capanga", centro() + Vector3(randf_range(-2, 2), 0, -21), Partida.cidade)
		capanga.quem = nome
		capanga.vestir(Aparencia.uniforme("capanga", hash(nome)))
		capanga.golpeou.connect(sofrer)
		capanga.empunhar("cacete")
		briga.preparar(capanga, "frio" if hash(nome) % 2 else "bravo")
	policiar()


func centro() -> Vector3:
	return Cidades.LISTA[Partida.cidade].centro


func caminhos(i: int) -> Array[Vector3]:
	var pontos: Array[Vector3] = []
	for z: float in [12.0, 6.0, -0.8, -7.0, -13.0, -21.0]:
		for x: float in [-2.2, 2.2]:
			pontos.append(Cidades.LISTA[i].centro + Vector3(x, 0, z))
	if i == 0:
		for lado: float in [-1.0, 1.0]:
			for z: float in [-0.8, 14.5]:
				for x: float in [8.0, 13.5, 19.5]:
					pontos.append(Vector3(x * lado, 0, z))
			for z: float in [6.0, -8.0, -16.0, -23.0]:
				pontos.append(Vector3(19.5 * lado, 0, z))
	return pontos


func chamar(papel: String, lugar: Vector3, cidade: int) -> CharacterBody3D:
	var novo := Gente.new()
	novo.papel = papel
	novo.medico = vila.jogador
	novo.caminhos = caminhos(cidade)
	rua.add_child(novo)
	vila.get_node("Mapa").so_de_perto(novo)
	novo.global_position = lugar
	novo.foi_atingido.connect(atingir)
	return novo


# Põe na rua um soldado para cada nível de procurado, e tira os que sobram.
func policiar() -> void:
	var soldados := do_papel("soldado")
	var precisa: int = [0, 1, 2, 4][Partida.procurado()]
	for i in range(soldados.size(), precisa):
		var soldado := chamar("soldado", centro() + Vector3(-3 + 2 * i, 0, -22), Partida.cidade)
		soldado.vestir(Aparencia.uniforme("soldado", 40 + i))
		soldado.prendeu.connect(encontrar_soldado.bind(soldado))
	for i in range(precisa, soldados.size()):
		soldados[i].queue_free()


func do_papel(papel: String) -> Array:
	return rua.get_children().filter(func(alguem: Node) -> bool:
		return alguem.papel == papel and not alguem.is_queued_for_deletion())


func perseguido() -> bool:
	return rua.get_children().any(func(alguem: Node) -> bool:
		if alguem.papel == "soldado":
			return alguem.estado == "perseguir"
		return alguem.papel in alguem.LUTADORES and alguem.estado != "caido" and (alguem.contra_o_medico() or alguem.papel == "capanga") and alguem.ate_o_medico().length() < 12.0)


# Quem passa em outra cidade não é visto por ninguém. Só volta a andar quando o médico chega perto.
func adormecer() -> void:
	for alguem: Node3D in rua.get_children():
		if alguem.papel == "passante":
			var longe: bool = alguem.global_position.distance_to(vila.jogador.global_position) > DORME \
				and not Rede.vultos.alguem_perto(alguem.global_position)
			alguem.process_mode = PROCESS_MODE_DISABLED if longe else PROCESS_MODE_INHERIT


func _process(_delta: float) -> void:
	if vila == null or encerrado:
		return
	if Engine.get_process_frames() % 30 == 0:
		adormecer()
	var nivel: int = Partida.procurado()
	estrelas.visible = nivel > 0
	estrelas.text = "★".repeat(nivel) + "☆".repeat(3 - nivel)
	if vila.cena.tocando or vila.tiroteio.ligado:
		return
	Som.musica(Trilha.do_momento({
		"consulta": vila.lugar_da_consulta.get_child_count() > 0,
		"perseguido": perseguido(),
		"em_casa": vila.jogador.global_position.x > 60,
		"forro": vila.forro.ligado,
		"roda": roda.perto,
		"noite": Tempo.de_noite(vila.ceu.hora_certa),
		"tempo": vila.ceu.tempo,
		"cidade": Partida.cidade}))


# --- Golpes ------------------------------------------------------------------

# O médico levou um golpe.
func sofrer(dano: int, quem: Node = null) -> void:
	# Numa conversa ou consulta o médico não pode se defender, então ninguém bate.
	if encerrado or vila.conversando or vila.jogador.global_position.x > 60:
		return
	dano = briga.defender(dano, quem)
	if dano == 0:
		return
	Partida.levar_golpe(dano)
	vila.jogador.tremer()
	if Partida.vida == 0:
		cair_ou_levantar(quem)


# Quase sempre, zero é o fim do dia. Às vezes, sem explicação, ele levanta.
# Se quem derrubou foi pago para matar, é o fim da vida.
func cair_ou_levantar(quem: Node = null) -> void:
	if Partida.dado.randf() >= Partida.chance_de_levantar():
		if is_instance_valid(quem) and quem.has_meta("mata"):
			sina.morrer(quem.get_meta("mata"))
			return
		briga.perder()
		encerrar("caiu")
		return
	Partida.vida = 40
	Som.tocar("sino", null, 1.5)
	vila.noticias.text = textos.levantou
	vila.ceu.clarao = 1.5
	for alguem in rua.get_children():
		alguem.segurar(4.0)
		if alguem.papel in alguem.LUTADORES:
			alguem.ficar_tonto(4.0)  # até o capanga para, com medo


# O médico acertou alguém, com a mão ou com um objeto.
func atingir(quem: Node) -> void:
	if quem.papel in ["passante", "visita", "devoto"]:
		Partida.agredir()
		vila.noticias.text = textos.agrediu
		if quem.papel == "passante" and Partida.valentoes_ligados and not quem.caiu.is_connected(vai_revidar):
			quem.caiu.connect(vai_revidar.bind(quem), CONNECT_ONE_SHOT)
	elif quem.papel == "bebado":
		acasos.apanhou(quem)
	elif quem.papel == "soldado":
		Partida.levantar_suspeita(20)
	for outro in rua.get_children():
		if outro != quem and outro.global_position.distance_to(quem.global_position) < 10.0:
			outro.assustar()
	policiar()


# Metade engole o soco. A outra metade levanta e devolve.
func vai_revidar(quem: Node) -> void:
	if randf() < 0.5:
		return
	quem.falta = 2.0
	while is_inside_tree() and is_instance_valid(quem) and quem.estado == "caido":
		await get_tree().process_frame
	# O dia virou enquanto ele estava no chão: a vila já saiu da tela.
	if is_inside_tree() and is_instance_valid(quem) and quem.papel == "passante" and briga.adversario() == null and not encerrado:
		briga.revidar(quem)


# Para quem vende armas: Nicolau, o ferreiro.
func abrir_arsenal(titulo: String, fala: String, voltar: Callable) -> void:
	briga.abrir_arsenal(titulo, fala, voltar)


func encerrar(como: String) -> void:
	if encerrado:
		return
	encerrado = true
	vila.conversando = true
	vila.jogador.ativo = false
	if como != "preso":
		vila.jogador.cair()
	Som.musica("")
	Som.tocar("sino")
	if textos.has(como):
		aviso.text = textos[como].titulo
		%Explicacao.text = textos[como].texto
	%Encerramento.show()
	%Encerramento.modulate.a = 0.0
	var entra := create_tween()
	entra.tween_property(%Encerramento, "modulate:a", 1.0, 0.8)
	if como == "morto":
		return  # daqui em diante quem cuida é vila/sina.gd
	# "false": com o menu aberto o relógio também para. Senão, o dia novo começaria parado.
	await get_tree().create_timer(4.5, false).timeout
	match como:
		"caiu":
			Partida.apanhou()
		"preso":
			Partida.foi_preso()
		"bebeu":
			Partida.apagou()
	Partida.guardar()
	get_tree().reload_current_scene()


# --- Encontros: ninguém é só um inimigo, sempre dá para conversar -------------

func encontrar_soldado(soldado: Node) -> void:
	if vila.conversando or encerrado:
		return
	abordar(soldado)


# O que a tecla E faria com esta pessoa agora, ou "" se nada.
func dica(alguem: Node) -> String:
	if alguem.papel == "ladrao":
		return acasos.textos.roubo.agarrar if alguem.levou > 0 and alguem.ate_o_medico().length() < 2.0 else ""
	if not escolha.opcoes.is_empty() or alguem.alheia:
		return ""  # já há uma pergunta na tela, ou a briga é dos outros
	if alguem.brigando:
		return vila.textos.abordar.na_briga
	if alguem.papel == "bebado":
		return acasos.textos.abordar_bebado.format({"nome": alguem.get_meta("nome")})
	return vila.textos.abordar[alguem.papel]


func abordar(alguem: Node) -> void:
	if alguem.papel == "ladrao":
		acasos.pegar(alguem)
		return
	if alguem.papel == "bebado" and not alguem.brigando:
		acasos.beber_com(alguem)
		return
	if alguem.papel in alguem.LUTADORES:
		briga.encarar(alguem)
		return
	var volta: String = "passear"
	alguem.estado = "conversa"
	vila.abrir_painel()
	await vila.gestos.aproximar(alguem.boneco)
	vila.gestos.falar(alguem.boneco)
	var cena: Dictionary = textos.encontros[alguem.papel]
	var ficha: Dictionary = vila.ficha_de(alguem.quem)
	var nome: String = ficha.get("nome", alguem.quem if alguem.quem != "" else cena.nome)
	var fala: String = (cena.fala_pijama if Partida.de_pijama and cena.has("fala_pijama") else cena.fala).format({"nome": nome})
	Som.falar(alguem.papel, fala)
	var opcoes: Array[Dictionary] = []
	for resposta: Dictionary in cena.respostas:
		var custo: int = resposta.get("custo", 0)
		var texto: String = resposta.texto
		if resposta.get("convencer", false):
			texto += "     (convencer: %d%%)" % Partida.chance_de_convencer()
		var ja_pediu: bool = pedido(alguem, resposta) in Partida.feito_hoje
		if ja_pediu:
			texto += "     (só amanhã)"
		opcoes.append({"texto": texto, "ativa": Partida.dinheiro >= custo and not ja_pediu,
			"acao": responder.bind(alguem, resposta, nome, volta)})
	vila.painel.mostrar(nome, fala, opcoes)


# O nome do que só se pede uma vez por dia a cada devoto.
func pedido(alguem: Node, resposta: Dictionary) -> String:
	return "pedido: %s: %s" % [alguem.quem, resposta.texto]


func responder(alguem: Node, resposta: Dictionary, nome: String, volta: String) -> void:
	var deu_certo: bool = not resposta.get("convencer", false) or Partida.convencer()
	var resultado: Dictionary = resposta if deu_certo else resposta.falha
	if resposta.get("uma_vez", false):
		Partida.feito_hoje.append(pedido(alguem, resposta))
	Partida.resolver_encontro(resultado, alguem.quem)
	if int(resultado.get("dinheiro", 0)) != 0:
		Som.tocar("moeda")
	Som.falar(alguem.papel, resultado.fim)
	var fechar := func() -> void:
		vila.fechar_painel()
		vila.gestos.calar(alguem.boneco)
		alguem.estado = volta
		alguem.destino = Vector3.INF
		match resultado.get("depois", ""):
			"preso":
				encerrar("preso")
			"some":
				alguem.queue_free()
			"foge":
				# O médico ganha alguns segundos de vantagem.
				alguem.segurar(3.0)
				alguem.estado = "perseguir" if alguem.papel == "soldado" else volta
		policiar()
	var opcoes: Array[Dictionary] = [{"texto": textos.seguir, "acao": fechar}]
	vila.painel.mostrar(nome, resultado.fim.format({"nome": nome}), opcoes)


# A praça de Olho d'Água mostra quem falta.
func passantes(qual: int) -> int:
	for marca: String in SOBROU:
		if qual == 0 and marca in Partida.marcas:
			return roundi(PASSANTES[0] * SOBROU[marca])
	if qual == 0:
		return roundi(PASSANTES[0] * Partida.Politica.muda("povo", 1.0, Partida))
	return PASSANTES[qual]
