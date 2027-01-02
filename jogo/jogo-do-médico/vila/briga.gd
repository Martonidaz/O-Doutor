extends Node3D
# As brigas de rua: quem vem tirar satisfação, a conversa antes do soco, o soco e o que sobra depois.
# Nada aqui para o jogo: as escolhas aparecem embaixo (vila/escolha.gd) e a rua continua andando.
# As contas estão em regras/briga.gd, as animações em vila/luta.gd e quem ataca é vila/gente.gd.

const Regras = preload("res://regras/briga.gd")
const Capoeira = preload("res://regras/capoeira.gd")
const Luta = preload("res://vila/luta.gd")
const Vista = preload("res://regras/vista.gd")
const Aparencia = preload("res://vila/aparencia.gd")
const Placar = preload("res://vila/placar.gd")
const Gente = preload("res://vila/gente.gd")
const Bicho = preload("res://vila/bicho.gd")
const Rixas = preload("res://regras/rixas.gd")
const Dificuldade = preload("res://regras/dificuldade.gd")
const Crimes = preload("res://regras/crimes.gd")

signal acabou(alguem: Variant, como: String)

const PERTO := 9.0  # metros: daqui para dentro o médico fica em guarda
const LARGOU := 18.0  # e daqui para fora, fugiu
const ESPERA_DO_VALENTAO := Vector2(35.0, 90.0)  # segundos de rua até ele aparecer
# As falas de cada humor foram gravadas com uma voz só. A lista se repete em ferramentas/gerar_vozes.py.
const VOZES := {"bebado": "passante homem 1", "bravo": "passante homem 2", "medroso": "passante homem 3", "frio": "capanga"}
const DE_LADO := 1.15  # metros que a câmera sai para o lado, para o médico não tapar o outro
const RECUO := 5.0  # e a distância dela numa briga; fora, é a de sempre
const GUARDA_CUSTA := 6.0  # de fôlego, para ninguém ficar piscando a guarda
const RECARGA := 1.6  # segundos para a garrucha
const ESQUIVA_CUSTA := 12.0  # de fôlego
const PARA_RESPONDER := 9.0  # segundos até ele cansar de esperar e bater
const PARA_DECIDIR := 12.0  # e para o médico resolver o que faz com quem caiu
const GUARDA_MAIOR := 0.5  # ninguém segura mais que metade dos golpes
const OUVE_ATE := 6.5  # metros: mais longe que isto, ninguém está conversando

var vila: Node3D
var textos: Dictionary
var quem: CharacterBody3D  # com quem é a briga de agora
var comecou := false  # foi o médico quem bateu primeiro
var ele_tinha_arma := false
var tentou: Array[String] = []  # os jeitos de conversar já gastos nesta briga
var postura := ""  # a do médico: "", "guarda" ou "alta"
var vez := 0  # o golpe da sequência
var desde := INF  # segundos desde o último golpe do médico
var recarregando := 0.0
var descanso: Array[float] = [0.0, 0.0, 0.0]  # segundos até cada golpe de capoeira poder sair de novo
var jogou := false  # já usou capoeira nesta briga
var ginga := 0.0
var espera := INF  # segundos até aparecer alguém
var resolvendo := false  # o painel do fim está na tela, ou quase
var distancia_da_camera := 4.2
var placar := Placar.new()


func comecar(dona: Node3D, dos_perigos: Dictionary) -> void:
	vila = dona
	textos = dos_perigos.briga
	placar.briga = self
	distancia_da_camera = vila.jogador.braco.spring_length
	vila.get_node("Interface").add_child(placar)
	vila.get_node("Interface").move_child(placar, 0)
	vila.jogador.levantou_a_guarda.connect(func() -> void: Partida.gastar_folego(GUARDA_CUSTA))
	vila.jogador.esquivou.connect(esquivar)
	if Partida.valentoes_ligados and Regras.vem_alguem(Partida.dia, not Partida.brigas.is_empty(), Partida.honra, randf()):
		espera = randf_range(ESPERA_DO_VALENTAO.x, ESPERA_DO_VALENTAO.y)
	Luta.empunhar(vila.jogador.boneco, "")


# Quem está brigando com o médico agora, ou null. Dentro de uma casa, é o dono dela. No mato, pode ser um bicho.
func adversario() -> Node3D:
	var perto: Node3D = null
	var menor := PERTO
	for alguem in vila.get_node("Gente").get_children():
		if alguem.contra_o_medico() and alguem.estado != "caido" and not alguem.is_queued_for_deletion():
			var longe: float = alguem.ate_o_medico().length()
			if longe < menor:
				menor = longe
				perto = alguem
	if perto == null:
		for bicho in vila.get_node("Bichos").get_children():
			if bicho.brigando and bicho.estado != "caido" and bicho.ate_o_medico().length() < menor:
				menor = bicho.ate_o_medico().length()
				perto = bicho
	return perto


func _process(delta: float) -> void:
	if vila == null:
		return
	desde += delta
	recarregando = maxf(0.0, recarregando - delta)
	for i in descanso.size():
		descanso[i] = maxf(0.0, descanso[i] - delta)
	ginga -= delta
	var outro := adversario()
	cuidar_da_postura(outro)
	var de_perto: bool = outro != null or vila.perigo.roda.ligada
	var braco: SpringArm3D = vila.jogador.braco
	var camera: Camera3D = braco.get_node("Camera")
	camera.h_offset = move_toward(camera.h_offset, folga_do_lado(camera) if de_perto else 0.0, delta * 2.5)
	braco.spring_length = move_toward(braco.spring_length, RECUO if de_perto else distancia_da_camera, delta * 2.5)
	if vila.conversando or vila.perigo.encerrado:
		return
	if is_instance_valid(quem) and quem.brigando and quem.estado != "caido" and not resolvendo \
			and quem.ate_o_medico().length() > LARGOU:
		escapar()
	esperar_alguem(delta)


