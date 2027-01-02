extends SceneTree
# Soltar e pegar a maleta, com os dois irmãos, e a consulta de mãos vazias.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar_maleta.gd
# Com FOTOS=/pasta e uma janela, guarda uma imagem de cada parte.

const Casos = preload("res://regras/casos.gd")
const Dupla = preload("res://regras/dupla.gd")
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
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("FOTOS"), nome])
	RenderingServer.render_loop_enabled = false


func livre() -> bool:
	return jogador.ativo and not vila.conversando and vila.cortina.modulate.a < 0.01


func apertar(acao: String) -> void:
	for apertada: bool in [true, false]:
		var evento := InputEventAction.new()
		evento.action = acao
		evento.pressed = apertada
		Input.parse_input_event(evento)
	await quadros(3)


func tela() -> Control:
	return vila.lugar_da_consulta.get_child(0) if vila.lugar_da_consulta.get_child_count() > 0 else null


func botao_com(texto: String) -> Button:
	for botao: Button in tela().find_children("*", "Button", true, false):
		if texto in botao.text and botao.is_visible_in_tree():
			return botao
	return null


func presos() -> Array:
	return tela().find_children("*", "Button", true, false).filter(func(b: Button) -> bool:
		return b.is_visible_in_tree() and "ficou na maleta" in b.text).map(func(b: Button) -> String: return b.text)


func consultar() -> void:
	vila.abrir_consulta()
	await esperar(func() -> bool: return tela() != null and vila.cortina.modulate.a < 0.01)


func sair() -> void:
	tela().terminou.emit()
	await esperar(func() -> bool: return tela() == null and livre())


func atender(tipo: String, doenca := "") -> void:
	partida.da_vez = {"tipo": tipo, "doenca": doenca, "fase": 1, "riscadas": [], "volta": false, "bicho": "cabra", "pedido": 0,
		"vez": [partida.dia, partida.atendidos_hoje, partida.fila[0]]}


func jogar() -> void:
	await process_frame
	RenderingServer.render_loop_enabled = false  # só se desenha na hora da foto; precisa de --fixed-fps
	partida = root.get_node("Partida")
	partida.arquivo = "user://teste_maleta/partida.save"
	partida.acorda_em_casa = false
	partida.acasos_ligados = false
	partida.valentoes_ligados = false
	partida.visitas_ligadas = false
	partida.historia_ligada = false
	testar_regras()
	partida.comecar()
	partida.itens = ["estetoscopio"] as Array[String]
	change_scene_to_file("res://vila/vila.tscn")
	await scene_changed
	vila = current_scene
	jogador = vila.get_node("Jogador")
	await quadros(10)
	await testar_rua()
	await testar_consulta()
	await testar_volta()
	await testar_irmaos()
	await testar_chapeu()
	await testar_noite()
	partida.comecar()
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func testar_regras() -> void:
	partida.comecar()
	conferir("a história começa com a maleta na mão", partida.com_maleta() and partida.tem_tonico())
	partida.mala.doses = 2
	partida.maleta = {"lugar": Vector3(3, 0, 3), "giro": 0.0}
	conferir("sem ela não há tônico nem dose", not partida.tem_tonico() and partida.doses_a_mao() == 0)
	conferir("nem quinino", not partida.pode_usar("quinino"))
	conferir("mas a cozinha ainda serve", partida.pode_usar("soro") and partida.pode_usar("repouso"))
	for tipo: String in Casos.TIPOS:
		var todos: Array = Casos.TIPOS[tipo].remedios
		conferir("em \"%s\" sobra o que fazer sem ela" % tipo, todos.is_empty() or todos.any(func(r: String) -> bool: return not r in Casos.REMEDIOS_DA_MALETA))
	var nomes := {}
	for tipo: String in Casos.TIPOS:
		for nome: String in Casos.TIPOS[tipo].remedios + Casos.TIPOS[tipo].get("exames", {}).keys():
			nomes[nome] = true
		for doenca: String in Casos.TIPOS[tipo].doencas:
			for passo: String in Casos.TIPOS[tipo].doencas[doenca].get("passos", {}):
				nomes[passo] = true
	conferir("as listas da maleta só têm nomes que existem", (Casos.REMEDIOS_DA_MALETA + Casos.PASSOS_DA_MALETA).all(func(n: String) -> bool: return nomes.has(n)))
	partida.guardar()
	partida.comecar()
	conferir("a partida guardada lembra onde ela ficou", partida.carregar() and partida.maleta.lugar == Vector3(3, 0, 3))


