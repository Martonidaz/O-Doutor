extends Node3D
# De vez em quando alguém na rua tira um instrumento e canta, e quem está perto para e bate palma.
# Quem trabalha canta sem largar o serviço. As contas estão em regras/cantoria.gd.

const Regras = preload("res://regras/cantoria.gd")
const Trilha = preload("res://regras/trilha.gd")
const Materiais = preload("res://vila/materiais.gd")
const Luta = preload("res://vila/luta.gd")
const VOLUME := 5.0  # decibéis a mais que a trilha
const DE := 5.0  # metros: mais perto que isto, a pessoa pareceria ter esperado o doutor
const ATE := 20.0  # e mais longe que isto ninguém ouviria
const CALA := 14.0  # daqui para dentro a trilha da vila se cala
const VOLTA := 16.0  # e daqui para fora ela volta
const LE := 11.0  # daqui para dentro a letra aparece
const PARA := 30.0  # longe assim, a música acaba sozinha
const OUVINTES := 2
const CHEGA := 9.0  # metros: quem passa a esta distância para e ouve
const COLADO := 1.6  # e quem está em cima do músico segue o seu caminho
const LONGE_DA_RODA := 18.0  # a capoeira já tem a música dela

# O ombro e o cotovelo de cada braço, em graus, e quanto o cotovelo de quem toca balança.
const POSES := {
	"viola": {"e": [Vector3(-46, -30, -24), -74.0, 12.0], "d": [Vector3(-58, 18, 16), -62.0, 3.0]},
	"rabeca": {"e": [Vector3(-52, -26, -20), -78.0, 24.0], "d": [Vector3(-66, -20, -14), -78.0, 3.0]},
	"sanfona": {"e": [Vector3(-38, 0, 12), -72.0, 6.0], "d": [Vector3(-38, 0, -12), -72.0, 6.0]},
	"pifano": {"e": [Vector3(-74, -18, -14), -84.0, 3.0], "d": [Vector3(-80, 8, 10), -74.0, 3.0]},
	"pandeiro": {"e": [Vector3(-54, -16, -12), -72.0, 26.0], "d": [Vector3(-60, 12, 12), -62.0, 4.0]},
	"berimbau": {"e": [Vector3(-62, 0, 14), -58.0, 0.0], "d": [Vector3(-46, 0, -6), -78.0, 9.0]},
}

var vila: Node3D
var textos: Dictionary
var falta := 0.0  # segundos até alguém cantar
var musica := {}  # a ficha da que está tocando, ou vazio
var ultima := ""
var quem: Node3D  # quem canta: gente de vila/gente.gd, ou o boneco de quem trabalha
var boneco: Node3D
var lida := ""  # o id, em vila/vida.gd, de quem canta trabalhando
var coro: Array[Node3D] = []  # quem parou para ouvir
var peca: Node3D
var letra := ""  # o verso que esta música pôs na tela
var perto := false  # o médico está onde se ouve
var pagou := false
var som := AudioStreamPlayer3D.new()


func comecar(dona: Node3D) -> void:
	vila = dona
	textos = JSON.parse_string(FileAccess.get_file_as_string("res://textos/cantorias.json"))
	falta = randf_range(Regras.PRIMEIRA.x, Regras.PRIMEIRA.y)
	som.bus = "Forro"  # obedece ao volume da Música e abaixa quando alguém fala
	som.volume_db = VOLUME
	som.max_db = VOLUME + 3.0
	som.unit_size = 6.0
	som.max_distance = 34.0
	add_child(som)
	som.finished.connect(parar)


# --- Quem e quando -----------------------------------------------------------

# A rua está calma, e nenhuma outra música está no ar.
func pode() -> bool:
	return not (vila.conversando or vila.cena.tocando or vila.tiroteio.ligado or vila.forro.ligado or vila.perigo.encerrado
		or vila.perigo.roda.perto or vila.perigo.perseguido() or vila.ceu.tempo == "chuva"
		or vila.jogador.global_position.x > 60 or vila.moradas.dentro or vila.lugar_da_consulta.get_child_count() > 0)


# Quem está à vista, nem colado nem longe: cada um com o trabalho que faz, ou "" para quem só passa.
func candidatos() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for alguem in vila.perigo.do_papel("passante"):
		if alguem.estado == "passear" and not alguem.brigando and not alguem.preso and not vila.borboleta.ocupado(alguem):
			lista.append({"quem": alguem, "boneco": alguem.boneco, "id": "", "lida": ""})
	if Partida.vida_ligada and not vila.vida.escondida:
		for id: String in vila.vida.na_lida:
			lista.append({"quem": vila.vida.na_lida[id].boneco, "boneco": vila.vida.na_lida[id].boneco, "id": id, "lida": vila.vida.na_lida[id].pose})
	return lista.filter(func(um: Dictionary) -> bool:
		var longe: float = vila.distancia(um.quem)
		return longe > DE and longe < ATE and um.quem.is_visible_in_tree() \
			and um.quem.global_position.distance_to(vila.perigo.roda.LUGAR) > LONGE_DA_RODA)


