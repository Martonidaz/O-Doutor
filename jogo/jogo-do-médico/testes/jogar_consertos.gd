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
	partida.vida_ligada = false
	partida.valentoes_ligados = false
	partida.casos_ligados = false
	partida.acasos_ligados = false
	partida.visitas_ligadas = false
	partida.arquivo = "user://teste_consertos/partida.save"
	await bancada_depois_de_colher()
	await fim_do_expediente()
	await celular_em_segundo_plano()
	await dormir_no_tiroteio()
	await cena_de_noite()
	await cena_de_dia()
	await bau_de_roupas()
	await bater_correndo()
	await apear_na_parede()
	await cachorro_no_acude()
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


# Corre para cima de cada coisa, vindo de oito lados. Devolve a maior altura a que ele chegou.
func correr_contra(coisas: Array) -> float:
	var alto := 0.0
	Input.action_press("correr")
	Input.action_press("frente")
	for coisa: Node3D in coisas:
		for i in 8:
			var volta := TAU * i / 8
			vila.jogador.global_position = coisa.global_position * Vector3(1, 0, 1) + Vector3(sin(volta), 0, cos(volta)) * 3.0
			vila.jogador.velocity = Vector3.ZERO
			vila.jogador.braco.rotation.y = volta
			for n in 60:
				await physics_frame
				alto = maxf(alto, vila.jogador.global_position.y)
	Input.action_release("correr")
	Input.action_release("frente")
	return alto


func bater_correndo() -> void:
	await abrir()
	vila.conversando = true  # para ninguém puxar assunto no meio da corrida
	var coisas: Array = [vila.get_node("Moradores/Nicolau"), vila.get_node("Moradores/Salustiano"), vila.get_node("Poco")]
	coisas += vila.get_node("Soltos").get_children().filter(func(solto: Node) -> bool: return solto is RigidBody3D and solto.tipo != "pote").slice(0, 4)
	var a_pe: float = await correr_contra(coisas)
	conferir("bater correndo não leva ninguém para cima (%.2f m)" % a_pe, a_pe < 0.05)
	vila.jogador.montar(vila.cavalo)
	var a_cavalo: float = await correr_contra(coisas)
	conferir("nem a cavalo (%.2f m)" % a_cavalo, a_cavalo < 0.05)


# A parede fica do lado em que ele costuma descer.
func apear_na_parede() -> void:
	await abrir()
	var jogador: CharacterBody3D = vila.jogador
	jogador.montar(vila.cavalo)
	jogador.global_position = Vector3(0, 0, 9)
	jogador.boneco.rotation.y = 0.0
	await quadros(10)
	vila.get_node("Mapa").parede(Vector3(0.2, 3, 4), jogador.global_position + Vector3(0.5, 1.5, 0))
	await physics_frame
	await physics_frame
	var antes := jogador.global_position.x
	jogador.apear()
	conferir("com parede de um lado, apeia do outro", jogador.global_position.x < antes - 0.5)


func cachorro_no_acude() -> void:
	await abrir()
	var cachorro: Node3D = vila.get_node("Bichos").get_children().filter(func(bicho: Node) -> bool: return bicho.tipo == "cachorro")[0]
	partida.amigos.append(String(cachorro.name))
	var agua: Vector3 = vila.get_node("Mapa").arredores.agua.global_position * Vector3(1, 0, 1)
	var afagar := func() -> bool: return vila.alvos().any(func(alvo: Dictionary) -> bool: return alvo.no == cachorro)
	conferir("no seco, o cachorro aceita carinho", afagar.call())
	vila.get_node("Mapa").arredores.encher(1.0)
	vila.jogador.global_position = agua
	cachorro.global_position = agua + Vector3(1.0, 0, 0)
	await quadros(30)
	conferir("na água funda, o cachorro nada", cachorro.nadando() and cachorro.corpo.position.y < cachorro.altura - 0.2)
	conferir("e não dá para fazer carinho nele", not afagar.call())
	cachorro.global_position = agua + Vector3(11, 0, 0)
	await quadros(2)
	conferir("quem está na água não afaga quem está no seco", not afagar.call())
	vila.jogador.global_position = agua + Vector3(12, 0, 0)
	await quadros(5)
	conferir("ao sair, ele se sacode e volta a aceitar", cachorro.sacudindo > 0.0 and afagar.call())
