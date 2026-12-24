extends Control
# O menu das teclas M e Esc: habilidades, reputação, opções e saída. Enquanto está aberto, o jogo para.

const Calendario = preload("res://regras/calendario.gd")
const Varal = preload("res://varal/varal.gd")
const NOMES := {"medicina": "Medicina", "oratoria": "Oratória", "plantas": "Plantas", "alquimia": "Alquimia"}
const ITENS := {"livro": "livro de medicina", "estetoscopio": "estetoscópio", "paleto": "paletó novo", "alambique": "alambique",
	"peneira": "peneira", "fumo": "fumo de corda", "mingau": "cuia de mingau", "pente": "pente de osso",
	"assobio": "assobio do Saci", "cipo": "cipó da Caipora", "fita": "fita da Comadre", "freio": "freio da mula",
	"figa": "figa de Cícero", "lamparina": "lamparina azul", "concha": "concha do açude", "caco": "caco da botija",
	"almofariz": "almofariz", "balanca": "balança de pó", "caderneta": "caderneta de sintomas", "termometro": "termômetro",
	"guia_de_plantas": "guia das plantas", "manual_de_quimica": "manual de química", "livro_de_retorica": "livro de retórica",
	"rede": "rede de algodão", "botas": "botas de couro", "sela": "sela", "alforje": "alforje", "relogio": "relógio de bolso",
	"camisa_xadrez": "camisa xadrez", "gravata": "gravata de seda", "cartola": "cartola", "livro_de_xadrez": "livro de xadrez",
	"baralho_marcado": "baralho marcado", "alianca": "aliança"}


var mouse_antes := Input.MOUSE_MODE_CAPTURED


func _ready() -> void:
	por_selos(%Honra, ["honra"])
	por_selos(%Fama, ["fama"])
	por_selos(%Habilidades, Partida.HABILIDADES)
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


# Põe na frente de cada linha o ícone que ela tem no varal, para o menu explicar os folhetos.
func por_selos(texto: Label, nomes: Array[String]) -> void:
	var recuo := StyleBoxEmpty.new()
	recuo.content_margin_left = 38
	texto.add_theme_stylebox_override("normal", recuo)
	texto.add_theme_constant_override("line_spacing", 5)
	texto.draw.connect(func() -> void:
		var altura := texto.size.y / nomes.size()
		for i in nomes.size():
			Varal.selo(texto, nomes[i], Vector2(0, altura * i + (altura - 29) / 2), 29))


# O que passou depressa na tela fica guardado aqui, para ler com calma.
func agora() -> String:
	var vila := get_tree().current_scene
	var objetivo := vila.get_node_or_null("%Objetivo") as Label
	return (objetivo.text + "\n" + vila.get_node("%Noticias").text).strip_edges() if objetivo else ""


func preencher() -> void:
	%Situacao.text = "%s, dia %d da história     %d moedas" % [Calendario.escrever(Partida.data), Partida.dia, Partida.dinheiro]
	%Agora.text = agora()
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
	for receita in Partida.receitas_prontas():
		mala += ", %d de %s" % [receita.garrafas, receita.nome]
	for item in Partida.itens:
		mala += ", " + ITENS[item]
	%Mala.text = mala