# Junto de uma casa, a câmera não pode ir para o lado: entraria na parede.
func folga_do_lado(camera: Camera3D) -> float:
	var daqui: Vector3 = camera.global_position
	var reta := PhysicsRayQueryParameters3D.create(daqui, daqui + camera.global_basis.x * (DE_LADO + 0.4), 1)
	var batida := get_world_3d().direct_space_state.intersect_ray(reta)
	return DE_LADO if batida.is_empty() else maxf(0.0, daqui.distance_to(batida.position) - 0.5)


# Em guarda quando há briga; de braços soltos quando ela acaba.
func cuidar_da_postura(outro: Node3D) -> void:
	var jogador: CharacterBody3D = vila.jogador
	var boneco: Node3D = jogador.boneco
	var livre: bool = not vila.conversando and not vila.perigo.encerrado and jogador.cavalo == null and not jogador.nadando
	if not livre:
		if postura != "" and not resolvendo:
			Luta.soltar_ja(boneco)
		postura = ""
		return
	if boneco.posando or vila.ocupado:
		return
	var quer := "alta" if jogador.guarda_ha >= 0 else "guarda" if outro or desde < 1.0 or resolvendo or vila.perigo.roda.ligada else ""
	if quer == "alta" and outro:
		olhar(outro)
	if quer == "guarda" and Partida.capoeira > 0 and Partida.arma == "" and desde > 0.45 and not resolvendo:
		gingar(boneco)
		return
	if quer == postura:
		return  # sem isto, cada quadro recomeçaria o gesto e o braço nunca chegaria
	postura = quer
	match quer:
		"alta":
			Luta.pose(boneco, "guarda_alta", 0.09)
		"guarda":
			Luta.pose(boneco, "guarda")
		_:
			Luta.soltar(boneco)


# Quem aprendeu com o mestre não fica parado: troca de lado a cada meio segundo.
func gingar(boneco: Node3D) -> void:
	if ginga > 0 and postura == "guarda":
		return
	ginga = 0.48
	postura = "guarda"
	Luta.pose(boneco, "ginga_e" if boneco.torcao > 0 else "ginga_d", 0.4)


func esquivar() -> void:
	Partida.gastar_folego(ESQUIVA_CUSTA * (Capoeira.ESQUIVA_MAIS_BARATA if Partida.capoeira > 0 else 1.0))
	Som.tocar("folhas", null, 1.2, -6.0)
	if not vila.jogador.boneco.posando and not vila.ocupado:
		Luta.reagir(vila.jogador.boneco, "esquivou", 0.16)
		postura = "guarda"
		desde = 0.0


func olhar(alguem: Node3D) -> void:
	var ate: Vector3 = alguem.global_position - vila.jogador.global_position
	vila.jogador.boneco.rotation.y = atan2(ate.x, ate.z)


# --- Quem vem ----------------------------------------------------------------

func esperar_alguem(delta: float) -> void:
	if espera == INF or not vila.jogador.ativo or vila.jogador.global_position.x > 60 or vila.jogador.cavalo \
			or vila.jogador.nadando or vila.cena.espera_na_rua() or vila.tiroteio.ligado or adversario():
		return
	espera -= delta
	if espera <= 0:
		espera = INF
		mandar(["bebado", "bravo", "medroso", "frio"].pick_random())


# Põe na rua alguém procurando o doutor, a uma distância de onde dá para ver que ele vem.
# "qual" é 0 para o ponto mais perto dessa distância, 1 para o segundo...
func mandar(humor: String, qual := 0, longe := 20.0) -> CharacterBody3D:
	var novo: CharacterBody3D = vila.perigo.chamar("valentao", ponto_a(longe, qual), Partida.cidade)
	var veste := {"usa_saia": false, "idade": "adulto"}
	if humor == "frio":
		novo.vestir(Aparencia.uniforme("capanga", Partida.dia * 31))
	else:
		novo.vestir(Aparencia.sortear(500 + Partida.dia * 7 + qual, Partida.dia, veste))
	if humor == "bebado":
		var feicoes: Dictionary = novo.boneco.feicoes.duplicate()
		feicoes.andar = "bebado"
		novo.boneco.feicoes = feicoes
	novo.voz = VOZES[humor]
	preparar(novo, humor)
	novo.empunhar({"frio": "facao", "bravo": "cacete"}.get(humor, ""))
	return novo


# Um ponto das ruas desta cidade a mais ou menos "longe" metros do médico.
func ponto_a(longe: float, qual := 0) -> Vector3:
	var pontos: Array = vila.perigo.caminhos(Partida.cidade)
	var daqui: Vector3 = vila.jogador.global_position
	pontos.sort_custom(func(a: Vector3, b: Vector3) -> bool:
		return absf(a.distance_to(daqui) - longe) < absf(b.distance_to(daqui) - longe))
	return pontos[qual % pontos.size()]


# Liga os sinais de quem pode brigar. Serve para o valentão, o capanga e quem resolveu revidar.
func preparar(alguem: CharacterBody3D, humor: String) -> void:
	alguem.brigando = false
	alguem.humor = humor
	alguem.dificultar(dificuldade_de(alguem, humor))
	alguem.guarda = clampf(Regras.HUMORES[humor].guarda + alguem.estilo.guarda, 0.0, GUARDA_MAIOR)
	alguem.medo = 0.3 * Regras.HUMORES[humor].rende
	if alguem.papel in alguem.SOLTOS:
		alguem.golpeou.connect(vila.perigo.sofrer)
	if alguem.papel in alguem.SOLTOS or alguem.papel == "bebado":
		alguem.vida = Dificuldade.vida(Regras.HUMORES[humor].vida, alguem.dificuldade, alguem.fraqueza())
		alguem.set_meta("vida_cheia", alguem.vida)
	elif alguem.papel == "capanga":
		alguem.vida = Dificuldade.vida(alguem.PAPEIS.capanga.vida, alguem.dificuldade, alguem.fraqueza())
		alguem.set_meta("vida_cheia", alguem.vida)
	alguem.viu.connect(func() -> void: alguem.dizer(textos.gritos[humor].pick_random()))
	alguem.encarou.connect(encarar.bind(alguem))
	alguem.caiu.connect(vencer.bind(alguem, "caiu"))
	alguem.rendeu.connect(vencer.bind(alguem, "rendeu"))


