extends "res://telas/jogo_de_mesa.gd"
# A malha: um disco de ferro, um pino de pau e onze metros de chão batido. Primeiro a direção, depois a força.
# Quem decide onde o disco para é o atrito, e a conta está em regras/passatempos.gd.

const Regras = preload("res://regras/passatempos.gd")
const ABERTURA := 0.16  # radianos: até onde a mira balança
const METROS := 15.0  # quantos metros a cancha mostra
const MAOS := 2

var fase := "espera"  # "mira", "forca", "corre" ou "espera"
var tempo := 0.0
var angulo := 0.0
var velocidade := 0.0
var de := Vector2.ZERO
var ate := Vector2.ZERO
var andou := 0.0  # de 0 a 1: quanto o disco já correu
var de_quem := 0
var discos := [[], []]  # os seus e os dele
var pontos: Array[int] = [0, 0]
var mao := 1
var jogar_de: Button


func comecar() -> void:
	area.draw.connect(desenhar)
	area.gui_input.connect(func(evento: InputEvent) -> void:
		if evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT:
			apertar())
	jogar_de = botao(textos.mirar, apertar)
	jogar_de.grab_focus()
	recado.text = textos.comeca
	minha_vez()


func contar() -> void:
	placar.text = textos.placar.format({"mao": mao, "maos": MAOS, "meus": pontos[0], "rival": rival, "dele": pontos[1],
		"restam": Regras.DISCOS - discos[0].size()})


func minha_vez() -> void:
	fase = "mira"
	tempo = randf() * TAU
	jogar_de.text = textos.mirar
	contar()


func apertar() -> void:
	if acabou:
		return
	if fase == "mira":
		fase = "forca"
		tempo = 0.0
		jogar_de.text = textos.soltar
	elif fase == "forca":
		lancar(0, Regras.onde_para(angulo, velocidade))


func lancar(quem: int, destino: Vector2) -> void:
	fase = "corre"
	de_quem = quem
	de = Vector2.ZERO
	ate = destino
	andou = 0.0
	Som.tocar("madeira", null, 0.6, -6.0)


func _process(delta: float) -> void:
	if fase == "espera" or acabou:
		return
	tempo += delta
	match fase:
		"mira":
			angulo = ABERTURA * sin(tempo * 1.9)
		"forca":
			# Um dente de serra: a força sobe até o máximo e desce de novo.
			velocidade = Regras.FORCA_MAXIMA * (0.45 + 0.55 * absf(fposmod(tempo * 0.55, 2.0) - 1.0))
		"corre":
			andou = minf(andou + delta / 1.1, 1.0)
			if andou >= 1.0:
				parar()
	area.queue_redraw()


func parar() -> void:
	fase = "espera"
	discos[de_quem].append(ate)
	var metros := ate.distance_to(Vector2(0, Regras.PINO))
	var derrubou := metros <= Regras.NO_PINO
	Som.tocar("golpe" if derrubou else "madeira", null, 1.3, -5.0)
	var quem := "seu" if de_quem == 0 else "dele"
	recado.text = (textos[quem + "_pino"] if derrubou else textos[quem]).format({"rival": rival, "cm": roundi(metros * 100)})
	contar()
	area.queue_redraw()
	await esperar(0.9)
	if not is_inside_tree() or acabou:
		return
	if de_quem == 0:
		lancar(1, Regras.disco_do_rival(descuido, dado))
	elif discos[0].size() < Regras.DISCOS:
		minha_vez()
	else:
		await fechar_a_mao()


func fechar_a_mao() -> void:
	var conta := Regras.pontos_da_malha(discos[0], discos[1])
	pontos[0] += conta[0]
	pontos[1] += conta[1]
	contar()
	recado.text = textos.mao.format({"meus": conta[0], "rival": rival, "dele": conta[1]})
	await esperar(2.2)
	if not is_inside_tree() or acabou:
		return
	if mao < MAOS:
		mao += 1
		discos = [[], []]
		minha_vez()
		return
	var como := Regras.quem_ganhou(pontos[0], pontos[1])
	encerrar(como, ({1: textos.ganhou, -1: textos.perdeu, 0: textos.empatou}[como]).format({"meus": pontos[0], "rival": rival, "dele": pontos[1]}))


# --- O desenho: a cancha vista de cima, com o risco embaixo ------------------

func na_tela(ponto: Vector2) -> Vector2:
	var passo := (area.size.y - 90.0) / METROS
	return Vector2(area.size.x / 2 + ponto.x * passo * 1.6, area.size.y - 60.0 - ponto.y * passo)


func desenhar() -> void:
	area.draw_rect(Rect2(Vector2.ZERO, area.size), Color("7f8a4a"))
	var largo := area.size.x * 0.56
	area.draw_rect(Rect2((area.size.x - largo) / 2, 0, largo, area.size.y), Color("c79a63"))
	for metro in range(2, int(METROS), 2):
		var y := na_tela(Vector2(0, metro)).y
		area.draw_line(Vector2((area.size.x - largo) / 2, y), Vector2((area.size.x + largo) / 2, y), Color(0, 0, 0, 0.1), 2.0)
		area.draw_string(TEMA.get_font("font", "Button"), Vector2((area.size.x + largo) / 2 + 8, y + 6), "%d m" % metro, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, PAPEL)
	var risco := na_tela(Vector2.ZERO)
	area.draw_line(Vector2((area.size.x - largo) / 2, risco.y), Vector2((area.size.x + largo) / 2, risco.y), PAPEL, 5.0)
	var pino := na_tela(Vector2(0, Regras.PINO))
	area.draw_arc(pino, 34, 0, TAU, 32, Color(0, 0, 0, 0.18), 3.0)
	area.draw_circle(pino, 9, VERMELHO)
	area.draw_circle(pino, 4, PAPEL)
	for quem in 2:
		for disco: Vector2 in discos[quem]:
			malha(na_tela(disco), quem)
	if fase == "corre":
		malha(na_tela(de.lerp(ate, 1.0 - pow(1.0 - andou, 2))), de_quem)  # freando por igual, o caminho é uma parábola
	elif fase in ["mira", "forca"]:
		var ponta := Vector2(sin(angulo), cos(angulo)) * 5.0
		area.draw_line(risco, na_tela(ponta), VERMELHO, 5.0)
		malha(risco, 0)
	if fase == "forca":
		var barra := Rect2(18, area.size.y * 0.2, 30, area.size.y * 0.6)
		var cheio := velocidade / Regras.FORCA_MAXIMA
		area.draw_rect(barra, TINTA)
		area.draw_rect(Rect2(barra.position.x, barra.end.y - barra.size.y * cheio, 30, barra.size.y * cheio), Color("e3b23c"))
		area.draw_rect(barra, PAPEL, false, 3.0)


func malha(onde: Vector2, de_qual: int) -> void:
	area.draw_circle(onde, 15, TINTA)
	area.draw_circle(onde, 12, Color("d9c8a0") if de_qual == 0 else Color("7a4a3a"))
	area.draw_circle(onde, 4, TINTA)
