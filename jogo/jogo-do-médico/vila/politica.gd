extends Node3D
# As eleições vistas da rua: os coronéis e o cabalista nos seus lugares, a Câmara, a urna, a janela e o júri.
# As contas estão em regras/politica.gd, o que se constrói em vila/poder.gd e as falas em textos/politica.json.

const Regras = preload("res://regras/politica.gd")
const Lugares = preload("res://regras/lugares.gd")
const Tempo = preload("res://regras/tempo.gd")
const Pessoa = preload("res://vila/pessoa.tscn")
const Morador = preload("res://vila/morador.gd")
const Aparencia = preload("res://vila/aparencia.gd")
const Poder = preload("res://vila/poder.gd")
const Apuracao = preload("res://vila/apuracao.gd")
const ACORDA := 60.0  # metros: mais longe que isto, ninguém nem respira
# Onde os coronéis esperam os votos, no pátio da Câmara.
const NO_PATIO := {"Teodorico": Vector3(33.2, 0, -30.6), "Hermengarda": Vector3(26.4, 0, -33.0), "Florencio": Vector3(36.0, 0, -33.4)}
const DO_TIBURCIO := Vector3(-4.4, 0, 9.6)
const OUVINTES := 7  # quem para em volta do caixote

var vila: Node3D
var textos: Dictionary
var poder := Poder.new()
var quadro := Apuracao.new()
var gente := {}  # os três coronéis de fora e Tibúrcio
var povo := Node3D.new()  # quem ouve discurso
var espera := 0.0
var argumentos := 0  # o que já se somou no júri de hoje
var usados: Array[String] = []


func _init() -> void:
	textos = JSON.parse_string(FileAccess.get_file_as_string("res://textos/politica.json"))


# --- Antes de a rua acordar: o governo muda a roupa e a fala dos moradores ----

# Dia sim, dia não, para a novidade não virar bom-dia.
func mudar_as_vidas(da_vila: Dictionary) -> void:
	var governo: String = Partida.politica.governo
	if governo == "":
		return
	var vidas: Dictionary = textos.vidas[governo]
	for quem: String in vidas:
		if quem == "passantes":
			for humor: String in ["baixa", "media", "alta"]:
				da_vila.passantes[humor] = da_vila.passantes[humor] + vidas.passantes
			continue
		da_vila.prosa[quem] = da_vila.prosa.get(quem, []) + [vidas[quem].prosa]
		if (Partida.dia - int(Partida.politica.desde)) % 2 == 1:
			for humor: String in ["media", "alta"]:  # quem não quer ver o doutor não puxa conversa
				da_vila.moradores[quem][humor] = vidas[quem].rua


func veste_de(quem: String) -> Dictionary:
	return textos.vidas.get(Partida.politica.governo, {}).get(quem, {}).get("veste", {})


# --- Começar -----------------------------------------------------------------

func comecar(dona: Node3D) -> void:
	vila = dona
	add_child(poder)
	poder.comecar(vila, textos)
	quadro.textos = textos.apuracao
	quadro.candidatos = textos.candidatos
	vila.get_node("Interface").add_child(quadro)
	vila.get_node("Interface").move_child(quadro, vila.get_node("Interface/Cortina").get_index())
	add_child(povo)
	for quem: String in Lugares.CASAS_GRANDES:
		chegar_alguem(quem)
	chegar_alguem("Tiburcio")
	arrumar()


func chegar_alguem(quem: String) -> void:
	var novo := Pessoa.instantiate()
	novo.set_script(Morador)
	novo.name = quem
	Aparencia.vestir(novo, vila.textos.nomes[quem])
	add_child(novo)
	novo.preparar(vila.textos.nomes[quem], vila.textos.moradores[quem], vila.faixa(Partida.afinidade(quem), -16, 15), vila.jogador)
	vila.get_node("Mapa").so_de_perto(novo)
	gente[quem] = novo


