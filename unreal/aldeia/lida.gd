extends Node3D
# A parte da vida dos moradores que aparece nas conversas.
# recorta vila/vida.gd: opcoes_da_prosa apelido

const Vida = preload("res://regras/vida.gd")

var vila: Node3D
var textos: Dictionary
var na_lida := {}  # quem está no trabalho, à vista de todos: por enquanto, ninguém


func comecar(dona: Node3D) -> void:
	vila = dona
	textos = Vida.ler().textos


func perguntar_da_dor(id: String) -> void:
	Partida.feito_hoje.append("dor:" + id)
	Partida.conviver(id, {"intimidade": 4})
	vila.avisar(textos.dor_fim.format({"nome": apelido(id), "n": 4}))
	vila.prosa.seguir(id, Vida.dor(Partida, id))
