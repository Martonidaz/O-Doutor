extends Node3D
# Brigar com quem está parado na rua: a freira, Seu João, o Coronel, quem trabalha, o guarda da porteira.
# O boneco parado não sabe lutar. Quando a briga começa, ele se esconde, e no lugar dele entra uma pessoa de
# vila/gente.gd com a mesma cara. Quando acaba, ela volta andando para o lugar, e o boneco reaparece.
# Aqui também moram os valentes de cada cidade e quem vem tirar satisfação. Os textos estão em textos/rixas.json.

const Regras = preload("res://regras/briga.gd")
const Rixas = preload("res://regras/rixas.gd")
const Dificuldade = preload("res://regras/dificuldade.gd")
const Cidades = preload("res://regras/cidades.gd")
const Aparencia = preload("res://vila/aparencia.gd")
const Corpo = preload("res://vila/corpo.gd")
const Quebravel = preload("res://vila/quebravel.gd")
const Quebraveis = preload("res://regras/quebraveis.gd")
const Pessoa = preload("res://vila/pessoa.tscn")
const VOLTA := 20.0  # segundos para voltar ao lugar: depois disso, ele simplesmente já está lá
const REPARA := 6.0  # metros: daqui, quem tem raiva do doutor vem falar com as mãos
const CHAMA := 9.0  # e daqui o valente grita
const VIU := 14.0  # e daqui se vê quem quebrou o quê

var vila: Node3D
var briga: Node3D
var textos: Dictionary
var de_pe := {}  # quem está de pé brigando e o boneco que ele deixou no lugar
var voltando := {}  # há quantos segundos cada um está a caminho do seu canto
var valentes := {}  # o id de cada valente e o boneco dele
var espera := 1.0


func comecar(dona: Node3D, das_brigas: Node3D) -> void:
	vila = dona
	briga = das_brigas
	textos = JSON.parse_string(FileAccess.get_file_as_string("res://textos/rixas.json"))
	add_to_group("rixa")
	briga.acabou.connect(acertar_as_contas)
	mobiliar()
	if Partida.valentoes_ligados or Partida.e_visita():
		for i in textos.valentes.lista.size():
			chegar_valente(textos.valentes.lista[i], i)


# --- Quem é ------------------------------------------------------------------

# O id do morador, o nome do ofício ("o guarda") ou "", para quem ninguém conhece.
func quem_e(pessoa: Node3D) -> String:
	if pessoa.has_meta("valente"):
		return pessoa.get_meta("valente").id
	for id: String in vila.vida.na_lida:
		if vila.vida.na_lida[id].boneco == pessoa:
			return id
	if vila.moradas.dentro and pessoa == vila.moradas.dono:
		return vila.moradas.dentro
	if vila.prosa.e_morador(String(pessoa.name)):
		return String(pessoa.name)
	return pessoa.prosa


func ficha_de(id: String, pessoa: Node3D) -> Dictionary:
	if pessoa.has_meta("valente"):
		var valente: Dictionary = pessoa.get_meta("valente")
		return valente.merged({"bate": valente.aceita, "vem": valente.chama})
	if textos.gente.has(id):
		return textos.gente[id]
	# Quem não tem ficha usa as frases de todo mundo, sempre as mesmas para a mesma pessoa.
	var numero := absi(hash(id if id != "" else str(pessoa.global_position)))
	var frases: Dictionary = textos.todos["mulher" if Rixas.dela(pessoa) else "homem"]
	var ficha := {"humor": ["bravo", "medroso", "bravo"][numero % 3], "vida": Dificuldade.vida(4, dificuldade_de(id, pessoa)), "arma": ""}
	for qual: String in frases:
		ficha[qual] = frases[qual][numero % frases[qual].size()]
	return ficha


# Quem ninguém conhece tem a dificuldade do lugar onde está parado: é sempre a mesma.
func dificuldade_de(id: String, pessoa: Node3D) -> Dictionary:
	return Dificuldade.de(id) if id != "" else Dificuldade.de_estranho(absi(hash(str(pessoa.global_position))))


