@tool
extends Node3D
# Um boneco feito de formas simples. Serve para o médico, o Tonho e a filha.
# @tool faz as cores aparecerem também dentro do editor.

const Materiais = preload("res://vila/materiais.gd")
const Corpo = preload("res://vila/corpo.gd")
const Passada = preload("res://regras/passada.gd")
const Jeitos = preload("res://vila/jeitos.gd")
const Parado = preload("res://vila/parado.gd")
const PASSOS_POR_METRO := 3.6  # quanto a fase da passada avança a cada metro
const QUADRIL := 0.82  # altura do quadril, onde o tronco dobra
const DESCIDA := 0.32  # quanto o quadril desce ao agachar, em metros
const MIUDOS: Array[StringName] = [&"Nariz", &"OlhoE", &"OlhoD", &"BrancoE", &"BrancoD", &"SobrancelhaE", &"SobrancelhaD", &"OrelhaE", &"OrelhaD", &"Boca", &"Garganta", &"Cinto", &"Fecho"]
# A sombra destas cai dentro da sombra do corpo.
const SEM_SOMBRA: Array[StringName] = [&"MaoE", &"MaoD", &"OmbroE", &"OmbroD", &"Cabelo", &"AbaDaFrente"]
const ABERTURA := 0.6  # abertura máxima das pernas, em radianos (uns 34 graus)

@export var cor_roupa := Color("3b3f4a"):
	set(valor):
		cor_roupa = valor
		vestir()
@export var cor_calca := Color("2b2622"):
	set(valor):
		cor_calca = valor
		vestir()
@export var cor_pele := Color("a9744f"):
	set(valor):
		cor_pele = valor
		vestir()
@export var cor_chapeu := Color("2a2320"):
	set(valor):
		cor_chapeu = valor
		vestir()
@export var usa_chapeu := true:
	set(valor):
		usa_chapeu = valor
		vestir()
@export var usa_saia := false:
	set(valor):
		usa_saia = valor
		vestir()
@export var usa_veu := false:
	set(valor):
		usa_veu = valor
		vestir()
@export var cangaco := false:
	set(valor):
		cangaco = valor
		vestir()
@export var tem_maleta := false:
	set(valor):
		tem_maleta = valor
		vestir()
@export var tem_febre := false:
	set(valor):
		tem_febre = valor
		curvatura = 0.28 if valor else 0.0
		tremor = 1.0 if valor else 0.0

# Altura, porte, rosto, cabelo, roupa e jeito de andar (veja vila/aparencia.gd).
# Vazio é o boneco comum, com as peças de pessoa.tscn. É assim que fica o Bento.
var feicoes := {}:
	set(valor):
		feicoes = valor
		if valor.has("altura"):
			# Dois homens de 1,70 m na ficha ficam a até 5 cm um do outro.
			scale = Vector3.ONE * (float(valor.altura) + 0.025 * Corpo.Rosto.traco(valor, "altura")) / Corpo.ALTURA
			if corpo:
				corpo.scale = Vector3.ONE / scale
		jeito = Passada.JEITOS[valor.get("andar", "comum")]
		if valor.has("tracos"):
			jeito = Passada.pessoal(jeito, valor.tracos.andar)
		postura = valor.get("postura", 0.0)
		var quadro: Dictionary = valor.get("quadro", {})
		tremor = minf(quadro.get("tremor", 0.0), 1.0) if not quadro.is_empty() else tremor
		if not quadro.is_empty():  # a doença anda por cima do andar de cada um
			if quadro.has("andar"):
				jeito = Passada.JEITOS[quadro.andar]
				if valor.has("tracos"):
					jeito = Passada.pessoal(jeito, valor.tracos.andar)
			else:
				jeito = jeito.duplicate()
			jeito.abre = jeito.abre * (1.0 - 0.35 * minf(quadro.get("fraqueza", 0.0), 1.0))
			postura = minf(postura + quadro.get("curva", 0.0), 0.55)
		vestir()
