extends Control
# O mapa inteiro, em papel de cordel. Só aparece desenhado o que o médico já viu de perto.
# O sul fica à direita, porque o mundo é comprido e a tela é larga.

const Descoberta = preload("res://regras/descoberta.gd")
const Cidades = preload("res://regras/cidades.gd")
const Lugares = preload("res://regras/lugares.gd")
const Calendario = preload("res://regras/calendario.gd")
const Letreiro = preload("res://vila/letreiro.gd")
const Minimapa = preload("res://vila/minimapa.gd")
const FONTE = preload("res://varal/alfa_slab_one.woff2")
const TINTA := Color("1d1512")
const PAPEL := Color("e8d6ab")
const ESCURO := Color("b39a6b")
const MARGEM := 34.0

var vila: Node3D
var espera := 0.0
var nevoa := ImageTexture.new()
var desenhada := -1  # quantos quadrados a névoa já descobriu, para só refazer quando muda


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	texture_filter = TEXTURE_FILTER_LINEAR
	hide()


func _process(delta: float) -> void:
	if vila == null:
		return
	espera -= delta
	if espera > 0:
		return
	espera = 0.5
	var onde: Vector3 = vila.jogador.global_position
	if onde.x < 60 and not vila.cena.tocando:
		Descoberta.ver(Partida.mapa_visto, onde)


func abrir() -> void:
	vila.abrir_painel()
	Som.tocar("folhas")
	refazer_a_nevoa()
	show()
	queue_redraw()


func fechar() -> void:
	hide()
	vila.fechar_painel()


# Com o mapa aberto, qualquer tecla de sair, clique ou toque fecha.
func _input(evento: InputEvent) -> void:
	if not visible:
		return
	# O Godot repete cada toque como um clique: o toque que abriu o mapa não pode fechá-lo em seguida.
	var tocou: bool = (evento is InputEventMouseButton or evento is InputEventScreenTouch) and evento.pressed and evento.device != InputEvent.DEVICE_ID_EMULATION
	if tocou or evento.is_action_pressed("mapa") or evento.is_action_pressed("ui_cancel") or evento.is_action_pressed("menu") or evento.is_action_pressed("falar"):
		get_viewport().set_input_as_handled()
		fechar()


# Cada quadrado do mundo vira um ponto de uma imagem de 69 por 12. Esticada na tela,
# a placa mistura os pontos vizinhos, e a borda da névoa sai macia sem conta nenhuma.
func refazer_a_nevoa() -> void:
	var vistos := Partida.mapa_visto.count(1)
	if vistos == desenhada:
		return
	desenhada = vistos
	var imagem := Image.create(Descoberta.LINHAS, Descoberta.COLUNAS, false, Image.FORMAT_RGBA8)
	for linha in Descoberta.LINHAS:
		for coluna in Descoberta.COLUNAS:
			var visto: bool = Partida.mapa_visto[Descoberta.posicao(coluna, linha)] == 1
			# O leste fica em cima: a coluna conta de baixo para cima.
			imagem.set_pixel(linha, Descoberta.COLUNAS - 1 - coluna, Color(ESCURO, 0.0 if visto else 1.0))
	nevoa.set_image(imagem)


# --- Do mundo para o papel ---------------------------------------------------

func folha() -> Rect2:
	return Rect2(MARGEM, 96, size.x - MARGEM * 2, size.y - 96 - 178)


# O comprido do mundo (z) vira a largura do papel. O leste (x positivo) fica em cima.
func no_papel(lugar: Vector3) -> Vector2:
	var papel := folha()
	var comprido := Descoberta.LINHAS * Descoberta.LADO
	var largo := Descoberta.COLUNAS * Descoberta.LADO
	return papel.position + Vector2((lugar.z - Descoberta.NORTE) / comprido * papel.size.x, (0.5 - lugar.x / largo) * papel.size.y)


func faixa(de: Vector3, ate: Vector3, cor: Color) -> void:
	var a := no_papel(de)
	draw_rect(Rect2(a, no_papel(ate) - a).abs(), cor)


func escrever(texto: String, onde: Vector2, corpo: int, cor := TINTA, meio := true) -> void:
	texto = tr(texto)
	var largura := FONTE.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo).x
	draw_string(FONTE, onde - Vector2(largura / 2 if meio else 0.0, 0), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo, cor)


func icone(nome: String, lugar: Vector3, lado := 24.0) -> void:
	var folha_dele: Texture2D = Minimapa.FOLHA
	var i := Minimapa.ICONES.find(nome)
	if i < 0:
		folha_dele = Minimapa.MAIS
		i = Minimapa.MAIS_ICONES.find(nome)
	if i < 0:
		folha_dele = Minimapa.DAS_ANDANCAS
		i = Minimapa.LUGARES_DE_ANDAR.find(nome)
	draw_texture_rect_region(folha_dele, Rect2(no_papel(lugar) - Vector2.ONE * lado / 2, Vector2.ONE * lado), Rect2(i % 4 * 64, i / 4 * 64, 64, 64))


