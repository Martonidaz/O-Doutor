extends Node3D
# O corpo e o jeito de cada ser do folclore. Quem decide quando aparecem é vila/folclore.gd.

const Regras = preload("res://regras/folclore.gd")
const Movimento = preload("res://regras/movimento.gd")
const Pessoa = preload("res://vila/pessoa.tscn")
const Bicho = preload("res://vila/bicho.gd")
const Cavalo = preload("res://vila/cavalo.gd")
const Fogueira = preload("res://vila/fogueira.gd")
const Materiais = preload("res://vila/materiais.gd")

const TOCO := Vector3(-32, 0, 37)
const CEMITERIO := Vector3(-46, 0, -32)
const CRUZ := Vector3(-46, 0, -33.8)  # uma das pequenas
const ACUDE := Vector3(-46, 0, -5)
const JUAZEIRO := Vector3(-4.6, 0, 12.7)
const LUGARES := {"saci": Vector3(0, 0, 2), "caipora": TOCO + Vector3(0, 0, 1.6), "fulozinha": Vector3(50, 0, -34),
	"mula": Vector3(0.9, 0, -17.3), "lobisomem": Vector3(37, 0, 14.5), "fogo": CEMITERIO + Vector3(0, 0, 1.2),
	"mae_dagua": ACUDE + Vector3(6.3, 0, -2.6), "botija": JUAZEIRO}
# A volta da mula: rua principal, ruas de trás e as duas travessas. Ela descansa no poço, o primeiro ponto.
const VOLTA: Array[Vector3] = [Vector3(0.9, 0, -17.3), Vector3(0, 0, -0.8), Vector3(20, 0, -0.8), Vector3(20, 0, 14.5),
	Vector3(0, 0, 14.5), Vector3(-20, 0, 14.5), Vector3(-20, 0, -0.8), Vector3(0, 0, -0.8)]
const GALOPE := 8.5  # metros por segundo: Bento corre a 6
const DESCANSO := 7.0  # segundos no poço
const COICE := 20
const ENCRUZILHADAS: Array[Vector3] = [Vector3(37, 0, 14.5), Vector3(-37, 0, 14.5), Vector3(-37, 0, -19.75), Vector3(37, 0, -19.75)]
const CHEGOU_CORRENDO := 3.6  # metros por segundo: andar são 3
const PARADO := 4.0  # segundos quieto até o fogo se acalmar


# Só a chama e a luz, sem a lenha.
class Chama extends Fogueira:
	var cor := Color("ff8a2a")

	func _ready() -> void:
		chama(26, 0.7, 1.4, 0.34, Color(cor, 0.6), Color(cor.darkened(0.6), 0.0))
		chama(8, 1.3, 1.2, 0.04, cor.lightened(0.5), Color(cor, 0.0))
		luz.light_color = cor
		luz.omni_range = 7.0
		luz.position.y = 0.6
		add_child(luz)

	func apagar() -> void:
		hide()
		set_process(false)


var id := ""
var folclore: Node3D
var medico: CharacterBody3D
var pronto := true  # dá para falar com ele agora
var no_encontro := false
var relogio := 0.0
var trecho := 0  # o ponto da volta da mula, ou a encruzilhada do lobisomem
var corpo: Node3D  # o ser como aparece
var gente: Node3D  # quem ele é de verdade, se for outra pessoa
var fogo: Chama


func _ready() -> void:
	position = LUGARES[id]
	match id:
		"saci":
			position += folclore.centro()
			montar_saci()
		"caipora":
			montar_caipora()
		"fulozinha":
			corpo = pessoa({"cor_roupa": Color("4d6b3a"), "usa_saia": true, "usa_chapeu": false, "cor_pele": Color("9a6a48")}, 0.86)
			cabelo(corpo, Color("17110d"), 0.95)
			peca(Bicho.bola(0.06), Color("d8433a"), Vector3(-0.17, 0.24, 0.05), corpo.get_node("%Pescoco"))
		"mula":
			montar_mula()
		"lobisomem":
			montar_lobisomem()
		"fogo":
			pronto = false
			fogo = chama_de(Color("5aa8ff"), Vector3(0, 0.35, 0), self)
		"mae_dagua":
			corpo = pessoa({"cor_roupa": Color("3f7f86"), "usa_saia": true, "usa_chapeu": false, "cor_pele": Color("8f5d3d")})
			corpo.position.y = -0.78  # a água cobre até a cintura
			cabelo(corpo, Color("10151a"), 1.0)
		"botija":
			corpo = pessoa({"cor_roupa": Color("cfd4d8"), "usa_saia": true, "usa_veu": true, "usa_chapeu": false, "cor_pele": Color("b9b2ac")}, 0.92)
			corpo.position = Vector3(-1.1, 0, -0.9)
			corpo.rotation.y = 0.9
			corpo.hide()  # só aparece quando a enxada bate no pote


