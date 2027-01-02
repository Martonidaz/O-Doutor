extends PanelContainer
# Criar um personagem: o corpo à esquerda, para ver, e as escolhas à direita.
# Os números e as listas estão em regras/criacao.gd, e quem desenha é vila/figurino.gd.

signal escolheu(quem: int, nomes: Array, ficha: Dictionary)
signal fechou

const Criacao = preload("res://regras/criacao.gd")
const Dupla = preload("res://regras/dupla.gd")
const Aparencia = preload("res://vila/aparencia.gd")
const Figurino = preload("res://vila/figurino.gd")
const Palco = preload("res://menu/palco.gd")
const Quem = preload("res://menu/quem.gd")
const LETRA := 16
const TOQUE := 40.0  # a menor altura de um botão para o dedo acertar
const GIRA := 0.35  # quanto o boneco vira, por segundo, para se ver de lado

var textos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/criacao.json"))
var quem: int = Dupla.ELE
var nomes: Array = Dupla.NOMES.duplicate()
var corpo: Dictionary = Criacao.corpo_novo(Dupla.ELE)
var penteado := "curto"
var origem: String = Criacao.PARA_ESCOLHER[0]
var tons: Array[Button] = []
var sexos: Array[Button] = []
var valores := {}  # o campo e a etiqueta que mostra o que foi escolhido
var campo: LineEdit
var historia: Label
var irmao: Label
var comecar := Button.new()
var palco := Palco.new()
var boneco: Node3D


func _ready() -> void:
	theme = preload("res://menu/tema_cordel.tres")
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 6)
	add_child(coluna)
	Quem.escrever(coluna, textos.tela.titulo, 26).add_theme_font_override("font", preload("res://varal/alfa_slab_one.woff2"))
	Quem.escrever(coluna, textos.tela.texto, 14)
	var lados := HBoxContainer.new()
	lados.add_theme_constant_override("separation", 20)
	coluna.add_child(lados)
	lados.add_child(lado_do_corpo())
	lados.add_child(lado_das_escolhas())
	var embaixo := HBoxContainer.new()
	embaixo.add_theme_constant_override("separation", 14)
	coluna.add_child(embaixo)
	for par: Array in [[botao(textos.tela.voltar), fechar], [botao(textos.tela.sortear), sortear], [comecar, terminar]]:
		par[0].size_flags_horizontal = SIZE_EXPAND_FILL
		par[0].pressed.connect(par[1])
		embaixo.add_child(par[0])


func lado_do_corpo() -> VBoxContainer:
	var lado := VBoxContainer.new()
	lado.custom_minimum_size.x = 300
	palco.custom_minimum_size.y = 290
	palco.size_flags_vertical = SIZE_EXPAND_FILL
	palco.camera.position = Vector3(0, 1.05, 4.7)
	palco.camera.rotation_degrees.x = -1.5
	boneco = palco.por()
	lado.add_child(palco)
	var dois := HBoxContainer.new()
	lado.add_child(dois)
	var grupo := ButtonGroup.new()
	for i in 2:
		var novo := botao(textos.tela.sexo[i])
		novo.toggle_mode = true
		novo.button_group = grupo
		novo.size_flags_horizontal = SIZE_EXPAND_FILL
		novo.pressed.connect(ser.bind(i))
		dois.add_child(novo)
		sexos.append(novo)
	var linha := HBoxContainer.new()
	lado.add_child(linha)
	Quem.escrever(linha, textos.tela.nome, LETRA).autowrap_mode = TextServer.AUTOWRAP_OFF
	campo = Quem.campo(linha, Dupla.ELE, func() -> void:
		nomes[quem] = Dupla.limpar_nome(campo.text, quem)
		escrever_os_nomes())
	campo.size_flags_horizontal = SIZE_EXPAND_FILL
	return lado


