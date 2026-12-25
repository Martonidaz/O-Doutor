extends SceneTree
# O incêndio com gente dentro: quem sai, quem fica preso, o resgate, a roupa do doutor em chamas, a causa e a conversa depois.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar_incendio.gd

const Fogo = preload("res://regras/fogo.gd")
const Borboleta = preload("res://regras/borboleta.gd")

var falhas := 0
var partida: Node
var vila: Node3D
var b: Node3D
var s: Node3D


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


# De noite, para todo mundo estar em casa. Sem passantes, ninguém apaga o fogo por nós.
func abrir(antes := Callable(), sozinho := true) -> void:
	partida.comecar()
	partida.historia_ligada = false
	partida.vida_ligada = false  # ninguém na rua por conta própria: os moradores estão em casa
	partida.dia = 2
	partida.fila.clear()
	partida.vagas = 0
	if antes.is_valid():
		antes.call()
	change_scene_to_file("res://vila/vila.tscn")
	await scene_changed
	vila = current_scene
	b = vila.borboleta
	s = b.socorro
	await quadros(20)
	if sozinho:
		for alguem in vila.get_node("Gente").get_children():
			alguem.queue_free()
		await quadros(2)
	vila.jogador.global_position = Vector3(0, 0.1, 6)


func jogar() -> void:
	await process_frame
	partida = root.get_node("Partida")
	partida.valentoes_ligados = false
	partida.visitas_ligadas = false
	partida.acasos_ligados = false
	partida.arquivo = "user://teste_incendio/partida.save"
	contas()
	await sai_correndo()
	await morre_quem_fica()
	await a_historia_nao_perde()
	await resgate()
	await fumaca_mata()
	await roupa_em_chamas()
	await no_meio_da_visita()
	await a_loja()
	await de_proposito()
	await conversas()
	await ainda_funciona_depois_de_guardar()
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func contas() -> void:
	# A média de muitas esperas tem de dar a média da lei, e a parte que passa do limite também.
	var dado := RandomNumberGenerator.new()
	dado.seed = 7
	var soma := 0.0
	var ficaram := 0
	for i in 20000:
		var t := Fogo.demora("madrugada", dado.randf())
		soma += t
		ficaram += int(t > 26.6)
	conferir("a espera média de madrugada é de 45 segundos (deu %.1f)" % (soma / 20000), absf(soma / 20000 - 45.0) < 1.2)
	var conta := Fogo.chance_de_ficar("madrugada", 26.6)
	conferir("a chance de ficar preso confere com a conta (%.3f e %.3f)" % [ficaram / 20000.0, conta], absf(ficaram / 20000.0 - conta) < 0.012)
	conferir("de dia quase todos saem", Fogo.chance_de_ficar("tarde", 26.6) < 0.12)
	var saiu := {}
	var chances := Fogo.pesos(["santo"], false, "noite", "seca")
	for i in 20000:
		var c := Fogo.causa(chances, dado.randf())
		saiu[c] = saiu.get(c, 0) + 1
	conferir("cada causa sai na proporção do peso", chances.keys().all(func(c: String) -> bool: return absf(saiu[c] / 20000.0 - chances[c] / 12.0) < 0.012))
	conferir("sem santo não há vela", not Fogo.pesos([], false, "noite", "seca").has("vela"))
	conferir("a distância da parede é zero dentro e cresce fora", Fogo.distancia_da_parede(Vector3(1, 0, 1), Vector3(5, 3, 4)) == 0.0 and is_equal_approx(Fogo.distancia_da_parede(Vector3(0, 0, 3), Vector3(5, 3, 4)), 1.0))
	for jeito: String in Fogo.ler().jeitos:
		var gente: Array = Fogo.ler().quem.keys().filter(func(id: String) -> bool: return Fogo.jeito(id) == jeito)
		conferir("há gente %s na vila (%d)" % [jeito, gente.size()], gente.size() >= 5)


