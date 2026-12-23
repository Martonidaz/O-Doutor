extends Control
# O menu da tecla M: habilidades e reputação. Enquanto está aberto, o jogo para.

const NOMES := {"medicina": "Medicina", "oratoria": "Oratória", "plantas": "Plantas", "alquimia": "Alquimia"}
const ITENS := {"livro": "livro de medicina", "estetoscopio": "estetoscópio", "paleto": "paletó novo", "alambique": "alambique"}


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("menu") or (visible and evento.is_action_pressed("ui_cancel")):
		visible = not visible
		get_tree().paused = visible
		if visible:
			preencher()
		get_viewport().set_input_as_handled()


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