# Em campanha, e no dia do júri, os três vão para a Câmara. Fora disso, cada um está em casa.
func arrumar() -> void:
	var juntos := Regras.fase(Partida) in ["campanha", "votacao", "juri"]
	for quem: String in Lugares.CASAS_GRANDES:
		var pessoa: Node3D = gente[quem]
		var casa: Dictionary = Lugares.CASAS_GRANDES[quem]
		if juntos or Partida.politica.governo == quem:  # quem governa despacha na Câmara
			pessoa.position = NO_PATIO[quem]
			pessoa.rotation.y = 0.0
		else:
			pessoa.position = casa.centro + Vector3(1.6, 0, 7.6).rotated(Vector3.UP, casa.giro)
			pessoa.rotation.y = casa.giro
	gente.Tiburcio.position = DO_TIBURCIO
	gente.Tiburcio.rotation.y = PI / 2
	juntar_o_povo(Regras.em_campanha(Partida))
	recolher()


func juntar_o_povo(sim: bool) -> void:
	if not sim:
		for alguem in povo.get_children():
			alguem.queue_free()
		return
	if povo.get_child_count() > 0:
		return
	for i in OUVINTES:
		var alguem := Pessoa.instantiate()
		Aparencia.vestir(alguem, "ouvinte %d" % i, {"usa_saia": i % 3 == 0}, 900 + 7 * i + Partida.dia)
		# Um arco em volta do caixote, com o raio crescendo para ninguém tapar ninguém.
		var angulo := lerpf(-1.1, 1.1, i / float(OUVINTES - 1))
		var raio := 2.6 + 0.8 * (i % 2)
		alguem.position = Poder.CAIXOTE + Vector3(sin(angulo) * raio, 0, cos(angulo) * raio)
		alguem.rotation.y = angulo + PI
		povo.add_child(alguem)
		alguem.ficar_na_rua()
	vila.get_node("Mapa").so_de_perto(povo)


# De noite os coronéis entram: ou para dormir, ou para a reunião de que ninguém fala.
func recolher() -> void:
	var noite := e_noite()
	for quem: String in gente:
		gente[quem].visible = not noite and not vila.cena.tocando
	povo.visible = not noite and not vila.cena.tocando
	poder.iluminar(noite, Regras.reunidos(Partida))


func e_noite() -> bool:
	return Tempo.de_noite(vila.ceu.hora_certa)


func _process(delta: float) -> void:
	if vila == null:
		return
	espera -= delta
	if espera > 0:
		return
	espera = 0.5
	recolher()
	for no: Node3D in gente.values() + [povo]:
		var onde: Vector3 = Poder.CAIXOTE if no == povo else no.global_position
		no.process_mode = PROCESS_MODE_INHERIT if onde.distance_to(vila.jogador.global_position) < ACORDA else PROCESS_MODE_DISABLED


# --- Notícias e mapa ---------------------------------------------------------

func nome(quem: String) -> String:
	return textos.candidatos[quem].nome


func noticia() -> String:
	var linhas := ""
	for recado: Dictionary in Partida.politica.recados:
		var dados: Dictionary = recado.dados.duplicate()
		if dados.has("quem"):
			dados.nome = nome(dados.quem)
		if dados.has("dias"):
			dados.dias = em_dias(dados.dias)
		if dados.has("bloco"):
			dados.bloco = textos.blocos[dados.bloco].nome.to_lower()
		linhas += "\n" + textos.noticias[recado.chave].format(dados)
	return linhas


# As linhas do menu e do mapa grande.
func andamento() -> Array[String]:
	var linhas: Array[String] = []
	var politica: Dictionary = Partida.politica
	match Regras.fase(Partida):
		"juri":
			linhas.append(textos.mapa.juri)
		"votacao":
			linhas.append(textos.mapa.hoje)
		"campanha":
			linhas.append(textos.mapa.campanha.format({"dias": em_dias(Regras.dias_ate(Partida)), "nome": nome(politica.apoio) if politica.apoio else textos.mapa.ninguem}))
	if politica.governo:
		linhas.append(textos.mapa.governo.format({"nome": nome(politica.governo), "efeito": textos.governos[politica.governo].efeito}))
	if politica.complo.fase >= Regras.SUSSURRO:
		linhas.append(textos.mapa.complo.format({"n": roundi(politica.complo.forca), "provas": politica.complo.provas}))
	return linhas


