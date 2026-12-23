extends Node3D
# O cavalo. Parado, espera na rua. Montado, vira filho do médico e galopa com ele.

const Bicho = preload("res://vila/bicho.gd")
const Pessoa = preload("res://vila/pessoa.gd")
const GARUPA := 1.02  # a altura em que o médico senta

var patas: Array[Node3D] = []
var pescoco := Node3D.new()
var rabo := Node3D.new()
var fase := 0.0
var tempo := 0.0
var cor := Color("6b4226")
var de_sela := true
var chifres := false
var corpo: StaticBody3D


# O mesmo corpo, em tamanho de bode, com chifres.
static func bode(pelo: Color) -> Node3D:
	var novo: Node3D = new()
	novo.cor = pelo
	novo.de_sela = false
	novo.chifres = true
	novo.scale = Vector3(0.5, 0.48, 0.42)
	return novo


func _ready() -> void:
	if de_sela or chifres:  # o boi do bumba meu boi não tem corpo: ele se mete entre os pares
		var caixa := BoxShape3D.new()
		caixa.size = Vector3(0.6, 1.6, 1.9) * scale
		corpo = Pessoa.dar_corpo(self, caixa, 0.8)
	peca(Bicho.capsula(0.3, 1.5), cor, Vector3(0, 1.05, 0), Vector3(90, 0, 0))
	pescoco.position = Vector3(0, 1.2, 0.62)
	add_child(pescoco)
	peca(Bicho.capsula(0.15, 0.85), cor, Vector3(0, 0.27, 0.17), Vector3(33, 0, 0), pescoco)
	peca(Bicho.capsula(0.12, 0.6), cor, Vector3(0, 0.55, 0.52), Vector3(112, 0, 0), pescoco)
	peca(Bicho.capsula(0.09, 0.24), cor.darkened(0.45), Vector3(0, 0.45, 0.76), Vector3(112, 0, 0), pescoco)
	peca(Bicho.capsula(0.06, 0.9), cor.darkened(0.6), Vector3(0, 0.36, 0.04), Vector3(33, 0, 0), pescoco)
	for lado: float in [1.0, -1.0]:
		peca(Bicho.cone(0.045, 0.16), cor, Vector3(0.07 * lado, 0.75, 0.32), Vector3.ZERO, pescoco)
		peca(Bicho.bola(0.022), Color.BLACK, Vector3(0.105 * lado, 0.6, 0.48), Vector3.ZERO, pescoco)
		if chifres:
			peca(Bicho.cone(0.05, 0.42), Color("4a4036"), Vector3(0.08 * lado, 0.88, 0.2), Vector3(-45, 0, -18 * lado), pescoco)
	rabo.position = Vector3(0, 1.15, -0.72)
	add_child(rabo)
	peca(Bicho.capsula(0.06, 0.8), cor.darkened(0.6), Vector3(0, -0.36, -0.08), Vector3(12, 0, 0), rabo)
	var sela := BoxMesh.new()
	sela.size = Vector3(0.5, 0.09, 0.55)
	if de_sela:
		peca(sela, Color("3b2417"), Vector3(0, 1.36, 0))
	for z: float in [0.5, -0.5]:
		for lado: float in [1.0, -1.0]:
			var pata := Node3D.new()
			pata.position = Vector3(0.17 * lado, 0.95, z)
			add_child(pata)
			patas.append(pata)
			peca(Bicho.capsula(0.08, 0.55), cor, Vector3(0, -0.22, 0), Vector3.ZERO, pata)
			peca(Bicho.capsula(0.05, 0.5), cor.darkened(0.2), Vector3(0, -0.62, 0), Vector3.ZERO, pata)
			peca(Bicho.cone(0.09, 0.12), Color("221a15"), Vector3(0, -0.88, 0), Vector3.ZERO, pata)


func peca(forma: Mesh, tinta: Color, lugar: Vector3, graus := Vector3.ZERO, pai: Node3D = self) -> void:
	var nova := MeshInstance3D.new()
	nova.mesh = forma
	var material := StandardMaterial3D.new()
	material.albedo_color = tinta
	material.roughness = 0.75
	nova.material_override = material
	nova.position = lugar
	nova.rotation_degrees = graus
	pai.add_child(nova)


# A mesma ideia das pessoas: a fase avança com o chão percorrido.
func animar(velocidade: float, delta: float) -> void:
	tempo += delta
	var antes := fase
	fase += velocidade * 1.7 * delta
	var passada := clampf(velocidade / 7.0, 0.0, 1.0)
	for i in patas.size():
		# No passo, cada pata tem sua vez. No galope, as da frente e as de trás vão em pares.
		var atraso: float = lerpf([0.0, PI, PI * 1.5, PI * 0.5][i], [0.0, 0.5, PI, PI + 0.5][i], passada)
		patas[i].rotation.x = sin(fase + atraso) * minf(velocidade * 0.16, 0.75)
	position.y = absf(sin(fase)) * 0.09 * passada
	pescoco.rotation.x = 0.08 * sin(fase) * (0.3 + passada) + 0.03 * sin(tempo)
	rabo.rotation.z = 0.2 * sin(tempo * 1.4)
	if floori(fase / PI) != floori(antes / PI):
		Som.tocar("casco", self, 1.0, -4.0)
