@tool
extends StaticBody3D
# Uma casa caiada. Mude as cores no Inspetor para variar a rua.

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
	var cal := StandardMaterial3D.new()
	cal.albedo_color = cor_parede
	%Parede.material_override = cal
	var tinta := StandardMaterial3D.new()
	tinta.albedo_color = cor_detalhe
	for peca: MeshInstance3D in [%Barra, %Porta, %JanelaE, %JanelaD]:
		peca.material_override = tinta
