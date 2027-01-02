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
# Cada botão: a ação, o raio e a distância até o canto da tela.
# Distância negativa conta a partir da direita ou de baixo.
const BOTOES := {
	"usar": {"acao": "falar", "raio": 62.0, "canto": Vector2(-130, -150)},
	"bater": {"acao": "atacar", "raio": 48.0, "canto": Vector2(-270, -95)},
	"defender": {"acao": "defender", "raio": 44.0, "canto": Vector2(-262, -215)},
	"arma": {"acao": "arma", "raio": 36.0, "canto": Vector2(-375, -70)},
	"esquivar": {"acao": "esquivar", "raio": 40.0, "canto": Vector2(-368, -170)},
	"menu": {"acao": "menu", "raio": 40.0, "canto": Vector2(-80, 70)},
	"dormir": {"acao": "novo_dia", "raio": 40.0, "canto": Vector2(-80, 180)},
	"trocar": {"acao": "trocar", "raio": 40.0, "canto": Vector2(-150, 350)},
	"maleta": {"acao": "maleta", "raio": 36.0, "canto": Vector2(-242, 350)},
	"chapeu": {"acao": "chapeu", "raio": 36.0, "canto": Vector2(-150, 436)},
	"visao": {"acao": "visao", "raio": 36.0, "canto": Vector2(-150, 264)},
	"pular": {"acao": "ui_cancel", "raio": 48.0, "canto": Vector2(-90, 80)},
	"mapa": {"acao": "mapa", "raio": 65.0, "canto": Vector2(96, 190)},  # o próprio mapinha: tocar nele abre o grande
}
# O que ficaria debaixo do dedo muda de canto: o mapa sai do direcional e as estrelas, do botão de menu.
const LUGARES := {"%Minimapa": Vector2(18, 112), "%Estrelas": Vector2(-300, 104)}
# Peças presas aos lados da tela, que o recorte da câmera do iPhone cobriria. O varal cede dos dois lados.
const NAS_BEIRADAS: Array[String] = ["%Varal", "Interface/Medidor", "%Coluna", "CentroDasOpcoes", "Lugar"]
const ALTURA_PARA_O_DEDO := 52.0  # altura mínima dos botões; com mais, a consulta não cabe na tela


var ligado := false
var margens := Vector2.ZERO  # quanto fugir do recorte da câmera, à esquerda (x) e à direita (y)
var dedo_de_andar := NENHUM
var dedo_da_camera := NENHUM
var dedo_da_guarda := NENHUM  # defender é segurar, e não só tocar
var centro := Vector2.ZERO  # onde o dedo de andar encostou
var alavanca := Vector2.ZERO  # de -1 a 1 em cada eixo


func _ready() -> void:
	ligar(OS.has_feature("mobile"))
	# Sem isto, o botão Voltar do Android fecharia o jogo sem avisar.
	get_tree().quit_on_go_back = false
	get_tree().node_added.connect(engrossar)
	if OS.get_name() == "iOS":
		medir_a_tela()
		get_tree().root.size_changed.connect(medir_a_tela)


func _notification(aviso: int) -> void:
	if aviso == NOTIFICATION_WM_GO_BACK_REQUEST:
		if aparece("Interface/Painel") and not get_tree().paused:
			apertar("ui_cancel")  # encerra a conversa
		elif jogador() != null:
			apertar("menu")
		elif na_abertura():
			apertar("ui_cancel")
		elif ["%Opcoes", "%Partidas", "%Junto", "%Quem"].any(aparece):  # as páginas do menu inicial
			apertar("ui_cancel")
		else:
			get_tree().quit()


# --- O que está acontecendo no jogo -----------------------------------------

func da_cena(caminho: String) -> Node:
	var cena := get_tree().current_scene
	return cena.get_node_or_null(caminho) if cena else null


func jogador() -> Node:
	return da_cena("Jogador")


func andando() -> bool:
	return jogador() != null and jogador().ativo and not get_tree().paused


func na_briga() -> bool:
	var perigo := da_cena("Perigo")
	return perigo != null and perigo.briga.vila != null and (perigo.briga.adversario() != null or perigo.roda.ligada)


func em_chamas() -> bool:
	var borboleta := get_tree().get_first_node_in_group("borboleta")
	return borboleta != null and borboleta.socorro.queima > 0


