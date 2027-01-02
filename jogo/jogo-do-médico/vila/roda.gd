extends Node3D
# A roda de capoeira no largo: Mestre Aniceto ensina, um canta e toca berimbau, e a roda responde.
# A aula é um jogo de verdade: ele ataca, o médico esquiva e responde na brecha. Nada para a rua.
# As contas estão em regras/capoeira.gd, os golpes do médico em vila/briga.gd e as frases em textos/capoeira.json.

const Regras = preload("res://regras/capoeira.gd")
const Luta = preload("res://vila/luta.gd")
const Pessoa = preload("res://vila/pessoa.tscn")
const Aparencia = preload("res://vila/aparencia.gd")
const Materiais = preload("res://vila/materiais.gd")
const LUGAR := Vector3(-5, 0, 25)
const Trilha = preload("res://regras/trilha.gd")
const VOLUME := 4.0  # decibéis a mais que a trilha
const CALA := 11.0  # metros: daqui para dentro a trilha da vila se cala. O médico chega à vila a 13
const VOLTA := 13.0  # e daqui para fora ela volta. A folga evita um liga e desliga na beirada
const PAUSA := 2.5  # segundos entre uma música e outra: dá tempo de virar o berimbau
const LE := 9.0  # e daqui para dentro a letra aparece
const PERTO := 2.7  # metros: daqui para dentro o pé dele alcança, e o do médico também
const SAIU := 6.5
const AVISO := 0.62  # segundos entre ele armar o golpe e o golpe chegar
const BRECHA := 1.9  # e quanto ele espera pela resposta

var vila: Node3D
var textos: Dictionary
var mestre: Node3D
var tocador: Node3D
var musica: Dictionary  # a ficha da que está tocando, em textos/capoeira.json
var modo := ""  # "olhar" ou "jogar"
var no_ar := false  # a roda está tocando, mesmo na pausa entre duas músicas
var silencio := 0.0  # segundos até a próxima música
var letra := ""  # o verso que esta roda pôs na tela
var perto := false  # o médico está onde se ouve a roda
var palmas: Array[Node3D] = []
var ligada := false  # há uma aula, ou um jogo, acontecendo
var ensinando := -1  # o número do golpe que ele está pedindo
var esperando := false  # a brecha está aberta
var respondeu := false
var lado := false
var ginga := 0.0
var olha := 0.0  # segundos até conferir de novo se é hora de roda
var som := AudioStreamPlayer3D.new()


func comecar(dona: Node3D) -> void:
	vila = dona
	textos = JSON.parse_string(FileAccess.get_file_as_string("res://textos/capoeira.json"))
	mestre = vila.cultura.boneco(LUGAR, "Mestre Aniceto", "")
	tocador = gente(Vector3(0.2, 0, -2.6), 906, "e0d6bf")
	tocador.add_child(berimbau())
	por_braco(tocador, "E", Vector3(-62, 0, 14), -58)
	por_braco(tocador, "D", Vector3(-46, 0, -6), -78)
	for lugar: Vector3 in [Vector3(-2.7, 0, -0.6), Vector3(2.7, 0, -0.9)]:
		var quem := gente(lugar, 914 if lugar.x < 0 else 925, "b9ad92" if lugar.x < 0 else "b5533f")
		palmas.append(quem)
	som.bus = "Forro"  # obedece ao volume da Música e abaixa quando alguém fala
	som.volume_db = VOLUME
	som.max_db = VOLUME + 3.0
	som.unit_size = 5.0
	som.max_distance = 26.0
	som.position = LUGAR + Vector3(0.2, 1.2, -2.6)
	add_child(som)
	som.finished.connect(func() -> void: silencio = PAUSA)
	mudar("olhar")
	abrir_ou_fechar()
	if som.playing and Partida.capoeira == 0 and Partida.dia > 1 and not "roda" in Partida.marcas:
		vila.noticias.text += "\n" + textos.chamado


func gente(lugar: Vector3, semente: int, cor: String) -> Node3D:
	var novo: Node3D = vila.cultura.boneco(LUGAR + lugar, "", "")
	Aparencia.por(novo, Aparencia.sortear(semente, 0, {"idade": "adulto", "bengala": false, "postura": 0.0, "cor_roupa": cor}))
	novo.posando = true
	novo.rotation.y = atan2(-lugar.x, -lugar.z)
	return novo


