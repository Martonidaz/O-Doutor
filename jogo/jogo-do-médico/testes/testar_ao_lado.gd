extends SceneTree
# Dois jogadores no mesmo computador: o recado, as pastas, as metades da tela e um controle para cada um. E o doutor só de jogar junto.
#   godot --headless --path . --script res://testes/testar_ao_lado.gd
# Com "-- ao-lado=..." ele é a segunda cópia, e responde o que vê.

const Segundo = preload("res://regras/segundo.gd")
const PASTA := "user://teste_ao_lado/"

var falhas := 0


func _init() -> void:
	comecar.call_deferred()


func conferir(nome: String, passou: bool) -> void:
	print("ok     " if passou else "FALHOU ", nome)
	if not passou:
		falhas += 1


func comecar() -> void:
	if Segundo.e_o_segundo():
		print("PASTAS ", [root.get_node("Partida").arquivo, root.get_node("Rede").arquivo, Segundo.opcoes("opcoes.cfg")])
		quit()
		return
	testar_o_recado()
	testar_a_segunda_copia()
	testar_as_metades()
	testar_os_controles()
	testar_os_lugares()
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func testar_o_recado() -> void:
	var ida := Segundo.recado("192.168.0.7:7777", 1, "ab12")
	conferir("o recado volta igual", Segundo.ler(["outra", ida]) == {"endereco": "192.168.0.7:7777", "controle": 1, "vizinho": "ab12"})
	conferir("sem recado, é a primeira cópia", Segundo.ler(["visita"]).is_empty() and Segundo.pasta() == "user://")
	for torto: String in ["ao-lado=", "ao-lado=,1,a", "ao-lado=casa,x,a", "ao-lado=casa,1"]:
		conferir("recado estragado não vale: " + torto, Segundo.ler([torto]).is_empty())
	conferir("sem controle, não há segundo jogador", Segundo.repartir(0).is_empty())
	conferir("com um, o primeiro fica no teclado", Segundo.repartir(1) == {"primeiro": -2, "segundo": 0})
	conferir("com dois ou mais, um para cada", Segundo.repartir(2) == {"primeiro": 0, "segundo": 1} and Segundo.repartir(3) == Segundo.repartir(2))


func testar_a_segunda_copia() -> void:
	var saida := []
	OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"),
		"--script", "res://testes/testar_ao_lado.gd", "--", Segundo.recado("127.0.0.1", 0, "ab12")], saida)
	conferir("a segunda cópia guarda tudo na pasta dela", str(["user://segundo/partida.save", "user://segundo/rede.cfg", "user://segundo/opcoes.cfg"]) in saida[0])


func testar_as_metades() -> void:
	for tela: Rect2i in [Rect2i(0, 0, 1920, 1040), Rect2i(100, 30, 1367, 700)]:
		var esquerda := Segundo.metade(tela, 0)
		var direita := Segundo.metade(tela, 1)
		conferir("as metades cobrem a tela %s sem se cruzar" % tela.size, esquerda.merge(direita) == tela
			and not esquerda.intersects(direita) and esquerda.get_area() + direita.get_area() == tela.get_area())


func apertou(aparelho: int) -> InputEventJoypadButton:
	var evento := InputEventJoypadButton.new()
	evento.device = aparelho
	evento.button_index = JOY_BUTTON_A
	evento.pressed = true
	return evento


func testar_os_controles() -> void:
	var controle := root.get_node("Controle")
	conferir("sozinho, qualquer controle serve", apertou(0).is_action_pressed("ui_accept") and apertou(5).is_action_pressed("ui_accept"))
	controle.lugar = 1
	controle.meu = 5
	controle.acertar_as_acoes()
	conferir("com dois jogadores, só o meu aperta", apertou(5).is_action_pressed("ui_accept") and not apertou(0).is_action_pressed("ui_accept"))
	conferir("e só o meu é ouvido", controle.e_meu(apertou(5)) and not controle.e_meu(apertou(0)) and controle.e_meu(InputEventKey.new()))
	controle.usar_so(controle.NENHUM)
	conferir("quem está no teclado não ouve controle nenhum", not apertou(0).is_action_pressed("ui_accept") and not controle.e_meu(apertou(0)))
	controle.usar_so(0)
	conferir("o controle que ainda não foi ligado não vira outro", controle.meu == controle.NENHUM)
	controle.usar_so(controle.TODOS)
	conferir("no fim, todos voltam a servir", apertou(0).is_action_pressed("ui_accept") and apertou(5).is_action_pressed("ui_accept"))


func testar_os_lugares() -> void:
	var partida := root.get_node("Partida")
	var rede := root.get_node("Rede")
	DirAccess.make_dir_recursive_absolute(PASTA)
	for velho in DirAccess.get_files_at(PASTA):
		DirAccess.remove_absolute(PASTA + velho)
	partida.arquivo = PASTA + "partida.save"
	partida.escolher(1)
	partida.dinheiro = 11
	partida.guardar()
	partida.escolher(partida.LUGAR_DE_JUNTO)
	partida.dinheiro = 22
	partida.guardar()
	conferir("o doutor de jogar junto não mexe no outro", partida.resumo(1).dinheiro == 11 and partida.resumo(partida.LUGAR_DE_JUNTO).dinheiro == 22)
	conferir("e não conta como uma das três partidas", partida.ocupados() == [1] and partida.ultima() == 1)
	var folha: PanelContainer = load("res://menu/partidas.gd").new()
	root.add_child(folha)
	folha.abrir(false)
	conferir("sozinho, a folha mostra as três", folha.linhas.get_child_count() == 3)
	rede.estado = rede.VISITA
	folha.abrir(false)
	conferir("com a vila aberta, mostra também a de jogar junto, já escolhida", folha.linhas.get_child_count() == 4
		and "Só para jogar junto. " in folha.botao_do(4).text and folha.botao_do(4).has_focus())
	rede.estado = rede.SOZINHO
	folha.queue_free()
