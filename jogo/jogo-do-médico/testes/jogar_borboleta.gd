extends SceneTree
# O efeito borboleta na vila: pedrada, cacos, fogo, água, obra e os acasos do dia.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar_borboleta.gd

const Borboleta = preload("res://regras/borboleta.gd")

var falhas := 0
var partida: Node
var vila: Node3D
var b: Node3D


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


# "antes" arruma a partida nova antes de a vila nascer.
func abrir(antes := Callable()) -> void:
	partida.comecar()
	partida.historia_ligada = false
	partida.vida_ligada = false
	partida.dia = 2
	if antes.is_valid():
		antes.call()
	await entrar()


func entrar() -> void:
	change_scene_to_file("res://vila/vila.tscn")
	await scene_changed
	vila = current_scene
	b = vila.borboleta
	await quadros(20)




func jogar() -> void:
	await process_frame
	partida = root.get_node("Partida")
	partida.valentoes_ligados = false
	partida.visitas_ligadas = false
	partida.acasos_ligados = false
	partida.arquivo = "user://teste_borboleta/partida.save"
	await pedra_na_janela()
	await cacos_no_chao()
	await fogo_com_balde()
	await fogo_sem_ninguem()
	await fogo_do_dia()
	await lamparina()
	await na_chuva()
	await obra()
	await todos_os_acasos()
	await o_que_a_vila_ganhou()
	await uma_semana()
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func pedra_na_janela() -> void:
	await abrir()
	var casa: Node3D = vila.moradas.casa_de("Rita")
	var solto: RigidBody3D = b.ObjetoSolto.new()
	solto.tipo = "pedra"
	vila.get_node("Soltos").add_child(solto)
	solto.global_position = casa.to_global(Vector3(1.6, 1.7, 3.2))
	solto.arremessado = true
	solto.linear_velocity = casa.global_basis * Vector3(0, 1.0, -11.0)
	conferir("a pedra que acerta a janela quebra a janela", await esperar(func() -> bool: return partida.obras.has("janela:8"), 120))
	conferir("a vila anota quem apanhou da pedra", partida.aconteceu("pedrada", "Rita") == 1)
	conferir("a moradora sai na porta e reclama", vila.legenda.text.contains("Rita") and casa.get_node("%Porta").esta_aberta() or await esperar(func() -> bool: return casa.get_node("%Porta").esta_aberta(), 60))
	conferir("a amizade cai", partida.intimidade.get("Rita", 0) < 0)
	conferir("e depois ela entra", await esperar(func() -> bool: return not casa.get_node("%Porta").esta_aberta(), 900))
	b.apedrejar("Rita", 8, Vector3(0, 0.5, 2))
	b.apedrejar("Rita", 8, Vector3(0, 0.5, 2))
	conferir("na terceira pedra do dia vem o soldado", partida.suspeita >= 25)
	partida.dormir()
	conferir("de manhã a janela já é outra", not partida.obras.has("janela:8"))


func cacos_no_chao() -> void:
	await abrir()
	b.montes.clear()
	var onde := Vector3(0, 1.0, -4)
	var pote: RigidBody3D = b.ObjetoSolto.new()
	vila.get_node("Soltos").add_child(pote)
	pote.global_position = onde
	pote.quebrar()
	await quadros(5)
	conferir("o pote quebrado deixa cacos", b.montes.size() == 1)
	var cacos: Array = b.montes[0].cacos
	conferir("um vizinho vem varrer em menos de um minuto", await esperar(func() -> bool: return b.montes.is_empty(), 3000))
	await quadros(3)
	conferir("e não sobra caco", cacos.filter(is_instance_valid).is_empty())
	conferir("o vizinho volta a passear", await esperar(func() -> bool: return b.correndo.is_empty(), 300))
	var outro: RigidBody3D = b.ObjetoSolto.new()
	vila.get_node("Soltos").add_child(outro)
	outro.global_position = vila.jogador.global_position + Vector3(0.6, 0.6, 0)
	outro.quebrar()
	await quadros(5)
	await b.varrer(b.montes[0])
	conferir("o médico também sabe varrer", b.montes.is_empty() and partida.aconteceu("varreu") == 1)


func fogo_com_balde() -> void:
	await abrir()
	var fogo: Node3D = b.incendiar("casa:1")
	await quadros(60)
	conferir("os vizinhos correm para o poço", not b.correndo.is_empty())
	conferir("com fogo na vila, o poço enche balde", b.alvos().any(func(a: Dictionary) -> bool: return a.dica == b.textos.rua.encher))
	for i in 3:
		if not is_instance_valid(fogo) or fogo.apagado:
			break
		vila.jogador.global_position = Vector3(-1.6, 0.1, -15.5)
		await b.encher()
		conferir("o balde está na mão", b.balde != null)
		vila.jogador.global_position = vila.moradas.casa_de("Juca").to_global(Vector3(0, 0.1, 4))
		await b.jogar_agua(fogo)
	conferir("com três baldes o fogo morre", await esperar(func() -> bool: return b.fogos.is_empty(), 1200))
	conferir("a vila lembra de quem carregou água", partida.aconteceu("apagou_fogo", "Juca") == 1)
	conferir("e quem ajudou volta a passear", await esperar(func() -> bool: return b.correndo.is_empty(), 200))


