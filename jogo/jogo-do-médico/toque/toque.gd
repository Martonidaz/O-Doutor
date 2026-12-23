extends Control
# Os controles de toque. Traduzem o dedo para as mesmas ações do teclado,
# e por isso o resto do jogo não sabe se está no computador ou no celular.

const RAIO := 90.0  # quanto o dedo pode se afastar do centro do direcional
const ZONA_MORTA := 0.15  # abaixo disso é tremor do dedo, não vontade de andar
const CORRER_A_PARTIR_DE := 0.95  # empurrar até a borda faz correr
const GIRO := 0.005  # radianos por ponto que o dedo anda
const NENHUM := -1  # nenhum dedo
const TINTA := Color(0.984, 0.941, 0.851)
const FUNDO := Color(0.1, 0.07, 0.05, 0.5)
# Cada botão: a ação, a palavra embaixo da letra, o raio e a distância até o canto.
# Distância negativa conta a partir da direita ou de baixo.
const BOTOES := {
	"E": {"acao": "falar", "nome": "usar", "raio": 62.0, "canto": Vector2(-130, -150)},
	"F": {"acao": "atacar", "nome": "bater", "raio": 48.0, "canto": Vector2(-270, -95)},
	"M": {"acao": "menu", "nome": "menu", "raio": 40.0, "canto": Vector2(-80, 70)},
	"N": {"acao": "novo_dia", "nome": "dormir", "raio": 40.0, "canto": Vector2(-80, 180)},
}
# O que ficaria debaixo do dedo muda de canto: o mapa sai do direcional e as estrelas, do botão M.
const LUGARES := {"%Minimapa": Vector2(18, 112), "%Estrelas": Vector2(-300, 14)}
const ALTURA_PARA_O_DEDO := 52.0  # altura mínima dos botões; com mais, a consulta não cabe na tela

var ligado := false
var dedo_de_andar := NENHUM
var dedo_da_camera := NENHUM
var centro := Vector2.ZERO  # onde o dedo de andar encostou
var alavanca := Vector2.ZERO  # de -1 a 1 em cada eixo


func _ready() -> void:
	ligar(OS.has_feature("mobile"))
	# Sem isto, o botão Voltar do Android fecharia o jogo sem avisar.
	get_tree().quit_on_go_back = false
	get_tree().node_added.connect(engrossar)


func _notification(aviso: int) -> void:
	if aviso == NOTIFICATION_WM_GO_BACK_REQUEST:
		if jogador() == null:
			get_tree().quit()
		else:
			apertar("menu")


# --- O que está acontecendo no jogo -----------------------------------------

func da_cena(caminho: String) -> Node:
	var cena := get_tree().current_scene
	return cena.get_node_or_null(caminho) if cena else null


func jogador() -> Node:
	return da_cena("Jogador")


func andando() -> bool:
	return jogador() != null and jogador().ativo and not get_tree().paused


func aparece(caminho: String) -> bool:
	var no := da_cena(caminho)
	return no != null and no.visible


# Só mostra o botão que serve para alguma coisa agora.
func botoes_visiveis() -> Array:
	if get_tree().paused:
		return ["M"] if aparece("Interface/Menu") else []
	if not andando():
		return ["E"] if aparece("Encenacao/Interface") else []  # pular a cena
	var lista := ["M"]
	if jogador().cavalo == null:  # montado não dá para bater
		lista.append("F")
	if aparece("%Dica"):
		lista.append("E")
	if not Partida.tem_paciente():
		lista.append("N")
	return lista


# --- Os dedos ---------------------------------------------------------------

func _input(evento: InputEvent) -> void:
	# Vale o que foi usado por último: tocar mostra os controles, teclar esconde.
	if evento is InputEventScreenTouch and evento.pressed:
		ligar(true)
	elif evento is InputEventKey and evento.pressed:
		ligar(false)
	if not ligado:
		return

	if evento is InputEventScreenTouch:
		if evento.pressed:
			encostar(evento.index, evento.position)
		else:
			levantar(evento.index)
	elif evento is InputEventScreenDrag:
		arrastar(evento)
	elif evento is InputEventMouse and evento.device == InputEvent.DEVICE_ID_EMULATION and andando():
		# O Godot repete cada toque como se fosse o mouse. Isso serve aos menus,
		# mas na rua faria o dedo de andar girar também a câmera.
		get_viewport().set_input_as_handled()


func encostar(dedo: int, lugar: Vector2) -> void:
	for letra: String in botoes_visiveis():
		# Um dedo é menos preciso que um mouse: aceita 20% além da borda.
		if lugar.distance_to(lugar_do_botao(letra)) <= BOTOES[letra].raio * 1.2:
			apertar(BOTOES[letra].acao)
			return
	if not andando():
		return
	if lugar.x < size.x / 2:
		if dedo_de_andar == NENHUM:
			dedo_de_andar = dedo
			centro = lugar
	elif dedo_da_camera == NENHUM:
		dedo_da_camera = dedo


