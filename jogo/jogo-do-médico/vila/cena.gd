extends Node3D
# Conta a história: monta o elenco, move a câmera, mostra as falas e guarda a escolha.

const Historia = preload("res://regras/historia.gd")
const Calendario = preload("res://regras/calendario.gd")
const Pessoa = preload("res://vila/pessoa.tscn")
const Cavalo = preload("res://vila/cavalo.gd")
const Materiais = preload("res://vila/materiais.gd")
const Cenario = preload("res://vila/cenario.gd")
const Aparencia = preload("res://vila/aparencia.gd")
const GuardaRoupa = preload("res://regras/guarda_roupa.gd")
const Figurino = preload("res://vila/figurino.gd")
const Letreiro = preload("res://vila/letreiro.gd")
const Luta = preload("res://vila/luta.gd")
const LUGARES := {
	"praca": Vector3(0, 0, 6),
	"entrada": Vector3(-14, 0, -36),
	"igreja": Vector3(0, 0, -21.5),
	"estrada": Vector3(0, 0, 30),
	"acampamento": Vector3(22, 0, 82),
	"venda": Vector3(13, 0, 32),
	"olaria": Vector3(-14, 0, 31),
	"porta": Vector3(1.2, 0, -8),
	"dentro": Vector3(80, 0, 45),
}
# O palco da porta gira um quarto de volta, para a plateia olhar para o consultório.
const GIROS := {"porta": -PI / 2}
const LUGAR_DO_MEDICO := Vector3(-3.0, 0, 1.7)
const RESPIRO := 0.5  # segundos de silêncio entre uma fala e outra
const LETRAS_POR_SEGUNDO := 15.0  # para as falas sem gravação, que duram o tempo de ler
const DERIVA := 0.05  # metros por segundo que a câmera chega perto de quem fala
const PASSO_DE_CENA := 1.25  # metros por segundo de quem entra andando

signal terminou
signal avancou

var vila: Node3D
var historia: Dictionary
var cena: Dictionary
var atores := {}  # o nome de cada um e o boneco dele
var fichas := {}
var palco := Node3D.new()  # tudo o que é só desta cena
var tocando := false
var heranca := ""  # como Inácia vai atender no epílogo
var armados: Array[Node3D] = []
var conversa := {}  # a de hoje, no fim da tarde
var convite: Node3D  # o ponto de onde chamam para ela
var falta := 0.0  # segundos até a fala que está na tela passar sozinha
var plano_atual := ""  # quem a câmera mostra agora
var roteiro: Tween  # a fila de movimentos entre duas falas
var lendo := false  # há uma fala na tela, e ela pode ser passada
var da_mesa := {}  # numa cena em grupo, o que foi decidido: fica aqui mesmo que a conexão caia
var linha := 0  # numa cena em grupo, quantas falas este aparelho já passou
var quem_chama := ""  # o morador que chama, e que por isso não vai para casa cedo


func _ready() -> void:
	add_child(palco)


# Uma fala passa sozinha quando a voz acaba. Enquanto isso, a câmera chega perto bem devagar.
func _process(delta: float) -> void:
	if falta <= 0.0:
		return
	falta -= delta
	vila.gestos.camera.translate_object_local(Vector3(0, 0, -DERIVA * delta))
	if falta <= 0.0:
		avancou.emit()


# E, Enter, clique ou toque adiantam a fala, ou o movimento que está passando.
func _input(evento: InputEvent) -> void:
	var em_movimento: bool = roteiro != null and roteiro.is_running()
	if falta <= 0.0 and not em_movimento:
		return
	var clicou: bool = evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT
	if not (clicou or evento.is_action_pressed("falar") or evento.is_action_pressed("ui_accept")):
		return
	get_viewport().set_input_as_handled()
	if em_movimento:
		roteiro.custom_step(60.0)  # finge que passou um minuto: tudo termina no lugar certo
	else:
		falta = 0.0
		avancou.emit()


func comecar(dona: Node3D) -> void:
	vila = dona
	historia = JSON.parse_string(FileAccess.get_file_as_string("res://textos/historia.json"))
	if Partida.data == Calendario.SEM_DATA and not Partida.e_visita():
		Partida.data = Calendario.recontar(historia.cenas, Partida.marcas, Partida.dia)
	cena = Historia.proxima(historia.cenas, Partida)
	if cena.is_empty():
		return
	# Entre um capítulo e outro passam meses ou anos: a folhinha pula, mas nunca volta.
	if cena.has("data") and not Partida.e_visita():  # o calendário é do dono da vila: rede/junta.gd
		Partida.data = maxi(Partida.data, Calendario.ler(cena.data))
	if cena.quando == "rua":
		if not Partida.e_visita():
			Partida.ano = maxi(Partida.ano, int(cena.get("ano", 0)))
		montar()


func espera_na_rua() -> bool:
	return cena and cena.quando == "rua" and not tocando


func espera_a_noite() -> bool:
	return cena and cena.quando == "noite"


# O que aconteceu e o humor de hoje: é disto que um "se" pode depender.
func vale(parte: Dictionary) -> bool:
	return Historia.vale(parte, lembrancas())


func lembrancas() -> Array:
	if not em_grupo().is_empty():
		return em_grupo().lembrancas  # as de quem chamou: todos veem a mesma cena
	return Partida.marcas + [Historia.humor(Partida.honra, Partida.fama), heranca]


# --- Montar ------------------------------------------------------------------

