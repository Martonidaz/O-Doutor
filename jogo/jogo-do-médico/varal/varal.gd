extends Control
# O varal de cordel: folhetos presos num barbante, cada um com uma xilogravura e um número.
# Ele só lê a Partida e desenha. Quando um número muda, o folheto balança e mostra a diferença.

const Calendario = preload("res://regras/calendario.gd")
const Tempo = preload("res://regras/tempo.gd")
const FONTE = preload("res://varal/alfa_slab_one.woff2")
# Uma imagem só, com 28 casas em 7 linhas de 4. Quem a desenha é ferramentas/gerar_xilogravuras.py.
const FOLHA = preload("res://varal/xilogravuras.svg")
const ICONES: Array[String] = ["data", "sol", "lua", "dinheiro", "vida", "fama", "honra", "medicina",
	"oratoria", "plantas", "alquimia", "ervas", "garrafas", "doses", "papel", "prendedor",
	"intimidacao", "prescrever", "carisma", "saude", "vigor", "montaria", "fome", "sede",
	"animais"]
const CASAS := Vector2(4, 7)

const TINTA := Color("1d1512")
const GANHO := Color("1c5a34")
const PERDA := Color("8f1d14")
const PAPEIS := {
	"data": Color("efe2c0"), "hora": Color("efe2c0"), "dinheiro": Color("ecc65a"),
	"vida": Color("e9a196"), "fama": Color("e9a196"), "honra": Color("e9a196"),
	"fome": Color("e9a196"), "sede": Color("e9a196"),
	"medicina": Color("a9c98f"), "oratoria": Color("a9c98f"), "plantas": Color("a9c98f"), "alquimia": Color("a9c98f"),
	"intimidacao": Color("a9c98f"), "carisma": Color("a9c98f"), "prescrever": Color("a9c98f"),
	"saude": Color("a9c98f"), "vigor": Color("a9c98f"), "montaria": Color("a9c98f"), "animais": Color("a9c98f"),
	"ervas": Color("9cc6cf"), "garrafas": Color("9cc6cf"), "doses": Color("9cc6cf"),
}
const PAPEL_DE_PERIGO := Color("e0593f")  # a vida abaixo de 40, a fome e a sede que já atrapalham
const TITULOS := {
	"data": "DATA", "hora": "HORAS", "dinheiro": "MIL-RÉIS", "vida": "VIDA", "fama": "FAMA", "honra": "HONRA",
	"fome": "FOME", "sede": "SEDE",
	"medicina": "EXAMINAR", "oratoria": "PERSUASÃO", "plantas": "PLANTAS", "alquimia": "ALQUIMIA",
	"ervas": "ERVAS", "garrafas": "TÔNICOS", "doses": "DOSES",
}
# No barbante de cima, em três grupos. O da mala desce pela direita, abaixo dos botões de toque.
const GRUPOS := [["data", "hora", "dinheiro"], ["vida", "fome", "sede", "fama", "honra"], ["medicina", "oratoria", "plantas", "alquimia"]]
const MALA := ["ervas", "garrafas", "doses"]

const FOLHETO := Vector2(72, 84)
const LARGURA_DA_DATA := 124.0
const VAO := 3.0
const VAO_DE_GRUPO := 11.0
const ESQUERDA := 330.0  # antes disso fica o medidor de quadros, quando ligado
const DIREITA := 130.0  # depois disso fica o botão de menu do celular
const TOPO := 13.0
const TOPO_DA_MALA := 238.0
const BALANCO := 1.6  # segundos

var vila: Node3D
var escala: float = Preferencias.valores.varal  # o tamanho do varal inteiro: 1.0 é o desenho original
var espera := 0.0
var valores := {}  # o que está escrito em cada folheto
var mudou := {}  # nome: {"falta": segundos de balanço, "quanto": a diferença}


func _ready() -> void:
	Preferencias.mudou.connect(func(_nome: String) -> void:
		escala = Preferencias.valores.varal
		queue_redraw())


func _process(delta: float) -> void:
	if vila == null:
		return
	visible = aparece()
	if not visible:
		return  # o que mudar durante a conversa balança quando ela acabar
	for nome: String in mudou.keys():
		mudou[nome].falta -= delta
		if mudou[nome].falta <= 0:
			mudou.erase(nome)
		queue_redraw()
	espera -= delta
	if espera <= 0:
		espera = 0.1
		conferir()


