extends SceneTree
# Vive outra vida pelos botões: lê a placa, entra no comércio, trabalha, briga com a volante, se candidata,
# diz que quer namorar, noiva e casa na capela.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar_caminhos.gd
# Com janela e "-- pasta", guarda fotos.

const Caminhos = preload("res://regras/caminhos.gd")
const Namoro = preload("res://regras/namoro.gd")
const PAR := "Rita"

var falhas := 0
var partida: Node
var vila: Node3D
var pasta := ""


func _init() -> void:
	jogar()


func conferir(nome: String, passou: bool) -> void:
	print("ok     " if passou else "FALHOU ", nome)
	if not passou:
		falhas += 1


func quadros(n: int) -> void:
	for i in n:
		await process_frame


func esperar(condicao: Callable, ate := 900) -> bool:
	for i in ate:
		if condicao.call():
			return true
		await process_frame
	return false


func foto(nome: String, quantos := 40) -> void:
	if pasta:
		await quadros(quantos)
		RenderingServer.render_loop_enabled = true
		await quadros(3)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(pasta + "/" + nome + ".png")
		RenderingServer.render_loop_enabled = false


# Uma foto da rua, sem os letreiros da tela.
func retrato(nome: String, de: Vector3, para: Vector3) -> void:
	if pasta == "":
		return
	var camera := Camera3D.new()
	vila.add_child(camera)
	camera.look_at_from_position(de, para)
	camera.make_current()
	vila.get_node("Interface").hide()
	await foto(nome, 20)
	vila.get_node("Interface").show()
	camera.queue_free()
	vila.jogador.get_node("BracoDaCamera/Camera").make_current()


func texto() -> String:
	return vila.painel.get_node("%Titulo").text + "\n" + vila.painel.get_node("%Texto").text


func botao(comeco: String) -> Button:
	for no: Button in vila.painel.get_node("%Opcoes").get_children():
		if no.text.begins_with(comeco):
			return no
	return null


func apertar(comeco: String) -> void:
	var qual := botao(comeco)
	conferir("há o botão \"%s\"" % comeco, qual != null and not qual.disabled)
	if qual and not qual.disabled:
		qual.pressed.emit()
		await quadros(2)


func aberto() -> bool:
	return await esperar(func() -> bool: return vila.painel.visible)


func fechado() -> bool:
	return await esperar(func() -> bool: return not vila.conversando)


func recomecar() -> void:
	change_scene_to_file("res://vila/vila.tscn")
	await scene_changed
	vila = current_scene
	await quadros(20)


# Põe o doutor perto e aperta E em quem está ali.
func usar(no: Node3D, nome: String, lado := Vector3(0, 0, 1.4)) -> void:
	vila.jogador.global_position = no.global_position * Vector3(1, 0, 1) + lado + Vector3(0, 0.05, 0)
	await quadros(6)
	var alvo: Dictionary = vila.alvo_perto()
	conferir("E alcança %s (%s)" % [nome, alvo.get("dica", "nada")], alvo.get("no") == no)
	if alvo.get("no") == no:
		alvo.acao.call()
		await aberto()
		await quadros(5)


func jogar() -> void:
	var pedidos := OS.get_cmdline_user_args()
	if pedidos:
		pasta = pedidos[0]
		RenderingServer.render_loop_enabled = false  # só se desenha a hora da foto. Precisa de --fixed-fps
	await process_frame
	partida = root.get_node("Partida")
	partida.arquivo = "user://teste_caminhos/partida.save"
	partida.historia_ligada = false
	partida.valentoes_ligados = false
	partida.visitas_ligadas = false
	partida.casos_ligados = false
	partida.vida_ligada = false
	partida.acasos_ligados = false
	seed(5)
	partida.rumo.seed = 5
	partida.comecar()
	partida.dia = 2
	partida.dinheiro = 100
	await recomecar()
	await lugares()
	await comercio()
	await volante()
	await eleicao()
	await namoro()
	await menu()
	DirAccess.remove_absolute(partida.arquivo)
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


# Ninguém pode nascer dentro de parede, nem de outra pessoa.
func lugares() -> void:
	conferir("a rua avisa da placa", vila.noticias.text.contains("sete tábuas"))
	var forma := CapsuleShape3D.new()
	forma.radius = 0.6
	forma.height = 1.8
	var todos: Dictionary = {"placa": vila.caminhos.PLACA}
	for id: String in vila.caminhos.MESTRES:
		todos[id] = vila.caminhos.MESTRES[id][0]
	for id: String in todos:
		var pergunta := PhysicsShapeQueryParameters3D.new()
		pergunta.shape = forma
		pergunta.transform.origin = todos[id] + Vector3(0, 1.05, 0)
		pergunta.collision_mask = 5
		pergunta.exclude = [vila.jogador.get_rid()]
		var batidas: Array = vila.get_world_3d().direct_space_state.intersect_shape(pergunta).filter(func(b: Dictionary) -> bool:
			return not vila.caminhos.is_ancestor_of(b.collider) and not vila.get_node("Gente").is_ancestor_of(b.collider)).map(func(b: Dictionary) -> String: return str(b.collider.get_path()))
		conferir("o lugar de %s está livre %s" % [id, batidas], batidas.is_empty())
	var placa: Vector3 = vila.caminhos.PLACA
	await retrato("placa", placa + Vector3(3.0, 2.3, 4.2), placa + Vector3(0, 1.9, 0))
	for id: String in vila.caminhos.gente:
		var mestre: Node3D = vila.caminhos.gente[id]
		vila.jogador.global_position = mestre.global_position + Vector3(0, 0, 9)
		await retrato("mestre_" + id, mestre.to_global(Vector3(0.9, 1.6, 2.7)), mestre.to_global(Vector3(0, 1.1, 0)))