func por_braco(quem: Node3D, qual: String, ombro: Vector3, cotovelo: float) -> void:
	quem.get_node("%Braco" + qual).rotation_degrees = ombro
	quem.get_node("%Cotovelo" + qual).rotation_degrees.x = cotovelo


# Um pau vergado, um arame esticado e uma cabaça. As sete peças viram uma malha só: um desenho em vez de sete.
func berimbau() -> MeshInstance3D:
	var junta := SurfaceTool.new()
	junta.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ponto := func(t: float) -> Vector3: return Vector3(0, lerpf(-0.62, 0.72, t), 0.16 * sin(PI * t))
	for i in 7:
		var de: Vector3 = ponto.call(i / 6.0) if i < 6 else ponto.call(0.0)
		var ate: Vector3 = ponto.call((i + 1) / 6.0) if i < 6 else ponto.call(1.0)
		var vara := CylinderMesh.new()
		vara.top_radius = 0.011 if i < 6 else 0.003
		vara.bottom_radius = vara.top_radius
		vara.height = de.distance_to(ate) + 0.01
		vara.radial_segments = 6
		vara.rings = 1
		# O cilindro nasce em pé: gira até apontar de um ponto para o outro.
		junta.append_from(vara, 0, Transform3D(Basis(Quaternion(Vector3.UP, (ate - de).normalized())), (de + ate) / 2))
	var cabaca := SphereMesh.new()
	cabaca.radius = 0.1
	cabaca.height = 0.19
	cabaca.radial_segments = 12
	cabaca.rings = 6
	junta.append_from(cabaca, 0, Transform3D(Basis(), Vector3(0, -0.36, -0.06)))
	var peca := MeshInstance3D.new()
	peca.mesh = junta.commit()
	peca.material_override = Materiais.madeira(Color("d0a560"))
	peca.position = Vector3(0.3, 1.36, 0.34)
	peca.visibility_range_end = 45.0
	return peca


# --- A hora da roda ----------------------------------------------------------

func e_hora() -> bool:
	return vila.moradas.quando() in ["manha", "tarde"] and not vila.tiroteio.ligado


# De noite cada um vai para casa. Numa cena da história, quem esconde a rua é vila/cena.gd.
func abrir_ou_fechar() -> void:
	if vila.cena.tocando:
		som.stream_paused = true
		return
	som.stream_paused = false
	var aberta := e_hora() or ligada
	for quem: Node3D in vila.cultura.pessoas:
		if quem.position.distance_to(LUGAR) < 3.5:
			quem.visible = aberta
			quem.corpo.collision_layer = 4 if aberta else 0
	if aberta and not no_ar:
		no_ar = true
		som.play()
	elif not aberta:
		no_ar = false
		som.stop()
		silencio = 0.0


# --- A música ----------------------------------------------------------------

# "olhar" são as lentas, para quem assiste. "jogar" são as rápidas, quando o médico entra na roda.
# Cada lista começa pela primeira. Depois vem o sorteio, que nunca repete a que acabou de tocar.
func mudar(qual: String) -> void:
	modo = qual
	tocar(textos.musicas[qual][0])


func tocar(ficha: Dictionary) -> void:
	silencio = 0.0
	musica = ficha
	som.stream = musica.som if musica.has("som") else Som.carregar(musica.arquivo)  # "som" é a gravação que o jogador trouxe
	if no_ar:
		som.play()


# Quem canta mexe a boca, as palmas batem na batida, e a letra aparece. Quem manda é a posição da gravação.
func acompanhar() -> void:
	var agora := som.get_playback_position()
	var batida := Trilha.batida(musica, agora)
	var no_compasso := fmod(batida, 4.0)
	var aberta := absf(sin(PI * batida))  # zero na batida: as mãos se encontram
	if musica.palmas == 3 and no_compasso > 2.5 and no_compasso < 3.5:
		aberta = 1.0  # três palmas e um silêncio
	for quem in palmas:
		for qual: String in ["E", "D"]:
			por_braco(quem, qual, Vector3(-58, 0, (4.0 + 22.0 * aberta) * (1.0 if qual == "E" else -1.0)), -56)
		quem.position.y = 0.03 * aberta
	por_braco(tocador, "D", Vector3(-46, 0, -6), -78 + 9.0 * aberta)  # a vareta
	var verso := -1 if musica.letra.is_empty() else Trilha.verso(musica, agora)
	var cantando := som.playing and Trilha.canta(musica, agora)
	var coro: bool = cantando and float(verso) in musica.coro
	var boca := 1.0 + 2.5 * Trilha.boca(musica, agora)
	tocador.get_node("Tronco/Pescoco/Boca").scale.x = boca if cantando and not coro else 1.0
	for quem in palmas:
		quem.get_node("Tronco/Pescoco/Boca").scale.x = boca if coro else 1.0
	legendar(verso)


