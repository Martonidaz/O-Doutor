extends Node3D
# As brigas de rua: quem vem tirar satisfação, a conversa antes do soco, o soco e o que sobra depois.
# As contas estão em regras/briga.gd, as animações em vila/luta.gd e quem ataca é vila/gente.gd.

const Regras = preload("res://regras/briga.gd")
const Luta = preload("res://vila/luta.gd")
const Vista = preload("res://regras/vista.gd")
const Aparencia = preload("res://vila/aparencia.gd")
const Placar = preload("res://vila/placar.gd")
const PERTO := 9.0  # metros: daqui para dentro o médico fica em guarda
const LARGOU := 18.0  # e daqui para fora, fugiu
const ESPERA_DO_VALENTAO := Vector2(35.0, 90.0)  # segundos de rua até ele aparecer
# As falas de cada humor foram gravadas com uma voz só. A lista se repete em ferramentas/gerar_vozes.py.
const VOZES := {"bebado": "passante homem 1", "bravo": "passante homem 2", "medroso": "passante homem 3", "frio": "capanga"}
const DE_LADO := 0.95  # metros que a câmera sai para o lado, para o médico não tapar o outro
const RECUO := 5.0  # e a distância dela numa briga; fora, é a de sempre
const GUARDA_CUSTA := 6.0  # de fôlego, para ninguém ficar piscando a guarda
const RECARGA := 1.6  # segundos para a garrucha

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
	if Partida.valentoes_ligados and Regras.vem_alguem(Partida.dia, not Partida.brigas.is_empty(), Partida.honra, randf()):
		espera = randf_range(ESPERA_DO_VALENTAO.x, ESPERA_DO_VALENTAO.y)
	Luta.empunhar(vila.jogador.boneco, "")


# Quem está brigando com o médico agora, ou null. Dentro de uma casa, é o dono dela.
func adversario() -> CharacterBody3D:
	var perto: CharacterBody3D = null
	var menor := PERTO
	for alguem in vila.get_node("Gente").get_children():
		if alguem.brigando and alguem.estado != "caido" and not alguem.is_queued_for_deletion():
			var longe: float = alguem.ate_o_medico().length()
			if longe < menor:
				menor = longe
				perto = alguem
	return perto


func _process(delta: float) -> void:
	if vila == null:
		return
	desde += delta
	recarregando = maxf(0.0, recarregando - delta)
	var outro := adversario()
	cuidar_da_postura(outro)
	var braco: SpringArm3D = vila.jogador.braco
	var camera: Camera3D = braco.get_node("Camera")
	camera.h_offset = move_toward(camera.h_offset, DE_LADO if outro else 0.0, delta * 2.5)
	braco.spring_length = move_toward(braco.spring_length, RECUO if outro else distancia_da_camera, delta * 2.5)
	if vila.conversando or vila.perigo.encerrado:
		return
	if is_instance_valid(quem) and quem.brigando and quem.estado != "caido" and not resolvendo \
			and quem.ate_o_medico().length() > LARGOU:
		escapar()
	esperar_alguem(delta)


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
	var quer := "alta" if jogador.guarda_ha >= 0 else "guarda" if outro or desde < 1.0 or resolvendo else ""
	if quer == "alta" and outro:
		olhar(outro)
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
func mandar(humor: String) -> CharacterBody3D:
	var pontos: Array = vila.perigo.caminhos(Partida.cidade)
	pontos.sort_custom(func(a: Vector3, b: Vector3) -> bool: return falta_para_20(a) < falta_para_20(b))
	var novo: CharacterBody3D = vila.perigo.chamar("valentao", pontos[0], Partida.cidade)
	var veste := {"usa_saia": false, "idade": "adulto"}
	if humor == "frio":
		novo.vestir(Aparencia.uniforme("capanga", Partida.dia * 31))
	else:
		novo.vestir(Aparencia.sortear(500 + Partida.dia * 7, Partida.dia, veste))
	if humor == "bebado":
		var feicoes: Dictionary = novo.boneco.feicoes.duplicate()
		feicoes.andar = "bebado"
		novo.boneco.feicoes = feicoes
	novo.voz = VOZES[humor]
	preparar(novo, humor)
	novo.empunhar({"frio": "facao", "bravo": "cacete"}.get(humor, ""))
	return novo


