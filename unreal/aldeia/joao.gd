extends Node3D
# Seu João, sem o tamborete: as frases de hoje e a pergunta que conserta a amizade.
# recorta vila/joao.gd: frases espera_pergunta

const Contador = preload("res://regras/contador.gd")
const ID := Contador.QUEM

var vila: Node3D
var textos: Dictionary


func comecar(dona: Node3D) -> void:
	vila = dona
	textos = JSON.parse_string(FileAccess.get_file_as_string("res://textos/contador.json"))
