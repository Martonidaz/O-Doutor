extends Node3D
# A carroça, o velocípede e a charrete. Para o jogador, um veículo é um cavalo: tem corpo, garupa e sabe andar.
# As contas estão em regras/veiculos.gd.

const Cavalo = preload("res://vila/cavalo.gd")
const Bicho = preload("res://vila/bicho.gd")
const Pessoa = preload("res://vila/pessoa.gd")
const Materiais = preload("res://vila/materiais.gd")
const Veiculos = preload("res://regras/veiculos.gd")
const PASSO := 1.0  # o animal vai este tanto à frente do banco

var tipo := "carroca"
var id: String:  # o mesmo nome que os animais usam em vila/montarias.gd
	get:
		return tipo
var largura := 1.3  # para que lado o médico desce, em metros
var flutua := false
var leva := ""
var corpo: StaticBody3D
var rodas: Array = []  # cada uma é [nó, raio]
var animal: Node3D
var guidao: Node3D


func _ready() -> void:
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(0.5, 1.6, 1.8) if tipo == "velocipede" else Vector3(1.4, 1.6, 3.6)
	corpo = Pessoa.dar_corpo(self, caixa, 0.8)
	match tipo:
		"carroca":
			carroca()
		"charrete":
			charrete()
		"velocipede":
			velocipede()


func fator() -> float:
	return Veiculos.fator(tipo, global_position.x)


func altura_da_sela() -> float:
	return {"carroca": 1.0, "charrete": 1.12, "velocipede": 1.5}[tipo]


# A roda gira o que o chão andou: metros divididos pelo raio dão o ângulo.
func animar(velocidade: float, delta: float) -> void:
	for roda: Array in rodas:
		roda[0].rotation.x += velocidade * delta / roda[1]
	if animal:
		animal.animar(velocidade, delta)


func carregar(o_que: String, peso: Node3D) -> void:
	leva = o_que
	peso.name = "Leva"
	# Na charrete só há um banco: quem viaja vai ao lado do doutor. Na carroça, vai atrás, no assoalho.
	peso.position = Vector3(0.4, 0.7, -0.1) if tipo == "charrete" else Vector3(0, 0.62 if o_que == "carga" else 0.28, -0.7)
	add_child(peso)


func descarregar() -> void:
	leva = ""
	if has_node("Leva"):
		get_node("Leva").free()


# --- Formas ------------------------------------------------------------------

func peca(forma: Mesh, material: Material, onde: Vector3, graus := Vector3.ZERO, pai: Node3D = self) -> MeshInstance3D:
	var nova := MeshInstance3D.new()
	nova.mesh = forma
	nova.material_override = material
	nova.position = onde
	nova.rotation_degrees = graus
	pai.add_child(nova)
	return nova


func caixa_de(x: float, y: float, z: float) -> BoxMesh:
	var forma := BoxMesh.new()
	forma.size = Vector3(x, y, z)
	return forma


func roda(raio: float, onde: Vector3, cor: Color, raios := 8) -> void:
	var eixo := Node3D.new()
	eixo.position = onde
	add_child(eixo)
	var aro := TorusMesh.new()
	aro.inner_radius = raio - 0.06
	aro.outer_radius = raio
	aro.rings = 28
	aro.ring_segments = 6
	var tinta := Materiais.madeira(cor)
	peca(aro, tinta, Vector3.ZERO, Vector3(0, 0, 90), eixo)
	peca(Bicho.capsula(0.06, 0.2), tinta, Vector3.ZERO, Vector3(0, 0, 90), eixo)
	for i in raios / 2:
		peca(caixa_de(0.03, raio * 2 - 0.08, 0.035), tinta, Vector3.ZERO, Vector3(180.0 / (raios / 2) * i, 0, 0), eixo)
	rodas.append([eixo, raio])