func sortear() -> void:
	var gente := candidatos()
	gente.shuffle()
	for um in gente:
		var lista := Regras.repertorio(textos.musicas, um.boneco.usa_saia, um.lida, vila.moradas.quando(), ultima)
		if not lista.is_empty():
			cantar(um, lista.pick_random())
			return


# --- Cantar ------------------------------------------------------------------

func cantar(um: Dictionary, qual: Dictionary) -> void:
	parar()
	musica = qual
	ultima = qual.arquivo
	quem = um.quem
	boneco = um.boneco
	lida = um.id
	pagou = false
	if lida == "":
		quem.estado = "tocando"  # vila/gente.gd: quem toca não anda nem puxa conversa
		quem.destino = Vector3.INF
		boneco.posando = true
		peca = instrumento(qual.instrumento)
		chamar_ouvintes()
	som.stream = Som.carregar(qual.arquivo)
	som.global_position = quem.global_position + Vector3.UP * 1.4
	som.play()


# Quem passa perto para, vira para a música e bate palma.
func chamar_ouvintes() -> void:
	for alguem in vila.perigo.do_papel("passante"):
		if coro.size() == OUVINTES:
			return
		if alguem != quem and alguem.estado == "passear" and not alguem.brigando and not alguem.preso and not vila.borboleta.ocupado(alguem) \
				and alguem.global_position.distance_to(quem.global_position) < CHEGA and alguem.global_position.distance_to(quem.global_position) > COLADO:
			alguem.estado = "tocando"
			alguem.destino = Vector3.INF
			alguem.boneco.posando = true
			coro.append(alguem)


func parar() -> void:
	if musica.is_empty():
		return
	musica = {}
	som.stop()
	apagar_letra()
	perto = false
	falta = randf_range(Regras.ESPERA.x, Regras.ESPERA.y)
	if is_instance_valid(peca):
		peca.queue_free()
	peca = null
	if is_instance_valid(boneco):
		boca(boneco, 1.0)
	for alguem: Variant in ([quem] if lida == "" else []) + coro:  # pode já ter saído da rua
		if is_instance_valid(alguem):
			soltar(alguem)
	coro.clear()
	quem = null
	boneco = null
	lida = ""


# De volta ao passeio. Quem já foi fazer outra coisa, como correr de uma briga, só abaixa os braços.
func soltar(alguem: Node3D) -> void:
	if alguem.estado == "tocando":
		alguem.estado = "passear"
		alguem.falta = 0.5
	alguem.boneco.posando = false
	boca(alguem.boneco, 1.0)
	for lado: String in ["E", "D"]:
		alguem.boneco.get_node("%Braco" + lado).rotation = Vector3.ZERO
		alguem.boneco.get_node("%Cotovelo" + lado).rotation = Vector3.ZERO


# Alguém chamou, bateu ou assustou quem tocava, ou o doutor foi embora.
func acabou() -> bool:
	if not is_instance_valid(quem) or not quem.is_visible_in_tree() or not pode() or vila.distancia(quem) > PARA:
		return true
	return quem.estado != "tocando" if lida == "" else not vila.vida.na_lida.has(lida)


# --- O instrumento -----------------------------------------------------------

func instrumento(qual: String) -> Node3D:
	if qual == "berimbau":
		var arame: Node3D = vila.perigo.roda.berimbau()
		boneco.add_child(arame)
		return arame
	var caixa := Node3D.new()
	boneco.add_child(caixa)
	caixa.position = Vector3(0, 1.12, 0.3)
	var madeira := Materiais.madeira(Color("8a4a24"))
	var escura := Materiais.madeira(Color("4a2f1e"))
	match qual:
		"viola":  # a caixa em oito, feita de dois discos, e o braço comprido
			for disco: Array in [[0.19, -0.1], [0.145, 0.13]]:
				vila.comercio.tubo(caixa, disco[0], disco[0], 0.09, madeira, Vector3(disco[1], 0, 0)).rotation.x = PI / 2
			vila.comercio.tubo(caixa, 0.05, 0.05, 0.01, escura, Vector3(0.02, 0, 0.05)).rotation.x = PI / 2  # a boca da viola
			bloco(caixa, Vector3(0.5, 0.045, 0.03), Vector3(0.48, 0, 0.03), escura)
			caixa.rotation.z = 0.28
		"rabeca":
			bloco(caixa, Vector3(0.2, 0.06, 0.34), Vector3(-0.1, 0.22, 0.02), madeira)
			bloco(caixa, Vector3(0.04, 0.03, 0.26), Vector3(-0.1, 0.22, 0.3), escura)
			Luta.vara(caixa, 0.006, 0.008, 0.6, Vector3(0.05, 0.28, 0.1), escura).rotation.y = PI / 2
		"sanfona":
			bloco(caixa, Vector3(0.42, 0.36, 0.2), Vector3.ZERO, Materiais.pano(Color("2f5a6a")))
		"pifano":
			vila.comercio.tubo(caixa, 0.014, 0.014, 0.42, Materiais.madeira(Color("d0b070")), Vector3(0.12, 0.36, -0.06)).rotation.z = PI / 2
		"pandeiro":
			vila.comercio.tubo(caixa, 0.15, 0.15, 0.05, madeira, Vector3(-0.06, 0.05, 0.08)).rotation.x = 1.1
			vila.comercio.tubo(caixa, 0.135, 0.135, 0.054, Materiais.cal(Color("eadfc4")), Vector3(-0.06, 0.05, 0.08)).rotation.x = 1.1
	return caixa


