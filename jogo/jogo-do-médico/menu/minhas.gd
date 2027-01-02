extends VBoxContainer
# "Minhas músicas", dentro da página Som das opções: trazer uma gravação, dar a letra e acertar a hora de cada verso.
# Quem guarda e lê os arquivos é som/minhas.gd.

signal voltou

const Regras = preload("res://regras/minhas.gd")
const ALTURA_DA_LISTA := 210.0
const SO_AQUI := "A música fica só neste aparelho. Quem joga junto com você não a ouve."
const COMO_USAR := "Na rua, no forró ou na roda de capoeira, chegue perto de quem toca e peça."
const NO_IPHONE := "No iPhone, ponha o arquivo pelo aplicativo Arquivos: No Meu iPhone, O Doutor, musicas."
const SO_TEXTO := "Com a letra em .lrc, cada verso já vem com a hora certa. Num texto comum, a hora é um palpite: escolha Acertar a hora dos versos."

var qual := ""  # a música aberta, ou "" na lista
var recado := ""
var apagando := false
var letra: Array = []  # os versos, enquanto se acerta a hora
var tempos := PackedFloat32Array()
var tocador := AudioStreamPlayer.new()
var verso_de_agora: Label
var verso_seguinte: Label


func _ready() -> void:
	add_theme_constant_override("separation", 6)
	tocador.process_mode = Node.PROCESS_MODE_ALWAYS
	tocador.bus = "Musica"
	tocador.finished.connect(acabou_de_tocar)
	Som.add_child(tocador)  # fora daqui, porque mostrar() apaga tudo o que há dentro
	Som.minhas.escolheu.connect(chegou)
	mostrar()


func _exit_tree() -> void:
	calar()
	tocador.queue_free()


# --- As páginas --------------------------------------------------------------

func limpar() -> void:
	for antigo in get_children():
		remove_child(antigo)
		antigo.queue_free()


func mostrar() -> void:
	limpar()
	if qual != "" and not qual in Som.minhas.lista():
		qual = ""
	if qual == "":
		mostrar_lista()
	else:
		mostrar_uma()
	if recado != "":
		explicar(recado).add_theme_color_override("font_color", Color("9a2f1e"))


func mostrar_lista() -> void:
	if Som.minhas.sabe_escolher():
		botao(self, "Trazer uma música", Som.minhas.escolher).grab_focus()
	elif OS.has_feature("ios"):
		DirAccess.make_dir_recursive_absolute(Som.minhas.PASTA)
		explicar(NO_IPHONE)
	if not OS.has_feature("mobile") and not OS.has_feature("web"):
		botao(self, "Abrir a pasta das minhas músicas", Som.abrir_minhas_musicas).tooltip_text = "Serve .mp3, .ogg e .wav. A letra leva o mesmo nome e termina em .lrc ou .txt."
	var rolagem := ScrollContainer.new()
	rolagem.custom_minimum_size.y = ALTURA_DA_LISTA
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rolagem.follow_focus = true
	add_child(rolagem)
	var linhas := VBoxContainer.new()
	linhas.size_flags_horizontal = SIZE_EXPAND_FILL
	rolagem.add_child(linhas)
	for nome: String in Som.minhas.lista():
		var novo := botao(linhas, "", abrir.bind(nome))
		novo.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # o nome da música não se traduz
		novo.text = Som.minhas.titulo(nome)
		novo.alignment = HORIZONTAL_ALIGNMENT_LEFT
		novo.clip_text = true
	explicar(SO_AQUI + " " + COMO_USAR if recado == "" else COMO_USAR)
	botao(self, "Voltar ao som", voltou.emit)


func mostrar_uma() -> void:
	var som: AudioStream = Som.minhas.gravacao(qual)
	var linha := HBoxContainer.new()
	add_child(linha)
	var titulo := Label.new()
	titulo.text = "Nome"
	linha.add_child(titulo)
	var nome := LineEdit.new()
	nome.text = Som.minhas.titulo(qual)
	nome.max_length = 60
	nome.size_flags_horizontal = SIZE_EXPAND_FILL
	nome.text_submitted.connect(func(_novo: String) -> void: batizar(nome.text))
	linha.add_child(nome)
	botao(linha, "Mudar o nome", func() -> void: batizar(nome.text))
	if som == null:
		explicar(Som.minhas.ERROS.tipo)
	else:
		var dela: Dictionary = Som.minhas.letra(qual)
		var sobre: String = "Sem letra: na hora, aparece só o nome da música."
		if not dela.letra.is_empty():
			sobre = "Letra com a hora de cada verso." if not dela.tempos.is_empty() else "Letra sem hora: os versos aparecem num ritmo aproximado."
		explicar(sobre)
		if Som.minhas.sabe_escolher():
			botao(self, "Escolher um arquivo de letra (.lrc ou .txt)", Som.minhas.escolher.bind(qual))
		if not OS.has_feature("web"):  # o navegador não deixa ler o que foi copiado
			botao(self, "Colar a letra que eu copiei", colar)
		if not dela.letra.is_empty():
			botao(self, "Acertar a hora dos versos", acertar.bind(dela.letra))
		botao(self, "Parar" if tocador.playing else "Ouvir", ouvir_ou_parar)
		explicar(SO_TEXTO)
	botao(self, "Apagar mesmo?" if apagando else "Apagar esta música", apagar)
	botao(self, "Voltar às minhas músicas", fechar).grab_focus()