# Decide quanto cada um demora, para o teste não depender da sorte.
func demorar(fogo: Node3D, segundos: float) -> void:
	for g: Dictionary in s.casos[fogo].gente:
		g.quando = segundos


func sai_correndo() -> void:
	await abrir()
	var fogo: Node3D = b.incendiar("casa:8")
	conferir("a vila diz quem está lá dentro", vila.noticias.text.contains("Rita") and s.casos[fogo].gente.size() == 1)
	demorar(fogo, 1.0)
	conferir("quem percebe cedo sai correndo", await esperar(func() -> bool: return s.casos[fogo].gente[0].estado == "fora", 90))
	conferir("a porta abre", await esperar(func() -> bool: return vila.moradas.casa_de("Rita").get_node("%Porta").esta_aberta(), 60))
	await esperar(func() -> bool: return s.correm.is_empty(), 300)
	var rita: Node3D = s.casos[fogo].gente[0].boneco
	conferir("e para no meio da rua", rita.global_position.distance_to(fogo.global_position) > 5.0 and is_zero_approx(rita.global_position.y))
	vila.jogador.global_position = rita.global_position + Vector3(0, 0.1, 1.2)
	await quadros(3)
	conferir("dá para falar com quem saiu", vila.alvo_perto().get("dica", "") == Fogo.ler().rua.falar.format({"nome": "Dona Rita"}))
	conferir("ninguém bate numa porta que queima", not vila.moradas.alvos_da_rua().any(func(a: Dictionary) -> bool: return a.no == vila.moradas.casa_de("Rita").get_node("Frente")))
	vila.jogador.global_position = Vector3(0, 0.1, 6)
	fogo.dano = 0.1
	fogo.apagar()
	conferir("sem estrago, a pessoa volta para casa", s.de_fora.is_empty() and partida.vivo("Rita") and vila.moradas.em_casa("Rita"))
	fogo = b.incendiar("casa:9")
	demorar(fogo, 999.0)
	fogo.dano = 0.1
	s.casos[fogo].gente[0].quando = 0.0
	await quadros(2)
	var firmino: Node3D = s.casos[fogo].gente[0].boneco
	conferir("quem sai tarde sai com a roupa em chamas", firmino.has_meta("chamas"))
	conferir("e rola no chão até apagar", await esperar(func() -> bool: return not firmino.has_meta("chamas"), 400))
	await quadros(3)
	conferir("e levanta de pé", absf(firmino.rotation.x) < 0.01 and absf(firmino.rotation.z) < 0.01)


func morre_quem_fica() -> void:
	await abrir()
	var fogo: Node3D = b.incendiar("casa:8")
	demorar(fogo, 999.0)
	conferir("a fumaça fecha a porta de quem não acordou", await esperar(func() -> bool: return s.casos[fogo].gente[0].estado == "preso", 60 * 40))
	fogo.pressa = 6.0  # daqui em diante, mais depressa que na vida
	conferir("sem ajuda, a pessoa morre", await esperar(func() -> bool: return not partida.vivo("Rita"), 60 * 60))
	conferir("e só depois que o telhado cai", fogo.dano >= Fogo.MORRE)
	conferir("não dá mais para entrar", not s.alvos().any(func(a: Dictionary) -> bool: return a.dica.begins_with("E   Entrar")))
	conferir("o fogo acaba", await esperar(func() -> bool: return b.fogos.is_empty(), 60 * 60))
	conferir("a casa ficou sem dono, e a obra sabe", partida.obras["casa:8"].quem != "Rita")
	conferir("o velório é amanhã", partida.povo.cenas.any(func(c: Dictionary) -> bool: return c.quem == "Rita" and c.tipo == "velorio" and c.data == partida.data + 1))
	partida.vida_ligada = true
	partida.dormir()
	conferir("e de manhã ele ainda está marcado", partida.povo.cenas.any(func(c: Dictionary) -> bool: return c.quem == "Rita" and c.tipo == "velorio" and c.data == partida.data))
	conferir("a manhã conta quem morreu e por quê", partida.avisos.any(func(a: String) -> bool: return "Dona Rita" in a and "velório" in a) and partida.avisos.any(func(a: String) -> bool: return a.begins_with("Sobre o fogo")))