func no_filme() -> bool:
	var tiroteio := da_cena("Tiroteio")
	return tiroteio != null and tiroteio.filme.passando()


# A abertura é a única cena com um texto "Pular" e sem jogador.
func na_abertura() -> bool:
	return jogador() == null and da_cena("%Pular") != null


func aparece(caminho: String) -> bool:
	var no := da_cena(caminho)
	return no != null and no.visible


# Só mostra o botão que serve para alguma coisa agora.
func botoes_visiveis() -> Array:
	if get_tree().paused:
		return ["menu"] if aparece("Interface/Menu") else []
	if na_abertura():
		return ["pular"]
	if not andando():
		return ["usar"] if aparece("Encenacao/Interface") or no_filme() else []  # pular a cena
	var lista := ["menu", "mapa", "visao"]
	if jogador().cavalo == null:  # montado não dá para bater
		lista.append("bater")
		if na_briga():
			lista.append("defender")
			lista.append("esquivar")
		elif em_chamas():
			lista.append("esquivar")  # é assim que se rola no chão
		if not Partida.armas().is_empty():
			lista.append("arma")
	if aparece("%Dica"):
		lista.append("usar")
	if not Partida.tem_paciente():
		lista.append("dormir")
	if da_cena("Dupla") and da_cena("Dupla").pode():
		lista.append("trocar")
	if da_cena("MaletaNoChao") and da_cena("MaletaNoChao").serve():
		lista.append("maleta")
	if da_cena("ChapeuNaMao") and not na_briga() and da_cena("ChapeuNaMao").pode():
		lista.append("chapeu")
	return lista


# --- Os dedos ---------------------------------------------------------------

func _input(evento: InputEvent) -> void:
	# Vale o que foi usado por último: tocar mostra os controles, teclar esconde.
	if evento is InputEventScreenTouch and evento.pressed:
		ligar(true)
	elif (evento is InputEventKey and evento.pressed) or Controle.mexeu(evento):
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
	# As escolhas que aparecem com o jogo andando passam na frente do direcional.
	if andando() and da_cena("Perigo") and da_cena("Perigo").escolha.tocar(lugar):
		return
	if andando() and da_cena("Perigo") and da_cena("Perigo").briga.placar.tocar(lugar):
		return
	for botao: String in botoes_visiveis():
		# Um dedo é menos preciso que um mouse: aceita 20% além da borda.
		if lugar.distance_to(lugar_do_botao(botao)) <= BOTOES[botao].raio * 1.2:
			if botao == "defender":
				dedo_da_guarda = dedo
				Input.action_press("defender")
			else:
				apertar(BOTOES[botao].acao)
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
	elif dedo == dedo_da_guarda:
		dedo_da_guarda = NENHUM
		Input.action_release("defender")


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
	if sim != ligado:
		Preferencias.usar("dedo", sim)
	ligado = sim
	visible = sim
	arrumar_a_tela()
	if sim:
		for no in get_tree().root.find_children("*", "Button", true, false):
			engrossar(no)


func soltar_tudo() -> void:
	dedo_da_camera = NENHUM
	if dedo_da_guarda != NENHUM:
		levantar(dedo_da_guarda)
	levantar(dedo_de_andar)


# --- O desenho --------------------------------------------------------------

func _process(_delta: float) -> void:
	fugir_do_recorte()
	if not ligado:
		return
	arrumar_a_tela()
	# Uma conversa abriu com o dedo na tela: o médico não pode sair andando depois.
	if not andando() and (dedo_de_andar != NENHUM or dedo_da_camera != NENHUM or dedo_da_guarda != NENHUM):
		soltar_tudo()
	queue_redraw()


func medir_a_tela() -> void:
	margens = medir_margens(DisplayServer.get_display_safe_area(), DisplayServer.window_get_size(), get_viewport_rect().size.x)


# A parte segura vem em pontos do aparelho. A regra de três troca pelos pontos em que o jogo desenha.
static func medir_margens(segura: Rect2i, janela: Vector2i, largura: float) -> Vector2:
	if janela.x <= 0 or segura.size.x <= 0:
		return Vector2.ZERO
	return Vector2(maxf(segura.position.x, 0), maxf(janela.x - segura.end.x, 0)) * largura / janela.x