func comercio() -> void:
	await usar(vila.caminhos.placa, "a placa", Vector3(1.0, 0, 0.6))
	conferir("a placa tem as sete vidas e o coração", vila.painel.get_node("%Opcoes").get_child_count() == 9 and texto().contains("doutor"))
	await foto("painel_placa")
	await apertar("Comerciante")
	conferir("a tábua diz o que se pede", texto().contains("20 mil-réis"))
	await foto("painel_tabua")
	await apertar("Marcar no mapa")
	conferir("e o mapa guarda", vila.caminhos.no_mapa().any(func(item: Array) -> bool: return item[2]) and not vila.conversando)
	var mestre: Node3D = vila.caminhos.gente.comerciante
	await usar(mestre, "Gaudêncio")
	await foto("painel_convite")
	await apertar("Entrar nesta vida")
	conferir("agora é comerciante", partida.caminho.qual == "comerciante")
	conferir("o botão diz custo, chance e média", botao("Levar sal").text.ends_with("(custa 10 · 75% · em média +3,0)"))
	conferir("o trabalho de cima ainda não abre", botao("Comprar couro").disabled)
	await foto("painel_trabalhos")
	var antes: int = partida.atendidos_hoje
	partida.caminho.feitos.comerciante = 2
	partida.pontos.carisma = 99999  # para o sal dar certo
	partida.caminho.feitos.comerciante = 2
	var tentou := 0
	while Caminhos.degrau(partida) == 0 and tentou < 6:
		tentou += 1
		partida.feito_hoje.erase("caminho:serao")
		await apertar("Levar sal")
		await aberto()
		if Caminhos.degrau(partida) == 0:
			await apertar("Voltar ao assunto")
	conferir("o trabalho gasta a vez do doente", partida.atendidos_hoje > antes)
	conferir("e festeja o degrau novo", texto().contains("Novo degrau: mascate"))
	await foto("painel_degrau")
	await apertar("Voltar ao assunto")
	if partida.tem_paciente():
		await apertar("Fechar o consultório")
	conferir("de porta fechada, já se pode dormir", not partida.tem_paciente() and not vila.pacientes.visible)
	await apertar("Ir embora")
	conferir("e o controle volta", vila.jogador.ativo and not vila.conversando)


func volante() -> void:
	partida.feito_hoje.clear()
	partida.atendidos_hoje = 0
	partida.brigas = {"venceu": 1}
	partida.caminho.feitos.cangaceiro = 7
	partida.itens.append("facao")
	await recomecar()
	await usar(vila.caminhos.gente.cangaceiro, "Zé Mandacaru")
	await apertar("Entrar nesta vida")
	conferir("sair do comércio e virar cangaceiro", partida.caminho.qual == "cangaceiro")
	await foto("painel_cangaceiro")
	await apertar("Enfrentar a volante")
	conferir("vem um homem de farda", vila.caminhos.luta.size() > 0 and is_instance_valid(vila.caminhos.luta.quem) and vila.noticias.text.contains("volante"))
	var quem: Node = vila.caminhos.luta.quem
	vila.perigo.briga.partir(quem, true)
	vila.jogador.global_position = quem.global_position + Vector3(0, 0, 3)
	await foto("volante", 50)
	quem.estado = "caido"
	quem.caiu.emit()
	var venceu := await esperar(func() -> bool: return not vila.perigo.escolha.opcoes.is_empty())
	conferir("caiu, e o jogo pergunta o que fazer", venceu)
	if venceu:
		vila.perigo.escolha.opcoes[-1].acao.call()
	await esperar(func() -> bool: return vila.caminhos.luta.is_empty())
	conferir("a briga vencida conta como feito e sobe de degrau", Caminhos.feitos(partida, "cangaceiro") == 8 and vila.noticias.text.contains("Novo degrau: cangaceiro"))
	await quadros(10)


