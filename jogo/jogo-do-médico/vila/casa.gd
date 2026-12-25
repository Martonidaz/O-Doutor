@tool
extends StaticBody3D
# Uma casa caiada. Mude as cores no Inspetor para variar a rua.

const Materiais = preload("res://vila/materiais.gd")

@export var cor_parede := Color("efe6d2"):
	set(valor):
		cor_parede = valor
		pintar()
@export var cor_detalhe := Color("3f6f8f"):
	set(valor):
		cor_detalhe = valor
		pintar()


# As duas janelas, e os três vãos escuros, saem numa peça só. Todas as casas usam as mesmas formas.
static var formas := {}


func _ready() -> void:
	pintar()
	if not Engine.is_editor_hint():
		unir([%JanelaE, %JanelaD])
		unir([$Vao, $VaoE, $VaoD])


func unir(pecas: Array[MeshInstance3D]) -> void:
	var primeira := pecas[0]
	if not formas.has(primeira.name):
		var malha := SurfaceTool.new()
		for peca in pecas:
			malha.append_from(peca.mesh, 0, primeira.transform.affine_inverse() * peca.transform)
		formas[primeira.name] = malha.commit()
	primeira.mesh = formas[primeira.name]
	for peca: MeshInstance3D in pecas.slice(1):
		peca.hide()


func pintar() -> void:
	if not is_node_ready():
		return
	%Parede.material_override = Materiais.cal(cor_parede)
	%Barra.material_override = Materiais.cal(cor_detalhe)
	%Telhado.material_override = Materiais.telha()
	for peca: MeshInstance3D in [%Porta, %JanelaE, %JanelaD]:
		peca.material_override = Materiais.madeira(cor_detalhe)
