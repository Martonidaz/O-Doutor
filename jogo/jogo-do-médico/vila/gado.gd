extends Node3D
# A boiada do coronel e os dois vaqueiros. De manhã atravessam a vila até o açude, à tarde voltam,
# e no caminho falam com quem está na porta. A que horas vão para onde está em regras/gado.gd.
#
# Dimas, o aprendiz, vai na frente. Gonçalo vai atrás, que é onde o boi se perde.

const Gado = preload("res://regras/gado.gd")
const Boi = preload("res://vila/boi.gd")
const Movimento = preload("res://regras/movimento.gd")
const Aparencia = preload("res://vila/aparencia.gd")
const Pessoa = preload("res://vila/pessoa.tscn")

const PELOS := [["8a4a28", "efe6d4"], ["3a2a22", "3a2a22"], ["b07a48", "b07a48"], ["6a3420", "e8dcc6"], ["c9b48e", "8a5a38"]]
# Onde cada um para no açude (x, z, para onde olha), e onde dorme, ao lado do curral.
const NO_ACUDE := [Vector3(-38.4, 0, -4.2), Vector3(-38.2, 0, -7.2), Vector3(-36.6, 0, -9.8), Vector3(-36.0, 0, -5.6), Vector3(-37.2, 0, -12.6)]
const NO_CURRAL := [Vector3(34.8, 0, -7.0), Vector3(33.4, 0, -9.2), Vector3(35.0, 0, -11.4), Vector3(33.4, 0, -13.6), Vector3(35.0, 0, -15.8)]
const GENTE_NO_ACUDE := [Vector3(-35.4, 0, -2.4), Vector3(-34.2, 0, -8.6)]  # Dimas e Gonçalo
const GENTE_NO_CURRAL := [Vector3(34.0, 0, -4.6), Vector3(32.9, 0, -11.4)]
const PRESSA := 1.7  # quantas vezes mais depressa anda quem ficou para trás
const NO_CAMINHO := 1.7  # metros: com alguém a esta distância na frente, a boiada espera
const OUVE := 15.0  # metros: mais longe que isto, a conversa deles não chega
const GRITO := 25.0  # e o aboio vai até aqui: a voz da rua não alcança mais que isto
const PERTO_DE_FALAR := 11.0
const ENTREGA := 7.0
const AMIGO := 12  # afinidade para ganhar leite

var campo: Node3D
var vila: Node3D
var textos: Dictionary
var bois: Array[Node3D] = []
var dimas: Node3D
var goncalo: Node3D
var fila: Array[Node3D] = []  # do primeiro ao último
var frente := 0.0  # metros do curral até quem vai na frente
var fase := ""  # "indo", "bebendo", "voltando" ou "dormindo"
var destino := 0.0  # 0 é o curral, 1 é o açude
var chegou := false
var parada := false
var bezerro: Node3D
var segue := false
var berro := 4.0  # segundos até o próximo
var aboio := 6.0
var ja_falaram: Array[String] = []
var falando := false


func comecar(dono: Node3D) -> void:
	campo = dono
	vila = dono.vila
	textos = dono.textos.gado
	for i in Gado.BOIS:
		var boi := Boi.novo(Color(PELOS[i][0]), Color(PELOS[i][1]))
		add_child(boi)
		bois.append(boi)
	dimas = pessoa("Dimas")
	goncalo = pessoa("Gonçalo")
	mudar_de_fase(true)
	if Gado.acaso(Partida) == "bezerro":
		bezerro = Boi.novo(Color(PELOS[0][0]), Color(PELOS[0][1]))
		bezerro.scale = Vector3.ONE * 0.56
		add_child(bezerro)
		bezerro.position = Gado.sumidouro(Partida.dia)


func pessoa(nome: String) -> Node3D:
	var boneco := Pessoa.instantiate()
	Aparencia.vestir(boneco, nome)
	add_child(boneco)
	boneco.ficar_na_rua(nome)
	vila.get_node("Mapa").so_de_perto(boneco)
	return boneco


# --- O caminho ---------------------------------------------------------------

func sentido() -> int:
	return 1 if destino == 1.0 else -1


