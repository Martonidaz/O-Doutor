extends CharacterBody3D
# Gente que anda sozinha: quem passa na rua, soldado, capanga e devoto.
# Cada papel usa os mesmos estados, mas decide de um jeito diferente.

const Movimento = preload("res://regras/movimento.gd")
const Pessoa = preload("res://vila/pessoa.tscn")
const Tempo = preload("res://regras/tempo.gd")
const Vista = preload("res://regras/vista.gd")
const Aparencia = preload("res://vila/aparencia.gd")
const Luta = preload("res://vila/luta.gd")
const Dificuldade = preload("res://regras/dificuldade.gd")

# "andar" e "correr" em metros por segundo. O médico anda a 3 e corre a 6.
const PAPEIS := {
	"passante": {"andar": 1.4, "correr": 4.5, "vida": 1},
	"soldado": {"andar": 1.6, "correr": 4.9, "vida": 4},
	"capanga": {"andar": 2.2, "correr": 4.4, "vida": 3, "dano": 21},
	"brigao": {"andar": 2.0, "correr": 3.8, "vida": 3, "dano": 14},  # o dono da casa, quando a visita dá errado
	"valentao": {"andar": 2.3, "correr": 4.4, "vida": 4, "dano": 12},  # quem procura briga na rua
	"morador": {"andar": 1.9, "correr": 4.2, "vida": 4, "dano": 11},  # quem estava parado e entrou na briga: vila/rixa.gd
	"bebado": {"andar": 1.0, "correr": 3.4, "vida": 4, "dano": 9},  # os do boteco: textos/acasos.json
	"ladrao": {"andar": 3.4, "correr": 5.5, "vida": 1},  # leva as moedas e corre, um pouco menos que o médico
	"visita": {"andar": 2.0, "correr": 3.6, "vida": 1},  # quem vem dizer ao doutor o que sente
	"devoto": {"andar": 2.4, "correr": 5.2, "vida": 1},
}
const ALCANCE_DO_GOLPE := 1.5
const LUTADORES: Array[String] = ["capanga", "brigao", "valentao", "bebado", "morador"]
const SOLTOS: Array[String] = ["valentao", "morador"]  # os que emendam golpes e não batem sempre no mesmo ritmo
const ARREBENTA := 2.6  # metros por segundo: jogado contra a mobília com mais que isto, ele a quebra
# Quanto a arma dele soma no dano, e o golpe que ele dá com ela.
const DANO_DA_ARMA := {"": 0, "cacete": 4, "facao": 8}
const DE_MAO_VAZIA: Array[String] = ["soco", "cruzado", "soco", "chute", "cabecada"]
const FUROU := ["chute", "rasteira", "meia_lua", "martelo"]  # contra este, a guarda não segura
const DESISTE := 8.0  # segundos sem ver o médico até parar de procurar

signal prendeu
signal golpeou(dano: int, quem: Node)
signal foi_atingido(quem: Node)
signal encarou  # chegou perto e quer satisfação
signal caiu
signal rendeu
signal viu
signal roubou
signal acabou_com_o_rival  # derrubou quem não era o médico