func _process(delta: float) -> void:
	relogio += delta
	if no_encontro:
		return
	var ate := medico.global_position - global_position
	ate.y = 0
	match id:
		"saci":
			rodopiar(delta)
		"fulozinha":
			if relogio > 4.5 and ate.length() < 70.0:
				relogio = 0.0
				Som.tocar("assobio", null, 1.0, Regras.volume_do_assobio(ate.length()))
		"mula":
			galopar(delta, ate)
		"lobisomem":
			espreitar(ate)
		"fogo":
			correr_atras(delta, ate)
		"mae_dagua":
			if relogio > 11.0 or is_equal_approx(relogio, delta):
				relogio = 0.1
				Som.tocar("canto_dagua", self, 1.0, 4.0)


# --- Jeito de cada um --------------------------------------------------------

# Duas ondas de ritmos diferentes: o caminho parece acaso e nunca sai da rua.
func rodopiar(delta: float) -> void:
	global_position = folclore.centro() + Vector3(1.9 * sin(relogio * 0.7), 0, -3.0 + 12.0 * sin(relogio * 0.19))
	for i in corpo.get_child_count():
		corpo.get_child(i).rotation.y += delta * (9.0 - i)
		corpo.get_child(i).position.x = 0.09 * i * sin(relogio * 3.0 + i * 0.7)


func galopar(delta: float, ate: Vector3) -> void:
	pronto = trecho == 0 and relogio < DESCANSO
	if pronto:
		corpo.animar(0.0, delta)
		corpo.pescoco.rotation.x = 0.7  # bebe, sem ter com quê
		return
	if trecho == 0:
		trecho = 1
		Som.tocar("cavalo", self, 0.7, 4.0)
	var falta := VOLTA[trecho % VOLTA.size()] - global_position
	falta.y = 0
	global_position += falta.normalized() * minf(GALOPE * delta, falta.length())
	rotation.y = lerp_angle(rotation.y, Movimento.giro_para(falta), Movimento.suavizar(6.0, delta))
	corpo.animar(GALOPE, delta)
	if falta.length() < 0.3:
		trecho = (trecho + 1) % VOLTA.size()
		relogio = 0.0
	if ate.length() < 1.3 and not has_meta("bateu"):
		set_meta("bateu", true)
		folclore.vila.perigo.sofrer(COICE)
		medico.velocity += ate.normalized() * 7.0
		get_tree().create_timer(3.0, false).timeout.connect(remove_meta.bind("bateu"))


func espreitar(ate: Vector3) -> void:
	corpo.rotation.y = lerp_angle(corpo.rotation.y, Movimento.giro_para(ate), 0.05)
	if relogio > 10.0:
		relogio = 0.0
		Som.tocar("uivo", self, 1.0, 6.0)
	if ate.length() < 9.0 and medico.get_real_velocity().length() > CHEGOU_CORRENDO:
		trecho = (trecho + 1) % ENCRUZILHADAS.size()
		Som.tocar("folhas", self, 0.6, 4.0)
		global_position = ENCRUZILHADAS[trecho]
		relogio = 7.0  # uiva logo, para dizer onde foi parar
		folclore.vila.noticias.text = folclore.textos.seres.lobisomem.fugiu


# Quem corre faz vento, e o vento puxa a chama. Quem para deixa o ar parado.
func correr_atras(delta: float, ate: Vector3) -> void:
	if pronto or ate.length() > 14.0:
		relogio = 0.0
		return
	var rapidez := medico.get_real_velocity().length()
	if rapidez > 0.3:
		relogio = 0.0
		if ate.length() > 1.0:
			global_position += ate.normalized() * minf(rapidez * 0.9, 5.0) * delta
		if not has_meta("avisou"):
			set_meta("avisou", true)
			folclore.vila.noticias.text = folclore.textos.seres.fogo.andando
	elif relogio > PARADO:
		pronto = true
		create_tween().set_trans(Tween.TRANS_SINE).tween_property(self, "global_position", CRUZ + Vector3(0, 0.45, 0), 1.6)