func testar_rua() -> void:
	var maleta: Node3D = vila.maleta
	conferir("na mão, ela aparece no boneco e não no chão", jogador.boneco.tem_maleta and not maleta.visible)
	jogador.global_position = Vector3(0, 0, 8)
	await quadros(10)
	await apertar("maleta")
	await esperar(livre)
	conferir("G solta a maleta", not partida.com_maleta() and not jogador.boneco.tem_maleta and maleta.visible)
	conferir("aos pés do doutor, no chão", maleta.longe() < 1.0 and absf(maleta.global_position.y - maleta.ALTURA - jogador.global_position.y) < 0.15)
	conferir("e E pega", vila.alvo_perto().get("no") == maleta)
	await foto("no_chao")
	await vila.atacar()
	conferir("de mão vazia, ninguém bate com a mala", not jogador.boneco.tem_maleta)
	jogador.global_position += Vector3(7, 0, 0)
	await quadros(5)
	await apertar("maleta")
	conferir("de longe, a tela diz onde ela está", "passos daqui" in vila.noticias.text and not partida.com_maleta())
	jogador.global_position = maleta.global_position + Vector3(0.8, 0, 0)
	jogador.global_position.y = 0
	await quadros(5)
	vila.conversando = true
	await apertar("maleta")
	conferir("no meio de uma conversa não", not partida.com_maleta())
	vila.conversando = false
	await apertar("maleta")
	await esperar(livre)
	conferir("G pega de volta", partida.com_maleta() and jogador.boneco.tem_maleta and not maleta.visible)


func testar_consulta() -> void:
	var longe := {"lugar": Vector3(0, 0.17, 30), "giro": 0.0}
	partida.pontos.medicina = 1000
	atender("doente")
	await consultar()
	conferir("com a maleta, nada fica preso", presos().is_empty() and botao_com("Ir buscar") == null)
	await sair()
	partida.maleta = longe.duplicate()
	vila.maleta.arrumar()
	await consultar()
	conferir("sem ela, o estetoscópio fica de fora", presos().any(func(t: String) -> bool: return "pulmão" in t))
	conferir("e a mão ainda apalpa o baço", not botao_com("baço").disabled)
	conferir("nem tônico", botao_com("Vender o tônico").disabled and "maleta" in botao_com("Vender o tônico").text)
	conferir("a família repara", "Cadê a maleta" in tela().historia.text)
	await foto("consulta_sem_maleta")
	var doenca: Dictionary = tela().paciente
	botao_com("Ir buscar").pressed.emit()
	await esperar(func() -> bool: return tela() == null and livre())
	conferir("dá para ir buscar, e a pessoa continua esperando", partida.tem_paciente() and partida.atendidos_hoje == 0)
	await consultar()
	conferir("com a mesma doença", tela().paciente == doenca)
	botao_com("Perguntar").pressed.emit()
	conferir("depois da primeira pergunta não dá mais", botao_com("Ir buscar") == null)
	tela().mostrar_remedios()
	conferir("quinino e xarope ficaram na maleta", presos().size() == 2 and botao_com("Quinino").disabled)
	conferir("repouso não", not botao_com("descanso").disabled)
	await foto("remedios_sem_maleta")
	await sair()
	atender("ferida", "bala")
	await consultar()
	conferir("num tiro, faltam a pinça, a agulha e o gole", presos().size() == 3)
	conferir("mas dá para apertar e lavar", not botao_com("Apertar").disabled and not botao_com("Lavar").disabled)
	await foto("ferida_sem_maleta")
	await sair()
	atender("pedido")
	partida.mala.venenos = 1
	await consultar()
	conferir("o vidro de veneno também ficou lá", botao_com("Vender um vidro").disabled)
	await sair()
	atender("doente")
	partida.maleta = {"lugar": vila.tonho.global_position + Vector3(2, 0.17, 0), "giro": 0.0}
	vila.maleta.arrumar()
	await consultar()
	conferir("deixada ao lado do doente, ela conta", partida.com_maleta() and presos().is_empty())
	await sair()
	conferir("e volta para a mão", jogador.boneco.tem_maleta)