# A hora pula a cada paciente: quem está no meio da rua acaba a viagem antes de mudar de rumo.
func mudar_de_fase(de_uma_vez := false) -> void:
	var rumo := Gado.rumo(vila.hora_de_agora())
	if rumo.faz == fase or not (de_uma_vez or chegou):
		return
	fase = rumo.faz
	# Quem já está onde devia fica. Quem não está vai andando, mesmo que a hora de sair tenha passado.
	chegou = rumo.de == rumo.ate if de_uma_vez else rumo.ate == destino
	destino = rumo.ate
	fila.assign([dimas] + bois + [goncalo])
	# Quem vai na frente já sai adiantado: a fila inteira cabe atrás dele.
	var comprida := Gado.FILA * (fila.size() - 1)
	frente = comprida * 0.4 if destino == 1.0 else Gado.comprimento() - comprida * 0.4
	if de_uma_vez:
		for i in fila.size():
			fila[i].position = lugar_de(i)
			fila[i].rotation.y = randf() * TAU if chegou else Movimento.giro_para(lugar_de(i, 0.5) - lugar_de(i))
			if chegou and fila[i] is Boi:
				fila[i].quer_deitar = fase == "dormindo"
				fila[i].deitado = float(fase == "dormindo")


# Onde o i-ésimo da fila devia estar agora. "adiante" olha alguns metros à frente, para saber o rumo.
func lugar_de(i: int, adiante := 0.0) -> Vector3:
	if chegou:
		var no_acude := destino == 1.0
		if fila[i] == dimas or fila[i] == goncalo:
			return (GENTE_NO_ACUDE if no_acude else GENTE_NO_CURRAL)[int(fila[i] == goncalo)]
		return (NO_ACUDE if no_acude else NO_CURRAL)[bois.find(fila[i])]
	var metros := frente - sentido() * (i * Gado.FILA - adiante)
	var torto := 0.35 * sin(i * 2.3) if fila[i] is Boi else 0.0  # boi não anda em linha reta
	var daqui := Gado.ponto(metros)
	return daqui + (Gado.ponto(metros + 0.1) - daqui).normalized().cross(Vector3.UP) * torto


func _process(delta: float) -> void:
	if vila == null:
		return
	mudar_de_fase()
	for alguem: Node3D in [dimas, goncalo]:
		alguem.visible = vila.moradas.quando() != "madrugada"
	parada = vila.conversando or vila.proseando in [dimas, goncalo] or alguem_na_frente()
	if not chegou and not parada:
		frente += sentido() * Gado.PASSO * delta
		var fim := Gado.comprimento() * destino
		if (frente - fim) * sentido() >= 0:
			chegou = true
	for i in fila.size():
		andar(fila[i], lugar_de(i), 0.0 if parada else Gado.PASSO * PRESSA, delta)
	cuidar_do_bezerro(delta)
	ouvir(delta)


# Vai até o ponto no passo dela, olha para onde anda e mexe as pernas na medida do que andou.
func andar(quem: Node3D, ate: Vector3, rapidez: float, delta: float) -> void:
	var antes := quem.position
	quem.position = Vector3(antes.x, 0, antes.z).move_toward(Vector3(ate.x, 0, ate.z), rapidez * delta)
	var andou := (quem.position - Vector3(antes.x, 0, antes.z)) / maxf(delta, 0.0001)
	if andou.length() > 0.2:
		quem.rotation.y = lerp_angle(quem.rotation.y, Movimento.giro_para(andou), Movimento.suavizar(4.0, delta))
	quem.animar(andou.length(), delta)
	if quem is Boi:
		quem.comendo = chegou and fase != "dormindo" and quem != bezerro
		quem.quer_deitar = chegou and fase == "dormindo"


# O médico no meio do caminho segura a boiada. Boi passa por cima de cerca, mas não de doutor.
func alguem_na_frente() -> bool:
	if chegou:
		return false
	for quem in fila:
		var reta: Vector3 = vila.jogador.global_position - quem.global_position
		if reta.length() < NO_CAMINHO and reta.normalized().dot(quem.global_basis.z.normalized()) > 0.3:
			return true
	return false


# --- O que se ouve -----------------------------------------------------------