# O que os dois mapas desenham: [ícone, lugar, se fica preso na borda].
func no_mapa() -> Array:
	var chama: bool = Regras.fase(Partida) in ["votacao", "juri"]
	var lista := [["camara", Lugares.PODER.camara.centro, chama]]
	for quem: String in Lugares.CASAS_GRANDES:
		lista.append(["casa_grande", Lugares.CASAS_GRANDES[quem].centro, false])
	if Partida.politica.governo:
		lista.append(["governo_" + Partida.politica.governo, Lugares.PODER.obra.centro, false])
	if Regras.reunidos(Partida) and e_noite():
		lista.append(["complo", Lugares.PODER.camara.centro + Vector3(6, 0, 0), false])
	return lista


# --- O que E faz aqui --------------------------------------------------------

func alvos() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	if vila.cena.tocando:
		return lista
	lista.append({"no": poder.porta, "dica": textos.camara.dica, "acao": abrir_camara, "alcance": 3.0})
	if Regras.reunidos(Partida) and e_noite():
		lista.append({"no": poder.janela, "dica": textos.complo.dica, "acao": abrir_janela, "alcance": 2.2, "cede": -0.5})
	for quem: String in gente:
		var pessoa: Node3D = gente[quem]
		if not pessoa.is_visible_in_tree():
			continue
		var acao := abrir_tiburcio
		var conversa: bool = vila.tem_conversa(quem)
		if quem != "Tiburcio" or conversa and not Regras.em_campanha(Partida):
			acao = vila.conversar.bind(quem, pessoa) if conversa else vila.prosa.solta.bind(quem, vila.textos.prosa[quem].pick_random(), pessoa)
		var dica: String = textos.tiburcio.dica if quem == "Tiburcio" else vila.textos.conversar.format({"nome": vila.textos.nomes[quem]})
		lista.append({"no": pessoa, "dica": dica, "acao": acao})
	return lista


# O que a política acrescenta às opções de quem está conversando. Quem chama é vila/prosa.gd.
func caminhos(id: String) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	if id in Regras.CORONEIS and not Regras.calada(Partida):
		lista.append({"texto": textos.coronel.abrir, "acao": abrir_coronel.bind(id)})
	elif id in Regras.JURADOS and Regras.em_campanha(Partida) and Regras.votos_de(id, Partida) > 0:
		lista.append({"texto": textos.pedir.abrir, "acao": abrir_pedido.bind(id)})
	elif id == "Tiburcio":
		lista.append({"texto": textos.pedir.abrir, "acao": abrir_tiburcio})
	return lista


# --- Peças de painel ---------------------------------------------------------

# "voz" diz só a fala. O que vem em "embaixo" se lê, mas ninguém diz.
func painel(titulo: String, fala: String, opcoes: Array[Dictionary], voz := "Narrador", embaixo := "") -> void:
	Som.falar(voz, fala)
	vila.painel.mostrar(titulo, fala + ("\n\n" + embaixo if embaixo else ""), opcoes)


func seguir(titulo: String, fala: String, depois: Callable, voz := "Narrador", embaixo := "") -> void:
	var opcoes: Array[Dictionary] = [{"texto": textos.camara.seguir, "acao": depois}]
	painel(titulo, fala, opcoes, voz, embaixo)


# Várias falas, uma por botão. Cada uma é [título, fala, voz].
func em_fila(falas: Array, depois: Callable) -> void:
	if falas.is_empty():
		depois.call()
		return
	seguir(falas[0][0], falas[0][1], em_fila.bind(falas.slice(1), depois), falas[0][2])


func sair(texto: String) -> Dictionary:
	return {"texto": texto, "acao": vila.fechar_painel, "sai": true}


func voz(quem: String) -> String:
	return vila.textos.nomes[quem]


func turma(bloco: String) -> Dictionary:
	var estado: String = textos.camara.pende[Regras.como_esta(bloco, Partida)].format({"nome": textos.candidatos[Regras.quem_lidera(bloco, Partida)].curto})
	return {"nome": textos.blocos[bloco].nome, "votos": Regras.votos_de(bloco, Partida), "pende": estado}


func mexeu_no_dinheiro(antes: int) -> void:
	if Partida.dinheiro != antes:
		Som.tocar("moeda")
	vila.perigo.policiar()


# --- A Câmara ----------------------------------------------------------------

func abrir_camara() -> void:
	vila.abrir_painel()
	vila.gestos.virar(vila.jogador.boneco, Lugares.PODER.camara.centro)
	camara()


