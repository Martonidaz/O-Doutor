extends PanelContainer
# As opções de som e de tela. Serve no menu inicial e no menu da tecla M.

signal fechou

const NOMES := {"Musica": "Música", "Efeitos": "Efeitos e ambiente", "Voz": "Voz"}


func _ready() -> void:
	theme = preload("res://menu/tema.tres")
	custom_minimum_size = Vector2(460, 0)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 14)
	add_child(coluna)
	for canal: String in Som.CANAIS:
		var nome := Label.new()
		nome.text = NOMES[canal]
		coluna.add_child(nome)
		var barra := HSlider.new()
		barra.max_value = 1.0
		barra.step = 0.05
		barra.value = Som.volumes[canal]
		barra.custom_minimum_size.y = 28
		barra.value_changed.connect(func(valor: float) -> void:
			Som.mudar_volume(canal, valor)
			if canal == "Efeitos":
				Som.tocar("vidro"))
		coluna.add_child(barra)
	chave(coluna, "Falas com a voz do computador", Som.falar_de_verdade,
		func(valor: bool) -> void: Som.falar_de_verdade = valor)
	chave(coluna, "Tela cheia", Som.tela_cheia, Som.mudar_tela_cheia)
	if not OS.has_feature("mobile"):
		var minhas := Button.new()
		minhas.text = "Abrir a pasta das minhas músicas"
		minhas.tooltip_text = "Os arquivos .mp3 e .ogg desta pasta entram no sorteio do forró."
		minhas.pressed.connect(Som.abrir_minhas_musicas)
		coluna.add_child(minhas)
	var voltar := Button.new()
	voltar.text = "Voltar"
	voltar.pressed.connect(fechar)
	coluna.add_child(voltar)


func chave(coluna: VBoxContainer, texto: String, valor: bool, acao: Callable) -> void:
	var nova := CheckButton.new()
	nova.text = texto
	nova.button_pressed = valor
	nova.toggled.connect(acao)
	coluna.add_child(nova)


func abrir() -> void:
	show()
	find_next_valid_focus().grab_focus()


func fechar() -> void:
	Som.guardar_opcoes()
	hide()
	fechou.emit()
