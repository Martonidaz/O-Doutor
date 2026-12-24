extends Node3D
# O corpo e o jeito de cada ser do folclore. Quem decide quando aparecem é vila/folclore.gd.

const Regras = preload("res://regras/folclore.gd")
const Movimento = preload("res://regras/movimento.gd")
const Pessoa = preload("res://vila/pessoa.tscn")
const Bicho = preload("res://vila/bicho.gd")
const Cavalo = preload("res://vila/cavalo.gd")
const Fogueira = preload("res://vila/fogueira.gd")
const Materiais = preload("res://vila/materiais.gd")

const TOCO := Vector3(-22, 0, 45)
const CEMITERIO := Vector3(-46, 0, -32)
const CRUZ := Vector3(-46, 0, -33.8)  # uma das pequenas
const ACUDE := Vector3(-46, 0, -5)
const JUAZEIRO := Vector3(-4.6, 0, 12.7)
const LUGARES := {"saci": Vector3(0, 0, 2), "caipora": TOCO + Vector3(0, 0, 1.6), "fulozinha": Vector3(50, 0, -34),
	"mula": Vector3(0.9, 0, -17.3), "lobisomem": Vector3(37, 0, 14.5), "fogo": CEMITERIO + Vector3(0, 0, 1.2),
	"mae_dagua": ACUDE + Vector3(6.3, 0, -2.6), "botija": JUAZEIRO,
	"moca": Vector3(3.6, 0, 64), "papa_figo": Vector3(1.4, 0, 130), "mae_da_lua": Vector3(-24, 0, 138),
	"cabriola": Vector3(31, 0, 209.6), "corpo_seco": Vector3(-9, 0, 200), "mae_do_ouro": Vector3(16, 0, 276),
	"labatut": Vector3(-30, 0, 282)}
# A volta da mula: rua principal, ruas de trás e as duas travessas. Ela descansa no poço, o primeiro ponto.
const VOLTA: Array[Vector3] = [Vector3(0.9, 0, -17.3), Vector3(0, 0, -0.8), Vector3(20, 0, -0.8), Vector3(20, 0, 14.5),
	Vector3(0, 0, 14.5), Vector3(-20, 0, 14.5), Vector3(-20, 0, -0.8), Vector3(0, 0, -0.8)]
const GALOPE := 8.5  # metros por segundo: Bento corre a 6
const DESCANSO := 7.0  # segundos no poço
const COICE := 20
const ENCRUZILHADAS: Array[Vector3] = [Vector3(37, 0, 14.5), Vector3(-37, 0, 14.5), Vector3(-37, 0, -19.75), Vector3(37, 0, -19.75)]
const CHEGOU_CORRENDO := 3.6  # metros por segundo: andar são 3
const PORTAS: Array[Vector3] = [Vector3(31, 0, 209.6), Vector3(39, 0, 209.6), Vector3(39, 0, 220.4), Vector3(31, 0, 220.4)]  # as do arraial
const NA_PORTA := 7.0  # segundos batendo em cada uma
const POUSOS: Array[Vector3] = [Vector3(16, 0, 276), Vector3(30, 0, 262), Vector3(29, 0, 277)]  # em volta da mina
const VOO := 6.0  # segundos no ar
const POUSADA := 9.0  # segundos no chão
const OUVIDO := 24.0  # metros: até onde o Labatut escuta quem corre
const INVESTIDA := 5.2  # metros por segundo: um pouco menos que Bento correndo
const NAS_COSTAS := 2.4  # metros por segundo que o corpo-seco anda quando ninguém olha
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
	if id == "mae_dagua":
		# O açude encolhe na seca. Ela fica sempre à mesma distância da margem, contada em tamanho de açude.
		position = ACUDE + (position - ACUDE) * folclore.vila.get_node("Mapa").arredores.agua.scale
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
		"moca":
			corpo = pessoa({"cor_roupa": Color("f2efe6"), "cor_calca": Color("f2efe6"), "usa_saia": true, "usa_chapeu": false, "cor_pele": Color("cdb9a8")}, 0.95)
			cabelo(corpo, Color("17110d"), 0.7)
			peca(caixa(Vector3(0.34, 0.1, 0.26)), Color("dcd3c0"), Vector3(0, 1.08, 0.24), corpo)
			rotation.y = -PI / 2  # de frente para a estrada
		"papa_figo":
			montar_papa_figo()
		"mae_da_lua":
			montar_mae_da_lua()
		"cabriola":
			montar_cabriola()
		"corpo_seco":
			montar_corpo_seco()
		"mae_do_ouro":
			pronto = false
			fogo = chama_de(Color("ffc93c"), Vector3(0, 0.35, 0), self)
			fogo.luz.omni_range = 14.0
			gente = pessoa({"cor_roupa": Color("f6e7b0"), "cor_calca": Color("f6e7b0"), "usa_saia": true, "usa_chapeu": false, "cor_pele": Color("c8926b")}, 1.05)
			cabelo(gente, Color("ffc93c"), 1.1)
			gente.hide()
		"labatut":
			montar_labatut()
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
		"papa_figo":
			passar_na_rua(delta, ate)
		"mae_da_lua":
			fingir_de_toco(ate)
		"cabriola":
			bater_nas_portas(delta)
		"corpo_seco":
			andar_sem_ser_visto(delta, ate)
		"mae_do_ouro":
			voar()
		"labatut":
			escutar(delta, ate)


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