func a_historia_nao_perde() -> void:
	await abrir()
	var fogo: Node3D = b.incendiar("casa:1")
	demorar(fogo, 999.0)
	fogo.pressa = 6.0
	await esperar(func() -> bool: return b.fogos.is_empty(), 60 * 170)
	conferir("de quem a história precisa, um vizinho tira", partida.vivo("Juca") and partida.incendios["casa:1"].mortos.is_empty())
	conferir("Inácia e Tonho também", Fogo.da_historia(partida, "Inacia") and Fogo.da_historia(partida, "Tonho") and not Fogo.da_historia(partida, "Rita"))


func resgate() -> void:
	await abrir()
	var fogo: Node3D = b.incendiar("casa:8")
	demorar(fogo, 999.0)
	fogo.dano = 0.16
	await quadros(5)
	vila.jogador.global_position = vila.moradas.casa_de("Rita").get_node("Frente").global_position
	await quadros(3)
	conferir("na porta, a tecla E entra no fogo", "Entrar no fogo" in vila.alvo_perto().get("dica", ""))
	await s.entrar(fogo)
	conferir("lá dentro há fumaça e focos de fogo", s.dentro_de == fogo and s.focos.size() >= 2 and vila.moradas.sala != null)
	conferir("a entrada não queima ninguém", not s.encostou())
	var rita: Dictionary = s.casos[fogo].gente[0]
	conferir("o ar vai acabando", await esperar(func() -> bool: return s.ar < 0.9, 600))
	vila.jogador.global_position = rita.la.global_position + Vector3(0.6, 0, 0.9)
	await quadros(3)
	conferir("perto da pessoa, a tecla E carrega", "Carregar" in vila.alvo_perto().get("dica", ""))
	await s.carregar(rita)
	conferir("ela vai nas costas, e ele anda mais devagar", rita.la.get_parent() == vila.jogador.boneco and vila.jogador.carga < 1.0)
	var honra: int = partida.honra
	await s.sair_do_fogo()
	conferir("lá fora ela está viva", partida.vivo("Rita") and rita.estado == "fora" and is_instance_valid(rita.boneco))
	conferir("a vila viu", partida.honra > honra and partida.aconteceu("salvou_do_fogo", "Rita") == 1 and partida.intimidade["Rita"] > 20)
	conferir("a sala some e o passo volta ao normal", vila.moradas.sala == null and vila.moradas.dentro == "" and vila.jogador.carga == 1.0)
	fogo.pressa = 6.0
	await esperar(func() -> bool: return b.fogos.is_empty(), 60 * 170)
	conferir("e ninguém morreu", partida.incendios["casa:8"].mortos.is_empty() and partida.vivo("Rita"))


func fumaca_mata() -> void:
	await abrir()
	var fogo: Node3D = b.incendiar("casa:8")
	demorar(fogo, 0.1)
	await quadros(20)
	await s.entrar(fogo)
	partida.vida = 30
	conferir("sem ar, a vida acaba", await esperar(func() -> bool: return partida.morto, 60 * 60))
	conferir("e a lápide diz que foi a fumaça", vila.get_node("%Explicacao").text == vila.perigo.sina.textos.morto.fumaca)
	partida.morto = false


