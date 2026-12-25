extends SceneTree
# Joga a vida fora da vila: planta, pesca, caça, traz o bezerro e atravessa a rua com a boiada.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar_campo.gd

const Som = preload("res://som/som.gd")
const Roca = preload("res://regras/roca.gd")
const Caca = preload("res://regras/caca.gd")
const Gado = preload("res://regras/gado.gd")
const Lugares = preload("res://regras/lugares.gd")

var falhas := 0
var partida: Node
var vila: Node3D
var campo: Node3D


func _init() -> void:
	jogar()


func conferir(nome: String, passou: bool) -> void:
	print("ok     " if passou else "FALHOU ", nome)
	if not passou:
		falhas += 1


func quadros(n: int) -> void:
	for i in n:
		await process_frame


# Espera até "pronto" ser verdade, sem passar de tantos quadros. Diz se chegou lá.
func ate(pronto: Callable, limite: int) -> bool:
	for i in limite:
		if pronto.call():
			return true
		await process_frame
	return pronto.call()


func abrir(dia: int, ano := 1878, atendidos := 0) -> void:
	partida.comecar()
	partida.historia_ligada = false
	partida.casos_ligados = false
	partida.vida_ligada = false
	partida.acasos_ligados = false
	partida.dia = dia
	partida.ano = ano
	partida.vagas = 2
	partida.atendidos_hoje = atendidos
	await recarregar()


func recarregar() -> void:
	change_scene_to_file("res://vila/vila.tscn")
	await scene_changed
	vila = current_scene
	campo = vila.campo
	await quadros(20)


func por(onde: Vector3, olhar := Vector3.INF) -> void:
	vila.jogador.global_position = onde + Vector3.UP * 0.05
	vila.jogador.velocity = Vector3.ZERO
	if olhar != Vector3.INF:
		var reta := olhar - onde
		vila.jogador.boneco.rotation.y = atan2(reta.x, reta.z)
	await quadros(4)


func usar() -> void:
	var evento := InputEventAction.new()
	evento.action = "falar"
	evento.pressed = true
	Input.parse_input_event(evento)
	await quadros(2)


func escolher(numero: int) -> void:
	vila.painel.get_node("%Opcoes").get_child(numero).pressed.emit()
	await quadros(2)


func livre() -> bool:
	return not vila.conversando


func gravada(quem: String, texto: String) -> bool:
	return ResourceLoader.exists(Som.arquivo_da_fala(quem, texto))


func jogar() -> void:
	await process_frame
	partida = root.get_node("Partida")
	partida.valentoes_ligados = false
	partida.visitas_ligadas = false
	partida.acorda_em_casa = false
	partida.arquivo = "user://teste_campo_jogado/partida.save"
	await testar_roca()
	await testar_noites()
	await testar_cerca()
	await testar_pesca()
	await testar_caca()
	await testar_arapuca()
	await testar_caminho()
	await testar_boiada()
	await testar_bezerro()
	await testar_vaca_e_leite()
	testar_vozes()
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


# --- Roça --------------------------------------------------------------------

func testar_roca() -> void:
	await abrir(8)
	var roca: Node3D = campo.roca
	var canteiro: Vector3 = roca.canteiros[0].global_position
	await por(canteiro + Vector3(0, 0, -1.2), canteiro)
	conferir("no canteiro vazio a tecla planta", vila.alvo_perto().get("dica", "") == campo.textos.roca.cavar)
	await usar()
	conferir("e pergunta qual semente", vila.painel.visible and vila.painel.get_node("%Opcoes").get_child_count() == 4)
	await escolher(1)
	await ate(livre, 200)
	conferir("o milho está na terra", partida.campo.roca.canteiros[0].planta == "milho" and roca.plantas[0].visible)
	conferir("a vila diz o que falta", campo.textos.roca.agora_agua in vila.noticias.text)
	var outro: Vector3 = roca.canteiros[1].global_position
	await por(outro + Vector3(0, 0, -1.2), outro)
	conferir("o canteiro seguinte já oferece a mesma semente", "milho" in vila.alvo_perto().get("dica", ""))
	await usar()
	await ate(livre, 200)
	conferir("e planta sem perguntar", partida.campo.roca.canteiros[1].planta == "milho")
	await por(canteiro + Vector3(0, 0, -1.2), canteiro)
	await usar()
	conferir("sem água na cabaça não se rega", not partida.campo.roca.canteiros[0].regado and "cabaça" in vila.noticias.text)
	# Anda para o meio do açude até molhar o pé: na seca a poça é pequena.
	var beira := Vector3.INF
	for i in 120:
		var ponto: Vector3 = Vector3(-46, 0, 6 - i * 0.1)
		if vila.jogador.arredores.fundura(ponto) > 0.05:
			beira = ponto
			break
	await por(beira)
	conferir("na água, a tecla enche a cabaça", vila.alvo_perto().get("dica", "") == campo.textos.roca.encher)
	await usar()
	conferir("a cabaça leva quatro regas", roca.agua == 4)
	for i in 2:
		var lugar: Vector3 = roca.canteiros[i].global_position
		await por(lugar + Vector3(0, 0, -1.2), lugar)
		await usar()
		await ate(livre, 200)
	conferir("os dois canteiros beberam", partida.campo.roca.canteiros[0].regado and partida.campo.roca.canteiros[1].regado and roca.agua == 2)
	await por(campo.roca.cesto.global_position + Vector3(0.9, 0, 0), campo.roca.cesto.global_position)
	conferir("o cesto abre", vila.alvo_perto().get("dica", "") == campo.textos.roca.cesto)
	await usar()
	conferir("e conta as sementes", "milho 2" in vila.painel.get_node("%Texto").text)
	vila.fechar_painel()


