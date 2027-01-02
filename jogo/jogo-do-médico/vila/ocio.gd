extends Node
# O que Bento faz quando o jogador larga o controle: gestos, pensamentos e um aceno para quem está perto.
# Qualquer comando interrompe na hora. As pernas são sempre do jogador; os braços, só enquanto ele está parado.

const Ocio = preload("res://regras/ocio.gd")
const Luta = preload("res://vila/luta.gd")
const Tempo = preload("res://regras/tempo.gd")
const ACENO := 6.0  # metros: a que distância Bento repara em alguém

# Cada gesto é uma lista de poses: o nome, segundos até chegar nela e segundos parado nela.
# As poses são como as de vila/luta.gd. "cabeca" é o giro do pescoço, em graus: baixa (x) e vira (y).
const POSES := {
	"aba": {"e": [Vector3(-126, -6, -3), -77.0], "cabeca": Vector3(10, 0, 0)},
	"testa1": {"e": [Vector3(-118, -44, -20), -104.0], "cabeca": Vector3(-8, 12, 0)},
	"testa2": {"e": [Vector3(-112, 10, -8), -104.0], "cabeca": Vector3(-8, -12, 0)},
	"relogio": {"e": [Vector3(-34, -34, -16), -104.0], "cabeca": Vector3(26, 8, 0), "c": 0.06},
	"alto": {"e": [Vector3(-172, 0, 14), -14.0], "d": [Vector3(-150, 0, 16), -30.0], "cabeca": Vector3(-18, 0, 0), "c": -0.2},
	"nuca1": {"e": [Vector3(-150, 34, 26), -132.0], "cabeca": Vector3(14, 10, 0)},
	"nuca2": {"e": [Vector3(-142, 34, 26), -120.0], "cabeca": Vector3(16, 6, 0)},
	"barriga1": {"e": [Vector3(-14, -40, -14), -82.0], "cabeca": Vector3(20, 0, 0), "c": 0.12},
	"barriga2": {"e": [Vector3(-20, -48, -8), -92.0], "cabeca": Vector3(20, 0, 0), "c": 0.14},
	"boca": {"e": [Vector3(-71, -22, -25), -112.0], "cabeca": Vector3(12, 0, 0), "c": 0.16},
	"tosse": {"e": [Vector3(-71, -22, -25), -114.0], "cabeca": Vector3(26, 0, 0), "c": 0.34},
	"bocejo": {"e": [Vector3(-71, -22, -25), -112.0], "cabeca": Vector3(-20, 0, 0), "c": -0.1},
	"coxa1": {"e": [Vector3(-26, 0, 10), -30.0], "cabeca": Vector3(24, 0, 0), "c": 0.3},
	"coxa2": {"e": [Vector3(-6, 0, 4), -6.0], "cabeca": Vector3(24, 0, 0), "c": 0.3},
	"cintura": {"e": [Vector3(18, 0, 46), -88.0], "cabeca": Vector3(-4, 34, 0), "c": -0.05},
	"cintura2": {"e": [Vector3(18, 0, 46), -88.0], "cabeca": Vector3(-4, -36, 0), "c": -0.05},
	"palma": {"e": [Vector3(-70, 12, 0), -20.0], "cabeca": Vector3(-24, 0, 0)},
	"mao": {"e": [Vector3(-42, -26, -14), -84.0], "cabeca": Vector3(30, 10, 0), "c": 0.08},
	"esquerda": {"cabeca": Vector3(4, 48, 0), "c": 0.12},
	"direita": {"cabeca": Vector3(4, -48, 0), "c": 0.12},
	"chao1": {"e": [Vector3(-52, -14, -6), -10.0], "cabeca": Vector3(28, 0, 0), "c": 0.7, "a": 1.0},
	"chao2": {"e": [Vector3(-46, 16, 6), -18.0], "cabeca": Vector3(28, 8, 0), "c": 0.72, "a": 1.0},
	"tonto1": {"e": [Vector3(-20, 0, 40), -20.0], "cabeca": Vector3(10, 14, 12), "t": 12.0, "c": 0.2},
	"tonto2": {"e": [Vector3(-34, 0, 24), -30.0], "cabeca": Vector3(-6, -14, -12), "t": -14.0, "c": -0.1},
}
const GESTOS := {
	"chapeu": [["aba", 0.5, 0.7]],
	"testa": [["testa1", 0.5, 0.1], ["testa2", 0.6, 0.2], ["coxa2", 0.4, 0.2]],
	"relogio": [["relogio", 0.6, 2.2]],
	"espreguica": [["alto", 0.9, 1.0]],
	"nuca": [["nuca1", 0.5, 0.0], ["nuca2", 0.16, 0.0], ["nuca1", 0.16, 0.0], ["nuca2", 0.16, 0.0], ["nuca1", 0.16, 0.7]],
	"barriga": [["barriga1", 0.5, 0.3], ["barriga2", 0.5, 0.2], ["barriga1", 0.5, 0.6]],
	"tosse": [["boca", 0.35, 0.0], ["tosse", 0.12, 0.1], ["boca", 0.2, 0.1], ["tosse", 0.12, 0.2], ["boca", 0.3, 0.6]],
	"bocejo": [["boca", 0.5, 0.0], ["bocejo", 0.6, 1.0]],
	"poeira": [["coxa1", 0.4, 0.0], ["coxa2", 0.12, 0.0], ["coxa1", 0.2, 0.0], ["coxa2", 0.12, 0.3]],
	"olha_longe": [["cintura", 0.7, 1.4], ["cintura2", 1.1, 1.4]],
	"palma": [["palma", 0.8, 2.6]],
	"mao": [["mao", 0.6, 2.8]],
	"espia": [["esquerda", 0.35, 0.8], ["direita", 0.5, 1.0]],
	"chao": [["chao1", 0.8, 0.1], ["chao2", 0.5, 0.0], ["chao1", 0.5, 0.0], ["chao2", 0.5, 0.0], ["chao1", 0.5, 0.8]],
	"tonto": [["tonto1", 0.6, 0.1], ["tonto2", 0.8, 0.1], ["tonto1", 0.7, 0.4]],
}
const SONS := {"poeira": "folhas", "chao": "folhas", "relogio": "vidro"}

