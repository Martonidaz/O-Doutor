extends SceneTree
# Joga um atendimento de cada tipo na vila montada: ferida, nervos, bebedeira, bicho, mal demorado, pedido, volta e luto.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar_atendimentos.gd
# Com FOTOS=/pasta e uma janela, guarda uma imagem de cada tela. Com SO=bicho, joga só os desse nome.

const Casos = preload("res://regras/casos.gd")
const LIMITE := 1500

var falhas := 0
var partida: Node
var vila: Node3D
var jogador: CharacterBody3D


func _init() -> void:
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


func foto(nome: String, quadros := 20) -> void:
	if OS.get_environment("FOTOS") == "":
		return
	for i in quadros:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("FOTOS"), nome])


func botao_com(texto: String, onde: Node) -> Button:
	for botao: Button in onde.find_children("*", "Button", true, false):
		if botao.is_visible_in_tree() and texto in botao.text:
			return botao
	return null


func jogar() -> void:
	await process_frame
	partida = root.get_node("Partida")
	partida.arquivo = "user://teste_atendimentos/partida.save"
	partida.historia_ligada = false
	partida.vida_ligada = false
	partida.acasos_ligados = false
	partida.valentoes_ligados = false
	partida.visitas_ligadas = false
	partida.dia = 5
	partida.vagas = 99
	partida.dinheiro = 50
	partida.clinica.seed = 3
	await montar()

	await atender({"tipo": "ferida", "doenca": "bala", "fase": 2}, ferida)
	await atender({"tipo": "ferida", "doenca": "cobra", "fase": 2}, func(tela: Control) -> void:
		conferir("a estrada tem risco, e o botão diz", "65%" in tela.get_node("%Admitir").text)
		tela.escolher("admitir"))
	await atender({"tipo": "nervos"}, nervos)
	await atender({"tipo": "bebado"}, diagnosticar.bind(4, "Vigiar"))
	await atender({"tipo": "bicho", "bicho": "cabra"}, bicho)
	await atender({"tipo": "bicho", "bicho": "jumento"}, diagnosticar.bind(4, "Separar"))
	await atender({"tipo": "demorado"}, diagnosticar.bind(4, "Xarope de ferro"))
	await atender({"tipo": "pedido", "pedido": 0}, pedido)
	await atender({"tipo": "doente", "doenca": "maleita", "fase": 2, "volta": true, "riscadas": ["disenteria"]}, volta)
	await atender({"tipo": "doente", "pechincha": true}, pechincha)
	await testar_luto()
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func montar() -> void:
	change_scene_to_file("res://vila/vila.tscn")
	await scene_changed
	vila = current_scene
	jogador = vila.get_node("Jogador")
	for alguem in vila.get_node("Gente").get_children():
		alguem.queue_free()


# Põe este atendimento no alpendre, abre a consulta, faz o que "roteiro" manda e espera voltar para a rua.
func atender(vez: Dictionary, roteiro: Callable) -> void:
	var nome: String = (vez.tipo + " " + vez.get("doenca", vez.get("bicho", ""))).strip_edges()
	var so := OS.get_environment("SO")  # SO=bicho joga só os atendimentos com esse nome
	if so != "" and not so in nome:
		return
	var inteiro := {"doenca": "", "fase": 1, "riscadas": [], "volta": false, "pechincha": false}
	partida.da_vez = inteiro.merged(vez, true).merged({"vez": [partida.dia, partida.atendidos_hoje, partida.fila[0]]})
	var antes: int = partida.atendidos_hoje
	vila.receber_paciente()
	if vez.tipo != "doente":
		conferir("%s: o aviso da rua diz o que chegou" % nome, vila.ficha.nome in vila.objetivo.text and not "{" in vila.objetivo.text)
	vila.abrir_consulta()
	await esperar(func() -> bool: return vila.lugar_da_consulta.get_child_count() > 0 and vila.cortina.modulate.a <= 0)
	var tela: Control = vila.lugar_da_consulta.get_child(0)
	tela.caminho_do_diario = "user://teste_atendimentos/consultas.jsonl"
	conferir("%s: nenhuma chave sobra no texto" % nome, not "{" in tela.historia.text + tela.caderno.text)
	await foto(nome.replace(" ", "-"))
	await roteiro.call(tela)
	await foto(nome.replace(" ", "-") + "-cena", 150)
	conferir("%s: a consulta termina" % nome, await esperar(func() -> bool: return tela.visible and tela.recomecar.visible))
	conferir("%s: nenhuma chave sobra no fim" % nome, not "{" in tela.historia.text)
	var medico: Node3D = jogador.boneco
	conferir("%s: o doutor volta a ficar em pé" % nome, medico.agachado == 0.0 and medico.curvatura == 0.0 and not medico.posando)
	tela.recomecar.pressed.emit()
	conferir("%s: volta para a rua, com um atendido a mais" % nome, await esperar(func() -> bool: return jogador.ativo) and partida.atendidos_hoje == antes + 1)