func camara() -> void:
	var t: Dictionary = textos.camara
	var politica: Dictionary = Partida.politica
	var fase := Regras.fase(Partida)
	var opcoes: Array[Dictionary] = []
	var fala := ""
	var embaixo := ""
	match fase:
		"juri":
			fala = textos.noticias.juri
			opcoes.append({"texto": t.juri, "acao": abrir_juri})
		"calada":
			fala = t.calada
		"fechada":
			embaixo = t.fechada.format({"dias": em_dias(Regras.dias_ate(Partida))})
		"governa":
			embaixo = t.governa.format({"nome": nome(politica.governo), "ha": em_dias(Partida.dia - int(politica.desde)), "dias": em_dias(Regras.dias_ate(Partida)),
				"efeito": textos.governos[politica.governo].efeito})
		"campanha":
			embaixo = t["campanha_um" if Regras.dias_ate(Partida) == 1 else "campanha"].format({"dias": em_dias(Regras.dias_ate(Partida)), "votos": Regras.total_de_votos(Partida),
				"apoio": t.com_apoio.format({"nome": nome(politica.apoio)}) if politica.apoio else t.sem_apoio})
			var falou := "discurso" in Partida.feito_hoje
			opcoes.append_array(vila.caminhos.opcao_de_candidato())
			opcoes.append({"texto": t.lista, "acao": abrir_lista})
			opcoes.append({"texto": t.discursou_hoje if falou else t.discursar, "acao": abrir_palanque, "ativa": not falou})
		"votacao":
			fala = t.votacao
			opcoes.append({"texto": t.votar, "acao": abrir_voto.bind(false)})
			if politica.apoio:
				opcoes.append({"texto": t.gravida.format({"nome": nome(politica.apoio)}), "acao": engravidar})
			opcoes.append({"texto": t.lista, "acao": abrir_lista})
	if politica.complo.forca > 0 and fase != "calada":
		embaixo = (embaixo + "\n\n" if embaixo else "") + textos.complo.medidor.format({"n": roundi(politica.complo.forca)})
		var pode: bool = politica.complo.provas >= Regras.PROVAS
		opcoes.append({"texto": t.denunciar if pode else t.denunciar_falta.format({"provas": politica.complo.provas}), "acao": denunciar, "ativa": pode})
	opcoes.append(sair(t.sair))
	if fala:
		painel(t.titulo, fala, opcoes, "Narrador", embaixo)
	else:
		vila.painel.mostrar(t.titulo, embaixo, opcoes)


func abrir_lista() -> void:
	var t: Dictionary = textos.camara
	var politica: Dictionary = Partida.politica
	var linhas: Array[String] = []
	for bloco: String in Regras.BLOCOS:
		if Regras.votos_de(bloco, Partida) > 0:
			linhas.append(t.bloco.format(turma(bloco)))
	if politica.mortos == "riscados":
		linhas.append(t.mortos_riscados)
	var depois: bool = Partida.ano >= Regras.ANO_DA_LEI
	var opcoes: Array[Dictionary] = []
	if politica.mortos == "":
		linhas.append("")
		linhas.append(t.mortos_depois if depois else t.mortos)
		opcoes.append({"texto": t.riscar, "acao": func() -> void:
			Regras.riscar_mortos(Partida)
			seguir(t.lista_titulo, t.riscou, camara)})
		opcoes.append({"texto": t.alistar.format({"nome": nome(politica.apoio)}) if politica.apoio else t.alistar_sem, "ativa": politica.apoio != "", "acao": func() -> void:
			Regras.falar_pelos_mortos(Partida)
			vila.perigo.policiar()
			seguir(t.lista_titulo, t.alistou, camara)})
	opcoes.append({"texto": t.voltar, "acao": camara, "sai": true})
	painel(t.lista_titulo, t.lista_depois if depois else t.lista_antes, opcoes, "Narrador", "\n".join(linhas))


# --- O caixote ---------------------------------------------------------------

