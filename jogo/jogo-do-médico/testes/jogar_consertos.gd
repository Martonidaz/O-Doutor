extends SceneTree
# Cada teste repete um defeito que já aconteceu, para ele não voltar.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar_consertos.gd

var falhas := 0
var partida: Node
var vila: Node3D


func _init() -> void:
	jogar()


func conferir(nome: String, passou: bool) -> void:
	print("ok     " if passou else "FALHOU ", nome)
	if not passou:
		falhas += 1


func quadros(n: int) -> void:
	for i in n:
		await process_frame


func esperar(condicao: Callable, limite := 1200) -> bool:
	for i in limite:
		if condicao.call():
			return true
		await process_frame
	return false


func abrir(dia := 1, marcas: Array[String] = [], fim_do_dia := false, cidade := 0) -> void:
	partida.comecar()
	partida.historia_ligada = not marcas.is_empty()
	partida.dia = dia
	partida.marcas = marcas
	partida.cidade = cidade
	partida.atendidos_hoje = 9 if fim_do_dia else 0
	change_scene_to_file("res://vila/vila.tscn")
	await scene_changed
	vila = current_scene
	await quadros(20)


func jogar() -> void:
	await process_frame
	partida = root.get_node("Partida")
	partida.valentoes_ligados = false
	partida.casos_ligados = false
	partida.visitas_ligadas = false
	partida.arquivo = "user://teste_consertos/partida.save"
	await bancada_depois_de_colher()
	await fim_do_expediente()
	await celular_em_segundo_plano()
	await dormir_no_tiroteio()
	await cena_de_noite()
	await cena_de_dia()
	await bau_de_roupas()
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func bancada_depois_de_colher() -> void:
	await abrir()
	await vila.colher(vila.get_node("Ervas/Erva1"))
	vila.preparar("dose")
	conferir("dá para usar a bancada depois de colher", await esperar(func() -> bool: return vila.painel.visible, 600) and partida.mala.doses == 1)


func fim_do_expediente() -> void:
	await abrir(1, [], true)
	conferir("sem paciente, ninguém fica no alpendre", not vila.tonho.is_visible_in_tree() and vila.objetivo.text != "")
	await abrir()
	partida.atendidos_hoje = 2
	await vila.fechar_consulta(Control.new())
	vila.mudar_de_cidade(1)
	conferir("dá para mudar de cidade depois do último paciente", "Pedra Branca" in vila.noticias.text)


func celular_em_segundo_plano() -> void:
	DirAccess.remove_absolute(partida.arquivo)
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	conferir("ir para segundo plano guarda a partida", FileAccess.file_exists(partida.arquivo))


func dormir_no_tiroteio() -> void:
	await abrir(21, ["cena_iria"], true)
	vila.dormir()
	await esperar(func() -> bool:
		if vila.painel.visible:
			vila.painel.get_node("%Opcoes").get_child(0).pressed.emit()
		return vila.tiroteio.ligado, 6000)
	vila.dormir()
	await quadros(60)
	conferir("não dá para dormir no meio do tiroteio", vila.tiroteio.ligado and vila.jogador.ativo)


func cena_de_noite() -> void:
	await abrir(5, ["cena_pipa"], true)
	vila.jogador.montar(vila.cavalo)
	vila.dormir()
	await esperar(func() -> bool: return vila.painel.visible)
	conferir("ninguém entra a cavalo numa cena", vila.jogador.cavalo == null and is_zero_approx(vila.jogador.boneco.position.y))
	await abrir(21, ["cena_iria"], true, 1)
	vila.legenda.text = "♪ um verso"
	vila.dormir()
	await esperar(func() -> bool: return vila.painel.visible)
	conferir("o forró da cena fica na praça da cena", vila.forro.salao.global_position.distance_to(vila.cena.palco.global_position) < 6.0)
	conferir("a letra do forró não fica por cima da cena", vila.legenda.text == "")


func cena_de_dia() -> void:
	await abrir(3, ["cena_defunto"])
	vila.cena.tocar()
	await esperar(func() -> bool:
		if vila.painel.visible:
			vila.painel.get_node("%Opcoes").get_child(0).pressed.emit()
		return not vila.cena.tocando, 6000)
	conferir("depois da cena, o relógio volta para o expediente", vila.ceu.hora < 8.0)


func apertar(comeco: String) -> void:
	for botao: Button in vila.painel.get_node("%Opcoes").get_children():
		if botao.text.begins_with(comeco):
			botao.pressed.emit()
			return
	conferir("há um botão " + comeco, false)


# Troca a roupa pelos botões, como quem joga, e confere o corpo, a vila, a cena e a partida guardada.
func bau_de_roupas() -> void:
	await abrir(8, ["cena_meninos", "retirantes_acolhidos"])
	conferir("a peça nova é notícia de manhã", "peças novas no seu baú" in vila.noticias.text and "chapéu de palha" in vila.noticias.text)
	vila.jogador.global_position = vila.casa.get_node("Bau").global_position + Vector3(1.2, 0, 0)
	await quadros(5)
	conferir("perto do baú, a dica é do baú", vila.dica.text == "E   Abrir o baú de roupas")
	vila.alvo_perto().acao.call()
	apertar("Roupa")
	apertar("Sua camisa de antes")
	apertar("Voltar")
	apertar("Chapéu")
	apertar("Chapéu de palha")
	apertar("Voltar")
	apertar("Fechar")
	var boneco: Node3D = vila.jogador.boneco
	var camisa: Color = boneco.cor_roupa
	conferir("a roupa aparece no corpo", partida.aparencia.roupa == "camisa" and not boneco.get_node("%Copa").visible and boneco.get_node("%Chapeu").get_child_count() > 4)
	conferir("fechar o baú devolve o controle", vila.jogador.ativo and not vila.painel.visible)
	var inacia: Node3D = vila.get_node("Moradores/Inacia")
	conferir("Inácia tem o que dizer da camisa", "parece gente" in inacia.novidade)
	inacia.cumprimentar()
	conferir("e diz uma vez só", "parece gente" in inacia.fala.text and inacia.novidade == "")
	vila.cena.tocar()  # a cena de Damião, que reconhece o paletó
	await esperar(func() -> bool: return vila.painel.visible)
	conferir("na cena do paletó, Bento está de paletó", vila.cena.cena.id == "damiao" and boneco.cor_roupa != camisa)
	await esperar(func() -> bool:
		if vila.painel.visible:
			vila.painel.get_node("%Opcoes").get_child(0).pressed.emit()
		return not vila.cena.tocando, 6000)
	conferir("depois dela, volta a roupa escolhida", boneco.cor_roupa == camisa)
	partida.dinheiro = 50
	vila.abrir_loja()
	apertar("Paletó novo")
	conferir("quem compra o paletó sai com ele", partida.aparencia.roupa == "linho")
	vila.fechar_painel()
