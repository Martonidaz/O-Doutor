extends Node
# Tirar e pôr o chapéu na rua, sem ir ao baú. H no teclado. No controle, apertar a alavanca direita
# mexe na maleta, e segurar mexe no chapéu: por isso os dois moram aqui.

const GuardaRoupa = preload("res://regras/guarda_roupa.gd")
const BOTAO := JOY_BUTTON_RIGHT_STICK
const SEGURAR := 0.4  # segundos

var vila: Node3D
var textos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/guarda_roupa.json")).na_rua
var apertado := -1.0  # há quantos segundos a alavanca está apertada; negativo é solta


func comecar(dona: Node3D) -> void:
	vila = dona


func pode() -> bool:
	return vila.maleta.pode(true) and not Partida.de_pijama


func _process(delta: float) -> void:
	if apertado < 0:
		return
	apertado += delta
	if apertado >= SEGURAR:
		apertado = -1.0
		mudar()


func _unhandled_input(evento: InputEvent) -> void:
	if vila == null:
		return
	if evento is InputEventJoypadButton and evento.button_index == BOTAO:
		get_viewport().set_input_as_handled()
		if evento.pressed:
			apertado = 0.0
		elif apertado >= 0:  # soltou antes do tempo: foi só um toque
			apertado = -1.0
			vila.maleta.usar()
	elif evento.is_action_pressed("chapeu"):
		get_viewport().set_input_as_handled()
		mudar()


func mudar() -> void:
	if not pode():
		if not vila.conversando:
			vila.noticias.text = textos.agora_nao
		return
	var boneco: Node3D = vila.jogador.boneco
	var tira: bool = Partida.aparencia.chapeu != "sem_chapeu"
	await vila.agir(func() -> void:
		boneco.posando = true
		await vila.gestos.braco(boneco, "E", "chapeu", 0.25)
		GuardaRoupa.mudar_chapeu(Partida)
		vila.bau.arrumar()
		Som.tocar("folhas", null, 1.2, -8.0)
		await vila.gestos.braco(boneco, "E", "solto", 0.25)
		boneco.posando = false)
	vila.noticias.text = textos.tirou if tira else textos.colocou
	Partida.guardar()