func abrir_palanque() -> void:
	var t: Dictionary = textos.palanque
	var apoio: String = Partida.politica.apoio
	var opcoes: Array[Dictionary] = []
	for tema: String in Regras.TEMAS:
		var serve := apoio != "" or tema == "cabresto"
		opcoes.append({"texto": t.temas[tema].texto + "     (convencer: %d%%)" % Partida.chance_de_convencer(), "acao": discursar.bind(tema), "ativa": serve})
	opcoes.append({"texto": textos.camara.voltar, "acao": camara, "sai": true})
	painel(t.titulo, t.texto, opcoes, "Narrador", t.pago.format({"nome": nome(apoio)}) if apoio else t.sem_lado)


func discursar(tema: String) -> void:
	if "discurso" in Partida.feito_hoje:
		return  # segundo toque no mesmo botão
	var t: Dictionary = textos.palanque.temas[tema]
	var gostou := Regras.discursar(tema, Partida)
	var jogador: Node3D = vila.jogador
	await vila.escurecer(1.0)
	jogador.global_position = Poder.CAIXOTE + Vector3(0, 0.45, 0)
	jogador.boneco.rotation.y = 0.0
	jogador.braco.rotation.y = 0.3
	vila.gestos.falar(jogador.boneco)
	await vila.escurecer(0.0)
	seguir(textos.palanque.titulo, t.fala, func() -> void:
		if gostou:
			festejar()
		vila.gestos.calar(jogador.boneco)
		var fim: Array[Dictionary] = [sair(textos.camara.sair)]
		painel(textos.palanque.titulo, t.sim if gostou else t.nao, fim), "Bento")


# Cada um pula na sua hora, porque ninguém combina alegria.
func festejar() -> void:
	Som.tocar("sino", null, 1.0, -8.0)
	for alguem: Node3D in povo.get_children():
		var pulo := alguem.create_tween().set_trans(Tween.TRANS_SINE)
		pulo.tween_interval(randf() * 0.5)
		for n in 3:
			pulo.tween_property(alguem, "position:y", 0.18, 0.14)
			pulo.tween_property(alguem, "position:y", 0.0, 0.16)


# --- A urna ------------------------------------------------------------------

func engravidar() -> void:
	seguir(textos.camara.titulo, textos.camara.gravidou, abrir_voto.bind(true))


func abrir_voto(gravida: bool) -> void:
	var t: Dictionary = textos.voto
	var agora_e_bento := "cena_epilogo" in Partida.marcas
	var opcoes: Array[Dictionary] = []
	for quem in Regras.candidatos(Partida):
		opcoes.append({"texto": t.opcao.format({"nome": nome(quem)}), "acao": votou.bind(quem, gravida)})
	opcoes.append({"texto": t.branco_certo if agora_e_bento else t.branco, "acao": votou.bind("", gravida)})
	painel(t.titulo, t.nome_certo if agora_e_bento else t.nome_falso, opcoes)


func votou(quem: String, gravida: bool) -> void:
	var opcoes: Array[Dictionary] = [{"texto": textos.camara.votou, "acao": apurar.bind(quem, gravida)}]
	painel(textos.voto.titulo, textos.voto.votou if quem else textos.voto.nao_votou, opcoes)


func apurar(quem: String, gravida: bool) -> void:
	if Regras.fase(Partida) != "votacao":
		return
	var conta := Regras.apurar(Partida, quem, gravida)
	Partida.guardar()  # quem fecha o jogo no meio da contagem não vota outra vez
	vila.painel.hide()
	Som.calar()
	quadro.mostrar(conta)
	await quadro.acabou
	if not is_inside_tree():
		return
	mostrar_o_resultado(conta)


func mostrar_o_resultado(conta: Dictionary) -> void:
	var quem: String = conta.vencedor
	var t: Dictionary = textos.apuracao
	var titulo: String = t.titulo
	var falas := []
	if conta.anulada:
		falas.append([titulo, t.anulada, "Narrador"])
	if conta.empate:
		falas.append([titulo, t.empate, "Narrador"])
	if quem == Regras.BENTO:
		falas.append([titulo, vila.caminhos.textos.eleicao.venceu, "Bento"])
	elif quem != Regras.BODE:
		falas.append([voz(quem), textos.coronel.gente[quem].venceu, voz(quem)])
	falas.append([titulo, textos.governos[quem].conta, "Narrador"])
	em_fila(falas, func() -> void:
		vila.noticias.text = textos.governos[quem].posse
		vila.perigo.policiar()
		vila.fechar_painel())
	# Enquanto o povo ouve o discurso, a obra já está de pé.
	poder.mudou_o_governo()
	poder.mudou_a_campanha()
	arrumar()
	var juca: Node3D = vila.get_node("Moradores/Juca")
	Aparencia.vestir(juca, "Juca", veste_de("Juca"))