var papel := "passante"
var quem := ""  # o nome do paciente, quando é alguém conhecido
var frases: Array = []  # o que comenta quando o médico passa perto
var voz := ""  # quem não tem nome fala com uma das vozes de passante
var calado := randf_range(0.0, 10.0)  # segundos até poder falar de novo
var medico: CharacterBody3D
var rival: Node3D  # com quem ele briga, quando não é com o médico
var alheia := false  # a briga dele não é com o médico
var bateu_nele: Node3D  # quem deu o último golpe, ou nulo se foi o médico
var levou := 0  # moedas do médico no bolso do ladrão
var emendou := 0  # golpes seguidos, sem recuar
var caminhos: Array[Vector3] = []  # os pontos da cidade por onde passa
var boneco := Pessoa.instantiate()
var fala := Label3D.new()
var estado := "passear"
var destino := Vector3.INF
var falta := 0.0  # segundos até decidir de novo
var golpe := -1.0  # conta o tempo do golpe; negativo é parado
var sem_ver := 0.0
var vida := 1
var brigando := false  # já não é conversa
var humor := "bravo"  # um de regras/briga.gd: muda o que dá para fazer com ele
var arma := ""
var dificuldade := Dificuldade.NEUTRA  # o que resiste numa conversa e o que tem no bolso: regras/dificuldade.gd
var estilo: Dictionary = Dificuldade.briga(Dificuldade.NEUTRA)  # o ritmo, a força e o passo de quando briga
var guarda := 0.0  # a chance, de 0 a 1, de ele segurar um golpe
var medo := 0.0  # a chance de ele se render com um fio de vida
var gesto := "soco"
var tonto := 0.0  # segundos sem reagir, depois de um golpe aparado
var roda := 1.0  # para que lado ele anda em volta do médico
var gritou := false
var cobrando := false  # o bêbado que resolveu tirar satisfação
var preso := false  # alguém está segurando
var travado := 0.0
var parede := Vector3.ZERO  # para onde aponta o último obstáculo tocado
var lado := 0.0  # por que lado dá a volta nele: 1, -1, ou 0 se ainda não escolheu
var solto := INF  # segundos desde que encostou nele


func _ready() -> void:
	vida = PAPEIS[papel].vida
	brigando = papel in ["brigao", "capanga"]  # quem vem conversar antes passa por briga.preparar
	collision_layer = 4
	axis_lock_linear_y = true
	collision_mask = 7  # 1 é o mundo, 2 é o médico, 4 são as outras pessoas: 1 + 2 + 4
	add_child(boneco)
	dificultar(Dificuldade.de_estranho(get_instance_id()))  # quem tem nome recebe a sua ficha logo depois
	var colisao := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.28
	capsula.height = 1.75
	colisao.shape = capsula
	colisao.position.y = 0.9
	add_child(colisao)
	fala.position.y = 2.15
	fala.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	fala.pixel_size = 0.004
	fala.font_size = 46
	fala.outline_size = 14
	fala.hide()
	fala.visibility_range_begin = 2.5  # colada na câmera, a fala taparia a tela
	add_child(fala)


# Troca os números de quem briga. Não mexe na vida: quem prepara a briga é que sabe quanto ela vale.
func dificultar(ficha: Dictionary) -> void:
	dificuldade = ficha
	estilo = Dificuldade.briga(ficha, fraqueza())


# De 0 a 1. Quem está doente luta pior.
func fraqueza() -> float:
	return float(boneco.feicoes.get("quadro", {}).get("fraqueza", 0.0))


func vestir(aparencia: Dictionary) -> void:
	set_meta("roupa", aparencia)  # os outros aparelhos precisam dela: rede/vultos.gd
	Aparencia.por(boneco, aparencia)


# Sorteada na primeira fala, e a mesma dali em diante.
func minha_voz() -> String:
	if voz == "":
		voz = papel if papel != "passante" else "passante %s %d" % ["mulher" if boneco.usa_saia else "homem", randi_range(1, 3)]
	return voz


func dizer(texto: String, segundos := 2.5) -> void:
	texto = Tempo.saudar(texto, medico.get_parent().ceu.hora if medico else 12.0)
	fala.text = texto
	fala.show()
	segundos = maxf(segundos, Som.falar_na_rua(self, minha_voz(), texto))
	fala.layers = 0 if Preferencias.ja_se_ouve(texto) else 1
	await get_tree().create_timer(segundos).timeout
	if fala.text == texto:
		fala.hide()


func ate_o_medico() -> Vector3:
	return ate(medico)


func ate(alguem: Node3D) -> Vector3:
	var reta := alguem.global_position - global_position
	reta.y = 0
	return reta


# Com quem é a briga: o rival, enquanto ele estiver de pé, ou o médico.
func alvo() -> Node3D:
	return rival if tem_rival() else medico


func tem_rival() -> bool:
	return is_instance_valid(rival) and not rival.is_queued_for_deletion() and rival.estado != "caido" and rival.brigando


func contra_o_medico() -> bool:
	return brigando and not alheia


# --- Decidir -----------------------------------------------------------------

