extends Node3D
# Quem vive cativo na vila, e quem diz que é dono. Cada pessoa tem nome, plano e direito de recusar ajuda.
# As contas estão em regras/cativeiro.gd, as falas em textos/cativeiro.json, e as revoltas em vila/revoltas.gd.

const Regras = preload("res://regras/cativeiro.gd")
const Lugares = preload("res://regras/lugares.gd")
const Cidades = preload("res://regras/cidades.gd")
const Tempo = preload("res://regras/tempo.gd")
const Pessoa = preload("res://vila/pessoa.tscn")
const Morador = preload("res://vila/morador.gd")
const Companheiro = preload("res://vila/companheiro.gd")
const Aparencia = preload("res://vila/aparencia.gd")
const Revoltas = preload("res://vila/revoltas.gd")
# Onde cada um passa o dia. Com "casa", o lugar é medido a partir da casa-grande do coronel.
const CATIVOS := {
	"isidora": {"lugar": Vector3(-20, 0, -4), "giro": PI / 2},
	"filomena": {"casa": "Teodorico", "lugar": Vector3(-4.5, 0, 7.4)},
	"evaristo": {"casa": "Teodorico", "lugar": Vector3(-6.5, 0, 10.0)},
	"malaquias": {"casa": "Hermengarda", "lugar": Vector3(-4.5, 0, 7.4)},
	"jeronimo": {"casa": "Florencio", "lugar": Vector3(-4.5, 0, 7.4)},
}
# E onde mora quem já é livre.
const LIVRES := {
	"isidora": {"lugar": Vector3(-26, 0, -30), "giro": PI / 2},
	"filomena": {"lugar": Vector3(-20, 0, 88), "giro": PI / 2},
	"evaristo": {"lugar": Vector3(-22, 0, 90), "giro": PI / 2},
	"malaquias": {"lugar": Vector3(-16, 0, 292), "giro": PI / 2},
	"jeronimo": {"lugar": Vector3(-16, 0, 430), "giro": PI / 2},
}
const PERTO_DO_TERREIRO := 8.0  # metros: daqui para dentro, não dá para fingir que não viu
const SAIU := 16.0
const PARA_SE_METER := 30.0  # segundos
const CHEGOU := 5.5  # metros da porta de Custódio
const PACIENCIA := 4.0  # segundos longe demais, até quem foge voltar
const PODE_VIR_CAPANGA := 0.5
const ACORDA := 60.0

var vila: Node3D
var textos: Dictionary
var gente := {}  # o id e o boneco na rua
var terreiro := Node3D.new()  # o feitor e a roda, só em dia de castigo
var feitor: Node3D
var montado := ""  # de quem é o castigo que está na rua
var perguntou := false
var tentados: Array[String] = []
var fuga := {}  # quem foge: {"id", "no", "longe", "capanga"}
var revoltas := Revoltas.new()
var espera := 0.0


func _init() -> void:
	textos = JSON.parse_string(FileAccess.get_file_as_string("res://textos/cativeiro.json"))
	revoltas.textos = textos  # a notícia da manhã sai antes de a rua ficar pronta


func comecar(dona: Node3D) -> void:
	vila = dona
	add_child(terreiro)
	revoltas.name = "Revoltas"
	add_child(revoltas)
	revoltas.comecar(self)
	arrumar()


# --- Na rua ------------------------------------------------------------------

static func ponto(onde: Dictionary) -> Transform3D:
	if not onde.has("casa"):
		return Transform3D(Basis(Vector3.UP, onde.giro), onde.lugar)
	var casa: Dictionary = Lugares.CASAS_GRANDES[onde.casa]
	return Transform3D(Basis(Vector3.UP, casa.giro), casa.centro) * Transform3D(Basis.IDENTITY, onde.lugar)