# Quem tem nome tem os seus números. Os outros são sorteados, dentro do que combina com o humor.
func dificuldade_de(alguem: CharacterBody3D, humor: String) -> Dictionary:
	if alguem.has_meta("dificuldade"):
		return alguem.get_meta("dificuldade")
	if alguem.papel == "bebado" and alguem.quem != "":
		return Dificuldade.de(alguem.quem)
	return Dificuldade.de_estranho(randi(), humor)


# O jeito de brigar, em uma frase que já diz o que fazer.
func como_ele_luta(alguem: CharacterBody3D) -> String:
	return no_genero(alguem, textos.estilos[alguem.dificuldade.luta])


# Apanhou sem ter feito nada e se levantou querendo resposta.
func revidar(alguem: CharacterBody3D, foi_o_medico := true) -> void:
	alguem.papel = "valentao"
	var humor: String = ["bravo", "bravo", "medroso"].pick_random()
	preparar(alguem, humor)
	partir(alguem, foi_o_medico)
	alguem.dizer(textos.revidou.pick_random())


# Começa a pancadaria.
func partir(alguem: CharacterBody3D, foi_o_medico: bool) -> void:
	if quem != alguem:
		quem = alguem
		comecou = foi_o_medico
		ele_tinha_arma = alguem.arma != ""
		tentou.clear()
	for outro in bando_de(alguem):
		outro.brigando = true
		outro.estado = "passear"  # quem decide daqui em diante é decidir_lutador
		outro.falta = 0.7 if outro == alguem else randf_range(1.2, 2.2)
	vila.perigo.acasos.tomar_partido()


# --- Antes do soco -----------------------------------------------------------

func pode_encarar(alguem: Node) -> bool:
	return not vila.conversando and not vila.ocupado and not vila.perigo.encerrado and not resolvendo \
		and vila.perigo.escolha.opcoes.is_empty() \
		and vila.jogador.global_position.x < 60 and vila.jogador.cavalo == null and not vila.jogador.nadando \
		and alguem.estado != "caido"


# Ele chega, empurra, e o médico escolhe sem que nada pare: conversar, brigar ou correr.
# No meio da briga também dá para falar. Ele ouve um instante, mas não abaixa a guarda.
func encarar(alguem: CharacterBody3D) -> void:
	if not pode_encarar(alguem):
		return
	alguem.fala.hide()
	if alguem.brigando:
		alguem.golpe = -1.0
		alguem.falta = maxf(alguem.falta, 1.6)
		perguntar(alguem, "")
		return
	alguem.estado = "conversa"
	quem = alguem
	comecou = false
	ele_tinha_arma = alguem.arma != ""
	tentou.clear()
	provocar(alguem)
	var fala := fala_de(alguem)
	Som.falar(voz_de(alguem), fala)
	perguntar(alguem, fala)


# O empurrão não tira vida. É o corpo dizendo o que a boca vai dizer depois.
func provocar(alguem: CharacterBody3D) -> void:
	Luta.pose(alguem.boneco, "chamou" if alguem.humor == "bebado" else "bateu_no_peito", 0.2)
	await vila.gestos.esperar(0.4)
	if not is_instance_valid(alguem) or alguem.estado != "conversa":
		return  # o médico respondeu antes, com a boca ou com a mão
	Luta.armar(alguem.boneco, "empurrao", 0.2)
	await vila.gestos.esperar(0.22)
	if not is_instance_valid(alguem) or alguem.estado != "conversa":
		return
	Luta.bater(alguem.boneco, "empurrao")
	if alguem.ate_o_medico().length() > 2.2:
		return
	Som.tocar("golpe", null, 0.8, -6.0)
	vila.jogador.velocity += alguem.ate_o_medico().normalized() * 4.0
	if not vila.ocupado and not vila.jogador.boneco.posando:
		Luta.reagir(vila.jogador.boneco, "apanhou", 0.25)
		postura = "guarda"
		desde = 0.0


func nome_de(alguem: Node) -> String:
	if alguem.papel == "capanga":
		return vila.perigo.textos.encontros.capanga.nome.format(ficha(alguem))
	if alguem.has_meta("nome"):
		return alguem.get_meta("nome")
	return textos.nomes[alguem.humor]


func ficha(alguem: Node) -> Dictionary:
	return {"nome": vila.prosa.apelido(alguem.quem) if vila.moradas.fichas.has(alguem.quem) else vila.ficha_de(alguem.quem).get("nome", alguem.quem)}


func fala_de(alguem: Node) -> String:
	if alguem.has_meta("fala"):
		return alguem.get_meta("fala")
	if alguem.papel == "capanga":
		return vila.perigo.textos.encontros.capanga.fala.format(ficha(alguem))
	return textos.falas[alguem.humor].pick_random()


# Tudo numa tela só: cada jeito de falar com a sua chance, e as duas saídas que não gastam conversa.
func perguntar(alguem: CharacterBody3D, texto: String) -> void:
	var opcoes: Array[Dictionary] = []
	if alguem.has_meta("exige"):
		var quanto: int = mini(alguem.get_meta("exige"), Partida.dinheiro)
		opcoes.append({"texto": vila.perigo.acasos.textos.assalto.entregar.format({"n": quanto}), "acao": entregar.bind(alguem, quanto)})
	if alguem.has_meta("mata"):
		opcoes.append(vila.perigo.sina.opcao_de_pagar(alguem))
	for resposta: Dictionary in respostas_para(alguem):
		if not ((alguem.has_meta("exige") or alguem.has_meta("mata")) and resposta.jeito in ["pagar", "desculpar"]):  # ele já disse o preço
			opcoes.append(opcao_de(alguem, resposta))
	if not alguem.brigando:
		opcoes.append({"texto": textos.opcoes.brigar, "acao": brigar.bind(alguem)})
		opcoes.append({"texto": textos.opcoes.correr, "acao": correr.bind(alguem)})
	vila.perigo.escolha.mostrar(nome_de(alguem), texto, opcoes, PARA_RESPONDER, cansar.bind(alguem),
		func() -> bool: return is_instance_valid(alguem) and alguem.estado in ["conversa", "passear"] and alguem.ate_o_medico().length() < OUVE_ATE)


