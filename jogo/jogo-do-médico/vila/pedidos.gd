extends Node
# O doutor chega em quem toca ou canta e pede uma música que ele mesmo trouxe (som/minhas.gd).
# A pessoa toca de bom grado, toca por tocar, cobra ou recusa. As contas estão em regras/minhas.gd e as frases em textos/pedidos.json.
# Serve para quem canta na rua (vila/cantoria.gd), para os músicos do forró (vila/forro.gd) e para a roda (vila/roda.gd).

const Regras = preload("res://regras/minhas.gd")
const POR_PAGINA := 6
const SAIU := 6.5  # metros: quem se afasta mais que isto desistiu
const VOZES := {"forro": "passante homem 2", "roda": "passante homem 3"}
const ANIMO := {"gosta": 2.0, "cobra": 1.0, "tanto_faz": 0.5}  # quanto o corpo balança
const POR_GOLPE := 6  # na roda, cada golpe aprendido conta como um tanto de amizade

var vila: Node3D
var textos: Dictionary
var atendendo := false  # alguém já ouviu um pedido e está respondendo


func comecar(dona: Node3D) -> void:
	vila = dona
	textos = JSON.parse_string(FileAccess.get_file_as_string("res://textos/pedidos.json"))


# --- Quem está tocando -------------------------------------------------------

# Cada um: "onde" toca, o "no" em cena, a "voz", o "id" para a afinidade ou "", e "sabe" para o sorteio do humor.
func musicos() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var rua: Node3D = vila.cantoria
	if not rua.musica.is_empty() and is_instance_valid(rua.quem):
		var trabalha: bool = rua.lida != ""
		lista.append({"onde": "rua", "no": rua.quem, "voz": vila.prosa.voz(rua.lida) if trabalha else rua.quem.minha_voz(),
			"id": rua.lida if trabalha else rua.quem.quem, "sabe": rua.lida if trabalha else String(rua.quem.name),
			"um": {"quem": rua.quem, "boneco": rua.boneco, "id": rua.lida, "lida": rua.lida}, "instrumento": rua.musica.instrumento})
	if vila.forro.ligado and not vila.forro.debandada and is_instance_valid(vila.forro.cantor):
		lista.append({"onde": "forro", "no": vila.forro.cantor, "voz": VOZES.forro, "id": "", "sabe": "forro"})
	var roda: Node3D = vila.perigo.roda
	if roda.no_ar and not roda.ligada and roda.tocador.is_visible_in_tree():
		lista.append({"onde": "roda", "no": roda.tocador, "voz": VOZES.roda, "id": "", "sabe": "roda"})
	return lista


func alvos() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	if atendendo or vila.perigo.briga.adversario():
		return lista
	for quem in musicos():
		var trabalha: bool = quem.onde == "rua" and quem.um.id != ""
		lista.append({"no": quem.no, "dica": textos.dica_canta if trabalha else textos.dica_toca, "acao": conversar.bind(quem), "alcance": 2.4, "cede": 0.2})
	return lista


# A pessoa continua ali, e o doutor também?
func esta(quem: Dictionary) -> bool:
	if not is_instance_valid(quem.no) or not quem.no.is_visible_in_tree() or vila.distancia(quem.no) > SAIU:
		return false
	match quem.onde:
		"forro":
			return vila.forro.ligado and not vila.forro.debandada
		"roda":
			return vila.perigo.roda.no_ar and not vila.perigo.roda.ligada
	if quem.um.id != "":
		return vila.vida.na_lida.has(quem.um.id)
	return quem.no.estado in ["tocando", "passear"] and not quem.no.brigando


# --- A conversa --------------------------------------------------------------

func mostrar(quem: Dictionary, texto: String, opcoes: Array[Dictionary]) -> void:
	opcoes.append({"texto": textos.opcoes.deixar, "acao": func() -> void: pass})
	vila.perigo.escolha.mostrar(nome(quem), texto, opcoes, INF, Callable(), esta.bind(quem))