func ferida(tela: Control) -> void:
	conferir("na ferida não há perguntas nem tônico para vender", not tela.get_node("%Tonico").visible and tela.perguntas.get_child_count() == 6)
	var lugar := jogador.boneco.position as Vector3
	for passo: String in ["Apertar com", "Procurar", "Lavar", "Costurar"]:
		botao_com(passo, tela).pressed.emit()
		if passo == "Procurar":
			await foto("gesto-cuidar", 45)
	conferir("quatro passos, e acabou o tempo", tela.perguntas.get_child_count() == 0 and "40%" in tela.get_node("%Tratar").text)
	tela.get_node("%Tratar").pressed.emit()
	conferir("o caso guarda os passos", partida.pendentes[-1].passos.size() == 4 and partida.pendentes[-1].fase == 2)
	conferir("e o médico está onde estava", jogador.boneco.position.is_equal_approx(lugar))


func nervos(tela: Control) -> void:
	tela.descobrir("perda")
	tela.mostrar_remedios()
	var honra: int = partida.honra
	conferir("há seis caminhos, e um deles é cruel", tela.remedios.get_child_count() == 8)
	botao_com("asilo", tela).pressed.emit()
	conferir("o asilo custa honra na hora", partida.honra == honra - 8)


func bicho(tela: Control) -> void:
	conferir("a cabra está no alpendre", vila.get_node("Encenacao").bicho.is_visible_in_tree())
	conferir("bicho se examina com a habilidade de bicho", partida.perguntas_para("bicho") == 2)
	var praticou: int = partida.pontos.animais
	tela.descobrir("mosca")
	tela.descobrir("manca")
	tela.mostrar_remedios()
	botao_com("Limpar", tela).pressed.emit()
	conferir("e o atendimento ensina a lidar com bicho", partida.pontos.animais > praticou)


func diagnosticar(tela: Control, perguntas: int, remedio: String) -> void:
	conferir("há %d perguntas" % perguntas, tela.perguntas.get_child_count() >= perguntas)
	tela.descobrir(Casos.TIPOS[tela.tipo].perguntas[0])
	tela.mostrar_remedios()
	botao_com(remedio, tela).pressed.emit()


func pedido(tela: Control) -> void:
	conferir("sem veneno na mala, não há o que vender", botao_com("Vender um vidro", tela).disabled)
	var honra: int = partida.honra
	botao_com("Perguntar quem", tela).pressed.emit()
	conferir("ouvir rende honra", partida.honra == honra + 6)


func volta(tela: Control) -> void:
	conferir("o caderno mostra a fase e o que já falhou", "Fase 2 de 3" in tela.caderno.text and "disenteria" in tela.caderno.text)
	tela.escolher("tratar", "quinino")


func pechincha(tela: Control) -> void:
	tela.escolher("tratar", "repouso")
	conferir("a família pede desconto antes do remédio", botao_com("Aceitar a metade", tela) != null)
	await foto("pechincha")
	botao_com("Aceitar a metade", tela).pressed.emit()
	conferir("o trato vale metade", is_equal_approx(partida.pendentes[-1].paga, 0.5))


# Quem morreu não abre a porta. Quem abre é a família, de preto.
func testar_luto() -> void:
	partida.pendentes.clear()
	partida.fila.erase(1)
	partida.fila.push_front(1)
	partida.atender("Rita", "tratar", "pneumonia", "soro", false, {}, "simples", 30, {"tipo": "doente", "fase": 3, "riscadas": []})
	partida.pendentes[0].dia = partida.dia + 1
	partida.dado.seed = 1
	partida.dormir()
	await montar()
	conferir("a notícia conta a morte", "não resistiu" in vila.noticias.text and "{" not in vila.noticias.text)
	conferir("a casa está de luto", "luto" in vila.visitas[0].porta.text)
	conferir("ninguém atende por ela", not vila.moradas.em_casa("Rita"))
	vila.visitar(vila.visitas[0])
	conferir("a família recebe a visita", await esperar(func() -> bool: return "de preto" in vila.noticias.text))
	await esperar(func() -> bool: return jogador.ativo)