# O humor dele fecha alguns jeitos, e o botão diz por quê.
func opcao_de(alguem: CharacterBody3D, resposta: Dictionary) -> Dictionary:
	var jeito: String = resposta.jeito
	var custo: int = resposta.get("custo", 0)
	var escrito: String = resposta.texto
	var ativa := Partida.dinheiro >= custo
	if Regras.fechado(alguem.humor, jeito, alguem.machucado()):
		escrito += "  (%s)" % textos.fechado[alguem.humor][jeito]
		ativa = false
	elif jeito + escrito in tentou:
		escrito += "  (%s)" % textos.ja_tentou
		ativa = false
	elif resposta.has("falha"):
		escrito += "  (%d%%)" % Partida.chance_na_briga(jeito, alguem.humor, alguem.machucado(), alguem.dificuldade)
	return {"texto": escrito, "ativa": ativa, "acao": falar.bind(alguem, resposta)}


# Ninguém respondeu, ou o médico foi andando. Ele entende as duas coisas do mesmo jeito.
# "alguem" vem sem tipo porque pode já ter sumido da rua, e o Godot recusa passar adiante quem não existe.
func cansar(alguem: Variant) -> void:
	if is_instance_valid(alguem) and alguem.estado == "conversa":
		partir(alguem, false)


func voz_de(alguem: Node) -> String:
	return "capanga" if alguem.papel == "capanga" else alguem.minha_voz()


# O que ele responde no meio de uma conversa de briga foi gravado com as vozes de VOZES e com uma de mulher.
func voz_da_resposta(alguem: Node) -> String:
	if alguem.papel == "morador" or alguem.voz.begins_with("passante mulher"):
		return "passante mulher 1" if Rixas.dela(alguem.boneco) else VOZES.bravo
	return voz_de(alguem)


func no_genero(alguem: Node, texto: String) -> String:
	return Regras.no_feminino(texto) if Rixas.dela(alguem.boneco) else texto


func correr(alguem: CharacterBody3D) -> void:
	partir(alguem, false)
	for outro in bando_de(alguem):
		outro.falta = 1.0
		outro.ficar_tonto(1.6)  # a vantagem de quem sai primeiro
	vila.noticias.text = textos.correu


func brigar(alguem: CharacterBody3D) -> void:
	partir(alguem, false)
	vila.noticias.text = textos.ensina if Partida.brigas.is_empty() else como_ele_luta(alguem)


func entregar(alguem: CharacterBody3D, quanto: int) -> void:
	Partida.dinheiro -= quanto
	Som.tocar("moeda")
	vila.legendar(null, voz_de(alguem), vila.perigo.acasos.textos.assalto.entregou)
	acabar("pagou")
	despedir(alguem)


func respostas_para(alguem: Node) -> Array:
	return vila.perigo.textos.encontros.capanga.respostas if alguem.papel == "capanga" else textos.respostas


func falar(alguem: CharacterBody3D, resposta: Dictionary) -> void:
	tentou.append(resposta.jeito + resposta.texto)
	var deu: bool = not resposta.has("falha") or Partida.falar_na_briga(resposta.jeito, alguem.humor, alguem.machucado(), alguem.dificuldade)
	var resultado: Dictionary = resposta if deu else resposta.falha
	Partida.resolver_encontro(resultado, alguem.quem)
	if int(resultado.get("dinheiro", 0)) != 0:
		Som.tocar("moeda")
	vila.legendar(null, voz_da_resposta(alguem), no_genero(alguem, resultado.fim.format(ficha(alguem))))
	if deu:
		acabar({"persuadir": "conversou", "desculpar": "conversou", "intimidar": "intimidou", "pagar": "pagou"}[resposta.jeito])
		despedir(alguem)
	elif not alguem.brigando:
		Luta.pose(alguem.boneco, "bateu_no_peito")
		partir(alguem, false)


func despedir(alguem: CharacterBody3D) -> void:
	for outro in bando_de(alguem):
		Luta.soltar(outro.boneco)
		if outro.papel == "bebado":
			vila.perigo.acasos.sossegar(outro)
		elif outro.papel == "capanga":
			outro.queue_free()
		else:
			outro.ir_embora(vila.perigo.frases_da_rua)


# Quem veio junto, contando com ele. Quem veio sozinho é um bando de um.
func bando_de(alguem: CharacterBody3D) -> Array:
	if not alguem.has_meta("bando"):
		return [alguem]
	return alguem.get_meta("bando").filter(func(outro: Variant) -> bool:
		return is_instance_valid(outro) and not outro.is_queued_for_deletion() and outro.estado != "caido" and outro.papel != "passante")


# --- Golpes do médico --------------------------------------------------------

# Quem está mais perto na direção do golpe. Quem já briga vale de mais longe e de mais lado.
func gente_na_mira(frente: Vector3, alcance: float) -> CharacterBody3D:
	var melhor: CharacterBody3D = null
	var menor := INF
	for alguem in vila.get_node("Gente").get_children():
		if alguem.estado == "caido" or alguem.has_meta("aliado"):
			continue
		var ate: Vector3 = alguem.global_position - vila.jogador.global_position
		ate.y = 0
		var longe := ate.length()
		if longe < menor and Vista.no_cone(ate, frente, alcance + (0.5 if alguem.brigando else 0.0), 100.0 if alguem.brigando else 55.0):
			menor = longe
			melhor = alguem
	return melhor


