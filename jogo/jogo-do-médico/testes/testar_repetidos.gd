extends SceneTree
# Erros que já aconteceram mais de uma vez, quase sempre ao juntar trabalhos feitos ao mesmo tempo.
# Nenhum teste impede um conflito no Git. Estes acham o que um conflito mal resolvido deixa para trás.
#   godot --headless --path . --script res://testes/testar_repetidos.gd
# A explicação linha a linha está em docs/testes-contra-erros-repetidos.md.

const NoToque = preload("res://toque/traducao.gd")

# O que existe em regras/partida.gd e, de propósito, não vai para o arquivo da partida.
# Criou uma variável nova lá? Ponha em GUARDADOS ou aqui. Esquecer é perder o que o jogador fez.
const NAO_GUARDA: Array[String] = ["arquivo", "falas_da_noite", "folego", "embriaguez", "prontos", "morto", "acordar_em", "da_casa", "vez_na_vila"]
# Os que não guardam por terem um papel: os dados de sorteio e as chaves que só os testes desligam.
const FINAIS_QUE_NAO_GUARDAM: Array[String] = ["_ligada", "_ligadas", "_ligado", "_ligados"]
# Uma tecla que aparece no texto. Quem joga no celular ou com controle não pode ler nenhuma destas.
# A, B, X e Y ficam de fora porque também são botões do controle. (*UCP) faz o \\b entender acento.
const TECLA := "(*UCP)\\b(Espaço|Space|Shift|Tab|Esc)\\b(?! em branco)|(ou|or) Enter\\b|\\b[Tt]ecla\\b|\\b([Aa]perte|[Pp]ress|Segure|Hold) [CEFMNQRT0-9]\\b|^[CEFMNQRT] ( |ou |or )"
# A legenda do teclado e a página de teclas das opções não aparecem para quem joga de outro jeito.
const SO_NO_TECLADO: Array[String] = ["W A S D", "1 a {n}", "1 to {n}", "F or click", "M or Esc"]
const FOLGA := 1.5  # metros entre duas pessoas paradas
const PERTO_DAS_CASAS := 31.0  # metros do meio da rua
const DO_CAMINHO := 1.1  # metros até o meio do caminho: meia largura de boi e meia de gente, com sobra

var falhas := 0


func _init() -> void:
	jogar()


func jogar() -> void:
	await process_frame  # antes disto os nomes Partida, Som e Rede ainda não existem, e nada compilaria
	sem_marcas_de_conflito()
	todo_script_compila()
	json_sem_repeticao()
	teclas_sem_dono_duplo()
	nenhuma_tecla_no_celular()
	nada_se_perde_na_partida()
	partida_nova_comeca_limpa()
	ninguem_no_mesmo_lugar()
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


# Passa quando a lista de problemas está vazia. Se não estiver, mostra cada um.
func conferir(nome: String, problemas: Array) -> void:
	print("ok     " if problemas.is_empty() else "FALHOU ", nome)
	for problema: Variant in problemas:
		print("         ", problema)
	if not problemas.is_empty():
		falhas += 1


func arquivos(pasta: String, finais: Array[String]) -> Array[String]:
	var lista: Array[String] = []
	for nome in DirAccess.get_files_at(pasta):
		if nome.get_extension() in finais:
			lista.append(pasta.path_join(nome))
	for nome in DirAccess.get_directories_at(pasta):
		if not nome.begins_with("."):
			lista.append_array(arquivos(pasta.path_join(nome), finais))
	return lista


