extends RigidBody3D
# Um objeto que obedece à física: tem massa, cai, rola, pode ser empurrado e arremessado.
# Os de barro quebram quando batem forte.

const Materiais = preload("res://vila/materiais.gd")
const TIPOS := {
	"pote": {"massa": 2.0, "raio": 0.17, "altura": 0.34, "cor": Color("a8603a"), "quebra": 4.0, "leve": true},
	"caixote": {"massa": 12.0, "raio": 0.3, "altura": 0.5, "cor": Color("8a643f"), "quebra": INF, "leve": false},
	"barril": {"massa": 22.0, "raio": 0.31, "altura": 0.85, "cor": Color("6d4a2e"), "quebra": INF, "leve": false},
	"lamparina": {"massa": 0.8, "raio": 0.09, "altura": 0.24, "cor": Color("e0a040"), "quebra": 3.0, "leve": true},
	"pedra": {"massa": 1.5, "raio": 0.1, "altura": 0.2, "cor": Color("8d8272"), "quebra": INF, "leve": true},
}
const CACOS := 7

const AGUENTA := {"pote": 1, "caixote": 3, "barril": 4}  # quanto golpe cada um leva antes de se desmanchar

signal acertou(quem: Node)

@export_enum("pote", "caixote", "barril", "pedra", "lamparina") var tipo := "pote"

var rapidez_antes := 0.0  # a velocidade no quadro anterior, antes da batida
var arremessado := false
var molhado := false
var pele := MeshInstance3D.new()
var vida := 1
var raio := 0.0


func _ready() -> void:
	var ficha: Dictionary = TIPOS[tipo]
	mass = ficha.massa
	collision_layer = 1
	collision_mask = 3
	contact_monitor = true
	max_contacts_reported = 4
	continuous_cd = ficha.leve  # sem isto, um objeto pequeno e rápido atravessa a parede
	pele.mesh = malha(ficha)
	pintar()
	add_child(pele)
	var colisao := CollisionShape3D.new()
	colisao.shape = forma(ficha)
	add_child(colisao)
	if tipo == "barril":
		for y: float in [-0.25, 0.25]:
			var arco := CylinderMesh.new()
			arco.top_radius = ficha.raio * 1.03
			arco.bottom_radius = ficha.raio * 1.03
			arco.height = 0.05
			var ferro := MeshInstance3D.new()
			ferro.mesh = arco
			ferro.position.y = y
			ferro.material_override = Materiais.madeira(Color("38322e"))
			add_child(ferro)
	body_entered.connect(bater)
	raio = ficha.raio
	if AGUENTA.has(tipo):
		vida = AGUENTA[tipo]
		add_to_group("quebravel")


func pintar() -> void:
	var cor: Color = TIPOS[tipo].cor.darkened(0.4 if molhado else 0.0)
	pele.material_override = pintura(cor)


func pintura(cor: Color = TIPOS[tipo].cor) -> Material:
	return Materiais.madeira(cor) if tipo in ["caixote", "barril"] else Materiais.cal(cor)


# Molhado, fica escuro e não pega fogo.
func molhar(sim: bool) -> void:
	if sim != molhado:
		molhado = sim
		pintar()


func pega_fogo() -> bool:
	return tipo in ["caixote", "barril"] and not molhado


func malha(ficha: Dictionary) -> Mesh:
	if tipo == "caixote":
		var caixa := BoxMesh.new()
		caixa.size = Vector3.ONE * ficha.altura
		return caixa
	if tipo == "barril":
		var cilindro := CylinderMesh.new()
		cilindro.top_radius = ficha.raio * 0.92
		cilindro.bottom_radius = ficha.raio * 0.92
		cilindro.height = ficha.altura
		return cilindro
	var bola := SphereMesh.new()
	bola.radius = ficha.raio
	bola.height = ficha.altura
	bola.radial_segments = 14 if tipo == "pote" else 7
	bola.rings = 8 if tipo == "pote" else 4
	return bola


