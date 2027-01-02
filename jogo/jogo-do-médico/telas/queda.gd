extends "res://telas/jogo_de_mesa.gd"
# A queda de braço: o ponteiro balança, e apertar com ele no meio empurra a mão do outro.
# De tempos em tempos o rival dá um arranco, e quem avisa é o rosto dele. As contas estão em regras/passatempos.gd.

const Regras = preload("res://regras/passatempos.gd")
const PELE := Color("b07a52")
const PRESSA := 3.1  # radianos por segundo do ponteiro

var mao := 0.0  # de -1, a sua na mesa, a 1, a dele
var tempo := 0.0
var fase := 0.0
var vigor := 1
var cansaco := 0.0  # segundos até poder empurrar de novo
var arrancando := false


func comecar() -> void:
	vigor = Partida.nivel("vigor")
	area.draw.connect(desenhar)
	area.gui_input.connect(tocar)
	recado.text = textos.comeca.format({"rival": rival})
	contar()
	botao(textos.empurrar, empurrar).grab_focus()
	fase = 0.1


func contar() -> void:
	placar.text = textos.placar.format({"rival": rival, "quanto": clampi(roundi((mao + 1.0) * 50.0), 0, 100)})


func ponteiro() -> float:
	return sin(fase)


# No celular, e com o mouse, qualquer ponto da mesa serve de botão.
func tocar(evento: InputEvent) -> void:
	if evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT:
		empurrar()


func empurrar() -> void:
	if fase == 0.0 or acabou or cansaco > 0.0:
		return
	var quanto := Regras.empurrao(ponteiro(), vigor)
	mao += quanto
	cansaco = 0.28
	Som.tocar("madeira", null, 1.3 if quanto > 0.1 else 0.8, -8.0)
	recado.text = textos.cheio if quanto > 0.11 else (textos.meio if quanto > 0.0 else textos.torto)


func _process(delta: float) -> void:
	if fase == 0.0 or acabou:
		return
	tempo += delta
	cansaco -= delta
	fase += delta * (PRESSA + 0.02 * tempo)  # com o tempo, o braço treme mais depressa
	mao -= Regras.forca_do_rival(tempo, descuido) * delta
	var agora := Regras.no_arranco(tempo)
	if agora and not arrancando:
		recado.text = textos.arranco.format({"rival": rival})
		Som.tocar("golpe", null, 0.7, -10.0)
	arrancando = agora
	contar()
	if absf(mao) >= 1.0:
		mao = signf(mao)
		encerrar(int(mao), (textos.ganhou if mao > 0 else textos.perdeu).format({"rival": rival, "segundos": roundi(tempo)}))
	area.queue_redraw()


func desenhar() -> void:
	var meio := Vector2(area.size.x / 2, area.size.y * 0.62)
	var escala := minf(area.size.x, area.size.y) / 560.0
	area.draw_rect(Rect2(0, meio.y, area.size.x, area.size.y - meio.y), TABUA)
	for i in 6:
		area.draw_line(Vector2(0, meio.y + 26 * i), Vector2(area.size.x, meio.y + 26 * i), Color(0, 0, 0, 0.18), 2.0)
	# Os dois antebraços saem de um cotovelo cada um e se encontram na mão, que gira em volta do meio.
	var giro := mao * 1.25
	var mao_de_cima := meio + Vector2(sin(giro), -cos(giro)) * 190 * escala
	braco(meio + Vector2(-150, 0) * escala, mao_de_cima, PELE, Color("efe6d2"), escala)
	braco(meio + Vector2(150, 0) * escala, mao_de_cima, PELE.darkened(0.25), Color("8a4b32"), escala)
	area.draw_circle(mao_de_cima, 34 * escala, PELE.lightened(0.08))
	for i in 4:
		area.draw_arc(mao_de_cima + Vector2(-16 + 11 * i, -4) * escala, 9 * escala, PI, TAU, 10, TINTA, 2.5)
	if arrancando and not acabou:
		area.draw_arc(mao_de_cima, (44 + 6 * sin(tempo * 30)) * escala, 0, TAU, 28, VERMELHO, 5.0)
	# A régua: no meio o empurrão é inteiro, e da metade para fora ele se volta contra você.
	var largo := minf(area.size.x * 0.8, 520.0)
	var regua := Rect2(meio.x - largo / 2, area.size.y - 74, largo, 30)
	area.draw_rect(regua, VERMELHO.darkened(0.2))
	area.draw_rect(Rect2(meio.x - largo / 4, regua.position.y, largo / 2, 30), Color("d9a53c"))
	area.draw_rect(Rect2(meio.x - largo / 14, regua.position.y, largo / 7, 30), Color("5f9a4a"))
	area.draw_rect(regua, TINTA, false, 3.0)
	var x := meio.x + ponteiro() * largo / 2
	area.draw_line(Vector2(x, regua.position.y - 12), Vector2(x, regua.end.y + 12), PAPEL, 6.0)


func braco(cotovelo: Vector2, ponta: Vector2, pele: Color, manga: Color, escala: float) -> void:
	area.draw_line(cotovelo, ponta, pele, 44 * escala)
	area.draw_circle(cotovelo, 30 * escala, manga)
	area.draw_line(cotovelo, cotovelo.lerp(ponta, 0.42), manga, 58 * escala)