var vila: Node3D
var textos: Dictionary
var parado := 0.0  # segundos desde o último comando
var proximo := Ocio.PRIMEIRO
var ditas: Array[String] = []  # a vila recomeça toda manhã, e a lista também
var acenou: Array[Node3D] = []
var fez_so := true
var fazendo := ""  # o gesto de agora
var falando := ""  # a frase que está na legenda
var resta := 0.0  # segundos que a frase ainda fica
var pescoco: Tween


func comecar(dona: Node3D) -> void:
	vila = dona
	textos = JSON.parse_string(FileAccess.get_file_as_string("res://textos/ocio.json"))


# Em primeira pessoa não: o gesto levaria os olhos do jogador junto.
# Parado de verdade: sem comando, sem conversa, sem briga e com as mãos livres.
func livre() -> bool:
	var medico: CharacterBody3D = vila.jogador
	return medico.ativo and not vila.conversando and not vila.ocupado and vila.na_mao == null \
		and medico.cavalo == null and not medico.nadando and medico.guarda_ha < 0 and medico.destino == Vector3.INF \
		and medico.velocity.length() < 0.2 and not vila.tiroteio.ligado and not vila.perigo.encerrado \
		and vila.perigo.briga.adversario() == null and not vila.perigo.perseguido() \
		and not medico.primeira and vila.proseando == null and vila.perigo.escolha.opcoes.is_empty()


# Girar a câmera também é comando: quem olha em volta está jogando.
func _input(evento: InputEvent) -> void:
	var andou: bool = evento is InputEventMouseMotion and evento.relative.length() > 2.0 or evento is InputEventJoypadMotion and Controle.mexeu(evento)
	var apertou: bool = (evento is InputEventKey or evento is InputEventMouseButton or evento is InputEventScreenTouch or evento is InputEventJoypadButton) and evento.is_pressed()
	if andou or apertou or evento is InputEventAction or evento is InputEventScreenDrag:
		parado = 0.0
		proximo = Ocio.PRIMEIRO
		if fazendo and not andou:  # a câmera pode dar a volta nele sem quebrar o gesto
			largar()


func _process(delta: float) -> void:
	if vila == null:
		return
	if not livre():
		parado = 0.0
		proximo = Ocio.PRIMEIRO
		if fazendo:
			# Se outra cena já vai mexer nos braços, ela os recebe soltos.
			largar(vila.conversando or not vila.jogador.ativo)
		calar(false)
		return
	parado += delta
	if falando:
		resta -= delta
		if resta <= 0.0:
			calar(true)
	if parado >= proximo and fazendo == "":
		proximo = parado + randf_range(Ocio.ENTRE[0], Ocio.ENTRE[1])
		agir()