func por_na_rua(id: String, nome: String, frase: String, onde: Transform3D) -> Node3D:
	var novo := Pessoa.instantiate()
	novo.set_script(Morador)
	novo.name = "Cativeiro_" + id
	Aparencia.vestir(novo, nome)
	add_child(novo)
	novo.transform = onde
	novo.preparar(nome, {"media": frase}, "media", vila.jogador)
	vila.get_node("Mapa").so_de_perto(novo)
	return novo


# Põe cada um no lugar que a vida dele pede hoje.
func arrumar() -> void:
	if vila == null:
		return
	for id: String in CATIVOS:
		var situacao: String = Partida.cativeiro.gente[id].situacao
		var antigo: Node3D = gente.get(id)
		if antigo and antigo.get_meta("situacao") == situacao:
			continue
		if antigo:
			if vila.interlocutor == antigo:
				vila.interlocutor = null  # a pessoa muda de casa no meio da conversa
			antigo.queue_free()
			gente.erase(id)
		if situacao == "fugiu":
			continue
		var ficha: Dictionary = textos.gente[id]
		gente[id] = por_na_rua(id, textos.nomes[id], ficha.rua if situacao == "cativo" else ficha.livre, ponto((CATIVOS if situacao == "cativo" else LIVRES)[id]))
		gente[id].set_meta("situacao", situacao)
	arrumar_o_terreiro()
	revoltas.arrumar()


func tudo_mais() -> Array:
	return gente.values() + revoltas.gente.values() + ([feitor] if feitor else [])


func _process(delta: float) -> void:
	if vila == null:
		return
	if fuga:
		acompanhar_a_fuga(delta)
	espera -= delta
	if espera > 0:
		return
	espera = 0.5
	visible = not vila.cena.tocando and not vila.tiroteio.ligado
	for alguem: Node3D in tudo_mais():
		var perto: bool = alguem.global_position.distance_to(vila.jogador.global_position) < ACORDA
		alguem.process_mode = PROCESS_MODE_INHERIT if visible and perto else PROCESS_MODE_DISABLED
	ver_o_terreiro()


func noticia() -> String:
	return revoltas.noticia()


# Os recados que regras/cativeiro.gd deixa de noite. Vazio é "não é meu".
func aviso(chave: String) -> String:
	if not chave.begins_with("cativeiro_"):
		return ""
	var partes := chave.trim_prefix("cativeiro_").split(":")
	var id: String = partes[1] if partes.size() > 1 else ""
	var dados := {"nome": nome_de(id), "cidade": cidade_de(id)}
	match partes[0]:
		"castigo":
			return textos.castigo.aviso.format(dados)
		"aconteceu":
			return textos.castigo.aconteceu.format(dados)
		"avaliou":
			dados.merge({"a": partes[2], "b": partes[3], "c": partes[4], "m": Partida.cativeiro.precos.get(id, 0)})
	return textos.avisos[partes[0]].format(dados)


# Quem só se liberta junto aparece junto: "Filomena e Evaristo".
func nome_de(id: String, junto := false) -> String:
	if id == "":
		return ""
	var nomes: Array = Regras.junto_de(id).map(func(quem: String) -> String: return textos.nomes[quem]) if junto else [textos.nomes[id]]
	return " e ".join(nomes)


func cidade_de(id: String) -> String:
	return Cidades.LISTA[Regras.GENTE[id].cidade].nome if id else ""


func andamento() -> Array[String]:
	var linhas: Array[String] = []
	if fuga:
		linhas.append(textos.andamento.fuga.format({"nome": nome_de(fuga.id)}))
	if Partida.cativeiro.castigo:
		linhas.append(textos.castigo.andamento.format({"cidade": cidade_de(Partida.cativeiro.castigo.quem)}))
	linhas.append_array(revoltas.andamento())
	return linhas


func no_mapa(todos := false) -> Array:
	var lista := revoltas.no_mapa(todos)
	if Partida.cativeiro.castigo and feitor:
		lista.append(["missao", feitor.global_position, true])
	if fuga:
		lista.append(["missao", Revoltas.CUSTODIO, true])
	if todos:
		for alguem: Node3D in gente.values():
			lista.append(["mestre", alguem.global_position, false])
	return lista


