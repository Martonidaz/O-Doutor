extends Node3D
# A vila sem o desenho: o que há perto do doutor, o que a tecla E faz ali e o que se lê na tela.
# É a parte de vila/vila.gd que não depende do motor. O Unreal só mostra o que está aqui dentro.
# As funções da lista abaixo são copiadas do jogo por ferramentas/gd_para_cpp.py. As outras são desta versão.
# recorta vila/vila.gd: ficha_de contar faixa tem_conversa conversar chamado propor argumento aceitar dizer
# recorta vila/vila.gd: abrir_bancada abrir_venenos explicar_milagre hora_de_agora despedir_falando festejar quadro_da_vez quadro_na_rua

const Casos = preload("res://regras/casos.gd")
const Cidades = preload("res://regras/cidades.gd")
const Convivio = preload("res://regras/convivio.gd")
const Doencas = preload("res://regras/doencas.gd")
const Quadro = preload("res://regras/quadro.gd")
const Tempo = preload("res://regras/tempo.gd")
const Calado = preload("calado.gd")
const Boneco = preload("boneco.gd")
const Portas = preload("portas.gd")
const Joao = preload("joao.gd")
const Rua = preload("rua.gd")
const Bichos = preload("res://regras/bichos.gd")
const Lida = preload("lida.gd")
const Prosa = preload("res://vila/prosa.gd")
const Caderno = preload("res://vila/caderno.gd")
const ALCANCE := 2.6  # metros: a que distância dá para conversar

# --- O que o motor lê a cada quadro
signal abriu_consulta  # é a hora de mostrar a tela da consulta
signal amanheceu  # a noite passou: o motor arruma a rua de novo
signal mudou_a_rua  # virou a tarde ou a noite: uns entraram em casa e outros saíram
var conversando := false  # com um painel aberto, o doutor não anda
var noticias := Node3D.new()  # o texto no alto da tela
var legenda := Node3D.new()  # a fala de quem está na rua
var objetivo := ""
var periodo := ""  # a parte do dia para a qual a rua foi arrumada
var avisou := false  # de que o sol está para nascer
var leva_para: Array = []  # [lugar, giro]: o motor põe o doutor ali e esvazia a lista
var interlocutor: Node3D  # com quem o doutor está falando
var quadros := {}  # o nome de cada doente e o que a doença faz com ele: regras/quadro.gd

# --- O que o motor conta
var lugares: Dictionary  # onde fica cada coisa, de Dados/mundo.json
var painel: Node
var doutor := Vector3.ZERO  # onde ele está agora

var textos: Dictionary
var textos_da_consulta: Dictionary
var textos_dos_casos: Dictionary
var conversas: Dictionary
var perigos: Dictionary
var visitas: Array[Dictionary] = []
var moradas := Portas.new()
var prosa := Prosa.new()
var caderno := Caderno.new()
var joao := Joao.new()
var rua := Rua.new()  # os bichos e quem passa
var donos: Dictionary  # o que se lê quando um bicho aceita ou recusa: textos/animais.json
var vida := Lida.new()
var sentimentos := {"textos": {}}
var asseio := {"textos": {}}
# O que ainda não veio para esta versão responde "nada" a tudo.
var falta := Calado.new()
var gestos := falta
var perigo := falta
var folclore := falta
var propriedade := falta
var politica := falta
var caminhos := falta
var borboleta := {"socorro": falta}


func comecar(onde: Dictionary, tela: Node) -> void:
	lugares = onde
	painel = tela
	textos = ler("vila")
	textos_da_consulta = ler("consulta")
	textos_dos_casos = ler("atendimentos")
	conversas = ler("conversas")
	perigos = ler("perigo")
	donos = ler("animais")
	rua.comecar(lugares)
	sentimentos.textos = ler("sentimentos")
	asseio.textos = ler("asseio")
	noticias.set_meta("texto", "")
	legenda.set_meta("texto", "")
	falta.comecar(self)
	var moradores := Node3D.new()
	moradores.name = "Moradores"
	add_child(moradores)
	for nome: String in textos.moradores:
		var novo := Boneco.new()
		novo.name = nome
		moradores.add_child(novo)
	prosa.comecar(self)
	caderno.comecar(self)
	joao.comecar(self)
	vida.comecar(self)
	amanhecer()