func legendar(verso: int) -> void:
	var na_tela: String = vila.legenda.text
	if vila.conversando or vila.forro.ligado or not (na_tela == "" or na_tela.begins_with("♪")):
		return  # um recado com hora marcada é mais importante que a letra
	var frase := ""
	# Na aula e na conversa, os olhos do jogador têm mais o que ler.
	if som.playing and not ligada and not vila.perigo.escolha.visible and distancia() < LE:
		frase = "♪ " + (musica.titulo if verso < 0 else musica.letra[verso])
	if na_tela != frase:
		vila.legenda.text = frase
	letra = frase


# Quem entra numa casa, ou vê a noite chegar, não leva um verso preso na tela.
func apagar_letra() -> void:
	if letra != "" and vila.legenda.text == letra:
		vila.legenda.text = ""
	letra = ""


func distancia() -> float:
	return vila.jogador.global_position.distance_to(LUGAR)


func alvos() -> Array[Dictionary]:
	if ligada or not mestre.is_visible_in_tree() or vila.perigo.briga.adversario():
		return []
	return [{"no": mestre, "dica": textos.dica, "acao": conversar, "alcance": 3.0, "cede": 0.2}]


func _process(delta: float) -> void:
	if vila == null:
		return
	olha -= delta
	if olha <= 0:
		olha = 1.0
		abrir_ou_fechar()
	if silencio > 0 and not som.stream_paused:
		silencio -= delta
		if silencio <= 0:
			tocar(Trilha.sortear(textos.musicas[modo], musica))
	perto = no_ar and not som.stream_paused and distancia() < (VOLTA if perto else CALA)
	# Numa perseguição, a roda para de tocar até ela acabar.
	som.volume_db = move_toward(som.volume_db, -60.0 if Som.musica_atual == "perseguicao" else VOLUME + musica.get("ganho", 0.0), delta * 60.0)
	if not mestre.visible or distancia() > 35.0:
		apagar_letra()
		return  # de longe ninguém vê a palma
	acompanhar()
	ginga -= delta
	if ginga <= 0 and mestre.luta < 2 and not esperando and not mestre.has_meta("golpe"):
		ginga = 0.62
		lado = not lado
		Luta.pose(mestre, "ginga_e" if lado else "ginga_d", 0.5)
	if distancia() < 8.0 and mestre.luta < 2:
		var ate: Vector3 = vila.jogador.global_position - mestre.global_position
		mestre.rotation.y = lerp_angle(mestre.rotation.y, atan2(ate.x, ate.z), minf(1.0, delta * 6.0))


# --- A conversa --------------------------------------------------------------

func conversar() -> void:
	if not "roda" in Partida.marcas:
		Partida.marcas.append("roda")
	var grau: int = Partida.capoeira
	var nega := Regras.recusa(grau, Partida.honra, "roda" in Partida.feito_hoje, Partida.vida)
	var opcoes: Array[Dictionary] = []
	if grau < Regras.GOLPES.size():
		opcoes.append({"texto": textos.opcoes.aula.format({"golpe": Regras.GOLPES[grau].nome}),
			"acao": dizer.bind(textos.recusa[nega]) if nega else treinar.bind(grau)})
	else:
		opcoes.append({"texto": textos.opcoes.jogar, "acao": dizer.bind(textos.recusa[nega]) if nega in textos.recusa else treinar.bind(-1)})
	opcoes.append({"texto": textos.opcoes.historia, "acao": func() -> void: dizer(textos.historias.pick_random())})
	opcoes.append({"texto": textos.opcoes.embora, "acao": func() -> void: pass})
	var ola: String = textos.ola.pick_random()
	Som.falar(textos.nome, ola)
	vila.perigo.escolha.mostrar(textos.nome, ola, opcoes, INF, Callable(),
		func() -> bool: return distancia() < SAIU)


func dizer(frase: String) -> void:
	vila.legendar(null, textos.nome, frase)


# --- A aula ------------------------------------------------------------------

