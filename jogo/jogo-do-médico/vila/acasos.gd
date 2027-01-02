extends Node
# O que a rua apronta sozinha: os bêbados do boteco, briga dos outros, ladrão, assalto e emboscada.
# As contas estão em regras/acasos.gd, as frases em textos/acasos.json e a luta em vila/briga.gd.

const Regras = preload("res://regras/acasos.gd")
const Luta = preload("res://vila/luta.gd")
const Aparencia = preload("res://vila/aparencia.gd")
const Cultura = preload("res://vila/cultura.gd")
const Tempo = preload("res://regras/tempo.gd")
const RODA := [Vector3(1.5, 0, -0.9), Vector3(1.9, 0, 0.6), Vector3(0.9, 0, 1.5), Vector3(-0.1, 0, 2.1), Vector3(2.4, 0, 2.0)]  # onde eles cambaleiam, em volta da mesa
const REPARA := 5.0  # metros: de mais longe o bêbado não reconhece ninguém
const ACODE := 14.0  # e de mais longe que isto ele não chega a tempo
const NO_BOTECO := 0.4  # a chance de o dia ter briga de bar
const SUMIU := 30.0  # metros entre o médico e o ladrão
const PARA_ESCOLHER := 10.0

var vila: Node3D
var textos: Dictionary
var briga: Node3D
var espera := INF  # segundos de rua até o próximo acaso
var no_boteco := INF  # segundos perto da mesa até a briga de bar
var bebados: Array[CharacterBody3D] = []


func comecar(dona: Node3D, das_brigas: Node3D) -> void:
	vila = dona
	briga = das_brigas
	textos = JSON.parse_string(FileAccess.get_file_as_string("res://textos/acasos.json"))
	for id: String in textos.bebados:
		if id == "Ze" or Partida.e_visita():
			continue  # Zé já está sentado: vila/cultura.gd. Em visita, os outros vêm do aparelho do dono
		var lugar: Vector3 = RODA[bebados.size()]
		var veste := {"usa_saia": false, "idade": "adulto"}
		chegar_bebado(id, Cultura.BOTECO + lugar, Aparencia.sortear(int(textos.bebados[id].numero), 1, veste))
	if Partida.valentoes_ligados:
		marcar(Regras.PRIMEIRO)
		if Partida.dia > 1 and randf() < NO_BOTECO:
			no_boteco = randf_range(2.0, 6.0)


func chegar_bebado(id: String, lugar: Vector3, aparencia: Dictionary) -> CharacterBody3D:
	var novo: CharacterBody3D = vila.perigo.chamar("bebado", lugar, 0)
	novo.caminhos.assign(RODA.map(func(ponto: Vector3) -> Vector3: return Cultura.BOTECO + ponto))
	novo.quem = id
	novo.vestir(aparencia)
	var feicoes: Dictionary = novo.boneco.feicoes.duplicate()
	feicoes.andar = "bebado"
	novo.boneco.feicoes = feicoes
	novo.set_meta("nome", textos.bebados[id].nome)
	novo.voz = textos.bebados[id].voz
	novo.frases = textos.bebados[id].frases
	novo.calado = randf_range(6.0, 20.0)
	briga.preparar(novo, "bebado")
	novo.golpeou.connect(vila.perigo.sofrer)
	novo.acabou_com_o_rival.connect(ganhou.bind(novo))
	bebados.append(novo)
	return novo


func marcar(entre: Vector2) -> void:
	espera = randf_range(entre.x, entre.y)


# Só acontece alguma coisa com quem está na rua, a pé, sem conversa nem briga.
func na_rua() -> bool:
	var jogador: CharacterBody3D = vila.jogador
	return jogador.ativo and not vila.conversando and not vila.perigo.encerrado and jogador.global_position.x < 60 \
		and jogador.cavalo == null and not jogador.nadando and not vila.cena.espera_na_rua() and not vila.tiroteio.ligado \
		and vila.perigo.escolha.opcoes.is_empty() and not briga.resolvendo and briga.adversario() == null


func _process(delta: float) -> void:
	if vila == null:
		return
	vigiar_ladrao()
	if not Partida.valentoes_ligados or not na_rua():
		return
	bebados.assign(bebados.filter(func(alguem: Variant) -> bool: return is_instance_valid(alguem) and not alguem.is_queued_for_deletion()))
	for alguem in bebados:
		if alguem.ate_o_medico().length() < REPARA:
			reparar(alguem)
	if no_boteco != INF and vila.jogador.global_position.distance_to(Cultura.BOTECO) < 9.0:
		no_boteco -= delta
		if no_boteco <= 0:
			no_boteco = INF
			briga_de_bar()
	espera -= delta
	if espera <= 0:
		acontecer()


