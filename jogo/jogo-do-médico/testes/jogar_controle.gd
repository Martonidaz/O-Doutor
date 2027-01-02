extends SceneTree
# Joga só com o controle de videogame, do menu inicial até dormir. É o que o Xbox e o PlayStation pedem:
# nada pode depender de teclado, mouse ou toque.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar_controle.gd
# Com "-- pasta" no fim, e sem --headless, guarda imagens nessa pasta.

const LIMITE := 1800


class Ouvinte extends Logger:
	var erros := 0

	func _log_error(_funcao: String, _arquivo: String, _linha: int, _codigo: String, _motivo: String, _editor: bool, tipo: int, _pilhas: Array[ScriptBacktrace]) -> void:
		if tipo == ERROR_TYPE_SCRIPT:
			erros += 1


var ouvinte := Ouvinte.new()
var falhas := 0
var vila: Node3D
var jogador: CharacterBody3D
var controle: Node
var partida: Node
var pasta := ""


func _init() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		pasta = OS.get_cmdline_user_args()[0]
		RenderingServer.render_loop_enabled = false
	OS.add_logger(ouvinte)
	jogar()


func conferir(nome: String, passou: bool) -> void:
	print("ok     " if passou else "FALHOU ", nome)
	if not passou:
		falhas += 1


func esperar(condicao: Callable) -> bool:
	for i in LIMITE:
		if condicao.call():
			return true
		await process_frame
	return false


func quadros(n: int) -> void:
	for i in n:
		await physics_frame


func foto(nome: String) -> void:
	if pasta == "":
		return
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
	RenderingServer.render_loop_enabled = false


func segurar(botao: JoyButton, aperta: bool) -> void:
	var evento := InputEventJoypadButton.new()
	evento.button_index = botao
	evento.pressed = aperta
	Input.parse_input_event(evento)
	await quadros(2)


func apertar(botao: JoyButton) -> void:
	await segurar(botao, true)
	await segurar(botao, false)


func empurrar(eixo: JoyAxis, valor: float) -> void:
	var evento := InputEventJoypadMotion.new()
	evento.axis = eixo
	evento.axis_value = valor
	Input.parse_input_event(evento)
	await quadros(2)


func velocidade() -> float:
	return Vector2(jogador.velocity.x, jogador.velocity.z).length()


# Leva o foco até o botão só com o direcional, como faria a mão.
func ir_ate(alvo: Control) -> bool:
	for botao: JoyButton in [JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_LEFT]:
		for i in 14:
			if root.gui_get_focus_owner() == alvo:
				return true
			await apertar(botao)
	return root.gui_get_focus_owner() == alvo