func bloco(onde: Node3D, tamanho: Vector3, lugar: Vector3, material: Material) -> MeshInstance3D:
	return vila.get_node("Mapa").bloco(tamanho, lugar, material, false, onde)


# --- A cada quadro -----------------------------------------------------------

func _process(delta: float) -> void:
	if vila == null or not Partida.acasos_ligados:
		return
	if musica.is_empty():
		# O relógio só anda quando alguém poderia cantar. Sem ninguém por perto, tenta de novo logo.
		if pode():
			falta -= delta
			if falta <= 0:
				falta = 5.0
				sortear()
		return
	if acabou():
		parar()
		return
	perto = vila.distancia(quem) < (VOLTA if perto else CALA)
	mexer()


func mexer() -> void:
	# Quem manda é a posição da gravação. Um relógio separado se atrasaria aos poucos.
	var agora := som.get_playback_position()
	var batida: float = agora * musica.bpm / 60.0
	var aberta := Regras.abertura(batida)
	var verso := -1 if musica.letra.is_empty() else Trilha.verso(musica, agora)
	var cantado: float = musica.entrada + musica.letra.size() * musica.batidas_por_verso
	var cantando := verso >= 0 and batida < cantado
	boca(boneco, 1.0 + 2.5 * absf(sin(TAU * batida)) if cantando else 1.0)
	if lida == "":
		var pose: Dictionary = POSES[musica.instrumento]
		braco(boneco, "E", pose.e[0], pose.e[1] + pose.e[2] * aberta)
		braco(boneco, "D", pose.d[0], pose.d[1] + pose.d[2] * aberta)
		boneco.rotation.z = 0.03 * sin(PI * batida)
		virar(boneco, vila.jogador.global_position)
		if musica.instrumento == "sanfona":
			peca.scale.x = 1.0 + 0.28 * sin(PI * batida / 2)  # o fole abre e fecha
	for alguem: Variant in coro:
		if is_instance_valid(alguem) and alguem.estado == "tocando":
			braco(alguem.boneco, "E", Vector3(-58, 0, 4.0 + 22.0 * aberta), -56)
			braco(alguem.boneco, "D", Vector3(-58, 0, -4.0 - 22.0 * aberta), -56)
			virar(alguem.boneco, quem.global_position)
	legendar(verso if cantando else -1, batida < musica.entrada or musica.letra.is_empty())


func braco(de_quem: Node3D, lado: String, ombro: Vector3, cotovelo: float) -> void:
	de_quem.get_node("%Braco" + lado).rotation_degrees = ombro
	de_quem.get_node("%Cotovelo" + lado).rotation_degrees.x = cotovelo


func boca(de_quem: Node3D, largura: float) -> void:
	de_quem.get_node("Tronco/Pescoco/Boca").scale.x = largura


func virar(de_quem: Node3D, para: Vector3) -> void:
	var ate := para - de_quem.global_position
	de_quem.rotation.y = lerp_angle(de_quem.rotation.y, atan2(ate.x, ate.z), 0.08)


# --- A letra -----------------------------------------------------------------

func legendar(verso: int, titulo: bool) -> void:
	var na_tela: String = vila.legenda.text
	if not (na_tela == "" or na_tela.begins_with("♪")):
		return  # um recado com hora marcada é mais importante que a letra
	var frase := ""
	if not vila.perigo.escolha.visible and vila.distancia(quem) < LE:
		frase = "♪ " + musica.letra[verso] if verso >= 0 else "♪ " + musica.titulo if titulo else ""
	if na_tela != frase:
		vila.legenda.text = frase
	letra = frase


func apagar_letra() -> void:
	if letra != "" and vila.legenda.text == letra:
		vila.legenda.text = ""
	letra = ""


# --- A moeda -----------------------------------------------------------------

func alvos() -> Array[Dictionary]:
	if musica.is_empty() or lida != "" or pagou or not is_instance_valid(quem):
		return []
	return [{"no": quem, "dica": textos.dica, "acao": pagar, "alcance": 2.4, "cede": 0.3}]


func pagar() -> void:
	if Partida.dinheiro < 1:
		vila.noticias.text = textos.sem_moeda
		return
	pagou = true
	Partida.aplicar({"dinheiro": -1, "honra": 1, "fama": 0})
	Som.tocar("moeda", quem)
	vila.noticias.text = textos.obrigado