func nome(quem: Dictionary) -> String:
	if quem.onde == "rua" and quem.um.id != "":
		return vila.prosa.apelido(quem.um.id)
	return textos.banda if quem.onde != "rua" or quem.instrumento != "" else textos.canto


func conversar(quem: Dictionary) -> void:
	var opcoes: Array[Dictionary] = [{"texto": textos.opcoes.pedir, "acao": pedir.bind(quem)}]
	if quem.onde == "rua":
		if quem.um.id != "":
			opcoes.append({"texto": textos.opcoes.conversar, "acao": vila.vida.falar.bind(quem.um.id)})
		elif not vila.cantoria.pagou:
			opcoes.append({"texto": textos.opcoes.moeda, "acao": vila.cantoria.pagar})
	mostrar(quem, "", opcoes)


func pedir(quem: Dictionary, pagina := 0) -> void:
	var minhas: Array[String] = Som.minhas.lista()
	if minhas.is_empty():
		vila.noticias.text = textos.nenhuma
		return
	var opcoes: Array[Dictionary] = []
	for nome_da_musica in minhas.slice(pagina * POR_PAGINA, (pagina + 1) * POR_PAGINA):
		opcoes.append({"texto": Som.minhas.titulo(nome_da_musica), "acao": pediu.bind(quem, nome_da_musica)})
	if minhas.size() > POR_PAGINA:
		opcoes.append({"texto": textos.opcoes.outras, "acao": pedir.bind(quem, (pagina + 1) % ceili(float(minhas.size()) / POR_PAGINA))})
	mostrar(quem, textos.qual, opcoes)


func soma_de(quem: Dictionary) -> int:
	var amizade := Partida.afinidade(quem.id) if quem.id != "" else 0
	if quem.onde == "roda":
		amizade = Partida.capoeira * POR_GOLPE
	return Regras.acolhida(amizade, Partida.fama, Partida.honra, Regras.sorte(quem.sabe, Partida.dia))


func pediu(quem: Dictionary, musica: String) -> void:
	if Som.minhas.gravacao(musica) == null:
		vila.noticias.text = textos.estragada
		return
	var soma := soma_de(quem)
	var como := Regras.resposta(soma, quem.id != "" and Partida.nivel_de_afinidade(quem.id) == "inimigo")
	match como:
		"recusa":
			dizer(quem, "recusa")
		"cobra":
			cobrar(quem, musica, Regras.preco(soma))
		_:
			atender(quem, musica, como, como)


func cobrar(quem: Dictionary, musica: String, preco: int) -> void:
	var fala: String = textos.cobra.pick_random()
	Som.falar(quem.voz, fala)
	mostrar(quem, fala, [{"texto": textos.opcoes.pagar.format({"preco": "%d moedas" % preco}), "ativa": Partida.dinheiro >= preco,
		"acao": func() -> void:
			Partida.aplicar({"dinheiro": -preco, "honra": 0, "fama": 0})
			Som.tocar("moeda", quem.no)
			atender(quem, musica, "pagou", "cobra")}])


func dizer(quem: Dictionary, qual: String) -> void:
	await vila.legendar(null, quem.voz, textos[qual].pick_random())


# A resposta, e depois a música. Enquanto a pessoa fala, o jogo ouve a gravação para achar a batida.
func atender(quem: Dictionary, musica: String, fala: String, como: String) -> void:
	atendendo = true
	var ouviu := [false]
	var ouvir := func() -> void:
		await Som.minhas.ouvir(musica)
		ouviu[0] = true
	ouvir.call()
	await dizer(quem, fala)
	while not ouviu[0]:
		await get_tree().process_frame
	atendendo = false
	var ficha: Dictionary = Som.minhas.ficha(musica)
	if not ficha.is_empty() and esta(quem):
		ficha.animo = ANIMO[como]
		tocar(quem, ficha)


func tocar(quem: Dictionary, ficha: Dictionary) -> void:
	match quem.onde:
		"forro":
			vila.forro.tocar(ficha)
		"roda":
			vila.perigo.roda.tocar(ficha)
		"rua":
			ficha.instrumento = quem.instrumento
			vila.cantoria.cantar(quem.um, ficha)