func voz_de(id: String, pessoa: Node3D) -> String:
	if pessoa.has_meta("valente"):
		return pessoa.get_meta("valente").voz
	if vila.prosa.e_morador(id) or vila.textos.prosa.has(id) and not (id == "um feirante" and Rixas.dela(pessoa)):  # a voz dele é de homem
		return vila.prosa.voz(id)
	return "passante %s %d" % ["mulher" if Rixas.dela(pessoa) else "homem", absi(hash(pessoa.get_instance_id())) % 3 + 1]


func nome_de(id: String, pessoa: Node3D) -> String:
	if pessoa.has_meta("valente"):
		return pessoa.get_meta("valente").nome
	if vila.prosa.e_morador(id):
		return vila.prosa.apelido(id)
	return vila.chamado(id if id != "" else "passante mulher" if Rixas.dela(pessoa) else "passante homem")


# Em criança ninguém bate, e o jogo não discute isso. Abaixo de 1,50 m é menino, a não ser quem tem rugas.
func crianca(pessoa: Node3D) -> bool:
	if pessoa.name == "Inacia" and Partida.ano < Rixas.INACIA_CRESCE:
		return true
	return Corpo.ALTURA * pessoa.scale.y < Rixas.ADULTO and not pessoa.feicoes.get("rugas", false)


# Por que esta pessoa não entra em briga, ou "" se entra.
func recusa(pessoa: Node3D) -> String:
	if crianca(pessoa):
		return textos.crianca.pick_random()
	if pessoa == vila.tonho or pessoa.get_parent() == vila.pacientes:
		return textos.doente
	return ""


# --- Levantar e sentar -------------------------------------------------------

# Troca o boneco parado por alguém que luta. Devolve null se com essa pessoa não se briga.
func levantar(pessoa: Node3D) -> CharacterBody3D:
	if not is_instance_valid(pessoa) or not pessoa.is_visible_in_tree() or vila.perigo.encerrado:
		return null
	var porque := recusa(pessoa)
	if porque:
		vila.noticias.text = porque
		return null
	if vila.proseando == pessoa:
		vila.largar_prosa()
	if pessoa == vila.cultura.ze:
		return vila.perigo.acasos.por_ze_de_pe()
	if vila.moradas.dentro:
		return de_casa(pessoa)
	var id := quem_e(pessoa)
	var ficha := ficha_de(id, pessoa)
	var alguem: CharacterBody3D = vila.perigo.chamar("morador", pessoa.global_position * Vector3(1, 0, 1), Partida.cidade)
	alguem.caminhos.assign([alguem.global_position])
	alguem.quem = id if vila.prosa.e_morador(id) else ""
	alguem.voz = voz_de(id, pessoa)
	Aparencia.copiar(pessoa, alguem.boneco)
	alguem.boneco.rotation.y = pessoa.global_rotation.y
	alguem.set_meta("nome", nome_de(id, pessoa))
	if pessoa.has_meta("valente"):
		alguem.set_meta("id_do_valente", id)
	alguem.set_meta("ficha", ficha)
	alguem.set_meta("dificuldade", dificuldade_de(id, pessoa))
	briga.preparar(alguem, ficha.humor)
	alguem.vida = int(ficha.vida)
	alguem.set_meta("vida_cheia", alguem.vida)
	pessoa.hide()
	de_pe[alguem] = pessoa
	return alguem


# Dentro de casa quem briga é o dono, e o resto da conta é de vila/moradas.gd.
func de_casa(pessoa: Node3D) -> CharacterBody3D:
	var moradas: Node3D = vila.moradas
	if pessoa != moradas.dono or moradas.brigao:
		return null
	moradas.mudar(moradas.dentro, {"honra": -5, "fama": -3, "intimidade": -20})
	moradas.brigar()
	return moradas.brigao


func esta_de_pe(pessoa: Node3D) -> bool:
	return de_pe.values().has(pessoa)


func desfazer(alguem: CharacterBody3D) -> void:
	var pessoa: Variant = de_pe.get(alguem)
	de_pe.erase(alguem)
	voltando.erase(alguem)
	alguem.queue_free()
	if is_instance_valid(pessoa) and not pessoa.is_queued_for_deletion() and not vila.cena.tocando:
		pessoa.show()
		vila.moradas.recolher()  # se nesse meio-tempo anoiteceu, ele já vai direto para casa


