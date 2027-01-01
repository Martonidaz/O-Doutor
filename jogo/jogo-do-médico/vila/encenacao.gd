extends Node3D
# As cenas da consulta. Cada escolha tem um roteiro: uma fila de gestos e falas.

const Materiais = preload("res://vila/materiais.gd")
const ARQUIVO_DE_TEXTOS := "res://textos/cenas.json"
const CAMERA_DA_CENA := Vector3(2.5, 1.5, -8.1)
const PASSO := 0.25  # metros que o médico avança para alcançar o paciente

# Cada pose do braço esquerdo: giro do ombro (três ângulos) e do cotovelo, em graus.
const POSES := {
	"solto": [Vector3(0, 0, 6), 0.0],
	"estender": [Vector3(-74, -7, -11), -11.0],
	"boca": [Vector3(-71, -22, -25), -90.0],
	"chapeu": [Vector3(-126, -6, -3), -77.0],
	"peito": [Vector3(-6, -23, -21), -94.0],
	"exibir": [Vector3(-108, -5, -5), -8.0],
	"receber": [Vector3(-92, -7, -11), -8.0],
	"baixo": [Vector3(-52, -10, -8), -18.0],
}

var textos: Dictionary
var falas: Array
var ficha_da_cena: Dictionary
var roteiro: Tween
var medico: Node3D
var paciente: Node3D
var parente: Node3D
var bicho: Node3D  # o que veio pela corda, quando o doente é um bicho
var pano: MeshInstance3D  # o pano da ferida: vermelho antes do curativo, branco depois
var balanco: Tween  # o de quem bebeu, ou parece que bebeu
var gesto_agora: Tween
var lugar_do_gesto: Vector3

@onready var quinino: Node3D = $Quinino
@onready var tonico: Node3D = $Tonico
@onready var moeda: Node3D = $Moeda


func _ready() -> void:
	textos = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO_DE_TEXTOS))
	%Pular.text = textos.pular


# Os testes leem este arquivo antes de a Partida existir, então ela é procurada só na hora.
func com_maleta() -> bool:
	return get_node("/root/Partida").com_maleta()


# Toca a cena da ação inteira. Quem chama usa await para esperar o fim.
func encenar(acao: String, elenco: Array[Node3D], camera: Camera3D, ficha: Dictionary) -> void:
	largar_gesto()
	medico = elenco[0]
	medico.tem_maleta = com_maleta() and not acao in ["operar", "bicho"]
	paciente = elenco[1]
	parente = elenco[2]
	ficha_da_cena = ficha
	falas = textos[acao].map(func(fala: String) -> String: return fala.format(ficha))
	for boneco in elenco:
		boneco.posando = true
	%Fala.text = ""
	$Interface.show()

	var lugar_da_camera := camera.position
	var chapeu: Node3D = medico.get_node("%Chapeu")
	var lugar_do_chapeu := chapeu.transform

	roteiro = create_tween().set_trans(Tween.TRANS_SINE)
	roteiro.tween_property(camera, "position", CAMERA_DA_CENA + position, 0.7)
	match acao:
		"tratar":
			roteiro_tratar()
		"admitir":
			roteiro_admitir(chapeu, lugar_do_chapeu)
		"tonico":
			roteiro_tonico()
		"operar":
			roteiro_operar()
		"ouvir":
			roteiro_ouvir()
		"bicho":
			roteiro_bicho()
	# Todos voltam à posição de descanso, e a câmera ao lugar da consulta.
	for boneco in elenco:
		for lado: String in ["E", "D"]:
			braco(boneco, lado, "solto", 0.4, true)
		cabeca(boneco, Vector3.ZERO, 0.4, true)
	roteiro.parallel().tween_property(camera, "position", lugar_da_camera, 0.4)
	await roteiro.finished

	roteiro = null
	for objeto: Node3D in [quinino, tonico, moeda]:
		objeto.reparent(self, false)
		objeto.hide()
	medico.tem_maleta = com_maleta()
	medico.agachado = 0.0
	medico.curvatura = 0.0
	for boneco in elenco:
		boneco.posando = false
	$Interface.hide()


func _unhandled_input(evento: InputEvent) -> void:
	if roteiro == null:
		return
	if evento.is_action_pressed("falar") or evento.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		# Adianta o roteiro em um minuto: todos os gestos terminam de uma vez.
		roteiro.custom_step(60.0)