func roupa_em_chamas() -> void:
	await abrir()
	partida.vida = 100
	var fogo: Node3D = b.incendiar("casa:8")
	fogo.forca = 0.8
	demorar(fogo, 0.1)
	var casa: Node3D = vila.moradas.casa_de("Rita")
	vila.jogador.global_position = casa.to_global(Vector3(1.6, 0.0, 2.4))
	conferir("encostar no fogo põe fogo na roupa", await esperar(func() -> bool: return s.queima > 0, 200))
	vila.jogador.global_position = casa.to_global(Vector3(0, 0.0, 8))
	conferir("a vida vai descendo", await esperar(func() -> bool: return partida.vida < 95, 200))
	for i in 3:
		conferir("ainda queima (%d)" % i, s.queima > 0)
		vila.jogador.esquivar()
		await quadros(70)
	conferir("três voltas no chão apagam", s.queima == 0.0)
	conferir("e ele fica de pé", absf(vila.jogador.boneco.rotation.x) < 0.01 and is_zero_approx(vila.jogador.boneco.position.y))
	s.pegar_fogo()
	b.balde = b.fazer_balde()
	vila.jogador.boneco.get_node("%CotoveloD").add_child(b.balde)
	conferir("com o balde na mão, a tecla E molha ele mesmo", vila.alvo_perto().get("dica", "") == Fogo.ler().rua.molhar_se)
	s.molhar_se()
	conferir("a água apaga na hora", s.queima == 0.0 and b.balde == null)
	fogo.apagar()
	partida.vida = 60
	s.pegar_fogo()
	conferir("se ninguém apaga, ele morre queimado", await esperar(func() -> bool: return partida.morto, 60 * 30))
	conferir("e a lápide diz como", vila.get_node("%Explicacao").text == vila.perigo.sina.textos.morto.queimado)
	partida.morto = false


func no_meio_da_visita() -> void:
	await abrir()
	partida.acaso_de_hoje = {"id": "incendio", "aberto": false, "casa": 8}
	b.pavio = 3.0
	partida.vividas.assign(vila.moradas.tudo.cenas.map(func(c: Dictionary) -> String: return c.id))
	await vila.moradas.entrar("Rita", "convidado")
	conferir("o fogo começa com o doutor dentro", await esperar(func() -> bool: return s.dentro_de != null, 600))
	conferir("só sobra sair ou carregar alguém", s.alvos_de_dentro().size() >= 1 and vila.alvos().all(func(a: Dictionary) -> bool: return a.dica.begins_with("E   Sair") or a.dica.begins_with("E   Carregar")))
	await s.sair_do_fogo()
	conferir("ele sai para a rua", vila.jogador.global_position.x < 60 and vila.moradas.dentro == "")


func a_loja() -> void:
	await abrir()
	var fogo: Node3D = b.incendiar("loja:bodega")
	conferir("quem tem balcão também está lá dentro", s.casos[fogo].gente.size() == 1 and not vila.comercio.donos.bodega.visible)
	demorar(fogo, 0.1)
	await esperar(func() -> bool: return s.correm.is_empty() and not s.de_fora.is_empty(), 300)
	conferir("Dona Mocinha sai para a rua", s.de_fora.size() == 1)
	fogo.dano = 0.05
	fogo.apagar()
	conferir("e volta para o balcão", vila.comercio.donos.bodega.visible and s.de_fora.is_empty())
	fogo = b.incendiar("loja:bodega")
	demorar(fogo, 999.0)
	fogo.dano = 0.3
	fogo.pressa = 6.0
	await esperar(func() -> bool: return b.fogos.is_empty(), 60 * 170)
	conferir("ou morre, se ninguém a tira", "loja:bodega" in partida.incendios["loja:bodega"].mortos)
	partida.dormir()
	conferir("de manhã chega quem herdou", partida.avisos.any(func(a: String) -> bool: return "Nina" in a))
	partida.obras.clear()
	partida.vagas = 0
	change_scene_to_file("res://vila/vila.tscn")
	await scene_changed
	await quadros(20)
	conferir("e o balcão tem outra dona", current_scene.comercio.textos.lojas.bodega.dono == "Nina")