func jogar() -> void:
	await process_frame
	partida = root.get_node("Partida")
	controle = root.get_node("Controle")
	partida.valentoes_ligados = false
	partida.casos_ligados = false
	partida.vida_ligada = false
	partida.acasos_ligados = false
	partida.visitas_ligadas = false
	partida.historia_ligada = false
	partida.arquivo = "user://teste_controle/partida.save"  # nunca a partida de verdade
	DirAccess.remove_absolute(ProjectSettings.globalize_path(partida.arquivo))
	await testar_inicio()
	await testar_rua()
	await testar_menu()
	await testar_teclado()
	await testar_desligar()
	await testar_playstation()
	# Um cachorro encostado no médico ficaria com o A: era o que fazia este teste falhar de vez em quando.
	for no in vila.get_node("Gente").get_children() + vila.get_node("Bichos").get_children():
		no.queue_free()
	await testar_escolha()
	await testar_consulta()
	partida.atendidos_hoje = partida.PACIENTES_POR_DIA
	await quadros(3)
	var dia: int = partida.dia
	await apertar(JOY_BUTTON_DPAD_DOWN)
	await quadros(30)
	conferir("direcional para baixo dorme", partida.dia == dia + 1)
	testar_frases()
	var tecla := InputEventKey.new()
	tecla.physical_keycode = KEY_W
	tecla.pressed = true
	Input.parse_input_event(tecla)
	await quadros(3)
	conferir("usar o teclado devolve os textos de teclado", not controle.ligado and controle.tr("E   Apear") == "E   Apear")
	conferir("nenhum erro de script (%d)" % ouvinte.erros, ouvinte.erros == 0)
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func testar_inicio() -> void:
	change_scene_to_file("res://menu/inicio.tscn")
	await scene_changed
	await quadros(10)
	conferir("o menu inicial já começa com um botão marcado", root.gui_get_focus_owner() != null)
	conferir("o direcional chega nas opções", await ir_ate(current_scene.get_node("%AbrirOpcoes")))
	await apertar(JOY_BUTTON_A)
	var opcoes: Control = current_scene.get_node("%Opcoes")
	conferir("A abre as opções", opcoes.visible)
	conferir("o direcional chega na página dos controles", await ir_ate(opcoes.abas["Controles"]))
	await apertar(JOY_BUTTON_A)
	await quadros(3)
	conferir("que mostra os botões do controle", opcoes.pagina == "Controles" and opcoes.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == "LB"))
	conferir("e cabe na tela", opcoes.get_global_rect().size.y <= root.get_visible_rect().size.y)
	await foto("opcoes")
	await apertar(JOY_BUTTON_B)
	conferir("B fecha as opções", not opcoes.visible)
	conferir("o direcional chega em Novo jogo", await ir_ate(current_scene.get_node("%Novo")))
	await apertar(JOY_BUTTON_A)
	var quem: Control = current_scene.get_node("%Quem")
	conferir("A abre a escolha do protagonista", quem.visible)
	conferir("o direcional chega em Começar", await ir_ate(quem.comecar))
	await apertar(JOY_BUTTON_A)
	await esperar(func() -> bool: return current_scene != null and current_scene.has_node("%Pular"))
	conferir("A começa o jogo, e a abertura fala dos botões", current_scene.has_node("%Pular") and controle.tr(current_scene.get_node("%Pular").text).begins_with("A: avançar"))
	await quadros(30)
	await apertar(JOY_BUTTON_B)
	conferir("B pula a história", await esperar(func() -> bool: return current_scene != null and current_scene.has_node("Jogador")))
	vila = current_scene
	jogador = vila.get_node("Jogador")
	conferir("e o médico fica livre na rua", await esperar(func() -> bool: return jogador.ativo and not vila.conversando))
	for alguem in vila.get_node("Gente").get_children():
		alguem.queue_free()
	await quadros(20)