# --- Pedir votos -------------------------------------------------------------

func abrir_pedido(id: String) -> void:
	pedido(id, textos.pedir.gente[id].abre)


func pedido(id: String, fala: String) -> void:
	var t: Dictionary = textos.pedir
	var apoio: String = Partida.politica.apoio
	var opcoes: Array[Dictionary] = []
	if not Regras.pode_pedir(id, Partida):
		opcoes.append({"texto": t.amanha, "acao": vila.fechar_painel, "ativa": false})
	else:
		if apoio:
			var preco := Regras.preco_da_turma(id, Partida)
			opcoes.append({"texto": t.convencer.format({"nome": nome(apoio)}) + "     (convencer: %d%%)" % Partida.chance_de_convencer(id), "acao": pedir.bind(id, "convencer")})
			opcoes.append({"texto": t.comprar.format({"preco": preco}), "acao": pedir.bind(id, "comprar"), "ativa": Partida.dinheiro >= preco})
			opcoes.append({"texto": t.medo + "     (intimidar: %d%%)" % Partida.chance_de_intimidar(id), "acao": pedir.bind(id, "medo")})
		else:
			opcoes.append({"texto": t.sem_lado, "acao": vila.fechar_painel, "ativa": false})
		opcoes.append({"texto": t.livrar, "acao": pedir.bind(id, "livrar")})
	opcoes.append({"texto": t.voltar, "acao": outra_coisa.bind(id)})
	opcoes.append(sair(textos.camara.sair))
	painel(voz(id), fala, opcoes, voz(id), t.texto.format(turma(id)))


func pedir(id: String, como: String) -> void:
	var antes: int = Partida.dinheiro
	var deu := Regras.pedir(id, como, Partida)
	mexeu_no_dinheiro(antes)
	var fala: Variant = textos.pedir.gente[id][como]
	pedido(id, fala if fala is String else fala["sim" if deu else "nao"])


# Volta para a conversa solta, com a mesma pessoa.
func outra_coisa(id: String) -> void:
	vila.prosa.seguir(id, (vila.textos.prosa[id] if vila.textos.prosa.has(id) else vila.moradas.fichas[id].cafe).pick_random())


# --- Os coronéis -------------------------------------------------------------

func abrir_coronel(id: String) -> void:
	coronel(id, textos.coronel.gente[id].abre)


func coronel(id: String, fala: String) -> void:
	var t: Dictionary = textos.coronel
	var politica: Dictionary = Partida.politica
	var linhas: Array[String] = []
	if Regras.em_campanha(Partida):
		linhas.append(t.campanha.format({"dias": em_dias(Regras.dias_ate(Partida))}))
	if politica.governo == id:
		linhas.append(t.governa)
	var odio := Regras.odio(id, Partida)
	linhas.append(t.odio["membro" if odio >= Regras.ODEIA else "frio" if odio > 0 else "nada"])
	var opcoes: Array[Dictionary] = []
	if Regras.em_campanha(Partida):
		var livre: bool = politica.apoio == ""
		opcoes.append({"texto": (t.apoiar_ela if id == "Hermengarda" else t.apoiar) if livre else t.ja_apoia, "ativa": livre, "acao": func() -> void:
			if Regras.apoiar(id, Partida):
				poder.mudou_a_campanha()
				coronel(id, t.gente[id].apoiou)})
	if odio > 0 and not "paz:" + id in Partida.feito_hoje:
		opcoes.append({"texto": vila.prosa.escrever_chance(id, t.paz, "convencer"), "acao": func() -> void:
			coronel(id, t.gente[id].paz["sim" if Regras.pedir_paz(id, Partida) else "nao"])})
	if not "presente:" + id in Partida.feito_hoje:
		opcoes.append({"texto": t.presente, "ativa": Partida.dinheiro >= Regras.PRESENTE, "acao": func() -> void:
			var antes: int = Partida.dinheiro
			if Regras.dar_presente(id, Partida):
				mexeu_no_dinheiro(antes)
				coronel(id, t.gente[id].presente)})
	if Regras.membros(Partida).size() >= 2 and not "intriga" in Partida.feito_hoje:
		opcoes.append({"texto": vila.prosa.escrever_chance(id, t.intriga, "mentir"), "acao": func() -> void:
			coronel(id, t.gente[id].intriga["sim" if Regras.intrigar(id, Partida) else "nao"])})
	opcoes.append(sair(textos.camara.sair))
	painel(voz(id), fala, opcoes, voz(id), " ".join(linhas))


