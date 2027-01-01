extends StaticBody3D
# Uma coisa da rua que quebra: a banca da feira, o varal, o espantalho, a mesa do boteco.
# Aguenta alguns golpes, treme a cada um e vira pedaços. No dia seguinte alguém já consertou.
# As medidas e os lugares estão em regras/quebraveis.gd, e as frases em textos/rixas.json.

const Regras = preload("res://regras/quebraveis.gd")
const Materiais = preload("res://vila/materiais.gd")
const PEDACOS := 9
const LONGE := 32.0  # metros: daqui para longe ela não é desenhada, e o celular agradece
const SOMEM := 40.0  # segundos até alguém varrer

signal quebrou

var tipo := "mesa"
var dono := ""  # o id do morador, ou "" se não é de ninguém
var vida := 1
var raio := 0.5
var molde := Node3D.new()  # as peças ficam aqui, para tremer sem mexer no corpo


func _ready() -> void:
	var ficha: Dictionary = Regras.TIPOS[tipo]
	vida = ficha.vida
	raio = ficha.raio
	add_to_group("quebravel")
	add_child(molde)
	var mapa: Node3D = get_tree().current_scene.get_node("Mapa")
	montar(mapa)
	mapa.so_de_perto(molde)
	mapa.juntar(molde)
	for peca: GeometryInstance3D in molde.get_children():
		peca.visibility_range_end = minf(peca.visibility_range_end, LONGE)
	var colisao := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = ficha.caixa
	colisao.shape = forma
	colisao.position.y = ficha.caixa.y / 2
	add_child(colisao)


# Os mesmos argumentos de vila/gente.gd. "de" é quem foi jogado contra ela: nesse caso a culpa não é do médico.
func apanhar(empurrao: Vector3, dano := 1, _fura := false, de: Node3D = null) -> bool:
	if vida <= 0:
		return false
	vida -= dano
	if vida <= 0:
		despedacar(empurrao, de)
		return true
	Som.tocar("madeira", self)
	var treme := create_tween()
	for i in 4:
		treme.tween_property(molde, "rotation:z", 0.09 * (1.0 if i % 2 else -1.0) * (1.0 - i / 4.0), 0.05)
	treme.tween_property(molde, "rotation:z", 0.0, 0.05)
	return true


func despedacar(empurrao: Vector3, de: Node3D) -> void:
	var de_barro := tipo in ["vaso", "moringa"]
	Som.tocar("quebra" if de_barro else "madeira", get_parent(), 1.4)
	var caixa: Vector3 = Regras.TIPOS[tipo].caixa
	for i in PEDACOS:
		pedaco(caixa, empurrao, Materiais.cal(Color("a8603a")) if de_barro and i % 3 else Materiais.madeira(Color("7a5536")))
	remove_from_group("quebravel")
	quebrou.emit()
	get_tree().call_group("rixa", "quebraram", self, de)
	queue_free()


func pedaco(caixa: Vector3, empurrao: Vector3, material: Material) -> void:
	var novo := RigidBody3D.new()
	novo.mass = 0.4
	novo.collision_layer = 0  # ninguém tropeça neles
	var forma := BoxMesh.new()
	forma.size = Vector3(randf_range(0.06, 0.14), randf_range(0.04, 0.08), randf_range(0.2, 0.55))
	var pele := MeshInstance3D.new()
	pele.mesh = forma
	pele.material_override = material
	pele.visibility_range_end = 30.0
	novo.add_child(pele)
	var colisao := CollisionShape3D.new()
	colisao.shape = BoxShape3D.new()
	colisao.shape.size = forma.size
	novo.add_child(colisao)
	get_parent().add_child(novo)
	novo.global_position = global_transform * Vector3(randf_range(-0.4, 0.4) * caixa.x, randf_range(0.3, 0.9) * caixa.y, randf_range(-0.4, 0.4) * caixa.z)
	novo.linear_velocity = empurrao * 0.4 + Vector3(randf_range(-1.8, 1.8), randf_range(1.0, 3.2), randf_range(-1.8, 1.8))
	novo.angular_velocity = Vector3(randf(), randf(), randf()) * 10.0
	get_tree().create_timer(SOMEM).timeout.connect(novo.queue_free)


# --- As formas ---------------------------------------------------------------