func montar() -> void:
	palco.global_position = LUGARES[cena.lugar]
	palco.rotation.y = GIROS.get(cena.lugar, 0.0)
	armados.clear()
	atores.clear()
	fichas.clear()
	heranca = em_grupo().get("heranca", "") if not em_grupo().is_empty() else Historia.heranca(Partida.consultas, Partida.dado.randf())
	var cenario := Cenario.new(vila.get_node("Mapa"), palco)
	for objeto: Dictionary in cena.objetos:
		var onde := Vector3(objeto.x, objeto.get("y", 0.0), objeto.z)
		if vale(objeto) and not cenario.por(objeto.tipo, onde, objeto):
			por(objeto.tipo, onde)
	for ficha: Dictionary in Historia.filtrar(cena.elenco, lembrancas()):
		var ator := vestido(ficha, cena.id, atores.size())
		palco.add_child(ator)
		if ficha.has("como"):
			# Quem já mora na vila some da rua enquanto está aqui.
			vila.get_node("Moradores").get_node(ficha.como).visible = false
		ator.position = Vector3(ficha.x, ficha.get("y", 0.0), ficha.z)
		if ficha.has("deitado"):
			# Deitar é girar um quarto de volta: a cabeça vai para o fundo da cena.
			ator.posando = true
			ator.rotation.x = -PI / 2
			ator.position += Vector3(0, float(ficha.deitado) + 0.12, 0.85 * ator.scale.x)
		else:
			ator.rotation_degrees.y = ficha.get("giro", 0.0)
		if ficha.get("sentado", false):
			sentar(ator)
		if ficha.get("sem_sombra", false):  # o povo do fundo: cada sombra é a pessoa desenhada outra vez
			for parte: MeshInstance3D in ator.find_children("*", "MeshInstance3D", true, false):
				parte.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if ficha.has("arma"):
			armar(ator, ficha.arma)
		if cena.quando == "rua":
			ator.ficar_na_rua()
		atores[ficha.id] = ator
		fichas[ficha.id] = ficha
	if cena.quando == "rua":
		palco.add_child(sinal(quem_abre(cena)))


# O corpo vem da ficha da pessoa. Da cena vem só a roupa daquele dia.
# "numero" é a ordem na cena: separa um soldado do outro.
func vestido(ficha: Dictionary, onde: String, numero: int) -> Node3D:
	var ator := Pessoa.instantiate()
	var roupa := {}
	for campo: String in ficha.get("veste", {}):
		if campo not in ["cor_pele", "usa_veu"]:
			roupa[campo] = ficha.veste[campo]
	var nome: String = Aparencia.na_cena(onde, ficha.nome)
	if nome.begins_with("Bento,") and Partida.e_ela():
		nome = nome.replace("Bento", "Teresa")  # a criança do sonho é quem está jogando
	Aparencia.vestir(ator, nome, roupa, numero)
	return ator


# Quem chama para a cena da história: o primeiro a aparecer no elenco de hoje.
func quem_abre(qual: Dictionary) -> String:
	return Historia.filtrar(qual.elenco, lembrancas()).front().nome


func letra() -> String:
	return Letreiro.inicial(quem_abre(cena))


# A inicial de quem tem algo a dizer, em dourado: é a história principal.
func sinal(quem: String) -> Node3D:
	var novo := Letreiro.criar(quem, Letreiro.HISTORIA, true)
	novo.position.y = 3.0
	return novo


func por(tipo: String, lugar: Vector3) -> void:
	var madeira := Materiais.madeira(Color("5a3f2a"))
	match tipo:
		"caixao":
			vila.get_node("Mapa").bloco(Vector3(0.75, 0.12, 2.1), lugar + Vector3(0, 0.55, 0), madeira, false, palco)
			for x: float in [-0.36, 0.36]:
				vila.get_node("Mapa").bloco(Vector3(0.05, 0.3, 2.1), lugar + Vector3(x, 0.72, 0), madeira, false, palco)
			for z: float in [-0.8, 0.8]:
				vila.get_node("Mapa").bloco(Vector3(0.8, 0.5, 0.08), lugar + Vector3(0, 0.25, z), madeira, false, palco)
		"esteira":
			vila.get_node("Mapa").bloco(Vector3(0.95, 0.06, 2.1), lugar + Vector3(0, 0.05, 0), Materiais.pano(Color("b8975a")), false, palco)
		"trouxa":
			var pano := SphereMesh.new()
			pano.radius = 0.24
			pano.height = 0.36
			forma(pano, Materiais.pano(Color("b9a27a")), lugar + Vector3(0, 0.17, 0))
		"gaiola":
			for i in 10:
				var angulo := TAU * i / 10
				var vareta := vila.get_node("Mapa").bloco(Vector3(0.012, 0.3, 0.012), lugar + Vector3(cos(angulo) * 0.13, 0.17, sin(angulo) * 0.13), madeira, false, palco) as MeshInstance3D
				vareta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			for y: float in [0.02, 0.33]:
				var fundo := CylinderMesh.new()
				fundo.top_radius = 0.15 if y < 0.1 else 0.04
				fundo.bottom_radius = 0.15
				fundo.height = 0.03 if y < 0.1 else 0.1
				forma(fundo, madeira, lugar + Vector3(0, y, 0))
		"casa":
			var casa := preload("res://vila/casa.tscn").instantiate()
			casa.cor_parede = Color("e3c069")
			casa.cor_detalhe = Color("2f5d50")
			palco.add_child(casa)
			casa.position = lugar
		"pipa":
			var papel := BoxMesh.new()
			papel.size = Vector3(0.5, 0.5, 0.012)
			var pipa := forma(papel, Materiais.pano(Color("c8323a")), lugar)
			pipa.rotation = Vector3(-0.5, 0.2, PI / 4)
			for i in 6:
				var laco := forma(papel, Materiais.pano(Color("f0d060")), lugar + Vector3(0.08 * sin(i * 2.0), -0.36 - 0.03 * i, 0.4 + 0.13 * i))
				laco.scale = Vector3(0.16, 0.12, 1)
		"grade":
			for i in 11:
				vila.get_node("Mapa").bloco(Vector3(0.05, 2.3, 0.05), lugar + Vector3(-1.5 + 0.3 * i, 1.15, 0), Materiais.madeira(Color("38322e")), false, palco)
			for y: float in [0.1, 1.2, 2.3]:
				vila.get_node("Mapa").bloco(Vector3(3.1, 0.07, 0.07), lugar + Vector3(0, y, 0), Materiais.madeira(Color("38322e")), false, palco)
		"urna":
			vila.get_node("Mapa").bloco(Vector3(0.6, 0.7, 0.5), lugar + Vector3(0, 0.35, 0), madeira, false, palco)
			vila.get_node("Mapa").bloco(Vector3(0.4, 0.32, 0.32), lugar + Vector3(0, 0.86, 0), Materiais.madeira(Color("a8743c")), false, palco)
			vila.get_node("Mapa").bloco(Vector3(0.2, 0.01, 0.03), lugar + Vector3(0, 1.025, 0), Materiais.cal(Color("1c1512")), false, palco)
		"fogueira":
			vila.fogueira(palco, lugar)
		"bode":
			var bode := Cavalo.bode(Color("d8cfc0"))
			bode.position = lugar
			bode.rotation.y = 0.5
			palco.add_child(bode)


