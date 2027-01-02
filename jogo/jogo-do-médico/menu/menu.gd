extends Control
# O menu das teclas M e Esc: habilidades, reputação, opções e saída. Enquanto está aberto, o jogo para.

const Calendario = preload("res://regras/calendario.gd")
const Varal = preload("res://varal/varal.gd")
const ITENS := {"livro": "livro de medicina", "estetoscopio": "estetoscópio", "paleto": "paletó novo", "alambique": "alambique",
	"peneira": "peneira", "fumo": "fumo de corda", "mingau": "cuia de mingau", "pente": "pente de osso",
	"assobio": "assobio do Saci", "cipo": "cipó da Caipora", "fita": "fita da Comadre", "freio": "freio da mula",
	"figa": "figa de Cícero", "lamparina": "lamparina azul", "concha": "concha do açude", "caco": "caco da botija",
	"cacete": "cacete de jucá", "relho": "relho", "facao": "facão", "garrucha": "garrucha",
	"almofariz": "almofariz", "balanca": "balança de pó", "caderneta": "caderneta de sintomas", "termometro": "termômetro",
	"guia_de_plantas": "guia das plantas", "manual_de_quimica": "manual de química", "livro_de_retorica": "livro de retórica",
	"rede": "rede de algodão", "botas": "botas de couro", "sela": "sela", "alforje": "alforje", "relogio": "relógio de bolso",
	"camisa_xadrez": "camisa xadrez", "gravata": "gravata de seda", "cartola": "cartola", "livro_de_xadrez": "livro de xadrez",
	"baralho_marcado": "baralho marcado", "alianca": "aliança",
	"lupa": "lupa", "martelo_de_reflexo": "martelo de reflexo", "pincas": "pinças", "lampiao_de_exame": "lampião de exame", "microscopio": "microscópio",
	"colete": "colete listrado", "panama": "chapéu panamá", "boina": "boina", "flor": "flor de lapela", "lenco_de_chita": "lenço de chita",
	"caderno_de_campo": "caderno de campo", "patente": "patente de capitão da Guarda", "berrante": "berrante de Teodorico", "bengala_do_finado": "bengala do finado",
	"jornal_emoldurado": "jornal emoldurado", "sineta": "sineta do Barão",
	"poncho": "poncho", "monoculo": "monóculo", "fraque": "fraque",
	"gibao_de_veado": "gibão de veado", "chapeu_de_couro": "chapéu de couro de veado", "dente_no_cordao": "dente de onça no cordão",
	"xale": "xale da moça", "saco": "saco de estopa", "pena": "pena da mãe-da-lua", "chocalho": "chocalho da Cabriola",
	"terra": "terra de cova", "peso": "peso de latão", "botao": "botão da farda"}


var mouse_antes := Input.MOUSE_MODE_CAPTURED