# Sobe e desce a rua de Pedra Branca. Com gente perto ele para e toca a sineta, para avisar.
func passar_na_rua(delta: float, ate: Vector3) -> void:
	if relogio > 3.5:
		relogio = 0.0
		Som.tocar("sino", self, 2.3, -4.0)
	if ate.length() < 5.0:
		rotation.y = lerp_angle(rotation.y, Movimento.giro_para(ate), Movimento.suavizar(4.0, delta))
		corpo.animar(0.0, delta)
		return
	var falta := LUGARES.papa_figo + Vector3(0, 0, 13.0 if trecho == 0 else -13.0) - global_position
	andar_ate(falta, 0.8, delta)
	if falta.length() < 0.3:
		trecho = 1 - trecho


# De longe canta. De perto fecha os olhos e vira toco, até você ficar quieto.
func fingir_de_toco(ate: Vector3) -> void:
	if pronto:
		if ate.length() > 9.0:
			abrir_os_olhos(false)
		return
	if ate.length() > 6.0:
		if relogio > 9.0 or not has_meta("cantou"):
			set_meta("cantou", true)
			relogio = 0.0
			Som.tocar("canto_da_lua", self, 1.0, 5.0)
	elif medico.get_real_velocity().length() > 0.3:
		relogio = 0.0
		avisar_uma_vez("andando")
	elif relogio > PARADO:
		abrir_os_olhos(true)


func abrir_os_olhos(abertos: bool) -> void:
	pronto = abertos
	relogio = 0.0
	for olho: Node3D in gente.get_children():
		olho.visible = abertos


func bater_nas_portas(delta: float) -> void:
	var falta := PORTAS[trecho] - global_position
	falta.y = 0
	if falta.length() > 0.3:
		relogio = 0.0
		andar_ate(falta, 1.7, delta)
		return
	# As duas primeiras portas ficam ao norte do terreiro, e as outras duas ao sul.
	rotation.y = lerp_angle(rotation.y, PI if trecho < 2 else 0.0, Movimento.suavizar(6.0, delta))
	if not has_meta("bateu"):
		set_meta("bateu", true)
		Som.tocar("bater", self, 0.8, 2.0)
	if relogio > NA_PORTA:
		Som.tocar("bode", self, 0.6, 2.0)
		remove_meta("bateu")
		trecho = (trecho + 1) % PORTAS.size()


# A câmera vê o que cabe na pirâmide à frente dela. Fora da pirâmide, ele anda.
func andar_sem_ser_visto(delta: float, ate: Vector3) -> void:
	var camera := get_viewport().get_camera_3d()
	if folclore.vila.conversando or ate.length() > 30.0 or camera == null:
		return
	if camera.is_position_in_frustum(global_position + Vector3.UP) or camera.is_position_in_frustum(global_position + Vector3.UP * 2.0):
		return
	if not has_meta("andou"):
		set_meta("andou", true)
		Som.tocar("madeira", self, 0.6, 2.0)
	rotation.y = Movimento.giro_para(ate)
	global_position += ate.normalized() * minf(NAS_COSTAS * delta, maxf(0.0, ate.length() - 1.0))
	# Bento é visto por trás: chegar até a câmera já é chegar às costas dele.
	if ate.length() < camera.global_position.distance_to(medico.global_position) + 0.5:
		folclore.vila.perigo.sofrer(8)
		Som.tocar("madeira", self, 0.6, 4.0)
		folclore.anotar(folclore.textos.seres.corpo_seco.encostou)
		global_position = LUGARES.corpo_seco
		remove_meta("andou")


func voar() -> void:
	if pronto:
		if relogio > POUSADA:
			pronto = false
			relogio = 0.0
		return
	var parte := minf(relogio / VOO, 1.0)
	global_position = Regras.voo(POUSOS[trecho], POUSOS[(trecho + 1) % POUSOS.size()], parte, 9.0)
	if parte == 1.0:
		trecho = (trecho + 1) % POUSOS.size()
		pronto = true
		relogio = 0.0