# "qual" é o golpe da lição, ou -1 para jogar com todos os que já sabe.
func treinar(qual: int) -> void:
	if ligada:
		return
	ligada = true
	Partida.feito_hoje.append("roda")
	ensinando = maxi(qual, 0)
	mudar("jogar")
	vila.noticias.text = textos.comecou
	var certos := 0
	var erros := 0
	await esperar(1.6)
	while Regras.aula(certos, erros) == "seguir" and na_roda():
		if qual < 0:
			ensinando = randi() % Regras.GOLPES.size()
		if await rodada():
			certos += 1
			if certos < Regras.PARA_APRENDER:
				mestre_diz(textos.certo)
		else:
			erros += 1
	var fim := Regras.aula(certos, erros)
	var ficou := na_roda()
	ligada = false
	mudar("olhar")
	ensinando = -1
	esperando = false
	mestre.remove_meta("golpe")
	if vila.perigo.encerrado:
		return
	Partida.praticar("vigor", Partida.PONTOS_POR_USO)
	if not ficou:
		vila.noticias.text = textos.saiu
		if qual >= 0:
			Partida.feito_hoje.erase("roda")  # quem foi chamado para outra coisa pode voltar
	elif fim == "amanha":
		dizer(textos.amanha)
	elif qual < 0:
		Partida.aplicar({"dinheiro": 0, "honra": 0, "fama": 1})
		dizer(textos.jogou)
	else:
		Partida.capoeira = maxi(Partida.capoeira, qual + 1)
		Som.tocar("sino", null, 1.4, -8.0)
		vila.noticias.text = textos.ganhou.format({"golpe": Regras.GOLPES[qual].nome, "tecla": qual + 1})
		dizer(textos.aprendeu[qual])


func na_roda() -> bool:
	return not vila.perigo.encerrado and not vila.conversando and vila.jogador.cavalo == null \
		and distancia() < SAIU and vila.perigo.briga.adversario() == null


# Espera sem travar nada, e devolve cedo se a aula acabou.
func esperar(segundos: float, ate := Callable()) -> void:
	while segundos > 0 and na_roda() and not (ate.is_valid() and ate.call()):
		segundos -= get_process_delta_time()
		await get_tree().process_frame


# Ele ataca, o médico sai do caminho, e a brecha se abre. Verdadeiro se a resposta entrou.
func rodada() -> bool:
	await esperar(randf_range(0.8, 1.6))
	if not na_roda():
		return false
	var golpe: String = Regras.GOLPES.pick_random().gesto
	mestre.set_meta("golpe", golpe)
	vila.perigo.briga.estalo(mestre, textos.vem)
	Luta.armar(mestre, golpe, AVISO * 0.8)
	await esperar(AVISO)
	Luta.bater(mestre, golpe, 0.1, 0.4)
	Som.tocar("folhas", mestre, 0.7)
	await esperar(0.06)
	if vila.jogador.esquiva <= 0 and vila.jogador.global_position.distance_to(mestre.global_position) < PERTO:
		pegou()
		await esperar(0.6)
		mestre.remove_meta("golpe")
		return false
	vila.perigo.briga.estalo(mestre, textos.responda.format({"golpe": Regras.GOLPES[ensinando].nome}))
	vila.noticias.text = textos.responda.format({"golpe": Regras.GOLPES[ensinando].nome}) + "   (%d)" % (ensinando + 1)
	esperando = true
	respondeu = false
	await esperar(BRECHA, func() -> bool: return respondeu)
	esperando = false
	mestre.remove_meta("golpe")
	if not respondeu and na_roda():
		mestre_diz(textos.demorou)
	return respondeu


# O pé para a um dedo do rosto. Dói no orgulho.
func pegou() -> void:
	Som.tocar("golpe", null, 1.3, -8.0)
	vila.jogador.tremer()
	if not vila.jogador.boneco.posando and not vila.ocupado:
		Luta.reagir(vila.jogador.boneco, "apanhou", 0.2)
	mestre_diz(textos.pegou)


# O médico deu um golpe na roda: vila/briga.gd avisa.
func recebeu(qual: int) -> void:
	if not esperando or qual != ensinando or vila.jogador.global_position.distance_to(mestre.global_position) > PERTO + 0.6:
		return
	respondeu = true
	Luta.reagir(mestre, "esquivou", 0.3, "ginga_d")
	Som.tocar("madeira", mestre, 1.3)


func mestre_diz(frases: Array) -> void:
	var frase: String = frases.pick_random()
	Som.falar_na_rua(mestre, textos.nome, frase)
	vila.noticias.text = "%s: %s" % [textos.nome, frase]