func visto(lugar: Vector3) -> bool:
	return Descoberta.visto(Partida.mapa_visto, lugar)


func _draw() -> void:
	if vila == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("2a1f17"))
	draw_rect(Rect2(14, 14, size.x - 28, size.y - 28), PAPEL)
	draw_rect(Rect2(20, 20, size.x - 40, size.y - 40), TINTA, false, 3.0)
	var textos: Dictionary = vila.jornada.textos.mapa
	escrever(textos.titulo, Vector2(size.x / 2, 66), 32)
	escrever(textos.visto % Descoberta.por_cento(Partida.mapa_visto), Vector2(size.x / 2, 88), 15)
	desenhar_o_chao()
	draw_texture_rect(nevoa, folha(), false)
	desenhar_os_lugares()
	draw_rect(folha(), TINTA, false, 2.0)
	desenhar_a_legenda(textos)


func desenhar_o_chao() -> void:
	var beira := Cidades.LARGURA
	draw_rect(folha(), Color("d9bd86"))
	faixa(Vector3(-60, 0, Lugares.RIO - 4), Vector3(60, 0, Lugares.RIO + 4), Color("6f9fa3"))
	faixa(Vector3(-60, 0, Cidades.FIM_DO_MATO), Vector3(60, 0, 612), Color("f0e2b8"))
	faixa(Vector3(-60, 0, 612), Vector3(60, 0, 646), Color("4f8f9d"))
	faixa(Vector3(-3, 0, -30), Vector3(3, 0, 598), Color("c79a5c"))
	for z: float in Lugares.TRAVESSAS:
		faixa(Vector3(-beira + 18, 0, z - 1.5), Vector3(beira - 18, 0, z + 1.5), Color("c79a5c"))
	desenhar_os_trilhos()
	for casa: Node3D in vila.get_node("Casas").get_children():
		draw_rect(Rect2(no_papel(casa.global_position) - Vector2(4, 7), Vector2(8, 14)), Color("7a4a30"))
	for lado: float in [-1.0, 1.0]:  # os sobrados
		for z: float in [-22.0, -14.6, 7.6, 20.0]:
			draw_rect(Rect2(no_papel(Cidades.LISTA[4].centro + Vector3(8.6 * lado, 0, z)) - Vector2(6, 9), Vector2(12, 18)), Color("4a5f6a"))
	for z: float in Cidades.PORTEIRAS:
		draw_line(no_papel(Vector3(-beira, 0, z)), no_papel(Vector3(beira, 0, z)), Color(TINTA, 0.45), 1.5)


# Uma linha com um traço atravessado a cada 5 metros, como nos mapas de verdade.
func desenhar_os_trilhos() -> void:
	var zs: Array = range(Minimapa.Trem.ESTACOES.size()).filter(func(i: int) -> bool:
		return Minimapa.Trem.funciona(i, Partida)).map(func(i: int) -> float: return Minimapa.Trem.ESTACOES[i].z)
	draw_line(no_papel(Vector3(Minimapa.Trem.TRILHO, 0, zs.min())), no_papel(Vector3(Minimapa.Trem.TRILHO, 0, zs.max())), TINTA, 2.0)
	for z in range(int(zs.min()), int(zs.max()), 5):
		var meio := no_papel(Vector3(Minimapa.Trem.TRILHO, 0, z))
		draw_line(meio - Vector2(0, 4), meio + Vector2(0, 4), TINTA, 1.5)