func de_proposito() -> void:
	await abrir()
	var fogo: Node3D = b.incendiar("casa:8", true)
	conferir("de noite, com gente em casa, alguém vê quem foi", partida.incendios["casa:8"].causa == "viram")
	demorar(fogo, 0.1)
	await quadros(30)
	fogo.dano = 0.3
	fogo.apagar()
	conferir("e isso custa amizade e suspeita", partida.intimidade["Rita"] < -30 and partida.suspeita > 0)
	# Quem casou com a pessoa jura.
	partida.incendios["casa:9"] = {"causa": "viram", "dia": 2, "gente": ["Firmino", "Rita"], "mortos": ["Rita"], "dano": 1.0, "salvos": []}
	Fogo.acusar(partida, "casa:9")
	conferir("se alguém morre, quem ficou jura o doutor de morte", partida.juras.get("Firmino", {}).get("motivo", "") == "fogo" and vila.perigo.sina.aviso("Firmino") != "")
	partida.incendios["casa:8"].causa = "posto"
	partida.intimidade["Rita"] = 20
	s.contar("Rita", null)
	conferir("quem não viu desconfia, e dá para confessar", vila.painel.visible and Fogo.depoimento(partida, "Rita")[0] in Fogo.ler().causas.posto.falas)
	Fogo.confessar(partida, "Rita")
	conferir("confessar muda o que ela conta", partida.incendios["casa:8"].causa == "viram" and partida.intimidade["Rita"] < 0)
	vila.fechar_painel()


func conversas() -> void:
	await abrir()
	var ditas := {}
	for id: String in ["Neves", "Rita", "Nazinha", "Firmino"]:
		partida.incendios["casa:%d" % vila.moradas.fichas[id].casa] = {"causa": "gato", "dia": 2, "gente": [id], "mortos": [], "dano": 0.8, "salvos": []}
		ditas[Fogo.jeito(id)] = Fogo.depoimento(partida, id)[1]
	conferir("triste, resiliente, otimista e pessimista dizem coisas diferentes", ditas.size() == 4)
	conferir("a conversa com o morador tem a pergunta", vila.prosa.caminhos("Rita").any(func(o: Dictionary) -> bool: return o.texto == Fogo.ler().conversa.pergunta))
	var hoje: String = ditas.triste
	partida.dia = 6
	conferir("com o tempo a fala muda", Fogo.depoimento(partida, "Neves")[1] != hoje)
	partida.obras["casa:7"] = Borboleta.nova_obra(partida, "casa:7", "fogo", "Neves", 0.8)
	partida.obras["casa:7"].vai = false
	b.montar_obra("casa:7")
	conferir("quem não teve ânimo senta na ruína", b.obras["casa:7"].has_node("DeLuto"))
	b.abrir_obra("casa:7")
	conferir("a cinza dá a pista da causa", "patas" in vila.painel.find_children("*", "Label", true, false).reduce(func(t: String, l: Node) -> String: return t + l.text, "") or "patas" in str(vila.painel.find_children("*", "RichTextLabel", true, false).map(func(l: Node) -> String: return l.text)))
	vila.fechar_painel()
	partida.incendios["casa:7"].mortos = ["alguém"]
	conferir("o luto passa na frente", Fogo.fase(partida, "Neves", Fogo.de_quem(partida, "Neves")) == "luto")
	partida.dia = 60
	conferir("um mês depois ninguém mais fala disso", Fogo.de_quem(partida, "Rita").is_empty())
	Fogo.esquecer_os_velhos(partida)
	conferir("e o registro só fica enquanto a obra dura", partida.incendios.keys() == ["casa:7"])


func ainda_funciona_depois_de_guardar() -> void:
	partida.guardar()
	partida.incendios = {}
	partida.carregar()
	conferir("a causa e os mortos vão para o arquivo", partida.incendios.has("casa:7") and partida.incendios["casa:7"].causa == "gato")