func falta_para_20(ponto: Vector3) -> float:
	return absf(ponto.distance_to(vila.jogador.global_position) - 20.0)


# Liga os sinais de quem pode brigar. Serve para o valentão, o capanga e quem resolveu revidar.
func preparar(alguem: CharacterBody3D, humor: String) -> void:
	alguem.brigando = false
	alguem.humor = humor
	alguem.guarda = Regras.HUMORES[humor].guarda
	alguem.medo = 0.3 * Regras.HUMORES[humor].rende
	if alguem.papel == "valentao":
		alguem.vida = Regras.HUMORES[humor].vida
		alguem.golpeou.connect(vila.perigo.sofrer)
	alguem.viu.connect(func() -> void: alguem.dizer(textos.gritos[humor].pick_random()))
	alguem.encarou.connect(encarar.bind(alguem))
	alguem.caiu.connect(vencer.bind(alguem, "caiu"))
	alguem.rendeu.connect(vencer.bind(alguem, "rendeu"))


# Apanhou sem ter feito nada e se levantou querendo resposta.
func revidar(alguem: CharacterBody3D) -> void:
	alguem.papel = "valentao"
	var humor: String = ["bravo", "bravo", "medroso"].pick_random()
	preparar(alguem, humor)
	partir(alguem, true)
	alguem.dizer(textos.revidou.pick_random())


# Começa a pancadaria.
func partir(alguem: CharacterBody3D, foi_o_medico: bool) -> void:
	if quem != alguem:
		quem = alguem
		comecou = foi_o_medico
		ele_tinha_arma = alguem.arma != ""
		tentou.clear()
	alguem.brigando = true
	alguem.estado = "passear"  # quem decide daqui em diante é decidir_lutador
	alguem.falta = 0.9


# --- Antes do soco -----------------------------------------------------------

func pode_encarar(alguem: Node) -> bool:
	return not vila.conversando and not vila.ocupado and not vila.perigo.encerrado and not resolvendo \
		and vila.jogador.global_position.x < 60 and vila.jogador.cavalo == null and not vila.jogador.nadando \
		and alguem.estado != "caido"


# Ele chega, empurra, e o médico escolhe: correr, brigar ou conversar.
func encarar(alguem: CharacterBody3D) -> void:
	if not pode_encarar(alguem):
		return
	var ja_brigava: bool = alguem.brigando
	alguem.estado = "conversa"
	alguem.fala.hide()
	vila.abrir_painel()
	Luta.soltar_ja(alguem.boneco)
	vila.gestos.camera.v_offset = -0.55  # a cena sobe, porque o painel cobre a parte de baixo
	await vila.gestos.aproximar(alguem.boneco, 0.0)
	if not is_instance_valid(alguem):
		fechar()
		return
	if not ja_brigava:
		quem = alguem
		comecou = false
		ele_tinha_arma = alguem.arma != ""
		tentou.clear()
		await provocar(alguem)
	perguntar(alguem, fala_de(alguem))


# O empurrão não tira vida. É o corpo dizendo o que a boca vai dizer depois.
func provocar(alguem: CharacterBody3D) -> void:
	Luta.pose(alguem.boneco, "chamou" if alguem.humor == "bebado" else "bateu_no_peito", 0.2)
	await vila.gestos.esperar(0.55)
	Luta.armar(alguem.boneco, "empurrao", 0.2)
	await vila.gestos.esperar(0.22)
	Luta.bater(alguem.boneco, "empurrao")
	Som.tocar("golpe", null, 0.8, -6.0)
	Luta.reagir(vila.jogador.boneco, "apanhou", 0.25, "solto")
	await vila.gestos.esperar(0.6)
	Luta.soltar(vila.jogador.boneco)


