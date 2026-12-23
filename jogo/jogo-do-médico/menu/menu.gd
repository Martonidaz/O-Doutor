extends Control
# O menu das teclas M e Esc: habilidades, reputação, opções e saída. Enquanto está aberto, o jogo para.

const NOMES := {"medicina": "Medicina", "oratoria": "Oratória", "plantas": "Plantas", "alquimia": "Alquimia"}
const ITENS := {"livro": "livro de medicina", "estetoscopio": "estetoscópio", "paleto": "paletó novo", "alambique": "alambique"}


var mouse_antes := Input.MOUSE_MODE_CAPTURED


func _ready() -> void:
	%Continuar.pressed.connect(alternar)
	%AbrirOpcoes.pressed.connect(func() -> void:
		%Centro.hide()
		%Opcoes.abrir())
	%Opcoes.fechou.connect(func() -> void:
		%Centro.show()
		%AbrirOpcoes.grab_focus())
	%IrAoInicio.pressed.connect(func() -> void:
		Partida.guardar()
		get_tree().paused = false
		get_tree().change_scene_to_file("res://menu/inicio.tscn"))
	%Sair.pressed.connect(func() -> void:
		Partida.guardar()
		get_tree().quit())


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("menu") or evento.is_action_pressed("ui_cancel"):
		alternar()
		get_viewport().set_input_as_handled()


func alternar() -> void:
	visible = not visible
	get_tree().paused = visible
	if visible:
		mouse_antes = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		%Opcoes.hide()
		%Centro.show()
		preencher()
		%Continuar.grab_focus()
	else:
		Input.mouse_mode = mouse_antes


func preencher() -> void:
	%Situacao.text = "Dia %d     %d moedas" % [Partida.dia, Partida.dinheiro]
	%Honra.text = "Honra: %d     (de -100 a 100)" % Partida.honra
	%Fama.text = "Fama: %d     (de 0 a 100)" % Partida.fama
	var linhas: Array[String] = []
	for habilidade: String in Partida.HABILIDADES:
		var nivel: int = Partida.nivel(habilidade)
		var linha := "%s: nível %d" % [NOMES[habilidade], nivel]
		if nivel < 5:
			linha += "     (%d de %d pontos para o nível %d)" % [
				Partida.pontos[habilidade], Partida.total_para(nivel + 1), nivel + 1]
		linhas.append(linha)
	%Habilidades.text = "\n".join(linhas)
	var mala := "%d ervas, %d tônicos simples, %d especiais, %d doses caseiras" % [
		Partida.mala.ervas, Partida.mala.garrafas, Partida.mala.especiais, Partida.mala.doses]
	for item in Partida.itens:
		mala += ", " + ITENS[item]
	%Mala.text = mala