func _physics_process(delta: float) -> void:
	falta -= delta
	var rapidez := 0.0
	if estado in ["caido", "conversa", "rendido", "tocando"]:  # "tocando" é de vila/cantoria.gd
		if estado == "caido" and falta <= 0:
			levantar()
	elif medico:
		match papel:
			"passante":
				comentar(delta)
				rapidez = decidir_passante()
			"soldado":
				rapidez = decidir_soldado(delta)
			"capanga", "brigao", "valentao":
				rapidez = decidir_lutador(delta) if brigando else cobrar()
			"bebado":
				comentar(delta)
				rapidez = decidir_lutador(delta) if brigando else cobrar() if cobrando else passear()
			"morador":
				rapidez = decidir_lutador(delta) if brigando else cobrar() if cobrando else voltar()
			"ladrao":
				rapidez = decidir_ladrao()
			"visita":
				rapidez = visitar()
			"devoto":
				rapidez = decidir_devoto()
	andar(rapidez, delta)


func comentar(delta: float) -> void:
	calado -= delta
	if calado <= 0 and not frases.is_empty() and estado == "passear" and ate_o_medico().length() < 4.0 and not Som.alguem_fala():
		calado = randf_range(14.0, 30.0)
		var assunto := Partida.Estado.comentario(Partida.estados())
		dizer((medico.get_parent().textos.passantes[assunto] if assunto else frases).pick_random())


func decidir_passante() -> float:
	if estado == "fugir":
		if falta <= 0:
			estado = "passear"
		elif destino == Vector3.INF or global_position.distance_to(destino) < 1.0:
			destino = global_position - ate_o_medico().normalized() * 8.0
		return PAPEIS[papel].correr
	return passear()


# Vai de ponto em ponto pelas ruas, com paradas.
func passear() -> float:
	if falta > 0:
		return 0.0
	if destino == Vector3.INF:
		destino = proximo_ponto()
	var reta := destino - global_position
	if Vector2(reta.x, reta.z).length() < 0.6:
		destino = Vector3.INF
		falta = randf_range(0.5, 4.0)
		return 0.0
	return PAPEIS[papel].andar


# Escolhe um dos quatro pontos mais próximos, para andar pela rua e não atravessar casas.
func proximo_ponto() -> Vector3:
	if caminhos.is_empty():
		return global_position
	var perto := caminhos.duplicate()
	perto.sort_custom(func(a: Vector3, b: Vector3) -> bool:
		return a.distance_squared_to(global_position) < b.distance_squared_to(global_position))
	return perto[randi_range(1, mini(4, perto.size() - 1))]


# Acabou a briga: volta para o seu canto, onde vila/rixa.gd espera por ele.
func voltar() -> float:
	if falta > 0:
		return 0.0
	destino = caminhos[0]
	return 0.0 if ate_o_ponto(destino) < 0.5 else PAPEIS[papel].andar


func enxerga() -> bool:
	if not Vista.no_cone(ate_o_medico(), boneco.global_basis.z, 14.0, 60.0):
		return false
	var olhos := global_position + Vector3.UP * 1.6
	var raio := PhysicsRayQueryParameters3D.create(olhos, medico.global_position + Vector3.UP * 1.2, 1)
	return get_world_3d().direct_space_state.intersect_ray(raio).is_empty()


func decidir_soldado(delta: float) -> float:
	if enxerga():
		if estado != "perseguir":
			estado = "perseguir"
			viu.emit()
			dizer(medico.get_parent().textos.gritos.soldado)
			Som.tocar("apito", self)
		sem_ver = 0.0
	elif estado == "perseguir":
		sem_ver += delta
		if sem_ver > DESISTE:
			estado = "passear"
			destino = Vector3.INF
	if estado != "perseguir":
		return passear()
	# Sem ver, vai até onde viu por último.
	if sem_ver == 0.0:
		destino = medico.global_position
	if ate_o_medico().length() < 1.1 and not preso:
		prendeu.emit()
		return 0.0
	return PAPEIS[papel].correr * (0.35 if preso else 1.0)


