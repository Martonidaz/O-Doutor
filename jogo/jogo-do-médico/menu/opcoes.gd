extends PanelContainer
# As opções, em sete páginas. Serve no menu inicial e no menu da tecla M.

signal fechou

const PAGINAS: Array[String] = ["Som", "Tela", "Visão", "Idioma", "Textos", "Controles", "Sobre"]
const CANAIS := {"Musica": "Música", "Efeitos": "Efeitos e ambiente", "Voz": "Voz"}
const TECLAS := [["W A S D", "Andar"], ["Shift", "Correr"], ["Mouse, ou Q e R", "Girar a câmera"], ["E, ou 1 a 9", "Falar e usar, ou responder"],
	["F ou clique", "Bater ou arremessar"], ["T, G ou H", "Trocar de personagem, maleta ou chapéu"], ["N", "Dormir"], ["M ou Esc", "Abrir o menu, ou encerrar a conversa"]]
const DEDOS := [["Lado esquerdo da tela", "Andar; até a borda, correr"], ["Lado direito da tela", "Girar a câmera"], ["Botões", "O que está escrito neles"]]
# A Play Store exige que o aviso de privacidade também esteja dentro do jogo.
const SOBRE: Array[String] = [
	"Privacidade: este jogo não coleta nenhum dado seu. Não tem anúncios, compras nem cadastro.",
	"\"Jogar junto\" no mesmo Wi-Fi liga os aparelhos direto. Pela internet, seu nome no jogo, a roupa, os gestos, as frases e a vila passam por um servidor na Cloudflare, que vê o endereço de internet e não guarda nada.",
	"A partida, as opções, o caderno de decisões e as músicas que você traz ficam só neste aparelho. Desinstalar o jogo apaga tudo.",
	"Esta é uma obra de ficção, passada no sertão de 1878. Os remédios, as doses e as plantas do jogo não servem para a vida real. Se você está doente, procure um profissional de saúde.",
	"Vozes criadas com o Kokoro, de licença Apache 2.0. Letra dos cartazes: Alfa Slab One, de licença OFL. Feito com o Godot."]
const BUSCA := "Para isso, o jogo pergunta ao GitHub, onde ele fica guardado, qual é a versão mais recente. O GitHub vê o endereço de internet do aparelho, como qualquer site."
const LARGURA := 600.0
const VOLUMES := {"Musica": 0.6, "Efeitos": 0.9, "Voz": 0.9}  # os mesmos com que som.gd começa

var conteudo := VBoxContainer.new()
var abas := {}
var pagina := "Som"


func _ready() -> void:
	theme = preload("res://menu/tema_cordel.tres")
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 16)
	coluna.custom_minimum_size.x = LARGURA
	add_child(coluna)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 8)
	coluna.add_child(linha)
	for nome in PAGINAS:
		var aba := botao(linha, nome, mostrar.bind(nome))
		aba.toggle_mode = true
		aba.size_flags_horizontal = SIZE_EXPAND_FILL
		abas[nome] = aba
	conteudo.add_theme_constant_override("separation", 6)
	conteudo.custom_minimum_size.y = 388  # a página mais alta; assim o painel não muda de tamanho
	coluna.add_child(conteudo)
	var rodape := HBoxContainer.new()
	rodape.add_theme_constant_override("separation", 8)
	coluna.add_child(rodape)
	botao(rodape, "Voltar", fechar).size_flags_horizontal = SIZE_EXPAND_FILL
	botao(rodape, "Restaurar o original", restaurar)
	mostrar(pagina)


# --- As páginas --------------------------------------------------------------

func mostrar(nome: String) -> void:
	pagina = nome
	for aba: String in abas:
		abas[aba].set_pressed_no_signal(aba == nome)
	for antigo in conteudo.get_children():
		conteudo.remove_child(antigo)
		antigo.queue_free()
	match nome:
		"Som":
			barra("Volume geral", Preferencias.valores.volume, 0.0, 1.0, func(v: float) -> void: Preferencias.mudar("volume", v))
			for canal: String in CANAIS:
				barra(CANAIS[canal], Som.volumes[canal], 0.0, 1.0, func(v: float) -> void:
					Som.mudar_volume(canal, v)
					if canal == "Efeitos":
						Som.tocar("vidro"))
			botao(conteudo, "Minhas músicas", mostrar_as_minhas)
			explicar("Traga uma música sua e peça a quem toca na vila. Ela também entra no sorteio do forró.")
		"Tela":
			if not OS.has_feature("mobile"):
				chave("Tela cheia", Som.tela_cheia, Som.mudar_tela_cheia)
			lista("Nitidez da imagem", "qualidade")
			lista("Limite de quadros", "quadros")
			chave("Sombras do sol", Preferencias.valores.sombras, func(sim: bool) -> void: Preferencias.mudar("sombras", sim))
			chave("Mostrar quadros por segundo", Preferencias.valores.medidor, func(sim: bool) -> void: Preferencias.mudar("medidor", sim))
		"Visão":
			barra("Brilho", Preferencias.valores.brilho, 0.6, 1.6, func(v: float) -> void: Preferencias.mudar("brilho", v))
			barra("Contraste", Preferencias.valores.contraste, 0.7, 1.5, func(v: float) -> void: Preferencias.mudar("contraste", v))
			lista("Modo daltônico", "daltonico")
			amostra()
			explicar("Escolha o modo em que as seis cores ficam mais fáceis de separar. No mapa pequeno, o perigo também muda de forma: vira um quadrado.")
		"Idioma":
			lista("Idioma do jogo", "idioma")
			lista("Legendas", "legendas")
			lista("Fundo das legendas", "fundo")
			lista("Letra das falas", "letras")
			explicar("As vozes são em português em qualquer idioma.")
		"Textos":
			lista("Falas nas cenas", "cenas")
			lista("Avisos na tela", "textos")
			lista("Tamanho do varal", "varal")
			lista("Nas conversas, as pessoas", "conversas")
			chave("Assombrações de noite (sem elas, a noite é só noite)", Preferencias.valores.assombros, func(sim: bool) -> void: Preferencias.mudar("assombros", sim))
			explicar("Cada aviso espera você ler e some. O menu guarda os últimos.")
		"Controles":
			barra("Velocidade da câmera", Preferencias.valores.camera, 0.4, 2.0, func(v: float) -> void: Preferencias.mudar("camera", v))
			chave("Inverter a câmera para cima e para baixo", Preferencias.valores.inverter, func(sim: bool) -> void: Preferencias.mudar("inverter", sim))
			var comandos: Array = DEDOS if Toque.get_node("Controles").ligado else Controle.botoes() if Controle.ligado else TECLAS
			for par: Array in comandos:
				legenda(par[0], par[1])
		"Sobre":
			explicar(tr("Versão %s") % Atualizador.versao)
			if Atualizador.ligado:
				chave("Procurar versão nova ao abrir o jogo", Preferencias.valores.atualizar, func(sim: bool) -> void: Preferencias.mudar("atualizar", sim))
				explicar(BUSCA)
			for texto in SOBRE:
				explicar(texto)


