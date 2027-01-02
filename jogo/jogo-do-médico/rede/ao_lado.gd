extends Node
# Dois jogadores no mesmo computador. Este nó abre a segunda cópia do jogo, põe as janelas lado a lado,
# dá um controle a cada uma e evita que as duas façam o mesmo som. Os outros entram na mesma sala pela rede.

const Segundo = preload("res://regras/segundo.gd")

var rede: Node
var recado: Dictionary = Segundo.ler(OS.get_cmdline_user_args())  # só a segunda cópia tem
var copia := -1  # o número do programa que eu abri, na primeira cópia
var janela_antes := {}
var gente_antes := 0
var ja_entrou := false
var desde_a_olhada := 0.0


func _ready() -> void:
	rede = get_parent()
	if e_o_segundo():
		arrumar_a_segunda.call_deferred()  # depois de as opções serem lidas


static func pode() -> bool:
	return OS.get_name() in Segundo.COMPUTADORES


func e_o_segundo() -> bool:
	return not recado.is_empty()


func lado_a_lado() -> bool:
	return copia != -1 or e_o_segundo()


# --- A primeira cópia --------------------------------------------------------

# Abre a vila e já chama quem está ao lado.
func abrir_para_dois() -> void:
	if Input.get_connected_joypads().is_empty():
		contar(rede.textos.ao_lado.sem_controle)
	elif rede.abrir():
		chamar()


# Vale em qualquer sala: na minha, na de outra casa e pela internet. A segunda cópia entra pela mesma porta.
# O teste diz quantos controles há, porque o Godot não deixa inventar um.
func chamar(controles := Input.get_connected_joypads().size()) -> void:
	var divisao := Segundo.repartir(controles)
	if divisao.is_empty():
		contar(rede.textos.ao_lado.sem_controle)
		return
	var projeto := ProjectSettings.globalize_path("res://") if OS.has_feature("editor") else ""
	copia = OS.create_process(OS.get_executable_path(), Segundo.argumentos(projeto, Segundo.recado(onde(), divisao.segundo, rede.identidade)))
	if copia == -1:
		contar(rede.textos.ao_lado.nao_abriu)
		return
	Controle.usar_so(divisao.primeiro)
	Input.ignore_joypad_on_unfocused_application = false
	dividir_a_tela()
	gente_antes = rede.outros.size()
	rede.mudou.connect(voltar_a_frente)
	rede.mudou.emit()


func onde() -> String:
	if rede.pela_internet():
		return rede.codigo_da_sala()
	return "127.0.0.1" if rede.estado == rede.DONO else rede.ultimo_endereco


func contar(texto: String) -> void:
	rede.recado = texto
	rede.mudou.emit()


# A cópia nova abre na frente e fica com o teclado. Quando o doutor dela chega, o teclado volta para cá.
func voltar_a_frente() -> void:
	if rede.outros.size() <= gente_antes:
		return
	rede.mudou.disconnect(voltar_a_frente)
	get_window().grab_focus()


func dividir_a_tela() -> void:
	var janela := get_window()
	janela_antes = {"mode": janela.mode, "borderless": janela.borderless, "size": janela.size, "position": janela.position}
	por_na_metade(0)


func por_na_metade(qual: int) -> void:
	var janela := get_window()
	var lugar := Segundo.metade(DisplayServer.screen_get_usable_rect(janela.current_screen), qual)
	janela.mode = Window.MODE_WINDOWED
	janela.borderless = true
	janela.position = lugar.position
	janela.size = lugar.size


# A segunda fechou: a tela e os controles voltam a ser de um só.
func desfazer() -> void:
	copia = -1
	if rede.mudou.is_connected(voltar_a_frente):
		rede.mudou.disconnect(voltar_a_frente)
	Controle.usar_so(Controle.TODOS)
	Input.ignore_joypad_on_unfocused_application = true
	var janela := get_window()
	for nome: String in ["borderless", "size", "position", "mode"]:  # a tela cheia por último, senão o tamanho a desfaz
		janela.set(nome, janela_antes[nome])
	rede.mudou.emit()


# --- A segunda cópia ---------------------------------------------------------

func arrumar_a_segunda() -> void:
	por_na_metade(1)
	Input.ignore_joypad_on_unfocused_application = false
	Controle.usar_so(recado.controle)
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Musica"), true)  # a primeira já toca


# O menu inicial chama. Só na primeira vez: depois, quem saiu da sala saiu porque quis.
func entrar() -> bool:
	if not e_o_segundo() or ja_entrou:
		return false
	ja_entrou = true
	return rede.entrar(recado.endereco)


# Os dois ouvem a mesma cena em grupo, pelas mesmas caixas de som: só a primeira cópia fala.
func calar_o_eco() -> void:
	var eco: bool = rede.junto() and rede.cenas.plano.get("gente", []).any(func(quem: int) -> bool:
		return rede.outros.get(quem, {}).get("id", "") == recado.vizinho)
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Voz"), eco or Som.volumes["Voz"] <= 0.0)


# --- As duas -----------------------------------------------------------------

func _process(delta: float) -> void:
	if not lado_a_lado():
		return
	# O mouse é de quem está com a janela na frente. A outra não pode prender a seta.
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not get_window().has_focus():
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if e_o_segundo():
		calar_o_eco()
		return
	desde_a_olhada += delta
	if desde_a_olhada >= 1.0:
		desde_a_olhada = 0.0
		if not OS.is_process_running(copia):
			desfazer()