# --- Tibúrcio, que trabalha para todos ---------------------------------------

func abrir_tiburcio() -> void:
	if vila.prosa.com != "Tiburcio" or not vila.conversando:
		vila.prosa.chegar("Tiburcio", gente.Tiburcio)
	tiburcio(textos.tiburcio.abre[Partida.dia % textos.tiburcio.abre.size()] if Regras.em_campanha(Partida) else textos.tiburcio.parado)


func tiburcio(fala: String, embaixo := "") -> void:
	var t: Dictionary = textos.tiburcio
	var politica: Dictionary = Partida.politica
	var opcoes: Array[Dictionary] = []
	if Regras.em_campanha(Partida):
		var perguntou := "pesquisa" in Partida.feito_hoje
		opcoes.append({"texto": t.pesquisa_hoje if perguntou else t.pesquisa, "ativa": not perguntou and Partida.dinheiro >= Regras.PESQUISA, "acao": pesquisar})
		if politica.bode:
			opcoes.append({"texto": t.apoiar_bode if politica.apoio == "" else t.bode_ja, "ativa": politica.apoio == "", "acao": func() -> void:
				if Regras.apoiar(Regras.BODE, Partida):
					poder.mudou_a_campanha()
					tiburcio(t.apoiou_bode)})
		else:
			opcoes.append({"texto": t.bode, "ativa": Partida.dinheiro >= Regras.REGISTRO, "acao": func() -> void:
				var antes: int = Partida.dinheiro
				if Regras.registrar_bode(Partida):
					mexeu_no_dinheiro(antes)
					poder.mudou_a_campanha()
					tiburcio(t.bode_sim)})
	opcoes.append({"texto": t.explica, "acao": func() -> void: tiburcio(t.explicou)})
	if vila.tem_conversa("Tiburcio"):
		opcoes.append({"texto": textos.pedir.voltar, "acao": vila.prosa.assunto.bind("Tiburcio", gente.Tiburcio)})
	opcoes.append(sair(t.sair))
	painel(t.titulo, fala, opcoes, voz("Tiburcio"), embaixo)


func pesquisar() -> void:
	var t: Dictionary = textos.tiburcio
	var antes: int = Partida.dinheiro
	var respostas := Regras.pesquisar(Partida)
	mexeu_no_dinheiro(antes)
	var ordem := respostas.keys()
	ordem.sort_custom(func(a: String, b: String) -> bool: return respostas[a] > respostas[b])
	var linhas := "\n".join(ordem.map(func(quem: String) -> String: return t.linha.format({"nome": nome(quem), "n": respostas[quem]})))
	var opcoes: Array[Dictionary] = [{"texto": textos.camara.voltar, "acao": abrir_tiburcio, "sai": true}]
	Som.calar()
	vila.painel.mostrar(t.titulo, t["pesquisa_texto_depois" if Partida.ano >= Regras.ANO_DA_LEI else "pesquisa_texto"].format({"linhas": linhas}), opcoes)


# --- A janela ----------------------------------------------------------------

func abrir_janela() -> void:
	var t: Dictionary = textos.complo
	vila.abrir_painel()
	if "janela" in Partida.feito_hoje:
		seguir(t.titulo, t.ja_foi, vila.fechar_painel)
		return
	var nomes: Array = Regras.membros(Partida).map(func(quem: String) -> String: return vila.textos.nomes[quem])
	var opcoes: Array[Dictionary] = [
		{"texto": t.ficar.format({"chance": Regras.chance_de_escutar(Partida)}), "acao": escutar},
		sair(t.ir)]
	vila.painel.mostrar(t.titulo, t.texto.format({"n": nomes.size()}), opcoes)