func forma(malha: Mesh, material: Material, lugar: Vector3) -> MeshInstance3D:
	var nova := MeshInstance3D.new()
	nova.mesh = malha
	nova.material_override = material
	nova.position = lugar
	palco.add_child(nova)
	return nova


# --- Fim de tarde ------------------------------------------------------------

# Depois do último doente, alguém pode querer conversar. Ninguém é obrigado a ir.
func convidar() -> void:
	if convite:
		convite.free()
		convite = null
	quem_chama = ""
	conversa = {} if espera_na_rua() else Historia.tarde(historia.tardes, Partida)
	if conversa.is_empty():
		return
	convite = Node3D.new()
	add_child(convite)
	convite.add_child(sinal(quem_abre(conversa)))
	var quem: Dictionary = Historia.filtrar(conversa.elenco, lembrancas()).front()
	if quem.has("como"):  # quem mora na vila chama de onde já está
		quem_chama = quem.como
		convite.global_position = vila.get_node("Moradores").get_node(quem.como).global_position
	else:
		convite.global_position = Vector3(conversa.onde[0], 0, conversa.onde[1])
		var alguem := vestido(quem, conversa.id, 0)
		convite.add_child(alguem)
		alguem.ficar_na_rua()


# A mesma cena de sempre, com a história do dia guardada para depois.
func conversar() -> void:
	var da_noite := cena
	var ultima: int = Partida.ultima_cena
	cena = conversa
	if not "tarde" in Partida.feito_hoje:
		Partida.feito_hoje.append("tarde")
	convidar()  # apaga o convite
	await tocar()
	cena = da_noite
	Partida.ultima_cena = ultima
	vila.andar_o_dia(true)
	await vila.escurecer(0.0)


# --- Em grupo ----------------------------------------------------------------

# A cena em grupo de que este doutor participa agora, ou vazio: rede/cenas.gd.
func em_grupo() -> Dictionary:
	return get_node("/root/Rede").cenas.plano


# "tipo" é "rua", "tarde" ou "noite". Sozinho, a cena começa. Com mais alguém na vila, os outros são chamados antes,
# e a cena passa a ser de quem aceitar.
func ir(tipo: String) -> void:
	if not Partida.em_companhia():
		if tipo == "tarde":
			await conversar()
		else:
			await tocar()
		return
	var qual: Dictionary = conversa if tipo == "tarde" else cena
	var mesa: Node = get_node("/root/Rede").cenas
	if tipo == "noite":
		heranca = Historia.heranca(Partida.consultas, Partida.dado.randf())
	vila.conversando = true
	vila.jogador.ativo = false
	vila.noticias.text = mesa.textos.chamando
	var vai: bool = await mesa.chamar(tipo, qual.id, lembrancas(), heranca)
	while vai and not tocando and not mesa.proximo.is_empty():
		await get_tree().process_frame
	if vai:
		if tocando:
			await terminou
		return
	vila.conversando = false
	vila.jogador.ativo = true
	vila.noticias.text = mesa.textos.ocupada
	if tipo == "noite":  # há uma cena dos outros no meio: a noite espera por ela
		await get_tree().create_timer(2.0).timeout


# A mesma cena em todos os aparelhos do grupo. Quem chama é rede/cenas.gd.
func tocar_junto(plano: Dictionary) -> void:
	var qual: Dictionary = get_node("/root/Rede").cenas.cena_de(plano.id)
	linha = 0
	da_mesa = {}
	if vila.jogador.cavalo:
		vila.jogador.apear()
	if plano.tipo == "tarde":
		conversa = qual
		await conversar()
		return
	if qual.quando == "rua":  # monta de novo, com as lembranças de quem chamou
		limpar_o_palco()
		cena = qual
		montar()
	cena = qual
	await tocar()


func limpar_o_palco() -> void:
	palco.queue_free()
	palco = Node3D.new()
	add_child(palco)


# A cena que está à espera na rua já aconteceu, com os outros? Então o lugar dela fica vazio.
func conferir_se_passou() -> void:
	if tocando:
		return
	if cena and "cena_" + String(cena.id) in Partida.marcas:
		var era_na_rua: bool = cena.quando == "rua"
		cena = Historia.emenda(historia.cenas, Partida.marcas, cena.id)
		if era_na_rua:
			limpar_o_palco()
			vila.andar_o_dia(true)
	elif conversa and "cena_" + String(conversa.id) in Partida.marcas:
		convidar()


