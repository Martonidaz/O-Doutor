@tool
extends Node3D
# Um boneco feito de formas simples. Serve para o médico, o Tonho e a filha.
# @tool faz as cores aparecerem também dentro do editor.

const Materiais = preload("res://vila/materiais.gd")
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

# As cenas mudam estes dois aos poucos: 0.28 é curvado, 0 é ereto.
var curvatura := 0.0
var tremor := 0.0
# De 0 (em pé) a 1 (um joelho quase no chão).
var agachado := 0.0
# Quando verdadeiro, uma cena manda nos braços, e andar não mexe neles.
var posando := false
var fase := 0.0
var tempo := 0.0
var prosa := ""  # quem é, na lista "prosa" de vila.json: o que diz quando o médico puxa conversa


func _ready() -> void:
	vestir()
	# De longe o rosto não se vê: cada peça a menos é um desenho a menos para a placa.
	for peca: MeshInstance3D in find_children("*", "MeshInstance3D"):
		var miudo := peca.name in MIUDOS
		# Mão e sapato somem antes do tronco: 141 metros para cada metro de tamanho dá uns 4 pontos na tela.
		peca.visibility_range_end = 20.0 if miudo else clampf(141.0 * peca.get_aabb().size.length(), 25.0, 70.0)
		if miudo or peca.name in SEM_SOMBRA:
			peca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	tempo += delta
	# Respirar: o tronco sobe e desce 1 cm, devagar.
	var quadril := QUADRIL - DESCIDA * agachado
	%Tronco.position.y = quadril + 0.01 * sin(tempo * 2.0)
	%PernaE.position.y = quadril
	%PernaD.position.y = quadril
	if agachado > 0:
		# Uma perna para a frente e outra para trás. O cosseno mantém os pés no chão.
		var giro := acos(quadril / QUADRIL)
		%PernaE.rotation.x = -giro
		%PernaD.rotation.x = giro
	%Tronco.rotation.x = curvatura
	# O tremor da febre: uma onda rápida e pequena.
	%Tronco.rotation.z = 0.012 * tremor * sin(tempo * 38.0)


# Balança pernas e braços conforme a velocidade, em metros por segundo.
func animar(velocidade: float, delta: float) -> void:
	if posando:
		return
	fase += velocidade * PASSOS_POR_METRO * delta
	var balanco := sin(fase) * ABERTURA * clampf(velocidade / 3.0, 0.0, 1.3)
	%PernaE.rotation.x = balanco
	%PernaD.rotation.x = -balanco
	%BracoE.rotation.x = -balanco * 0.7
	%BracoD.rotation.x = balanco * 0.7 * (0.3 if tem_maleta else 1.0)


# Quem fica parado na rua tem corpo, para ninguém passar por dentro, e assunto, para conversar.
func ficar_na_rua(quem := "") -> void:
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.25
	capsula.height = 1.7 * scale.y
	dar_corpo(self, capsula, 0.85)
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
	dono.visibility_changed.connect(ligar)
	ligar.call()
	return corpo


func vestir() -> void:
	if not is_node_ready():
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


func pintar(cor: Color, pecas: Array) -> void:
	var tinta: Material = Materiais.pele(cor) if cor == cor_pele else Materiais.pano(cor)
	for peca: MeshInstance3D in pecas:
		peca.material_override = tinta