func alvos() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	if not visible:
		return lista
	for id: String in gente:
		if gente[id].visible:
			lista.append({"no": gente[id], "dica": textos.falar.format({"nome": textos.nomes[id]}), "acao": abrir.bind(id), "cede": -0.4})
	if feitor and vila.perigo.escolha.opcoes.is_empty():
		lista.append({"no": feitor, "dica": textos.dica_feitor, "acao": entrar_no_terreiro, "alcance": 4.0, "cede": -1.0})
	lista.append_array(revoltas.alvos())
	return lista


# --- A conversa --------------------------------------------------------------

func opcao(texto: String, acao: Callable, ativa := true) -> Dictionary:
	return {"texto": texto, "acao": acao, "ativa": ativa}


func sair(texto: String) -> Dictionary:
	return {"texto": texto, "acao": vila.fechar_painel, "sai": true}


func dizer(quem: String, fala: String, opcoes: Array[Dictionary], embaixo := "") -> void:
	Som.falar(quem, fala)
	vila.painel.mostrar(quem, fala + ("\n\n" + embaixo if embaixo else ""), opcoes)


# Chega perto da pessoa e vira a câmera, como em toda conversa da rua.
func chegar_em(alguem: Node3D) -> void:
	vila.painel.hide()  # senão o mesmo botão serviria duas vezes
	vila.abrir_painel()
	alguem.atento = true
	vila.interlocutor = alguem
	await vila.gestos.aproximar(alguem)


func abrir(id: String) -> void:
	await chegar_em(gente[id])
	var ficha: Dictionary = textos.gente[id]
	var dela: Dictionary = Partida.cativeiro.gente[id]
	if dela.ferido:
		conversa(id, ficha.ferida)
	elif not dela.conhece:
		dela.conhece = true
		conversa(id, ficha.conta)
	else:
		prosear(id)


func prosear(id: String) -> void:
	var falas: Array = textos.gente[id].fala if Regras.cativo(Partida, id) else textos.gente[id].livre_fala
	conversa(id, falas[Partida.dia % falas.size()])


func conversa(id: String, fala: String) -> void:
	var t: Dictionary = textos.ajuda
	var opcoes: Array[Dictionary] = []
	if Partida.cativeiro.gente[id].ferido:
		opcoes.append(opcao(t.tratar, tratar.bind(id)))
	if Regras.cativo(Partida, id):
		if Regras.conta_de(id) == id:
			opcoes.append(opcao(t.abrir, ajudar.bind(id)))
		if id == "malaquias" and Regras.falta_prova(Partida, "navio"):
			opcoes.append(opcao(textos.provas.navio, provar.bind("navio", id)))
	if id == "jeronimo" and Regras.falta_prova(Partida, "anuncio"):
		opcoes.append(opcao(textos.provas.anuncio, provar.bind("anuncio", id)))
	opcoes.append(sair(textos.embora))
	dizer(textos.nomes[id], fala, opcoes)


func tratar(id: String) -> void:
	Regras.tratar(Partida, id)
	Som.tocar("gota")
	var opcoes: Array[Dictionary] = []
	if Partida.cativeiro.queixa:
		opcoes.append(opcao(textos.castigo.queixa, queixar))
	opcoes.append(sair(textos.seguir))
	dizer("Narrador", textos.ajuda.tratou, opcoes)


func queixar() -> void:
	Regras.queixar(Partida)
	arrumar_o_terreiro()
	dizer("Narrador", textos.castigo.queixa_fala, [sair(textos.seguir)] as Array[Dictionary])


func provar(qual: String, id: String) -> void:
	Regras.provar(Partida, qual)
	Som.tocar("folhas")
	vila.noticias.text = textos.provas.ganhou
	conversa(id, textos.provas[qual + "_fala"])