# Ninguém fica em cima de ninguém: o segundo e o terceiro ficam ao lado do primeiro, e o quarto atrás.
func ao_lado(lugar: Vector3) -> Vector3:
	var qual: int = em_grupo().gente.find(multiplayer.get_unique_id()) if not em_grupo().is_empty() else 0
	if qual <= 0:
		return lugar
	var frente := Vector3(-lugar.x, 0, -lugar.z).normalized()
	var lado := frente.cross(Vector3.UP)
	return lugar + [Vector3.ZERO, lado * 0.95, lado * -0.95, frente * -0.9][mini(qual, 3)]


# A fala passa quando a voz acaba ou alguém aperta. Em grupo, ela espera os outros, e quem ficou para trás alcança.
func passar_a_fala() -> void:
	var mesa: Node = get_node("/root/Rede").cenas
	var minha := linha
	linha += 1
	if not em_grupo().is_empty() and mesa.cursor > minha:
		return
	lendo = true
	await avancou
	lendo = false
	falta = 0.0
	if em_grupo().is_empty() or mesa.cursor > minha:
		return
	mesa.passei.rpc_id(1, minha)
	vila.painel.ajudar(mesa.textos.esperando_os_outros)
	while mesa.em_grupo() and mesa.cursor <= minha:
		await get_tree().process_frame


# Cada um escolhe, e todos veem a escolha de todos. Dá para mudar de ideia até a mesa fechar.
func escolher_junto(escolhas: Array) -> Dictionary:
	var mesa: Node = get_node("/root/Rede").cenas
	var visto := -1
	var prefere: Dictionary = mesa.quem_prefere(cena, lembrancas())
	while mesa.em_grupo() and mesa.decisao.is_empty():
		if visto != mesa.novidade:
			visto = mesa.novidade
			mostrar_os_votos(escolhas, mesa, prefere)
		await get_tree().process_frame
	if mesa.decisao.is_empty():  # a conexão caiu antes da decisão: a escolha volta a ser de um só
		return {}
	var fim: Dictionary = mesa.decisao
	da_mesa = {"apoiou": mesa.eu() in fim.apoiaram, "falou": mesa.eu() == fim.fala, "entre": fim.apoiaram.size()}
	var escolhida: Dictionary = cena.escolhas[fim.escolha]
	var texto: String = mesa.textos.decidiram.format({"escolha": escolhida.texto})
	if escolhida.has("convencer"):
		if fim.fala == mesa.eu():
			Partida.praticar("medicina" if escolhida.convencer is String else "oratoria", Partida.PONTOS_POR_USO)
		texto += "\n" + mesa.textos.falou_por_todos.format({"nome": mesa.nome_de(fim.fala), "chance": int(fim.chance)})
	vila.painel.mostrar(cena.titulo, texto, [] as Array[Dictionary])
	await get_tree().create_timer(2.5, false).timeout
	return escolhida if fim.deu else escolhida.falha


func mostrar_os_votos(escolhas: Array, mesa: Node, prefere: Dictionary) -> void:
	var opcoes: Array[Dictionary] = []
	var foco := 0
	for escolha: Dictionary in escolhas:
		var numero: int = cena.escolhas.find(escolha)
		var nomes: Array = mesa.votos.keys().filter(func(quem: int) -> bool: return mesa.votos[quem] == numero).map(mesa.nome_de)
		var opcao := opcao_de(escolha)
		if mesa.votos.get(mesa.eu()) == numero:
			foco = opcoes.size()
		if not nomes.is_empty():
			opcao.texto += "     [" + ", ".join(nomes) + "]"
		opcao.acao = func() -> void: mesa.votar.rpc_id(1, numero, Partida.chance_na_cena(escolha.convencer) if escolha.has("convencer") else 0)
		opcoes.append(opcao)
	var texto: String = mesa.textos.combinem
	if prefere.doutor != 0:
		texto += " " + mesa.textos.prefere.format({"quem": prefere.quem, "nome": mesa.nome_de(prefere.doutor)})
	# Com uma resposta só não há o que combinar, e com quatro ou mais a explicação não cabe.
	vila.painel.mostrar(cena.titulo, texto if opcoes.size() in [2, 3] else "", opcoes, 1, foco)


# --- Tocar -------------------------------------------------------------------

