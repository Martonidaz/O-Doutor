extends SceneTree
# Ninguém pode estar em dois lugares ao mesmo tempo.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar_dois_lugares.gd
# Cada boneco guarda na marca "pessoa" quem ele é. O teste conta os que estão à vista e acusa quem aparece duas vezes.

const Aparencia = preload("res://vila/aparencia.gd")

var falhas := 0
var partida: Node
var vila: Node3D
var historia: Dictionary


func _init() -> void:
	jogar()


func conferir(nome: String, passou: bool) -> void:
	print("ok     " if passou else "FALHOU ", nome)
	if not passou:
		falhas += 1


func quadros(n: int) -> void:
	for i in n:
		await process_frame


func abrir(preparar: Callable) -> void:
	partida.comecar()
	partida.dado.seed = 7
	partida.historia_ligada = false
	preparar.call()
	change_scene_to_file("res://vila/vila.tscn")
	await scene_changed
	vila = current_scene
	await quadros(4)


# O nome de quem tem ficha e está à vista em mais de um lugar, e onde.
func repetidos() -> Array[String]:
	var onde := {}
	for boneco: Node3D in vila.find_children("*", "Node3D", true, false):
		var nome: String = boneco.get_meta("pessoa", "")
		if nome != "" and Aparencia.tem(nome) and boneco.is_visible_in_tree():
			onde[nome] = onde.get(nome, []) + [str(vila.get_path_to(boneco))]
	var lista: Array[String] = []
	for nome: String in onde:
		if onde[nome].size() > 1:
			lista.append("%s em %s" % [nome, " e ".join(onde[nome])])
	return lista


# Do começo da manhã até de madrugada, com o doente no alpendre e depois dele.
func conferir_o_dia(nome: String) -> void:
	var achados := {}
	for hora: float in [7.5, 12.0, 17.0]:
		partida.relogio = hora
		vila.andar_o_dia(true)
		await quadros(3)
		for quem in repetidos():
			achados[quem] = hora
	partida.atendidos_hoje = partida.vagas
	vila.pacientes.visible = partida.tem_paciente()
	for hora: float in [14.0, 19.0, 22.0]:
		partida.relogio = hora
		vila.andar_o_dia(true)
		await quadros(3)
		for quem in repetidos():
			achados[quem] = hora
	conferir(nome + ("" if achados.is_empty() else ": " + str(achados)), achados.is_empty())


func jogar() -> void:
	await process_frame
	partida = root.get_node("Partida")
	partida.arquivo = "user://teste_dois_lugares/partida.save"
	partida.acorda_em_casa = false
	partida.valentoes_ligados = false
	historia = JSON.parse_string(FileAccess.get_file_as_string("res://textos/historia.json"))
	var pacientes: Array = JSON.parse_string(FileAccess.get_file_as_string("res://textos/consulta.json")).pacientes
	partida.vida_ligada = true
	await abrir(func() -> void: pass)
	conferir("no primeiro dia, Inácia só está com o pai", not vila.get_node("Moradores/Inacia").visible and vila.get_node("Pacientes/Filha").is_visible_in_tree())
	await conferir_o_dia("o primeiro dia")
	for i in pacientes.size():
		await abrir(func() -> void:
			partida.dia = 3
			partida.fila.assign([i]))
		await conferir_o_dia("o dia em que %s é o doente" % pacientes[i].nome)
	# Nas cenas que esperam na rua, o doente do dia pode ser alguém do elenco, ou o pai de alguém.
	for cena: Dictionary in historia.cenas:
		if cena.quando != "rua":
			continue
		var nomes: Array = cena.elenco.map(func(f: Dictionary) -> String: return Aparencia.chave(f.nome))
		for i in pacientes.size():
			if not (Aparencia.chave(pacientes[i].nome) in nomes or Aparencia.chave("parente de " + pacientes[i].nome) in nomes):
				continue
			await abrir(func() -> void:
				partida.historia_ligada = true
				partida.dia = int(cena.dia)
				for antes: Dictionary in historia.cenas:
					if antes.id == cena.id:
						break
					partida.marcas.append("cena_" + String(antes.id))
				partida.fila.assign([i]))
			var certa: bool = vila.cena.cena.get("id", "") == cena.id
			await conferir_o_dia("a cena %s com %s no alpendre%s" % [cena.id, pacientes[i].nome, "" if certa else " (abriu %s)" % vila.cena.cena.get("id", "nenhuma")])
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)