func forma(ficha: Dictionary) -> Shape3D:
	if tipo == "caixote":
		var caixa := BoxShape3D.new()
		caixa.size = Vector3.ONE * ficha.altura
		return caixa
	if tipo == "barril":
		var cilindro := CylinderShape3D.new()
		cilindro.radius = ficha.raio
		cilindro.height = ficha.altura
		return cilindro
	var bola := SphereShape3D.new()
	bola.radius = ficha.raio
	return bola


func leve() -> bool:
	return TIPOS[tipo].leve


func _physics_process(_delta: float) -> void:
	rapidez_antes = linear_velocity.length()


# Um golpe empurra e gasta. Pedra e lamparina não estão no grupo "quebravel": numa se machuca a mão, na outra, a casa.
func apanhar(empurrao: Vector3, dano := 1, _fura := false, _de: Node3D = null) -> bool:
	if freeze or not is_in_group("quebravel") or is_queued_for_deletion():
		return false
	vida -= dano
	apply_central_impulse((empurrao + Vector3.UP) * mass * 0.5)
	if vida <= 0:
		quebrar.call_deferred()
	else:
		Som.tocar("madeira", self)
	return true


func bater(outro: Node) -> void:
	if arremessado and outro.has_method("apanhar"):
		acertou.emit(outro)
	elif arremessado:
		get_tree().call_group("borboleta", "bateu_em", self, outro, global_position)
	arremessado = false
	# Errou o alvo: quem esperava este arremesso não espera o próximo.
	for ligacao in acertou.get_connections():
		acertou.disconnect(ligacao.callable)
	if rapidez_antes >= TIPOS[tipo].quebra:
		quebrar.call_deferred(outro)
	elif rapidez_antes > 1.2:
		Som.tocar("madeira" if tipo in ["caixote", "barril"] else "vidro", self, 0.7)


# "em_que" é onde bateu: importa para a lamparina, que derrama fogo.
# Troca o pote por cacos. Cada um sai com a velocidade do pote e mais um empurrão sorteado.
func quebrar(em_que: Node = null) -> void:
	if is_queued_for_deletion():
		return
	var rua := get_parent()
	var cacos: Array[Node] = []
	for i in CACOS:
		var caco := RigidBody3D.new()
		caco.mass = 0.15
		caco.collision_layer = 0  # os cacos batem no chão, mas ninguém tropeça neles
		var pedaco := PrismMesh.new()
		pedaco.size = Vector3(randf_range(0.06, 0.16), randf_range(0.06, 0.14), 0.025)
		var pele := MeshInstance3D.new()
		pele.mesh = pedaco
		pele.material_override = pintura()
		caco.add_child(pele)
		var colisao := CollisionShape3D.new()
		var caixa := BoxShape3D.new()
		caixa.size = pedaco.size
		colisao.shape = caixa
		caco.add_child(colisao)
		rua.add_child(caco)
		caco.global_position = global_position + Vector3(randf_range(-0.1, 0.1), randf_range(0, 0.1), randf_range(-0.1, 0.1))
		caco.linear_velocity = linear_velocity * 0.3 + Vector3(randf_range(-1.6, 1.6), randf_range(0.8, 2.6), randf_range(-1.6, 1.6))
		caco.angular_velocity = Vector3(randf(), randf(), randf()) * 12.0
		cacos.append(caco)
		rua.get_tree().create_timer(60.0).timeout.connect(caco.queue_free)  # se ninguém varrer, o vento leva
	get_tree().call_group("borboleta", "quebrou", cacos, global_position)
	if tipo == "lamparina":
		get_tree().call_group("borboleta", "derramou", global_position, em_que if is_instance_valid(em_que) else null)
	Som.tocar("madeira" if tipo in ["caixote", "barril"] else "quebra", rua if rua is Node3D and rua.is_inside_tree() else null)
	queue_free()
