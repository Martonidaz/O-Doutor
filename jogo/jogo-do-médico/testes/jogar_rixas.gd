extends SceneTree
# Brigar com quem mora na vila, com os valentes, com os bichos do mato e com a mobília.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar_rixas.gd
# Com "-- pasta" no fim, e sem --headless, guarda imagens nessa pasta.

const LIMITE := 1800
const Feras = preload("res://regras/feras.gd")
const Bichos = preload("res://regras/bichos.gd")
const Quebraveis = preload("res://regras/quebraveis.gd")
const Cidades = preload("res://regras/cidades.gd")
const Gado = preload("res://regras/gado.gd")


# Conta os erros de script, que o Godot só escreve na tela.
class Ouvinte extends Logger:
	var erros := 0

	func _log_error(_funcao: String, _arquivo: String, _linha: int, _codigo: String, _motivo: String, _editor: bool, tipo: int, _pilhas: Array[ScriptBacktrace]) -> void:
		if tipo == ERROR_TYPE_SCRIPT:
			erros += 1


var ouvinte := Ouvinte.new()
var falhas := 0
var vila: Node3D
var briga: Node3D
var jogador: CharacterBody3D
var partida: Node
var pasta := ""


func _init() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		pasta = OS.get_cmdline_user_args()[0]
		RenderingServer.render_loop_enabled = false
	OS.add_logger(ouvinte)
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


func quadros(n: int) -> void:
	for i in n:
		await physics_frame


func foto(nome: String) -> void:
	if pasta == "":
		return
	# Desenhar é o que demora: só se desenha o que vai virar imagem.
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
	RenderingServer.render_loop_enabled = false


func tocar(acao: String) -> void:
	for apertada: bool in [true, false]:
		var evento := InputEventAction.new()
		evento.action = acao
		evento.pressed = apertada
		Input.parse_input_event(evento)
		await process_frame
		await process_frame


func livre() -> bool:
	return jogador.ativo and not vila.conversando and not vila.ocupado


func botao(pedaco: String) -> Button:
	var onde: Node = vila.painel.get_node("%Opcoes") if vila.painel.visible else vila.perigo.escolha.botoes
	for achado: Button in onde.get_children():
		if pedaco in achado.text:
			return achado
	return null


# A escolha embaixo da tela, que não para o jogo.
func escolha() -> bool:
	return await esperar(func() -> bool: return vila.perigo.escolha.visible)


func abrir_vila() -> void:
	change_scene_to_file("res://vila/vila.tscn")
	await scene_changed
	vila = current_scene
	jogador = vila.jogador
	briga = vila.perigo.briga
	for alguem in vila.get_node("Gente").get_children():
		alguem.queue_free()
	await quadros(20)


func jogar() -> void:
	await process_frame
	partida = root.get_node("Partida")
	partida.vida_ligada = false
	partida.valentoes_ligados = false
	partida.casos_ligados = false
	partida.acasos_ligados = false
	partida.visitas_ligadas = false
	partida.historia_ligada = false
	partida.arquivo = "user://teste_rixas/partida.save"
	partida.dinheiro = 200
	await abrir_vila()
	await testar_lugares()
	if pasta == "":  # não tem imagem
		await testar_todos()
	await testar_freira()
	await testar_conversa()
	await testar_recusas()
	await testar_raiva()
	await testar_encontrao()
	await testar_feras()
	await testar_manso()
	await testar_mobilia()
	partida.valentoes_ligados = true
	partida.dia = 5
	await abrir_vila()
	partida.valentoes_ligados = false
	await testar_valente()
	conferir("nenhum erro de script (%d)" % ouvinte.erros, ouvinte.erros == 0)
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func ir_para(ponto: Vector3, olhar: Vector3) -> void:
	jogador.global_position = ponto * Vector3(1, 0, 1) + Vector3(0, 0.1, 0)
	jogador.velocity = Vector3.ZERO
	var rumo := olhar - ponto
	jogador.boneco.rotation.y = atan2(rumo.x, rumo.z)
	jogador.braco.rotation.y = atan2(-rumo.x, -rumo.z)
	partida.vida = 100
	partida.folego = 1.0
	await quadros(3)