# O registro de batismo está na igreja: vila/prosa.gd põe esta opção na conversa do Padre Elias.
func opcoes_da_prosa(id: String) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	if id == "Elias" and Partida.cativeiro.gente.malaquias.conhece and Regras.falta_prova(Partida, "batismo"):
		lista.append(opcao(textos.provas.batismo, func() -> void:
			Regras.provar(Partida, "batismo")
			vila.noticias.text = textos.provas.ganhou
			vila.prosa.seguir("Elias", textos.provas.batismo_fala)))
	return lista


# --- A liberdade -------------------------------------------------------------

func ajudar(id: String) -> void:
	var t: Dictionary = textos.ajuda
	var opcoes: Array[Dictionary] = []
	for caminho: String in Regras.CAMINHOS:
		if not Regras.aceita(id, caminho):
			opcoes.append(opcao(nome_do_caminho(id, caminho), recusar.bind(id, caminho)))
		elif caminho == "juiz" and Partida.cativeiro.precos.has(id):
			continue  # o juiz já falou
		else:
			opcoes.append(opcao(nome_do_caminho(id, caminho), seguir_o_caminho.bind(caminho, id), pode(id, caminho)))
	if Regras.aceita(id, "acao"):
		opcoes.append(opcao(nome_do_caminho(id, "acao"), acao, Regras.pode_abrir_acao(Partida)))
	opcoes.append({"texto": textos.voltar, "acao": prosear.bind(id), "sai": true})
	vila.painel.mostrar(nome_de(id, true), t.pergunta + "\n\n" + resumo(id), opcoes)


func resumo(id: String) -> String:
	var t: Dictionary = textos.ajuda
	var linhas: Array[String] = []
	var dados := {"pede": Regras.preco(Partida, id), "tem": Regras.peculio(Partida, id), "noite": Regras.GENTE[id].noite, "n": Partida.cativeiro.provas.size()}
	if Regras.aceita(id, "acao"):
		linhas.append(t.resumo_acao.format(dados))
	else:
		linhas.append((t.resumo_juiz if Partida.cativeiro.precos.has(id) else t.resumo).format(dados))
	var dias := Regras.dias_do_papel(Partida, id)
	if dias > 0:
		linhas.append(t.andando_um if dias == 1 else t.andando.format({"n": dias}))
	return "\n".join(linhas)


func nome_do_caminho(id: String, caminho: String) -> String:
	var t: Dictionary = textos.ajuda
	match caminho:
		"completar":
			return t.completar.format({"n": Regras.falta(Partida, id)})
		"juiz":
			return t.juiz.format({"n": Regras.PETICAO})
		"conversa":
			var dias := Regras.dias_para_pedir(Partida, id)
			if dias > 0:
				return t.conversa_espera.format({"n": dias})
			return t.conversa.format({"quem": tr(textos.senhores[Regras.GENTE[id].senhor]), "n": Regras.chance_da_conversa(Partida, id)})
		"fuga":
			return t.fuga if Tempo.de_noite(vila.hora_de_agora()) or not Regras.aceita(id, "fuga") else t.fuga_dia
	return t.acao.format({"n": Regras.PETICAO, "c": Regras.chance_com_recurso(Partida.cativeiro.provas.size())})


func pode(id: String, caminho: String) -> bool:
	match caminho:
		"completar":
			return Regras.pode_completar(Partida, id)
		"juiz":
			return Regras.pode_ir_ao_juiz(Partida, id)
		"conversa":
			return Regras.dias_para_pedir(Partida, id) == 0
	return Tempo.de_noite(vila.hora_de_agora()) and fuga.is_empty() and not vila.missoes.leva_alguem()


func seguir_o_caminho(caminho: String, id: String) -> void:
	match caminho:
		"completar":
			completar(id)
		"juiz":
			juiz(id)
		"conversa":
			pedir_a_carta(id)
		"fuga":
			fugir(id)


# Quem vai viver a vida é quem escolhe o caminho.
func recusar(id: String, caminho: String) -> void:
	dizer(textos.nomes[id], textos.gente[id].recusa[caminho], [{"texto": textos.voltar, "acao": ajudar.bind(id), "sai": true}] as Array[Dictionary])