# --- Os bêbados --------------------------------------------------------------

func pende(id: String) -> int:
	return Regras.pende(Partida.afinidade(id), Partida.fama, Partida.honra)


# Uma vez por dia ele olha para o médico e resolve se hoje engole ou não engole.
func reparar(alguem: CharacterBody3D) -> void:
	var olhou: String = "olhou:" + alguem.quem
	if olhou in Partida.feito_hoje or alguem.brigando or alguem.estado != "passear":
		return
	Partida.feito_hoje.append(olhou)
	if Regras.lado(pende(alguem.quem), randf()) == "ataca":
		provocar(alguem)


func provocar(alguem: CharacterBody3D) -> void:
	alguem.set_meta("fala", textos.bebados[alguem.quem].ataca)
	alguem.gritou = true  # a frase dele é a da conversa
	alguem.cobrando = true


func beber_com(alguem: CharacterBody3D) -> void:
	var ficha: Dictionary = textos.bebados[alguem.quem]
	var frases: Dictionary = textos.bebado
	var pagou: String = "dose:" + alguem.quem
	var pediu: String = "conselho:" + alguem.quem
	alguem.estado = "conversa"
	alguem.fala.hide()
	var soltar := func() -> void:
		if is_instance_valid(alguem) and alguem.estado == "conversa":
			alguem.estado = "passear"
	var opcoes: Array[Dictionary] = [
		{"texto": frases.pagou_hoje if pagou in Partida.feito_hoje else frases.pagar,
			"ativa": Partida.dinheiro >= 1 and not pagou in Partida.feito_hoje, "acao": func() -> void:
				Partida.feito_hoje.append(pagou)
				Partida.dinheiro -= 1
				Partida.aproximar(alguem.quem, 10)
				Som.tocar("vidro")
				alguem.dizer(ficha.agradece)
				soltar.call()},
		{"texto": frases.prosa, "acao": func() -> void:
			alguem.dizer(ficha.frases.pick_random())
			soltar.call()},
		{"texto": frases.conselho.format({"chance": Partida.chance_de_convencer(alguem.quem)}), "ativa": not pediu in Partida.feito_hoje, "acao": func() -> void:
			Partida.feito_hoje.append(pediu)
			var deu: bool = Partida.convencer(alguem.quem)
			Partida.aproximar(alguem.quem, 6 if deu else -4)
			Partida.aplicar({"dinheiro": 0, "honra": 2 if deu else 0, "fama": 0})
			vila.legendar(null, ficha.voz, frases.conselho_sim if deu else frases.conselho_nao)
			soltar.call()}]
	vila.perigo.escolha.mostrar(ficha.nome, frases.como[Partida.nivel_de_afinidade(alguem.quem)], opcoes, INF, soltar,
		func() -> bool: return is_instance_valid(alguem) and alguem.estado == "conversa" and alguem.ate_o_medico().length() < 4.0)


# O médico bateu num bêbado. Ele não foge: ele acha ótimo.
func apanhou(alguem: CharacterBody3D) -> void:
	if alguem.contra_o_medico():
		return
	Partida.agredir()
	Partida.aproximar(alguem.quem, -20)
	if alguem.vida > 0:
		alguem.remove_meta("aliado")
		alguem.alheia = false
		alguem.rival = null
		briga.partir(alguem, true)


# Começou uma briga com o médico: cada bêbado por perto resolve se entra, e de que lado.
func tomar_partido() -> void:
	if not is_instance_valid(briga.quem):
		return
	if vila.cultura.ze.is_visible_in_tree() and briga.quem.quem != "Ze" and vila.cultura.ze.global_position.distance_to(vila.jogador.global_position) < ACODE \
			and Regras.lado(pende("Ze"), randf()) == "defende":
		levantar_ze()
	for alguem in bebados:
		if not is_instance_valid(alguem) or alguem.brigando or alguem.estado == "caido" or alguem.ate_o_medico().length() > ACODE:
			continue
		match Regras.lado(pende(alguem.quem), randf()):
			"defende":
				defender(alguem)
			"ataca":
				atacar(alguem)


func defender(alguem: CharacterBody3D) -> void:
	alguem.set_meta("aliado", true)
	alguem.alheia = true
	alguem.brigando = true
	alguem.estado = "passear"
	alguem.falta = randf_range(0.2, 0.8)
	alguem.dizer(textos.bebados[alguem.quem].defende)
	vila.noticias.text = textos.entrou_na_briga.format({"nome": alguem.get_meta("nome")})
	proximo_rival(alguem)


