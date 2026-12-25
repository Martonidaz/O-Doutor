extends "res://vila/cavalo.gd"
# O carro de boi e a jangada. A carroça e a charrete da selaria ficam em vila/veiculo.gd. Para quem monta, são iguais a um animal: têm sela, passo e carga.
# O banco fica no meio de tudo, e o bicho que puxa vai na frente, preso no varal.

const Cavalo = preload("res://vila/cavalo.gd")
const MADEIRA := Color("7a5638")

var rodas: Array[Node3D] = []
var parelha: Array[Node3D] = []  # quem puxa
var raio := 0.68  # da roda, em metros
var vela: Node3D


static func novo(qual: String) -> Node3D:
	var este: Node3D = new()
	este.tipo = qual
	este.de_sela = false
	este.largura = 1.8
	este.flutua = qual == "jangada"
	return este


func _ready() -> void:
	call(tipo)


func altura_da_sela() -> float:
	return 0.85 if tipo == "jangada" else 1.3


func carregar(o_que: String, peso: Node3D) -> void:
	leva = o_que
	peso.name = "Leva"
	add_child(peso)
	# Quem viaja senta atrás do banco. Os barris vão no fundo, em pé no assoalho.
	peso.position = Vector3(0, altura_da_sela() - 0.42, -0.75) if o_que == "pessoa" else Vector3(0, altura_da_sela(), -0.9)


# A roda gira o tanto de chão que passou: ângulo = distância dividida pelo raio.
func animar(velocidade: float, delta: float) -> void:
	tempo += delta
	position.y = 0.0
	for roda in rodas:
		roda.rotation.x += velocidade * delta / raio
	for bicho in parelha:
		bicho.animar(velocidade, delta)
	if vela:
		position.y = 0.05 * sin(tempo * 1.6)
		rotation.z = 0.03 * sin(tempo * 1.1)
		vela.scale.z = lerpf(vela.scale.z, 1.0 if velocidade > 0.5 else 0.35, minf(delta * 2.0, 1.0))
	elif tipo == "carro_de_boi" and velocidade > 0.3 and floori(tempo / 2.6) != floori((tempo - delta) / 2.6):
		Som.tocar("carro_de_boi", self, 1.0, -6.0)  # o canto do eixo sem graxa


func tabua(tamanho: Vector3, onde: Vector3, cor := MADEIRA, pai: Node3D = self) -> MeshInstance3D:
	var forma := BoxMesh.new()
	forma.size = tamanho
	var nova := MeshInstance3D.new()
	nova.mesh = forma
	nova.material_override = Materiais.madeira(cor)
	nova.position = onde
	pai.add_child(nova)
	return nova


func corpo_de(tamanho: Vector3) -> void:
	var caixa := BoxShape3D.new()
	caixa.size = tamanho
	corpo = Pessoa.dar_corpo(self, caixa, tamanho.y / 2)


func roda(x: float, z: float) -> void:
	var eixo := Node3D.new()
	eixo.position = Vector3(x, raio, z)
	add_child(eixo)
	rodas.append(eixo)
	var aro := TorusMesh.new()
	aro.outer_radius = raio
	aro.inner_radius = raio - 0.1
	aro.rings = 20
	aro.ring_segments = 6
	var volta := MeshInstance3D.new()
	volta.mesh = aro
	volta.material_override = Materiais.madeira(Color("4a3424"))
	volta.rotation_degrees.z = 90
	eixo.add_child(volta)
	var disco := CylinderMesh.new()  # uma tábua redonda, sem raios
	disco.top_radius = raio - 0.05
	disco.bottom_radius = raio - 0.05
	disco.height = 0.09
	disco.radial_segments = 20
	var miolo := MeshInstance3D.new()
	miolo.mesh = disco
	miolo.material_override = Materiais.madeira(MADEIRA)
	miolo.rotation_degrees.z = 90
	eixo.add_child(miolo)
	tabua(Vector3(0.12, raio * 1.6, 0.12), Vector3.ZERO, Color("4a3424"), eixo)  # a travessa: é nela que se vê a roda girar


func puxa(bicho: Node3D, onde: Vector3) -> void:
	bicho.position = onde
	add_child(bicho)
	bicho.corpo.queue_free()  # um corpo só para o conjunto: o do carro
	parelha.append(bicho)


func caixote(comprido: float, largo: float, alto: float) -> void:
	tabua(Vector3(largo, 0.08, comprido), Vector3(0, alto, -0.4))
	for lado: float in [-1.0, 1.0]:
		tabua(Vector3(0.06, 0.4, comprido), Vector3(largo / 2 * lado, alto + 0.22, -0.4))
	tabua(Vector3(largo, 0.4, 0.06), Vector3(0, alto + 0.22, -0.4 - comprido / 2))
	tabua(Vector3(largo, 0.07, 0.4), Vector3(0, 1.22, 0.1), Color("5a3f2a"))  # o banco


func carro_de_boi() -> void:
	corpo_de(Vector3(1.8, 1.6, 2.6))
	caixote(2.6, 1.4, 0.84)
	for lado: float in [-1.0, 1.0]:
		roda(0.84 * lado, -0.5)
		var boi := Cavalo.bode(Color("c9b79a") if lado < 0 else Color("8a5f42"))
		boi.scale = Vector3(1.05, 0.9, 0.95)
		puxa(boi, Vector3(0.55 * lado, 0, 2.6))
		boi.pescoco.scale = Vector3(1.4, 0.7, 0.95)  # boi tem pescoço curto e grosso
	tabua(Vector3(0.1, 0.1, 2.6), Vector3(0, 0.95, 2.1))
	tabua(Vector3(1.7, 0.12, 0.14), Vector3(0, 1.42, 3.05), Color("5a3f2a"))  # a canga


# Seis troncos amarrados, um banco e uma vela de três pontas.
func jangada() -> void:
	corpo_de(Vector3(1.8, 0.9, 4.6))
	for i in 6:
		var tronco := MeshInstance3D.new()
		tronco.mesh = Bicho.capsula(0.16, 4.8 - 0.25 * absf(i - 2.5))
		tronco.material_override = Materiais.madeira(Color("b09a78"))
		tronco.rotation_degrees.x = 90
		tronco.position = Vector3(-0.75 + 0.3 * i, 0.12, 0)
		add_child(tronco)
	tabua(Vector3(1.0, 0.07, 0.36), Vector3(0, 0.75, 0))
	for lado: float in [-1.0, 1.0]:
		tabua(Vector3(0.07, 0.5, 0.3), Vector3(0.42 * lado, 0.48, 0))
	tabua(Vector3(0.09, 4.4, 0.09), Vector3(0, 2.4, 0.9), Color("5a3f2a"))
	vela = Node3D.new()
	vela.position = Vector3(0, 0, 0.9)
	vela.scale.z = 0.35
	add_child(vela)
	var pano := ArrayMesh.new()
	var pontas := PackedVector3Array([Vector3(0, 4.5, 0), Vector3(0, 0.9, 0), Vector3(0.5, 1.2, -2.6)])
	var dados := []
	dados.resize(Mesh.ARRAY_MAX)
	dados[Mesh.ARRAY_VERTEX] = pontas
	dados[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT])
	pano.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dados)
	var tecido := StandardMaterial3D.new()
	tecido.albedo_color = Color("f1e8d2")
	tecido.cull_mode = BaseMaterial3D.CULL_DISABLED
	var no := MeshInstance3D.new()
	no.mesh = pano
	no.material_override = tecido
	vela.add_child(no)