func _process(delta: float) -> void:
	if vila == null:
		return
	for alguem: Variant in de_pe.keys():
		if not is_instance_valid(alguem) or alguem.is_queued_for_deletion():
			de_pe.erase(alguem)
			continue
		if vila.cena.tocando or not is_instance_valid(de_pe[alguem]):
			desfazer(alguem)
			continue
		if alguem.brigando or alguem.cobrando or alguem.estado != "passear":
			voltando.erase(alguem)
			continue
		voltando[alguem] = voltando.get(alguem, 0.0) + delta
		if alguem.ate_o_ponto(alguem.caminhos[0]) < 0.6 or voltando[alguem] > VOLTA:
			desfazer(alguem)
	espera -= delta
	if espera <= 0:
		espera = 1.0
		if Partida.valentoes_ligados and vila.perigo.acasos.na_rua():
			reparar()


# --- Começar -----------------------------------------------------------------

# O médico bateu em quem estava quieto.
func apanhou(alguem: CharacterBody3D) -> void:
	if alguem.contra_o_medico():
		return
	Partida.agredir()
	gostar(alguem, -20)
	vila.noticias.text = vila.perigo.textos.agrediu
	if alguem.vida <= 0:
		return  # um tiro só: quem conta o fim é briga.vencer
	entrar(alguem, true, alguem.get_meta("ficha").bate)


# O médico chamou para a briga no meio da conversa. Ninguém foi pego de surpresa: pesa menos.
func comprar(pessoa: Node3D) -> void:
	vila.fechar_painel()
	if pessoa is CharacterBody3D:
		briga.revidar(pessoa, false)
		return
	var alguem := levantar(pessoa)
	if alguem == null or not alguem.has_meta("ficha"):  # Zé e quem está em casa têm o seu jeito
		if alguem and alguem.papel == "bebado":
			vila.perigo.acasos.apanhou(alguem)
		return
	Partida.aplicar({"dinheiro": 0, "honra": -2, "fama": 0})
	gostar(alguem, -8)
	entrar(alguem, false, alguem.get_meta("ficha").aceita)
	vila.noticias.text = briga.como_ele_luta(alguem)


# A última opção de uma conversa. Vazia quando com essa pessoa não se briga.
func opcao(pessoa: Node3D) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	if pessoa == null or not pessoa.is_visible_in_tree():
		return lista
	var boneco: Node3D = vila.corpo_de(pessoa)
	if recusa(boneco) == "" and (not vila.moradas.dentro or pessoa == vila.moradas.dono):
		lista.append({"texto": textos.partir, "acao": comprar.bind(pessoa)})
	return lista


func entrar(alguem: CharacterBody3D, foi_o_medico: bool, fala: String) -> void:
	alguem.empunhar(alguem.get_meta("ficha").arma)
	briga.partir(alguem, foi_o_medico)
	alguem.dizer(fala)
	acudir(alguem)


# Mexer com certas pessoas é mexer com mais gente. Uma vez por dia, para não virar guerra.
func acudir(alguem: CharacterBody3D) -> void:
	var acode: Dictionary = alguem.get_meta("ficha").get("acode", {})
	var chave: String = "acudiu:" + alguem.quem
	if acode.is_empty() or chave in Partida.feito_hoje or not Partida.valentoes_ligados:
		return
	Partida.feito_hoje.append(chave)
	var bando: Array = [alguem]
	for i in int(acode.n):
		var ele: CharacterBody3D = briga.mandar(acode.humor, i * 3, 13.0)
		ele.gritou = true
		ele.brigando = true
		ele.falta = 1.0 + i
		ele.empunhar("cacete" if i == 0 else "")
		bando.append(ele)
	for ele: CharacterBody3D in bando:
		ele.set_meta("bando", bando)
	bando[1].dizer(acode.fala)


# Vem até o médico, por conta própria. Daí em diante é uma briga como as outras: dá para conversar.
func vir_cobrar(pessoa: Node3D) -> CharacterBody3D:
	var alguem := levantar(pessoa)
	if alguem == null or not alguem.has_meta("ficha"):
		return null
	alguem.empunhar(alguem.get_meta("ficha").arma)
	alguem.set_meta("fala", alguem.get_meta("ficha").vem)
	alguem.gritou = true
	alguem.cobrando = true
	return alguem


