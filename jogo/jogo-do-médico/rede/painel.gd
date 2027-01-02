extends PanelContainer
# A folha "Jogar junto": abre a vila, mostra as que estão abertas na rede e quem já chegou.
# Serve no menu inicial e no menu da tecla M, como as opções.

signal fechou
signal vai_escolher  # só no menu inicial: quem entrou numa vila escolhe o doutor

const LARGURA := 600.0
const TINTA := Color("1d1512")

var textos: Dictionary = Rede.textos
var conteudo := VBoxContainer.new()
var lista: VBoxContainer  # as vilas achadas
var voltar: Button
var desenhado := -1  # o estado da conexão que está na tela


func _ready() -> void:
	theme = preload("res://menu/tema_cordel.tres")
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 14)
	coluna.custom_minimum_size.x = LARGURA
	add_child(coluna)
	var titulo := escrever(coluna, textos.titulo, 28)
	titulo.add_theme_font_override("font", preload("res://varal/alfa_slab_one.woff2"))
	conteudo.add_theme_constant_override("separation", 8)
	coluna.add_child(conteudo)
	voltar = botao(coluna, textos.voltar, fechar)
	Rede.mudou.connect(func() -> void:
		if visible:
			atualizar())
	Input.joy_connection_changed.connect(func(_qual: int, _ligou: bool) -> void:
		if visible and Rede.ao_lado.lado_a_lado():
			atualizar())


func abrir() -> void:
	show()
	desenhado = -1
	atualizar()


func fechar() -> void:
	Rede.parar_de_procurar_se_sozinho()
	hide()
	fechou.emit()


# Enquanto se procura, só a lista de vilas muda. Refazer tudo apagaria o que está sendo escrito.
func atualizar() -> void:
	if Rede.estado == Rede.SOZINHO and desenhado == Rede.SOZINHO and Rede.recado == "":
		listar()
		return
	desenhado = Rede.estado
	for antigo in conteudo.get_children():
		conteudo.remove_child(antigo)
		antigo.queue_free()
	if Rede.recado != "":
		escrever(conteudo, Rede.recado, 18)
		Rede.recado = ""
	match Rede.estado:
		Rede.SOZINHO:
			pagina_sozinho()
		Rede.ENTRANDO:
			escrever(conteudo, textos.entrando, 20)
			botao(conteudo, textos.desistir, Rede.sair).grab_focus()
		_:
			pagina_junto()


func pagina_sozinho() -> void:
	var tem_internet: bool = Rede.servidor != ""
	escrever(conteudo, textos.explica + ("" if tem_internet else " " + textos.mesmo_wifi), 18)
	linha_do_nome()
	botao(conteudo, textos.abrir, Rede.abrir).grab_focus()
	if tem_internet:
		botao(conteudo, textos.abrir_na_internet, Rede.abrir_na_internet)
	if Rede.ao_lado.pode() and not Rede.ao_lado.e_o_segundo():
		botao(conteudo, textos.ao_lado.abrir, Rede.ao_lado.abrir_para_dois)
	escrever(conteudo, textos.abertas, 22)
	lista = VBoxContainer.new()
	conteudo.add_child(lista)
	var linha := linha_nova()
	var endereco := campo(linha, Rede.ultimo_endereco, textos.endereco_ou_codigo if tem_internet else textos.endereco)
	endereco.text_submitted.connect(Rede.entrar)
	botao(linha, textos.entrar, func() -> void: Rede.entrar(endereco.text))
	Rede.procurar()
	listar()


func linha_do_nome() -> void:
	var linha := linha_nova()
	escrever(linha, textos.seu_nome, 20).autowrap_mode = TextServer.AUTOWRAP_OFF
	var nome := campo(linha, "" if Rede.nome == Rede.Regras.NOME_COMUM else Rede.nome, Rede.Regras.NOME_COMUM)
	nome.max_length = Rede.Regras.LETRAS_DO_NOME
	nome.text_changed.connect(Rede.mudar_nome)


func listar() -> void:
	for antigo in lista.get_children():
		lista.remove_child(antigo)
		antigo.queue_free()
	if Rede.achadas.is_empty():
		escrever(lista, textos.procurando, 18)
	for endereco: String in Rede.achadas:
		var vila: Dictionary = Rede.achadas[endereco]
		var texto: String = textos.vila_de if vila.mesma_versao else textos.vila_outra_versao
		if vila.mesma_versao and vila.cheia:
			texto = textos.vila_cheia
		botao(lista, texto.format(vila), Rede.entrar.bind(endereco)).disabled = vila.cheia or not vila.mesma_versao