func nome_de(alguem: Node) -> String:
	if alguem.papel == "capanga":
		return vila.perigo.textos.encontros.capanga.nome.format(ficha(alguem))
	return textos.nomes[alguem.humor]


func ficha(alguem: Node) -> Dictionary:
	return {"nome": vila.prosa.apelido(alguem.quem) if vila.moradas.fichas.has(alguem.quem) else vila.ficha_de(alguem.quem).get("nome", alguem.quem)}


func fala_de(alguem: Node) -> String:
	if alguem.papel == "capanga":
		return vila.perigo.textos.encontros.capanga.fala.format(ficha(alguem))
	return textos.falas[alguem.humor].pick_random()


# O painel fica deitado embaixo, para os dois continuarem na tela.
func mostrar(alguem: Node, texto: String, opcoes: Array[Dictionary], colunas: int) -> void:
	vila.painel.deitar(true)
	vila.painel.mostrar(nome_de(alguem), texto, opcoes, colunas)


func perguntar(alguem: CharacterBody3D, texto: String) -> void:
	if not vila.painel.visible:
		Som.falar(voz_de(alguem), texto)
	var opcoes: Array[Dictionary] = [
		{"texto": textos.opcoes.correr, "acao": correr.bind(alguem)},
		{"texto": textos.opcoes.brigar, "acao": brigar.bind(alguem)},
		{"texto": textos.opcoes.conversar, "acao": conversar.bind(alguem, texto)}]
	mostrar(alguem, texto, opcoes, 3)


func voz_de(alguem: Node) -> String:
	return "capanga" if alguem.papel == "capanga" else alguem.minha_voz()


func fechar() -> void:
	vila.painel.deitar(false)
	vila.fechar_painel()


func correr(alguem: CharacterBody3D) -> void:
	fechar()
	partir(alguem, false)
	alguem.falta = 1.0
	alguem.ficar_tonto(1.6)  # a vantagem de quem sai primeiro
	vila.noticias.text = textos.correu


func brigar(alguem: CharacterBody3D) -> void:
	fechar()
	partir(alguem, false)
	vila.noticias.text = textos.ensina if Partida.brigas.is_empty() else ""


# Cada jeito de falar com a chance escrita. O humor dele fecha alguns, e o botão diz por quê.
func conversar(alguem: CharacterBody3D, texto: String) -> void:
	var opcoes: Array[Dictionary] = []
	for resposta: Dictionary in respostas_para(alguem):
		var jeito: String = resposta.jeito
		var custo: int = resposta.get("custo", 0)
		var escrito: String = resposta.texto
		var ativa := Partida.dinheiro >= custo
		if Regras.fechado(alguem.humor, jeito, alguem.machucado()):
			escrito += "     (%s)" % textos.fechado[alguem.humor][jeito]
			ativa = false
		elif jeito + escrito in tentou:
			escrito += "     (%s)" % textos.ja_tentou
			ativa = false
		elif resposta.has("falha"):
			escrito += "     (%d%%)" % Partida.chance_na_briga(jeito, alguem.humor, alguem.machucado())
		opcoes.append({"texto": escrito, "ativa": ativa, "acao": falar.bind(alguem, resposta)})
	opcoes.append({"texto": textos.opcoes.voltar, "acao": perguntar.bind(alguem, texto)})
	mostrar(alguem, "", opcoes, 1 if alguem.papel == "capanga" else 2)


func respostas_para(alguem: Node) -> Array:
	return vila.perigo.textos.encontros.capanga.respostas if alguem.papel == "capanga" else textos.respostas