# Uma vez por segundo: há alguém por perto com raiva, ou um valente sem ter o que fazer?
func reparar() -> void:
	var daqui: Vector3 = vila.jogador.global_position
	for id: String in Partida.intimidade:
		var pessoa: Node3D = vila.moradas.na_rua(id)
		if pessoa == null or pessoa == vila.cultura.ze or not pessoa.is_visible_in_tree() \
				or pessoa.global_position.distance_to(daqui) > REPARA or "cobrou:" + id in Partida.feito_hoje:
			continue
		var chance := Rixas.chance_de_cobrar(Partida.afinidade(id))
		if chance == 0:
			continue
		Partida.feito_hoje.append("cobrou:" + id)
		if randf() * 100 < chance:
			vir_cobrar(pessoa)
			return
	for id: String in valentes:
		var pessoa: Node3D = valentes[id]
		if pessoa.is_visible_in_tree() and pessoa.global_position.distance_to(daqui) < CHAMA and not "chamou:" + id in Partida.feito_hoje \
				and vila.proseando == null:
			Partida.feito_hoje.append("chamou:" + id)
			var ficha: Dictionary = pessoa.get_meta("valente")
			vila.prosear(pessoa, ficha.voz, [ficha.depois if venceu(id) else ficha.chama])


# Quem passa na rua e resolve que o médico pisou no pé dele.
func esbarrar() -> CharacterBody3D:
	var perto: Array = vila.perigo.do_papel("passante").filter(func(alguem: Node) -> bool:
		return alguem.estado == "passear" and alguem.ate_o_medico().length() < 22.0 and not crianca(alguem.boneco))
	if perto.is_empty():
		return null
	perto.sort_custom(func(a: Node, b: Node) -> bool: return a.ate_o_medico().length() < b.ate_o_medico().length())
	var alguem: CharacterBody3D = perto[0]
	var dela: bool = Rixas.dela(alguem.boneco)
	alguem.minha_voz()
	alguem.papel = "valentao"
	briga.preparar(alguem, ["bravo", "medroso", "bravo"].pick_random())
	alguem.set_meta("nome", vila.chamado("passante mulher" if dela else "passante homem"))
	alguem.set_meta("fala", textos.encontrao["mulher" if dela else "homem"].pick_random())
	alguem.estado = "passear"
	alguem.destino = Vector3.INF
	alguem.falta = 0.0
	alguem.gritou = true
	vila.noticias.text = textos.encontrao.conta
	return alguem


func gostar(alguem: CharacterBody3D, quanto: int) -> void:
	if alguem.quem != "":
		Partida.aproximar(alguem.quem, quanto)


# --- Os valentes -------------------------------------------------------------

func chegar_valente(ficha: Dictionary, cidade: int) -> void:
	var novo := Pessoa.instantiate()
	add_child(novo)
	novo.position = Cidades.LISTA[cidade].centro + Rixas.LUGAR_DO_VALENTE[cidade]
	novo.rotation.y = -PI / 2 if Rixas.LUGAR_DO_VALENTE[cidade].x > 0 else PI / 2
	Aparencia.por(novo, Aparencia.sortear(int(ficha.semente), 0, {"usa_saia": ficha.get("saia", false), "idade": "adulto", "altura": 1.82, "porte": 1.28, "bengala": false}))
	novo.set_meta("valente", ficha.merged({"cidade": Cidades.LISTA[cidade].nome}))
	novo.ficar_na_rua()
	vila.get_node("Mapa").so_de_perto(novo)
	valentes[ficha.id] = novo


func venceu(id: String) -> bool:
	return "valente:" + id in Partida.marcas


func alvos() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for id: String in valentes:
		if valentes[id].is_visible_in_tree():
			var ficha: Dictionary = valentes[id].get_meta("valente")
			lista.append({"no": valentes[id], "dica": textos.valentes.dica.format(ficha), "acao": falar_com_valente.bind(id), "alcance": 2.2})
	return lista