var jeito: Dictionary = Passada.JEITOS.comum
var postura := 0.0  # a curva das costas de cada um. A da doença é a curvatura, e as duas somam
var sorte := randf() * TAU  # para ninguém balançar igual ao vizinho
var passo := 0.0  # de 0 (parado) a 1 (andando)
var baixou := 0.0  # quanto o quadril desceu neste passo
var montando := false
# A linguagem do corpo de cada um, que mora em vila/jeitos.gd.
var medida := {}  # o que as mãos precisam saber do corpo; vazio é quem ainda não foi montado
var descanso := [[], []]  # o giro de cada braço quando a pessoa está parada
var sossego := 0.0  # de 0 (fazendo algo) a 1 (à toa)
var mexi := false
var tiquei := false  # já fez o barulho do tique desta vez
var sacode := Vector3.ZERO  # quanto o tique da doença dobra o tronco agora
var meus: Array[Vector3] = [Vector3(0, 0, 0.105), Vector3(0, 0, -0.105), Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]  # como deixei ombros, cotovelos e pescoço
var braco_e := 0.0  # quanto o andar pediu de cada braço
var braco_d := 0.0
var corpo: StaticBody3D  # o corpo parado na rua, para quem tem um

# As cenas mudam estes dois aos poucos: 0.28 é curvado, 0 é ereto.
var curvatura := 0.0
var tremor := 0.0
# De 0 (em pé) a 1 (um joelho quase no chão).
var agachado := 0.0
# Quando verdadeiro, uma cena manda nos braços, e andar não mexe neles.
var posando := false
# Numa briga: 0 é nada, 1 segura só os braços (as pernas andam), 2 segura o corpo todo. Quem mexe é vila/luta.gd.
var luta := 0
var torcao := 0.0  # quanto o tronco gira no golpe, em radianos
var fase := 0.0
var tempo := 0.0
var prosa := ""  # quem é, na lista "prosa" de vila.json: o que diz quando o médico puxa conversa


func _ready() -> void:
	vestir()
	# De longe o rosto não se vê: cada peça a menos é um desenho a menos para a placa.
	for peca: MeshInstance3D in find_children("*", "MeshInstance3D"):
		var miudo := peca.name in MIUDOS
		# Mão e sapato somem antes do tronco: 141 metros para cada metro de tamanho dá uns 4 pontos na tela.
		peca.visibility_range_end = 20.0 if miudo else clampf(141.0 * peca.get_aabb().size.length(), 25.0, 50.0 if OS.has_feature("mobile") else 70.0)
		if miudo or peca.name in SEM_SOMBRA:
			peca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	tempo += delta
	# Respirar: o tronco sobe e desce 1 cm, devagar.
	var quadril := QUADRIL - DESCIDA * agachado - (0.0 if posando else baixou)
	%Tronco.position.y = quadril + 0.01 * sin(tempo * 2.0)
	%PernaE.position.y = quadril
	%PernaD.position.y = quadril
	if agachado > 0:
		# Uma perna para a frente e outra para trás. O cosseno mantém os pés no chão.
		var giro := acos(quadril / QUADRIL)
		%PernaE.rotation.x = -giro
		%PernaD.rotation.x = giro
	%Tronco.rotation.x = curvatura + postura
	# O tremor da febre: uma onda rápida e pequena.
	%Tronco.rotation.z = 0.012 * tremor * sin(tempo * 38.0)
	if not medida.is_empty():
		Jeitos.viver(self, delta)
		%Tronco.rotation.x += sacode.x
		%Tronco.rotation.z += sacode.z
	if luta > 0:
		%Tronco.rotation.y = torcao
		return
	if not feicoes.is_empty() and posando:
		%Tronco.rotation.y = move_toward(%Tronco.rotation.y, 0.0, delta)
	elif not feicoes.is_empty():
		# Parado, o peso vai de uma perna para a outra. Andando, manda o jeito de cada um.
		%Tronco.rotation.x += float(jeito.get("inclina", 0.0)) * passo
		%Tronco.rotation.y = -float(jeito.torce) * sin(fase) * passo
		%Tronco.rotation.z += 0.018 * sin(tempo * 0.7 + sorte) * (1.0 - passo) + pender()