func completar(id: String) -> void:
	if Regras.completar(Partida, id):
		Som.tocar("moeda")
		libertou("completar")


func juiz(id: String) -> void:
	if Regras.ir_ao_juiz(Partida, id):
		Som.tocar("moeda")
		contar(textos.feito.juiz)


func pedir_a_carta(id: String) -> void:
	if Regras.conversar(Partida, id):
		libertou("conversa")
	else:
		contar(textos.feito.conversa_nao)


func acao() -> void:
	if Regras.abrir_acao(Partida):
		Som.tocar("moeda")
		contar(textos.feito.acao)


func contar(texto: String) -> void:
	dizer("Narrador", texto, [sair(textos.seguir)] as Array[Dictionary])


func libertou(como: String) -> void:
	Som.tocar("sino")
	contar(textos.feito[como])
	arrumar()


# --- A fuga ------------------------------------------------------------------

func fugir(id: String) -> void:
	if not Regras.pode_fugir(Partida, id):
		contar(textos.feito.seguiu_de_noite)
		return
	var onde: Vector3 = gente[id].global_position
	for quem: String in Regras.junto_de(id):
		gente[quem].hide()
	var novo := Companheiro.new()
	novo.medico = vila.jogador
	novo.nome_dele = textos.nomes[id]
	vila.missoes.add_child(novo)  # é lá que o jogo olha para saber se alguém anda com o doutor
	novo.global_position = onde
	Aparencia.vestir(novo.boneco, textos.nomes[id])
	vila.get_node("Mapa").so_de_perto(novo)
	fuga = {"id": id, "no": novo, "longe": 0.0, "metros": onde.distance_to(Revoltas.CUSTODIO), "capanga": not Partida.valentoes_ligados or randf() > PODE_VIR_CAPANGA}
	vila.noticias.text = textos.andamento.fuga.format({"nome": textos.nomes[id]})
	contar(textos.feito.fuga.format({"nome": textos.nomes[id]}) + (" " + textos.feito.fuga_par if Regras.GENTE[id].has("com") else ""))


func acompanhar_a_fuga(delta: float) -> void:
	var novo: CharacterBody3D = fuga.no
	if vila.conversando:
		return
	var falta: float = novo.global_position.distance_to(Revoltas.CUSTODIO)
	if falta < CHEGOU:
		Regras.fugir(Partida, fuga.id)
		vila.noticias.text = textos.feito.fuga_chegou
		Som.falar("Narrador", textos.feito.fuga_chegou)
		acabar_a_fuga()
		return
	if not fuga.capanga and falta < fuga.metros * 0.6:  # no meio do caminho, alguém pode estar procurando
		fuga.capanga = true
		vila.perigo.briga.mandar("frio", 0, 16.0)
		vila.noticias.text = textos.feito.fuga_atras
	fuga.longe = fuga.longe + delta if novo.perdido() else 0.0
	if fuga.longe > PACIENCIA:
		vila.noticias.text = textos.feito.fuga_perdeu
		acabar_a_fuga()


func acabar_a_fuga() -> void:
	fuga.no.acabou = true
	fuga.no.queue_free()
	for quem: String in Regras.junto_de(fuga.id):
		if gente.has(quem):
			gente[quem].show()
	fuga = {}
	arrumar()


# --- O terreiro --------------------------------------------------------------