# --- O encontro --------------------------------------------------------------

# Mostra quem está ali de verdade, e devolve com quem Bento fala.
func revelar() -> Node3D:
	no_encontro = true
	match id:
		"saci":
			corpo.hide()
			gente.show()
			Som.tocar("folhas", self, 0.8)
			return gente
		"mula", "lobisomem":
			corpo.hide()
			gente.show()
			if fogo:
				fogo.apagar()
				Som.tocar("golpe", self, 1.6)
			return gente
		"botija":
			corpo.show()
			return corpo
		"fogo":
			return self
	return corpo


# Bento foi buscar alguma coisa, e o ser espera como estava.
func esperar_a_volta() -> void:
	no_encontro = false
	relogio = 0.0


# --- Corpos ------------------------------------------------------------------

func pessoa(veste: Dictionary, escala := 1.0, pai: Node3D = self) -> Node3D:
	var nova := Pessoa.instantiate()
	for campo: String in veste:
		nova.set(campo, veste[campo])
	nova.scale = Vector3.ONE * escala
	pai.add_child(nova)
	return nova


func peca(forma: Mesh, cor: Color, lugar: Vector3, pai: Node3D, graus := Vector3.ZERO) -> MeshInstance3D:
	var nova := MeshInstance3D.new()
	nova.mesh = forma
	nova.material_override = Materiais.pano(cor)
	nova.position = lugar
	nova.rotation_degrees = graus
	pai.add_child(nova)
	return nova


# Cabelo comprido: três mechas que descem pelas costas.
func cabelo(de_quem: Node3D, cor: Color, comprimento: float) -> void:
	de_quem.get_node("%Cabelo").material_override = Materiais.pano(cor)
	for x: float in [-0.1, 0.0, 0.1]:
		peca(Bicho.capsula(0.075, comprimento), cor, Vector3(x, 0.28 - comprimento / 2, -0.13), de_quem.get_node("%Pescoco"), Vector3(-6, 0, x * 40))


func chama_de(cor: Color, lugar: Vector3, pai: Node3D) -> Chama:
	var nova := Chama.new()
	nova.cor = cor
	nova.position = lugar
	pai.add_child(nova)
	return nova


func montar_saci() -> void:
	corpo = Node3D.new()
	add_child(corpo)
	var poeira := StandardMaterial3D.new()
	poeira.albedo_color = Color("d9b27c", 0.3)
	poeira.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	poeira.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in 7:
		# Um funil: cada anel é mais largo que o de baixo, e achatado, para o giro aparecer.
		var anel := CylinderMesh.new()
		anel.top_radius = 0.22 + 0.13 * i
		anel.bottom_radius = 0.12 + 0.13 * i
		anel.height = 0.42
		anel.radial_segments = 9
		anel.cap_top = false
		anel.cap_bottom = false
		var novo := MeshInstance3D.new()
		novo.mesh = anel
		novo.material_override = poeira
		novo.position.y = 0.2 + 0.38 * i
		novo.scale.z = 0.7
		novo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		corpo.add_child(novo)
	gente = pessoa({"cor_roupa": Color("4a2f22"), "cor_calca": Color("b03a2e"), "usa_chapeu": false, "cor_pele": Color("4a2f22")}, 0.68)
	gente.get_node("%PernaD").hide()
	var gorro: Node3D = gente.get_node("%Pescoco")
	peca(Bicho.bola(0.17), Color("c8281e"), Vector3(0, 0.27, -0.01), gorro).scale.y = 0.75
	peca(Bicho.cone(0.11, 0.3), Color("c8281e"), Vector3(0, 0.44, -0.07), gorro, Vector3(-32, 0, 0))
	gente.hide()