func atacar(alguem: CharacterBody3D) -> void:
	var bando: Array = briga.quem.get_meta("bando", [briga.quem])
	bando.append(alguem)
	for outro in bando:
		if is_instance_valid(outro):
			outro.set_meta("bando", bando)
	alguem.alheia = false
	alguem.brigando = true
	alguem.estado = "passear"
	alguem.falta = randf_range(1.0, 2.0)
	alguem.dizer(textos.bebados[alguem.quem].ataca)
	vila.noticias.text = textos.entrou_contra.format({"nome": alguem.get_meta("nome")})


# Quem ajuda pega um dos que atacam o médico. Quando não sobra nenhum, volta para a mesa.
func proximo_rival(alguem: CharacterBody3D) -> void:
	alguem.rival = null
	for outro in vila.get_node("Gente").get_children():
		if outro.contra_o_medico() and outro.estado != "caido":
			alguem.rival = outro
			return
	sossegar(alguem)


# Zé vive sentado na mesa. Para brigar, ele se levanta, e isso já é uma prova de amizade.
func levantar_ze() -> void:
	defender(por_ze_de_pe())


func por_ze_de_pe() -> CharacterBody3D:
	var ze: Node3D = vila.cultura.ze
	var de_pe := chegar_bebado("Ze", ze.global_position, {})
	Aparencia.copiar(ze, de_pe.boneco)
	ze.hide()
	return de_pe


# Acabou para ele: abaixa os braços e volta a beber.
func sossegar(alguem: CharacterBody3D) -> void:
	for nota: String in ["aliado", "bando", "fala"]:
		alguem.remove_meta(nota)
	alguem.brigando = false
	alguem.cobrando = false
	alguem.alheia = false
	alguem.rival = null
	alguem.golpe = -1.0
	if alguem.estado == "caido":
		alguem.falta = 2.5
		return
	alguem.estado = "passear"
	alguem.destino = Vector3.INF
	alguem.vida = int(alguem.get_meta("vida_cheia"))
	Luta.soltar(alguem.boneco)
	if alguem.quem == "Ze":
		vila.cultura.ze.show()
		alguem.queue_free()


# Fim da briga do médico. Quem ajudou fica mais perto dele, e quem apanhou por ele, mais ainda.
func agradecer() -> void:
	for alguem in vila.get_node("Gente").get_children():
		if not alguem.has_meta("aliado"):
			continue
		if alguem.papel == "bebado":
			var caiu: bool = alguem.estado == "caido"
			Partida.aproximar(alguem.quem, 8 if caiu else 3)
			if caiu:
				vila.noticias.text = textos.acudiu.format({"nome": alguem.get_meta("nome")})
			sossegar(alguem)
		else:
			alguem.ir_embora(vila.perigo.frases_da_rua)


# --- Briga dos outros --------------------------------------------------------

func briga_de_bar() -> void:
	var livres := bebados.filter(func(alguem: CharacterBody3D) -> bool:
		return alguem.quem != "Ze" and alguem.estado == "passear" and not alguem.brigando and not alguem.cobrando)
	if livres.size() < 2:
		return
	livres.shuffle()
	brigar_entre(livres[0], livres[1], textos.briga.no_boteco)


# Dois desconhecidos, no meio do caminho.
func briga_na_rua() -> void:
	var dois: Array[CharacterBody3D] = []
	for i in 2:
		var ele: CharacterBody3D = briga.mandar("bravo", i, 12.0)
		ele.empunhar("")
		ele.set_meta("nome", textos.briga.de_camisa[i])
		ele.acabou_com_o_rival.connect(ganhou.bind(ele))
		dois.append(ele)
	brigar_entre(dois[0], dois[1], textos.briga.na_rua)


func brigar_entre(um: CharacterBody3D, outro: CharacterBody3D, manchete: String) -> void:
	var dupla := [um, outro]
	for i in 2:
		var ele: CharacterBody3D = dupla[i]
		ele.alheia = true
		ele.rival = dupla[1 - i]
		ele.vida = 4
		ele.guarda = 0.1
		ele.brigando = true
		ele.estado = "passear"
		ele.falta = 0.5 + 0.4 * i
	um.dizer(textos.briga.comeca.pick_random())
	Som.tocar("vidro", um)
	vila.noticias.text = manchete
	var amizade := roundi((Partida.afinidade(um.quem) + Partida.afinidade(outro.quem)) / 2.0)
	var chance := Regras.chance_de_apartar(Partida.chance_de_convencer(), amizade)
	var opcoes: Array[Dictionary] = [
		{"texto": textos.briga.apartar.format({"chance": chance}), "acao": apartar.bind(um, outro, chance)},
		{"texto": textos.briga.olhar, "acao": func() -> void: pass},
		{"texto": textos.briga.ajudar.format({"nome": um.get_meta("nome")}), "acao": ajudar.bind(um, outro)},
		{"texto": textos.briga.ajudar.format({"nome": outro.get_meta("nome")}), "acao": ajudar.bind(outro, um)}]
	vila.perigo.escolha.mostrar(manchete, textos.briga.motivos.pick_random(), opcoes, PARA_ESCOLHER + 4.0, Callable(), func() -> bool:
		return is_instance_valid(um) and is_instance_valid(outro) and um.brigando and outro.brigando \
			and um.estado != "caido" and outro.estado != "caido" and um.ate_o_medico().length() < 16.0)