func testar_noites() -> void:
	partida.atendidos_hoje = 2
	partida.campo.roca.canteiros[0].cresceu = 3.0
	partida.dia = 8
	vila.dormir()
	await scene_changed
	vila = current_scene
	campo = vila.campo
	await quadros(20)
	conferir("de manhã o milho está maduro e a vila avisa", Roca.madura(partida.campo.roca.canteiros[0]) and campo.textos.avisos.roca_madura in vila.noticias.text)
	var canteiro: Vector3 = campo.roca.canteiros[0].global_position
	await por(canteiro + Vector3(0, 0, -1.2), canteiro)
	conferir("a tecla colhe", "Colher" in vila.alvo_perto().get("dica", ""))
	await usar()
	await ate(livre, 200)
	conferir("o milho foi para a despensa", partida.Oficio.quanto_tem("milho", partida) == 4 and not campo.roca.plantas[0].visible)
	vila.abrir_painel()
	vila.propriedade.vender_produtos("feira")
	await quadros(2)
	conferir("e a feira compra", "Milho" in vila.painel.get_node("%Opcoes").get_child(0).text)
	vila.fechar_painel()


func testar_cerca() -> void:
	partida.dinheiro = 40
	await por(campo.roca.cesto.global_position + Vector3(0.9, 0, 0), campo.roca.cesto.global_position)
	campo.roca.abrir()
	campo.roca.cercar()
	vila.fechar_painel()
	await quadros(4)
	conferir("a cerca fica de pé", campo.roca.cerca.get_child_count() > 5 and partida.dinheiro == 15)
	# A passagem do lado do açude continua aberta.
	await por(Vector3(-47.3, 0, 6.6))
	vila.jogador.destino = Vector3(-47.3, 0, 10.9)
	await ate(func() -> bool: return vila.jogador.global_position.z > 10.0, 300)
	conferir("dá para entrar pelo lado do açude", vila.jogador.global_position.z > 10.0)
	vila.jogador.destino = Vector3(-52, 0, 4.0)
	await quadros(240)
	conferir("e a cerca segura quem tenta atravessar", vila.jogador.global_position.z > 7.6)
	vila.jogador.destino = Vector3.INF


# --- Pesca -------------------------------------------------------------------

# Puxa como quem presta atenção: nunca na corrida, nunca com a linha no vermelho.
func pescar() -> bool:
	var pesca: Node3D = campo.pesca
	if not await ate(func() -> bool: return pesca.estado == "mordeu", 900):
		return false
	await usar()
	for i in 4000:
		if pesca.estado != "brigando":
			break
		if not pesca.corre and pesca.linha.tensao + pesca.Pesca.PUXADA * pesca.pego.forca < 0.85:
			await usar()
		await quadros(6)
	return "pegou" in vila.noticias.text or vila.noticias.text == campo.textos.pesca.bota