func ler(nome: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://textos/%s.json" % nome))


# --- O que sobra de uma junção -----------------------------------------------

func sem_marcas_de_conflito() -> void:
	var marca := RegEx.create_from_string("(?m)^(<{7} |={7}$|>{7} )")
	conferir("nenhum arquivo tem marca de conflito do Git", arquivos("res://", ["gd", "json", "tscn", "cfg", "godot", "txt"]).filter(
		func(arquivo: String) -> bool: return marca.search(FileAccess.get_file_as_string(arquivo)) != null))


# Duas funções com o mesmo nome, uma de cada pull request, param o script inteiro.
func todo_script_compila() -> void:
	conferir("todo script compila", arquivos("res://", ["gd"]).filter(func(arquivo: String) -> bool:
		var script: GDScript = load(arquivo)
		return script == null or not script.can_instantiate()))


# O JSON aceita a mesma chave duas vezes e fica calado com a última: a primeira fala some do jogo.
func json_sem_repeticao() -> void:
	var problemas: Array = []
	for arquivo in arquivos("res://textos", ["json"]) + arquivos("res://idiomas", ["json"]):
		var texto := FileAccess.get_file_as_string(arquivo)
		var leitor := JSON.new()
		if leitor.parse(texto) != OK:
			problemas.append("%s:%d %s" % [arquivo, leitor.get_error_line() + 1, leitor.get_error_message()])
			continue
		for chave in chaves_repetidas(texto):
			problemas.append("%s: a chave %s aparece duas vezes" % [arquivo, chave])
		for id in ids_repetidos(leitor.data):
			problemas.append("%s: o id %s aparece duas vezes na mesma lista" % [arquivo, id])
	conferir("os textos abrem e nenhuma chave se repete", problemas)
	# O próprio detector, com um caso de cada: sem isto, um detector quebrado passaria sempre.
	conferir("o detector acha chave repetida", [] if chaves_repetidas('{"a": {"x": "{"}, "b": ["a", "a"], "a": 2}') == ['"a"'] else ["não achou"])
	conferir("o detector acha id repetido", [] if ids_repetidos({"l": [{"id": "a"}, {"id": "b"}, {"id": "a"}]}) == ["a"] else ["não achou"])


# Anda de pedaço em pedaço, com uma pilha: cada "{" abre uma lista de chaves, e cada "}" fecha.
func chaves_repetidas(texto: String) -> Array[String]:
	var repetidas: Array[String] = []
	var pilha: Array[Dictionary] = []
	for achado in RegEx.create_from_string('("(?:[^"\\\\]|\\\\.)*")(\\s*:)?|[{}]').search_all(texto):
		var pedaco := achado.get_string()
		if pedaco == "{":
			pilha.push_back({})
		elif pedaco == "}":
			pilha.pop_back()
		elif achado.get_string(2) != "":
			var chave := achado.get_string(1)
			if pilha[-1].has(chave):
				repetidas.append(chave)
			pilha[-1][chave] = true
	return repetidas


func ids_repetidos(dado: Variant) -> Array:
	var repetidos: Array = []
	if dado is Dictionary:
		for valor: Variant in dado.values():
			repetidos += ids_repetidos(valor)
	elif dado is Array:
		var vistos := {}
		for item: Variant in dado:
			repetidos += ids_repetidos(item)
			if item is Dictionary and item.get("id") is String:
				if vistos.has(item.id):
					repetidos.append(item.id)
				vistos[item.id] = true
	return repetidos


# --- Os comandos -------------------------------------------------------------

# Duas novidades feitas em separado podem escolher a mesma tecla. As ações "ui_" são dos menus.
func teclas_sem_dono_duplo() -> void:
	var donos := {}
	var problemas: Array = []
	for ajuste in ProjectSettings.get_property_list():
		if not ajuste.name.begins_with("input/") or ajuste.name.begins_with("input/ui_"):
			continue
		for evento: InputEvent in ProjectSettings.get_setting(ajuste.name).events:
			var qual := ""
			if evento is InputEventKey:
				qual = "tecla " + OS.get_keycode_string(evento.physical_keycode if evento.physical_keycode else evento.keycode)
			elif evento is InputEventJoypadButton:
				qual = "botão %d do controle" % evento.button_index
			elif evento is InputEventMouseButton:
				qual = "botão %d do mouse" % evento.button_index
			if qual != "" and donos.has(qual):
				problemas.append("%s: %s e %s" % [qual, donos[qual], ajuste.name.trim_prefix("input/")])
			donos[qual] = ajuste.name.trim_prefix("input/")
	conferir("cada tecla e cada botão faz uma coisa só", problemas)


func nenhuma_tecla_no_celular() -> void:
	var controle: GDScript = load("res://controle/controle.gd")
	var falado := {"pt": [], "en": []}
	for arquivo in arquivos("res://textos", ["json"]):
		falado.pt += frases(JSON.parse_string(FileAccess.get_file_as_string(arquivo)))
	for arquivo in arquivos("res://idiomas/en", ["json"]):
		falado.en += JSON.parse_string(FileAccess.get_file_as_string(arquivo)).values()
	var trocas := {
		"no celular": {"pt": NoToque.TROCAS, "en": NoToque.TROCAS_EM_INGLES},
		"no controle": {"pt": controle.TROCAS, "en": controle.TROCAS_EM_INGLES},
	}
	var tecla := RegEx.create_from_string(TECLA)
	for onde: String in trocas:
		for lingua: String in falado:
			var tradutor := NoToque.new(trocas[onde][lingua])
			conferir("%s, nenhum texto fala de tecla (%s)" % [onde, lingua], falado[lingua].filter(func(frase: Variant) -> bool:
				return frase is String and not SO_NO_TECLADO.any(func(comeco: String) -> bool: return frase.begins_with(comeco)) \
					and tecla.search(tradutor.trocar(frase.replace("{tecla}", "1"))) != null))


func frases(dado: Variant) -> Array:
	if dado is String:
		return [dado]
	var todas: Array = []
	if dado is Dictionary or dado is Array:
		for item: Variant in (dado.values() if dado is Dictionary else dado):
			todas += frases(item)
	return todas


# --- A partida ---------------------------------------------------------------

func variaveis(partida: Object) -> Array[String]:
	var nomes: Array[String] = []
	for campo in partida.get_property_list():
		if campo.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			nomes.append(campo.name)
	return nomes


func nada_se_perde_na_partida() -> void:
	var partida: Node = root.get_node("Partida")
	var nomes := variaveis(partida)
	conferir("toda variável da partida é guardada, ou está na lista das que não são", nomes.filter(func(nome: String) -> bool:
		return not (nome in partida.GUARDADOS or nome in NAO_GUARDA or partida.get(nome) is RandomNumberGenerator
			or FINAIS_QUE_NAO_GUARDAM.any(func(final: String) -> bool: return nome.ends_with(final)) or nome == "acorda_em_casa")))
	conferir("tudo o que se guarda existe", partida.GUARDADOS.filter(func(nome: String) -> bool: return not nome in nomes))
	var vistos := {}
	conferir("nada é guardado duas vezes", partida.GUARDADOS.filter(func(nome: String) -> bool:
		var repetiu := vistos.has(nome)
		vistos[nome] = true
		return repetiu))


# Suja tudo e começa de novo. O que continuar sujo passaria de uma partida para a outra.
func partida_nova_comeca_limpa() -> void:
	var regras: GDScript = load("res://regras/partida.gd")
	var limpa: Node = regras.new()
	var suja: Node = regras.new()
	for nome: String in regras.GUARDADOS:
		suja.set(nome, sujar(suja.get(nome)))
	suja.comecar()
	conferir("partida nova não herda nada da anterior", regras.GUARDADOS.filter(func(nome: String) -> bool:
		return not nome in ["fila", "semente"] and suja.get(nome) != limpa.get(nome)))  # estes dois são sorteados
	limpa.free()
	suja.free()


func sujar(valor: Variant) -> Variant:
	match typeof(valor):
		TYPE_BOOL:
			return not valor
		TYPE_INT, TYPE_FLOAT:
			return valor + 7
		TYPE_STRING:
			return valor + "sujo"
	if valor is PackedByteArray:
		var bytes: PackedByteArray = valor.duplicate()
		bytes[0] = 1 - bytes[0]
		return bytes
	var copia: Variant = valor.duplicate(true)
	if copia is Dictionary:
		copia["sujo"] = 7
	elif copia.get_typed_builtin() == TYPE_INT:
		copia.append(7)
	elif copia.get_typed_builtin() == TYPE_DICTIONARY:
		copia.append({"sujo": 7})
	else:
		copia.append("sujo")
	return copia


# --- Os lugares --------------------------------------------------------------

# Cada pedido põe a sua gente na rua sem saber da dos outros. Dois no mesmo ponto: um barra o outro
# ou toma a vez na tecla E.
func ninguem_no_mesmo_lugar() -> void:
	var parados := {}
	for quem: String in ler("missoes").gente:
		parados["missão: " + quem] = ler("missoes").gente[quem].lugar
	for acaso: Dictionary in ler("borboleta").acasos:
		if acaso.get("lugar"):
			parados["acaso: " + acaso.id] = acaso.lugar
	var vida: GDScript = load("res://vila/vida.gd")
	for i: int in vida.RODAS.size():
		parados["roda de conversa %d" % i] = vida.RODAS[i]
	parados["Seu João"] = load("res://vila/joao.gd").LUGARES[0]
	parados["a placa dos caminhos"] = load("res://vila/caminhos.gd").PLACA
	for mestre: String in load("res://vila/caminhos.gd").MESTRES:
		parados["mestre: " + mestre] = load("res://vila/caminhos.gd").MESTRES[mestre][0]
	for mesa: String in load("res://regras/mesas.gd").LISTA:
		parados["mesa: " + mesa] = load("res://regras/mesas.gd").LISTA[mesa].onde
	for jogo: String in load("res://regras/passatempos.gd").LISTA:
		parados["passatempo: " + jogo] = load("res://regras/passatempos.gd").LISTA[jogo].onde
	var andancas: GDScript = load("res://regras/andancas.gd")
	for achado: String in andancas.ACHADOS:
		parados["achado: " + achado] = andancas.onde(achado)
	for i: int in andancas.FOLHAS.size():
		parados["folha %d" % i] = andancas.FOLHAS[i]
	for bicho: String in load("res://regras/posse.gd").LISTA:
		parados["pasto: " + bicho] = load("res://regras/posse.gd").LISTA[bicho].pasto
	var pontos := {}
	for nome: String in parados:
		var onde: Variant = parados[nome]
		pontos[nome] = Vector2(onde.x, onde.z) if onde is Vector3 else Vector2(onde[0], onde[1])
	var juntos: Array = []
	var nomes := pontos.keys()
	for i in nomes.size():
		for j in range(i + 1, nomes.size()):
			var metros: float = pontos[nomes[i]].distance_to(pontos[nomes[j]])
			if metros < FOLGA:
				juntos.append("%s e %s, a %.1f m" % [nomes[i], nomes[j], metros])
	conferir("ninguém fica parado no lugar de outro", juntos)
	var caminho: Array[Vector3] = load("res://regras/gado.gd").CAMINHO
	var barrando: Array = []
	for nome: String in pontos:
		for i in caminho.size() - 1:
			var perto := Geometry2D.get_closest_point_to_segment(pontos[nome], Vector2(caminho[i].x, caminho[i].z), Vector2(caminho[i + 1].x, caminho[i + 1].z))
			if perto.distance_to(pontos[nome]) < DO_CAMINHO:
				barrando.append("%s, a %.1f m" % [nome, perto.distance_to(pontos[nome])])
	conferir("ninguém fica no caminho da boiada", barrando)
	# O mato é sorteado, e um pé de pau no caminho segura a fila inteira. Perto das casas mapa.gd já não planta.
	var lugares: GDScript = load("res://regras/lugares.gd")
	var no_mato: Array = []
	for metro in int(load("res://regras/gado.gd").comprimento()):
		for lado: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
			var ponto: Vector3 = load("res://regras/gado.gd").ponto(metro) + lado * DO_CAMINHO
			if absf(ponto.x) > PERTO_DAS_CASAS and lugares.livre(ponto):
				no_mato.append("aos %d m do curral, em %s" % [metro, ponto])
	conferir("não nasce mato no caminho da boiada", no_mato)
	conferir("o bezerro perdido não some dentro da Câmara", load("res://regras/gado.gd").SUMIDOUROS.filter(func(onde: Vector3) -> bool:
		return lugares.PODER.values().any(func(lugar: Dictionary) -> bool: return onde.distance_to(lugar.centro) < lugar.raio)))
