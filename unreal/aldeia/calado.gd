extends Node3D
# O lugar do que ainda não veio para o Unreal: gestos, brigas, folclore, política... Responde "nada" a tudo.
# Quando uma parte chegar, a linha dela em aldeia.gd deixa de usar este arquivo.

const Regras = preload("res://regras/folclore.gd")

var vila: Node3D
var rixa: Node3D  # o que vila/perigo.gd guarda dentro dele, e que também responde "nada"


func comecar(dona: Node3D) -> void:
	vila = dona
	rixa = self


func opcao(_quem: Variant) -> Array[Dictionary]:
	return []


func aproximar(_quem: Node3D) -> void:
	pass


func falar(_quem: Node3D) -> void:
	pass


func calar(_quem: Node3D) -> void:
	pass


func policiar() -> void:
	pass


func caminhos(_id: String) -> Array[Dictionary]:
	return []


func opcoes_da_prosa(_id: String) -> Array[Dictionary]:
	return []


func opcoes_da_bancada() -> Array[Dictionary]:
	return []


func tem_assunto(_quem: String) -> bool:
	return false


# Igual a vila/folclore.gd: o que se encomenda só aparece depois de ouvir falar.
func a_venda(item: String) -> bool:
	return not Regras.ENCOMENDAS.has(item) or ("ouviu_" + Regras.ENCOMENDAS[item] in Partida.marcas
		and not "viu_" + Regras.ENCOMENDAS[item] in Partida.marcas)