# Põe (ou tira) a doença de alguém. O quadro vem de regras/quadro.gd; vazio é estar bom.
func adoecer(quadro: Dictionary) -> void:
	var novas := feicoes.duplicate()
	novas.erase("quadro")
	tremor = 0.0
	if not quadro.is_empty():
		novas.quadro = quadro
	feicoes = novas


# Chamado por vila/corpo.gd quando o corpo fica pronto: mede onde as mãos desta pessoa pousam.
func repousar(f: Dictionary) -> void:
	if not f.has("tracos"):
		return
	medida = Jeitos.medidas(f)
	var maos: Array = Jeitos.DOENTE.get(f.get("quadro", {}).get("mao", ""), Jeitos.PARADO[f.tracos.repouso])
	descanso = maos.map(func(qual: String) -> Array: return Jeitos.giros(qual, medida) if qual else [])


# Quanto o tronco vai para o lado: o peso passa para a perna de apoio.
func pender() -> float:
	var manca: float = jeito.get("manca", 0.0)
	return passo * (-float(jeito.ginga) * cos(fase) + 0.09 * manca * maxf(0.0, -cos(fase)) + float(jeito.get("tomba", 0.0)) * sin(tempo * 1.9 + sorte))


# O jeito de andar de cada um. O ritmo sai do tamanho da perna: criança dá mais passos que adulto.
func andar_do_seu_jeito(velocidade: float, delta: float) -> void:
	var abre := Passada.abertura(jeito, velocidade)
	passo = move_toward(passo, clampf(velocidade / 1.0, 0.0, 1.0), delta * 4.0)
	fase += velocidade * Passada.cadencia(QUADRIL * scale.y, abre) * delta
	var balanco := sin(fase) * abre
	baixou = Passada.queda(QUADRIL, balanco) - float(jeito.get("pula", 0.0)) * absf(cos(fase)) * passo
	var arqueia: float = jeito.get("arqueia", 0.0) * passo
	var pontas: float = jeito.get("pontas", 0.0)
	%PernaE.rotation = Vector3(balanco, pontas, arqueia)
	%PernaD.rotation = Vector3(-balanco * (1.0 - 0.45 * float(jeito.get("manca", 0.0))), -pontas, -arqueia)
	if luta > 0:
		return
	braco_e = -balanco * float(jeito.bracos)
	braco_d = balanco * float(jeito.bracos) * (0.3 if tem_maleta or feicoes.get("bengala", false) else 1.0)
	if medida.is_empty() or posando:
		%BracoE.rotation.x = braco_e
		%BracoD.rotation.x = braco_d


# Balança pernas e braços conforme a velocidade, em metros por segundo.
func animar(velocidade: float, delta: float) -> void:
	if posando or luta == 2:
		return
	if not feicoes.is_empty():
		andar_do_seu_jeito(velocidade, delta)
		return
	fase += velocidade * PASSOS_POR_METRO * delta
	var balanco := sin(fase) * ABERTURA * clampf(velocidade / 3.0, 0.0, 1.3)
	%PernaE.rotation.x = balanco
	%PernaD.rotation.x = -balanco
	if luta > 0:
		return
	%BracoE.rotation.x = -balanco * 0.7
	%BracoD.rotation.x = balanco * 0.7 * (0.3 if tem_maleta else 1.0)


# Quem fica parado na rua tem corpo, para ninguém passar por dentro, e assunto, para conversar.
func ficar_na_rua(quem := "") -> void:
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.25
	capsula.height = 1.7 * scale.y
	corpo = dar_corpo(self, capsula, 0.85)
	corpo.set_script(Parado)  # quem leva um golpe ali se levanta e responde
	corpo.dono = self
	corpo.collision_mask = 1  # e uma pedra jogada também bate nele
	add_to_group("de_pe")
	if quem != "":
		prosa = quem
		add_to_group("prosa")