# --- Antes da consulta -------------------------------------------------------

# Põe o corpo de quem espera de acordo com o que trouxe a pessoa: febre, ferida, cachaça ou um bicho na corda.
func preparar(vez: Dictionary, quem: Node3D) -> void:
	for sobra: Node in [bicho, pano]:
		if is_instance_valid(sobra):
			sobra.queue_free()
	bicho = null
	pano = null
	if balanco:
		balanco.kill()
		balanco = null
	quem.rotation.z = 0.0
	quem.tem_febre = vez.volta or vez.tipo in ["doente", "demorado"]
	for lado: String in ["E", "D"]:
		por_braco(quem, lado, "solto")
	match vez.tipo:
		"ferida":
			quem.curvatura = 0.2
			por_pano(quem, vez.doenca)
		"nervos":
			quem.curvatura = 0.12
			por_braco(quem, "E", "peito")
		"bebado":
			quem.curvatura = 0.1
			balanco = create_tween().set_loops().set_trans(Tween.TRANS_SINE)
			for graus: float in [5.0, -4.0, 3.0, -6.0]:
				balanco.tween_property(quem, "rotation_degrees:z", graus, 1.1)
		"bicho":
			quem.tem_febre = false
			bicho = load("res://vila/bicho.gd").new()  # só aqui: os testes sem vila não têm a Partida que ele usa
			bicho.tipo = vez.bicho
			bicho.cor = {"cabra": Color("d8cbb2"), "jumento": Color("7d7266"), "cachorro": Color("a8763f")}[vez.bicho]
			quem.get_parent().add_child(bicho)
			bicho.position = quem.position + Vector3(-0.75, 0, 0.35)
			bicho.rotation_degrees.y = 200.0
			bicho.corpo.rotation_degrees.x = 5.0  # de cabeça baixa


func por_braco(quem: Node3D, lado: String, pose: String) -> void:
	var ombro: Vector3 = POSES[pose][0]
	quem.get_node("%Braco" + lado).rotation_degrees = ombro if lado == "E" else Vector3(ombro.x, -ombro.y, -ombro.z)
	quem.get_node("%Cotovelo" + lado).rotation_degrees.x = POSES[pose][1]


# Um braço machucado fica dobrado no peito, com a outra mão em cima. Na picada de cobra, o pano vai na canela.
func por_pano(quem: Node3D, ferida: String) -> void:
	var faixa := CylinderMesh.new()
	faixa.top_radius = 0.088
	faixa.bottom_radius = 0.088
	faixa.height = 0.13
	faixa.radial_segments = 12
	pano = MeshInstance3D.new()
	pano.mesh = faixa
	pano.material_override = Materiais.pano(Color("cfc4ad") if ferida in ["queimadura", "osso"] else Color("8c2f26"))
	# O lado direito é o que a câmera da consulta vê.
	quem.get_node("%PernaD" if ferida == "cobra" else "%CotoveloD").add_child(pano)
	pano.position = Vector3(0, -0.6, 0) if ferida == "cobra" else Vector3(0, -0.13, 0)
	if ferida != "cobra":
		por_braco(quem, "E", "peito")
		por_braco(quem, "D", "peito")


# Durante a consulta, ao lado da tela: o doutor chega perto, encosta a mão e volta. "cuidar" demora mais e usa as duas.
func gesto(qual: String, quem_faz: Node3D, quem_recebe: Node3D) -> void:
	if roteiro != null:
		return
	largar_gesto()
	medico = quem_faz
	paciente = quem_recebe
	lugar_do_gesto = medico.position
	medico.posando = true
	medico.tem_maleta = false  # no chão, para sobrarem as mãos
	gesto_agora = create_tween().set_trans(Tween.TRANS_SINE)
	var baixo := 0.7 if bicho else 0.0
	mexer(["E", "D"] if qual == "cuidar" else ["E"], "baixo" if bicho or qual == "cuidar" else "estender", 0.4)
	gesto_agora.parallel().tween_property(medico, "position", lugar_do_gesto + medico.basis.z * PASSO, 0.4)
	gesto_agora.parallel().tween_property(medico, "agachado", baixo, 0.4)
	gesto_agora.parallel().tween_property(medico, "curvatura", 0.18 + 0.4 * baixo, 0.4)
	for vai: float in [-6.0, 6.0, -6.0] if qual == "cuidar" else [-4.0, 0.0]:
		gesto_agora.tween_property(medico.get_node("%Pescoco"), "rotation_degrees", Vector3(12, vai, 0), 0.3)
	mexer(["E", "D"], "solto", 0.4)
	gesto_agora.parallel().tween_property(medico, "position", lugar_do_gesto, 0.4)
	gesto_agora.parallel().tween_property(medico, "agachado", 0.0, 0.4)
	gesto_agora.parallel().tween_property(medico, "curvatura", 0.0, 0.4)
	gesto_agora.parallel().tween_property(medico.get_node("%Pescoco"), "rotation_degrees", Vector3.ZERO, 0.4)
	gesto_agora.finished.connect(largar_gesto)