# Do cartão com o título até a escolha. Quem chama usa await.
func tocar() -> void:
	tocando = true
	var jogador: CharacterBody3D = vila.jogador
	var de_onde := jogador.global_position
	vila.abrir_painel()
	await vila.escurecer(1.0)
	vila.festa.desarmar()
	vila.forro.parar()  # o forró de hoje pode estar no mesmo lugar, ou em outra cidade
	vila.legenda.text = ""
	if cena.quando == "noite":
		if not Partida.e_visita():
			Partida.ano = maxi(Partida.ano, int(cena.get("ano", 0)))
		montar()
	esconder_a_rua(true)
	if cena.quando == "noite" or cena.get("tempo", "") == "sangue":
		# De noite, uma luz fraca do lado da plateia, como a ribalta de um teatro.
		var ribalta := OmniLight3D.new()
		ribalta.light_color = Color("ffd9a8")
		ribalta.light_energy = 0.9
		ribalta.omni_range = 9.0
		ribalta.position = centro() + Vector3(-1.2, 1.6, float(cena.get("longe", 5.2)) - 1.0)
		palco.add_child(ribalta)
	# Quem ainda vai chegar sai da vista com a tela preta.
	for passo: Dictionary in Historia.filtrar(cena.passos, lembrancas()):
		for id: String in passo.get("entram", {}):
			if atores.has(id):
				atores[id].hide()
	if palco.has_node("Sinal"):
		palco.get_node("Sinal").hide()
	jogador.velocity = Vector3.ZERO
	jogador.collision_mask = 1  # em cena, o roteiro diz onde cada um fica, e ninguém empurra ninguém
	var lugar := ao_lado(lugar_do_medico())
	Figurino.arrumar(jogador.boneco, GuardaRoupa.para_a_cena(GuardaRoupa.de_rua(Partida), cena.id))
	jogador.global_position = palco.global_transform * lugar
	jogador.boneco.rotation.y = atan2(-lugar.x, -lugar.z) + palco.rotation.y
	jogador.boneco.visible = not cena.get("sem_medico", false)
	if lugar.y > 0:
		# No telhado, a física empurraria Bento para fora da telha: ela descansa.
		jogador.set_physics_process(false)
	if cena.get("medico_sentado", false):
		sentar(jogador.boneco)
		jogador.boneco.rotation.y = 0.0
	vila.ceu.marcar(cena.hora, cena.get("tempo", vila.tempo_de_hoje()), true)
	Som.musica(Som.musicas.cenas[cena.id])
	if cena.get("forro", false):
		vila.forro.comecar(palco.global_position + Vector3(0, 0, -4.5))
	vila.painel.deitar(true)
	filmar({"quem": "", "plano": "geral"}, 0.0)
	await vila.cartao(cena.capitulo, cena.titulo, cena.get("epigrafe", ""), 2.6 if cena.has("epigrafe") else 1.6)
	await vila.escurecer(0.0)
	plano_atual = ""
	await falas(cena.passos)
	if cena.has("filme"):
		vila.painel.hide()
		await vila.tiroteio.filme.comeco(palco.global_position)
	var resultado := await escolher()
	if cena.has("filme"):
		vila.tiroteio.filme.levantar_bento()
	await falas(resultado.passos)
	if resultado.has("filme"):
		vila.painel.hide()
		await vila.tiroteio.filme.escondido()
	vila.painel.hide()
	if resultado.has("final"):
		await vila.escurecer(1.0)
		# Dois nomes: um pelo que você fez dentro da casa, outro pelo que fez na porta.
		var dentro: String = historia.casa.keys().filter(func(marca: String) -> bool: return marca in Partida.marcas).front()
		var segundos: float = Som.falar_em_fila("Narrador", [historia.casa[dentro].texto, resultado.epilogo[dentro]])
		await vila.cartao(historia.casa[dentro].nome + ", " + resultado.final, historia.casa[dentro].texto + "\n\n" + resultado.epilogo[dentro], "", maxf(11.0, segundos))
		if "cravina_nome" in Partida.marcas:
			await vila.cartao("", resultado.romance, "", maxf(5.0, Som.falar("Narrador", resultado.romance)))
	if resultado.get("ultima", false):
		await despedida()
	var mesa: Node = get_node("/root/Rede").cenas
	if da_mesa.is_empty():
		Partida.viver(cena, resultado)
		for recado: Dictionary in Historia.filtrar(cena.get("recados", []), lembrancas()):
			Partida.recados.append(recado.texto.format({"protegidos": Partida.protegidos, "faltam": Historia.precisa_proteger() - Partida.protegidos}))
	else:  # a parte da vila quem escreve é a mesa, no aparelho do dono
		Partida.viver_em_mim(resultado, da_mesa.apoiou, da_mesa.falou, da_mesa.entre)
		da_mesa = {}
	for ator in atores.values():
		vila.gestos.calar(ator)
	if cena.has("depois") and not resultado.get("sem_depois", false):
		vila.fechar_painel()
		if not vila.forro.debandada:
			vila.forro.parar()  # a praça fica para as balas
		vila.painel.deitar(false)
		await vila.tiroteio.comecar(palco.global_position)
		vila.abrir_painel()
	await vila.escurecer(1.0)
	vila.painel.deitar(false)
	vila.gestos.camera.v_offset = 0.0
	jogador.boneco.show()
	vila.bau.arrumar()
	jogador.boneco.posando = false
	jogador.boneco.agachado = 0.0
	jogador.boneco.curvatura = 0.0
	jogador.boneco.position.y = 0.0
	jogador.boneco.get_node("%Pescoco").rotation.y = 0.0
	jogador.set_physics_process(true)
	for perna: String in ["%PernaE", "%PernaD"]:
		jogador.boneco.get_node(perna).rotation.x = 0.0
	vila.forro.parar()
	vila.tiroteio.desmontar()
	palco.queue_free()
	palco = Node3D.new()
	add_child(palco)
	var era_de_dia: bool = cena.quando == "rua"
	if not em_grupo().is_empty():
		mesa.terminar()
	# Na vila de outro, quem emenda uma cena na outra é o dono dela.
	cena = {} if Partida.e_visita() else Historia.emenda(historia.cenas, Partida.marcas, cena.id)
	tocando = false
	esconder_a_rua(false)
	jogador.global_position = de_onde
	jogador.collision_mask = 5
	if era_de_dia:
		vila.andar_o_dia(true)  # o relógio volta para a hora do expediente
	vila.fechar_painel()
	terminou.emit()
	if era_de_dia:
		await vila.escurecer(0.0)  # de noite a tela fica preta, porque quem vem depois é o sono


# O que ficou de cada escolha, sete linhas por cartão, ao som da chuva.
func despedida() -> void:
	await vila.escurecer(1.0)
	Som.musica("")
	Som.fundo("ambiente_chuva")
	var lembrados: Array = historia.epilogos.keys().filter(func(marca: String) -> bool: return marca in Partida.marcas or marca == Partida.Reputacao.mao(Partida.acertos, Partida.tratados))
	var linhas: Array = lembrados.map(func(marca: String) -> String: return historia.epilogos[marca])
	for i in range(0, linhas.size(), 7):
		var cartao: Array = linhas.slice(i, i + 7)
		await vila.cartao("", "\n".join(cartao), "", maxf(9.0, Som.falar_em_fila("Narrador", cartao)))
	await vila.cartao("FIM", historia.fim, "", maxf(5.0, Som.falar("Narrador", historia.fim)))