func morador(nome: String) -> Node3D:
	return vila.get_node("Moradores/" + nome)


# Um lugar livre ao lado de alguém, a um braço de distância.
func ao_lado(quem: Node3D, longe := 1.0) -> Vector3:
	var espaco := vila.get_world_3d().direct_space_state
	var consulta := PhysicsShapeQueryParameters3D.new()
	consulta.shape = CapsuleShape3D.new()
	consulta.shape.radius = 0.35
	consulta.shape.height = 1.4
	consulta.collision_mask = 5
	for i in 16:
		var ponto := quem.global_position + Vector3(longe, 0, 0).rotated(Vector3.UP, TAU * i / 16.0)
		consulta.transform = Transform3D(Basis(), ponto * Vector3(1, 0, 1) + Vector3(0, 1.0, 0))
		if espaco.intersect_shape(consulta, 1).is_empty():
			return ponto
	return quem.global_position + Vector3(longe, 0, 0)


func bater_em(quem: Node3D, longe := 1.0) -> void:
	await esperar(livre)
	await ir_para(ao_lado(quem, longe), quem.global_position)
	await tocar("atacar")
	await esperar(func() -> bool: return not vila.ocupado)


# Encerra a briga e devolve todo mundo ao seu canto.
func limpar() -> void:
	partida.suspeita = 0  # senão os soldados chegam no meio da próxima briga
	vila.perigo.escolha.fechar()
	briga.resolvendo = false
	for alguem in vila.get_node("Gente").get_children():
		alguem.brigando = false
		alguem.cobrando = false
		if vila.perigo.rixa.de_pe.has(alguem):
			vila.perigo.rixa.desfazer(alguem)
		else:
			alguem.queue_free()
	await quadros(3)


func em_pe(boneco: Node3D) -> CharacterBody3D:
	var rixa: Node3D = vila.perigo.rixa
	for alguem: Variant in rixa.de_pe:
		if rixa.de_pe[alguem] == boneco:
			return alguem
	return null


func testar_lugares() -> void:
	var espaco := vila.get_world_3d().direct_space_state
	var ruins: Array[String] = []
	for coisa: Node3D in get_nodes_in_group("quebravel"):
		if not coisa is StaticBody3D:
			continue
		var consulta := PhysicsShapeQueryParameters3D.new()
		consulta.shape = CylinderShape3D.new()
		consulta.shape.radius = coisa.raio
		consulta.shape.height = 1.0
		consulta.collision_mask = 5
		consulta.exclude = [coisa.get_rid()]
		consulta.transform = Transform3D(Basis(), coisa.global_position + Vector3(0, 0.8, 0))
		var bateu := espaco.intersect_shape(consulta, 1)
		if not bateu.is_empty() and coisa.dono != "Ze":
			ruins.append("%s em %s bate em %s" % [coisa.tipo, coisa.global_position, bateu[0].collider.get_path()])
		for i in Cidades.LISTA.size():
			for ponto: Vector3 in vila.perigo.caminhos(i):
				if ponto.distance_to(coisa.global_position) < 1.2:
					ruins.append("%s no caminho %s" % [coisa.tipo, ponto])
		for ponto: Vector3 in Gado.CAMINHO:
			if ponto.distance_to(coisa.global_position) < 2.0:
				ruins.append("%s no caminho do gado" % coisa.tipo)
		for bicho in get_nodes_in_group("de_pe"):
			if bicho.is_visible_in_tree() and bicho.global_position.distance_to(coisa.global_position) < coisa.raio + 0.5 and coisa.dono != "Ze":
				ruins.append("%s em cima de %s" % [coisa.tipo, bicho.name])
	conferir("cada coisa tem o seu lugar livre %s" % [ruins], ruins.is_empty())
	conferir("há mobília nas cinco cidades", get_nodes_in_group("quebravel").size() > 50)


