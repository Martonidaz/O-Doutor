extends SceneTree
# Joga a manhã do doutor: acorda de pijama, sai assim, troca de roupa, toma banho, faz a barba, bebe e atende.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar_asseio.gd
# Com FOTOS=/pasta e uma janela, guarda uma imagem de cada parte.

const LIMITE := 900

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


func quadros(quantos: int) -> void:
	for i in quantos:
		await physics_frame


func foto(nome: String) -> void:
	if OS.get_environment("FOTOS") == "":
		return
	await quadros(20)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("FOTOS"), nome])


func livre() -> bool:
	return jogador.ativo and not vila.conversando and vila.cortina.modulate.a < 0.01


func apertar(texto: String) -> void:
	for botao: Button in vila.painel.find_children("*", "Button", true, false):
		if botao.is_visible_in_tree() and texto in botao.text:
			conferir("o botão \"%s\" está ligado" % texto, not botao.disabled)
			botao.pressed.emit()
			return
	conferir("há um botão " + texto, false)


func dormir() -> void:
	var antiga := vila.get_instance_id() if vila else 0
	partida.atendidos_hoje = partida.vagas
	vila.dormir()
	await esperar(func() -> bool: return current_scene != null and current_scene.get_instance_id() != antiga and current_scene.is_node_ready())
	chegar()
	await quadros(5)


func chegar() -> void:
	vila = current_scene
	jogador = vila.jogador


func em_casa() -> bool:
	return jogador.global_position.distance_to(vila.casa.global_position) < 6.0


func ir(lugar: Vector3) -> void:
	jogador.global_position = lugar
	await quadros(5)


func jogar() -> void:
	await process_frame
	partida = root.get_node("Partida")
	partida.arquivo = "user://teste_asseio/partida.save"
	partida.comecar()
	partida.historia_ligada = false
	partida.vida_ligada = false
	partida.valentoes_ligados = false
	partida.acasos_ligados = false
	change_scene_to_file("res://vila/vila.tscn")
	await scene_changed
	chegar()
	await quadros(5)
	conferir("o primeiro dia começa na rua, vestido", not em_casa() and not partida.de_pijama)
	await testar_manha()
	await testar_vexame()
	await testar_tina()
	await testar_bebida()
	await testar_pouso()
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func testar_manha() -> void:
	await dormir()
	conferir("dorme e acorda em casa, de pijama", em_casa() and partida.de_pijama and "de camisolão" in vila.noticias.text)
	conferir("o corpo está de pijama e touca", jogador.boneco.cor_roupa == vila.bau.Figurino.ROUPAS.pijama[0] and not jogador.boneco.get_node("%Copa").visible)
	await foto("acordar")
	await ir(vila.casa.get_node("Saida").global_position)
	vila.sair()
	conferir("de pijama, a porta pergunta", vila.painel.visible and em_casa())
	await foto("porta")
	apertar("Ficar em casa")
	conferir("dá para ficar", livre() and em_casa())
	vila.sair()
	apertar("Vestir a roupa e sair")
	conferir("vestir na porta leva para a rua, vestido", await esperar(func() -> bool: return not em_casa() and livre()) and not partida.de_pijama)
	conferir("com a roupa escolhida", jogador.boneco.cor_roupa == vila.bau.Figurino.ROUPAS[partida.aparencia.roupa][0] and jogador.boneco.get_node("%Copa").visible)
	await quadros(400)
	conferir("vestido, ninguém comenta", not "pijama" in partida.feito_hoje)


