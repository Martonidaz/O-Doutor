extends Node3D
# O cenário da estrada: serve de fundo ao menu inicial e às cenas da abertura.

const Materiais = preload("res://vila/materiais.gd")
const Cacto = preload("res://vila/cacto.tscn")
const Pessoa = preload("res://vila/pessoa.tscn")
const VOLTA := 24.0  # metros: a cada tanto a paisagem se repete

# Cada hora do dia: céu, horizonte, cor e força do sol, altura do sol em graus, luz de fundo.
const HORAS := {
	"tarde": [Color("6d6f96"), Color("f0a860"), Color("ffb070"), 0.75, -16.0, 0.42],
	"noite": [Color("070b1c"), Color("1a2340"), Color("8ea6e0"), 0.18, -50.0, 0.22],
	"manha": [Color("7fa3c4"), Color("f3cfa0"), Color("ffe0b0"), 0.6, -28.0, 0.4],
	"dia": [Color("5f93b8"), Color("f0cf9c"), Color("ffe9c9"), 0.6, -48.0, 0.4],
}

var ceu := ProceduralSkyMaterial.new()
var ambiente := Environment.new()
var sol := DirectionalLight3D.new()


func _ready() -> void:
	ambiente.background_mode = Environment.BG_SKY
	ambiente.sky = Sky.new()
	ambiente.sky.sky_material = ceu
	ambiente.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	ambiente.fog_enabled = true
	ambiente.fog_mode = Environment.FOG_MODE_DEPTH
	ambiente.fog_density = 0.7
	ambiente.fog_sky_affect = 0.0
	ambiente.fog_depth_begin = 25.0
	ambiente.fog_depth_end = 110.0
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	var mundo := WorldEnvironment.new()
	mundo.environment = ambiente
	add_child(mundo)
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 40.0
	add_child(sol)
	plano(Vector2(300, 300), 0.0, Materiais.areia())
	plano(Vector2(3.4, 300), 0.01, Materiais.areia(Color("dcb27c")))
	for volta in range(-4, 5):
		for item: Array in [[-4.5, 3.0, 1.0], [5.5, 9.0, 1.3], [-9.0, 14.0, 1.5], [8.5, 19.0, 0.9], [-6.0, 21.0, 0.8], [14.0, 2.0, 1.4]]:
			var cacto := Cacto.instantiate()
			cacto.position = Vector3(item[0], 0, item[1] + volta * VOLTA)
			cacto.rotation.y = item[0]
			cacto.scale = Vector3.ONE * item[2]
			add_child(cacto)
	for i in 9:
		morro(Vector3(-90 + 24 * i, 0, -95 - 13 * (i % 3)), 26.0 + 7 * (i % 4), 13.0 + 5 * (i % 3))
	hora("tarde")


func plano(tamanho: Vector2, altura: float, material: Material) -> void:
	var forma := PlaneMesh.new()
	forma.size = tamanho
	forma.material = material
	var chao := MeshInstance3D.new()
	chao.mesh = forma
	chao.position.y = altura
	add_child(chao)


func morro(lugar: Vector3, raio: float, altura: float) -> void:
	var forma := SphereMesh.new()
	forma.radius = raio
	forma.height = altura * 2
	forma.material = Materiais.areia(Color("a9795a"))
	var monte := MeshInstance3D.new()
	monte.mesh = forma
	monte.position = lugar
	add_child(monte)


func hora(nome: String) -> void:
	var luz: Array = HORAS[nome]
	ceu.sky_top_color = luz[0]
	ceu.sky_horizon_color = luz[1]
	ceu.ground_horizon_color = luz[1]
	ceu.ground_bottom_color = luz[1].darkened(0.4)
	ambiente.fog_light_color = luz[1]
	ambiente.ambient_light_color = luz[1].lerp(Color.WHITE, 0.3)
	ambiente.ambient_light_energy = luz[5]
	sol.light_color = luz[2]
	sol.light_energy = luz[3]
	sol.rotation_degrees = Vector3(luz[4], 140, 0)


func pessoa(lugar: Vector3, giro: float, aparencia: Dictionary) -> Node3D:
	var nova := Pessoa.instantiate()
	for campo: String in aparencia:
		nova.set(campo, aparencia[campo])
	nova.position = lugar
	nova.rotation.y = giro
	add_child(nova)
	return nova


const BENTO := {"cor_roupa": Color("7a6248"), "cor_calca": Color("4a4038"), "cor_pele": Color("c08d66"), "usa_chapeu": false, "tem_maleta": true}
const DOUTOR := {"cor_roupa": Color("343a46"), "cor_calca": Color("4a4038"), "cor_pele": Color("d8ad8a"), "cor_chapeu": Color("1d1a1a")}