# Todo morador da rua leva um golpe e se levanta.
func testar_todos() -> void:
	var falta: Array[String] = []
	var ids: Array = vila.get_node("Moradores").get_children().map(func(no: Node) -> String: return String(no.name))
	for id: String in ids:
		var pessoa := morador(id)
		if vila.perigo.rixa.recusa(pessoa) != "" or not pessoa.is_visible_in_tree():
			continue
		await bater_em(pessoa)
		await quadros(5)
		var ele := em_pe(pessoa)
		if ele == null or not ele.brigando or pessoa.visible or ele.quem != id:
			falta.append(id)
		await limpar()
		if not pessoa.visible:
			falta.append(id + " não voltou")
	conferir("dá para bater em qualquer morador, e ele responde %s" % [falta], falta.is_empty())
	var outros: Array[String] = []
	var bateu := 0
	for pessoa: Node3D in get_nodes_in_group("de_pe"):
		if pessoa.global_position.z > 34.0 or pessoa.get_parent().name == "Moradores" or not pessoa.is_visible_in_tree() \
				or vila.perigo.rixa.recusa(pessoa) != "" or pessoa == vila.cultura.ze:
			continue
		var ele: CharacterBody3D = vila.perigo.rixa.levantar(pessoa)
		bateu += 1
		if ele == null:
			outros.append(String(pessoa.name))
		else:
			ele.apanhar(Vector3.ZERO, 1)
			if not ele.brigando:
				outros.append(String(pessoa.name) + " não reagiu")
		await limpar()
	conferir("e nos outros que ficam parados na rua (%d) %s" % [bateu, outros], outros.is_empty() and bateu > 0)


func testar_freira() -> void:
	var celeste := morador("Celeste")
	partida.fama = 50
	partida.intimidade.erase("Celeste")
	var fama: int = partida.fama
	var gosta: int = partida.afinidade("Celeste")
	await bater_em(celeste)
	var ele := em_pe(celeste)
	conferir("a freira entra na briga", ele != null and ele.brigando and ele.boneco.usa_veu)
	conferir("e gosta menos do médico", partida.afinidade("Celeste") < gosta)
	conferir("bater em quem estava quieto custa fama", partida.fama < fama)
	partida.suspeita = 0  # o soldado viria perguntar o que houve, e esta parte é só com ela
	vila.perigo.policiar()
	await quadros(25)
	await foto("1-freira")
	var bateu := await esperar(func() -> bool: return partida.vida < 100)
	conferir("ela bate de volta", bateu)
	partida.vida = 100
	ele.vida = 1
	ele.apanhar(Vector3.ZERO, 5, true)
	conferir("quando ela cai, dá para escolher o que fazer", await escolha() and "outra face" in vila.perigo.escolha.fala.text)
	await foto("2-freira-no-chao")
	vila.perigo.escolha.opcoes[0].acao.call()
	conferir("e depois ela volta para o lugar", await esperar(func() -> bool: return celeste.visible))
	await limpar()


func testar_conversa() -> void:
	await esperar(livre)
	for id: String in ["Joao", "Honorio"]:
		var pessoa := morador(id)
		await ir_para(ao_lado(pessoa, 1.3), pessoa.global_position)
		vila.alvo_perto().acao.call()
		var achou := await esperar(func() -> bool: return botao("Partir para a briga") != null)
		conferir("na conversa com %s dá para partir para a briga" % id, achou)
		await foto("3-conversa-" + id)
		if achou:
			botao("Partir para a briga").pressed.emit()
			await quadros(5)
			var ele := em_pe(pessoa)
			conferir("e %s aceita" % id, ele != null and ele.brigando and not vila.conversando)
			await quadros(40)
			await foto("4-briga-" + id)
		vila.fechar_painel()
		await limpar()


func testar_recusas() -> void:
	partida.ano = 1877
	conferir("em criança ninguém bate", vila.perigo.rixa.recusa(morador("Inacia")) != "" and vila.perigo.rixa.levantar(morador("Inacia")) == null)
	conferir("a conversa com criança não oferece briga", vila.perigo.rixa.opcao(morador("Inacia")).is_empty())
	conferir("nem com o paciente que espera", vila.perigo.rixa.recusa(vila.tonho) != "")