func pagina_junto() -> void:
	var dono: bool = Rede.estado == Rede.DONO
	var codigo: String = Rede.codigo_da_sala()
	escrever(conteudo, textos.visita if not dono else textos.dono if codigo == "" else textos.dono_na_internet, 18)
	if dono and codigo != "":
		escrever(conteudo, codigo.left(3) + " " + codigo.right(3), 40).auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
		botao(conteudo, textos.copiar, func() -> void: DisplayServer.clipboard_set(codigo))
	elif dono:
		var meus: Array[String] = Rede.Regras.de_casa(IP.get_local_addresses())
		escrever(conteudo, textos.sem_endereco if meus.is_empty() else "   ou   ".join(meus.slice(0, 2)), 26)
	if Rede.outros.is_empty():
		escrever(conteudo, textos.ninguem, 18)
	var na_vila: bool = Rede.vila() != null
	for quem: int in Rede.outros:
		var ficha: Dictionary = Rede.outros[quem]
		if not na_vila:
			escrever(conteudo, ficha.nome, 20)
			continue
		var porque: String = Rede.impedimento(quem)
		var texto: String = textos.ir_ate.format(ficha) if porque == "" else "%s: %s" % [ficha.nome, porque]
		botao(conteudo, texto, func() -> void:
			fechar()
			owner.alternar()  # fecha o menu, e o jogo volta a andar
			Rede.ir_ate(quem)).disabled = porque != ""
	pagina_ao_lado()
	var primeiro := voltar  # e não o de sair, que se apertaria sem querer
	if not na_vila:
		linha_do_nome()
		primeiro = botao(conteudo, textos.escolher_o_doutor, vai_escolher.emit)
	botao(conteudo, textos.fechar_a_vila if dono else textos.sair_da_vila, Rede.sair)
	primeiro.grab_focus()


# Dois jogadores neste computador: chamar o segundo, ou ver quem está com qual controle.
func pagina_ao_lado() -> void:
	var lado: Node = Rede.ao_lado
	if not lado.pode():
		return
	if not lado.lado_a_lado():
		botao(conteudo, textos.ao_lado.chamar, lado.chamar).disabled = Rede.outros.size() + 1 >= Rede.Regras.GENTE
		return
	var texto: String = textos.ao_lado.seu_teclado
	if Controle.lugar >= 0:
		texto = (textos.ao_lado.seu_controle if Controle.meu >= 0 else textos.ao_lado.falta_controle) % (Controle.lugar + 1)
	escrever(conteudo, texto, 18)
	botao(conteudo, textos.ao_lado.trocar, func() -> void:
		Controle.trocar()
		atualizar())


# --- As peças da folha -------------------------------------------------------

func escrever(pai: Node, texto: String, corpo: int) -> Label:
	var novo := Label.new()
	novo.text = texto
	novo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	novo.size_flags_horizontal = SIZE_EXPAND_FILL
	novo.add_theme_font_size_override("font_size", corpo)
	pai.add_child(novo)
	return novo


func botao(pai: Node, texto: String, acao: Callable) -> Button:
	var novo := Button.new()
	novo.text = texto
	novo.pressed.connect(acao)
	pai.add_child(novo)
	return novo


func linha_nova() -> HBoxContainer:
	var nova := HBoxContainer.new()
	nova.add_theme_constant_override("separation", 10)
	conteudo.add_child(nova)
	return nova


func campo(pai: Node, texto: String, exemplo: String) -> LineEdit:
	var novo := LineEdit.new()
	novo.text = texto
	novo.placeholder_text = exemplo
	novo.size_flags_horizontal = SIZE_EXPAND_FILL
	novo.custom_minimum_size.y = 44
	# Papel claro com letra escura, como o resto da folha.
	var papel := StyleBoxFlat.new()
	papel.bg_color = Color("fbf4e0")
	papel.border_color = TINTA
	papel.set_border_width_all(2)
	papel.set_content_margin_all(8)
	novo.add_theme_stylebox_override("normal", papel)
	var escolhido: StyleBoxFlat = papel.duplicate()
	escolhido.border_color = Color("9c2a20")
	escolhido.draw_center = false
	novo.add_theme_stylebox_override("focus", escolhido)
	for cor: String in ["font_color", "caret_color"]:
		novo.add_theme_color_override(cor, TINTA)
	novo.add_theme_color_override("font_placeholder_color", Color(TINTA, 0.55))
	pai.add_child(novo)
	return novo