func arrastar(evento: InputEventScreenDrag) -> void:
	if evento.index == dedo_de_andar:
		empurrar(medir_alavanca(evento.position - centro))
	elif evento.index == dedo_da_camera and andando():
		jogador().girar_camera(-evento.relative.x * GIRO, -evento.relative.y * GIRO)


func levantar(dedo: int) -> void:
	if dedo == dedo_de_andar:
		dedo_de_andar = NENHUM
		empurrar(Vector2.ZERO)
	elif dedo == dedo_da_camera:
		dedo_da_camera = NENHUM


# Transforma a distância do dedo ao centro num vetor de tamanho 0 a 1.
static func medir_alavanca(desvio: Vector2) -> Vector2:
	var medida := (desvio / RAIO).limit_length(1.0)
	return medida if medida.length() > ZONA_MORTA else Vector2.ZERO


# Aperta as ações de andar com força parcial: meio caminho, meia velocidade.
func empurrar(medida: Vector2) -> void:
	alavanca = medida
	forcar("esquerda", -medida.x)
	forcar("direita", medida.x)
	forcar("frente", -medida.y)
	forcar("tras", medida.y)
	forcar("correr", 1.0 if medida.length() >= CORRER_A_PARTIR_DE else 0.0)


func forcar(acao: String, forca: float) -> void:
	if forca > 0:
		Input.action_press(acao, forca)
	else:
		Input.action_release(acao)


# O mesmo que bater numa tecla: aperta e solta.
func apertar(acao: String) -> void:
	for apertada: bool in [true, false]:
		var evento := InputEventAction.new()
		evento.action = acao
		evento.pressed = apertada
		Input.parse_input_event(evento)


func ligar(sim: bool) -> void:
	if ligado and not sim:
		soltar_tudo()
	ligado = sim
	visible = sim
	arrumar_a_tela()
	if sim:
		for botao in get_tree().root.find_children("*", "Button", true, false):
			engrossar(botao)


func soltar_tudo() -> void:
	dedo_da_camera = NENHUM
	levantar(dedo_de_andar)


# --- O desenho --------------------------------------------------------------

func _process(_delta: float) -> void:
	if not ligado:
		return
	arrumar_a_tela()
	# Uma conversa abriu com o dedo na tela: o médico não pode sair andando depois.
	if not andando() and (dedo_de_andar != NENHUM or dedo_da_camera != NENHUM):
		soltar_tudo()
	queue_redraw()


# Deixa a tela da vila pronta para o toque, ou de volta como era no teclado.
func arrumar_a_tela() -> void:
	# "W A S D: andar" não diz nada a quem joga no celular.
	var legenda := da_cena("%Controles")
	if legenda:
		legenda.modulate.a = 0.0 if ligado else 1.0
	for nome: String in LUGARES:
		var peca := da_cena(nome) as Control
		if peca == null or peca.has_meta("no_teclado") == ligado:
			continue  # já está onde deve
		if ligado:
			peca.set_meta("no_teclado", peca.position)
			peca.position = no_canto(LUGARES[nome])
		else:
			peca.position = peca.get_meta("no_teclado")
			peca.remove_meta("no_teclado")


# Um botão de menu precisa ter o tamanho de um dedo, e não o da ponta do mouse.
func engrossar(no: Node) -> void:
	if ligado and no is Button:
		no.custom_minimum_size.y = maxf(no.custom_minimum_size.y, ALTURA_PARA_O_DEDO)


func no_canto(canto: Vector2) -> Vector2:
	return Vector2(
		canto.x if canto.x >= 0 else size.x + canto.x,
		canto.y if canto.y >= 0 else size.y + canto.y)


func lugar_do_botao(letra: String) -> Vector2:
	return no_canto(BOTOES[letra].canto)


func _draw() -> void:
	for letra: String in botoes_visiveis():
		desenhar_botao(letra)
	if andando():
		var meio := centro if dedo_de_andar != NENHUM else Vector2(170, size.y - 170)
		var forca := 0.9 if dedo_de_andar != NENHUM else 0.45
		draw_circle(meio, RAIO, FUNDO)
		draw_arc(meio, RAIO, 0, TAU, 48, Color(TINTA, forca), 2.0, true)
		draw_circle(meio + alavanca * RAIO, 34, Color(TINTA, forca * 0.7))


func desenhar_botao(letra: String) -> void:
	var meio := lugar_do_botao(letra)
	var raio: float = BOTOES[letra].raio
	var nome: String = BOTOES[letra].nome if andando() else ("fechar" if letra == "M" else "pular")
	draw_circle(meio, raio, FUNDO)
	draw_arc(meio, raio, 0, TAU, 48, TINTA, 2.0, true)
	escrever(letra, meio + Vector2(0, raio * 0.12), int(raio * 0.75))
	escrever(nome, meio + Vector2(0, raio * 0.62), int(raio * 0.36))


# Escreve centralizado: uma faixa de 200 pontos com o meio no botão.
func escrever(texto: String, base: Vector2, tamanho: int) -> void:
	draw_string(get_theme_default_font(), base - Vector2(100, 0), texto,
		HORIZONTAL_ALIGNMENT_CENTER, 200, tamanho, TINTA)