func testar_raiva() -> void:
	partida.valentoes_ligados = true
	partida.intimidade["Honorio"] = -100
	partida.feito_hoje.erase("cobrou:Honorio")
	var honorio := morador("Honorio")
	await ir_para(ao_lado(honorio, 3.5), honorio.global_position)
	var veio := false
	for i in 40:  # a chance é de 85 em cem: em quarenta tentativas, vem
		partida.feito_hoje.erase("cobrou:Honorio")
		vila.perigo.rixa.reparar()
		if em_pe(honorio):
			veio = true
			break
	conferir("quem tem raiva do médico vem tirar satisfação", veio and em_pe(honorio).cobrando)
	conferir("e dá para conversar com ele", await escolha())
	await foto("5-cobranca")
	partida.valentoes_ligados = false
	partida.intimidade.erase("Honorio")
	await limpar()


func testar_encontrao() -> void:
	await ir_para(Vector3(0, 0, 4), Vector3.ZERO)
	var ele: CharacterBody3D = vila.perigo.chamar("passante", Vector3(2, 0.1, -4), 0)
	await quadros(3)
	var quem: CharacterBody3D = vila.perigo.rixa.esbarrar()
	conferir("um passante puxa briga por um encontrão", quem == ele and ele.papel == "valentao")
	conferir("e chega falando", await escolha())
	await limpar()


func testar_feras() -> void:
	partida.valentoes_ligados = false
	await ir_para(Vector3(0, 0, 60), Vector3(0, 0, 70))
	conferir("a estrada é mato", vila.perigo.feras.no_mato())
	for tipo: String in Feras.LISTA:
		await ir_para(Vector3(0, 0, 60), Vector3(0, 0, 70))
		var bicho: Node3D = vila.perigo.feras.aparecer(tipo)
		var atacou := await esperar(func() -> bool:
			return bicho.passo == "arma")
		await foto("6-" + tipo)
		var mordeu := await esperar(func() -> bool: return partida.vida < 100)
		conferir("%s se abaixa, pula e morde" % tipo, atacou and mordeu and briga.adversario() == bicho)
		partida.vida = 100
		bicho.global_position = jogador.global_position + Vector3(0, 0, 1.0)
		bicho.recuar(3.0)
		jogador.boneco.rotation.y = 0.0
		var antes: int = bicho.vida
		await tocar("atacar")
		await esperar(func() -> bool: return not vila.ocupado)
		conferir("  e apanha", bicho.vida < antes)
		if bicho.brigando or bicho.estado == "fugindo":
			bicho.estado = "atacando"
			bicho.apanhar(Vector3.ZERO, 20)
		conferir("  e cai", bicho.estado == "caido" and await escolha())
		if tipo == "onca":
			await foto("7-onca-no-chao")
		vila.perigo.escolha.opcoes[1 if tipo == "pintada" else 0].acao.call()
		vila.perigo.escolha.fechar()
		await quadros(3)
		if tipo == "pintada":
			conferir("  a pele e o dente vão para a despensa", [partida.despensa.get("pele_de_pintada"), partida.despensa.get("dente")] == [1, 1])
		else:
			conferir("  quem é tratado vai embora", is_instance_valid(bicho) and bicho.estado == "fugindo")
			bicho.queue_free()
		await quadros(3)
	# A guarda em cima da hora deixa a fera zonza.
	var onca: Node3D = vila.perigo.feras.aparecer("onca")
	jogador.guarda_ha = 0.05
	partida.vida = 100
	vila.montarias.morder(onca)
	conferir("a guarda na hora certa apara a onça", partida.vida == 100 and onca.passo == "recua")
	jogador.guarda_ha = -1.0
	onca.queue_free()
	await quadros(3)


func testar_manso() -> void:
	var cachorro: Node3D
	for bicho in vila.get_node("Bichos").get_children():
		if bicho.tipo == "cachorro" and not bicho.amigo():
			cachorro = bicho
			break
	var honra: int = partida.honra
	cachorro.apanhar(Vector3.ZERO, 1)
	conferir("bater em bicho manso pesa na honra", partida.honra < honra )