func esconder_a_rua(escondida: bool) -> void:
	for nome: String in ["Gente", "Moradores", "Interface/Minimapa", "Interface/Objetivo", "Interface/Noticias", "Interface/Controles"]:
		var no: Node = vila.get_node(nome)
		no.visible = not escondida
		no.process_mode = PROCESS_MODE_DISABLED if escondida else PROCESS_MODE_INHERIT
	for alguem: Node3D in vila.cultura.pessoas:
		alguem.visible = not escondida
	vila.comercio.recolher(escondida)
	vila.jogos.recolher(escondida)
	vila.vida.esconder(escondida)
	if convite:
		convite.visible = not escondida
	vila.pacientes.visible = not escondida and Partida.tem_paciente()
	if not escondida:
		for morador in vila.get_node("Moradores").get_children():
			morador.visible = true  # quem não devia estar na rua sai na linha de baixo
		vila.moradas.recolher()


func falas(passos: Array) -> void:
	for passo: Dictionary in Historia.filtrar(passos, lembrancas()):
		var texto: String = passo.fala
		if passo.has("caderno"):
			var frases := Historia.anotadas(historia.tardes, Partida.marcas)
			if frases.is_empty():
				continue  # quem nunca parou para conversar não deixou nada escrito
			texto = texto.format({"caderno": frases.pick_random() if em_grupo().is_empty() else frases[hash(em_grupo().id) % frases.size()]})
		var ficha: Dictionary = fichas.get(passo.quem, passo if passo.has("nome") else {"nome": "Bento"})
		var ator: Node3D = atores.get(passo.quem, vila.jogador.boneco)
		if passo.has("gesto"):
			vila.painel.hide()
			mudar_de_plano({"quem": "", "plano": "geral"}, 0.5)
			await gesticular(passo.gesto)
		if passo.has("entram"):
			vila.painel.hide()
			mudar_de_plano({"quem": "", "plano": "geral"}, 0.6)
			await entrar(passo.entram)
		if passo.has("armas"):
			for alguem in armados:
				apontar(alguem, passo.armas == "sobem", 0.35)
		if passo.has("plano") or ator != vila.jogador.boneco:
			mudar_de_plano(passo, 0.6)
		if passo.has("som"):
			Som.tocar(passo.som)
		if passo.has("cai"):
			tombar(atores[passo.cai])
		if passo.has("sentar"):
			levantar(atores[passo.sentar])
		for id: String in passo.get("faz", {}):
			reagir(id, passo.faz[id])
		olhar_para(ator)
		if not ator.posando and ator.luta == 0 and ator != vila.jogador.boneco:
			vila.gestos.falar(ator)
		var segundos: float = Som.falar(ficha.nome, texto)
		var opcoes: Array[Dictionary] = [{"texto": historia.seguir, "acao": avancou.emit}]
		vila.painel.mostrar(ficha.nome, texto, opcoes)
		var sozinha: bool = Preferencias.valores.cenas == "sozinhas"
		legendar(sozinha)
		if sozinha:
			falta = tempo_da_fala(texto, segundos)
		await passar_a_fala()
		if ator != vila.jogador.boneco:
			vila.gestos.calar(ator)
		if passo.has("saem"):
			vila.painel.hide()
			mudar_de_plano({"quem": "", "plano": "geral"}, 0.6)
			await sair(passo.saem)
	legendar(false)
	Som.calar()


# Quanto uma fala fica na tela: o tempo da voz, ou o de ler, se ela não tem gravação.
static func tempo_da_fala(texto: String, voz: float) -> float:
	if voz > 0.0:
		return voz + RESPIRO
	return maxf(1.6, texto.length() / LETRAS_POR_SEGUNDO + RESPIRO)


# Legenda de filme: uma faixa baixa, sem botão. O botão continua lá, escondido, e só a escolha o mostra.
func legendar(sim: bool) -> void:
	vila.painel.anchor_top = 0.76 if sim else 0.62
	vila.painel.get_node("Fundo").color.a = 0.62 if sim else 0.82
	vila.painel.get_node("%Opcoes").visible = not sim


func escolher() -> Dictionary:
	var escolhida := {}
	var opcoes: Array[Dictionary] = []
	var escolhas := Historia.filtrar(cena.escolhas, lembrancas())
	for escolha: Dictionary in escolhas:
		var opcao := opcao_de(escolha)
		opcao.acao = func() -> void:
			escolhida.merge(escolha)
			avancou.emit()
		opcoes.append(opcao)
	mudar_de_plano({"quem": "", "plano": "geral"}, 0.0 if cena.has("filme") else 1.0)
	olhar_para(vila.jogador.boneco)  # todos esperam a resposta
	if Preferencias.valores.cenas == "sozinhas":
		# Quem adiantava as falas ainda está apertando: a escolha espera a mão parar.
		vila.painel.hide()
		await get_tree().create_timer(0.6, false).timeout
	if not em_grupo().is_empty():
		var do_grupo := await escolher_junto(escolhas)
		if not do_grupo.is_empty():
			return do_grupo
	vila.painel.mostrar(cena.titulo, "" if opcoes.size() in [1, 4] else cena.get("pergunta", historia.pergunta), opcoes)
	await avancou
	if escolhida.has("convencer") and not Partida.tentar(escolhida.convencer):
		return escolhida.falha
	return escolhida


# O texto do botão, com a chance quando é preciso convencer, e se o bolso e a mala deixam.
func opcao_de(escolha: Dictionary) -> Dictionary:
	var texto: String = escolha.texto
	if escolha.has("convencer"):
		texto += "     (%s: %d%%)" % ["medicina" if escolha.convencer is String else "convencer", Partida.chance_na_cena(escolha.convencer)]
	return {"texto": texto, "ativa": Partida.dinheiro >= int(escolha.get("custo", 0)) and (Partida.tem_tonico() or not escolha.get("precisa_garrafa", false))}