func lado_das_escolhas() -> VBoxContainer:
	var lado := VBoxContainer.new()
	lado.custom_minimum_size.x = 560
	lado.add_theme_constant_override("separation", 3)
	Quem.escrever(lado, textos.tela.campos.pele, LETRA)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 4)
	lado.add_child(fila)
	var grupo := ButtonGroup.new()
	for tom in Criacao.TONS:
		tons.append(amostra(Color(Aparencia.PELES[tom])))
		tons[tom].button_group = grupo
		tons[tom].tooltip_text = "%d" % (tom + 1)
		tons[tom].pressed.connect(func() -> void:
			corpo.pele = tom
			vestir())
		fila.add_child(tons[tom])
	var grade := GridContainer.new()
	grade.columns = 2
	grade.add_theme_constant_override("h_separation", 16)
	grade.add_theme_constant_override("v_separation", 3)
	lado.add_child(grade)
	for qual: String in ["altura", "peso", "rosto", "nariz", "olhos", "cabelo", "penteado"]:
		grade.add_child(seletor(textos.tela.campos[qual], qual))
	lado.add_child(seletor(textos.tela.origem, "origem"))
	historia = Quem.escrever(lado, "", 14)
	historia.custom_minimum_size.y = 62  # três linhas: a folha não pula quando a história muda
	irmao = Quem.escrever(lado, "", 14)
	return lado


# O nome da escolha em cima, e embaixo duas setas com o valor no meio. Serve para o dedo, o rato e o controle.
func seletor(nome: String, qual: String) -> VBoxContainer:
	var tudo := VBoxContainer.new()
	tudo.size_flags_horizontal = SIZE_EXPAND_FILL
	tudo.add_theme_constant_override("separation", 0)
	Quem.escrever(tudo, nome, 14)
	var linha := HBoxContainer.new()
	tudo.add_child(linha)
	for passo: int in [-1, 1]:
		var seta := botao("<" if passo < 0 else ">")
		seta.custom_minimum_size.x = 48
		seta.pressed.connect(andar.bind(qual, passo))
		linha.add_child(seta)
		if passo < 0:
			var valor := Quem.escrever(linha, "", LETRA)
			valor.size_flags_horizontal = SIZE_EXPAND_FILL
			valor.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			valor.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			valores[qual] = valor
	return tudo


func botao(texto: String) -> Button:
	var novo := Button.new()
	novo.text = texto
	novo.custom_minimum_size.y = TOQUE
	return novo


func amostra(cor: Color) -> Button:
	var novo := Button.new()
	novo.toggle_mode = true
	novo.custom_minimum_size = Vector2(48, TOQUE)
	for estado: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		var papel := StyleBoxFlat.new()
		papel.bg_color = cor
		papel.draw_center = estado != "focus"
		papel.set_corner_radius_all(4)
		papel.border_color = Color("9c2a20") if estado in ["pressed", "hover_pressed", "focus"] else Quem.TINTA
		papel.set_border_width_all(4 if estado in ["pressed", "hover_pressed", "focus"] else 1)
		novo.add_theme_stylebox_override(estado, papel)
	return novo


# --- Abrir e fechar ----------------------------------------------------------

func abrir(qual: int, com_nomes: Array) -> void:
	show()
	palco.ligar(true)
	nomes = com_nomes.duplicate()
	ser(qual)
	sexos[qual].grab_focus()


func fechar() -> void:
	hide()
	palco.ligar(false)
	fechou.emit()


func terminar() -> void:
	escolheu.emit(quem, nomes, ficha())


func ficha() -> Dictionary:
	return {"origem": origem, "corpo": corpo.duplicate(), "cabelo": penteado}


func _process(delta: float) -> void:
	if visible:
		boneco.rotation.y = sin(Time.get_ticks_msec() / 1000.0 * GIRA * 2.0) * 0.7 if delta > 0 else 0.0


# --- Escolher ----------------------------------------------------------------

# Trocar de sexo muda a altura e o penteado de costume, e deixa o resto como estava.
func ser(qual: int) -> void:
	quem = qual
	sexos[qual].button_pressed = true
	corpo.altura = Criacao.ALTURA_DE_SEMPRE[qual]
	penteado = Dupla.corpo_novo(qual, true).aparencia.cabelo
	campo.placeholder_text = Dupla.NOMES[qual]
	campo.text = nomes[qual]
	vestir()