# Um corpo parado na camada 4, a das pessoas: segura quem anda, mas a câmera passa.
static func dar_corpo(dono: Node3D, forma: Shape3D, altura: float) -> StaticBody3D:
	var corpo := StaticBody3D.new()
	corpo.collision_layer = 4
	corpo.collision_mask = 0
	var colisao := CollisionShape3D.new()
	colisao.shape = forma
	corpo.add_child(colisao)
	corpo.position.y = altura
	# A física não gosta de formas esticadas: desfaz o tamanho do dono.
	corpo.scale = Vector3.ONE / dono.scale
	dono.add_child(corpo)
	# Quem some da rua também sai do caminho.
	var ligar := func() -> void:
		corpo.process_mode = PROCESS_MODE_INHERIT if dono.is_visible_in_tree() else PROCESS_MODE_DISABLED
	corpo.visibility_changed.connect(ligar)  # vem junto com a do dono, e acaba se o corpo for tirado
	ligar.call()
	return corpo


func vestir() -> void:
	if not is_node_ready():
		return
	if not feicoes.is_empty():
		# Quem veste muda várias propriedades seguidas. O corpo é montado uma vez só, no fim do quadro.
		if not montando:
			montando = true
			fila.append(self)
			if fila.size() == 1:
				montar_a_fila.call_deferred()
		return
	pintar(cor_roupa, [%Peito, %MangaE, %MangaD, %PunhoE, %PunhoD, %Saia, %OmbroE, %OmbroD])
	pintar(cor_calca, [%CalcaE, %CalcaD])
	pintar(cor_pele, [%Cabeca, %Nariz, %MaoE, %MaoD, %OrelhaE, %OrelhaD, %Garganta])
	pintar(cor_chapeu, [%Aba, %Copa, %AbaDaFrente])
	%Chapeu.visible = usa_chapeu
	%Cabelo.visible = not usa_veu
	%Veu.visible = usa_veu
	%Gola.visible = usa_veu
	%Cangaco.visible = cangaco
	%Quebrado.visible = cangaco
	%Saia.visible = usa_saia
	%Cinto.visible = not usa_saia
	for orelha: Node3D in [%OrelhaE, %OrelhaD]:
		orelha.visible = not usa_veu
	%Maleta.visible = tem_maleta


# Quem entra na vila traz mais de cem pessoas no mesmo quadro. Esculpir é só conta, e cada núcleo do aparelho faz a sua
# parte. Pôr as peças no lugar mexe na cena, e por isso fica para depois, um de cada vez.
static var fila: Array[Node3D] = []
static func montar_a_fila() -> void:
	var todos := fila.filter(func(boneco: Variant) -> bool: return is_instance_valid(boneco))
	fila = []
	var novas := {}
	for boneco: Node3D in todos:
		var f := Corpo.ficha(boneco)
		Corpo.so_dele(f)
		var chave := var_to_str(f)
		if not Corpo.prontas.has(chave):
			novas[chave] = f
	if novas.size() > 1:
		var fichas := novas.values()
		var formas := []
		formas.resize(fichas.size())
		var juntos := WorkerThreadPool.add_group_task(func(i: int) -> void: formas[i] = Corpo.fazer(fichas[i]), fichas.size(), -1, true)
		WorkerThreadPool.wait_for_group_task_completion(juntos)
		for i in fichas.size():
			Corpo.prontas[novas.keys()[i]] = formas[i]
	for boneco: Node3D in todos:
		boneco.montar()


func montar() -> void:
	montando = false
	Corpo.montar(self)


# Uma peça do boneco pelo nome. A lista é feita na primeira vez que alguém pede.
var pecas := {}
func peca(nome: StringName) -> Node3D:
	if pecas.is_empty():
		for achada: Node in find_children("*", "Node3D"):
			pecas[achada.name] = achada
	return pecas[nome]


func pintar(cor: Color, pecas: Array) -> void:
	var tinta: Material = Materiais.pele(cor) if cor == cor_pele else Materiais.pano(cor)
	for peca: MeshInstance3D in pecas:
		peca.material_override = tinta
