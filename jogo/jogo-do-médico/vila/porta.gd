@tool
extends MeshInstance3D
# Uma porta que gira na dobradiça, e não no próprio meio.

const ABERTA := 1.6  # radianos, um pouco mais que um quarto de volta

@export var sentido := 1.0  # 1 abre para fora, -1 abre para dentro
@export var abertura := 0.0:
	set(valor):
		abertura = valor
		girar()

var fechada: Transform3D
var pronta := false


func _ready() -> void:
	fechada = transform
	pronta = true
	girar()


# Leva a dobradiça para a origem, gira e devolve ao lugar.
func girar() -> void:
	if not pronta:
		return
	var dobradica := Vector3(-mesh.get_aabb().size.x / 2, 0, 0)
	var giro := Transform3D(Basis(Vector3.UP, -abertura * sentido), Vector3.ZERO)
	transform = fechada * Transform3D(Basis.IDENTITY, dobradica) * giro * Transform3D(Basis.IDENTITY, -dobradica)


func mover(ate: float, tempo := 0.7) -> void:
	var animacao := create_tween().set_trans(Tween.TRANS_SINE)
	animacao.tween_property(self, "abertura", ate, tempo)
	await animacao.finished


func esta_aberta() -> bool:
	return abertura > 0.1