func escutar() -> void:
	if "janela" in Partida.feito_hoje:
		return
	var t: Dictionary = textos.complo
	var tinha: int = Partida.politica.complo.provas
	if not Regras.escutar(Partida):
		Som.tocar("latido")
		vila.perigo.policiar()
		seguir(t.titulo, t.latiu, vila.fechar_painel)
		return
	var falas := [[t.titulo, t.ouviu, "Narrador"]]
	for quem in Regras.membros(Partida):
		falas.append([voz(quem), textos.coronel.gente[quem].reuniao, voz(quem)])
	em_fila(falas, func() -> void:
		var opcoes: Array[Dictionary] = [sair(t.ir)]
		vila.painel.mostrar(t.titulo, (t.provas_cheias if tinha >= Regras.PROVAS else t.prova.format({"provas": Partida.politica.complo.provas}))
			+ "\n\n" + t.medidor.format({"n": roundi(Partida.politica.complo.forca)}), opcoes))


func denunciar() -> void:
	Regras.denunciar(Partida)
	vila.perigo.policiar()
	Som.tocar("folhas")
	seguir(textos.complo.leu_titulo, textos.complo.leu, vila.fechar_painel)


# --- O júri ------------------------------------------------------------------

func abrir_juri() -> void:
	argumentos = 0
	usados = []
	var falas := [[textos.juri.titulo, textos.juri.abre, "Narrador"]]
	for quem in Regras.membros(Partida).slice(0, 2):  # dois acusam, e os outros balançam a cabeça
		falas.append([voz(quem), textos.coronel.gente[quem].acusa, voz(quem)])
	em_fila(falas, escolher_argumento)


func escolher_argumento() -> void:
	var t: Dictionary = textos.juri
	var opcoes: Array[Dictionary] = []
	for qual: String in t.argumentos:
		if qual in usados:
			continue
		var texto: String = t.argumentos[qual].texto.format({"acertos": Partida.acertos, "tratados": Partida.tratados,
			"provas": Partida.politica.complo.provas, "n": Partida.fieis.size() + Partida.aliados().size()})
		if qual == "riso":
			texto += "     (convencer: %d%%)" % Partida.chance_de_convencer()
		elif qual == "medo":
			texto += "     (intimidar: %d%%)" % Partida.chance_de_intimidar()
		opcoes.append({"texto": texto, "acao": argumentar.bind(qual)})
	vila.painel.mostrar(t.titulo, t.escolha.format({"n": t.uma if usados.size() == 1 else t.duas}), opcoes)


func argumentar(qual: String) -> void:
	if qual in usados:
		return
	usados.append(qual)
	var valeu := Regras.argumentar(qual, Partida)
	argumentos += valeu
	var t: Dictionary = textos.juri
	var falas := [[t.titulo, t.argumentos[qual].fala, "Bento"], [t.titulo, t.argumentos[qual]["bom" if valeu > 0 else "ruim"], "Narrador"]]
	em_fila(falas, escolher_argumento if usados.size() < 2 else julgar)


func julgar() -> void:
	if Regras.fase(Partida) != "juri":
		return
	var t: Dictionary = textos.juri
	var votos := Regras.julgar(argumentos, Partida)
	Partida.guardar()
	var linhas: Array[String] = []
	for quem: String in votos:
		linhas.append(t["livre" if votos[quem] else "culpado"].format({"nome": vila.prosa.apelido(quem)}))
	var sim: int = votos.values().count(true)
	seguir(t.titulo, t.votam, func() -> void:
		var livre := sim >= 3
		var fim: Array[Dictionary] = [{"texto": t.sair if livre else t.preso, "acao": func() -> void:
			vila.fechar_painel()
			arrumar()
			if livre:
				vila.perigo.policiar()
			else:
				vila.perigo.encerrar("preso")}]
		Som.tocar("sino", null, 1.2, -8.0)
		vila.painel.mostrar(t.titulo, t["absolvido" if livre else "condenado"].format({"sim": sim, "nao": 5 - sim}), fim)
		, "Narrador", "\n".join(linhas))


# "1 dia", "4 dias": o português muda a palavra com a conta.
func em_dias(quantos: int) -> String:
	return "1 dia" if quantos == 1 else "%d dias" % quantos