# Vem tirar satisfação: chega andando, grita de longe e para na frente do médico.
func cobrar() -> float:
	var longe := ate_o_medico().length()
	if longe > 45.0 or falta > 0 and longe < 2.4:
		return passear() if longe > 45.0 else 0.0
	destino = medico.global_position
	if longe < 9.0 and not gritou:
		gritou = true
		viu.emit()
	if longe < 1.9:
		falta = 0.5  # se o médico está ocupado, espera e tenta de novo
		encarou.emit()
		return 0.0
	return PAPEIS[papel].correr if longe > 14.0 else PAPEIS[papel].andar


# Vem até o doutor e para na frente dele. Se ele monta ou entra em casa, espera por ali.
func visitar() -> float:
	var longe := ate_o_medico().length()
	if longe > 45.0:
		return passear()
	destino = medico.global_position
	if longe > 1.9:
		return PAPEIS[papel].correr if longe > 8.0 else PAPEIS[papel].andar
	if falta <= 0:
		falta = 1.0
		encarou.emit()
	return 0.0


# Arma o golpe, bate, recua um passo e roda em volta até a próxima vez.
func decidir_lutador(delta: float) -> float:
	var outro := alvo()
	var ate_ele := ate(outro)
	var longe := ate_ele.length()
	if tonto > 0:
		tonto -= delta
		return 0.0
	if golpe >= 0:
		golpe += delta
		if golpe >= estilo.preparo:
			golpe = -1.0
			falta = (0.9 if not papel in SOLTOS else randf_range(0.7, 1.4)) * float(estilo.espera)
			# Um golpe puxa o outro: quem acerta às vezes emenda mais um, e a luta não fica contada em passos.
			if papel in SOLTOS and emendou < 2 and longe <= ALCANCE_DO_GOLPE and randf() < estilo.emenda:
				emendou += 1
				falta = 0.12
			else:
				emendou = 0
			Luta.bater(boneco, gesto)
			if longe > ALCANCE_DO_GOLPE:
				Som.tocar("folhas", self, 0.6)
			elif outro != medico:
				outro.apanhar(ate_ele.normalized() * 2.5, 1, false, self)
				if outro.estado == "caido":
					acabou_com_o_rival.emit()
			else:
				golpeou.emit(roundi(PAPEIS[papel].get("dano", 25) * estilo.dano) + DANO_DA_ARMA[arma], self)
		return 0.0
	if longe > 30.0:
		if boneco.luta > 0:
			Luta.soltar(boneco)
		return passear()
	if longe < 5.0 and boneco.luta == 0:
		Luta.pose(boneco, "guarda")
	destino = outro.global_position
	# Numa emboscada um bate por vez. Os outros rodam em volta, esperando a brecha.
	if longe < ALCANCE_DO_GOLPE * 1.6 and falta <= 0 and alguem_ja_bate(outro):
		falta = 0.3
	if longe < ALCANCE_DO_GOLPE * 0.85:
		if falta <= 0:
			golpe = 0.0
			gesto = Luta.DA_ARMA[arma] if arma else DE_MAO_VAZIA.pick_random()
			Luta.armar(boneco, gesto, estilo.preparo * 0.8)
			roda = [-1.0, 1.0].pick_random()
			return 0.0
		# Uma seta para o médico, girada um quarto de volta, aponta para o lado: é andar em círculo.
		destino = global_position + ate_ele.normalized().rotated(Vector3.UP, roda * PI / 2) * 2.0
		return 0.7 * float(estilo.passo)
	return (PAPEIS[papel].correr if longe > 4.0 else PAPEIS[papel].andar) * float(estilo.passo)


func alguem_ja_bate(em_quem: Node3D) -> bool:
	return get_parent().get_children().any(func(outro: Node) -> bool:
		return outro != self and outro.brigando and outro.golpe >= 0 and outro.alvo() == em_quem)


# Chega por trás, mete a mão no bolso e corre para longe até sumir.
func decidir_ladrao() -> float:
	if estado != "fugir":
		destino = medico.global_position
		if ate_o_medico().length() < 1.0:
			estado = "fugir"
			destino = Vector3.INF
			roubou.emit()
		return PAPEIS[papel].andar
	# Foge para o ponto da cidade que mais afasta do médico, sem voltar por cima dele.
	if destino == Vector3.INF or ate_o_ponto(destino) < 1.2:
		var melhor := -INF
		for ponto in caminhos:
			var perto := ate_o_ponto(ponto)
			if perto < 2.0 or perto > 16.0:
				continue
			var nota := ponto.distance_to(medico.global_position) - perto * 0.3
			if nota > melhor:
				melhor = nota
				destino = ponto
		if melhor == -INF:
			destino = global_position - ate_o_medico().normalized() * 8.0
	return PAPEIS[papel].correr