func desenhar_os_lugares() -> void:
	for i in Cidades.LISTA.size():
		var centro: Vector3 = Cidades.LISTA[i].centro
		var pe := Vector2(no_papel(centro).x, folha().end.y - 10)  # embaixo, longe dos trilhos
		escrever(Cidades.LISTA[i].nome if visto(centro) else "?", pe, 19 if visto(centro) else 26)
		if visto(centro):
			icone("consultorio", centro + vila.get_node("Consultorio").position, 20.0)
	for z: float in Cidades.PORTEIRAS:
		if visto(Vector3(0, 0, z)):
			icone("porteira", Vector3(0, 0, z), 20.0)
	for id: String in Lugares.LISTA:
		if visto(Lugares.LISTA[id].centro):
			icone(id, Lugares.LISTA[id].centro, 22.0)
	for onde: Vector3 in Lugares.SAGRADOS.values():
		if visto(onde):
			icone("fe", onde)
	for id: String in Lugares.CAPITAL:
		if visto(Lugares.CAPITAL[id].centro):
			icone(id, Lugares.CAPITAL[id].centro)
	for item: Array in vila.andancas.no_mapa():
		icone(item[0], item[1])
	for rival: Node3D in vila.passatempos.rivais.values():
		if visto(rival.global_position):
			icone("argola", rival.global_position, 16.0)
	if visto(Vector3(-20, 0, 604)):
		icone("jangada", Vector3(-20, 0, 604))
	for i in Minimapa.Trem.ESTACOES.size():
		var estacao := Vector3(Minimapa.Trem.TRILHO, 0, Minimapa.Trem.ESTACOES[i].z)
		if Minimapa.Trem.funciona(i, Partida) and visto(estacao):
			icone("trem", estacao)
	for item: Array in vila.politica.no_mapa() + vila.caminhos.no_mapa(true):
		if item[2] or visto(item[1]):  # a urna e o júri todo mundo sabe onde ficam
			icone(item[0], item[1], 28.0 if item[2] else 22.0)
	icone("capela", vila.get_node("Capela").global_position, 22.0)
	icone("bento", vila.get_node("PortaDoBento").global_position, 24.0)
	for animal: Node3D in vila.montarias.todos():
		if visto(animal.global_position):
			icone(Minimapa.DE_MONTAR.get(animal.tipo, "cavalo"), animal.global_position, 20.0)
	for id: String in vila.jornada.gente:
		var m: Dictionary = vila.jornada.missao(id)
		var alguem: Node3D = vila.jornada.gente[id]
		# Missão começada aparece até no escuro: alguém explicou o caminho.
		if not m.get("fe", false) and (visto(alguem.global_position) or Partida.jornada.get(id, 0) > 0):
			Letreiro.desenhar(self, Letreiro.inicial(alguem.get_meta("quem")), no_papel(alguem.global_position), 13.0, Letreiro.JORNADA, Partida.jornada.get(id, 0) > 0)
	for marca: Dictionary in vila.missoes.no_mapa():
		if visto(marca.lugar) or marca.prende:
			Letreiro.desenhar(self, marca.letra, no_papel(marca.lugar), 12.0, marca.cor, marca.prende)
	if vila.cena.espera_na_rua():
		Letreiro.desenhar(self, vila.cena.letra(), no_papel(vila.cena.palco.global_position), 14.0, Letreiro.HISTORIA, true)
	elif vila.cena.convite:
		Letreiro.desenhar(self, vila.cena.convite.get_node("Sinal").get_meta("letra"), no_papel(vila.cena.convite.global_position), 14.0, Letreiro.HISTORIA, true)
	if Partida.tem_paciente():
		Letreiro.desenhar(self, Letreiro.inicial(vila.ficha.nome), no_papel(vila.tonho.global_position), 13.0, Letreiro.DOENTE, true)
	eu()


# A seta branca é você, virada para onde o boneco olha.
func eu() -> void:
	var onde: Vector3 = vila.jogador.global_position
	if onde.x > 60:  # dentro de casa: a sala fica fora do mapa
		onde = vila.get_node("PortaDoBento").global_position
	var frente: Vector3 = vila.jogador.boneco.global_basis.z
	var giro := Vector2(frente.z, -frente.x).angle()
	var ponta := no_papel(onde)
	var seta := PackedVector2Array()
	for canto: Vector2 in [Vector2(13, 0), Vector2(-9, 8), Vector2(-4, 0), Vector2(-9, -8)]:
		seta.append(ponta + canto.rotated(giro))
	draw_colored_polygon(seta, Color.WHITE)
	seta.append(seta[0])
	draw_polyline(seta, TINTA, 2.0, true)


func desenhar_a_legenda(textos: Dictionary) -> void:
	var y := folha().end.y + 28
	escrever(textos.norte, Vector2(MARGEM, y), 14, TINTA, false)
	var sul: float = FONTE.get_string_size(tr(textos.sul), HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	escrever(textos.sul, Vector2(size.x - MARGEM - sul, y), 14, TINTA, false)
	var linhas: Array[String] = vila.politica.andamento()
	linhas.append_array(vila.caminhos.andamento())
	linhas.append_array(vila.jornada.andamento())
	linhas.append_array(vila.missoes.diario())
	if linhas.is_empty():
		linhas.append(textos.nada)
	var letra := get_theme_default_font()
	for i in mini(linhas.size(), 5):
		draw_string(letra, Vector2(MARGEM, y + 26 + 21 * i), tr(linhas[i]), HORIZONTAL_ALIGNMENT_LEFT, size.x - MARGEM * 2, 16, TINTA)
	escrever(textos.fechar, Vector2(size.x / 2, y), 14)
