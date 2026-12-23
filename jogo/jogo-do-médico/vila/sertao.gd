extends Node3D
# As plantas que curam ou fazem mal, e a gente das outras vilas. Onde cada um está fica em
# regras/lugares.gd. O que se lê e o que se escolhe fica em textos/sertao.json.

const Lugares = preload("res://regras/lugares.gd")
const Plantas = preload("res://vila/plantas.gd")
const Pessoa = preload("res://vila/pessoa.tscn")

var vila: Node3D
var textos: Dictionary
var plantas: Array[Node3D] = []


func comecar(dona: Node3D) -> void:
	vila = dona
	textos = JSON.parse_string(FileAccess.get_file_as_string("res://textos/sertao.json"))
	for id: String in Lugares.ACHADOS:
		var achado: Dictionary = textos.achados[id]
		var no := gente(achado.veste) if achado.has("veste") else planta(id)
		no.name = id
		no.position = Lugares.ACHADOS[id]
		add_child(no)
		if achado.has("veste"):
			no.ficar_na_rua()
		else:
			plantas.append(no)
	vila.get_node("Mapa").so_de_perto(self)


func gente(veste: Dictionary) -> Node3D:
	var boneco := Pessoa.instantiate()
	for campo: String in veste:
		boneco.set(campo, Color(veste[campo]) if veste[campo] is String else veste[campo])
	return boneco


func planta(id: String) -> Node3D:
	var malhas := Plantas.especie(id, 0)
	var no := MeshInstance3D.new()
	no.mesh = malhas.corpo
	no.material_override = vila.get_node("Mapa").caatinga.casca
	if malhas.folhas:
		var folhas := MeshInstance3D.new()
		folhas.mesh = malhas.folhas
		folhas.material_override = vila.get_node("Mapa").caatinga.folha_que_fica
		no.add_child(folhas)
	return no


func alvos() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for no: Node3D in get_children():
		lista.append({"no": no, "dica": textos.achados[no.name].dica, "acao": olhar.bind(no)})
	return lista


func olhar(no: Node3D) -> void:
	var achado: Dictionary = textos.achados[no.name]
	if String(no.name) in Partida.feito_hoje:
		vila.noticias.text = textos.ja_foi.format(achado)
		return
	vila.abrir_painel()
	vila.gestos.virar(vila.jogador.boneco, no.global_position)
	if achado.has("veste"):
		vila.gestos.virar(no, vila.jogador.global_position)
	# Quem ainda não estudou plantas vê a planta, mas não sabe o nome dela nem o que faz.
	var texto: String = achado.duvida if achado.has("duvida") and Partida.nivel("plantas") < 2 else achado.texto
	var opcoes: Array[Dictionary] = []
	for resposta: Dictionary in achado.respostas:
		opcoes.append({"texto": resposta.texto, "acao": responder.bind(no, resposta),
			"ativa": Partida.dinheiro + int(resposta.get("dinheiro", 0)) >= 0})
	opcoes.append({"texto": textos.voltar, "acao": vila.fechar_painel})
	vila.painel.mostrar(titulo(achado.nome), texto, opcoes)
	Som.falar(quem_fala(achado), texto)


func responder(no: Node3D, resposta: Dictionary) -> void:
	var achado: Dictionary = textos.achados[no.name]
	var fim := Partida.responder(no.name, resposta)
	if int(resposta.get("dinheiro", 0)) != 0:
		Som.tocar("moeda")
	Som.falar("Narrador", fim)
	var opcoes: Array[Dictionary] = [{"texto": textos.fechar, "acao": vila.fechar_painel}]
	vila.painel.mostrar(titulo(achado.nome), fim, opcoes)


# As plantas não falam: quem conta é o narrador.
static func quem_fala(achado: Dictionary) -> String:
	return achado.nome if achado.has("veste") else "Narrador"


static func titulo(nome: String) -> String:
	return nome.left(1).to_upper() + nome.substr(1)