# Some quando a tela é de outra coisa: a consulta, um painel aberto, o passeio ou uma cena da história.
func aparece() -> bool:
	if vila.painel.visible or vila.lugar_da_consulta.get_child_count() > 0 or vila.passeio.tocando:
		return false
	return vila.tiroteio.ligado or not vila.cena.tocando


# Compara com o que está escrito. Se nada mudou, não desenha de novo.
func conferir() -> void:
	var novos := ler()
	if novos == valores:
		return
	for nome: String in valores:
		if nome not in ["data", "hora"] and novos[nome] != valores[nome]:
			mudou[nome] = {"falta": BALANCO, "quanto": novos[nome] - valores[nome]}
	valores = novos
	queue_redraw()


func ler() -> Dictionary:
	var tudo := {
		"data": Partida.data, "hora": Calendario.escrever_hora(vila.ceu.hora), "dinheiro": Partida.dinheiro,
		"vida": Partida.vida, "fome": Partida.fome, "sede": Partida.sede, "fama": Partida.fama, "honra": Partida.honra,
		"ervas": Partida.mala.ervas, "garrafas": Partida.mala.garrafas + Partida.mala.especiais, "doses": Partida.mala.doses,
	}
	for habilidade: String in GRUPOS[2]:
		tudo[habilidade] = Partida.pontos[habilidade]
	return tudo


func escrito(nome: String) -> String:
	if nome == "data":
		return Calendario.escrever(valores.data)
	if nome in Partida.HABILIDADES:
		return "NÍVEL %d" % Partida.nivel_para(valores[nome])
	return str(valores[nome])


func icone(nome: String) -> String:
	if nome == "hora":
		return "lua" if Tempo.de_noite(vila.ceu.hora) else "sol"
	return nome


# --- Onde fica cada folheto ---------------------------------------------------

func tamanho(nome: String) -> Vector2:
	return Vector2(LARGURA_DA_DATA, FOLHETO.y) if nome == "data" else FOLHETO


func largura_total() -> float:
	var soma := LARGURA_DA_DATA - FOLHETO.x + VAO_DE_GRUPO * (GRUPOS.size() - 1)
	for grupo: Array in GRUPOS:
		soma += FOLHETO.x * grupo.size() + VAO * (grupo.size() - 1)
	return soma * escala


# No meio da tela, se couber. Senão, encosta no medidor ou no botão de menu.
func comeco() -> float:
	return maxf(ESQUERDA if Preferencias.valores.medidor else 14.0, minf((size.x - largura_total()) / 2, size.x - DIREITA - largura_total()))


# O barbante cede no meio, como uma parábola: t vai de -1 a 1, e t * t vale 1 nas pontas e 0 no meio.
func altura_do_barbante(x: float) -> float:
	var t := (x - comeco()) / largura_total() * 2 - 1
	return TOPO - 6 * t * t


# O ponto de cima de cada folheto, no meio, onde fica o prendedor.
func lugares() -> Dictionary:
	var onde := {}
	var x := comeco()
	for grupo: Array in GRUPOS:
		for nome: String in grupo:
			var meio := x + tamanho(nome).x * escala / 2
			onde[nome] = Vector2(meio, altura_do_barbante(meio))
			x += (tamanho(nome).x + VAO) * escala
		x += (VAO_DE_GRUPO - VAO) * escala
	for i in MALA.size():
		onde[MALA[i]] = Vector2(meio_da_mala(), TOPO_DA_MALA + i * (FOLHETO.y + 5) * escala)
	return onde


# A margem da direita encolhe junto com o folheto.
func meio_da_mala() -> float:
	return size.x - 18 - FOLHETO.x / 2 * escala


# --- O desenho ---------------------------------------------------------------

# Primeiro todas as figuras, depois todas as letras: o que usa a mesma imagem sai em um pedido só.
func _draw() -> void:
	if valores.is_empty():
		return
	var onde := lugares()
	var barbante := PackedVector2Array()
	for i in 25:
		var x := lerpf(comeco() - 14, comeco() + largura_total() + 14, i / 24.0)
		barbante.append(Vector2(x, altura_do_barbante(x)))
	draw_polyline(barbante, Color("d9c49a"), 2.0, true)
	draw_line(Vector2(meio_da_mala(), TOPO_DA_MALA - 14), onde[MALA[-1]], Color("d9c49a"), 2.0, true)
	for nome: String in onde:
		girar(nome, onde[nome])
		desenhar_figuras(nome)
	for nome: String in onde:
		girar(nome, onde[nome])
		desenhar_letras(nome)