func ler(nome: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://textos/%s.json" % nome))


# O que muda de um dia para o outro.
func amanhecer() -> void:
	moradas.comecar(self)
	visitas = []
	for caso: Dictionary in Partida.noticias:
		visitas.append({"caso": caso, "ficha": ficha_de(caso.paciente)})
	avisar("\n".join(Partida.noticias.map(contar)))
	ver_os_doentes()
	dizer_o_objetivo()
	leva_para = [ponto(lugares.doutor), 0.0]
	if Partida.acordar_em != Vector3.INF:  # não dormiu: o dia nasceu com ele onde estava
		leva_para = [Partida.acordar_em, 0.0]
		Partida.acordar_em = Vector3.INF
	periodo = moradas.quando()
	avisou = hora_de_agora() >= Tempo.TARDE_DEMAIS
	amanheceu.emit()


# --- O relógio ---------------------------------------------------------------

# Como em vila/relogio.gd, sem a tela que pisca: um minuto de verdade é uma hora na vila. Numa conversa, a hora espera.
func passar(segundos: float) -> void:
	rua.passar(segundos, doutor, hora_de_agora())  # a vida da rua não espera a conversa acabar
	if conversando or not Partida.relogio_ligado:
		return
	Partida.relogio = minf(hora_de_agora() + segundos * Tempo.HORAS_POR_SEGUNDO, Tempo.AMANHECE)
	if Partida.relogio >= Tempo.AMANHECE:
		virar_a_noite()
	elif Partida.tem_paciente() and Partida.relogio >= Tempo.ANOITECE:
		anoitecer()
	elif moradas.quando() != periodo:
		arrumar_a_rua()
	elif not avisou and Partida.relogio >= Tempo.TARDE_DEMAIS:
		avisou = true
		avisar(textos.relogio.tarde_demais)
	comentar(segundos)


func arrumar_a_rua() -> void:
	periodo = moradas.quando()
	mudou_a_rua.emit()


# Quem esperava no alpendre vai para casa e volta amanhã.
func anoitecer() -> void:
	var quem: String = textos_da_consulta.pacientes[Partida.fila[0]].nome
	var foram: int = Partida.fechar_o_consultorio()
	ver_os_doentes()
	arrumar_a_rua()
	dizer_o_objetivo()
	avisar((textos.relogio.foi_embora if foram == 1 else textos.relogio.foram_embora).format({"nome": quem, "quantos": foram}))


# O sol nasceu com o doutor acordado. Em casa, o dia começa como sempre.
func virar_a_noite() -> void:
	Partida.virar_a_noite()
	if doutor.x < 60:
		Partida.acordar_em = doutor
	Partida.guardar()
	amanhecer()


func dizer_o_objetivo() -> void:
	if not Partida.tem_paciente():
		objetivo = textos.depois
		return
	var ficha: Dictionary = textos_da_consulta.pacientes[Partida.fila[0]]
	objetivo = textos.objetivo.format({"nome": ficha.nome, "cidade": Cidades.LISTA[Partida.cidade].nome})
	var vez: Dictionary = Partida.atendimento()
	var qual: String = "volta" if vez.volta else vez.tipo
	if textos_dos_casos.objetivo.has(qual):
		objetivo = Cidades.LISTA[Partida.cidade].nome + ". " + textos_dos_casos.objetivo[qual].format({"nome": ficha.nome,
			"bicho": textos_dos_casos.bichos.get(vez.get("bicho", ""), ""), "ferida": Casos.nome_de(vez.doenca) if vez.tipo == "ferida" else ""})


# Um lugar do arquivo são 12 números. Os três últimos dizem onde, em metros.
func ponto(medidas: Array) -> Vector3:
	return Vector3(medidas[9], medidas[10], medidas[11])


func avisar(texto: String) -> void:
	noticias.set_meta("texto", texto)


func legendar(_pessoa: Node3D, quem: String, texto: String) -> void:
	legenda.set_meta("texto", texto)
	legenda.set_meta("segundos", maxf(Som.falar(quem, texto), 1.5 + texto.length() / 16.0))


# --- O que a tecla E faz --------------------------------------------------------

func alvos() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	if moradas.dentro != "":
		return lista  # a visita inteira acontece no painel
	if Partida.tem_paciente():
		var ficha: Dictionary = textos_da_consulta.pacientes[Partida.fila[0]]
		lista.append({"onde": ponto(lugares.doente), "dica": textos.falar.format(ficha), "acao": abrir_consulta})
	for quem: String in lugares.moradores:
		if Partida.vivo(quem) and textos.nomes.has(quem) and not moradas.em_casa(quem):
			lista.append(alvo_do_morador(quem, ponto(lugares.moradores[quem])))
	for id: String in moradas.portas:
		var casa: int = moradas.portas[id]
		lista.append({"onde": ponto(lugares.casas[casa]), "dica": moradas.fichas[id].dica, "acao": bater.bind(id), "alcance": 1.2, "cede": 1.0})
	for i: int in lugares.ervas.size():
		if not "Erva%d" % (i + 1) in Partida.feito_hoje:
			lista.append({"onde": ponto(lugares.ervas[i]), "dica": textos.colher, "acao": colher.bind("Erva%d" % (i + 1))})
	for bicho in rua.mais_perto(doutor):
		if Bichos.manso(bicho.tipo) and textos.afagar.has(bicho.tipo):
			lista.append({"onde": bicho.onde, "dica": textos.afagar[bicho.tipo], "acao": afagar.bind(bicho), "cede": 1.2})
	lista.append({"onde": ponto(lugares.porta_do_bento), "dica": textos.entrar, "acao": entrar})
	lista.append({"onde": ponto(lugares.saida), "dica": textos.sair, "acao": sair})
	lista.append({"onde": ponto(lugares.bancada), "dica": textos.bancada, "acao": abrir_bancada})
	lista.append({"onde": ponto(lugares.cama), "dica": textos.deitar, "acao": dormir})
	return lista


func alvo_do_morador(quem: String, onde: Vector3) -> Dictionary:
	if quem == "Nicolau":
		return {"onde": onde, "dica": textos.comprar, "acao": abrir_loja}
	if textos.tratos.has(quem) and Partida.promessa == "" and Partida.tem_paciente():
		return {"onde": onde, "dica": textos.conversar.format({"nome": textos.nomes[quem]}), "acao": propor.bind(quem)}
	if tem_conversa(quem):
		return {"onde": onde, "dica": textos.conversar.format({"nome": textos.nomes[quem]}), "acao": conversar.bind(quem)}
	return {"onde": onde, "dica": textos.falar.format({"nome": textos.nomes[quem]}), "acao": prosear_solto.bind(quem)}


# O assunto de hoje acabou, mas ninguém fica mudo.
func prosear_solto(quem: String) -> void:
	var frases: Array = joao.frases() if quem == "Joao" else textos.prosa[quem]
	var frase: String = Tempo.saudar(frases[Partida.dado.randi() % frases.size()], hora_de_agora())
	if prosa.tem_caminho(quem):
		prosa.solta(quem, frase)
	else:
		legendar(null, textos.nomes[quem], textos.disse.format({"nome": textos.nomes[quem], "frase": frase}))


# O alvo mais próximo dentro do alcance, ou um dicionário vazio. Mede só no chão.
func alvo_perto() -> Dictionary:
	var melhor := {}
	var menor := INF
	if conversando:
		return melhor
	for alvo in alvos():
		var metros := Vector2(alvo.onde.x - doutor.x, alvo.onde.z - doutor.z).length()
		if metros > alvo.get("alcance", ALCANCE):
			continue
		metros += alvo.get("cede", 0.0)
		if metros < menor:
			menor = metros
			melhor = alvo
	return melhor


func agir() -> void:
	var alvo := alvo_perto()
	if alvo:
		alvo.acao.call()


# --- A consulta ------------------------------------------------------------------

func abrir_consulta() -> void:
	abrir_painel()
	abriu_consulta.emit()


func acabou_a_consulta() -> void:
	fechar_painel()
	ver_os_doentes()
	dizer_o_objetivo()


# Quem espera mostra a doença que o doutor vai encontrar na consulta. Quem já foi tratado melhora, ou piora, à vista de todos.
func ver_os_doentes() -> void:
	quadros = {}
	for id: String in Partida.prontuario:
		anotar(ficha_de(id).get("nome", id), quadro_na_rua(id))
	if Partida.tem_paciente():
		var ficha: Dictionary = textos_da_consulta.pacientes[Partida.fila[0]]
		anotar(ficha.nome, quadro_da_vez(Partida.atendimento(), ficha.id))


func anotar(nome: String, quadro: Dictionary) -> void:
	quadros.erase(nome)
	if not quadro.is_empty():
		quadros[nome] = quadro


# O remédio foi dado: a tela da consulta conta o que o doutor fez, e quem foi tratado muda na hora.
func encenar(acao: String, quem: Dictionary) -> void:
	if acao != "admitir" and quadros.has(quem.nome):
		quadros[quem.nome] = Quadro.aliviado(quadros[quem.nome], acao)
		mudou_a_rua.emit()


# --- A rua -----------------------------------------------------------------------

func abrir_painel() -> void:
	legenda.set_meta("texto", "")
	conversando = true


func fechar_painel(cala := true) -> void:
	painel.hide()
	if cala:
		Som.calar()
	interlocutor = null
	conversando = false
	moradas.voltar_a_sala()


func bater(id: String) -> void:
	Som.tocar("madeira")
	for visita in visitas:
		if visita.ficha.id == id and not visita.caso.visitado:
			visitar(visita)
			return
	moradas.chamar(id)


func visitar(visita: Dictionary) -> void:
	Partida.visitar(visita.caso)
	avisar(textos.visita.format(visita.ficha) if Partida.vivo(visita.ficha.id) else textos_dos_casos.luto.visita.format(visita.ficha))
	if visita.caso.desfecho == "milagre":
		explicar_milagre(visita.ficha)


# Como em vila/montarias.gd. A mordida vem com a etapa das lutas: por enquanto, quem não quer carinho só se afasta.
func afagar(bicho: RefCounted) -> void:
	if Bichos.fazer_carinho(Partida, bicho.nome, bicho.tipo) == "aceitou":
		bicho.receber_carinho()
		avisar(textos.afagou[bicho.tipo])
		return
	Partida.feito_hoje.append("recusou:" + bicho.nome)
	bicho.fugir(1.5, doutor - bicho.onde, 5.0)
	avisar(donos.bicho.recusou[bicho.tipo])


# Quem passa comenta a fama do doutor, o tempo ou a roupa dele, como em vila/gente.gd.
func comentar(segundos: float) -> void:
	if legenda.get_meta("texto") != "":
		return
	var alguem := rua.quem_comenta(segundos, doutor, hora_de_agora())
	if alguem == null:
		return
	var assunto: String = Partida.Estado.comentario(Partida.estados())
	var frases: Array = textos.passantes[faixa(Partida.fama, 40, 60)] + textos.passantes.get(Tempo.tempo_do_dia(Partida.dia, Partida.ano), [])
	if assunto != "":
		frases = textos.passantes[assunto]
	var frase: String = Tempo.saudar(frases[rua.dado.randi() % frases.size()], hora_de_agora())
	legendar(null, alguem.voz, frase)
	legenda.set_meta("texto", "\"%s\"" % frase)


func colher(erva: String) -> void:
	Partida.colher(erva)
	avisar(textos.colheu)


func entrar() -> void:
	Som.tocar("porta_abre")
	leva_para = [ponto(lugares.entrada), 0.0]


func sair() -> void:
	Som.tocar("porta_abre")
	leva_para = [ponto(lugares.na_rua), PI / 2]


func preparar(receita: String) -> void:
	Partida.preparar(receita)
	Som.tocar("liquido")
	abrir_bancada()


# Como em vila/vila.gd, sem as armas escondidas: elas vêm com a etapa das lutas.
func abrir_loja() -> void:
	abrir_painel()
	var frases: Dictionary = textos.painel_loja
	var opcoes: Array[Dictionary] = []
	for item: String in Partida.LOJA:
		if not folclore.a_venda(item):
			continue
		var preco := "%d moedas" % Partida.LOJA[item]
		if item in Partida.itens:
			preco = frases.comprado
		elif item in Partida.feito_hoje:
			preco = frases.hoje
		opcoes.append({"texto": "%s     (%s)" % [frases[item], preco], "ativa": Partida.pode_comprar(item), "acao": comprar.bind(item)})
	if tem_conversa("Nicolau"):
		opcoes.append({"texto": moradas.textos.opcoes.assunto, "acao": conversar.bind("Nicolau")})
	elif prosa.tem_caminho("Nicolau"):
		opcoes.append({"texto": prosa.textos.conversar.format({"nome": "Nicolau"}), "acao": prosa.solta.bind("Nicolau", moradas.fichas.Nicolau.cafe[0])})
	opcoes.append({"texto": frases.fechar, "acao": fechar_painel, "sai": true})
	painel.mostrar(frases.titulo, frases.texto.format({"dinheiro": Partida.dinheiro}), opcoes)


func comprar(item: String) -> void:
	Partida.comprar(item)
	Som.tocar("moeda")
	abrir_loja()


func misturar_na_mesa(_com_erva: bool) -> void:
	Som.tocar("liquido")


func arrumar_prateleira() -> void:
	pass


func corpo_de(alguem: Node3D) -> Node3D:
	return alguem


func dormir() -> void:
	if Partida.tem_paciente():
		avisar(textos.ainda_nao)
		return
	Partida.dormir()
	Partida.guardar()
	amanhecer()