func falar(alguem: CharacterBody3D, resposta: Dictionary) -> void:
	tentou.append(resposta.jeito + resposta.texto)
	var deu: bool = not resposta.has("falha") or Partida.falar_na_briga(resposta.jeito, alguem.humor, alguem.machucado())
	var resultado: Dictionary = resposta if deu else resposta.falha
	Partida.resolver_encontro(resultado, alguem.quem)
	if int(resultado.get("dinheiro", 0)) != 0:
		Som.tocar("moeda")
	var fim: String = resultado.fim.format(ficha(alguem))
	Som.falar(voz_de(alguem), resultado.fim)
	if deu:
		Luta.soltar(alguem.boneco)
		vila.gestos.falar(alguem.boneco)
	else:
		Luta.pose(alguem.boneco, "bateu_no_peito")
	var opcoes: Array[Dictionary] = [{"texto": vila.perigo.textos.seguir, "acao": func() -> void:
		vila.gestos.calar(alguem.boneco)
		fechar()
		if deu:
			acabar({"persuadir": "conversou", "desculpar": "conversou", "intimidar": "intimidou", "pagar": "pagou"}[resposta.jeito])
			despedir(alguem)
		else:
			partir(alguem, false)}]
	mostrar(alguem, fim, opcoes, 1)


func despedir(alguem: CharacterBody3D) -> void:
	if alguem.papel == "capanga":
		alguem.queue_free()
	else:
		alguem.ir_embora(vila.perigo.frases_da_rua)


# --- Golpes do médico --------------------------------------------------------

# Quem está mais perto na direção do golpe. Quem já briga vale de mais longe e de mais lado.
func alvo_do_golpe(frente: Vector3, alcance: float) -> CharacterBody3D:
	var melhor: CharacterBody3D = null
	var menor := INF
	for alguem in vila.get_node("Gente").get_children():
		if alguem.estado == "caido":
			continue
		var ate: Vector3 = alguem.global_position - vila.jogador.global_position
		ate.y = 0
		var longe := ate.length()
		if longe < menor and Vista.no_cone(ate, frente, alcance + (0.5 if alguem.brigando else 0.0), 100.0 if alguem.brigando else 55.0):
			menor = longe
			melhor = alguem
	return melhor


# Soco, maletada e chute, nessa ordem, ou o golpe da arma que está na mão.
func golpear() -> void:
	var jogador: CharacterBody3D = vila.jogador
	var arma: String = Partida.arma
	if arma == "garrucha":
		await atirar()
		return
	vez = 0 if desde > Regras.ESPERA or arma else vez
	var golpe: Dictionary = Regras.ARMAS[arma].merged({"gesto": Luta.DA_ARMA[arma], "empurra": 4.0}) if arma else Regras.SEQUENCIA[vez]
	vez = (vez + 1) % Regras.SEQUENCIA.size()
	var alcance: float = golpe.get("alcance", Regras.ALCANCE_DA_MAO)
	var descansado := Partida.gastar_folego(golpe.folego)
	var frente: Vector3 = jogador.boneco.global_basis.z.normalized()
	var alguem := alvo_do_golpe(frente, alcance)
	if alguem and alguem.brigando:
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
	if is_instance_valid(alguem) and jogador.global_position.distance_to(alguem.global_position) < alcance + 0.7:
		acertar(alguem, frente, golpe, descansado)
	else:
		Som.tocar("folhas", null, 0.8, -6.0)
	await get_tree().create_timer(0.24 if descansado else 0.5).timeout
	desde = 0.0


func acertar(alguem: CharacterBody3D, frente: Vector3, golpe: Dictionary, descansado: bool) -> void:
	var dano: int = golpe.dano if descansado else maxi(1, golpe.dano - 1)
	var fura: bool = golpe.gesto in alguem.FUROU or golpe.has("desarma")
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
	Partida.levantar_suspeita(10)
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
func estalo(onde: Node3D, texto: String) -> void:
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
	palavra.global_position = onde.global_position + Vector3(randf_range(-0.3, 0.3), 1.75, 0)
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
	var efeito := Partida.acabar_briga(como, comecou, ele_tinha_arma)
	quem = null
	comecou = false
	var frase: String = textos.fins[como]
	if efeito.fama != 0:
		frase += "\n" + textos.fama % ("+%d" % efeito.fama if efeito.fama > 0 else str(efeito.fama))
	vila.noticias.text = frase
	vila.perigo.policiar()


