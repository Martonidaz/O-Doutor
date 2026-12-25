extends Node3D
# A vida fora da vila: a roça, a pesca, a caça e o gado. Cada um é um arquivo; este só junta os quatro,
# guarda os textos e desenha a linha de aviso que a pesca e a caça usam.
# As contas estão em regras/roca.gd, pesca.gd, caca.gd e gado.gd.

var vila: Node3D
var textos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/campo.json"))
var roca := preload("res://vila/roca.gd").new()
var pesca := preload("res://vila/pesca.gd").new()
var caca := preload("res://vila/caca.gd").new()
var gado := preload("res://vila/gado.gd").new()


func comecar(dona: Node3D) -> void:
	vila = dona
	for parte: Node3D in [roca, pesca, caca, gado]:
		add_child(parte)
		parte.comecar(self)


func alvos() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for parte: Node3D in [roca, pesca, caca, gado]:
		lista.append_array(parte.alvos())
	return lista


func avisar(texto: String) -> void:
	vila.noticias.text = texto


# Só "Fechar" num painel que já disse o que tinha de dizer.
func fim(titulo: String, texto: String, botao: String) -> void:
	var opcoes: Array[Dictionary] = [{"texto": botao, "acao": vila.fechar_painel, "sai": true}]
	vila.painel.mostrar(titulo, texto, opcoes)


# As outras partes do jogo contam consequências pelo que ficou anotado. Se o caderno delas ainda não existe, nada acontece.
static func anotar(partida: Object, verbo: String, quem := "") -> void:
	if partida.has_method("anotar"):
		partida.anotar(verbo, quem)