func ate_o_ponto(ponto: Vector3) -> float:
	return Vector2(ponto.x - global_position.x, ponto.z - global_position.z).length()


func empunhar(qual: String) -> void:
	arma = qual
	Luta.empunhar(boneco, qual)


# Acabou a briga: ele vai embora como qualquer um que passa.
func ir_embora(novas_frases: Array) -> void:
	brigando = false
	cobrando = false
	alheia = false
	rival = null
	for nota: String in ["bando", "exige", "fala", "nome", "aliado", "mata"]:
		if has_meta(nota) and not (nota == "nome" and papel == "morador"):
			remove_meta(nota)
	if papel == "morador":  # este tem nome, casa e memória: não vira um passante qualquer
		empunhar("")
		Luta.soltar(boneco)
		vida = int(get_meta("vida_cheia"))
		estado = "passear"
		falta = 1.0
		return
	humor = ""
	empunhar("")
	Luta.soltar(boneco)
	papel = "passante"
	if not voz.begins_with("passante"):
		voz = ""  # as frases da rua não foram gravadas com a voz do capanga
	vida = PAPEIS[papel].vida
	frases = novas_frases
	calado = 30.0
	estado = "passear"
	destino = Vector3.INF
	falta = 1.0


# Segue o doutor. Se há um soldado atrás dele, se põe no caminho.
func decidir_devoto() -> float:
	for outro in get_parent().get_children():
		if outro.papel == "soldado" and outro.estado == "perseguir" and outro.global_position.distance_to(global_position) < 9.0:
			destino = outro.global_position
			var junto: bool = global_position.distance_to(outro.global_position) < 1.3
			if junto and not outro.preso:
				outro.segurar(3.0)
				dizer(medico.get_parent().textos.gritos.devoto)
			return 0.0 if junto else PAPEIS[papel].correr
	var longe := ate_o_medico().length()
	if longe > 40.0:
		return passear()
	destino = medico.global_position
	if longe < 2.4:
		return 0.0
	return PAPEIS[papel].correr if longe > 6.0 else PAPEIS[papel].andar


func segurar(segundos: float) -> void:
	preso = true
	await get_tree().create_timer(segundos).timeout
	preso = false


# --- Andar -------------------------------------------------------------------

func andar(rapidez: float, delta: float) -> void:
	var direcao := Vector3.ZERO
	if rapidez > 0 and destino != Vector3.INF:
		direcao = destino - global_position
		direcao.y = 0
		direcao = direcao.normalized()
		# Contra um obstáculo, anda ao longo dele em vez de empurrar. Escolhe um lado e não troca,
		# senão ficaria indo e voltando na frente de um cavalo atravessado na rua.
		solto += delta
		if is_on_wall():
			solto = 0.0
			parede = get_wall_normal()
			if lado == 0.0:
				lado = 1.0 if parede.cross(Vector3.UP).dot(direcao) >= 0 else -1.0
		elif solto > 1.0:
			lado = 0.0
		if solto < 0.3:
			direcao = parede.cross(Vector3.UP) * lado + parede * (0.2 if solto == 0.0 else 0.0)
			travado += delta
			if travado > 2.5 and estado == "passear":
				travado = 0.0
				destino = Vector3.INF
		else:
			travado = 0.0
	var chao := Vector3(velocity.x, 0, velocity.z).move_toward(direcao * rapidez, 12.0 * delta)
	global_position.y = 0.0  # o chão é plano, como em vila/jogador.gd
	velocity = chao
	move_and_slide()
	if chao.length() > ARREBENTA:
		arrebentar(chao)
	if estado == "caido":
		return
	var olhar := direcao
	if brigando and boneco.luta > 0 and medico and ate(alvo()).length() < 4.0:
		olhar = ate(alvo())  # em guarda, ninguém dá as costas
	if direcao == Vector3.ZERO and medico and (not papel in ["passante", "soldado", "bebado"] or estado == "conversa"):
		olhar = ate_o_medico()
	if olhar.length() > 0.05:
		boneco.rotation.y = lerp_angle(boneco.rotation.y, Movimento.giro_para(olhar), Movimento.suavizar(9.0, delta))
	boneco.animar(Vector2(get_real_velocity().x, get_real_velocity().z).length(), delta)