func apartar(um: CharacterBody3D, outro: CharacterBody3D, chance: int) -> void:
	Partida.praticar("persuasao", Partida.PONTOS_POR_USO)
	if Partida.dado.randf() * 100 < chance:
		for ele: CharacterBody3D in [um, outro]:
			separar(ele, 10)
		Partida.aplicar({"dinheiro": 0, "honra": 3, "fama": 3})
		vila.noticias.text = textos.briga.apartou
		return
	# Quem gosta menos do médico vira contra ele. O outro aproveita para descansar.
	var pior := um if Partida.afinidade(um.quem) <= Partida.afinidade(outro.quem) else outro
	separar(outro if pior == um else um, 0)
	pior.rival = null
	pior.alheia = false
	briga.partir(pior, false)
	vila.noticias.text = textos.briga.nao_apartou


func separar(ele: CharacterBody3D, afeto: int) -> void:
	if ele.papel == "bebado":
		sossegar(ele)
		if afeto:
			Partida.aproximar(ele.quem, afeto)
	else:
		ele.ir_embora(vila.perigo.frases_da_rua)


func ajudar(amigo: CharacterBody3D, outro: CharacterBody3D) -> void:
	amigo.set_meta("aliado", true)
	for par: Array in [[amigo, 15], [outro, -15]]:
		if par[0].papel == "bebado":
			Partida.aproximar(par[0].quem, par[1])
	outro.alheia = false  # agora a briga dele também é com o médico
	briga.partir(outro, false)
	vila.noticias.text = textos.briga.ajudou


# Alguém derrubou o seu rival. Se era ajuda ao médico, procura outro; se era briga deles, acabou.
func ganhou(ele: CharacterBody3D) -> void:
	var caido: Node3D = ele.rival
	if ele.has_meta("aliado"):
		proximo_rival(ele)
		return
	if ele.contra_o_medico():
		ele.rival = null
		return
	separar(ele, 0)
	if not is_instance_valid(caido) or caido.has_meta("aliado"):
		return
	caido.falta = 14.0
	vila.noticias.text = textos.briga.acabou.format({"nome": maiuscula(caido.get_meta("nome"))})
	if not na_rua() or caido.ate_o_medico().length() > 12.0:
		separar_caido(caido)
		return
	var deixar := func() -> void:
		if is_instance_valid(caido):
			separar_caido(caido)
	var opcoes: Array[Dictionary] = [
		{"texto": textos.briga.cuidar, "acao": cuidar.bind(caido)},
		{"texto": textos.briga.deixar, "acao": deixar}]
	vila.perigo.escolha.mostrar(maiuscula(caido.get_meta("nome")), vila.noticias.text, opcoes, PARA_ESCOLHER, deixar)


func maiuscula(texto: String) -> String:
	return texto.left(1).to_upper() + texto.substr(1)


func separar_caido(ele: CharacterBody3D) -> void:
	if ele.papel == "bebado":
		sossegar(ele)
		return
	ele.ir_embora(vila.perigo.frases_da_rua)
	ele.estado = "caido"
	ele.falta = 2.5


func cuidar(ele: Variant) -> void:
	if not is_instance_valid(ele):
		return
	await vila.agir(vila.gestos.socorrer.bind(ele.global_position))
	Partida.praticar("medicina", Partida.PONTOS_POR_USO)
	Partida.aplicar({"dinheiro": 0, "honra": 4, "fama": 2})
	vila.noticias.text = textos.briga.cuidou
	if is_instance_valid(ele):
		if ele.papel == "bebado":
			Partida.aproximar(ele.quem, 15)
		separar_caido(ele)


# --- Acasos ------------------------------------------------------------------