func eleicao() -> void:
	partida.feito_hoje.clear()
	partida.atendidos_hoje = 0
	partida.suspeita = 0
	partida.dinheiro = 300
	partida.fama = 80
	partida.caminho.feitos.coronel = 8
	Caminhos.comecar_em(partida, "coronel")
	partida.Politica.abrir_campanha(partida)
	partida.politica.proxima = partida.dia + 3
	await recomecar()
	await usar(vila.caminhos.gente.coronel, "Major Cipriano")
	await foto("painel_coronel")
	await apertar("Pôr o seu próprio nome")
	conferir("o doutor entrou na lista", partida.politica.apoio == "Bento" and texto().contains("escrivão"))
	await apertar("Seguir")
	await quadros(5)
	await retrato("cartaz", Vector3(39.5, 1.9, -24.4), Vector3(41.0, 1.4, -28.6))
	partida.dia = partida.politica.proxima
	for bloco: String in partida.politica.pontos:
		partida.politica.pontos[bloco].Bento = 99.0
	vila.abrir_painel()
	vila.politica.apurar("Bento", false)
	await quadros(5)
	vila.politica.quadro.terminar()
	await foto("apuracao", 5)
	vila.politica.quadro.hide()
	vila.politica.quadro.acabou.emit()
	await aberto()
	var disse := ""
	for i in 6:
		disse += texto()
		if vila.painel.visible and vila.painel.get_node("%Opcoes").get_child_count() > 0:
			vila.painel.get_node("%Opcoes").get_child(0).pressed.emit()
			await quadros(3)
		if not vila.painel.visible:
			break
	conferir("o doutor ganhou e discursou", partida.politica.governo == "Bento" and disse.contains("Prometo não vender a cadeira"))
	await fechado()
	var obra: Vector3 = vila.politica.poder.obra.get_child(0).global_position
	await retrato("posto_de_saude", obra + Vector3(-4.0, 2.6, 8.0), obra + Vector3(0, 1.4, 0))


func namoro() -> void:
	partida.feito_hoje.clear()
	partida.atendidos_hoje = 0
	Caminhos.comecar_em(partida, "doutor")
	partida.intimidade.merge({PAR: 80, "Zefa": 40}, true)
	partida.povo.gente[PAR].estado = "solteiro"
	await recomecar()
	conferir("sem dizer nada, só Zefa pergunta", vila.caminhos.opcoes_da_prosa(PAR).is_empty() and vila.caminhos.opcoes_da_prosa("Zefa").size() == 1)
	vila.prosa.solta("Zefa", "...")
	await quadros(5)
	await apertar("Dar conversa sobre casamento")
	await foto("painel_zefa")
	await apertar("Quero namorar")
	conferir("dito a Zefa, está dito", partida.coracao.quer == "sim")
	vila.fechar_painel()
	await quadros(3)
	vila.vida.por_na_rua(PAR, Vector3(1.5, 0, 9.0), 0.0, "ouvir")
	vila.jogador.global_position = Vector3(1.5, 0.05, 10.4)
	await quadros(5)
	vila.prosa.solta(PAR, "...")
	await quadros(5)
	await apertar("Convidar para namorar")
	conferir("namorando", partida.coracao.com == PAR and partida.coracao.fase == "namoro")
	await foto("painel_namoro", 60)
	await apertar("Passear de mãos dadas")
	conferir("o passeio vale mais para quem combina", partida.coracao.amor > Namoro.COMECA)
	partida.coracao.amor = 100
	partida.itens.append("alianca")
	for i in 12:
		if partida.coracao.fase == "noivado":
			break
		partida.feito_hoje.erase("gesto:pedido")
		partida.coracao.amor = 100
		vila.caminhos.a_dois(PAR, "...")
		await quadros(3)
		await apertar("Pedir em casamento")
	conferir("disse sim", partida.coracao.fase == "noivado" and texto().contains("na capela"))
	vila.fechar_painel()
	partida.dia = partida.coracao.dia
	partida.feito_hoje.clear()
	await recomecar()
	conferir("no dia, a capela espera", vila.caminhos.altar != null and vila.vida.na_lida.has(PAR))
	conferir("e aparece no mapa", vila.caminhos.no_mapa().any(func(item: Array) -> bool: return item[0] == "capela"))
	await usar(vila.caminhos.altar, "o altar", Vector3(0, 0, 0.8))
	await foto("casamento", 60)
	await apertar("Dizer")
	await esperar(func() -> bool: return not vila.conversando)
	conferir("casados, e a casa tem mais alguém", Namoro.casado(partida) and vila.caminhos.par != null and vila.caminhos.altar == null)
	await quadros(3)
	vila.jogador.global_position = vila.casa.get_node("Entrada").global_position
	await quadros(30)
	await foto("em_casa")
	await usar(vila.caminhos.par, "quem mora com o doutor", Vector3(-1.0, 0, 0.8))
	await apertar("Falar de nós dois")
	conferir("em casa também se namora", botao("Dar um corte de chita") != null)
	await foto("painel_em_casa", 60)
	vila.fechar_painel()


func menu() -> void:
	vila.jogador.global_position = Vector3(0, 0.05, 13)
	await quadros(5)
	var pagina: Control = vila.get_node("Interface/Menu")
	pagina.alternar()
	await quadros(3)
	await foto("menu")
	pagina.get_node("%AbrirCaminho").pressed.emit()
	await quadros(3)
	conferir("o menu conta a sua vida", pagina.get_node("%Caminho").visible and pagina.get_node("%Caminho").texto.text.contains(vila.caminhos.nome_do_par()))
	await foto("menu_vida")
	pagina.get_node("%Caminho").fechar()
	pagina.alternar()