func _ready() -> void:
	por_selos(%Honra, ["honra"])
	por_selos(%Fama, ["fama"])
	%Continuar.pressed.connect(alternar)
	%AbrirOpcoes.pressed.connect(func() -> void:
		%Centro.hide()
		%Opcoes.abrir())
	%AbrirHabilidades.pressed.connect(func() -> void:
		%Centro.hide()
		%Arvore.abrir())
	%Arvore.fechou.connect(func() -> void:
		%Centro.show()
		%AbrirHabilidades.grab_focus())
	%AbrirTeia.pressed.connect(func() -> void:
		%Centro.hide()
		%Teia.abrir())
	%Teia.fechou.connect(func() -> void:
		%Centro.show()
		%AbrirTeia.grab_focus())
	%AbrirGuia.pressed.connect(func() -> void:
		%Centro.hide()
		%Guia.abrir())
	%Guia.fechou.connect(func() -> void:
		%Centro.show()
		%AbrirGuia.grab_focus())
	%Guia.rever.connect(func() -> void:
		alternar()
		get_tree().current_scene.passeio.tocar())
	%Opcoes.fechou.connect(func() -> void:
		%Centro.show()
		%AbrirOpcoes.grab_focus())
	%AbrirJunto.pressed.connect(func() -> void:
		%Centro.hide()
		%Junto.abrir())
	%Junto.fechou.connect(func() -> void:
		%Centro.show()
		%AbrirJunto.grab_focus())
	%AbrirCaminho.pressed.connect(func() -> void:
		%Centro.hide()
		%Caminho.abrir())
	%Caminho.fechou.connect(func() -> void:
		%Centro.show()
		%AbrirCaminho.grab_focus())
	%AbrirAndancas.pressed.connect(func() -> void:
		%Centro.hide()
		%Andancas.abrir())
	%Andancas.fechou.connect(func() -> void:
		%Centro.show()
		%AbrirAndancas.grab_focus())
	%IrAoInicio.pressed.connect(func() -> void:
		Partida.guardar()
		get_tree().paused = false
		get_tree().change_scene_to_file("res://menu/inicio.tscn"))
	%Sair.pressed.connect(func() -> void:
		Partida.guardar()
		get_tree().quit())
	%Sair.visible = OS.get_name() not in ["iOS", "Web"]  # no iPhone e no navegador, o jogo não se fecha sozinho
	%AbrirJunto.visible = OS.get_name() != "Web"  # o navegador não abre a ligação direta entre aparelhos


func _unhandled_input(evento: InputEvent) -> void:
	# Na rua, o B do controle é a esquiva: ele fecha o menu, mas não abre.
	if evento is InputEventJoypadButton and not visible and not evento.is_action_pressed("menu"):
		return
	if evento.is_action_pressed("ui_cancel"):  # das opções e das habilidades, volta um passo só
		for pagina: Control in [%Opcoes, %Arvore, %Teia, %Guia, %Junto, %Caminho, %Andancas]:
			if visible and pagina.visible:
				pagina.fechar()
				get_viewport().set_input_as_handled()
				return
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
		%Arvore.hide()
		%Teia.hide()
		%Guia.hide()
		%Junto.hide()
		%Caminho.hide()
		%Andancas.hide()
		%Centro.show()
		preencher()
		%Continuar.grab_focus()
	else:
		Rede.parar_de_procurar_se_sozinho()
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
	if objetivo == null:
		return ""
	var linhas: Array = [objetivo.text, vila.get_node("%Noticias").text] + vila.caminhos.andamento() + vila.politica.andamento() + vila.jornada.andamento()
	return "\n".join(linhas).strip_edges() + vila.missoes.para_o_menu() + vila.andancas.para_o_menu()


func preencher() -> void:
	%Situacao.text = "%s, dia %d da história     %d moedas" % [Calendario.escrever(Partida.data), Partida.dia, Partida.dinheiro]
	var textos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/vila.json"))
	%Situacao.text += "\nPara a vila, você é " + textos.reputacao[Partida.Reputacao.nome(Partida.honra, Partida.fama)] + "."
	if Partida.tratados > 0:
		%Situacao.text += "\nDos seus tratamentos, %d de %d curaram." % [Partida.acertos, Partida.tratados]
	%Agora.text = agora()
	%Honra.text = "Honra: %d     (de -100 a 100)" % Partida.honra
	%Fama.text = "Fama: %d     (de 0 a 100)" % Partida.fama
	%Habilidades.text = %Arvore.como_esta()
	var mala := "%d ervas, %d tônicos simples, %d especiais, %d doses caseiras, %d venenos" % [
		Partida.mala.ervas, Partida.mala.garrafas, Partida.mala.especiais, Partida.mala.doses, Partida.mala.venenos]
	for receita in Partida.receitas_prontas():
		mala += ", %d de %s" % [receita.garrafas, receita.nome]
	for item in Partida.itens:
		mala += ", " + ITENS[item]
	%Mala.text = mala
	var vila := get_tree().current_scene
	%AbrirCaminho.visible = "caminhos" in vila
	%AbrirAndancas.visible = "andancas" in vila
	%Gente.text = vila.prosa.quem_gosta() if "prosa" in vila else ""
	%TituloGente.visible = %Gente.text != ""