func acontecer(qual := "") -> void:
	marcar(Regras.SEGUINTES)
	if Partida.feito_hoje.count("acaso") >= Regras.POR_DIA:
		espera = INF
		return
	var fora: bool = vila.perigo.feras.no_mato()
	if qual == "":
		var mal_queridos: int = Partida.inimigos.size() + Partida.desafetos().size()
		qual = Regras.sortear(Regras.pesos(Partida.dia, Tempo.de_noite(vila.ceu.hora_certa), Partida.dinheiro, Partida.honra, mal_queridos,
			Partida.Politica.muda("ladrao", 1, Partida), Partida.Politica.muda("assalto", 1, Partida), fora), randf())
	if qual == "":
		return
	Partida.feito_hoje.append("acaso")
	match qual:
		"roubo":
			roubar()
		"assalto":
			assaltar()
		"emboscada":
			emboscar()
		"briga":
			briga_na_rua()
		"encontrao":
			vila.perigo.rixa.esbarrar()
		"fera":
			vila.perigo.feras.aparecer()


func roubar() -> CharacterBody3D:
	var ladrao: CharacterBody3D = vila.perigo.chamar("ladrao", briga.ponto_a(14.0), Partida.cidade)
	ladrao.vestir(Aparencia.sortear(700 + Partida.dia * 5, Partida.dia, {"usa_saia": false, "idade": "adulto"}))
	ladrao.voz = textos.roubo.voz
	ladrao.roubou.connect(func() -> void:
		if vila.conversando or not vila.jogador.ativo or vila.jogador.esquiva > 0:
			ladrao.estado = "passear"  # com o médico parado numa conversa, ele disfarça e espera
			return
		ladrao.levou = Regras.quanto_rouba(Partida.dinheiro, randf())
		Partida.dinheiro -= ladrao.levou
		Som.tocar("moeda")
		vila.noticias.text = textos.roubo.levou.format({"n": ladrao.levou}))
	ladrao.caiu.connect(pegar.bind(ladrao))
	return ladrao


func vigiar_ladrao() -> void:
	for ladrao: Node in vila.perigo.do_papel("ladrao"):
		if ladrao.estado == "fugir" and ladrao.ate_o_medico().length() > SUMIU:
			vila.noticias.text = textos.roubo.escapou.format({"n": ladrao.levou})
			ladrao.queue_free()


func pegar(ladrao: CharacterBody3D) -> void:
	if ladrao.has_meta("pego"):
		return
	ladrao.set_meta("pego", true)
	Partida.dinheiro += ladrao.levou
	ladrao.levou = 0
	if ladrao.estado != "caido":
		ladrao.estado = "rendido"
		Luta.pose(ladrao.boneco, "rendido", 0.3)
	ladrao.falta = INF
	Som.falar(textos.roubo.voz, textos.roubo.pego)
	var opcoes: Array[Dictionary] = []
	for resposta: Dictionary in textos.roubo.opcoes:
		opcoes.append({"texto": resposta.texto, "ativa": Partida.dinheiro >= int(resposta.get("custo", 0)), "acao": soltar_ladrao.bind(ladrao, resposta)})
	vila.perigo.escolha.mostrar(textos.roubo.titulo, textos.roubo.pego, opcoes, PARA_ESCOLHER, soltar_ladrao.bind(ladrao, textos.roubo.opcoes[1]))


func soltar_ladrao(ladrao: Variant, resposta: Dictionary) -> void:
	Partida.resolver_encontro(resposta, "")
	vila.noticias.text = resposta.fim
	if not is_instance_valid(ladrao):
		return
	separar_caido(ladrao) if ladrao.estado == "caido" else ladrao.ir_embora(vila.perigo.frases_da_rua)
	vila.perigo.policiar()


func assaltar() -> CharacterBody3D:
	var ele: CharacterBody3D = briga.mandar("frio")
	ele.set_meta("exige", Regras.quanto_exige(Partida.dinheiro))
	ele.set_meta("fala", textos.assalto.fala)
	ele.set_meta("nome", textos.assalto.nome)
	return ele


# O primeiro fala por todos. Os outros já vêm fechando os lados.
func emboscar() -> Array:
	var bando := []
	var humores := ["frio", "bravo"] + (["medroso"] if Partida.honra <= -40 or Partida.dia > 15 else [])
	for i in humores.size():
		var ele: CharacterBody3D = briga.mandar(humores[i], i * 3)
		bando.append(ele)
	for ele: CharacterBody3D in bando:
		ele.set_meta("bando", bando)
		if ele != bando[0]:
			ele.empunhar("")
			ele.encarou.disconnect(briga.encarar.bind(ele))
	bando[0].set_meta("fala", textos.emboscada.fala)
	vila.noticias.text = textos.emboscada.aviso.format({"n": bando.size()})
	Som.tocar("apito", bando[0])
	return bando