# Um pêndulo que perde força: o seno vai e volta, e a multiplicação por "falta" o acalma.
func girar(nome: String, lugar: Vector2) -> void:
	var giro := 0.0
	if mudou.has(nome):
		var falta: float = mudou[nome].falta / BALANCO
		giro = sin((1.0 - falta) * 22.0) * 0.16 * falta
	draw_set_transform(lugar, giro, Vector2.ONE * escala)


func desenhar_figuras(nome: String) -> void:
	var medida := tamanho(nome)
	var papel := Rect2(Vector2(-medida.x / 2, 0), medida)
	var cor: Color = PAPEIS[nome]
	if nome == "vida" and valores.vida < 40 or nome in ["fome", "sede"] and valores[nome] >= Partida.Habilidades.APERTA:
		cor = PAPEL_DE_PERIGO
	figura(self, "papel", Rect2(papel.position + Vector2(2, 3), medida), Color(0, 0, 0, 0.35))
	figura(self, "papel", papel, cor)
	if not mudou.has(nome):
		var lado := 36 if letra_maior() else 40
		figura(self, icone(nome), Rect2(-lado / 2.0, 20, lado, lado))
	figura(self, "prendedor", Rect2(-9, -8, 18, 18))
	if nome in Partida.HABILIDADES:
		# O fio de baixo enche conforme a prática chega perto do próximo nível.
		var fio := Rect2(-26, 75.5, 52, 3)
		draw_rect(fio, Color(TINTA, 0.25))
		fio.size.x *= caminho_andado(valores[nome])
		draw_rect(fio, TINTA)


# De 0 a 1: quanto já andou do nível em que está até o próximo.
static func caminho_andado(pontos: int) -> float:
	var nivel: int = Partida.nivel_para(pontos)
	if nivel >= 5:
		return 1.0
	var de: int = Partida.total_para(nivel)
	return float(pontos - de) / (Partida.total_para(nivel + 1) - de)


func desenhar_letras(nome: String) -> void:
	var largura := tamanho(nome).x - (28 if nome == "data" else 15)
	linha(TITULOS[nome], 18, 12 if letra_maior() else 11, largura)
	if mudou.has(nome):
		# Enquanto balança, "+3" ou "-5" toma o lugar da figura.
		linha("%+d" % mudou[nome].quanto, 49, 24, largura, GANHO if melhorou(nome) else PERDA)
	var corpo := 13 if nome in Partida.HABILIDADES else 17
	linha(escrito(nome), 73, corpo + (2 if letra_maior() else 0), largura)


# Na fome e na sede, o que é bom é descer.
func melhorou(nome: String) -> bool:
	return (mudou[nome].quanto > 0) != (nome in ["fome", "sede"])


# Num varal pequeno, a letra ocupa mais do papel, para continuar legível.
func letra_maior() -> bool:
	return escala < 0.9


# Escreve no meio do folheto. Se não couber, a letra encolhe na mesma proporção.
func linha(texto: String, y: float, corpo: int, largura: float, cor := TINTA) -> void:
	texto = tr(texto)
	var ocupa := FONTE.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo).x
	if ocupa > largura:
		corpo = floori(corpo * largura / ocupa)
	draw_string(FONTE, Vector2(-largura / 2, y), texto, HORIZONTAL_ALIGNMENT_CENTER, largura, corpo, cor)


# Recorta uma casa da folha de ícones. O menu também usa.
static func figura(tela: CanvasItem, nome: String, onde: Rect2, cor := Color.WHITE) -> void:
	tela.draw_texture_rect_region(FOLHA, onde, casa_de(nome), cor)


static func casa_de(nome: String) -> Rect2:
	var i := ICONES.find(nome)
	var casa := FOLHA.get_size() / CASAS
	return Rect2(Vector2(i % 4, i / 4) * casa, casa)


# Um folheto pequeno, sem letras, para servir de legenda.
static func selo(tela: CanvasItem, nome: String, lugar: Vector2, lado: float) -> void:
	figura(tela, "papel", Rect2(lugar, Vector2.ONE * lado), PAPEIS[nome])
	figura(tela, nome, Rect2(lugar + Vector2.ONE * lado * 0.12, Vector2.ONE * lado * 0.76))
