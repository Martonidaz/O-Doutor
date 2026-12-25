extends "res://vila/fogueira.gd"
# Chamas sem lenha: as que pegam numa roupa, ou num canto da sala. É a fogueira da praça, só com o fogo.

var altura := 1.3  # metros que a chama sobe por segundo
var largura := 0.3  # o tamanho de cada chama
var quantas := 22
var fumaca := false
var no_corpo := false  # em volta de uma pessoa: a chama nasce por fora, da saia aos ombros
var clareia := true  # a luz pesa no celular: numa sala, só dois focos têm


func _ready() -> void:
	# No corpo a cor é mais cheia: de noite, no clarão do chão, a chama fraca some.
	chama(quantas, 0.7, altura, largura, Color("ff7a1ae8") if no_corpo else Color("ff8a2a90"), Color("c0300800"))
	if fumaca:
		chama(9, 2.6, 1.3, 1.1, Color(0.16, 0.13, 0.12, 0.2), Color(0.2, 0.18, 0.17, 0.0))
		var nuvem: CPUParticles3D = get_child(1)
		nuvem.material_override.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
		nuvem.position.y = 1.2
		# A fumaça engorda enquanto sobe. A chama, ao contrário, afina.
		nuvem.scale_amount_curve.set_point_value(0, 0.35)
		nuvem.scale_amount_curve.set_point_value(1, 1.6)
	for fogo: CPUParticles3D in get_children():
		fogo.emission_sphere_radius = largura * 0.9
		if no_corpo:
			# Um anel em pé: nascendo no meio do corpo, a chama ficaria escondida dentro dele.
			fogo.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
			fogo.emission_ring_axis = Vector3.UP
			fogo.emission_ring_radius = 0.42
			fogo.emission_ring_inner_radius = 0.28
			fogo.emission_ring_height = 1.0
			fogo.local_coords = true  # vai junto com quem corre
		fogo.preprocess = fogo.lifetime  # já nasce aceso
		fogo.restart()  # ela começou a contar em add_child, antes de saber disso
	if clareia:
		luz.light_color = Color("ff8a35")
		luz.omni_range = 5.0
		luz.position.y = 0.9
		luz.shadow_enabled = false
		add_child(luz)


# Para de soltar chama e some quando a última se apagar.
func morrer() -> void:
	for parte in get_children():
		if parte is CPUParticles3D:
			parte.emitting = false
	luz.hide()
	get_tree().create_timer(2.6).timeout.connect(queue_free)