func ouvir(delta: float) -> void:
	berro -= delta
	if berro <= 0:
		berro = randf_range(7.0, 16.0)
		Som.tocar("mugido", bois.pick_random(), randf_range(0.9, 1.1), -4.0)
		if bezerro and "gado_bezerro" not in Partida.feito_hoje:
			berro = 5.0
			Som.tocar("mugido", bezerro, 1.7)
	if chegou or parada or falando:
		return
	conversar_no_caminho()
	aboio -= delta
	if aboio <= 0 and not falando and vila.distancia(bois[2]) < GRITO:
		aboio = randf_range(12.0, 20.0)
		var quem: Node3D = [dimas, goncalo].pick_random()
		Som.falar_na_rua(quem, quem.prosa, textos.aboio.pick_random())


func quem_responde(nome: String) -> Node3D:
	match nome:
		"Dona Mocinha": return vila.comercio.donos.get("bodega")
		"Seu Gerôncio": return vila.comercio.donos.get("selaria")
		"Dona Maroca": return vila.comercio.donos.get("feira")
		"Seu Juca": return vila.get_node("Moradores/Juca")
	return campo.pesca.pescador


# Uma troca por pessoa por dia, quando um dos dois passa perto dela e o médico está por ali para ouvir.
func conversar_no_caminho() -> void:
	if vila.legenda.text != "" or Som.alguem_fala():
		return
	for i in textos.encontros.size():
		var encontro: Dictionary = textos.encontros[i]
		var outro := quem_responde(encontro.com)
		if encontro.com in ja_falaram or outro == null or not outro.is_visible_in_tree():
			continue
		var troca: Dictionary = encontro.trocas[(Partida.dia + i) % encontro.trocas.size()]
		var vaqueiro := dimas if troca.quem == "Dimas" else goncalo
		if vaqueiro.global_position.distance_to(outro.global_position) < PERTO_DE_FALAR and vila.distancia(vaqueiro) < OUVE:
			ja_falaram.append(encontro.com)
			trocar(vaqueiro, outro, encontro.com, troca)
			return


func trocar(vaqueiro: Node3D, outro: Node3D, nome: String, troca: Dictionary) -> void:
	falando = true
	await dizer(vaqueiro, troca.quem, troca.fala)
	if not is_inside_tree():
		return
	var livre: bool = is_instance_valid(outro) and not vila.conversando and not outro.posando
	if livre:
		vila.gestos.falar(outro)
	await dizer(outro, nome, troca.resposta)
	if not is_inside_tree():
		return
	if livre and is_instance_valid(outro):
		vila.gestos.calar(outro)
	falando = false


# Fala na rua, com legenda. Se o médico começou outra conversa, a legenda já é dela.
func dizer(quem: Node3D, nome: String, texto: String) -> void:
	if vila.conversando or not is_instance_valid(quem):
		return
	var frase: String = vila.textos.disse.format({"nome": nome, "frase": texto})
	vila.legenda.text = frase
	await vila.gestos.esperar(maxf(Som.falar_na_rua(quem, nome, texto), 1.2 + texto.length() / 16.0))
	if is_inside_tree() and vila.legenda.text == frase:
		vila.legenda.text = ""


# --- O bezerro perdido -------------------------------------------------------

func cuidar_do_bezerro(delta: float) -> void:
	if bezerro == null:
		return
	var ate := bezerro.position
	var rapidez := 0.0
	if "gado_bezerro" in Partida.feito_hoje:
		ate = bois[0].position + bois[0].basis.x * 1.3  # ao lado da mãe
		rapidez = 1.8
	elif segue:
		var medico: Vector3 = vila.jogador.global_position
		var reta := bezerro.position - medico
		reta.y = 0
		if reta.length() > 1.9:
			ate = medico + reta.normalized() * 1.7
			rapidez = 5.0 if reta.length() > 5.0 else 3.4
	andar(bezerro, ate, 0.0 if vila.conversando else rapidez, delta)
	if segue and not vila.conversando and bois.any(func(boi: Node3D) -> bool: return boi.global_position.distance_to(bezerro.global_position) < ENTREGA):
		segue = false
		Gado.trazer_bezerro(Partida)
		Partida.aproximar("Gonçalo", 10)
		Som.tocar("mugido", bois[0], 1.0)
		Som.tocar("moeda")
		campo.anotar(Partida, "achou_bezerro", "Gonçalo")
		vila.legendar(goncalo if chegou else null, "Gonçalo", textos.bezerro.achou)


func chamar() -> void:
	segue = true
	Som.tocar("mugido", bezerro, 1.7)
	campo.avisar(textos.segue)