func fogo_sem_ninguem() -> void:
	await abrir()
	for alguem in vila.get_node("Gente").get_children():
		alguem.queue_free()
	await quadros(2)
	vila.jogador.global_position = Vector3(0, 0.1, 6)
	b.incendiar("casa:1")
	conferir("sem água, a casa queima em uns dois minutos", await esperar(func() -> bool: return b.fogos.is_empty(), 60 * 170))
	conferir("e vira uma obra do zero", partida.obras.has("casa:1") and partida.obras["casa:1"].feito < 0.5)
	conferir("quem viu e não ajudou fica marcado", partida.aconteceu("ignorou_fogo", "Juca") == 1)
	conferir("ninguém atende na porta de uma casa queimada", not vila.moradas.em_casa("Juca") and not vila.moradas.alvos_da_rua().any(func(a: Dictionary) -> bool: return a.no == vila.moradas.casa_de("Juca").get_node("Frente")))
	conferir("a parede sumiu e a obra apareceu", not vila.moradas.casa_de("Juca").get_node("%Parede").visible and b.obras.has("casa:1"))


func fogo_do_dia() -> void:
	await abrir(func() -> void: Borboleta.comecar_acaso(partida, "incendio"))
	conferir("o incêndio do dia espera um pouco", b.fogos.is_empty())
	conferir("e começa sozinho", await esperar(func() -> bool: return not b.fogos.is_empty(), 60 * 30))
	partida.atendidos_hoje = 99
	b.fim_do_dia()
	conferir("dormir não faz o fogo sumir", b.fogos.is_empty() and not partida.acaso_de_hoje.has("casa"))
	await abrir(func() -> void: Borboleta.comecar_acaso(partida, "incendio"))
	b.fim_do_dia()
	partida.dormir()
	conferir("longe da vila, a notícia chega de manhã", partida.avisos.any(func(a: String) -> bool: return a.begins_with("Enquanto você estava longe")) and partida.obras.size() == 1)


func lamparina() -> void:
	await abrir()
	vila.jogador.global_position = Vector3(0, 0.1, 6)
	b.derramou(Vector3(-4.8, 0, 7.0), null)
	conferir("o querosene pega nos barris", b.fogos.size() >= 2)
	var barris: int = vila.get_node("Soltos").get_children().size()
	conferir("e o barril vira cinza", await esperar(func() -> bool: return b.fogos.is_empty(), 60 * 60) and vila.get_node("Soltos").get_child_count() < barris)
	var casa: Node3D = vila.moradas.casa_de("Honorio")
	var solto: RigidBody3D = b.ObjetoSolto.new()
	solto.tipo = "lamparina"
	vila.get_node("Soltos").add_child(solto)
	solto.global_position = casa.to_global(Vector3(0.9, 1.7, 3.2))
	solto.arremessado = true
	solto.linear_velocity = casa.global_basis * Vector3(0, 1.0, -11.0)
	conferir("lamparina na parede é casa pegando fogo", await esperar(func() -> bool: return b.fogos.any(func(f: Node3D) -> bool: return f.lugar == "casa:2"), 120))
	conferir("e foi de propósito", partida.aconteceu("ateou_fogo", "Honorio") == 1)


func na_chuva() -> void:
	await abrir(func() -> void:
		while not partida.chove():
			partida.dia += 1)
	conferir("na chuva, o que é de madeira fica molhado", vila.get_node("Soltos").get_children().filter(func(s: Node) -> bool: return s is RigidBody3D and s.get("tipo") in ["barril", "caixote"]).all(func(s: Node) -> bool: return s.molhado and not s.pega_fogo()))
	b.derramou(Vector3(-4.8, 0, 7.0), null)
	conferir("e o querosene não pega", b.fogos.is_empty())
	b.incendiar("casa:1")
	conferir("a chuva apaga um incêndio sozinha", await esperar(func() -> bool: return b.fogos.is_empty(), 60 * 8))
	conferir("e quase não há estrago", not partida.obras.has("casa:1"))