# Um olho só, e ouvido por dois: quem corre por perto chama o gigante.
func escutar(delta: float, ate: Vector3) -> void:
	var ouviu := ate.length() < OUVIDO and medico.get_real_velocity().length() > CHEGOU_CORRENDO
	if folclore.vila.conversando or has_meta("bateu"):
		corpo.animar(0.0, delta)
		return
	if ouviu:
		relogio = 0.0
		avisar_uma_vez("ouviu")
	if relogio > 1.5 or not has_meta("ouviu"):  # um segundo e meio depois do último barulho, ele se perde
		corpo.animar(0.0, delta)
		return
	andar_ate(ate, INVESTIDA, delta)
	if ate.length() < 1.6:
		set_meta("bateu", true)
		folclore.vila.perigo.sofrer(15)
		medico.velocity += ate.normalized() * 7.0
		get_tree().create_timer(4.0, false).timeout.connect(remove_meta.bind("bateu"))


func andar_ate(falta: Vector3, rapidez: float, delta: float) -> void:
	falta.y = 0
	global_position += falta.normalized() * minf(rapidez * delta, falta.length())
	rotation.y = lerp_angle(rotation.y, Movimento.giro_para(falta), Movimento.suavizar(6.0, delta))
	if corpo.has_method("animar"):
		corpo.animar(rapidez, delta)


func avisar_uma_vez(qual: String) -> void:
	if not has_meta(qual):
		set_meta(qual, true)
		folclore.anotar(folclore.textos.seres[id][qual])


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
		"mae_do_ouro":
			gente.show()
			fogo.position.z = -0.7  # a luz fica atrás dela
			return gente
		"mae_da_lua":
			return self
		"labatut":
			corpo.agachado = 1.0  # um joelho no chão, para o olho ficar na altura do seu
			corpo.curvatura = 0.75
		"fogo":
			return self
	return corpo


# Bento foi buscar alguma coisa, e o ser espera como estava.
func esperar_a_volta() -> void:
	no_encontro = false
	relogio = 0.0
	if id == "labatut":
		corpo.agachado = 0.0
		corpo.curvatura = 0.12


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


func caixa(tamanho: Vector3) -> BoxMesh:
	var forma := BoxMesh.new()
	forma.size = tamanho
	return forma


# Olho que se vê no escuro: a cor não depende da luz da rua.
func olho_aceso(raio: float, cor: Color, lugar: Vector3, pai: Node3D) -> MeshInstance3D:
	var olho := peca(Bicho.bola(raio), cor, lugar, pai)
	var brilho := StandardMaterial3D.new()
	brilho.albedo_color = cor
	brilho.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	olho.material_override = brilho
	return olho


func montar_papa_figo() -> void:
	corpo = pessoa({"cor_roupa": Color("5d5140"), "cor_calca": Color("463c30"), "cor_chapeu": Color("6a5a40"), "cor_pele": Color("a9744f")}, 0.95)
	corpo.curvatura = 0.4
	var tronco: Node3D = corpo.get_node("%Tronco")
	peca(Bicho.bola(0.3), Color("b39a6b"), Vector3(0.05, 0.42, -0.34), tronco).scale = Vector3(0.9, 1.2, 0.8)
	peca(Bicho.capsula(0.1, 0.34), Color("cfcac0"), Vector3(0, 0.02, 0.13), corpo.get_node("%Pescoco"))  # a barba


# Um toco com asas da mesma cor. "gente" guarda só os olhos, que abrem depois.
func montar_mae_da_lua() -> void:
	pronto = false
	var casca := Color("6e6458")
	corpo = Node3D.new()
	add_child(corpo)
	var tronco := CylinderMesh.new()
	tronco.top_radius = 0.13
	tronco.bottom_radius = 0.2
	tronco.height = 1.2
	tronco.radial_segments = 8
	peca(tronco, casca, Vector3(0, 0.6, 0), corpo)
	peca(Bicho.capsula(0.12, 0.52), casca.lightened(0.06), Vector3(0, 1.36, 0.02), corpo, Vector3(-8, 0, 0))
	peca(Bicho.bola(0.125), casca, Vector3(0, 1.62, 0.02), corpo)
	peca(Bicho.cone(0.035, 0.1), casca.darkened(0.4), Vector3(0, 1.6, 0.14), corpo, Vector3(100, 0, 0))
	peca(Bicho.cone(0.07, 0.5), casca.darkened(0.12), Vector3(0, 1.0, -0.13), corpo, Vector3(172, 0, 0))
	gente = Node3D.new()
	add_child(gente)
	for lado: float in [1.0, -1.0]:
		olho_aceso(0.05, Color("ffd23c"), Vector3(0.066 * lado, 1.65, 0.095), gente).hide()
		olho_aceso(0.02, Color("14100c"), Vector3(0.07 * lado, 1.65, 0.137), gente).hide()
	rotation.y = PI / 2