func montar_caipora() -> void:
	var caititu := Node3D.new()
	add_child(caititu)
	var pelo := Color("4a423c")
	peca(Bicho.capsula(0.27, 1.0), pelo, Vector3(0, 0.52, 0), caititu, Vector3(90, 0, 0))
	peca(Bicho.capsula(0.2, 0.55), pelo.lightened(0.08), Vector3(0, 0.55, 0.55), caititu, Vector3(78, 0, 0))
	peca(Bicho.capsula(0.1, 0.34), pelo.darkened(0.25), Vector3(0, 0.46, 0.84), caititu, Vector3(84, 0, 0))
	peca(Bicho.capsula(0.24, 0.5), Color("c9bfae"), Vector3(0, 0.57, 0.3), caititu)  # a coleira clara que dá nome ao bicho
	for lado: float in [1.0, -1.0]:
		peca(Bicho.cone(0.06, 0.13), pelo, Vector3(0.11 * lado, 0.76, 0.52), caititu)
		peca(Bicho.bola(0.022), Color.BLACK, Vector3(0.13 * lado, 0.6, 0.72), caititu)
		for z: float in [0.32, -0.32]:
			peca(Bicho.capsula(0.055, 0.42), pelo.darkened(0.2), Vector3(0.14 * lado, 0.2, z), caititu)
	corpo = pessoa({"cor_roupa": Color("3f5a34"), "cor_calca": Color("5c3a26"), "usa_chapeu": false, "cor_pele": Color("5c3a26")}, 0.62)
	corpo.position = Vector3(0, 0.33, -0.05)
	corpo.posando = true
	corpo.get_node("%PernaE").rotation = Vector3(-0.7, 0, 0.6)
	corpo.get_node("%PernaD").rotation = Vector3(-0.7, 0, -0.6)
	cabelo(corpo, Color("d1491f"), 0.6)
	for i in 5:
		peca(Bicho.cone(0.07, 0.3), Color("e2642a"), Vector3(-0.14 + 0.07 * i, 0.36, 0), corpo.get_node("%Pescoco"), Vector3(-15, 0, 24 - 12 * i))
	rotation.y = PI  # do outro lado do toco, olhando para quem chega


func montar_mula() -> void:
	corpo = Cavalo.new()
	corpo.cor = Color("2c2422")
	corpo.de_sela = false
	add_child(corpo)
	for i in corpo.pescoco.get_child_count():
		corpo.pescoco.get_child(i).visible = i == 0  # fica só o pescoço, sem a cabeça
	fogo = chama_de(Color("ff7a22"), Vector3(0, 0.5, 0.32), corpo.pescoco)
	var ferro := CylinderMesh.new()
	ferro.top_radius = 0.17
	ferro.bottom_radius = 0.17
	ferro.height = 0.05
	peca(ferro, Color("8a8f94"), Vector3(0, 0.45, 0.28), corpo.pescoco, Vector3(33, 0, 0))
	gente = pessoa({"cor_roupa": Color("e6dfd0"), "usa_saia": true, "usa_chapeu": false, "cor_pele": Color("9a6a48")})
	cabelo(gente, Color("241812"), 0.6)
	gente.tremor = 0.6
	gente.hide()


func montar_lobisomem() -> void:
	corpo = pessoa({"cor_roupa": Color("2e2723"), "cor_calca": Color("28211e"), "usa_chapeu": false, "cor_pele": Color("332a25")}, 1.08)
	corpo.curvatura = 0.95
	corpo.agachado = 0.8
	corpo.posando = true
	for braco: String in ["%BracoE", "%BracoD"]:
		corpo.get_node(braco).rotation_degrees.x = -62.0
	var cabeca: Node3D = corpo.get_node("%Pescoco")
	cabeca.rotation.x = -0.8  # levanta o focinho, de quatro
	peca(Bicho.capsula(0.075, 0.3), Color("2a221e"), Vector3(0, 0.1, 0.22), cabeca, Vector3(90, 0, 0))
	for lado: float in [1.0, -1.0]:
		peca(Bicho.cone(0.055, 0.22), Color("2a221e"), Vector3(0.1 * lado, 0.34, -0.02), cabeca, Vector3(0, 0, -14 * lado))
		var olho := peca(Bicho.bola(0.022), Color("ffd23c"), Vector3(0.06 * lado, 0.17, 0.17), cabeca)
		var brilho := StandardMaterial3D.new()
		brilho.albedo_color = Color("ffd23c")
		brilho.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		olho.material_override = brilho
	# De perto, é um homem doente: amarelo, sem chapéu e descalço.
	gente = pessoa({"cor_roupa": Color("8d8468"), "cor_calca": Color("5a5140"), "usa_chapeu": false, "cor_pele": Color("cfb35e")}, 0.97)
	gente.curvatura = 0.3
	gente.hide()
