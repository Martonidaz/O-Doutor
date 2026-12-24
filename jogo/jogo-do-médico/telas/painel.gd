extends Control
# Um painel com título, texto e botões. Serve para a conversa, a bancada e a loja.


# De lado, o painel cobre a direita. Deitado, cobre só a faixa de baixo, como legenda de filme.
func deitar(sim: bool) -> void:
	anchor_left = 0.0 if sim else 0.42
	anchor_top = 0.62 if sim else 0.0
	$Fundo.color.a = 0.82 if sim else 0.96
	$Margem.add_theme_constant_override("margin_left", 150 if sim else 32)
	$Margem.add_theme_constant_override("margin_right", 150 if sim else 32)
	$Margem.add_theme_constant_override("margin_top", 14 if sim else 28)
	$Margem/Coluna.add_theme_constant_override("separation", 7 if sim else 16)


# Cada opção é um dicionário: "texto", "acao" (a função do botão) e "ativa".
# "foco" é o botão que já começa escolhido, para o teclado não voltar ao primeiro a cada clique.
func mostrar(titulo: String, texto: String, opcoes: Array[Dictionary], colunas := 1, foco := 0) -> void:
	%Nome.hide()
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