# --- Falar com o vaqueiro ----------------------------------------------------

# O que ele precisa dizer hoje, antes de qualquer conversa.
func assunto() -> String:
	if Partida.campo.roca.deve > 0:
		return "deve"
	if "gado_recusou" in Partida.feito_hoje:
		return ""
	return Gado.acaso(Partida)


func alvos() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	if goncalo.visible and assunto() != "" and not segue:
		lista.append({"no": goncalo, "dica": textos.ouvir.format({"nome": "Gonçalo"}), "acao": ouvir_o_vaqueiro, "alcance": 2.4})
	if bezerro and not segue and not "gado_bezerro" in Partida.feito_hoje:
		lista.append({"no": bezerro, "dica": textos.chamar, "acao": chamar, "alcance": 3.0})
	if chegou and goncalo.visible and not "leite" in Partida.feito_hoje:
		lista.append({"no": bois[0], "dica": textos.leite.opcao, "acao": pedir_leite, "alcance": 1.9, "cede": 0.8})
	return lista


func ouvir_o_vaqueiro() -> void:
	var qual := assunto()
	vila.abrir_painel()
	vila.gestos.aproximar(goncalo)
	vila.gestos.falar(goncalo)
	var frases: Dictionary = textos[qual]
	var fala: String = frases.fala
	var opcoes: Array[Dictionary] = []
	match qual:
		"deve":
			opcoes.append({"texto": frases.receber.format({"n": Partida.campo.roca.deve}), "acao": acertar.bind(false)})
			opcoes.append({"texto": frases.perdoar, "acao": acertar.bind(true)})
		"bezerro":
			if "gado_aceitou" in Partida.feito_hoje:
				fala = frases.ainda.format({"onde": onde()})
			else:
				opcoes.append({"texto": frases.aceitar, "acao": func() -> void:
					Partida.feito_hoje.append("gado_aceitou")
					terminar(frases.sim.format({"onde": onde()}))})
				opcoes.append({"texto": frases.recusar, "acao": func() -> void:
					Partida.feito_hoje.append("gado_recusou")
					terminar(frases.nao)})
		"vaca":
			opcoes.append({"texto": frases.erva.format({"n": Gado.chance_do_trato(Partida.nivel("animais"))}), "ativa": Gado.pode_tratar(Partida), "acao": tratar.bind("erva")})
			opcoes.append({"texto": frases.tonico, "ativa": Partida.com_maleta() and Partida.mala.garrafas > 0, "acao": tratar.bind("tonico")})
			opcoes.append({"texto": frases.nao_sei, "acao": tratar.bind("nao_sei")})
	opcoes.append({"texto": textos.sair, "acao": vila.fechar_painel, "sai": true})
	vila.painel.mostrar(textos.titulo, fala, opcoes)
	Som.falar("Gonçalo", fala)


func onde() -> String:
	return textos.onde[Gado.SUMIDOUROS.find(Gado.sumidouro(Partida.dia))]


func terminar(fala: String) -> void:
	Som.falar("Gonçalo", fala)
	campo.fim(textos.titulo, fala, textos.fechar)


func acertar(perdoa: bool) -> void:
	Gado.acertar(perdoa, Partida)
	if perdoa:
		Partida.aproximar("Gonçalo", 10)
		campo.anotar(Partida, "perdoou", "Gonçalo")
	else:
		Som.tocar("moeda")
	terminar(textos.deve.perdoou if perdoa else textos.deve.recebeu)


func tratar(como: String) -> void:
	Gado.tratar_vaca(como, Partida)
	Partida.aproximar("Gonçalo", -8 if como == "tonico" else 6)
	if como == "tonico":
		Som.tocar("moeda")
	campo.anotar(Partida, "tratou_vaca" if como == "erva" else "enganou" if como == "tonico" else "admitiu", "Gonçalo")
	terminar(textos.vaca["fez_" + como])


func pedir_leite() -> void:
	if Partida.afinidade("Gonçalo") < AMIGO:
		vila.legendar(goncalo, "Gonçalo", textos.leite.nao)
		return
	Partida.feito_hoje.append("leite")
	Partida.Oficio.por("leite", Gado.LEITE, Partida)
	Som.tocar("liquido", null, 1.1)
	vila.legendar(goncalo, "Gonçalo", textos.leite.sim)