# O bode do cavalo.gd, em pé nas patas de trás, com um lenço no pescoço.
func montar_cabriola() -> void:
	corpo = Node3D.new()
	add_child(corpo)
	var cabra := Cavalo.bode(Color("e6dfd2"))
	corpo.add_child(cabra)
	cabra.corpo.collision_layer = 0  # ela atravessa o terreiro, e não pode empurrar ninguém
	cabra.scale = Vector3(0.72, 0.72, 0.62)
	cabra.rotation_degrees.x = -58.0
	cabra.position = Vector3(0, 0.62, 0.62)
	cabra.pescoco.rotation_degrees.x = 52.0
	for lado: float in [1.0, -1.0]:
		olho_aceso(0.045, Color("ff5a1f"), Vector3(0.11 * lado, 0.61, 0.5), cabra.pescoco)
	peca(Bicho.bola(0.21), Color("b03a2e"), Vector3(0, 0.22, 0.14), cabra.pescoco).scale.y = 0.45


func montar_corpo_seco() -> void:
	corpo = pessoa({"cor_roupa": Color("6b5a47"), "cor_calca": Color("5c4d3d"), "usa_chapeu": false, "cor_pele": Color("6b5a47")}, 1.06)
	corpo.scale.x *= 0.62
	corpo.scale.z *= 0.62
	corpo.posando = true
	# Os braços para cima, como galhos, e gravetos onde haveria cabelo.
	corpo.get_node("%BracoE").rotation_degrees = Vector3(-10, 0, 150)
	corpo.get_node("%BracoD").rotation_degrees = Vector3(12, 0, -128)
	var cabeca: Node3D = corpo.get_node("%Pescoco")
	cabeca.get_node("%Cabelo").hide()
	for i in 6:
		peca(Bicho.capsula(0.022, 0.5 + 0.12 * (i % 3)), Color("5c4d3d"), Vector3(-0.14 + 0.056 * i, 0.5, -0.02), cabeca, Vector3(14 - 9 * (i % 4), 0, 38 - 15 * i))


func montar_labatut() -> void:
	corpo = pessoa({"cor_roupa": Color("27324f"), "cor_calca": Color("8f8a7c"), "usa_chapeu": false, "cor_pele": Color("9a7a5c")}, 1.75)
	corpo.curvatura = 0.12
	var cabeca: Node3D = corpo.get_node("%Pescoco")
	for miudo: String in ["OlhoE", "OlhoD", "BrancoE", "BrancoD", "SobrancelhaE", "SobrancelhaD"]:
		cabeca.find_child(miudo).visibility_range_end = 0.01  # um olho só, na testa
	olho_aceso(0.075, Color("f4ecd2"), Vector3(0, 0.27, 0.13), cabeca)
	olho_aceso(0.034, Color("a3261c"), Vector3(0, 0.27, 0.19), cabeca)
	for lado: float in [1.0, -1.0]:
		peca(Bicho.cone(0.028, 0.16), Color("efe6cf"), Vector3(0.055 * lado, 0.1, 0.17), cabeca, Vector3(14, 0, 0))
	for i in 7:
		peca(Bicho.cone(0.05, 0.26), Color("2a1e17"), Vector3(-0.15 + 0.05 * i, 0.38, -0.03), cabeca, Vector3(-20, 0, 36 - 12 * i))
	for i in 3:
		olho_aceso(0.028, Color("d9b23c"), Vector3(0.05, 0.42 - 0.13 * i, 0.15), corpo.get_node("%Tronco"))  # os botões
	cabelo(corpo, Color("2a1e17"), 0.5)
	rotation.y = PI / 2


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
	var caititu := Bicho.new()  # o mesmo porco-do-mato que anda na caatinga, maior e quieto
	caititu.tipo = "caititu"
	caititu.cor = Color("4a423a")
	caititu.scale = Vector3.ONE * 1.45
	caititu.process_mode = PROCESS_MODE_DISABLED
	add_child(caititu)
	corpo = pessoa({"cor_roupa": Color("3f5a34"), "cor_calca": Color("5c3a26"), "usa_chapeu": false, "cor_pele": Color("5c3a26")}, 0.62)
	corpo.position = Vector3(0, 0.22, -0.05)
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