func testar_mobilia() -> void:
	partida.valentoes_ligados = false
	await limpar()
	var coisas: Array = get_nodes_in_group("quebravel").filter(func(no: Node3D) -> bool: return no is StaticBody3D and no.global_position.z < 40)
	var tipos := {}
	for coisa: Node3D in coisas:
		if tipos.has(coisa.tipo) or coisa.dono == "Ze":  # a do boteco fica para o fim
			continue
		tipos[coisa.tipo] = true
		var nome: String = coisa.tipo
		await ir_para(ao_lado(coisa, coisa.raio + 0.6), coisa.global_position)
		await foto("8-" + nome)
		var golpes := 0
		while is_instance_valid(coisa) and golpes < 14:
			partida.folego = 1.0
			await tocar("atacar")
			await esperar(func() -> bool: return not vila.ocupado)
			await quadros(2)
			golpes += 1
		conferir("%s quebra (%d golpes)" % [nome, golpes], not is_instance_valid(coisa))
		await foto("9-" + nome)
		await limpar()
	conferir("o dono fica sabendo", partida.aconteceu("destruiu", "Zefa") > 0)
	# Quem é jogado contra a mobília a quebra, e a conta não é do médico.
	var banco: Node3D
	for coisa: Node3D in get_nodes_in_group("quebravel"):
		if coisa is StaticBody3D and coisa.tipo == "mesa" and coisa.global_position.z > 100:
			banco = coisa
			break
	await ir_para(banco.global_position + Vector3(3, 0, 0), banco.global_position)
	var ele: CharacterBody3D = vila.perigo.chamar("valentao", banco.global_position + Vector3(1.0, 0.1, 0), 1)
	briga.preparar(ele, "bravo")
	await quadros(2)
	var suspeita: int = partida.suspeita
	ele.apanhar(Vector3(-9, 0, 0), 1, true)
	await quadros(30)
	conferir("gente jogada em cima quebra a mesa", not is_instance_valid(banco) and partida.suspeita == suspeita)
	await limpar()
	var do_bar: Node3D = vila.cultura.get_children().filter(func(no: Node) -> bool: return no.is_in_group("quebravel")).front()
	if do_bar:
		ele = vila.perigo.chamar("valentao", do_bar.global_position + Vector3(0.9, 0, 0.4), 0)
		await quadros(2)
		ele.apanhar(Vector3(-9, 0, -3), 1, true)
		await quadros(30)
		conferir("e a mesa do boteco também", not is_instance_valid(do_bar))
		await limpar()
	var barril: RigidBody3D
	for coisa: Node3D in get_nodes_in_group("quebravel"):
		if coisa is RigidBody3D and coisa.tipo == "barril":
			barril = coisa
			break
	barril.apanhar(Vector3.ZERO, 4)
	await quadros(3)
	conferir("barril também se desmancha", not is_instance_valid(barril))


func testar_valente() -> void:
	var rixa: Node3D = vila.perigo.rixa
	conferir("há um valente em cada cidade", rixa.valentes.size() == Cidades.LISTA.size())
	var trovoada: Node3D = rixa.valentes.trovoada
	partida.dinheiro = 50
	await limpar()
	await ir_para(ao_lado(trovoada, 1.4), trovoada.global_position)
	await quadros(5)
	rixa.falar_com_valente("trovoada")
	conferir("ele desafia", await escolha())
	await quadros(20)
	await foto("91-valente")
	vila.perigo.escolha.escolher(0)
	await quadros(5)
	var ele := em_pe(trovoada)
	conferir("aceitar custa a aposta", ele != null and ele.brigando and partida.dinheiro == 40)
	await quadros(40)
	await foto("92-valente-luta")
	partida.vida = 100
	ele.vida = 1
	ele.apanhar(Vector3.ZERO, 5, true)
	await escolha()
	vila.perigo.escolha.escolher(0)
	await esperar(func() -> bool: return "valente:trovoada" in partida.marcas)
	conferir("vencer paga em dobro e a cidade fica sabendo", partida.dinheiro >= 60 and "valente:trovoada" in partida.marcas)
	conferir("e ele volta ao seu canto", await esperar(func() -> bool: return trovoada.visible))
	conferir("quem perdeu não desafia de novo", rixa.venceu("trovoada"))