func obra() -> void:
	await abrir(func() -> void:
		Borboleta.danificar(partida, "casa:1", "fogo", 1.0, "Juca")
		Borboleta.danificar(partida, "loja:bodega", "boi", 0.5)
		partida.obras["casa:1"].vai = true)
	var o: Node3D = b.obras["casa:1"]
	conferir("quem perdeu a casa é quem martela", o.gente.size() == 2)
	var de_manha: float = o.mostra
	await quadros(300)
	conferir("quem fica olhando vê a obra subir", o.mostra > de_manha)
	partida.atendidos_hoje = 2
	vila.andar_o_dia()
	await quadros(200)
	conferir("cada doente atendido adianta a obra", o.mostra > de_manha + 0.02)
	conferir("a bodega em obra não vende", not vila.comercio.donos.bodega.visible)
	partida.dinheiro = 30
	b.abrir_obra("casa:1")
	conferir("a obra diz quanto falta", vila.painel.visible)
	vila.fechar_painel()
	await b.martelar("casa:1")
	conferir("martelar adianta meio dia", is_equal_approx(partida.obras["casa:1"].feito, 0.5) and "obra:casa:1" in partida.feito_hoje)
	var dias := 0
	while partida.obras.has("casa:1") and dias < 30:
		partida.dormir()
		dias += 1
	conferir("a casa volta em oito a doze noites (foram %d)" % dias, dias >= 7 and dias <= 13)
	conferir("e a manhã conta", partida.ecos.any(func(e: String) -> bool: return "Juca" in e))
	partida.obras.clear()
	Borboleta.danificar(partida, "casa:1", "fogo", 1.0, "Juca")
	partida.obras["casa:1"].vai = false
	await entrar()
	conferir("sem ânimo, ninguém trabalha", b.obras["casa:1"].gente.is_empty())
	partida.pontos.oratoria = 999
	for i in 40:
		b.animar("casa:1")
		vila.fechar_painel()
		if partida.obras["casa:1"].vai:
			break
	await quadros(2)
	conferir("uma boa conversa faz recomeçar", partida.obras["casa:1"].vai and b.obras["casa:1"].gente.size() == 2)


func todos_os_acasos() -> void:
	for caso: Dictionary in b.textos.acasos:
		if not caso.has("lugar"):
			continue
		await abrir(func() -> void:
			Borboleta.comecar_acaso(partida, caso.id)
			partida.dinheiro = 50)
		vila.jogador.global_position = b.visitantes.global_position + Vector3(0, 0.1, 1.3)
		await quadros(3)
		var perto: Dictionary = vila.alvo_perto()
		conferir("%s: dá para chegar e a tecla E abre (%s)" % [caso.id, perto.get("dica", "nada")], perto.get("dica", "") == caso.dica)
		for resposta: Dictionary in caso.respostas:
			partida.acaso_de_hoje = {"id": caso.id, "aberto": true}
			if b.visitantes == null:
				b.receber_o_acaso()
			b.ouvir_o_acaso()
			b.responder(caso, resposta)
			vila.fechar_painel()
			await quadros(2)
		conferir("%s: depois de responder, acabou" % caso.id, not b.alvos().any(func(a: Dictionary) -> bool: return a.dica == caso.dica))


func o_que_a_vila_ganhou() -> void:
	await abrir(func() -> void:
		partida.mudancas.assign(["ferramentas", "poco_novo", "escola", "horta", "ex_votos", "parede_riscada", "casa_nova"])
		for i in 6:
			partida.anotar("curou", "vizinho_%d" % i)
		partida.anotar("morreu", "Tiao")
		partida.obras["casa_nova"] = Borboleta.nova_obra(partida, "casa_nova", "nova", "", 0.0))
	conferir("o poço novo, a casa nova e Zenóbia estão no lugar", b.pocos.size() == 2 and b.zenobia != null and b.obras.has("casa_nova"))
	conferir("a rua comenta o que aconteceu", b.textos.boatos.curou in vila.perigo.frases_da_rua and b.textos.boatos.morreu in vila.perigo.frases_da_rua)
	vila.jogador.global_position = b.zenobia.global_position + Vector3(0.9, 0.1, 0)
	await quadros(3)
	conferir("dá para conversar com Zenóbia", "Zenóbia" in vila.alvo_perto().get("dica", ""))
	partida.teia.assign([{"de": 2, "causa": "A.", "dia": 4, "efeito": "B."}, {"de": 3, "causa": "C.", "dia": 6, "efeito": "D."}])
	var menu: Control = vila.find_children("Menu", "Control", true, false)[0]
	menu.alternar()
	menu.get_node("%AbrirTeia").pressed.emit()
	conferir("o menu mostra a causa e o efeito, do mais novo ao mais antigo", menu.get_node("%Teia").fios.text == "Dia 3. C.\nPor isso, no dia 6: D.\n\nDia 2. A.\nPor isso, no dia 4: B.")
	menu.get_node("%Teia").voltar.pressed.emit()
	conferir("e volta para o menu", menu.get_node("%Centro").visible and not menu.get_node("%Teia").visible)
	menu.alternar()


# Guardar e abrir no meio não muda o que vem depois.
func uma_semana() -> void:
	partida.acasos_ligados = true
	partida.comecar()
	partida.semente = 1234
	var caminhos := []
	for vez in 2:
		var dias := []
		partida.comecar()
		partida.semente = 1234
		for i in 12:
			partida.dormir()
			if vez == 1:
				partida.guardar()
				partida.carregar()
			dias.append([partida.acaso_de_hoje.get("id", ""), partida.obras.size(), partida.ondas.size()])
		caminhos.append(dias)
	conferir("guardar e abrir não muda o destino", caminhos[0] == caminhos[1])
	partida.acasos_ligados = false