# Repetir o plano faria a câmera voltar ao começo a cada fala da mesma pessoa.
func mudar_de_plano(passo: Dictionary, tempo: float) -> void:
	var plano: String = passo.get("plano", passo.quem)
	if plano != plano_atual or passo.has("sentar"):
		filmar(passo, tempo)
		plano_atual = plano


# A câmera fica do lado da plateia, como num palco.
func filmar(passo: Dictionary, tempo: float) -> void:
	var plano: String = passo.get("plano", passo.quem)
	var alvo := palco.global_transform * centro()
	var palco_vira := palco.global_basis
	var de := alvo + palco_vira * Vector3(0.6, 1.1, float(cena.get("longe", 5.2)))
	if plano == "medico" or plano == "Bento":
		alvo = vila.jogador.boneco.global_position + Vector3.UP * 1.55
		# O mesmo ângulo de rosto, esteja ele virado para onde estiver.
		var lugar := lugar_do_medico()
		var vira := atan2(-lugar.x, -lugar.z) - atan2(-LUGAR_DO_MEDICO.x, -LUGAR_DO_MEDICO.z)
		de = alvo + palco_vira * Vector3(1.5, 0.1, -1.3).rotated(Vector3.UP, vira)
	elif atores.has(plano):
		var ator: Node3D = atores[plano]
		alvo = ator.get_node("%Pescoco").global_position + ator.global_basis.y.normalized() * 0.12
		de = alvo + palco_vira * (Vector3(0.9, 1.1, 1.3) if absf(ator.rotation.x) > 0.5 else Vector3(0.35, 0.12, 2.0))
	var fim := Transform3D(Basis.IDENTITY, de).looking_at(alvo)
	# A legenda cobre a parte de baixo, então a câmera desce e o assunto sobe na tela.
	var baixo: float = (-0.09 if Preferencias.valores.cenas == "sozinhas" else -0.15) * de.distance_to(alvo)
	if tempo > 0.0:
		create_tween().set_trans(Tween.TRANS_SINE).tween_property(vila.gestos.camera, "v_offset", baixo, tempo)
	else:
		vila.gestos.camera.v_offset = baixo
	vila.gestos.filmar(fim, 0.0, tempo)


# --- Movimento entre as falas --------------------------------------------------

# Quem escuta vira a cabeça para quem fala. Quem fala olha para o médico.
func olhar_para(quem: Node3D) -> void:
	var bento: Node3D = vila.jogador.boneco
	var virar := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	virar.tween_interval(0.01)  # um Tween vazio daria erro
	for ator: Node3D in atores.values() + [bento]:
		if absf(ator.rotation.x) > 0.5 or not ator.visible:
			continue  # deitado, ele olha para o céu
		var alvo: Node3D = quem if ator != quem else (bento if quem != bento else null)
		var graus := 0.0
		if alvo:
			var ate := ator.global_transform.affine_inverse() * alvo.global_position
			var alcance := 20.0 if ator == quem else 40.0  # quem fala não esconde o rosto da câmera
			graus = clampf(rad_to_deg(atan2(ate.x, ate.z)), -alcance, alcance)
		virar.tween_property(ator.get_node("%Pescoco"), "rotation_degrees:y", graus, 0.45)


# "de" e "ate" são pontos do palco. As pernas andam na conta da distância, para o pé não escorregar.
func caminhar(ator: Node3D, de: Vector3, ate: Vector3) -> void:
	var giro := ator.rotation.y
	var metros := de.distance_to(ate)
	var andou := [0.0]
	var passeio := roteiro.parallel()
	passeio.tween_method(func(t: float) -> void:
		ator.position = de.lerp(ate, t)
		ator.rotation.y = atan2(ate.x - de.x, ate.z - de.z)
		var agora := metros * t
		var delta := get_process_delta_time()
		if delta > 0.0 and not ator.posando:
			ator.animar((agora - andou[0]) / delta, delta)
		andou[0] = agora, 0.0, 1.0, metros / PASSO_DE_CENA)
	passeio.finished.connect(func() -> void:
		ator.position = ate
		ator.passo = 0.0
		ator.baixou = 0.0
		for perna: String in ["%PernaE", "%PernaD"]:
			ator.get_node(perna).rotation = Vector3.ZERO
		if not ator.posando:
			ator.get_node("%BracoE").rotation.x = 0.0
			ator.get_node("%BracoD").rotation.x = 0.0
		create_tween().tween_property(ator, "rotation:y", lerp_angle(ator.rotation.y, giro, 1.0), 0.35), CONNECT_ONE_SHOT)


# Cada um vem do ponto escrito na cena até o lugar que tem no elenco.
func entrar(quem: Dictionary) -> void:
	await mover(quem, true)


func sair(quem: Dictionary) -> void:
	await mover(quem, false)
	for id: String in quem:
		if atores.has(id):
			atores[id].hide()


func mover(quem: Dictionary, entrando: bool) -> void:
	var vao: Array = quem.keys().filter(func(id: String) -> bool: return atores.has(id))
	if vao.is_empty():
		return
	roteiro = create_tween()
	roteiro.tween_interval(0.01)
	for id: String in vao:
		var ator: Node3D = atores[id]
		vila.gestos.calar(ator)
		var fora := Vector3(quem[id][0], ator.position.y, quem[id][1])
		ator.show()
		caminhar(ator, fora if entrando else ator.position, ator.position if entrando else fora)
	await roteiro.finished
	roteiro = null


# Um gesto de quem não está falando: um susto, uma festa, um chamado. As poses são as da luta.
func reagir(id: String, pose: String) -> void:
	if not atores.has(id) or atores[id].posando:
		return
	var ator: Node3D = atores[id]
	Luta.reagir(ator, pose, 1.1, "solto")
	Luta.gestos[ator.get_instance_id()].tween_callback(func() -> void: ator.luta = 0)