# Em quem ou em que o golpe pega: gente, quem está parado, bicho ou coisa que quebra, o que estiver mais perto.
# Numa briga, quem já briga vem sempre na frente: ninguém acerta a freira sem querer enquanto se defende.
func alvo_do_golpe(frente: Vector3, alcance: float) -> Node3D:
	var melhor: Node3D = gente_na_mira(frente, alcance)
	if melhor and melhor.brigando:
		return melhor
	var rival := adversario()
	var menor := distancia(melhor) if melhor else INF
	for alvo: Node3D in outros_alvos():
		var briga_comigo := alvo == rival
		var ate: Vector3 = alvo.global_position - vila.jogador.global_position
		ate.y = 0
		var folga: float = alvo.get("raio") if "raio" in alvo else 0.0
		var longe := maxf(0.0, ate.length() - folga)
		if rival and rival is Gente and not alvo.is_in_group("quebravel"):
			continue
		if ate.length() > 0.01 and ate.length() - folga > 0.05 and not Vista.no_cone(ate, frente, alcance + folga + (0.5 if briga_comigo else 0.0), 100.0 if briga_comigo else 55.0):
			continue
		if longe > alcance + 0.5:
			continue
		if briga_comigo:
			return alvo
		if alvo is Bicho:
			longe += 5.0  # ninguém acerta a galinha querendo acertar o dono: bicho quieto só leva se não há mais nada
		if longe < menor:
			menor = longe
			melhor = alvo
	return melhor


func outros_alvos() -> Array[Node3D]:
	var lista: Array[Node3D] = []
	for grupo: String in ["de_pe", "quebravel"]:
		for no: Node3D in get_tree().get_nodes_in_group(grupo):
			if no != vila.na_mao and no.is_visible_in_tree() and distancia(no) < 16.0 and (grupo != "de_pe" or vila.perigo.rixa.recusa(no) == "" or distancia(no) < Regras.ALCANCE_DA_MAO):
				lista.append(no)
	for bicho in vila.get_node("Bichos").get_children():
		if bicho.apanha() and distancia(bicho) < 16.0:
			lista.append(bicho)
	return lista


func distancia(no: Node3D) -> float:
	var ate: Vector3 = no.global_position - vila.jogador.global_position
	return Vector2(ate.x, ate.z).length()


# Até onde o golpe chega nesta coisa: numa mesa larga, conta a beirada, e não o meio.
func ao_alcance(alvo: Node3D, alcance: float) -> bool:
	return distancia(alvo) - (float(alvo.get("raio")) if "raio" in alvo else 0.0) < alcance + 0.7


# Soco, maletada e chute, nessa ordem, ou o golpe da arma que está na mão.
func golpear() -> void:
	var jogador: CharacterBody3D = vila.jogador
	var arma: String = Partida.arma
	if arma == "garrucha":
		await atirar()
		return
	vez = 0 if desde > Regras.ESPERA or arma else vez
	var golpe: Dictionary = Regras.ARMAS[arma].merged({"gesto": Luta.DA_ARMA[arma], "empurra": 4.0}) if arma else Regras.SEQUENCIA[vez]
	if golpe.gesto == "maletada" and not Partida.com_maleta():
		golpe = golpe.merged({"gesto": "soco"}, true)  # a mala ficou no chão
	vez = (vez + 1) % Regras.SEQUENCIA.size()
	var alcance: float = golpe.get("alcance", Regras.ALCANCE_DA_MAO)
	var descansado := Partida.gastar_folego(golpe.folego)
	var frente: Vector3 = jogador.boneco.global_basis.z.normalized()
	var alguem := alvo_do_golpe(frente, alcance)
	if alguem and (not alguem is Gente or alguem.brigando):
		olhar(alguem)
		frente = jogador.boneco.global_basis.z.normalized()
	Luta.empunhar(jogador.boneco, arma)
	postura = "guarda"  # todo golpe volta para ela
	var preparo := 0.09 if arma == "" else 0.16
	if not descansado:
		preparo *= 2.2  # sem fôlego o braço pesa
	Luta.armar(jogador.boneco, golpe.gesto, preparo)
	await get_tree().create_timer(preparo).timeout
	Luta.bater(jogador.boneco, golpe.gesto)
	desde = 0.0
	if is_instance_valid(alguem) and ao_alcance(alguem, alcance):
		acertar(alguem, frente, golpe, descansado)
	else:
		Som.tocar("folhas", null, 0.8, -6.0)
	await get_tree().create_timer(0.24 if descansado else 0.5).timeout
	desde = 0.0


# Os golpes que o mestre ensinou, um em cada tecla. Não esperam a vez do soco, só o próprio descanso.
func jogar_capoeira(qual: int) -> void:
	var jogador: CharacterBody3D = vila.jogador
	var roda: Node3D = vila.perigo.roda
	if qual < 0 or qual >= Capoeira.GOLPES.size() or qual >= Partida.capoeira and roda.ensinando != qual:
		return
	if vila.ocupado or vila.conversando or vila.perigo.encerrado or jogador.cavalo or jogador.nadando or descanso[qual] > 0 or vila.na_mao:
		return
	vila.ocupado = true
	var golpe: Dictionary = Capoeira.GOLPES[qual]
	descanso[qual] = golpe.descanso if not roda.ligada else 0.6
	var descansado := Partida.gastar_folego(golpe.folego)
	var frente: Vector3 = jogador.boneco.global_basis.z.normalized()
	var alguem := alvo_do_golpe(frente, golpe.alcance)
	if roda.ligada:
		olhar(roda.mestre)
	elif alguem and (not alguem is Gente or alguem.brigando):
		olhar(alguem)
	frente = jogador.boneco.global_basis.z.normalized()
	postura = "guarda"
	var preparo: float = golpe.preparo * (1.0 if descansado else 2.0)
	Luta.armar(jogador.boneco, golpe.gesto, preparo)
	await get_tree().create_timer(preparo).timeout
	Luta.bater(jogador.boneco, golpe.gesto, 0.1, 0.26)
	Som.tocar("folhas", null, 0.7, -2.0)
	desde = 0.0
	if roda.ligada:
		roda.recebeu(qual)
	else:
		for ele in quem_leva(golpe, alguem):
			acertar(ele, (ele.global_position - jogador.global_position).normalized() if golpe.has("volta") else frente, golpe, descansado)
			if golpe.has("tonteia") and is_instance_valid(ele) and ele is Gente and ele.brigando and ele.vida > 0 and ele.estado == "passear":
				ele.ficar_tonto(golpe.tonteia)
		if not jogou and adversario():
			jogou = true
			var pesa := Capoeira.suspeita(Partida.ano)
			if pesa > 0:
				Partida.levantar_suspeita(pesa, "capoeira")
				vila.noticias.text = roda.textos.crime
	await get_tree().create_timer(0.36 if descansado else 0.6).timeout
	desde = 0.0
	vila.ocupado = false
	if vila.quer_bater and jogador.ativo:
		vila.quer_bater = false
		vila.atacar()