# Primeiro repara em quem está perto. Depois pensa, ou só se mexe.
func agir() -> void:
	var alguem := por_perto() if fez_so else null
	fez_so = alguem == null  # um aceno, um gesto só dele, um aceno
	if alguem:
		acenar(alguem)
		return
	var ideia := {}
	if randf() < Ocio.CHANCE_DE_PENSAR and vila.legenda.text == "" and not Som.alguem_fala():
		ideia = Ocio.pensar(textos.pensamentos, agora(), ditas)
	if ideia.is_empty():
		fazer(textos.calados.pick_random())
	else:
		fazer(ideia.gesto)
		pensar(ideia.fala)


func agora() -> Dictionary:
	return {"embriaguez": Partida.embriaguez, "doente": Partida.doente, "vida": Partida.vida, "sede": Partida.sede,
		"fome": Partida.fome, "procurado": Partida.procurado(), "honra": Partida.honra, "espera_gente": Partida.tem_paciente(),
		"tempo": vila.ceu.tempo, "noite": Tempo.de_noite(vila.ceu.hora), "em_casa": vila.jogador.global_position.x > 60}


func pensar(fala: String) -> void:
	ditas.append(fala)
	falando = "(%s)" % fala
	vila.legenda.text = falando
	resta = maxf(Som.falar("Bento", fala) + 0.6, 2.5)


# Se outra pessoa já escreveu na legenda, a frase é dela, e a voz também.
func calar(acabou: bool) -> void:
	if falando == "":
		return
	if vila.legenda.text == falando:
		vila.legenda.text = ""
		if not acabou:
			Som.calar()
	falando = ""


func fazer(gesto: String) -> void:
	var boneco: Node3D = vila.jogador.boneco
	fazendo = gesto
	var corpo := Luta.comecar(boneco, 1)
	if pescoco:
		pescoco.kill()
	pescoco = create_tween().set_trans(Tween.TRANS_SINE)
	for parte: Array in GESTOS[gesto]:
		var pose: Dictionary = POSES[parte[0]]
		Luta.ir(corpo, boneco, pose, parte[1])
		corpo.tween_interval(maxf(parte[2], 0.01))
		pescoco.tween_property(boneco.get_node("%Pescoco"), "rotation_degrees", pose.cabeca, parte[1])
		pescoco.tween_interval(maxf(parte[2], 0.01))
	corpo.tween_callback(largar)
	if SONS.has(gesto):
		Som.tocar(SONS[gesto], null, 1.5, -14.0)


# Solta os braços e endireita a cabeça. "ja" é sem esperar.
func largar(ja := false) -> void:
	if fazendo == "":
		return
	fazendo = ""
	var boneco: Node3D = vila.jogador.boneco
	pescoco.kill()
	if ja:
		if vila.jogador.boneco.luta == 1:
			Luta.soltar_ja(boneco)
		boneco.get_node("%Pescoco").rotation_degrees = Vector3.ZERO
		return
	if vila.perigo.briga.adversario() == null and vila.jogador.guarda_ha < 0 and not vila.ocupado:
		Luta.soltar(boneco)
	pescoco = create_tween().set_trans(Tween.TRANS_SINE)
	pescoco.tween_property(boneco.get_node("%Pescoco"), "rotation_degrees", Vector3.ZERO, 0.25)


# --- Quem está por perto -----------------------------------------------------

# Um morador ou um cachorro que Bento ainda não cumprimentou parado aqui.
func por_perto() -> Node3D:
	var medico: Vector3 = vila.jogador.global_position
	var candidatos: Array = vila.get_node("Moradores").get_children() + vila.get_node("Bichos").get_children().filter(
		func(bicho: Node3D) -> bool: return bicho.tipo == "cachorro")
	for alguem: Node3D in candidatos:
		if alguem not in acenou and alguem.is_visible_in_tree() and alguem.global_position.distance_to(medico) < ACENO:
			return alguem
	return null


# Vira para a pessoa e toca na aba do chapéu; ela responde. O cachorro atende ao assobio.
func acenar(alguem: Node3D) -> void:
	acenou.append(alguem)
	vila.gestos.virar(vila.jogador.boneco, alguem.global_position, 0.5)
	if alguem.has_method("cumprimentar"):
		fazer("chapeu")
		if not alguem.evita and not Som.alguem_fala():
			alguem.cumprimentar()
	else:
		fazer("chao")
		Som.tocar("assobio", null, 1.3, -10.0)
		alguem.atender(vila.jogador)