func atrelar(cor: Color, tamanho: float, burro: bool) -> void:
	animal = Cavalo.new()
	animal.cor = cor
	animal.de_sela = false
	animal.scale = Vector3.ONE * tamanho
	animal.position.z = PASSO + 0.9
	add_child(animal)
	var couro := Materiais.pano(Color("3b2417"))
	for lado: float in [-1.0, 1.0]:
		# Os varais, um de cada lado do bicho.
		peca(caixa_de(0.05, 0.05, 2.4), Materiais.madeira(Color("6b4a30")), Vector3(0.42 * lado, 0.85, PASSO + 0.5))
		peca(caixa_de(0.015, 0.015, 2.0), couro, Vector3(0.16 * lado, 1.35, PASSO + 0.75), Vector3(-4, 0, 0))
	peca(caixa_de(0.85, 0.06, 0.12), couro, Vector3(0, 1.32 * tamanho, PASSO + 0.95))
	if burro:
		animal.pescoco.scale = Vector3(1.0, 0.95, 1.0)


func carroca() -> void:
	var tabua := Materiais.madeira(Color("8a643f"))
	var escura := Materiais.madeira(Color("5a3f2a"))
	peca(caixa_de(1.25, 0.07, 1.9), tabua, Vector3(0, 0.62, -0.45))
	for lado: float in [-1.0, 1.0]:
		peca(caixa_de(0.05, 0.36, 1.9), escura, Vector3(0.62 * lado, 0.82, -0.45))
		roda(0.55, Vector3(0.75 * lado, 0.55, -0.45), Color("6b4326"))
	peca(caixa_de(1.25, 0.36, 0.05), escura, Vector3(0, 0.82, -1.38))
	peca(caixa_de(1.2, 0.07, 0.36), tabua, Vector3(0, 0.98, 0.1))
	atrelar(Color("8a8078"), 0.84, true)


func charrete() -> void:
	var verniz := Materiais.madeira(Color("4a1f1c"))
	var couro := Materiais.pano(Color("2a2320"))
	peca(caixa_de(1.05, 0.08, 1.1), verniz, Vector3(0, 0.72, -0.1))
	peca(caixa_de(1.05, 0.16, 0.5), couro, Vector3(0, 1.08, -0.1))
	peca(caixa_de(1.05, 0.6, 0.1), couro, Vector3(0, 1.42, -0.4), Vector3(-10, 0, 0))
	peca(caixa_de(1.05, 0.3, 0.05), verniz, Vector3(0, 0.88, 0.45), Vector3(20, 0, 0))
	# A capota: três arcos de pano, cada um mais deitado.
	for i in 3:
		peca(caixa_de(1.15, 0.04, 0.42), couro, Vector3(0, 2.78 - 0.07 * absf(i - 1.0), -0.5 + 0.36 * i), Vector3(14.0 * (i - 1), 0, 0))
	for lado: float in [-1.0, 1.0]:
		peca(caixa_de(0.03, 1.66, 0.03), verniz, Vector3(0.55 * lado, 1.93, -0.42))
		roda(0.68, Vector3(0.68 * lado, 0.68, -0.1), Color("b08a3a"), 12)
		peca(Bicho.bola(0.07), Materiais.cal(Color("ffd890")), Vector3(0.58 * lado, 1.15, 0.45))
	atrelar(Color("3a2a22"), 1.0, false)


func velocipede() -> void:
	var ferro := Materiais.cal(Color("2c2a2e"))
	roda(0.72, Vector3(0, 0.72, 0.25), Color("2c2a2e"), 16)
	roda(0.24, Vector3(0, 0.24, -0.75), Color("2c2a2e"))
	peca(Bicho.capsula(0.03, 1.35), ferro, Vector3(0, 0.95, -0.38), Vector3(-42, 0, 0))
	for lado: float in [-1.0, 1.0]:
		peca(caixa_de(0.03, 0.95, 0.03), ferro, Vector3(0.07 * lado, 1.16, 0.25))
	peca(caixa_de(0.62, 0.035, 0.035), ferro, Vector3(0, 1.66, 0.28))
	peca(caixa_de(0.2, 0.06, 0.32), Materiais.pano(Color("5a3420")), Vector3(0, 1.46, -0.04))