func testar_pesca() -> void:
	await abrir(8, 1880)
	var pesca: Node3D = campo.pesca
	conferir("Seu Libório está na beira, com os pés no seco", pesca.pescador.visible and vila.jogador.arredores.fundura(pesca.pescador.global_position) <= 0.0)
	await por(pesca.pescador.global_position + Vector3(1.2, 0, 0.4))
	conferir("ele oferece a vara", vila.alvo_perto().get("dica", "") == campo.textos.pesca.vara)
	await usar()
	await escolher(0)
	await escolher(0)
	conferir("quatro moedas, vara e três minhocas", partida.dinheiro == 6 and partida.campo.pesca.vara and partida.campo.pesca.iscas == 3)
	conferir("depois ele conversa como os outros", vila.alvo_perto().get("no") == pesca.pescador and vila.alvo_perto().acao != pesca.oferecer)
	await quadros(60)  # o médico acaba de se virar para ele
	for item: Array in [["acude", Vector3(-46, 0, 4.4), Vector3(-46, 0, -5)], ["rio", Vector3(12, 0, 357 - 5.0), Vector3(12, 0, 357)], ["mar", Vector3(-14, 0, 632), Vector3(-14, 0, 650)]]:
		partida.cidades_abertas = 5
		await por(item[1], item[2])
		conferir("%s: dá para lançar da beira" % item[0], "Lançar" in vila.alvo_perto().get("dica", ""))
		var pegou := false
		var antes: int = partida.feito_hoje.count("pescou_" + item[0])
		for tentativa in 3:
			if not pegou:
				vila.jogador.boneco.rotation.y = atan2(item[2].x - item[1].x, item[2].z - item[1].z)
				await quadros(2)
				await usar()
				conferir("%s: a linha está na água" % item[0], pesca.estado == "esperando" and pesca.lugar == item[0])
				pegou = await pescar()
		conferir("%s: com calma o peixe vem (%s)" % [item[0], vila.noticias.text], pegou and partida.feito_hoje.count("pescou_" + item[0]) == antes + 1)
		conferir("%s: e a vara volta para o ombro" % item[0], pesca.estado == "" and not pesca.boia.visible and not vila.jogador.boneco.posando)
	await por(Vector3(-46, 0, 4.4), Vector3(-46, 0, -5))
	await usar()
	await usar()
	conferir("puxar antes da hora recolhe", pesca.estado == "" and vila.noticias.text == campo.textos.pesca.cedo)
	await usar()
	vila.jogador.destino = Vector3(-46, 0, 8)
	await quadros(30)
	conferir("andar também", pesca.estado == "" and not vila.jogador.boneco.posando)
	vila.jogador.destino = Vector3.INF
	for i in 9:
		partida.feito_hoje.append("pescou_acude")
	await por(Vector3(-46, 0, 4.4), Vector3(-46, 0, -5))
	await usar()
	conferir("o açude tem fim", pesca.estado == "" and vila.noticias.text == campo.textos.pesca.acabou.acude)


# --- Caça --------------------------------------------------------------------

func testar_caca() -> void:
	await abrir(9)
	conferir("há dois rastros hoje", campo.caca.rastros.size() == 2)
	var rastro: Dictionary = campo.caca.rastros[0]
	await por(rastro.marca.global_position + Vector3(0.5, 0, 0.5))
	conferir("a tecla examina o rastro", vila.alvo_perto().get("dica", "") == campo.textos.caca.rastro)
	await usar()
	await escolher(0)
	# Vai de encontro ao bicho: anda quando ele come e para quando ele olha.
	var jogador: CharacterBody3D = vila.jogador
	var corpo: Node3D = rastro.corpo
	var reta: Vector3 = (rastro.marca.global_position - corpo.global_position).normalized()
	await por(corpo.global_position + reta * 11.0)
	for i in 4000:
		if rastro.estado in ["fugindo", "ido"] or vila.distancia(corpo) < Caca.MAO - 0.1:
			break
		var pode: bool = rastro.estado == "comendo" and rastro.falta > 0.45
		jogador.destino = corpo.global_position if pode else Vector3.INF
		await process_frame
	jogador.destino = Vector3.INF
	await quadros(2)
	conferir("quem para na hora certa chega na mão", rastro.estado in ["comendo", "atento"] and vila.distancia(corpo) < Caca.MAO)
	vila.alvo_perto().acao.call()
	await ate(func() -> bool: return vila.painel.visible, 200)
	var antes: int = partida.honra
	await escolher(1)
	conferir("soltar vale honra e deixa a despensa como estava", partida.honra > antes and partida.Oficio.quanto_tem("caca", partida) == 0)
	var segundo: Dictionary = campo.caca.rastros[1]
	await por(segundo.corpo.global_position + Vector3(4, 0, 0))
	Input.action_press("correr")
	jogador.destino = segundo.corpo.global_position
	await ate(func() -> bool: return segundo.estado == "ido", 600)
	Input.action_release("correr")
	jogador.destino = Vector3.INF
	conferir("quem anda enquanto ele olha fica sem nada", segundo.estado == "ido" and not segundo.corpo.visible)
	partida.itens.append("garrucha")
	partida.arma = "garrucha"
	partida.chumbo = 1
	partida.dia = 10
	await recarregar()
	rastro = campo.caca.rastros[0]
	await por(rastro.corpo.global_position + Vector3(3.5, 0, 0))
	conferir("com a garrucha na mão dá para atirar", "Atirar" in vila.alvo_perto().get("dica", ""))
	partida.corpo.seed = 1
	await usar()
	conferir("e o tiro gasta chumbo", partida.chumbo == 0)


