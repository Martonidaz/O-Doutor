extends "res://telas/jogo_de_mesa.gd"
# A pescaria da festa: a linha vai e volta, e é preciso fisgar quando ela passa sobre um peixe.
# Peixe pequeno corre mais e vale mais.

const LINHAS := 3
const VELOCIDADE := 1.5  # radianos por segundo no começo. Cada peixe fisgado apressa a linha

var peixes: Array[Dictionary] = []  # onde (0 a 1), tamanho, valor e fase
var tempo := 0.0
var volta := 0.0  # em que ponto do vaivém a linha está
var restam := LINHAS
var pontos := 0
var parada := 0.0  # segundos em que a linha fica embaixo, mostrando o que pegou
var fisgado := -1


func comecar() -> void:
	for item: Array in [[0.12, 0.075, 3, 0.0], [0.42, 0.11, 1, 2.0], [0.66, 0.095, 2, 4.0], [0.9, 0.06, 5, 1.0]]:
		peixes.append({"onde": item[0], "tamanho": item[1], "valor": item[2], "fase": item[3]})
	area.draw.connect(desenhar)
	recado.text = textos.comeca
	contar()
	botao(textos.fisgar, fisgar).grab_focus()


func contar() -> void:
	placar.text = textos.placar.format({"restam": restam, "pontos": pontos})


# De 0 a 1. O seno passa depressa no meio e devagar nas pontas, como um pêndulo.
func linha() -> float:
	return 0.5 + 0.5 * sin(volta)


func lugar_do_peixe(i: int) -> float:
	return clampf(peixes[i].onde + 0.05 * sin(tempo * 1.3 + peixes[i].fase), 0.03, 0.97)


func _process(delta: float) -> void:
	if peixes.is_empty() or acabou:
		return
	if parada > 0:
		parada -= delta
		if parada <= 0:
			if fisgado >= 0:
				peixes.remove_at(fisgado)
				fisgado = -1
			if restam == 0:
				encerrar(1 if pontos > 0 else -1, (textos.ganhou if pontos > 0 else textos.perdeu).format({"pontos": pontos}))
	else:
		tempo += delta
		volta += delta * (VELOCIDADE + 0.35 * (LINHAS - restam))
	area.queue_redraw()


func fisgar() -> void:
	if parada > 0 or acabou or restam == 0:
		return
	restam -= 1
	parada = 0.9
	for i in peixes.size():
		if absf(lugar_do_peixe(i) - linha()) < peixes[i].tamanho / 2:
			fisgado = i
			pontos += peixes[i].valor
	recado.text = textos.escapou if fisgado < 0 else textos.pegou.format({"valor": peixes[fisgado].valor})
	Som.tocar("liquido", null, 1.2 if fisgado >= 0 else 0.8)
	contar()


func desenhar() -> void:
	var largura := area.size.x
	var agua := area.size.y * 0.42
	area.draw_rect(Rect2(0, agua, largura, area.size.y - agua), Color("3f7f8f"))
	for i in 9:
		var y := agua + 14 + i * 42
		area.draw_line(Vector2(fmod(i * 97.0, largura * 0.5), y), Vector2(fmod(i * 97.0, largura * 0.5) + largura * 0.3, y), Color(1, 1, 1, 0.12), 3.0)
	var fundura := agua + (area.size.y - agua) * 0.42
	for i in peixes.size():
		var meio := Vector2(lugar_do_peixe(i) * largura, fundura - (90.0 * (0.9 - parada) if i == fisgado else 0.0))
		peixe(meio, peixes[i].tamanho * largura / 2, [Color("e3b23c"), Color("c8503c"), Color("e8d3a4"), Color("d07a8a")][i % 4], str(peixes[i].valor))
	var x := linha() * largura
	area.draw_line(Vector2(x, 0), Vector2(x, fundura - (0.0 if parada > 0 else 26.0)), PAPEL, 3.0)
	area.draw_arc(Vector2(x - 7, fundura - (0.0 if parada > 0 else 26.0)), 7, 0, PI, 12, PAPEL, 3.0)


func peixe(meio: Vector2, metade: float, cor: Color, valor: String) -> void:
	var corpo := PackedVector2Array()
	for i in 24:
		corpo.append(meio + Vector2(cos(TAU * i / 24), sin(TAU * i / 24) * 0.55) * metade)
	area.draw_colored_polygon(corpo, cor)
	area.draw_colored_polygon(PackedVector2Array([meio + Vector2(metade * 0.8, 0), meio + Vector2(metade * 1.45, -metade * 0.45), meio + Vector2(metade * 1.45, metade * 0.45)]), cor)
	area.draw_circle(meio + Vector2(-metade * 0.55, -metade * 0.12), maxf(metade * 0.09, 2.0), TINTA)
	area.draw_string(TEMA.get_font("font", "Button"), meio + Vector2(-metade * 0.4, metade * 0.28), valor, HORIZONTAL_ALIGNMENT_CENTER, metade * 1.0, int(maxf(metade * 0.7, 14)), TINTA)


# Aqui o que importa são os pontos, e não quem ganhou.
func fechar() -> void:
	sair.disabled = true
	terminou.emit(pontos)