# O ponto do palco para onde o plano geral olha.
func centro() -> Vector3:
	return Vector3(0, float(cena.get("alto", 1.0)), float(cena.get("fundo", 0.0)))


func lugar_do_medico() -> Vector3:
	if not cena.has("medico"):
		return LUGAR_DO_MEDICO
	return Vector3(cena.medico[0], cena.medico[2] if cena.medico.size() > 2 else 0.0, cena.medico[1])


# Sentado: as pernas vão para a frente e o corpo desce até a telha.
func sentar(quem: Node3D) -> void:
	quem.posando = true
	quem.position.y -= 0.72
	for perna: String in ["%PernaE", "%PernaD"]:
		quem.get_node(perna).rotation.x = -1.35


# Cai de costas: um quarto de volta, como em "deitado". Ele ainda fala dali.
func tombar(quem: Node3D) -> void:
	vila.gestos.calar(quem)
	quem.posando = true
	var queda := create_tween().set_parallel().set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	queda.tween_property(quem, "rotation:x", -PI / 2, 0.55)
	queda.tween_property(quem, "position:y", 0.12, 0.55)


# --- Armas e gestos ----------------------------------------------------------

func armar(ator: Node3D, tipo: String) -> void:
	ator.posando = true
	ator.set_meta("arma", tipo)
	armados.append(ator)
	var peca := MeshInstance3D.new()
	peca.name = "Arma"
	var mao: Node3D = ator.get_node("%CotoveloE")
	match tipo:
		"fuzil":
			peca.mesh = BoxMesh.new()
			peca.mesh.size = Vector3(0.045, 0.06, 1.0)
			peca.material_override = Materiais.madeira(Color("3a2a1e"))
			ator.add_child(peca)
		"foice":
			peca.mesh = BoxMesh.new()
			peca.mesh.size = Vector3(0.035, 0.035, 1.3)
			peca.material_override = Materiais.madeira(Color("6d4a2e"))
			mao.add_child(peca)
			peca.position = Vector3(0, -0.34, 0.25)
			# A lâmina é um pedaço de anel: cinco chapas, cada uma um pouco mais virada.
			for i in 5:
				var chapa := MeshInstance3D.new()
				chapa.mesh = BoxMesh.new()
				chapa.mesh.size = Vector3(0.012, 0.15, 0.06 - 0.008 * i)
				chapa.material_override = Materiais.cal(Color("b8bcc0"))
				peca.add_child(chapa)
				var angulo := 0.38 * i
				chapa.position = Vector3(0, 0.06 + 0.3 * sin(angulo), 0.34 + 0.3 * cos(angulo))
				chapa.rotation.x = -angulo
		"panela":
			var funda := CylinderMesh.new()
			funda.top_radius = 0.15
			funda.bottom_radius = 0.13
			funda.height = 0.12
			peca.mesh = funda
			peca.material_override = Materiais.cal(Color("3c3a3c"))
			mao.add_child(peca)
			peca.position = Vector3(0, -0.36, 0.16)
	apontar(ator, false, 0.0)


func apontar(ator: Node3D, sobe: bool, tempo: float) -> void:
	var gesto := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	var braco_e: Node3D = ator.get_node("%BracoE")
	if ator.get_meta("arma") == "fuzil":
		var arma: Node3D = ator.get_node("Arma")
		gesto.tween_property(braco_e, "rotation_degrees", Vector3(-88 if sobe else -38, 0, 0), tempo)
		gesto.tween_property(ator.get_node("%BracoD"), "rotation_degrees", Vector3(-80, 0, -25) if sobe else Vector3(-42, 0, -25), tempo)
		gesto.tween_property(arma, "position", Vector3(-0.2, 1.38, 0.65) if sobe else Vector3(-0.1, 0.92, 0.42), tempo)
		gesto.tween_property(arma, "rotation:x", 0.0 if sobe else 0.9, tempo)
	else:
		gesto.tween_property(braco_e, "rotation_degrees:x", -125.0 if sobe else -20.0, tempo)


# O que Bento faz com o corpo em cada resposta da última consulta.
func gesticular(qual: String) -> void:
	var gestos: Node3D = vila.gestos
	var boneco: Node3D = vila.jogador.boneco
	boneco.posando = true
	match qual:
		"paleto":
			await gestos.braco(boneco, "E", "peito", 0.5)
			boneco.cor_roupa = Color("d9cfb8")  # a camisa de baixo
			Som.tocar("folhas", null, 0.7)
			await gestos.abaixar(1.0, 0.5)
			var dobrado := BoxMesh.new()
			dobrado.size = Vector3(0.42, 0.09, 0.32)
			forma(dobrado, Materiais.pano(Color("343a46")), lugar_do_medico() + Vector3(0, 0.05, 0.6))
			gestos.braco(boneco, "E", "solto", 0.4)
			await gestos.abaixar(0.0, 0.5)
		"ajoelhar":
			boneco.posando = false
			await vila.jogador.caminhar_ate(palco.global_transform * Vector3(0, 0, 0.3))
			await gestos.virar(boneco, palco.global_transform * Vector3(-0.9, 0, 0.4))
			boneco.posando = true
			gestos.braco(boneco, "E", "estender", 0.4)
			gestos.braco(boneco, "D", "estender", 0.4)
			await gestos.abaixar(1.0, 0.5)
			Som.tocar("vidro")
		"bracos":
			var abre := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
			abre.tween_property(boneco.get_node("%BracoE"), "rotation_degrees", Vector3(-20, 0, 115), 0.9)
			abre.tween_property(boneco.get_node("%BracoD"), "rotation_degrees", Vector3(-20, 0, -115), 0.9)
			await abre.finished


func levantar(ator: Node3D) -> void:
	var susto := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	susto.tween_property(ator, "rotation:x", 0.0, 0.45)
	susto.tween_property(ator, "position", Vector3(ator.position.x, 0.0, 0.55), 0.45)