# Os braços do doutor vão juntos para a mesma pose, num passo novo do gesto.
func mexer(lados: Array, pose: String, tempo: float) -> void:
	gesto_agora.tween_interval(0.01)
	for lado: String in lados:
		var ombro: Vector3 = POSES[pose][0]
		if lado == "D":
			ombro = Vector3(ombro.x, -ombro.y, -ombro.z)
		gesto_agora.parallel().tween_property(medico.get_node("%Braco" + lado), "rotation_degrees", ombro, tempo)
		gesto_agora.parallel().tween_property(medico.get_node("%Cotovelo" + lado), "rotation_degrees:x", POSES[pose][1], tempo)


# Interrompido ou no fim, o doutor volta ao lugar de onde saiu.
func largar_gesto() -> void:
	if gesto_agora == null:
		return
	gesto_agora.kill()
	gesto_agora = null
	medico.position = lugar_do_gesto
	medico.agachado = 0.0
	medico.curvatura = 0.0
	medico.get_node("%Pescoco").rotation = Vector3.ZERO
	for lado: String in ["E", "D"]:
		por_braco(medico, lado, "solto")
	medico.tem_maleta = com_maleta()
	medico.posando = false


# --- Os roteiros --------------------------------------------------------------

func roteiro_tratar() -> void:
	dizer(0)
	braco(medico, "E", "peito", 0.5)
	pegar(quinino, medico, "E")
	pausa(1.2)
	entregar(quinino)
	beber(quinino)
	dizer(1)
	negar(paciente, 2)
	braco(paciente, "D", "solto", 0.5)
	dizer(2)
	cabeca(medico, Vector3(14, 0, 0), 0.4)
	cabeca(medico, Vector3.ZERO, 0.4)
	pausa(1.6)


func roteiro_admitir(chapeu: Node3D, lugar_do_chapeu: Transform3D) -> void:
	dizer(0)
	pausa(1.6)
	braco(medico, "E", "chapeu", 0.6)
	roteiro.tween_callback(func() -> void:
		chapeu.reparent(medico.get_node("%CotoveloE")))
	braco(medico, "E", "peito", 0.8)
	cabeca(medico, Vector3(22, 0, 0), 0.6, true)
	pausa(0.4)
	dizer(1)
	negar(medico, 2)
	pausa(1.6)
	dizer(2)
	cabeca(parente, Vector3(20, 0, 0), 0.5)
	cabeca(parente, Vector3.ZERO, 0.5)
	pausa(1.2)
	braco(medico, "E", "chapeu", 0.6)
	cabeca(medico, Vector3.ZERO, 0.6, true)
	roteiro.tween_callback(func() -> void:
		chapeu.reparent(medico.get_node("%Pescoco"), false)
		chapeu.transform = lugar_do_chapeu)


func roteiro_tonico() -> void:
	dizer(0)
	braco(medico, "E", "peito", 0.4)
	pegar(tonico, medico, "E")
	braco(medico, "E", "exibir", 0.6)
	inclinar(medico, -0.14, 0.6)
	cabeca(paciente, Vector3(-18, 0, 0), 0.6, true)
	cabeca(parente, Vector3(-18, 0, 0), 0.6, true)
	# Exibe a garrafa de um lado para o outro.
	for angulo: float in [25.0, -25.0, -5.0]:
		roteiro.tween_property(medico.get_node("%BracoE"), "rotation_degrees:y", angulo, 0.45)
	pausa(0.6)
	dizer(1)
	cabeca(medico, Vector3(0, 0, 10), 0.4)
	pausa(1.2)
	inclinar(medico, 0.0, 0.3)
	entregar(tonico)
	beber(tonico)
	dizer(2)
	pausa(1.4)
	braco(paciente, "D", "solto", 0.5)
	dizer(3)
	pagar()
	pausa(0.8)