# O feitor e a roda existem só enquanto há o que impedir.
func arrumar_o_terreiro() -> void:
	var quem: String = Partida.cativeiro.castigo.get("quem", "")
	if quem and not gente.has(quem):
		quem = ""
	if montado == quem:
		return
	montado = quem
	perguntou = false
	tentados.clear()
	feitor = null
	for antigo in terreiro.get_children():
		antigo.queue_free()
	if quem == "":
		return
	terreiro.global_transform = gente[quem].global_transform
	feitor = Pessoa.instantiate()
	feitor.set_script(Morador)
	feitor.name = "Feitor"
	Aparencia.vestir(feitor, textos.nomes.faustino)
	terreiro.add_child(feitor)
	feitor.position = Vector3(1.9, 0, 0.9)
	feitor.rotation.y = -2.0
	feitor.preparar(textos.nomes.faustino, {"media": textos.castigo.faustino_rua}, "media", vila.jogador)
	for i in 3:
		var vizinho := Pessoa.instantiate()
		Aparencia.por(vizinho, Aparencia.sortear(4100 + i * 7 + Partida.dia, Partida.dia))
		terreiro.add_child(vizinho)
		vizinho.position = Vector3(-1.9 + 1.5 * i, 0, 3.4 - 0.35 * absf(i - 1))
		vizinho.rotation.y = PI
		vizinho.ficar_na_rua()
	vila.get_node("Mapa").so_de_perto(terreiro)


func ver_o_terreiro() -> void:
	if feitor == null or not visible:
		return
	if Tempo.de_noite(vila.hora_de_agora()) and vila.perigo.escolha.opcoes.is_empty():
		var quem := montado
		Regras.aconteceu(Partida)
		vila.noticias.text = textos.castigo.aconteceu.format({"nome": textos.nomes[quem]})
		arrumar_o_terreiro()
		return
	var metros: float = feitor.global_position.distance_to(vila.jogador.global_position)
	if metros > SAIU:
		perguntou = false
	elif metros < PERTO_DO_TERREIRO and not perguntou:
		entrar_no_terreiro()


func entrar_no_terreiro() -> void:
	if feitor == null or not vila.jogador.ativo or vila.conversando or not vila.perigo.escolha.opcoes.is_empty() or vila.perigo.briga.adversario():
		return
	perguntou = true
	perguntar(textos.castigo.fala)


# A rua não para: quem demora a decidir já decidiu.
func perguntar(fala: String) -> void:
	var t: Dictionary = textos.castigo
	var opcoes: Array[Dictionary] = [opcao(t.frente, tentar.bind("frente"))]
	for jeito: String in ["medico", "povo", "medo", "tomar"]:
		if not jeito in tentados:
			opcoes.append(opcao(t[jeito].format({"n": Regras.chance_de_impedir(Partida, jeito)}), tentar.bind(jeito)))
	opcoes.append(opcao(t.embora, virar_as_costas))
	var nome := {"nome": textos.nomes[montado]}
	vila.perigo.escolha.mostrar(t.titulo, fala.format(nome), opcoes, PARA_SE_METER, acabou_o_tempo, no_terreiro)


func no_terreiro() -> bool:
	return feitor != null and feitor.global_position.distance_to(vila.jogador.global_position) < SAIU


# Saiu da roda antes de responder: ainda dá para voltar. Ficou e não respondeu: aconteceu.
func acabou_o_tempo() -> void:
	if no_terreiro():
		virar_as_costas()


func virar_as_costas() -> void:
	Regras.aconteceu(Partida, true)
	vila.noticias.text = textos.castigo.virou
	Som.falar("Narrador", textos.castigo.virou)
	arrumar_o_terreiro()


func tentar(jeito: String) -> void:
	var quem := montado
	var t: Dictionary = textos.castigo
	if not Regras.impedir(Partida, jeito):
		tentados.append(jeito)
		Som.falar("Narrador", t.nao[jeito])
		vila.noticias.text = t.nao[jeito]
		perguntar(t.de_novo)
		return
	arrumar_o_terreiro()
	vila.abrir_painel()
	var seguir := func() -> void:
		await chegar_em(gente[quem])
		dizer(textos.nomes[quem], t.obrigado[quem], [opcao(textos.seguir, parou)] as Array[Dictionary])
	dizer("Narrador", t.sim[jeito], [opcao(textos.seguir, seguir)] as Array[Dictionary])


# Na terceira vez, a resposta deixa de ser do doutor e passa a ser de quem trabalha.
func parou() -> void:
	if Partida.cativeiro.parou:
		contar(textos.castigo.parou)
	else:
		vila.fechar_painel()
