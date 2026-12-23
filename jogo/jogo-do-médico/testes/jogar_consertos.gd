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
	partida.arquivo = "user://teste_consertos/partida.save"
	await bancada_depois_de_colher()
	await fim_do_expediente()
	await celular_em_segundo_plano()
	await dormir_no_tiroteio()
	await cena_de_noite()
	await cena_de_dia()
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
	await abrir(17, ["cena_iria"], true)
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
	await abrir(19, ["cena_iria"], true, 1)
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