# --- Apanhar -----------------------------------------------------------------

# Quem voa contra a mesa leva a mesa junto. Não conta como estrago do médico: a mesa é que não devia estar ali.
func arrebentar(com: Vector3) -> void:
	for i in get_slide_collision_count():
		var coisa: Object = get_slide_collision(i).get_collider()
		if coisa is Node and coisa.is_in_group("quebravel"):
			coisa.apanhar(com, 4, true, self)
	for coisa: Node in get_tree().get_nodes_in_group("quebravel"):  # a mesa do boteco não tem corpo, mas quebra igual
		if coisa is StaticBody3D and coisa.collision_layer == 0 and ate_o_ponto(coisa.global_position) < coisa.raio + 0.3:
			coisa.apanhar(com, 4, true, self)


func machucado() -> bool:
	return vida * 2 <= int(get_meta("vida_cheia", PAPEIS[papel].vida))


# "fura" é o golpe que passa pela guarda. "de" é quem bateu, quando não foi o médico. Devolve falso se ele segurou.
func apanhar(empurrao: Vector3, dano := 1, fura := false, de: Node3D = null) -> bool:
	if estado == "caido":
		return false
	bateu_nele = de
	if brigando and golpe < 0 and tonto <= 0 and not fura and randf() < guarda:
		Luta.reagir(boneco, "bloqueou")
		Som.tocar("madeira", self, 1.2)
		velocity += empurrao * 0.4
		return false
	vida -= dano
	velocity += empurrao
	if de and brigando and not tem_rival() and randf() < 0.5:
		rival = de  # quem apanha dos dois lados escolhe um para olhar
	golpe = -1.0
	falta = 0.8
	boneco.posando = false
	Som.tocar("golpe", self)
	if brigando:
		Luta.reagir(boneco, "apanhou_forte" if dano > 1 else "apanhou")
	if de == null:
		foi_atingido.emit(self)  # só o médico responde pelo que o médico fez
	if vida <= 0:
		cair()
	elif de == null and brigando and vida == 1 and randf() < medo:
		estado = "rendido"
		Luta.pose(boneco, "rendido", 0.5)
		rendeu.emit()
	elif papel == "passante" or papel == "devoto":
		assustar()
	return true


# O médico aparou em cima da hora: o golpe volta contra quem bateu.
func ficar_tonto(segundos: float) -> void:
	tonto = segundos
	golpe = -1.0
	falta = 0.4
	Luta.reagir(boneco, "tonto", segundos - 0.3)


func cair() -> void:
	estado = "caido"
	falta = 6.0
	fala.hide()
	Luta.derrubar(boneco, randi_range(0, 2) if brigando else 0)
	caiu.emit()


func levantar() -> void:
	vida = int(get_meta("vida_cheia")) if papel in ["morador", "bebado"] else PAPEIS[papel].vida
	var subida := create_tween().set_parallel()
	subida.tween_property(boneco, "rotation:x", 0.0, 0.8)
	subida.tween_property(boneco, "rotation:z", 0.0, 0.8)
	subida.tween_property(boneco.get_node("%BracoE"), "rotation_degrees", Vector3(0, 0, 6), 0.8)
	subida.tween_property(boneco.get_node("%BracoD"), "rotation_degrees", Vector3(0, 0, -6), 0.8)
	subida.chain().tween_callback(func() -> void: boneco.posando = false)
	subida.tween_property(boneco, "position:y", 0.0, 0.8)
	estado = "passear"
	destino = Vector3.INF
	falta = 1.0
	if papel == "passante" or papel == "devoto":
		assustar()


func assustar() -> void:
	if papel != "passante" or estado == "caido":
		return
	estado = "fugir"
	destino = Vector3.INF
	falta = 6.0