# As duas mãos na ferida. No fim, o pano vermelho já é um curativo branco.
func roteiro_operar() -> void:
	var antes := medico.position
	dizer(0)
	cabeca(parente, Vector3(10, 40, 0), 0.5)
	pausa(0.8)
	roteiro.tween_property(medico, "position", antes + medico.basis.z * PASSO, 0.5)
	braco(medico, "E", "baixo", 0.5, true)
	braco(medico, "D", "baixo", 0.5, true)
	inclinar(medico, 0.25, 0.5)
	cabeca(medico, Vector3(18, 0, 0), 0.4, true)
	dizer(1)
	for vez in 4:
		# Uma mão puxa a linha enquanto a outra segura.
		roteiro.tween_property(medico.get_node("%CotoveloE"), "rotation_degrees:x", -62.0, 0.3)
		roteiro.parallel().tween_property(paciente.get_node("%Pescoco"), "rotation_degrees", Vector3(-14, 18, 0), 0.3)
		roteiro.tween_property(medico.get_node("%CotoveloE"), "rotation_degrees:x", -18.0, 0.35)
		roteiro.parallel().tween_property(paciente.get_node("%Pescoco"), "rotation_degrees", Vector3(4, 0, 0), 0.35)
	roteiro.tween_callback(func() -> void:
		if pano:
			pano.material_override = Materiais.pano(Color("efe8d8")))
	inclinar(medico, 0.0, 0.5)
	roteiro.parallel().tween_property(medico, "position", antes, 0.5)
	cabeca(medico, Vector3.ZERO, 0.4, true)
	cabeca(parente, Vector3.ZERO, 0.4, true)
	dizer(2)
	pausa(2.2)


# Não há vidro nem moeda nesta cena: só tempo, e uma mão no ombro.
func roteiro_ouvir() -> void:
	var antes := medico.position
	dizer(0)
	cabeca(medico, Vector3(6, 0, 12), 0.6)
	pausa(1.4)
	cabeca(paciente, Vector3(24, 0, 0), 0.7)
	pausa(1.2)
	roteiro.tween_property(medico, "position", antes + medico.basis.z * PASSO, 0.7)
	braco(medico, "E", "estender", 0.7, true)
	cabeca(paciente, Vector3(-4, 0, 0), 0.8)
	roteiro.parallel().tween_property(paciente, "curvatura", 0.0, 0.8)
	dizer(1)
	for vez in 2:
		cabeca(medico, Vector3(14, 0, 6), 0.35)
		cabeca(medico, Vector3(4, 0, 6), 0.35)
	pausa(1.4)
	roteiro.tween_property(medico, "position", antes, 0.6)


# Ajoelha ao lado do bicho e passa a mão na barriga, devagar, para ele não estranhar.
func roteiro_bicho() -> void:
	var antes := medico.position
	dizer(0)
	roteiro.tween_property(medico, "position", antes + medico.basis.z * PASSO, 0.6)
	roteiro.parallel().tween_property(medico, "agachado", 0.8, 0.6)
	inclinar(medico, 0.4, 0.6)
	braco(medico, "E", "baixo", 0.6, true)
	for graus: float in [-22.0, 6.0, -22.0, 6.0]:
		roteiro.tween_property(medico.get_node("%BracoE"), "rotation_degrees:y", graus, 0.4)
	roteiro.tween_callback(func() -> void:
		if bicho:
			get_node("/root/Som").tocar({"cabra": "bode", "jumento": "cavalo", "cachorro": "latido"}[bicho.tipo], bicho))
	if bicho:
		roteiro.tween_property(bicho.corpo, "rotation_degrees:x", 0.0, 0.5)  # levanta a cabeça
	roteiro.tween_property(medico, "agachado", 0.0, 0.6)
	inclinar(medico, 0.0, 0.6)
	roteiro.parallel().tween_property(medico, "position", antes, 0.6)
	dizer(1)
	cabeca(paciente, Vector3(14, 0, 0), 0.4)
	cabeca(paciente, Vector3.ZERO, 0.4)
	pausa(1.8)


# --- Os gestos: cada um entra no fim da fila, ou junto com o anterior --------

func passo(junto: bool) -> Tween:
	return roteiro.parallel() if junto else roteiro


