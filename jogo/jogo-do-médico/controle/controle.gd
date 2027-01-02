extends Node
# O controle de videogame. As ações dele moram no project.godot, ao lado das teclas; aqui só se descobre
# se é ele que está na mão, para os textos falarem de A e B em vez de E e Esc.

const FOLGA := 0.5  # a alavanca parada treme um pouco: só vale acima disto
# As mesmas trocas que toque/traducao.gd faz para o dedo. A ordem importa: o mais específico vem antes.
const TROCAS := {
	"^E {2,}": "A   ",
	"Aperte F ou clique": "Aperte X",
	"^F ou clique: bater": "X: bater",
	"Segure C ou o botão direito: defender": "Segure LT: defender",
	"\\nEspaço: esquivar": "\nB: esquivar",
	"saia do caminho: Espaço": "saia do caminho: B",
	"no chão: tecla Espaço": "no chão: B",
	"tecla 1, ou toque no nome dele na tela": "direcional para a esquerda",
	"tecla 2, ou toque no nome dele na tela": "direcional para cima",
	"tecla 3, ou toque no nome dele na tela": "direcional para a direita",
	"Aperte N": "Aperte o direcional para baixo",
	"aperte N": "aperte o direcional para baixo",
	"Aperte E": "Aperte A",
	"aperte E": "aperte A",
	"^E ou clique: avançar     Esc": "A: avançar     B",
	"^E ou Enter: pular$": "A: pular",
	"^1 a \\d+: responder     Esc": "A: responder     B",
	"\\nF3 esconde$": "",
	"^Tab, Esc ou clique": "B",
	"^E ou toque: contar": "A: contar",
	"^W A S D: andar.*$": "Alavancas: andar e câmera     LB: correr     A: agir     X: bater     LT: defender     B: esquivar     Y: arma     RB: trocar     RS: maleta     View: mapa     Menu: menu",
}
# As mesmas, para quando o jogo está em inglês. As frases são as de idiomas/en.
const TROCAS_EM_INGLES := {
	"^E {2,}": "A   ",
	"Press F or click": "Press X",
	"^F or click: hit": "X: hit",
	"Hold C or the right mouse button: block": "Hold LT: block",
	"\\nSpace: dodge": "\nB: dodge",
	"out of the way: Space": "out of the way: B",
	"on the ground: Space key": "on the ground: B",
	"key 1, or tap its name on the screen": "D-pad left",
	"key 2, or tap its name on the screen": "D-pad up",
	"key 3, or tap its name on the screen": "D-pad right",
	"Press N": "Press down on the D-pad",
	"press N": "press down on the D-pad",
	"Press E": "Press A",
	"press E": "press A",
	"^E or click: next     Esc": "A: next     B",
	"^E or Enter: skip$": "A: skip",
	"^1 to \\d+: answer     Esc": "A: answer     B",
	"\\nF3 hides$": "",
	"^Tab, Esc or click": "B",
	"^E or tap: count": "A: count",
	"^W A S D: walk.*$": "Sticks: walk and camera     LB: run     A: act     X: hit     LT: block     B: dodge     Y: weapon     RB: switch     RS: bag     View: map     Menu: menu",
}
# O que a página de comandos das opções mostra.
const BOTOES := [["Alavanca esquerda", "Andar"], ["Alavanca direita", "Girar a câmera. Apertar: maleta. Segurar: chapéu"], ["LB", "Correr"], ["A", "Falar, usar, confirmar"],
	["X", "Bater ou arremessar"], ["LT", "Defender"], ["B", "Esquivar, ou voltar"], ["Y", "Trocar de arma"], ["RB", "Trocar de personagem"],
	["Direcional para baixo", "Dormir"], ["Os outros lados dele", "Golpes de capoeira"], ["View", "Abrir o mapa"], ["Menu", "Abrir o menu"]]

# O mesmo botão, no controle do PlayStation. Os textos são escritos com os nomes do Xbox e trocados na hora.
const NO_PLAYSTATION := {"A": "✕", "B": "○", "X": "□", "Y": "△", "LB": "L1", "LT": "L2", "RB": "R1", "RS": "R3", "View": "Create", "Menu": "Options"}
const SONY := 0x054C  # o número da Sony na lista mundial de fabricantes de aparelhos USB
const NOMES_DA_SONY: Array[String] = ["playstation", "dualsense", "dualshock", "sony", "ps3", "ps4", "ps5"]
const AVISO := "O controle desligou. Ligue de novo, ou continue com o teclado, o mouse ou o toque."

# Quando há dois jogadores no computador, cada cópia do jogo ouve um controle só.
const TODOS := -1
const NENHUM := -2

const Teclado = preload("res://controle/teclado.gd")

var ligado := false
var da_sony := false
var lugar := TODOS  # o lugar deste jogador na fila dos controles ligados
var meu := TODOS  # o número do controle dele
var aparelho := -1  # o número do controle que está na mão
var teclado: CanvasLayer  # o teclado na tela, enquanto está aberto
var aviso: CanvasLayer  # "o controle desligou"
var botao_do_xbox := RegEx.create_from_string("\\b(LB|LT|RB|RS|View|Menu|A|B|X|Y)\\b")


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	# As fontes do jogo não têm os símbolos do PlayStation: quando falta uma letra, o Godot procura na reserva.
	for fonte: Font in [ThemeDB.fallback_font, preload("res://varal/alfa_slab_one.woff2")]:
		fonte.fallbacks = fonte.fallbacks + [preload("res://controle/simbolos.ttf")]
	Input.joy_connection_changed.connect(mudou_a_ligacao)


