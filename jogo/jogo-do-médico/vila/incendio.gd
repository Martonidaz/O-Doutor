extends "res://vila/fogueira.gd"
# Um fogo que cresce, estraga e morre com água. Serve para uma casa e para um caixote.
# "forca" é o tamanho das chamas e "dano" é o que já se perdeu. Os dois vão de 0 a 1.

signal acabou

const CRESCE := 0.016  # por segundo: do nada ao máximo em um minuto
const QUEIMA := 0.011  # dano por segundo com o fogo no máximo: uma casa inteira leva um minuto e meio
const CHUVA := 0.09  # quanto a chuva tira por segundo
const BALDE := 0.34
const FRACO := 0.3  # a força com que começa

var forca := FRACO
var dano := 0.0
var tamanho := Vector3(4.0, 3.0, 3.0)  # o que está queimando
var pressa := 1.0  # um caixote queima mais depressa que uma casa
var lugar := ""  # a chave da obra que ele vai deixar: "casa:8". Vazio se não deixa nada
var dono := ""
var de_proposito := false  # foi o médico quem pôs
var baldes := 0  # quantos o médico jogou
var visto := false
var chove := false
var chamas: Array[CPUParticles3D] = []
var estalo := 0.0
var apagado := false


func _ready() -> void:
	var largo := maxf(tamanho.x, tamanho.z)
	chama(int(12 * largo) + 10, 0.9, tamanho.y * 0.9 + 0.6, 0.26 * largo ** 0.7, Color("ff8a2a90"), Color("c0300800"))
	chama(10, 2.2, tamanho.y + 0.5, 0.05, Color("ffd080"), Color("ff502000"))
	chama(int(4 * largo) + 5, 4.0, tamanho.y + 0.4, 0.5 * largo ** 0.7, Color(0.13, 0.11, 0.1, 0.4), Color(0.3, 0.28, 0.27, 0.0))
	for fogo: CPUParticles3D in get_children():
		fogo.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		fogo.emission_box_extents = tamanho * Vector3(0.5, 0.4, 0.5)
		fogo.position.y = tamanho.y * 0.5
		fogo.visibility_range_end = 140.0
		chamas.append(fogo)
	# A fumaça escurece o que está atrás. As chamas clareiam.
	var fumaca: StandardMaterial3D = chamas[2].material_override
	# Numa construção, as chamas saem pela frente e pelo telhado: lá dentro, a parede as esconderia.
	if tamanho.x > 2.0:
		for i in 2:
			chamas[i].position = Vector3(0, tamanho.y * 0.45, tamanho.z * 0.5 + 0.2)
			chamas[i].emission_box_extents = Vector3(tamanho.x * 0.45, tamanho.y * 0.4, 0.1)
		chama(40, 0.9, 2.6, 0.75, Color("ff8a2a90"), Color("c0300800"))
		var no_telhado: CPUParticles3D = get_child(3)
		no_telhado.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		no_telhado.emission_box_extents = Vector3(tamanho.x * 0.45, 0.2, tamanho.z * 0.4)
		no_telhado.position.y = tamanho.y + 1.0
		chamas.append(no_telhado)
	fumaca.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	chamas[2].position.y = tamanho.y
	chamas[2].scale_amount_curve.set_point_value(0, 0.4)
	chamas[2].scale_amount_curve.set_point_value(1, 1.4)
	for fogo in chamas:
		fogo.preprocess = fogo.lifetime  # já começa com todas no ar: as que não nasceram apareceriam juntas num ponto
	luz.light_color = Color("ff8a35")
	luz.omni_range = 5.0 + 3.0 * largo
	luz.position.y = tamanho.y * 0.7
	luz.position.z = tamanho.z * 0.6
	luz.shadow_enabled = false
	add_child(luz)
	mostrar()


# Uma conta por quadro: a força muda, e o estrago soma força x tempo.
static func passo(agora: float, chovendo: bool, delta: float) -> float:
	return clampf(agora + (-CHUVA if chovendo else CRESCE) * delta, 0.0, 1.0)


func arder(delta: float) -> void:
	if apagado:
		return
	forca = passo(forca, chove, delta)
	dano = minf(dano + QUEIMA * forca * pressa * delta, 1.0)
	mostrar()
	estalo -= delta
	if estalo <= 0:
		estalo = randf_range(0.5, 1.4)
		Som.tocar("madeira", self, randf_range(0.5, 0.8), -6.0)
	if forca <= 0 or dano >= 1:
		apagar()


func molhar(quanto: float) -> void:
	forca = maxf(forca - quanto, 0.0)
	Som.tocar("liquido", self, 0.8)
	if forca <= 0:
		apagar()


func mostrar() -> void:
	for fogo in chamas:
		fogo.scale = Vector3.ONE * (0.45 + 0.55 * forca)


# A chama some na hora, e a fumaça ainda sobe um pouco.
func apagar() -> void:
	if apagado:
		return
	apagado = true
	forca = 0.0
	for fogo in chamas:
		fogo.emitting = false
	luz.hide()
	acabou.emit()
	get_tree().create_timer(4.0).timeout.connect(queue_free)


# Aqui só treme a luz. Quem faz o fogo andar é vila/borboleta.gd, que sabe quando o jogo está parado numa conversa.
func _process(delta: float) -> void:
	tempo += delta
	luz.light_energy = forca * (2.6 + 0.4 * sin(tempo * 9.0) + 0.3 * sin(tempo * 23.7))