# A meia-lua pega todos os que cercam o médico, mas só quem já briga: ninguém leva de graça.
func quem_leva(golpe: Dictionary, alguem: Node3D) -> Array:
	var longe := func(ele: CharacterBody3D) -> bool: return ele.ate_o_medico().length() > golpe.alcance + 0.7
	if golpe.has("volta"):
		var cercam := vila.get_node("Gente").get_children().filter(func(ele: CharacterBody3D) -> bool:
			return ele.contra_o_medico() and ele.estado != "caido" and not longe.call(ele))
		if not cercam.is_empty():
			return cercam
	return [alguem] if is_instance_valid(alguem) and ao_alcance(alguem, golpe.alcance) else []


func acertar(alvo: Node3D, frente: Vector3, golpe: Dictionary, descansado: bool) -> void:
	var dano: int = golpe.dano if descansado else maxi(1, golpe.dano - 1)
	if alvo.is_in_group("de_pe"):
		alvo = vila.perigo.rixa.levantar(alvo)
		if alvo == null:
			return
	if not alvo is Gente:
		if alvo.is_in_group("quebravel"):
			dano = Rixas.estrago(dano, Partida.arma != "")
		if alvo.apanhar(frente * golpe.empurra, dano, true):
			estalo(alvo, textos.estalos.acertou.pick_random(), 1.0)
		return
	var alguem: CharacterBody3D = alvo
	var fura: bool = golpe.gesto in alguem.FUROU or golpe.has("desarma")
	if alguem.estado == "conversa" and alguem == quem and not alguem.brigando:  # o punho respondeu no lugar da boca
		vila.perigo.escolha.fechar()
		partir(alguem, false)
	if not alguem.apanhar(frente * golpe.empurra, dano, fura):
		estalo(alguem, textos.estalos.segurou)
		return
	estalo(alguem, textos.estalos.acertou.pick_random())
	if golpe.has("desarma") and alguem.arma:
		alguem.empunhar("")
		vila.noticias.text = textos.desarmou


# Um tiro, uma reta: vai da mão até a primeira coisa no caminho.
func atirar() -> void:
	var jogador: CharacterBody3D = vila.jogador
	if recarregando > 0:
		return
	if Partida.chumbo <= 0:
		Som.tocar("madeira", null, 1.8, -8.0)
		vila.noticias.text = textos.sem_chumbo
		return
	var ficha_da_arma: Dictionary = Regras.ARMAS.garrucha
	var alguem := alvo_do_golpe(jogador.boneco.global_basis.z.normalized(), ficha_da_arma.alcance)
	if alguem:
		olhar(alguem)
	Luta.empunhar(jogador.boneco, "garrucha")
	postura = "guarda"
	Luta.armar(jogador.boneco, "tiro", 0.22)
	await get_tree().create_timer(0.24).timeout
	Partida.chumbo -= 1
	Partida.levantar_suspeita(10, "briga")
	recarregando = RECARGA
	desde = 0.0
	var frente: Vector3 = jogador.boneco.global_basis.z.normalized()
	var boca: Vector3 = jogador.global_position + Vector3.UP * 1.35 + frente * 0.7
	var fim: Vector3 = boca + frente * float(ficha_da_arma.alcance)
	var reta := PhysicsRayQueryParameters3D.create(boca, fim, 5)
	reta.exclude = [jogador.get_rid()]
	var batida := get_world_3d().direct_space_state.intersect_ray(reta)
	if batida:
		fim = batida.position
		if batida.collider.has_method("apanhar"):
			batida.collider.apanhar(frente * 5.0, ficha_da_arma.dano, true)
			estalo(batida.collider, textos.estalos.tiro)
	# Bicho não tem corpo de colisão: vale se nada ficou no caminho antes dele.
	if is_instance_valid(alguem) and alguem is Bicho and boca.distance_to(fim) > distancia(alguem) - 0.8:
		fim = alguem.global_position + Vector3.UP * 0.4
		alguem.apanhar(frente * 5.0, ficha_da_arma.dano, true)
		estalo(alguem, textos.estalos.tiro, 1.0)
	Luta.bater(jogador.boneco, "tiro", 0.05, 0.4)
	Som.tocar("tiro", null, 1.0, 2.0)
	jogador.tremer()
	vila.tiroteio.rastro(boca, fim)
	for outro in vila.get_node("Gente").get_children():
		if outro.global_position.distance_to(jogador.global_position) < 16.0:
			outro.assustar()
	vila.perigo.policiar()
	await get_tree().create_timer(0.45).timeout
	if Partida.chumbo > 0 and jogador.boneco.luta > 0:
		Luta.reagir(jogador.boneco, "recarregou", RECARGA - 0.7)