func montar(mapa: Node3D) -> void:
	var madeira := Materiais.madeira(Color("7a5536"))
	var bloco := func(tamanho: Vector3, lugar: Vector3, material: Material = madeira, giro := Vector3.ZERO) -> void:
		mapa.bloco(tamanho, lugar, material, false, molde).rotation = giro
	match tipo:
		"mesa":
			bloco.call(Vector3(1.0, 0.06, 0.7), Vector3(0, 0.75, 0))
			bloco.call(Vector3(0.1, 0.72, 0.1), Vector3(0, 0.37, 0))
			for x: float in [-0.25, 0.0, 0.2]:
				redondo(0.035, 0.09, Vector3(x, 0.83, 0.1), Materiais.cal(Color("d8e4e4")))
		"banca":
			bloco.call(Vector3(1.5, 0.08, 0.8), Vector3(0, 0.7, 0))
			for x: float in [-0.65, 0.65]:
				bloco.call(Vector3(0.08, 1.9, 0.08), Vector3(x, 0.95, -0.32))
				bloco.call(Vector3(0.08, 0.7, 0.08), Vector3(x, 0.35, 0.32))
			bloco.call(Vector3(1.7, 0.04, 1.1), Vector3(0, 1.9, 0), Materiais.pano(Color("b5533f")), Vector3(0.18, 0, 0))
			for i in 10:
				bola(0.085, Vector3(-0.56 + 0.28 * (i % 5), 0.81, -0.12 + 0.28 * floori(i / 5.0)), Color("d8902c") if i % 5 < 3 else Color("7f9a3c"))
		"banco":
			bloco.call(Vector3(1.4, 0.07, 0.36), Vector3(0, 0.46, 0))
			for x: float in [-0.55, 0.55]:
				bloco.call(Vector3(0.08, 0.44, 0.3), Vector3(x, 0.22, 0))
		"cercado":
			for i in 5:
				bloco.call(Vector3(0.09, 1.1, 0.09), Vector3(-0.92 + 0.46 * i, 0.55, 0), madeira, Vector3(0, 0, 0.05 * sin(i * 3.0)))
			for y: float in [0.4, 0.85]:
				bloco.call(Vector3(2.0, 0.09, 0.05), Vector3(0, y, 0.06))
		"vaso":
			redondo(0.24, 0.45, Vector3(0, 0.23, 0), Materiais.cal(Color("a8603a")))
			for i in 4:
				bola(0.15, Vector3(cos(i * 1.6) * 0.11, 0.58 + 0.07 * (i % 2), sin(i * 1.6) * 0.11), Color("56733a"))
			for i in 3:
				bola(0.045, Vector3(cos(i * 2.1) * 0.2, 0.7, sin(i * 2.1) * 0.2), Color("c8402c"))
		"placa":
			bloco.call(Vector3(0.09, 1.5, 0.09), Vector3(0, 0.75, 0))
			bloco.call(Vector3(0.9, 0.26, 0.05), Vector3(0.05, 1.45, 0.05), madeira, Vector3(0, 0, 0.05))
			bloco.call(Vector3(0.75, 0.22, 0.05), Vector3(-0.06, 1.12, 0.05), madeira, Vector3(0, 0, -0.07))
		"lenha":
			for i in 9:
				var fila := floori(i / 4.0) if i < 8 else 2
				redondo(0.12, 1.2, Vector3(0, 0.12 + 0.21 * fila, -0.33 + 0.22 * (i % 4) + 0.05 * fila), madeira, Vector3(0, 0, PI / 2))
		"varal":
			for x: float in [-1.05, 1.05]:
				bloco.call(Vector3(0.08, 1.8, 0.08), Vector3(x, 0.9, 0))
			bloco.call(Vector3(2.1, 0.02, 0.02), Vector3(0, 1.72, 0))
			for i in 4:
				bloco.call(Vector3(0.38, 0.55 + 0.12 * (i % 2), 0.02), Vector3(-0.72 + 0.48 * i, 1.42 - 0.06 * (i % 2), 0), Materiais.pano(Color(["e8e0cc", "6f8ca0"][i % 2])), Vector3(0.05 * sin(i * 2.0), 0, 0))
		"espantalho":
			bloco.call(Vector3(0.07, 1.6, 0.07), Vector3(0, 0.8, 0))
			bloco.call(Vector3(1.2, 0.07, 0.07), Vector3(0, 1.2, 0))
			bloco.call(Vector3(0.45, 0.6, 0.24), Vector3(0, 1.02, 0), Materiais.pano(Color("8a4a3a")))
			bola(0.15, Vector3(0, 1.52, 0), Color("d8c08a"))
			redondo(0.27, 0.03, Vector3(0, 1.63, 0), madeira)
			redondo(0.14, 0.14, Vector3(0, 1.7, 0), madeira)
		"moringa":
			for y: float in [0.25, 0.8]:
				bloco.call(Vector3(1.1, 0.05, 0.36), Vector3(0, y, 0))
				for i in 4:
					redondo(0.09, 0.2, Vector3(-0.4 + 0.27 * i, y + 0.12, 0), Materiais.cal(Color("a8603a")))
					redondo(0.035, 0.12, Vector3(-0.4 + 0.27 * i, y + 0.27, 0), Materiais.cal(Color("a8603a")))
			for x: float in [-0.52, 0.52]:
				bloco.call(Vector3(0.06, 1.2, 0.36), Vector3(x, 0.6, 0))
		"carrinho":
			bloco.call(Vector3(0.65, 0.06, 0.8), Vector3(0, 0.42, 0))
			for x: float in [-0.32, 0.32]:
				bloco.call(Vector3(0.05, 0.25, 0.8), Vector3(x, 0.55, 0))
				bloco.call(Vector3(0.05, 0.05, 0.6), Vector3(x, 0.52, -0.65))
				bloco.call(Vector3(0.05, 0.4, 0.05), Vector3(x, 0.2, -0.3))
			redondo(0.2, 0.07, Vector3(0, 0.2, 0.5), madeira, Vector3(0, 0, PI / 2))
			for i in 4:
				bola(0.13, Vector3(-0.15 + 0.3 * (i % 2), 0.55, -0.15 + 0.3 * floori(i / 2.0)), Color("b99a5b"))


func redondo(largura: float, altura: float, lugar: Vector3, material: Material, giro := Vector3.ZERO) -> void:
	var forma := CylinderMesh.new()
	forma.top_radius = largura
	forma.bottom_radius = largura
	forma.height = altura
	forma.radial_segments = 10
	forma.rings = 1
	por(forma, lugar, material).rotation = giro


func bola(largura: float, lugar: Vector3, cor: Color) -> void:
	var forma := SphereMesh.new()
	forma.radius = largura
	forma.height = largura * 2
	forma.radial_segments = 8
	forma.rings = 4
	por(forma, lugar, Materiais.cal(cor))


func por(forma: Mesh, lugar: Vector3, material: Material) -> MeshInstance3D:
	var nova := MeshInstance3D.new()
	nova.mesh = forma
	nova.material_override = material
	nova.position = lugar
	molde.add_child(nova)
	return nova
