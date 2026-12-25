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
var quem_chama := ""  # o morador que chama, e que por isso não vai para casa cedo


func _ready() -> void:
	add_child(palco)


func comecar(dona: Node3D) -> void:
	vila = dona
	historia = JSON.parse_string(FileAccess.get_file_as_string("res://textos/historia.json"))
	if Partida.data == Calendario.SEM_DATA:
		Partida.data = Calendario.recontar(historia.cenas, Partida.marcas, Partida.dia)
	cena = Historia.proxima(historia.cenas, Partida)
	if cena.is_empty():
		return
	# Entre um capítulo e outro passam meses ou anos: a folhinha pula, mas nunca volta.
	if cena.has("data"):
		Partida.data = maxi(Partida.data, Calendario.ler(cena.data))
	if cena.quando == "rua":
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
	return Partida.marcas + [Historia.humor(Partida.honra, Partida.fama), heranca]


# --- Montar ------------------------------------------------------------------

func montar() -> void:
	palco.global_position = LUGARES[cena.lugar]
	palco.rotation.y = GIROS.get(cena.lugar, 0.0)
	armados.clear()
	atores.clear()
	fichas.clear()
	heranca = Historia.heranca(Partida.consultas, Partida.dado.randf())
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
		palco.add_child(sinal())


# O corpo vem da ficha da pessoa. Da cena vem só a roupa daquele dia.
# "numero" é a ordem na cena: separa um soldado do outro.
func vestido(ficha: Dictionary, onde: String, numero: int) -> Node3D:
	var ator := Pessoa.instantiate()
	var roupa := {}
	for campo: String in ficha.get("veste", {}):
		if campo not in ["cor_pele", "usa_veu"]:
			roupa[campo] = ficha.veste[campo]
	Aparencia.vestir(ator, Aparencia.na_cena(onde, ficha.nome), roupa, numero)
	return ator


# O ponto de exclamação de quem tem algo a dizer.
func sinal() -> Label3D:
	var novo := Label3D.new()
	novo.name = "Sinal"
	novo.text = "!"
	novo.font_size = 160
	novo.outline_size = 30
	novo.modulate = Color("ffd76a")
	novo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	novo.pixel_size = 0.006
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
	convite.add_child(sinal())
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
	Partida.feito_hoje.append("tarde")
	convidar()  # apaga o convite
	await tocar()
	cena = da_noite
	Partida.ultima_cena = ultima
	vila.andar_o_dia(true)
	await vila.escurecer(0.0)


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
	if palco.has_node("Sinal"):
		palco.get_node("Sinal").hide()
	jogador.velocity = Vector3.ZERO
	jogador.collision_mask = 1  # em cena, o roteiro diz onde cada um fica, e ninguém empurra ninguém
	var lugar := lugar_do_medico()
	Figurino.arrumar(jogador.boneco, GuardaRoupa.para_a_cena(Partida.aparencia, cena.id))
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
	await falas(cena.passos)
	var resultado := await escolher()
	await falas(resultado.passos)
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
	Partida.viver(cena, resultado)
	for recado: Dictionary in Historia.filtrar(cena.get("recados", []), lembrancas()):
		Partida.recados.append(recado.texto.format({"protegidos": Partida.protegidos, "faltam": Historia.precisa_proteger() - Partida.protegidos}))
	for ator in atores.values():
		vila.gestos.calar(ator)
	if cena.has("depois") and not resultado.get("sem_depois", false):
		vila.fechar_painel()
		vila.forro.parar()  # os pares correm, e a praça fica para as balas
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
	jogador.set_physics_process(true)
	for perna: String in ["%PernaE", "%PernaD"]:
		jogador.boneco.get_node(perna).rotation.x = 0.0
	vila.forro.parar()
	palco.queue_free()
	palco = Node3D.new()
	add_child(palco)
	var era_de_dia: bool = cena.quando == "rua"
	cena = Historia.emenda(historia.cenas, Partida.marcas, cena.id)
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
	if convite:
		convite.visible = not escondida
	vila.pacientes.visible = not escondida and Partida.tem_paciente()
	if not escondida:
		for morador in vila.get_node("Moradores").get_children():
			morador.visible = morador.name != "Inacia" or Partida.dia > 1
		vila.moradas.recolher()


func falas(passos: Array) -> void:
	for passo: Dictionary in Historia.filtrar(passos, lembrancas()):
		var texto: String = passo.fala
		if passo.has("caderno"):
			var frases := Historia.anotadas(historia.tardes, Partida.marcas)
			if frases.is_empty():
				continue  # quem nunca parou para conversar não deixou nada escrito
			texto = texto.format({"caderno": frases.pick_random()})
		var ficha: Dictionary = fichas.get(passo.quem, passo if passo.has("nome") else {"nome": "Bento"})
		var ator: Node3D = atores.get(passo.quem, vila.jogador.boneco)
		if passo.has("gesto"):
			vila.painel.hide()
			filmar({"quem": "", "plano": "geral"}, 0.5)
			await gesticular(passo.gesto)
		if passo.has("armas"):
			for alguem in armados:
				apontar(alguem, passo.armas == "sobem", 0.35)
		if passo.has("plano") or ator != vila.jogador.boneco:
			filmar(passo, 0.6)
		if passo.has("som"):
			Som.tocar(passo.som)
		if passo.has("cai"):
			tombar(atores[passo.cai])
		if passo.has("sentar"):
			levantar(atores[passo.sentar])
		if not ator.posando and ator != vila.jogador.boneco:
			vila.gestos.falar(ator)
		Som.falar(ficha.nome, texto)
		var opcoes: Array[Dictionary] = [{"texto": historia.seguir, "acao": avancou.emit}]
		vila.painel.mostrar(ficha.nome, texto, opcoes)
		await avancou
		if ator != vila.jogador.boneco:
			vila.gestos.calar(ator)
	Som.calar()


func escolher() -> Dictionary:
	var escolhida := {}
	var opcoes: Array[Dictionary] = []
	for escolha: Dictionary in Historia.filtrar(cena.escolhas, lembrancas()):
		var texto: String = escolha.texto
		if escolha.has("convencer"):
			texto += "     (%s: %d%%)" % ["medicina" if escolha.convencer is String else "convencer", Partida.chance_na_cena(escolha.convencer)]
		var pode: bool = Partida.dinheiro >= int(escolha.get("custo", 0)) and (Partida.tem_tonico() or not escolha.get("precisa_garrafa", false))
		opcoes.append({"texto": texto, "ativa": pode, "acao": func() -> void:
			escolhida.merge(escolha)
			avancou.emit()})
	filmar({"quem": "", "plano": "geral"}, 1.0)
	vila.painel.mostrar(cena.titulo, "" if opcoes.size() in [1, 4] else cena.get("pergunta", historia.pergunta), opcoes)
	await avancou
	if escolhida.has("convencer") and not Partida.tentar(escolhida.convencer):
		return escolhida.falha
	return escolhida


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
	vila.gestos.camera.v_offset = -0.15 * de.distance_to(alvo)
	vila.gestos.filmar(fim, 0.0, tempo)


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