# Fica dentro da página Som. Uma aba a mais não caberia na tela.
func mostrar_as_minhas() -> void:
	for antigo in conteudo.get_children():
		conteudo.remove_child(antigo)
		antigo.queue_free()
	var minhas := preload("res://menu/minhas.gd").new()
	minhas.voltou.connect(mostrar.bind("Som"))
	conteudo.add_child(minhas)


# --- As peças de cada página -------------------------------------------------

func botao(pai: Node, texto: String, acao: Callable) -> Button:
	var novo := Button.new()
	novo.text = texto
	novo.pressed.connect(acao)
	pai.add_child(novo)
	return novo


# O nome à esquerda e o controle à direita.
func linha_de(texto: String, controle: Control) -> void:
	var linha := HBoxContainer.new()
	linha.custom_minimum_size.y = 46
	var nome := Label.new()
	nome.text = texto
	nome.size_flags_horizontal = SIZE_EXPAND_FILL
	linha.add_child(nome)
	controle.custom_minimum_size.x = 290
	controle.size_flags_vertical = SIZE_SHRINK_CENTER
	linha.add_child(controle)
	conteudo.add_child(linha)


func barra(texto: String, valor: float, minimo: float, maximo: float, acao: Callable) -> void:
	var nova := HSlider.new()
	nova.min_value = minimo
	nova.max_value = maximo
	nova.step = 0.05
	nova.value = valor
	nova.custom_minimum_size.y = 44
	nova.value_changed.connect(acao)
	linha_de(texto, nova)


func chave(texto: String, valor: bool, acao: Callable) -> void:
	var nova := CheckBox.new()
	nova.text = texto
	nova.button_pressed = valor
	nova.toggled.connect(acao)
	conteudo.add_child(nova)


# Um toque passa para o próximo valor da lista.
func lista(texto: String, nome: String) -> void:
	var novo := Button.new()
	novo.text = Preferencias.escrito(nome)
	novo.pressed.connect(func() -> void:
		Preferencias.proximo(nome)
		novo.text = Preferencias.escrito(nome))
	linha_de(texto, novo)


# As cores que mais se confundem, lado a lado, para escolher o modo olhando.
func amostra() -> void:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 6)
	for cor: Color in [Color("c8402c"), Color("6fa35a"), Color("b8862b"), Color("8a5a9e"), Color("3f78b5"), Color("4f9a94")]:
		var quadro := ColorRect.new()
		quadro.color = cor
		quadro.custom_minimum_size.y = 40
		quadro.size_flags_horizontal = SIZE_EXPAND_FILL
		linha.add_child(quadro)
	conteudo.add_child(linha)


func explicar(texto: String) -> void:
	var nova := Label.new()
	nova.text = texto
	nova.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nova.custom_minimum_size.x = LARGURA
	nova.add_theme_font_size_override("font_size", 18)
	conteudo.add_child(nova)


func legenda(tecla: String, faz: String) -> void:
	var linha := HBoxContainer.new()
	for texto: String in [tecla, faz]:
		var nova := Label.new()
		nova.text = texto
		nova.size_flags_horizontal = SIZE_EXPAND_FILL
		nova.custom_minimum_size.x = 260
		nova.add_theme_font_size_override("font_size", 18)
		if texto == tecla:
			nova.add_theme_font_override("font", preload("res://varal/alfa_slab_one.woff2"))
		linha.add_child(nova)
	conteudo.add_child(linha)


# --- Abrir e fechar ----------------------------------------------------------

func abrir() -> void:
	show()
	mostrar(pagina)
	abas[pagina].grab_focus()


func restaurar() -> void:
	Preferencias.restaurar()
	for canal: String in CANAIS:
		Som.mudar_volume(canal, VOLUMES[canal])
	mostrar(pagina)


func fechar() -> void:
	Som.guardar_opcoes()
	Preferencias.guardar()
	mostrar(pagina)  # fecha o que estiver aberto dentro da página, como uma música tocando
	hide()
	fechou.emit()