func testar_rua() -> void:
	conferir("a legenda da rua mostra os botões", vila.controles.tr(vila.controles.text).begins_with("Alavancas"))
	await foto("rua")
	var onde := jogador.global_position
	await empurrar(JOY_AXIS_LEFT_Y, -0.1)
	await quadros(20)
	conferir("tremor da alavanca não anda", velocidade() < 0.01)
	await empurrar(JOY_AXIS_LEFT_Y, -0.6)
	await quadros(30)
	conferir("meia alavanca anda devagar (%.1f m/s)" % velocidade(), velocidade() > 0.8 and velocidade() < 2.7)
	await empurrar(JOY_AXIS_LEFT_Y, -1.0)
	await segurar(JOY_BUTTON_LEFT_SHOULDER, true)
	await quadros(30)
	conferir("com LB corre (%.1f m/s)" % velocidade(), velocidade() > 5.0)
	await segurar(JOY_BUTTON_LEFT_SHOULDER, false)
	await empurrar(JOY_AXIS_LEFT_Y, 0.0)
	await quadros(30)
	conferir("soltar para", velocidade() < 0.01)
	jogador.global_position = onde

	var giro: float = jogador.braco.rotation.y
	var altura: float = jogador.braco.rotation.x
	await empurrar(JOY_AXIS_RIGHT_X, 1.0)
	await empurrar(JOY_AXIS_RIGHT_Y, 1.0)
	await quadros(15)
	conferir("a alavanca direita gira a câmera para os lados", jogador.braco.rotation.y < giro - 0.2)
	conferir("e para baixo, no mesmo sentido do mouse", jogador.braco.rotation.x < altura - 0.1)
	await empurrar(JOY_AXIS_RIGHT_X, 0.0)
	await empurrar(JOY_AXIS_RIGHT_Y, 0.0)

	var golpes := []
	jogador.atacou.connect(func() -> void: golpes.append(1))
	await apertar(JOY_BUTTON_X)
	await quadros(40)
	conferir("X bate uma vez", golpes.size() == 1)
	await empurrar(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await quadros(10)
	conferir("LT levanta a guarda", jogador.guarda_ha > 0.1)
	await empurrar(JOY_AXIS_TRIGGER_LEFT, 0.0)
	await quadros(3)
	conferir("soltar LT abaixa", jogador.guarda_ha < 0)
	var saltos := []
	jogador.esquivou.connect(func() -> void: saltos.append(1))
	await apertar(JOY_BUTTON_B)
	conferir("B esquiva, e não abre o menu", saltos.size() == 1 and not paused)
	await quadros(60)
	await apertar(JOY_BUTTON_BACK)
	conferir("View abre o mapa", vila.mapa_grande.visible)
	await apertar(JOY_BUTTON_B)
	conferir("B fecha o mapa", not vila.mapa_grande.visible and jogador.ativo)


func testar_menu() -> void:
	var menu: Control = vila.get_node("Interface/Menu")
	await apertar(JOY_BUTTON_START)
	conferir("Menu para o jogo e abre o menu", menu.visible and paused)
	for par: Array in [["%AbrirHabilidades", "%Arvore"], ["%AbrirOpcoes", "%Opcoes"]]:
		conferir("o direcional chega em " + par[0], await ir_ate(menu.get_node(par[0])))
		await apertar(JOY_BUTTON_A)
		conferir("A abre " + par[1], menu.get_node(par[1]).visible)
		await apertar(JOY_BUTTON_B)
		conferir("B volta um passo só", not menu.get_node(par[1]).visible and menu.visible)
	await foto("menu")
	await apertar(JOY_BUTTON_B)
	conferir("B fecha o menu", not menu.visible and not paused)


# Dá nome a uma receita só com o controle, e depois desiste de uma mudança.
func testar_teclado() -> void:
	var painel: Control = vila.painel
	var nada: Array[Dictionary] = [{"texto": "Guardar", "acao": func() -> void: pass}]
	painel.mostrar("Receita", "", nada)
	painel.pedir_nome("Zé", 12, func() -> void: pass)
	var campo: LineEdit = painel.get_node("%Nome")
	var avisos := []
	campo.text_changed.connect(func(t: String) -> void: avisos.append(t))
	await quadros(3)
	conferir("o direcional sobe até o nome", await ir_ate(campo))
	await apertar(JOY_BUTTON_A)
	conferir("A abre o teclado na tela", is_instance_valid(controle.teclado))
	await segurar(JOY_BUTTON_X, true)
	await quadros(60)
	await segurar(JOY_BUTTON_X, false)
	conferir("segurar X apaga tudo", campo.text == "")
	await apertar(JOY_BUTTON_A)
	await apertar(JOY_BUTTON_DPAD_RIGHT)
	await apertar(JOY_BUTTON_A)
	conferir("a primeira letra sai grande, e a segunda, pequena (%s)" % campo.text, campo.text == "Qw")
	await empurrar(JOY_AXIS_LEFT_Y, 1.0)
	await empurrar(JOY_AXIS_LEFT_Y, 0.0)
	await apertar(JOY_BUTTON_A)
	conferir("a alavanca também anda, uma tecla por vez (%s)" % campo.text, campo.text == "Qws")
	await apertar(JOY_BUTTON_Y)
	await apertar(JOY_BUTTON_A)
	conferir("Y troca para maiúsculas (%s)" % campo.text, campo.text == "QwsS")
	await foto("teclado")
	for i in 3:
		await apertar(JOY_BUTTON_DPAD_DOWN)
	await apertar(JOY_BUTTON_DPAD_DOWN)
	await apertar(JOY_BUTTON_DPAD_UP)
	await apertar(JOY_BUTTON_DPAD_RIGHT)
	conferir("a última fileira também se alcança", controle.teclado.onde.y == 5)
	for i in 20:
		controle.teclado.escrever("a")
	conferir("o nome não passa do limite", campo.text.length() == 12)
	conferir("quem usa o campo é avisado a cada letra", avisos.size() > 10 and avisos.back() == campo.text)
	var pronto: String = campo.text
	await apertar(JOY_BUTTON_START)
	conferir("Menu fecha o teclado, guarda e não abre o menu", not is_instance_valid(controle.teclado) and campo.text == pronto and not paused)
	await apertar(JOY_BUTTON_A)
	await apertar(JOY_BUTTON_X)
	await apertar(JOY_BUTTON_B)
	conferir("B desiste, e a tela de baixo continua aberta", campo.text == pronto and painel.visible and not is_instance_valid(controle.teclado))
	painel.hide()
	await quadros(3)


func testar_desligar() -> void:
	var menu: Control = vila.get_node("Interface/Menu")
	Input.joy_connection_changed.emit(7, false)
	conferir("outro controle desligar não faz nada", not paused)
	Input.joy_connection_changed.emit(0, false)
	await quadros(3)
	conferir("o controle da mão desligar para o jogo e avisa", paused and menu.visible and is_instance_valid(controle.aviso))
	await foto("desligou")
	Input.joy_connection_changed.emit(0, true)
	await quadros(3)
	conferir("ligar de novo tira o aviso e deixa o jogo parado", paused and not is_instance_valid(controle.aviso))
	await apertar(JOY_BUTTON_B)
	conferir("e B volta ao jogo", not paused)


func testar_playstation() -> void:
	conferir("reconhece o controle da Sony pelo nome", controle.e_da_sony("PS5 Controller", {}) and controle.e_da_sony("DualSense Wireless Controller", {}))
	conferir("ou pelo fabricante", controle.e_da_sony("Wireless Controller", {"vendor_id": 0x054C}))
	conferir("e não confunde com o do Xbox", not controle.e_da_sony("Xbox Series Controller", {"vendor_id": 0x045E}))
	var preferencias: Node = root.get_node("Preferencias")
	controle.da_sony = true
	preferencias.usar("controle", true)
	conferir("com ele, a dica mostra o xis", controle.tr("E   Apear") == "✕   Apear")
	var legenda: String = controle.tr(vila.controles.text)
	conferir("e a legenda, todos os outros", "L1: correr" in legenda and "□: bater" in legenda and "○: esquivar" in legenda and "△: arma" in legenda and "Create: mapa" in legenda and "Options: menu" in legenda)
	conferir("as fontes do jogo sabem desenhar os quatro", controle.NO_PLAYSTATION.values().slice(0, 4).all(func(s: String) -> bool:
		return [ThemeDB.fallback_font, load("res://varal/alfa_slab_one.woff2")].all(func(f: Font) -> bool: return f.fallbacks.back().has_char(s.unicode_at(0)))))
	await quadros(3)
	await foto("playstation")
	await apertar(JOY_BUTTON_START)
	var menu: Control = vila.get_node("Interface/Menu")
	menu.get_node("%Centro").hide()
	menu.get_node("%Opcoes").pagina = "Controles"
	menu.get_node("%Opcoes").abrir()
	await foto("playstation-opcoes")
	menu.alternar()
	controle.da_sony = false
	preferencias.usar("controle", true)
	conferir("de volta ao do Xbox, a dica diz A", controle.tr("E   Apear") == "A   Apear")


# A escolha com o jogo andando: o direcional marca, A confirma.
func testar_escolha() -> void:
	var caixa: Control = vila.perigo.escolha
	var feito := []
	var opcoes: Array[Dictionary] = []
	for i in 4:
		opcoes.append({"texto": "Opção %d" % i, "ativa": i != 1, "acao": func() -> void: feito.append(i)})
	partida.atendidos_hoje = partida.PACIENTES_POR_DIA  # assim daria para dormir, e o direcional não pode fazer isso agora
	var dia: int = partida.dia
	caixa.mostrar("Bêbado", "E aí, doutor?", opcoes)
	await quadros(5)
	await apertar(JOY_BUTTON_A)
	conferir("A sem marcar nada não responde", feito.is_empty() and caixa.visible)
	await apertar(JOY_BUTTON_DPAD_DOWN)
	await apertar(JOY_BUTTON_DPAD_RIGHT)
	conferir("o direcional pula a opção proibida", caixa.marcada != 1)
	await apertar(JOY_BUTTON_DPAD_LEFT)
	caixa.marcar(Vector2i.ZERO)
	await foto("escolha")
	var certa: int = caixa.marcada
	await apertar(JOY_BUTTON_A)
	conferir("A escolhe a marcada", feito == [certa] and not caixa.visible)
	conferir("e ninguém foi dormir", partida.dia == dia)
	partida.atendidos_hoje = 0
	await quadros(5)


func testar_consulta() -> void:
	jogador.global_position = vila.tonho.global_position + Vector3(-1.5, 0, 0)
	jogador.velocity = Vector3.ZERO
	await quadros(5)
	conferir("a dica diz A", vila.dica.tr(vila.dica.text).begins_with("A   Falar com"))
	await foto("perto")
	await apertar(JOY_BUTTON_A)
	await esperar(func() -> bool: return vila.lugar_da_consulta.get_child_count() > 0)
	var tela: Control = vila.lugar_da_consulta.get_child(0)
	tela.caminho_do_diario = "user://teste_controle/consultas.jsonl"
	await quadros(30)
	conferir("a consulta começa com um botão marcado", root.gui_get_focus_owner() != null and tela.is_ancestor_of(root.gui_get_focus_owner()))
	conferir("o direcional chega em admitir que não sabe", await ir_ate(tela.get_node("%Admitir")))
	await foto("consulta")
	await apertar(JOY_BUTTON_A)
	conferir("A responde", await esperar(func() -> bool: return vila.get_node("Encenacao").roteiro != null))
	await quadros(30)
	await apertar(JOY_BUTTON_A)
	conferir("A pula a cena", await esperar(func() -> bool: return tela.visible))
	await quadros(5)
	conferir("o direcional chega em voltar", await ir_ate(tela.recomecar))
	await apertar(JOY_BUTTON_A)
	conferir("e a rua volta", await esperar(func() -> bool: return jogador.ativo and not vila.conversando))
	await quadros(30)


# Com o controle na mão, nenhum texto do jogo pode citar uma tecla.
func testar_frases() -> void:
	var tecla := RegEx.create_from_string("(*UCP)^E  |[Aa]perte [B-Z]\\b(?<!X)|W A S D|\\b(Enter|Esc|Shift|Tab|F3|Espaço|clique|mouse|teclado|tecla|Segure C)\\b")
	var sobras: Array[String] = []
	for arquivo in DirAccess.get_files_at("res://textos"):
		juntar_sobras(JSON.parse_string(FileAccess.get_file_as_string("res://textos/" + arquivo)), tecla, sobras)
	conferir("nenhuma frase cita uma tecla %s" % [sobras], sobras.is_empty())


func juntar_sobras(valor: Variant, tecla: RegEx, sobras: Array[String]) -> void:
	if valor is String:
		if tecla.search(controle.tr(valor.replace("{n}", "4").replace("{tecla}", "2"))):
			sobras.append(valor)
	elif valor is Array or valor is Dictionary:
		for item: Variant in (valor if valor is Array else valor.values()):
			juntar_sobras(item, tecla, sobras)
