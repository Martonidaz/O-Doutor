extends Control
# Um painel com título, texto e botões. Serve para a conversa, a bancada e a loja.


# Cada opção é um dicionário: "texto", "acao" (a função do botão) e "ativa".
func mostrar(titulo: String, texto: String, opcoes: Array[Dictionary]) -> void:
	%Titulo.text = titulo
	%Texto.text = texto
	for antigo in %Opcoes.get_children():
		%Opcoes.remove_child(antigo)
		antigo.queue_free()
	var foco: Button = null
	for opcao in opcoes:
		var botao: Button = %Modelo.duplicate()
		botao.unique_name_in_owner = false
		botao.text = opcao.texto
		botao.disabled = not opcao.get("ativa", true)
		botao.pressed.connect(opcao.acao)
		botao.show()
		%Opcoes.add_child(botao)
		if foco == null and not botao.disabled:
			foco = botao
	show()
	if foco:
		foco.grab_focus()