# Cada peça guarda quanto já se afastou, para andar só a diferença quando a margem muda.
func fugir_do_recorte() -> void:
	for nome in NAS_BEIRADAS:
		var peca := da_cena(nome) as Control
		if peca == null or peca.get_meta("margens", Vector2.ZERO) == margens:
			continue
		var falta: Vector2 = margens - peca.get_meta("margens", Vector2.ZERO)
		var estica := peca.anchor_right > peca.anchor_left
		peca.offset_left += falta.x
		peca.offset_right += -falta.y if estica else falta.x
		peca.set_meta("margens", margens)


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
		margens.x + canto.x if canto.x >= 0 else size.x - margens.y + canto.x,
		canto.y if canto.y >= 0 else size.y + canto.y)


func lugar_do_botao(botao: String) -> Vector2:
	return no_canto(BOTOES[botao].canto)


func _draw() -> void:
	for botao: String in botoes_visiveis():
		desenhar_botao(botao)
	if andando():
		var meio := centro if dedo_de_andar != NENHUM else Vector2(margens.x + 170, size.y - 170)
		var forca := 0.9 if dedo_de_andar != NENHUM else 0.45
		draw_circle(meio, RAIO, FUNDO)
		draw_arc(meio, RAIO, 0, TAU, 48, Color(TINTA, forca), 2.0, true)
		draw_circle(meio + alavanca * RAIO, 34, Color(TINTA, forca * 0.7))


func desenhar_botao(botao: String) -> void:
	if botao == "mapa":
		return  # o mapinha já está desenhado ali
	var meio := lugar_do_botao(botao)
	var raio: float = BOTOES[botao].raio
	draw_circle(meio, raio, FUNDO)
	draw_arc(meio, raio, 0, TAU, 48, TINTA, 2.0, true)
	if botao == "menu":
		desenhar_menu(meio, raio * 0.4)
	else:
		escrever(tr(palavra(botao)), meio, raio)


# Três riscos abrem o menu; um X fecha.
func desenhar_menu(meio: Vector2, braco: float) -> void:
	if get_tree().paused:
		draw_line(meio - Vector2(braco, braco), meio + Vector2(braco, braco), TINTA, 4.0, true)
		draw_line(meio + Vector2(-braco, braco), meio + Vector2(braco, -braco), TINTA, 4.0, true)
		return
	for altura: float in [-0.75, 0.0, 0.75]:
		var lugar := meio + Vector2(0, altura * braco)
		draw_line(lugar - Vector2(braco, 0), lugar + Vector2(braco, 0), TINTA, 4.0, true)


# O botão diz o que vai acontecer: perto do cavalo, "Montar"; com uma pedra na mão, "Lançar".
func palavra(botao: String) -> String:
	if botao == "usar" and andando():
		return primeira_palavra(tr(da_cena("%Dica").text))
	if botao == "trocar":
		return Partida.Dupla.nome_do_outro(Partida.dupla)  # o nome de quem está esperando
	if botao == "bater" and da_cena(".").get("na_mao") != null:
		return "Lançar"
	if botao == "bater" and Partida.arma:
		return "Atirar" if Partida.arma == "garrucha" else "Bater"
	return {"usar": "Pular", "bater": "Soco", "defender": "Defender", "esquivar": "Esquiva", "arma": "Arma", "dormir": "Dormir", "maleta": "Maleta", "chapeu": "Chapéu", "visao": "Visão", "pular": "Pular"}[botao]


# As dicas são escritas para o teclado: "E   Montar no cavalo".
static func primeira_palavra(dica: String) -> String:
	return dica.trim_prefix("E ").strip_edges().get_slice(" ", 0).trim_suffix(":")


# Escreve no meio do botão. Palavra comprida ganha letra menor, para não vazar do círculo.
func escrever(texto: String, meio: Vector2, raio: float) -> void:
	var fonte := get_theme_default_font()
	var tamanho := int(raio * 0.42)
	var largura := fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x
	if largura > raio * 1.7:
		tamanho = int(tamanho * raio * 1.7 / largura)
	draw_string(fonte, meio + Vector2(-raio, tamanho * 0.35), texto,
		HORIZONTAL_ALIGNMENT_CENTER, raio * 2, tamanho, TINTA)
