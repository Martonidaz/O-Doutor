extends Control
# Um painel com título, texto e botões. Serve para a conversa, a bancada e a loja.
# As teclas de 1 a 9 apertam os botões, e Esc aperta o de sair.

var saida: Button  # o botão que Esc aperta. Sem ele, Esc não faz nada: há coisas que é preciso responder
var espera := 0.0  # segundos que faltam para a pessoa desistir de esperar
var espera_toda := 0.0
var ao_cansar: Callable


# A pessoa espera estes segundos pela resposta. Depois, acontece "acao".
func esperar(segundos: float, acao: Callable) -> void:
	if Preferencias.valores.conversas == "calma":
		return
	espera = segundos
	espera_toda = segundos
	ao_cansar = acao
	%Paciencia.value = 1.0
	%Paciencia.show()


func ajudar(texto: String) -> void:
	%Ajuda.text = texto
	%Ajuda.visible = not Toque.get_node("Controles").ligado


func _process(delta: float) -> void:
	if espera <= 0.0 or not visible:
		return
	espera -= delta
	%Paciencia.value = espera / espera_toda
	if espera <= 0.0:
		ao_cansar.call()


func _input(evento: InputEvent) -> void:
	if not is_visible_in_tree() or get_tree().paused:
		return
	if evento.is_action_pressed("ui_cancel") and saida:
		get_viewport().set_input_as_handled()
		saida.pressed.emit()
	elif evento is InputEventKey and evento.pressed and not evento.echo and not %Nome.visible:
		var numero: int = evento.physical_keycode - KEY_1
		if numero >= 0 and numero < mini(9, %Opcoes.get_child_count()):
			get_viewport().set_input_as_handled()
			var botao: Button = %Opcoes.get_child(numero)
			if not botao.disabled:
				botao.pressed.emit()


# De lado, o painel cobre a direita. Deitado, cobre só a faixa de baixo, como legenda de filme.
func deitar(sim: bool) -> void:
	anchor_left = 0.0 if sim else 0.42
	anchor_top = 0.62 if sim else 0.0
	$Fundo.color.a = 0.82 if sim else 0.96
	$Margem.add_theme_constant_override("margin_left", 150 if sim else 32)
	$Margem.add_theme_constant_override("margin_right", 150 if sim else 32)
	$Margem.add_theme_constant_override("margin_top", 14 if sim else 28)
	$Margem/Coluna.add_theme_constant_override("separation", 7 if sim else 16)


# Cada opção é um dicionário: "texto", "acao" (a função do botão), "ativa" e "sai" (é o botão de ir embora).
# "foco" é o botão que já começa escolhido, para o teclado não voltar ao primeiro a cada clique.
func mostrar(titulo: String, texto: String, opcoes: Array[Dictionary], colunas := 1, foco := 0) -> void:
	%Nome.hide()
	%Paciencia.hide()
	%Ajuda.hide()
	espera = 0.0
	saida = null
	# Botão para o dedo é mais alto: no celular, lista comprida vai em duas colunas.
	if colunas == 1 and opcoes.size() > 8 and Toque.get_node("Controles").ligado:
		colunas = 2
	%Opcoes.columns = colunas
	# Lista comprida em uma coluna só: os botões encostam um no outro, para o último não sair da tela.
	var cheio := opcoes.size() > 9 and colunas == 1
	%Opcoes.add_theme_constant_override("v_separation", 3 if cheio else 8)
	%Modelo.custom_minimum_size.y = 38 if cheio else 44
	%Titulo.text = titulo
	%Texto.text = texto
	%Texto.visible = texto != ""
	for antigo in %Opcoes.get_children():
		%Opcoes.remove_child(antigo)
		antigo.queue_free()
	for opcao in opcoes:
		var botao: Button = %Modelo.duplicate()
		botao.unique_name_in_owner = false
		botao.text = opcao.texto
		botao.disabled = not opcao.get("ativa", true)
		botao.pressed.connect(opcao.acao)
		botao.show()
		%Opcoes.add_child(botao)
		if opcao.get("sai", false) or opcoes.size() == 1:
			saida = botao
	show()
	var botoes := %Opcoes.get_children()
	for i in botoes.size():
		var candidato: Button = botoes[(foco + i) % botoes.size()]
		if not candidato.disabled:
			candidato.grab_focus()
			break


# Abre o lugar de escrever. Vem depois de mostrar(), que o esconde. Enter chama "confirmar".
func pedir_nome(sugestao: String, limite: int, confirmar: Callable) -> void:
	%Nome.max_length = limite
	%Nome.text = sugestao
	for ligacao: Dictionary in %Nome.text_submitted.get_connections():
		%Nome.text_submitted.disconnect(ligacao.callable)
	%Nome.text_submitted.connect(confirmar.unbind(1))
	%Nome.show()


func nome_escrito() -> String:
	return %Nome.text
