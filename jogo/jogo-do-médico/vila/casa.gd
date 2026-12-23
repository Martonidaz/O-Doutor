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


func _ready() -> void:
	pintar()


func pintar() -> void:
	if not is_node_ready():
		return
	%Parede.material_override = Materiais.cal(cor_parede)
	%Barra.material_override = Materiais.cal(cor_detalhe)
	%Telhado.material_override = Materiais.telha()
	for peca: MeshInstance3D in [%Porta, %JanelaE, %JanelaD]:
		peca.material_override = Materiais.madeira(cor_detalhe)
