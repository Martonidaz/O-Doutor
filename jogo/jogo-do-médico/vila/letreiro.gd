extends RefCounted
# A letra de quem tem uma missão: a inicial do nome num disco, como nos jogos de cidade aberta.
# Disco cheio é história que espera por você agora. Disco vazado é história que ninguém começou.
# O mapa redondo e o mapa grande desenham a mesma letra.

const FONTE = preload("res://varal/alfa_slab_one.woff2")
const ESCURO := Color("1d1512")
const HISTORIA := Color("ffd76a")
const JORNADA := Color("8fe0ff")
const DOENTE := Color("a8e67a")
const LADO := 128  # pontos da imagem do disco
const TAMANHO := 0.0052  # metros por ponto: o disco fica com 66 centímetros
# O que vem antes do nome não serve de letra: seriam todos "S" de Seu e "D" de Dona.
const TRATAMENTOS: Array[String] = ["seu", "dona", "o", "a", "os", "as", "um", "uma", "doutor", "doutora", "mestre", "frei",
	"padre", "irmã", "coronel", "capitão", "tenente", "sargento", "major", "delegado", "mãe", "pai", "tio", "tia", "sinhá", "vó", "alufá", "irmão"]

static var discos := {}


# "Dona Zefa" é Z, "O vigia do curral" é V, e "Doutor" sozinho é D.
static func inicial(nome: String) -> String:
	var palavras := nome.split(" ", false)
	for palavra in palavras:
		if palavra.to_lower() not in TRATAMENTOS:
			return palavra.left(1).to_upper()
	return palavras[0].left(1).to_upper() if palavras else "?"


# O disco é branco para "modulate" lhe dar a cor. O escuro continua escuro: preto vezes qualquer cor é preto.
static func disco(cheio: bool) -> Texture2D:
	if discos.has(cheio):
		return discos[cheio]
	var imagem := Image.create(LADO, LADO, true, Image.FORMAT_RGBA8)
	var raio := LADO / 2.0 - 1.0
	for y in LADO:
		for x in LADO:
			var longe := Vector2(x + 0.5, y + 0.5).distance_to(Vector2.ONE * LADO / 2.0)
			var na_borda := clampf(longe - raio * 0.84, 0.0, 1.0)  # um ponto de mistura, para a borda sair macia
			var cor := Color.WHITE.lerp(ESCURO, na_borda) if cheio else ESCURO.lerp(Color.WHITE, na_borda)
			cor.a = clampf(raio - longe, 0.0, 1.0)
			imagem.set_pixel(x, y, cor)
	imagem.generate_mipmaps()
	discos[cheio] = ImageTexture.create_from_image(imagem)
	return discos[cheio]


static func criar(nome: String, cor: Color, cheio: bool) -> Node3D:
	var sinal := Node3D.new()
	sinal.name = "Sinal"
	sinal.set_meta("letra", inicial(nome))
	var fundo := Sprite3D.new()
	fundo.texture = disco(cheio)
	fundo.pixel_size = TAMANHO
	fundo.modulate = cor
	fundo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	fundo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sinal.add_child(fundo)
	var letra := Label3D.new()
	letra.text = inicial(nome)
	letra.font = FONTE
	letra.font_size = 80
	letra.pixel_size = TAMANHO
	letra.outline_size = 0
	letra.modulate = ESCURO if cheio else cor
	letra.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	letra.render_priority = 2  # a letra e o disco estão no mesmo lugar: ela é desenhada depois
	sinal.add_child(letra)
	return sinal


# O mesmo desenho num mapa, que é papel e não mundo.
static func desenhar(tela: CanvasItem, qual: String, onde: Vector2, raio: float, cor: Color, cheio: bool) -> void:
	tela.draw_circle(onde, raio, ESCURO)
	if cheio:
		tela.draw_circle(onde, raio - 1.5, cor)
	else:
		tela.draw_arc(onde, raio - 1.5, 0, TAU, 24, cor, 1.5, true)
	var corpo := roundi(raio * 1.35)
	tela.draw_string(FONTE, onde + Vector2(-raio, corpo * 0.36), qual, HORIZONTAL_ALIGNMENT_CENTER, raio * 2, corpo, ESCURO if cheio else cor)