func abrir(nome: String) -> void:
	qual = nome
	recado = ""
	mostrar()


func fechar() -> void:
	calar()
	qual = ""
	recado = ""
	apagando = false
	mostrar()


# --- O que os botões fazem ---------------------------------------------------

func chegou(nome: String, erro: String) -> void:
	recado = erro
	if nome != "":
		qual = nome
	mostrar()
	if nome != "":
		Som.minhas.ouvir(nome)  # acha a batida enquanto o jogador lê a página


func batizar(novo: String) -> void:
	calar()
	qual = Som.minhas.renomear(qual, novo)
	mostrar()


func colar() -> void:
	recado = "" if Som.minhas.guardar_letra(qual, DisplayServer.clipboard_get()) else Som.minhas.ERROS.letra
	mostrar()


# Uma música só é apagada no segundo toque.
func apagar() -> void:
	if not apagando:
		apagando = true
		mostrar()
		return
	Som.minhas.apagar(qual)
	fechar()


func ouvir_ou_parar() -> void:
	if tocador.playing:
		calar()
	else:
		tocar()
	mostrar()


# A trilha do jogo espera calada enquanto isso.
func tocar() -> void:
	tocador.stream = Som.minhas.gravacao(qual)
	tocador.play()
	for musico in Som.musicos:
		musico.stream_paused = true


func calar() -> void:
	tocador.stop()
	for musico in Som.musicos:
		musico.stream_paused = false


func acabou_de_tocar() -> void:
	calar()
	if verso_de_agora:
		guardar_horas()
	else:
		mostrar()


# --- Acertar a hora ----------------------------------------------------------

# A música toca do começo, e o jogador aperta o botão quando cada verso começa.
func acertar(versos: Array) -> void:
	letra = versos.filter(func(verso: String) -> bool: return verso != "")
	tempos.clear()
	recado = ""
	limpar()
	explicar("Aperte o botão no instante em que cada verso começar.")
	verso_de_agora = explicar("")
	verso_seguinte = explicar("")
	for quadro: Label in [verso_de_agora, verso_seguinte]:
		quadro.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		quadro.custom_minimum_size.y = 84
	verso_seguinte.add_theme_color_override("font_color", Color("9a2f1e"))
	verso_seguinte.add_theme_font_size_override("font_size", 24)
	var bate := botao(self, "Começou", comecou_o_verso)
	bate.custom_minimum_size.y = 64
	bate.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS  # vale a hora de apertar, e não a de soltar
	bate.grab_focus()
	botao(self, "Recomeçar", acertar.bind(versos))
	botao(self, "Desistir", desistir)
	tocar()
	mostrar_versos()


func comecou_o_verso() -> void:
	if tempos.size() == letra.size():
		return
	tempos.append(tocador.get_playback_position())
	if tempos.size() == letra.size():
		guardar_horas()
	else:
		mostrar_versos()


func mostrar_versos() -> void:
	verso_de_agora.text = letra[tempos.size() - 1] if not tempos.is_empty() else "♪"
	verso_seguinte.text = letra[tempos.size()]


# Se a música acabou antes da letra, valem as horas marcadas até ali.
func guardar_horas() -> void:
	var certas := Regras.escrever_lrc(letra, tempos)
	recado = "Pronto: a letra agora segue a música." if Som.minhas.guardar_letra(qual, certas) else ""
	desistir()


func desistir() -> void:
	verso_de_agora = null
	calar()
	mostrar()


# --- As peças ----------------------------------------------------------------

func botao(pai: Node, texto: String, acao: Callable) -> Button:
	var novo := Button.new()
	novo.text = texto
	novo.pressed.connect(acao)
	pai.add_child(novo)
	return novo


func explicar(texto: String) -> Label:
	var nova := Label.new()
	nova.text = texto
	nova.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nova.custom_minimum_size.x = 600
	nova.add_theme_font_size_override("font_size", 18)
	add_child(nova)
	return nova