func testar_vexame() -> void:
	await dormir()
	var fama: int = partida.fama
	partida.suspeita = 0
	vila.sair()
	apertar("Sair de camisolão mesmo")
	conferir("sai de pijama", await esperar(func() -> bool: return not em_casa() and livre()) and partida.de_pijama)
	var alguem: Node3D = vila.get_node("Gente").get_child(0)
	jogador.global_position = Vector3(0, 0.1, 6)
	alguem.global_position = Vector3(0, 0.1, 3)
	conferir("quem vê espalha", await esperar(func() -> bool: return "pijama" in partida.feito_hoje))
	conferir("custa fama e levanta suspeita", partida.fama == fama - 3 and partida.suspeita == 10)
	await foto("rua")
	for i in 20:
		vila.asseio.passar_vergonha()
	conferir("com um limite por dia, e um soldado vem", partida.feito_hoje.count("pijama") == 6 and partida.suspeita == 40 and vila.perigo.do_papel("soldado").size() == 1)
	var soldado: Node = vila.perigo.do_papel("soldado")[0]
	if vila.conversando:
		await esperar(func() -> bool: return vila.painel.visible)
	else:
		vila.perigo.abordar(soldado)
		await esperar(func() -> bool: return vila.painel.visible)
	conferir("ele fala do pijama", "trajes" in vila.painel.get_node("%Fala").text if vila.painel.has_node("%Fala") else true)
	await foto("soldado")
	var antiga := vila.get_instance_id()
	apertar("Entregar-se")
	apertar("Seguir")
	conferir("e pode prender", await esperar(func() -> bool: return vila.perigo.encerrado))
	await esperar(func() -> bool: return current_scene != null and current_scene.get_instance_id() != antiga and current_scene.is_node_ready())
	chegar()
	await quadros(5)
	conferir("quem dorme na cadeia acorda na rua, vestido e mais sujo", not em_casa() and not partida.de_pijama and partida.asseio.banho >= 4)


func testar_tina() -> void:
	partida.asseio = {"banho": 5, "barba": 6, "cabelo": 25}
	partida.fome = 0
	partida.sede = 0
	partida.de_pijama = false
	vila.bau.arrumar()
	conferir("sujo e desgrenhado", partida.estados() == (["sujo", "desgrenhado"] as Array[String]))
	await ir(vila.asseio.tina.global_position)
	conferir("perto da tina, a dica é dela", vila.alvo_perto().get("dica", "") == vila.asseio.textos.tina)
	await foto("tina")
	for cuidado: String in ["Tomar banho", "Fazer ou aparar", "Cortar o cabelo"]:
		vila.asseio.abrir()
		if cuidado == "Tomar banho":
			await foto("espelho")
		apertar(cuidado)
		conferir("volta o controle depois de: " + cuidado, await esperar(livre))
	conferir("limpo e alimentado, ele fica bem", partida.estados() == (["bem"] as Array[String]))
	partida.asseio.banho = 5
	var agua: Vector3 = vila.get_node("Mapa").arredores.agua.global_position
	jogador.global_position = Vector3(agua.x, 0.1, agua.z)
	conferir("nadar no açude também lava", await esperar(func() -> bool: return partida.asseio.banho == 0))


func testar_bebida() -> void:
	await ir(Vector3(0, 0.1, 10))
	partida.embriaguez = 0.9
	await quadros(60)
	conferir("bêbado, as bordas da tela escurecem", vila.asseio.vista.modulate.a > 0.3)
	await foto("bebado")
	partida.fila.push_front(0)
	partida.atendidos_hoje = 0
	var tela: Control = load("res://telas/consulta.tscn").instantiate()
	tela.caminho_do_diario = ""
	root.add_child(tela)
	conferir("bêbado, os números do caderno somem", "??%" in tela.caderno.text and "bêbado" in tela.caderno.text)
	partida.embriaguez = 0.0
	tela.mostrar_opcoes()
	conferir("sóbrio, eles voltam", not "??%" in tela.caderno.text)
	tela.queue_free()
	partida.embriaguez = 0.6
	await dormir()
	conferir("quem dorme bêbado acorda de ressaca", partida.ressaca and "ressaca" in vila.noticias.text)
	await ir(vila.sustento.pote.global_position)
	await vila.sustento.beber()
	conferir("água cura a ressaca", not partida.ressaca)


func testar_pouso() -> void:
	partida.cidades_abertas = 2
	partida.de_pijama = false
	vila.mudar_de_cidade(1, false)
	partida.cidade = 1
	await dormir()
	conferir("noutra cidade, acorda num pouso", em_casa() and "pouso" in vila.noticias.text)
	await ir(vila.casa.get_node("Bau").global_position + Vector3(1.2, 0, 0))
	conferir("o baú oferece a roupa", vila.alvo_perto().get("dica", "") == vila.asseio.textos.vestir)
	await vila.alvo_perto().acao.call()
	await vila.sair()
	conferir("a porta dá na cidade onde ele dormiu", partida.cidade == 1 and jogador.global_position.distance_to(vila.na_rua) < 3.0)
