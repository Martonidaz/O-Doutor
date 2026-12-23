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
func mostrar(titulo: String, texto: String, opcoes: Array[Dictionary]) -> void:
	%Titulo.text = titulo
	%Texto.text = texto
	%Texto.visible = texto != ""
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