func trocar_de_arma() -> void:
	if Partida.armas().is_empty():
		vila.noticias.text = textos.sem_arma
		return
	Partida.trocar_de_arma()
	mostrar_a_arma()
	Som.tocar("folhas", null, 1.3, -8.0)
	vila.noticias.text = textos.empunhou % Regras.ARMAS[Partida.arma].nome.to_lower() if Partida.arma else textos.guardou


# A arma fica na mão enquanto está escolhida. Dentro de casa e na consulta ela volta para o cinto.
func mostrar_a_arma() -> void:
	Luta.empunhar(vila.jogador.boneco, Partida.arma)
	if Partida.arma == "garrucha":
		for alguem in vila.get_node("Gente").get_children():
			if alguem.papel == "passante" and alguem.global_position.distance_to(vila.jogador.global_position) < 7.0:
				alguem.assustar()


# Uma palavra que salta do golpe e some, como nas capas de cordel.
func estalo(onde: Node3D, texto: String, altura := 1.75) -> void:
	var palavra := Label3D.new()
	palavra.text = texto
	palavra.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	palavra.no_depth_test = true
	palavra.font = placar.FONTE
	palavra.font_size = 72
	palavra.outline_size = 20
	palavra.pixel_size = 0.004
	palavra.modulate = Color("ffd257")
	palavra.outline_modulate = Color("5a120c")
	add_child(palavra)
	palavra.global_position = onde.global_position + Vector3(randf_range(-0.3, 0.3), altura, 0)
	palavra.scale = Vector3.ONE * 0.4
	var salto := create_tween().set_parallel()
	salto.tween_property(palavra, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	salto.tween_property(palavra, "position:y", palavra.position.y + 0.5, 0.6)
	salto.tween_property(palavra, "modulate:a", 0.0, 0.25).set_delay(0.4)
	salto.tween_property(palavra, "outline_modulate:a", 0.0, 0.25).set_delay(0.4)
	salto.chain().tween_callback(palavra.queue_free)


# --- Golpes no médico --------------------------------------------------------

# Quanto do golpe passa. Guarda levantada segura; levantada em cima da hora, devolve.
func defender(dano: int, de_quem: Node = null) -> int:
	var jogador: CharacterBody3D = vila.jogador
	if jogador.esquiva > 0:
		estalo(jogador, textos.estalos.esquivou)
		return 0
	var passa := Regras.dano_que_passa(dano, jogador.guarda_ha)
	var boneco: Node3D = jogador.boneco
	var anima: bool = not boneco.posando and jogador.cavalo == null and not vila.ocupado
	if passa == dano:
		Som.tocar("golpe")
		if anima and de_quem:
			Luta.reagir(boneco, "apanhou_forte" if dano > 15 else "apanhou", 0.22)
			postura = "guarda"
			desde = 0.0
		return passa
	estalo(jogador, textos.estalos.aparou if passa == 0 else textos.estalos.segurou)
	Som.tocar("madeira", null, 1.5 if passa == 0 else 0.9)
	if passa == 0 and is_instance_valid(de_quem):
		de_quem.ficar_tonto(1.4)
	if anima:
		Luta.reagir(boneco, "aparou" if passa == 0 else "bloqueou", 0.16, "guarda_alta")
	return passa


# --- O fim -------------------------------------------------------------------

func acabar(como: String) -> void:
	jogou = false
	var da_sina: String = vila.perigo.sina.acabou(quem, como)
	vila.perigo.escolha.fechar()
	vila.perigo.acasos.agradecer()
	acabou.emit(quem, como)
	var efeito := Partida.acabar_briga(como, comecou, ele_tinha_arma)
	quem = null
	comecou = false
	var frase: String = textos.fins[como]
	if efeito.fama != 0:
		frase += "\n" + textos.fama % ("+%d" % efeito.fama if efeito.fama > 0 else str(efeito.fama))
	vila.noticias.text = frase + da_sina
	vila.perigo.policiar()


func escapar() -> void:
	var chefe := quem
	var bando := bando_de(quem)
	acabar("fugiu")  # primeiro: quem vai embora esquece a que veio
	for ele in bando:
		match ele.papel:
			"capanga":
				ele.brigando = false  # este não desiste: vai cobrar de novo
				ele.falta = 12.0
				ele.gritou = false
				Luta.soltar(ele.boneco)
			"bebado":
				vila.perigo.acasos.sossegar(ele)
			_:
				if ele == chefe:
					ele.dizer(textos.gritos.fugiu)
				ele.ir_embora(vila.perigo.frases_da_rua)


func perder() -> void:
	if is_instance_valid(quem) and quem.brigando:
		acabar("perdeu")


# "como" é caiu ou rendeu. O médico escolhe o que fazer com quem o atacou. Se vai embora, está escolhido.
func vencer(alguem: CharacterBody3D, como: String) -> void:
	if alguem.papel == "passante" or resolvendo or vila.perigo.encerrado:
		return
	if alguem.brigando and alguem.alheia or alguem.papel == "bebado" and not alguem.brigando:
		return  # a briga era dos outros
	if not alguem.brigando:  # caiu antes de abrir a boca: quem começou foi o médico
		partir(alguem, true)
		alguem.estado = "caido"
	if bando_de(alguem).any(func(outro: Node) -> bool: return outro != alguem and outro.brigando):
		alguem.falta = 60.0  # um a menos, e ainda não acabou
		return
	alguem.falta = INF  # espera a decisão
	resolvendo = true
	quem = alguem
	vila.perigo.escolha.fechar()
	if not vila.jogador.boneco.posando:
		Luta.reagir(vila.jogador.boneco, "festejou", 0.6)
	await get_tree().create_timer(0.7).timeout
	if not is_inside_tree() or not is_instance_valid(alguem) or vila.perigo.encerrado:
		resolvendo = false
		return
	var opcoes: Array[Dictionary] = []
	for resposta: Dictionary in textos.depois:
		if resposta.get("so", como) != como or resposta.has("toma") and (alguem.arma == "" or alguem.arma in Partida.itens):
			continue
		if resposta.has("saqueia") and not Dificuldade.tem_no_bolso(id_de(alguem), Partida):
			continue
		opcoes.append({"texto": no_genero(alguem, resposta.texto), "acao": decidir.bind(alguem, resposta)})
	var conta: String = no_genero(alguem, textos[como])
	if alguem.has_meta("ficha"):  # quem tem nome tem o que dizer até deitado
		conta = "\"%s\"" % alguem.get_meta("ficha").cai
		Som.falar(voz_de(alguem), alguem.get_meta("ficha").cai)
	vila.perigo.escolha.mostrar(nome_de(alguem), conta, opcoes, PARA_DECIDIR, decidir.bind(alguem, textos.depois[-1]),
		func() -> bool: return is_instance_valid(alguem) and alguem.ate_o_medico().length() < OUVE_ATE + 1.0)


func decidir(alguem: Variant, resposta: Dictionary) -> void:
	if not is_instance_valid(alguem):
		resolvendo = false
		acabar("venceu")
		return
	var fim: String = resposta.fim
	if resposta.has("cuida"):
		Luta.soltar_ja(vila.jogador.boneco)
		await vila.agir(vila.gestos.socorrer.bind(alguem.global_position))
		Partida.praticar("medicina", Partida.PONTOS_POR_USO)
	elif resposta.has("toma"):
		Partida.ganhar_arma(alguem.arma)
		alguem.empunhar("")
	elif resposta.has("saqueia"):
		fim = fim.format({"lista": saquear(alguem)})
	elif resposta.has("bate"):
		Luta.armar(vila.jogador.boneco, "chute", 0.15)
		await vila.gestos.esperar(0.15)
		Luta.bater(vila.jogador.boneco, "chute")
		Som.tocar("golpe")
		Luta.derrubar(alguem.boneco, 0)
		alguem.estado = "caido"
	Partida.resolver_encontro(resposta, alguem.quem)
	if alguem.papel in ["bebado", "morador"] and alguem.quem != "":
		Partida.aproximar(alguem.quem, 12 if resposta.has("cuida") else -15 if resposta.has("bate") or resposta.has("saqueia") else -5)
	resolvendo = false
	mostrar_a_arma()
	acabar("venceu")
	vila.noticias.text = no_genero(alguem, fim) + "\n" + vila.noticias.text
	for outro in alguem.get_meta("bando", []):  # os companheiros dele, espalhados pelo chão
		if is_instance_valid(outro) and outro != alguem and outro.estado == "caido":
			vila.perigo.acasos.separar_caido(outro)
	# Ele se levanta e vai embora. O capanga leva o recado a quem mandou.
	if alguem.estado == "caido":
		alguem.falta = 2.5
	if alguem.papel == "bebado":
		vila.perigo.acasos.sossegar(alguem)
	elif alguem.papel == "capanga":
		alguem.brigando = false
		alguem.collision_layer = 0
		get_tree().create_timer(4.0).timeout.connect(func() -> void:
			if is_instance_valid(alguem):
				alguem.queue_free())
	else:
		var caido: bool = alguem.estado == "caido"
		alguem.ir_embora(vila.perigo.frases_da_rua)
		if caido:
			alguem.estado = "caido"
			alguem.falta = 2.5


# Quem é ele para a lista dos roubos: o nome de quem mora aqui, o id do valente, ou ninguém.
func id_de(alguem: CharacterBody3D) -> String:
	if alguem.has_meta("id_do_valente"):
		return alguem.get_meta("id_do_valente")
	return alguem.quem if alguem.papel in ["bebado", "morador"] else ""


# Tira o que ele tem no bolso. É roubo, com ou sem testemunha. Devolve a lista do que saiu.
func saquear(alguem: CharacterBody3D) -> String:
	var achou: Dictionary = Dificuldade.esvaziar(alguem.dificuldade, Partida)
	Som.tocar("moeda" if achou.moedas else "folhas")
	Partida.cometer("roubo", id_de(alguem), vila.perigo.ha_testemunha(vila.jogador.global_position, Crimes.TESTEMUNHA, alguem))
	return o_que_saiu(achou)


# "4 moedas, erva 2", ou que não havia nada.
func o_que_saiu(achou: Dictionary) -> String:
	var lista: Array[String] = []
	if achou.moedas:
		lista.append(vila.comercio.em_moedas(achou.moedas))
	if achou.leva:
		lista.append(vila.propriedade.coisas(achou.leva))
	return ", ".join(lista) if lista else tr(textos.bolso_vazio)


# --- A venda de armas --------------------------------------------------------

# Quem vende chama isto. "voltar" reabre o painel de quem vendeu.
func abrir_arsenal(titulo: String, fala: String, voltar: Callable) -> void:
	vila.abrir_painel()
	var opcoes: Array[Dictionary] = []
	for id: String in Regras.ARMAS.keys() + ["chumbo"]:
		var tem: bool = id in Partida.itens
		if id == "chumbo" and not "garrucha" in Partida.itens:
			continue
		var custo: int = Regras.PRECO_DO_CHUMBO if id == "chumbo" else Regras.ARMAS[id].preco
		opcoes.append({"texto": "%s     (%s)" % [textos.arsenal[id], textos.arsenal.tem if tem else textos.arsenal.moedas % custo],
			"ativa": not tem and Partida.dinheiro >= custo, "acao": func() -> void:
				if Partida.comprar_arma(id):
					Som.tocar("moeda")
					mostrar_a_arma()
				abrir_arsenal(titulo, fala, voltar)})
	opcoes.append({"texto": textos.opcoes.voltar, "acao": voltar})
	vila.painel.mostrar(titulo, fala + "\n\n" + textos.arsenal.bolso.format({"dinheiro": Partida.dinheiro, "chumbo": Partida.chumbo}), opcoes)