func escapar() -> void:
	var ele := quem
	if ele.papel == "capanga":
		ele.brigando = false  # este não desiste: vai cobrar de novo
		ele.falta = 12.0
		ele.gritou = false
		Luta.soltar(ele.boneco)
	else:
		ele.dizer(textos.gritos.fugiu)
		ele.ir_embora(vila.perigo.frases_da_rua)
	acabar("fugiu")


func perder() -> void:
	if is_instance_valid(quem) and quem.brigando:
		acabar("perdeu")


# "como" é caiu ou rendeu. O médico respira, chega perto e decide o que fazer com quem o atacou.
func vencer(alguem: CharacterBody3D, como: String) -> void:
	if alguem.papel == "passante" or resolvendo or vila.perigo.encerrado:
		return
	if not alguem.brigando:  # caiu antes de abrir a boca: quem começou foi o médico
		partir(alguem, true)
		alguem.estado = "caido"
	alguem.falta = INF  # espera a decisão
	resolvendo = true
	if quem != alguem:
		quem = alguem
	Luta.reagir(vila.jogador.boneco, "festejou", 0.6, "solto")
	await get_tree().create_timer(1.3).timeout
	while is_inside_tree() and is_instance_valid(alguem) and (vila.conversando or vila.ocupado) and not vila.perigo.encerrado:
		await get_tree().process_frame
	if not is_inside_tree() or not is_instance_valid(alguem) or vila.perigo.encerrado:
		resolvendo = false
		return
	vila.abrir_painel()
	Luta.soltar_ja(vila.jogador.boneco)
	await vila.gestos.virar(vila.jogador.boneco, alguem.global_position)
	vila.gestos.camera.v_offset = -1.0
	vila.gestos.enquadrar(vila.jogador.global_position, alguem.global_position, 0.0)
	var opcoes: Array[Dictionary] = []
	for resposta: Dictionary in textos.depois:
		if resposta.get("so", como) != como or resposta.has("toma") and (alguem.arma == "" or alguem.arma in Partida.itens):
			continue
		opcoes.append({"texto": resposta.texto, "acao": decidir.bind(alguem, resposta)})
	mostrar(alguem, textos[como], opcoes, 2)


func decidir(alguem: CharacterBody3D, resposta: Dictionary) -> void:
	vila.painel.hide()
	if resposta.has("cuida"):
		await vila.gestos.socorrer(alguem.global_position)
		Partida.praticar("medicina", Partida.PONTOS_POR_USO)
	elif resposta.has("toma"):
		Partida.ganhar_arma(alguem.arma)
		alguem.empunhar("")
	elif resposta.has("bate"):
		Luta.armar(vila.jogador.boneco, "chute", 0.15)
		await vila.gestos.esperar(0.15)
		Luta.bater(vila.jogador.boneco, "chute")
		Som.tocar("golpe")
		Luta.derrubar(alguem.boneco, 0)
		alguem.estado = "caido"
		await vila.gestos.esperar(0.5)
	Partida.resolver_encontro(resposta, alguem.quem)
	fechar()
	resolvendo = false
	Luta.soltar(vila.jogador.boneco)
	mostrar_a_arma()
	acabar("venceu")
	vila.noticias.text = resposta.fim + "\n" + vila.noticias.text
	# Ele se levanta e vai embora. O capanga leva o recado a quem mandou.
	if alguem.estado == "caido":
		alguem.falta = 2.5
		alguem.caiu.disconnect(vencer.bind(alguem, "caiu"))
	if alguem.papel == "capanga":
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