func testar_arapuca() -> void:
	await abrir(9)
	campo.caca.armar(campo.caca.rastros[0])
	conferir("a arapuca fica no lugar do rastro", campo.caca.arapuca != null and partida.campo.caca.arapuca.dia == 9)
	await por(campo.caca.arapuca.global_position + Vector3(1, 0, 0))
	await usar()
	conferir("hoje ela só espera", vila.noticias.text == campo.textos.caca.espera or vila.painel.visible)
	partida.dia = 10
	partida.campo.caca.arapuca.pegou = true
	await recarregar()
	await por(campo.caca.arapuca.global_position + Vector3(1, 0, 0))
	campo.caca.olhar_arapuca()
	await quadros(2)
	await escolher(0)
	conferir("no outro dia há carne, e a arapuca se desmonta", partida.Oficio.quanto_tem("caca", partida) >= 1 and partida.campo.caca.arapuca.is_empty())


# --- Gado --------------------------------------------------------------------

# Passa um cilindro da largura de um boi por todo o caminho, e confere que ninguém ficou entalado.
func testar_caminho() -> void:
	await abrir(9)
	var espaco: PhysicsDirectSpaceState3D = vila.get_world_3d().direct_space_state
	var forma := CylinderShape3D.new()
	forma.radius = 0.6
	forma.height = 1.0
	var pergunta := PhysicsShapeQueryParameters3D.new()
	pergunta.shape = forma
	var meus: Array = campo.gado.find_children("*", "StaticBody3D", true, false) + campo.pesca.find_children("*", "StaticBody3D", true, false)
	pergunta.exclude = meus.map(func(corpo: StaticBody3D) -> RID: return corpo.get_rid())
	var pontos: Array[Vector3] = []
	var metros := -Gado.FILA * 6
	while metros < Gado.comprimento() + Gado.FILA * 6:
		pontos.append(Gado.ponto(metros))
		metros += 0.4
	pontos.append_array(campo.gado.NO_ACUDE + campo.gado.NO_CURRAL + campo.gado.GENTE_NO_ACUDE + campo.gado.GENTE_NO_CURRAL + Gado.SUMIDOUROS + Caca.RASTROS)
	for canteiro: Node3D in campo.roca.canteiros:
		pontos.append(canteiro.global_position)
	var batidas := {}
	for ponto in pontos:
		pergunta.transform.origin = ponto + Vector3.UP * 0.9
		for batida in espaco.intersect_shape(pergunta):
			if not batida.collider is CharacterBody3D:  # quem anda sai do caminho
				batidas[ponto.snapped(Vector3.ONE * 0.1)] = batida.collider.get_path()
	# Do último da fila até a trilha: é onde a boiada começa o dia.
	var folga := INF
	for onde: Vector3 in Gado.SUMIDOUROS:
		for ponto: Vector3 in pontos.slice(14, 50) + campo.gado.NO_CURRAL:
			folga = minf(folga, ponto.distance_to(onde))
	conferir("nenhum bezerro se perde ao lado da boiada (%.1f m)" % folga, folga > campo.gado.ENTREGA + 1.0)
	conferir("nada no caminho dos bois, nos canteiros nem nos rastros %s" % [batidas], batidas.is_empty())