# Vale o que foi usado por último, como no toque.
func _input(evento: InputEvent) -> void:
	if not e_meu(evento):
		get_viewport().set_input_as_handled()
		return
	if mexeu(evento):
		pegar(evento.device)
		if evento.is_action_pressed("ui_accept") and abrir_teclado():
			get_viewport().set_input_as_handled()
	elif (evento is InputEventKey or evento is InputEventMouseButton or evento is InputEventScreenTouch) and evento.pressed:
		ligar(false)


static func mexeu(evento: InputEvent) -> bool:
	return (evento is InputEventJoypadButton and evento.pressed) or (evento is InputEventJoypadMotion and absf(evento.axis_value) > FOLGA)


# Só pergunta a marca quando o controle muda: a alavanca avisa muitas vezes por segundo.
func pegar(qual: int) -> void:
	if ligado and qual == aparelho:
		return
	aparelho = qual
	var sony := e_da_sony(Input.get_joy_name(qual), Input.get_joy_info(qual))
	if sony != da_sony:
		da_sony = sony
		ligado = false  # para os textos serem trocados de novo
	ligar(true)


static func e_da_sony(nome: String, ficha: Dictionary) -> bool:
	return int(ficha.get("vendor_id", 0)) == SONY or NOMES_DA_SONY.any(func(n: String) -> bool: return n in nome.to_lower())


func ligar(sim: bool) -> void:
	tirar_aviso()
	if sim == ligado:
		return
	ligado = sim
	Preferencias.usar("controle", sim)


# --- Um controle para cada jogador -------------------------------------------

func e_meu(evento: InputEvent) -> bool:
	return lugar == TODOS or not (evento is InputEventJoypadButton or evento is InputEventJoypadMotion) or evento.device == meu


# O Godot compara o número do aparelho antes de dizer que uma ação foi apertada. Em cada ação do jogo, aqui vai o número certo.
func usar_so(qual: int) -> void:
	lugar = qual
	var ligados := Input.get_connected_joypads()
	meu = qual if qual < 0 else ligados[qual] if qual < ligados.size() else NENHUM
	acertar_as_acoes()


func acertar_as_acoes() -> void:
	for acao in InputMap.get_actions():
		for evento in InputMap.action_get_events(acao):
			if evento is InputEventJoypadButton or evento is InputEventJoypadMotion:
				evento.device = meu


# Os dois pegaram o mesmo controle? Um deles passa para o próximo da fila.
func trocar() -> void:
	var quantos := Input.get_connected_joypads().size()
	if quantos > 0:
		usar_so((maxi(lugar, -1) + 1) % quantos)


# --- Os nomes dos botões -----------------------------------------------------

func no_aparelho(texto: String) -> String:
	if not da_sony:
		return texto
	# De trás para a frente, para a troca não mudar o lugar dos botões que ainda faltam.
	var achados := botao_do_xbox.search_all(texto)
	achados.reverse()
	for achado in achados:
		texto = texto.left(achado.get_start()) + NO_PLAYSTATION[achado.get_string()] + texto.substr(achado.get_end())
	return texto


func trocas(em_ingles: bool) -> Dictionary:
	var certas := {}
	var originais := TROCAS_EM_INGLES if em_ingles else TROCAS
	for procura: String in originais:
		certas[procura] = no_aparelho(originais[procura])
	return certas


func botoes() -> Array:
	return BOTOES.map(func(par: Array) -> Array: return [no_aparelho(par[0]), par[1]])


# --- Escrever, e perder o controle -------------------------------------------

func abrir_teclado() -> bool:
	var campo := get_viewport().gui_get_focus_owner() as LineEdit
	if campo == null or not campo.editable or is_instance_valid(teclado):
		return false
	teclado = Teclado.new(campo)
	get_tree().root.add_child(teclado)
	return true


# A pilha acabou no meio de uma briga: o jogo para e espera. O Xbox e o PlayStation exigem isso.
func mudou_a_ligacao(qual: int, chegou: bool) -> void:
	if chegou and lugar >= 0 and meu not in Input.get_connected_joypads():
		usar_so(lugar)  # o meu voltou, ou chegou o que faltava
	if chegou:
		tirar_aviso()
		return
	if not ligado or qual != aparelho:
		return
	var cena := get_tree().current_scene
	var menu := cena.get_node_or_null("Interface/Menu") if cena else null
	if menu and not menu.visible and not get_tree().paused:
		menu.alternar()
	tirar_aviso()
	aviso = CanvasLayer.new()
	aviso.layer = 12
	var folha := PanelContainer.new()
	folha.theme = preload("res://menu/tema_cordel.tres")
	var texto := Label.new()
	texto.text = AVISO
	folha.add_child(texto)
	aviso.add_child(folha)
	get_tree().root.add_child(aviso)
	folha.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	folha.grow_horizontal = Control.GROW_DIRECTION_BOTH


func tirar_aviso() -> void:
	if is_instance_valid(aviso):
		aviso.queue_free()
	aviso = null