func braco(quem: Node3D, lado: String, pose: String, tempo: float, junto := false) -> void:
	var ombro: Vector3 = POSES[pose][0]
	if lado == "D":
		# O braço direito é o esquerdo no espelho: dois dos ângulos trocam de sinal.
		ombro = Vector3(ombro.x, -ombro.y, -ombro.z)
	passo(junto).tween_property(quem.get_node("%Braco" + lado), "rotation_degrees", ombro, tempo)
	roteiro.parallel().tween_property(
		quem.get_node("%Cotovelo" + lado), "rotation_degrees:x", POSES[pose][1], tempo)


func cabeca(quem: Node3D, graus: Vector3, tempo: float, junto := false) -> void:
	passo(junto).tween_property(quem.get_node("%Pescoco"), "rotation_degrees", graus, tempo)


func negar(quem: Node3D, vezes: int) -> void:
	var pescoco: Node3D = quem.get_node("%Pescoco")
	for i in vezes:
		for angulo: float in [22.0, -22.0]:
			roteiro.tween_property(pescoco, "rotation_degrees:y", angulo, 0.28)
	roteiro.tween_property(pescoco, "rotation_degrees:y", 0.0, 0.2)


func inclinar(quem: Node3D, quanto: float, tempo: float) -> void:
	roteiro.parallel().tween_property(quem, "curvatura", quanto, tempo)


func dizer(numero: int) -> void:
	roteiro.tween_callback(func() -> void:
		%Fala.text = falas[numero]
		# Lê sem o nome de quem fala, que vem antes dos dois-pontos.
		var dono: String = falas[numero].get_slice(": ", 0)
		get_node("/root/Som").falar(quem_fala(dono), falas[numero].trim_prefix(dono + ": ")))


# "A filha" há em mais de uma casa: a voz é a da filha desta pessoa.
func quem_fala(dono: String) -> String:
	if dono == "Você":
		return "Bento"
	return dono if dono == ficha_da_cena.nome else "parente de " + ficha_da_cena.nome


func pausa(tempo: float) -> void:
	roteiro.tween_interval(tempo)


# Põe o objeto na mão. A partir daí ele acompanha o braço sozinho.
func pegar(objeto: Node3D, quem: Node3D, lado: String) -> void:
	roteiro.tween_callback(func() -> void:
		objeto.reparent(quem.get_node("%Cotovelo" + lado), false)
		objeto.position = Vector3(0, -0.31, 0.05)
		objeto.rotation_degrees = Vector3(90, 0, 0)
		objeto.show())


# O médico dá um passo, os dois estendem a mão, e o objeto troca de dono.
func entregar(objeto: Node3D) -> void:
	var antes := medico.position
	roteiro.tween_property(medico, "position", antes + medico.basis.z * PASSO, 0.6)
	braco(medico, "E", "estender", 0.6, true)
	braco(paciente, "D", "receber", 0.6, true)
	cabeca(paciente, Vector3.ZERO, 0.6, true)
	pausa(0.2)
	pegar(objeto, paciente, "D")
	pausa(0.2)
	roteiro.tween_property(medico, "position", antes, 0.5)
	braco(medico, "E", "solto", 0.5, true)


func beber(objeto: Node3D) -> void:
	braco(paciente, "D", "boca", 0.7)
	cabeca(paciente, Vector3(-24, 0, 0), 0.4)
	pausa(0.9)
	cabeca(paciente, Vector3.ZERO, 0.3)
	roteiro.tween_callback(objeto.hide)


# O parente joga a moeda, e ela faz um arco até a mão do médico.
func pagar() -> void:
	braco(parente, "D", "peito", 0.4)
	pegar(moeda, parente, "D")
	braco(medico, "E", "estender", 0.4)
	braco(parente, "D", "estender", 0.25, true)
	var de: Node3D = parente.get_node("%MaoD")
	var ate: Node3D = medico.get_node("%MaoE")
	roteiro.tween_method(func(t: float) -> void:
		var reta := de.global_position.lerp(ate.global_position, t)
		moeda.global_position = reta + Vector3.UP * altura_do_arco(t, 0.5),
		0.0, 1.0, 0.7).set_trans(Tween.TRANS_LINEAR)
	pegar(moeda, medico, "E")
	braco(medico, "E", "peito", 0.4)


# Uma parábola: 0 no começo, a altura máxima na metade, 0 no fim.
static func altura_do_arco(t: float, maxima: float) -> float:
	return 4.0 * maxima * t * (1.0 - t)