func testar_boiada() -> void:
	await abrir(9)
	var gado: Node3D = campo.gado
	conferir("de manhã a boiada sai do curral", gado.fase == "indo" and gado.bois.all(func(boi: Node3D) -> bool: return boi.position.x > 30))
	await por(Vector3(8, 0, 11.0))
	var ouviu := {}
	var perto := INF
	for i in 60 * 110:
		await process_frame
		if vila.legenda.text != "":
			ouviu[vila.legenda.text] = true
		if i % 30 == 0:
			for a in gado.bois.size():
				for b in a:
					perto = minf(perto, gado.bois[a].position.distance_to(gado.bois[b].position))
	conferir("atravessou a rua do meio", gado.bois.all(func(boi: Node3D) -> bool: return boi.position.x < 0))
	conferir("nenhum boi entrou no outro (%.1f m)" % perto, perto > 1.2)
	conferir("e os vaqueiros falaram com quem estava na porta (%d frases)" % ouviu.size(), ouviu.size() >= 2)
	conferir("chegaram ao açude", await ate(func() -> bool: return gado.chegou, 60 * 60))
	# O médico na frente segura a fila.
	await abrir(9)
	gado = campo.gado
	await quadros(60)
	var primeiro: Node3D = gado.fila[0]
	await por(primeiro.position + primeiro.basis.z.normalized() * 1.3)
	var antes: Vector3 = gado.bois[2].position
	await quadros(120)
	conferir("com o médico na frente, a boiada espera", gado.parada and gado.bois[2].position.distance_to(antes) < 0.2)
	await por(Vector3(20, 0, 0))
	await quadros(120)
	conferir("e segue quando ele sai", gado.bois[2].position.distance_to(antes) > 0.8)
	await abrir(9, 1878, 1)
	conferir("ao meio-dia estão no açude", campo.gado.fase == "bebendo" and campo.gado.bois.all(func(boi: Node3D) -> bool: return boi.position.x < -30))
	partida.atendidos_hoje = 2
	gado = campo.gado
	await quadros(60 * 30)
	conferir("depois do último paciente tomam o rumo do curral, e pela rua", gado.destino == 0.0 and not gado.chegou
		and gado.bois.all(func(boi: Node3D) -> bool: return boi.position.x < -34 or absf(boi.position.z - 14.5) < 3.0))
	partida.atendidos_hoje = 0
	await quadros(60)
	conferir("quem está no meio da rua acaba a viagem antes de virar", gado.destino == 0.0)


func testar_bezerro() -> void:
	await abrir(8)
	var gado: Node3D = campo.gado
	conferir("falta um bezerro", gado.bezerro != null and gado.assunto() == "bezerro")
	gado.ouvir_o_vaqueiro()
	await quadros(2)
	await escolher(0)
	await escolher(0)
	conferir("o vaqueiro disse onde procurar", "gado_aceitou" in partida.feito_hoje and livre())
	await por(gado.bezerro.position + Vector3(1.8, 0, 0))
	conferir("a tecla chama o bezerro", vila.alvo_perto().get("dica", "") == campo.textos.gado.chamar)
	await usar()
	var antes: int = partida.dinheiro
	vila.jogador.global_position = gado.bois[2].position + Vector3(3.5, 0.05, 0)
	conferir("ele segue o médico até a mãe", await ate(func() -> bool: return "gado_bezerro" in partida.feito_hoje, 60 * 40))
	conferir("e o vaqueiro paga", partida.dinheiro == antes + 5 and partida.afinidade("Gonçalo") >= 10)


func testar_vaca_e_leite() -> void:
	await abrir(11, 1878, 1)
	partida.mala.ervas = 1
	var gado: Node3D = campo.gado
	await por(gado.goncalo.position + Vector3(1.2, 0, 0))
	conferir("a vaca está doente, e ele chama", "Ouvir" in vila.alvo_perto().get("dica", ""))
	await usar()
	await escolher(0)
	await escolher(0)
	conferir("o chá foi dado", partida.campo.gado.vaca == "erva" and gado.assunto() == "")
	conferir("agora ele conversa como os outros", vila.alvo_perto().get("no") == gado.goncalo)
	gado.pedir_leite()
	conferir("leite, só para conhecido", partida.Oficio.quanto_tem("leite", partida) == 0)
	partida.intimidade["Gonçalo"] = 20
	gado.pedir_leite()
	conferir("e conhecido leva uma caneca", partida.Oficio.quanto_tem("leite", partida) == 1)
	partida.campo.roca.deve = 6
	conferir("se o gado comeu a roça, é disso que ele fala", gado.assunto() == "deve")


func testar_vozes() -> void:
	var faltam: Array[String] = []
	var textos: Dictionary = campo.textos
	for chave: String in ["vara_fala", "vara_paga", "vara_tratou"]:
		if not gravada("Seu Libório", textos.pesca[chave]):
			faltam.append(chave)
	for encontro: Dictionary in textos.gado.encontros:
		for troca: Dictionary in encontro.trocas:
			if not gravada(troca.quem, troca.fala) or not gravada(encontro.com, troca.resposta):
				faltam.append(encontro.com)
	for onde: String in textos.gado.onde:
		if not gravada("Gonçalo", textos.gado.bezerro.sim.format({"onde": onde})):
			faltam.append(onde)
	for grito: String in textos.gado.aboio:
		if not gravada("Dimas", grito) or not gravada("Gonçalo", grito):
			faltam.append(grito)
	conferir("toda fala do campo tem gravação %s" % [faltam], faltam.is_empty())