func falar_com_valente(id: String) -> void:
	var pessoa: Node3D = valentes[id]
	var ficha: Dictionary = pessoa.get_meta("valente")
	if venceu(id):
		vila.prosear(pessoa, ficha.voz, [ficha.depois])
		return
	var frases: Dictionary = textos.valentes
	var aposta := int(ficha.aposta)
	vila.gestos.virar(pessoa, vila.jogador.global_position)
	Som.falar(ficha.voz, ficha.ola)
	var opcoes: Array[Dictionary] = [
		{"texto": frases.lutar.format({"n": aposta}), "ativa": Partida.dinheiro >= aposta, "acao": desafiar.bind(id, aposta)},
		{"texto": frases.honra, "acao": desafiar.bind(id, 0)},
		{"texto": frases.recusar, "acao": func() -> void:
			Partida.aplicar({"dinheiro": 0, "honra": 1, "fama": -1})
			vila.noticias.text = frases.recusou.format(ficha)}]
	vila.perigo.escolha.mostrar(frases.titulo.format(ficha), ficha.ola, opcoes, INF, Callable(),
		func() -> bool: return is_instance_valid(pessoa) and pessoa.is_visible_in_tree() and vila.distancia(pessoa) < 4.0)


func desafiar(id: String, aposta: int) -> void:
	var alguem := levantar(valentes[id])
	if alguem == null:
		return
	Partida.dinheiro -= aposta
	alguem.set_meta("aposta", aposta)
	alguem.set_meta("desafio", id)
	entrar(alguem, false, alguem.get_meta("ficha").aceita)


# Toda briga passa por aqui quando acaba.
func acertar_as_contas(alguem: Variant, como: String) -> void:
	if not is_instance_valid(alguem) or not alguem.has_meta("desafio"):
		return
	var id: String = alguem.get_meta("desafio")
	alguem.remove_meta("desafio")
	if como != "venceu":
		return
	Partida.dinheiro += 2 * int(alguem.get_meta("aposta"))
	if venceu(id):
		return
	Partida.marcas.append("valente:" + id)
	Partida.aplicar({"dinheiro": 0, "honra": 0, "fama": Rixas.FAMA_DO_VALENTE})
	var todos: bool = valentes.keys().all(venceu)
	Partida.avisos.append(textos.valentes.todos if todos else textos.valentes.perdeu_o_medo.format(valentes[id].get_meta("valente")))


# --- Quem quebra, paga -------------------------------------------------------

func mobiliar() -> void:
	for i in Cidades.LISTA.size():
		for item: Array in Quebraveis.da_cidade(i, Cidades.LISTA.size() - 1):
			var coisa := Quebravel.new()
			coisa.tipo = item[0]
			coisa.dono = item[3]
			coisa.position = Cidades.LISTA[i].centro + item[1]
			coisa.rotation.y = deg_to_rad(item[2])
			add_child(coisa)


# Uma coisa quebrou. Se foi alguém jogado em cima dela, a conta não é do médico.
func quebraram(coisa: Node3D, por_quem: Node3D) -> void:
	var frases: Dictionary = textos.destruiu
	if por_quem:
		if coisa.dono == "Ze":
			vila.noticias.text = frases.ze
		return
	var conta: String = frases.ze if coisa.dono == "Ze" else frases.sem_dono.pick_random() if coisa.dono == "" \
		else frases.com_dono.format({"o_que": frases.nomes[coisa.tipo], "dono": vila.prosa.apelido(coisa.dono)})
	vila.noticias.text = ""
	vila.perigo.destruiu(coisa.dono, int(Quebraveis.TIPOS[coisa.tipo].custo))
	if vila.noticias.text:
		conta += "\n" + vila.noticias.text  # quem viu e quem não viu
	var moedas := Quebraveis.achado(randf())
	if moedas:
		Partida.dinheiro += moedas
		Som.tocar("moeda")
		conta += "\n" + frases.achou.format({"n": moedas})
	vila.noticias.text = conta
	if coisa.dono != "":
		Partida.anotar("destruiu", coisa.dono)
		cobrar_o_estrago(coisa.dono, coisa.global_position)


# O dono viu e larga o que faz. Se não está por perto, fica sabendo.
func cobrar_o_estrago(dono: String, onde: Vector3) -> void:
	var pessoa: Node3D = vila.moradas.na_rua(dono)
	if not Partida.valentoes_ligados or pessoa == null or not pessoa.is_visible_in_tree() or pessoa.global_position.distance_to(onde) > VIU \
			or briga.adversario() or pessoa == vila.cultura.ze or "cobrou:" + dono in Partida.feito_hoje:
		return
	Partida.feito_hoje.append("cobrou:" + dono)
	if vir_cobrar(pessoa):
		vila.noticias.text += "\n" + textos.destruiu.vem.format({"dono": vila.prosa.apelido(dono)})