# Quem piorou e voltou traz no caso o próprio nome, na chave "paciente". A consulta já confundiu esse nome com a doença.
func testar_volta() -> void:
	partida.casos_ligados = true
	for volta: Dictionary in [{"tipo": "doente", "doenca": "maleita"}, {"tipo": "ferida", "doenca": "corte"}]:
		for com: bool in [true, false]:
			var onde := "%s, %s a maleta" % [volta.tipo, "com" if com else "sem"]
			partida.retornos.assign([{"paciente": "Tonho", "ficha": partida.fila[0], "fase": 2, "riscadas": []}.merged(volta)])
			partida.da_vez = {}
			partida.maleta = {} if com else {"lugar": Vector3(0, 0.17, 30), "giro": 0.0}
			vila.maleta.arrumar()
			await consultar()
			conferir("quem volta traz a mesma doença (%s)" % onde, tela().vez.volta and tela().paciente.get("doenca") == volta.doenca)
			conferir("e a tela abre inteira (%s)" % onde, tela().historia.text != "" and botao_com("Apertar" if volta.tipo == "ferida" else "Perguntar") != null)
			if not com and botao_com("Ir buscar") != null:
				var antes: Dictionary = tela().paciente
				botao_com("Ir buscar").pressed.emit()
				await esperar(func() -> bool: return tela() == null and livre())
				partida.guardar()
				partida.carregar()
				await consultar()
				conferir("ir buscar a maleta não muda nada, nem fechando o jogo (%s)" % onde, tela().paciente == antes)
			await sair()
	partida.retornos.clear()
	partida.da_vez = {}
	partida.maleta = {}
	vila.maleta.arrumar()


func testar_irmaos() -> void:
	jogador.global_position = Vector3(0, 0, 8)
	await quadros(5)
	await vila.maleta.soltar()
	await vila.dupla.trocar()
	conferir("ela chega sem a maleta, que ficou na rua", partida.e_ela() and not jogador.boneco.tem_maleta and vila.maleta.visible)
	jogador.global_position = vila.maleta.global_position + Vector3(0.8, -0.17, 0)
	await quadros(5)
	await vila.maleta.pegar()
	conferir("e pega a que o irmão soltou", jogador.boneco.tem_maleta and not vila.dupla.outro.tem_maleta)
	await foto("ela_com_a_maleta")
	await vila.dupla.trocar()
	conferir("na troca, a maleta vai com quem joga", not partida.e_ela() and jogador.boneco.tem_maleta and not vila.dupla.outro.tem_maleta)


func segurar(segundos: float) -> void:
	for apertado: bool in [true, false]:
		var evento := InputEventJoypadButton.new()
		evento.button_index = JOY_BUTTON_RIGHT_STICK
		evento.pressed = apertado
		Input.parse_input_event(evento)
		await quadros(int(segundos * 60) if apertado else 3)
	await esperar(livre)


func testar_chapeu() -> void:
	jogador.global_position = Vector3(0, 0, 8)
	await quadros(5)
	partida.itens.append("panama")
	partida.aparencia.chapeu = "panama"
	vila.bau.arrumar()
	await apertar("chapeu")
	await esperar(livre)
	conferir("H tira o chapéu", partida.aparencia.chapeu == "sem_chapeu" and not jogador.boneco.usa_chapeu)
	await foto("sem_chapeu")
	await vila.dupla.trocar()
	await vila.chapeu.mudar()
	conferir("a irmã põe o dela", partida.e_ela() and jogador.boneco.usa_chapeu and partida.aparencia.chapeu == "preto")
	await foto("ela_de_chapeu")
	await vila.chapeu.mudar()
	conferir("e tira", not jogador.boneco.usa_chapeu)
	await vila.dupla.trocar()
	await apertar("chapeu")
	await esperar(livre)
	conferir("o dele volta a ser o mesmo", partida.aparencia.chapeu == "panama")
	conferir("sem virar assunto na vila", not "vestiu_panama" in partida.feito_hoje)
	await segurar(0.1)
	conferir("no controle, um toque solta a maleta", not partida.com_maleta() and partida.aparencia.chapeu == "panama")
	await segurar(0.6)
	conferir("e segurar tira o chapéu", not partida.com_maleta() and partida.aparencia.chapeu == "sem_chapeu")
	await segurar(0.1)
	conferir("outro toque pega a maleta", partida.com_maleta())
	partida.chapeu_tirado = "cartola"
	await vila.chapeu.mudar()
	conferir("chapéu que não é mais dele não volta", partida.aparencia.chapeu == "preto")
	partida.de_pijama = true
	conferir("de pijama, não", not vila.chapeu.pode())
	partida.de_pijama = false


func testar_noite() -> void:
	await vila.maleta.soltar()
	partida.dormir()
	conferir("de manhã, alguém devolveu", partida.com_maleta() and "maleta_voltou" in partida.avisos)
	conferir("e o aviso tem texto", vila.textos.avisos.has("maleta_voltou"))
	partida.maleta = {"lugar": Vector3(80, 0, 0), "giro": 0.0}
	partida.dormir()
	conferir("a que dormiu em casa não é notícia", partida.com_maleta() and not "maleta_voltou" in partida.avisos)
