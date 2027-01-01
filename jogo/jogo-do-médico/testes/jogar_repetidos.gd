extends SceneTree
# Consertos da rua que foram feitos sem teste. Cada função repete um defeito que já aconteceu.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar_repetidos.gd
# A explicação linha a linha está em docs/testes-contra-erros-repetidos.md.

const Aparencia = preload("res://vila/aparencia.gd")
const Boneco = preload("res://vila/pessoa.gd")
const CORPO: Array[String] = ["altura", "porte", "ombros", "rosto", "nariz", "cabelo", "andar"]
const DOENTES := 20  # todas as fichas: cada doente traz um parente
const NOITES := 6

var falhas := 0
var partida: Node
var vila: Node3D


func _init() -> void:
	jogar()


func jogar() -> void:
	await process_frame
	partida = root.get_node("Partida")
	partida.arquivo = "user://teste_repetidos/partida.save"
	partida.valentoes_ligados = false
	partida.casos_ligados = false
	partida.acasos_ligados = false
	partida.visitas_ligadas = false
	await o_par_nao_perde_o_passo()
	await quem_e_pequeno_senta_em_cima()
	await cena_sem_data_acontece()
	await ninguem_em_dois_lugares()
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func conferir(nome: String, passou: bool) -> void:
	print("ok     " if passou else "FALHOU ", nome)
	if not passou:
		falhas += 1


func quadros(n: int) -> void:
	for i in n:
		await process_frame


func abrir(dia := 2, arrumar := Callable()) -> void:
	partida.comecar()
	partida.historia_ligada = false
	partida.dia = dia
	partida.dado.seed = 7
	partida.destino.seed = 7
	if arrumar.is_valid():
		arrumar.call()
	change_scene_to_file("res://vila/vila.tscn")
	await scene_changed
	vila = current_scene
	await quadros(20)


# A música nova zerava o relógio da dança, e os pares pulavam para o começo do passo.
func o_par_nao_perde_o_passo() -> void:
	await abrir()
	var forro: Node3D = vila.forro
	forro.comecar(Vector3(0, 0, 10))
	await quadros(400)
	var antes: float = forro.pares[0].rotation.y
	forro.proxima_musica()
	await quadros(2)
	var pulo := absf(angle_difference(antes, forro.pares[0].rotation.y))
	conferir("a música muda e o par continua o passo (girou %.3f)" % pulo, pulo < 0.05)
	forro.parar()


# O quadril de quem é pequeno fica mais baixo: sem subir a diferença, a criança ia dentro do cavalo.
func quem_e_pequeno_senta_em_cima() -> void:
	await abrir()
	var alturas: Array[float] = []
	var textos: Dictionary = vila.jornada.textos.passageiros
	var nome: String = textos.keys()[0]
	var original: Dictionary = textos[nome]
	for altura: float in [1.65, 1.1]:
		textos[nome] = original.merged({"altura": altura}, true)
		partida.levando = {"missao": "", "tipo": "pessoa", "nome": nome, "animal": ""}
		vila.cavalo.descarregar()
		vila.montarias.por_em(vila.cavalo)
		await quadros(2)
		var quem: Node3D = vila.cavalo.find_children("*", "Node3D", true, false).filter(func(no: Node) -> bool: return no is Boneco)[-1]
		alturas.append(quem.get_node("%PernaE").global_position.y)
	conferir("pequeno ou grande, o quadril fica na mesma altura do cavalo %s" % [alturas], absf(alturas[0] - alturas[1]) < 0.06)
	vila.cavalo.descarregar()


# Uma cena da vida sem dia marcado vale hoje. Por um tempo ela nunca chegava.
func cena_sem_data_acontece() -> void:
	await abrir(2, func() -> void: partida.povo.cenas = [{"tipo": "partida", "quem": "Cravina"}])
	conferir("cena da vida sem data acontece hoje", vila.vida.encontros.size() == 1)
	await abrir(2, func() -> void: partida.povo.cenas = [{"tipo": "partida", "quem": "Cravina", "data": partida.data + 3}])
	conferir("e a marcada para depois espera", vila.vida.encontros.is_empty())


# Cada parte do jogo põe a sua gente na rua: a praça, o trabalho, o consultório, a cena. Ninguém pode vir de duas.
func ninguem_em_dois_lugares() -> void:
	partida.vida_ligada = true
	var repetidos := {}
	for i in DOENTES + NOITES:
		# Primeiro uma manhã com cada doente no alpendre. Depois, noites com o expediente encerrado.
		await abrir(2 + i, func() -> void:
			partida.fila[0] = i % DOENTES
			partida.atendidos_hoje = 0 if i < DOENTES else partida.vagas)
		for quem: String in em_mais_de_um():
			repetidos["%s, dia %d, %s" % [quem, partida.dia, vila.moradas.quando()]] = true
	conferir("ninguém aparece em dois lugares ao mesmo tempo %s" % [repetidos.keys()], repetidos.is_empty())


# Reconhece cada um pelo corpo, que é sempre o mesmo para a mesma ficha de textos/aparencias.json.
func em_mais_de_um() -> Array[String]:
	var vistos := {}
	for boneco: Node3D in vila.find_children("*", "Node3D", true, false).filter(func(no: Node) -> bool: return no is Boneco and no.is_visible_in_tree()):
		var quem := quem_e(boneco)
		if quem != "":
			vistos[quem] = vistos.get(quem, []) + [boneco.get_path()]
	var lista: Array[String] = []
	for quem: String in vistos:
		if vistos[quem].size() > 1:
			lista.append("%s %s" % [quem, vistos[quem]])
	return lista


# Duas pessoas com ficha nunca têm o mesmo corpo. A roupa fica de fora, porque uma cena pode trocá-la.
func quem_e(boneco: Node3D) -> String:
	for nome: String in Aparencia.ler().pessoas:
		var ficha := Aparencia.envelhecer(Aparencia.ler().pessoas[nome], Aparencia.mudancas.get(nome, {}))
		if CORPO.all(func(campo: String) -> bool: return boneco.feicoes.get(campo) == ficha.get(campo)):
			return nome
	return ""