func lista_de(qual: String) -> Array:
	match qual:
		"peso": return Criacao.PESOS
		"rosto": return Criacao.ROSTOS
		"nariz": return Criacao.NARIZES
		"olhos": return Criacao.OLHOS
		"cabelo": return Criacao.CABELOS_COR
		"penteado": return Criacao.PENTEADOS
	return Criacao.PARA_ESCOLHER


# A altura anda de 5 em 5 centímetros e para nas pontas. As listas dão a volta.
func andar(qual: String, passo: int) -> void:
	if qual == "altura":
		corpo.altura = clampf(snappedf(corpo.altura + passo * Criacao.PASSO_DA_ALTURA, 0.01), Criacao.ALTURA.x, Criacao.ALTURA.y)
	else:
		var lista := lista_de(qual)
		por(qual, lista[posmod(lista.find(agora(qual)) + passo, lista.size())])
	vestir()


func agora(qual: String) -> Variant:
	return penteado if qual == "penteado" else origem if qual == "origem" else corpo[qual]


func por(qual: String, valor: Variant) -> void:
	match qual:
		"penteado": penteado = valor
		"origem": origem = valor
		_: corpo[qual] = valor


# Sorteia o corpo e o passado. O sexo e o nome ficam: são os que a pessoa já disse.
func sortear() -> void:
	corpo.pele = randi() % Criacao.TONS
	corpo.altura = snappedf(randfn(Criacao.ALTURA_DE_SEMPRE[quem], 0.07), Criacao.PASSO_DA_ALTURA)
	corpo.altura = clampf(corpo.altura, Criacao.ALTURA.x, Criacao.ALTURA.y)
	for qual: String in ["peso", "rosto", "nariz", "olhos", "cabelo", "penteado", "origem"]:
		por(qual, lista_de(qual).pick_random())
	vestir()


# --- Mostrar -----------------------------------------------------------------

func vestir() -> void:
	tons[corpo.pele].button_pressed = true
	var roupa: Dictionary = Dupla.corpo_novo(quem, true).aparencia
	# Sem o chapéu, que esconderia o cabelo que a pessoa está escolhendo.
	Figurino.arrumar(boneco, roupa.merged({"ela": quem == Dupla.ELA, "corpo": corpo, "cabelo": penteado, "chapeu": "sem_chapeu"}, true))
	boneco.tem_maleta = true
	var t: Dictionary = textos.tela
	valores.altura.text = ("%.2f" % corpo.altura).replace(".", "," if TranslationServer.get_locale().begins_with("pt") else ".") + " m"
	valores.peso.text = (t.pesos_dela if quem == Dupla.ELA else t.pesos)[Criacao.PESOS.find(corpo.peso)]
	valores.rosto.text = t.rostos[Criacao.ROSTOS.find(corpo.rosto)]
	valores.nariz.text = t.narizes[Criacao.NARIZES.find(corpo.nariz)]
	valores.olhos.text = t.olhos[Criacao.OLHOS.find(corpo.olhos)]
	valores.cabelo.text = t.cabelos[Criacao.CABELOS_COR.find(corpo.cabelo)]
	valores.penteado.text = t.penteados[penteado]
	var passado: Dictionary = textos.origens[origem]
	valores.origem.text = passado.get("nome_dela", passado.nome) if quem == Dupla.ELA else passado.nome
	historia.text = passado.historia
	escrever_os_nomes()


func escrever_os_nomes() -> void:
	var t: Dictionary = textos.tela
	comecar.text = t.comecar.format({"nome": Dupla.proteger(nomes[quem], Partida.meu_nome())})
	irmao.text = (t.irma if quem == Dupla.ELE else t.irmao).format({"nome": Dupla.proteger(nomes[1 - quem], Partida.meu_nome())})
