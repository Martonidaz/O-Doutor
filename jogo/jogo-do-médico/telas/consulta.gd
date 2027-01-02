extends Control
# A tela: mostra os textos, espera a escolha e chama as regras e o diário.

const Doencas = preload("res://regras/doencas.gd")
const Casos = preload("res://regras/casos.gd")
const Habilidades = preload("res://regras/habilidades.gd")
const Vida = preload("res://regras/vida.gd")
const Reputacao = preload("res://regras/reputacao.gd")
const Diario = preload("res://registro/diario.gd")
const Desconfianca = preload("res://telas/desconfianca.gd")
const ARQUIVO_DE_TEXTOS := "res://textos/consulta.json"
const ARQUIVO_DOS_CASOS := "res://textos/atendimentos.json"
# A cena de cada tipo de atendimento, quando não é a do remédio na mão.
const CENAS := {"ferida": "operar", "nervos": "ouvir", "bicho": "bicho"}

# Avisa quem abriu a tela que a consulta acabou.
signal terminou

# A vila liga isto antes de abrir a tela, que então ocupa só o lado direito.
var na_vila := false
# A vila entrega aqui a função que mostra a cena da escolha. Sem ela, vai direto ao texto.
var encenar: Callable
var gesto: Callable  # a mão do doutor durante um exame ou um curativo, ao lado da tela
var caminho_do_diario := Diario.caminho_padrao()
var dado := RandomNumberGenerator.new()
var textos: Dictionary
var asseio: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/asseio.json"))
var maleta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/maleta.json"))
var casos: Dictionary  # os textos dos outros tipos de atendimento
var vez: Dictionary  # o que Partida.atendimento() sorteou para esta pessoa
var tipo := "doente"
var lembra := ""  # a lembrança que a pessoa tem do doutor
var passos: Array[String] = []  # o que já foi feito na ferida
var trato := {}  # o preço combinado, se houve pechincha
var ficha: Dictionary  # quem é o paciente: nome, parente e chegada
var paciente: Dictionary  # a doença e os sinais sorteados
var respostas := {}  # os sinais que o jogador já descobriu
var perguntas_feitas := 0
var examinou := false
var jeito := "simples"  # como o remédio vai ser receitado

@onready var titulo: Label = %Titulo
@onready var lugar: Label = %Lugar
@onready var historia: Label = %Historia
@onready var caderno: Label = %Caderno
@onready var perguntas: GridContainer = %Perguntas
@onready var opcoes: VBoxContainer = %Opcoes
@onready var remedios: VBoxContainer = %Remedios
@onready var resultado: Label = %Resultado
@onready var aviso: Label = %Aviso
@onready var recomecar: Button = %Recomecar


func _ready() -> void:
	textos = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO_DE_TEXTOS))
	casos = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO_DOS_CASOS))
	textos.sinais.merge(casos.sinais)
	textos.remedios.merge(casos.remedios)
	titulo.text = textos.titulo
	%Tratar.text = textos.opcoes.tratar
	%Tratar.pressed.connect(func() -> void:
		if tipo == "ferida":
			fechar_ferida()
		else:
			mostrar_remedios())
	%Admitir.pressed.connect(escolher.bind("admitir"))
	%Tonico.pressed.connect(vender)
	if na_vila:
		anchor_left = 0.42
		%Margem.add_theme_constant_override("margin_left", 32)
		%Margem.add_theme_constant_override("margin_right", 32)
		recomecar.text = textos.voltar
		recomecar.pressed.connect(terminou.emit, CONNECT_ONE_SHOT)
	else:
		recomecar.pressed.connect(comecar)
	comecar()


func comecar() -> void:
	ficha = textos.pacientes[Partida.fila[0]]
	vez = Partida.atendimento()
	tipo = vez.tipo
	lembra = Partida.lembranca_de(ficha.id)
	ficha.bicho = casos.bichos.get(vez.get("bicho", ""), "")
	lugar.text = textos.lugar.format({"dia": Partida.dia}) + texto_do_prontuario()
	var tabela: Dictionary = Casos.TIPOS[tipo]
	# A chave não pode se chamar "paciente": quem volta já traz nela o próprio nome.
	if vez.has("sorteado"):
		paciente = vez.sorteado  # o doutor só foi buscar a maleta: a doença é a mesma
	elif tipo == "pedido":
		paciente = {"doenca": "", "sinais": {}}
	elif vez.doenca != "":
		paciente = {"doenca": vez.doenca, "sinais": Doencas.sinais_de(vez.doenca, dado, tabela.sinais)}
	else:
		paciente = Doencas.sortear(dado, Partida.chove(), tabela.doencas, tabela.sinais)
	respostas = {}
	perguntas_feitas = 0
	examinou = false
	jeito = "simples"
	passos = []
	trato = {}
	narrar_chegada()
	%Admitir.text = casos.ferida.cidade.format({"chance": Casos.chance_da_estrada(vez.fase)}) if tipo == "ferida" else textos.opcoes.admitir
	%Admitir.visible = tipo != "pedido"
	%Tratar.visible = tipo != "pedido"
	%Tonico.visible = not tipo in ["pedido", "bicho", "ferida"]
	%Tratar.text = textos.opcoes.tratar
	ver_de_longe()
	%Tonico.text = textos.opcoes.tonico % Partida.preco_do_tonico() if Partida.tem_tonico() else textos.opcoes.sem_tonico
	%Tonico.disabled = not Partida.tem_tonico()
	if receitas():
		%Tonico.text = textos.opcoes.tonico_qual
		%Tonico.disabled = false
	if not Partida.com_maleta():
		%Tonico.text = maleta.tonico
	resultado.hide()
	aviso.hide()
	recomecar.hide()
	if not Desconfianca.abrir(self):  # há quem não queira ser atendido por você, e diz antes de sentar
		mostrar_opcoes()


# O que se lê e o que se ouve quando a pessoa entra. O doente de todo dia tem a chegada dele, já gravada inteira.
# "antes" é o que acontece antes de a pessoa dizer o que tem: veja telas/desconfianca.gd.
func narrar_chegada(antes := "") -> void:
	var frases: Array[String] = []
	if antes != "":
		frases.append(antes)
	if lembra != "" and not vez.volta:
		frases.append(casos.lembra[lembra])
	var ouvir: Array[String] = []
	for frase in frases:
		ouvir.append_array(Som.pedacos(frase, ficha.nome))
	if tipo == "pedido":
		frases.append(pedido().fala)
	elif tipo == "ferida" and not vez.volta:
		frases.append(casos.chegada_ferida[paciente.doenca])
	elif vez.volta or tipo != "doente":
		var modelos: Array = casos.chegada[("volta_ferida" if tipo == "ferida" else "volta") if vez.volta else tipo]
		frases.append(modelos[Partida.dia % modelos.size()])
	else:
		var abre: String = Vida.chegada(Partida, ficha) + "\n\n" + textos.pergunta.format(ficha)
		frases.append(abre)
		ouvir.append(abre)
	if ouvir.is_empty() or ouvir[-1] != frases[-1]:
		ouvir.append_array(Som.pedacos(frases[-1], ficha.nome))
	if not Partida.com_maleta():
		frases.append(maleta.consulta)
		ouvir.append(maleta.consulta)
	historia.text = "\n\n".join(frases.map(func(frase: String) -> String: return frase.format(ficha)))
	Som.falar_em_fila("Narrador", ouvir)


# O que o caderno guarda desta pessoa: quantas vezes veio e como acabou a última.
func texto_do_prontuario() -> String:
	var antes: Array = Partida.prontuario.get(ficha.id, {}).get("casos", [])
	if antes.is_empty():
		return ""
	var t: Dictionary = casos.prontuario
	var texto: String = "\n" + t.titulo.format({"quantas": "%d %s" % [antes.size(), t.vez[1]] if antes.size() > 1 else t.vez[0]})
	var ultimo := Partida.ultimo_caso(ficha.id)
	if ultimo:
		var fim: String = "tonico_doente" if ultimo.acao == "tonico" and ultimo.desfecho == "doente" else ultimo.desfecho
		texto += t.linha.format({"dia": ultimo.dia, "doenca": Casos.nome_de(ultimo.doenca), "fim": t.fins[fim]})
	return texto


# --- Sem a maleta ------------------------------------------------------------

# As garrafas do caderno do jogador também viajam na maleta.
func receitas() -> Array[Dictionary]:
	return Partida.receitas_prontas() if Partida.com_maleta() else [] as Array[Dictionary]


# O que precisa da maleta continua à vista, apagado, para o jogador saber o que está perdendo.
func prender(novo: Button, precisa: bool) -> void:
	if precisa and not Partida.com_maleta():
		novo.text = maleta.ficou.format({"texto": tr(novo.text)})
		novo.disabled = true


# Antes da primeira pergunta ainda dá tempo de ir buscar. Depois, a família não espera.
func botao_de_buscar(onde: Container) -> void:
	if na_vila and not Partida.com_maleta() and perguntas_feitas == 0 and not examinou and passos.is_empty():
		botao(onde, maleta.buscar, func() -> void:
			vez.sorteado = paciente
			terminou.emit())


func mostrar_opcoes() -> void:
	if tipo == "pedido":
		mostrar_pedido()
		return
	if tipo == "ferida":
		mostrar_ferida()
		return
	caderno.text = texto_do_caderno()
	remedios.hide()
	historia.show()
	lugar.show()
	perguntas.show()
	opcoes.show()
	esvaziar(perguntas)
	var restam := Partida.perguntas_para(tipo) - perguntas_feitas
	if restam > 0:
		for sinal: String in Casos.TIPOS[tipo].perguntas:
			if not respostas.has(sinal):
				botao(perguntas, textos.sinais[sinal].pergunta, descobrir.bind(sinal))
	for exame in Partida.exames_para(tipo):
		if not respostas.has(exame):
			prender(botao(perguntas, textos.sinais[exame].pergunta, descobrir.bind(exame)), exame in Casos.EXAMES_DA_MALETA)
	botao_de_buscar(perguntas)
	%Tratar.grab_focus()


# O olho treinado: sinais que o corpo mostra antes de qualquer pergunta. Não gastam pergunta.
func ver_de_longe() -> void:
	var faltam := Habilidades.sinais_de_vista(Partida.nivel("medicina"))
	for sinal: String in Casos.TIPOS[tipo].perguntas:
		if faltam > 0 and paciente.sinais[sinal]:
			faltam -= 1
			respostas[sinal] = true
			historia.text += "\n\n" + textos.a_olho.get(sinal, textos.sinais[sinal].sim)


# Uma pergunta ou um exame: a resposta entra na conversa e na conta do caderno.
func descobrir(sinal: String) -> void:
	if sinal in Casos.TIPOS[tipo].perguntas:
		perguntas_feitas += 1
	else:
		examinou = true
	respostas[sinal] = paciente.sinais[sinal]
	if gesto.is_valid() and not textos.sinais[sinal].pergunta.begins_with("Perguntar"):
		gesto.call("examinar")
	var resposta: String = textos.sinais[sinal]["sim" if respostas[sinal] else "nao"]
	historia.text += "\n\n" + resposta
	# Entre aspas, o paciente responde. Sem aspas, o narrador conta o que o exame mostra.
	Som.falar(ficha.nome if resposta.begins_with("\"") else "Narrador", resposta)
	mostrar_opcoes()


func mostrar_remedios() -> void:
	perguntas.hide()
	opcoes.hide()
	esvaziar(remedios)
	for remedio: String in Casos.TIPOS[tipo].remedios:
		var custo: int = Partida.custo_do_remedio(remedio)
		var preco := "sem custo"
		if custo > 0:
			preco = "1 moeda" if custo == 1 else "%d moedas" % custo
		if custo > 0 and Partida.doses_a_mao() > 0:
			preco = "usa uma dose caseira"
		var novo := botao(remedios, "%s     (%s)" % [textos.remedios[remedio].nome, preco], escolher.bind("tratar", remedio))
		novo.disabled = not Partida.pode_usar(remedio)
		if remedio in Casos.REMEDIOS_DA_MALETA and not Partida.com_maleta():
			novo.text = textos.remedios[remedio].nome
			prender(novo, true)
	if receitas() and tipo != "bicho":
		botao(remedios, textos.opcoes.receitas, mostrar_receitas.bind("tratar"))
	botao_do_jeito()
	abrir_remedios()


# Sem receita própria com garrafa cheia, vende o tônico de sempre. Com ela, pergunta qual.
func vender() -> void:
	if receitas():
		mostrar_receitas("tonico")
	else:
		escolher("tonico")


# A mesma garrafa serve às duas coisas: ser dada como remédio ou vendida como milagre.
func mostrar_receitas(acao: String) -> void:
	perguntas.hide()
	opcoes.hide()
	esvaziar(remedios)
	if acao == "tonico" and Partida.tem_tonico():
		botao(remedios, textos.opcoes.tonico_de_sempre.format({"preco": Partida.preco_do_tonico()}), escolher.bind("tonico"))
	var frase: String = textos.opcoes.dar_receita if acao == "tratar" else textos.opcoes.vender_receita
	for receita in receitas():
		botao(remedios, frase.format({"garrafas": receita.garrafas, "preco": Partida.preco_da_receita(receita)})
			.replace("{nome}", receita.nome), escolher.bind(acao, "", receita))
	if acao == "tratar":
		botao_do_jeito()
	abrir_remedios()


# Cada toque passa para o próximo jeito que o nível de prescrever já abriu.
func botao_do_jeito() -> void:
	var abertos := Habilidades.jeitos_para(Partida.nivel("prescrever"))
	var novo := botao(remedios, textos.jeitos[jeito], func() -> void: jeito = abertos[(abertos.find(jeito) + 1) % abertos.size()])
	novo.pressed.connect(func() -> void: novo.text = textos.jeitos[jeito])


# A história sai de cena para a lista inteira caber na tela. O caderno fica, que é ele que ajuda a escolher.
func abrir_remedios() -> void:
	historia.hide()
	lugar.hide()
	botao(remedios, textos.opcoes.pensar, mostrar_opcoes)
	remedios.show()
	# Repouso e "pensar mais" não custam nada: sempre há um botão ligado.
	for opcao: Button in remedios.get_children():
		if not opcao.disabled:
			opcao.grab_focus()
			break


# --- Feridas, pedidos e pechincha ---------------------------------------------

func mostrar_ferida() -> void:
	var t: Dictionary = casos.ferida
	var chance := Partida.chance_da_ferida(paciente.doenca, passos, vez.fase)
	var faltam := Casos.PASSOS_POSSIVEIS - passos.size()
	var linhas: Array[String] = [t.caderno.format({"faltam": faltam, "chance": chance})]
	if passos:
		linhas.append(t.feitos.format({"passos": ", ".join(passos.map(func(passo: String) -> String: return t.passos[passo].nome.get_slice(",", 0).to_lower()))}))
	if "costurar" in passos and not "limpar" in passos.slice(0, passos.find("costurar")):
		linhas.append(t.suja)
	linhas.append(t.treino)
	caderno.text = "\n".join(linhas)
	remedios.hide()
	historia.show()
	lugar.show()
	perguntas.show()
	opcoes.show()
	esvaziar(perguntas)
	if faltam > 0:
		for passo: String in Casos.ficha_da(paciente.doenca).passos:
			if not passo in passos:
				var novo := botao(perguntas, t.passos[passo].nome, cuidar.bind(passo))
				novo.disabled = passo == "gole" and not Partida.tem_tonico()
				prender(novo, passo in Casos.PASSOS_DA_MALETA)
	botao_de_buscar(perguntas)
	%Tratar.text = t.terminar.format({"chance": chance})
	%Tratar.grab_focus()


func cuidar(passo: String) -> void:
	passos.append(passo)
	if passo == "gole":
		Partida.vender_tonico()  # a garrafa se gasta, e ninguém paga por ela
	if gesto.is_valid():
		gesto.call("cuidar")
	var frase: String = casos.ferida.passos[passo].feito
	historia.text += "\n\n" + frase
	Som.falar("Narrador", frase)
	mostrar_opcoes()


# A sorte só é jogada depois do preço: quem volta para pensar não ganha outra chance.
func fechar_ferida() -> void:
	if regatear(fechar_ferida):
		return
	examinou = true
	escolher("tratar", Partida.operar(paciente.doenca, passos, vez.fase))


# Um pedido que a vila ainda não fez. Depois de todos, começam a se repetir.
func pedido() -> Dictionary:
	var novos: Array = casos.pedidos.filter(func(um: Dictionary) -> bool: return not um.id in Partida.pedidos_feitos)
	if novos.is_empty():
		novos = casos.pedidos
	return novos[int(vez.pedido) % novos.size()]


func mostrar_pedido() -> void:
	caderno.text = ""
	perguntas.hide()
	opcoes.hide()
	esvaziar(remedios)
	var este := pedido()
	for resposta: Dictionary in este.respostas:
		var texto: String = resposta.texto + (Partida.chance_escrita(resposta) if resposta.has("falha") else "")
		var novo := botao(remedios, texto, responder.bind(este.id, resposta))
		novo.disabled = not pode(resposta)
		prender(novo, resposta.has("veneno") or resposta.has("dose") or int(resposta.get("garrafas", 0)) < 0)
	botao_de_buscar(remedios)
	remedios.show()
	for opcao: Button in remedios.get_children():
		if not opcao.disabled:
			opcao.grab_focus()
			break


func pode(resposta: Dictionary) -> bool:
	return Partida.pode_viver(resposta) and (not resposta.has("veneno") or Partida.mala.venenos > 0) and (not resposta.has("dose") or Partida.doses_a_mao() > 0)


func responder(qual: String, resposta: Dictionary) -> void:
	var fez := resposta
	if resposta.has("falha") and not Partida.convencer():
		fez = resposta.falha
	var efeito: Dictionary = Partida.atender_pedido(ficha.id, qual, fez)
	historia.text = fez.fim
	Som.falar("Narrador", fez.fim)
	concluir(efeito)
	registrar("pedido", efeito, "", "%s:%s" % [qual, fez.id])
	recomecar.grab_focus()


# Se a família quer pagar menos, abre a conversa do preço e devolve verdadeiro. "depois" é o que fazer com o trato feito.
func regatear(depois: Callable) -> bool:
	if trato or jeito == "graca" or not Partida.vai_pechinchar(ficha.id):
		return false
	var t: Dictionary = casos.pechincha
	perguntas.hide()
	opcoes.hide()
	esvaziar(remedios)
	historia.text = t.texto.format(ficha)
	for como: String in t.opcoes:
		botao(remedios, t.opcoes[como].format({"chance": Partida.chance_de_convencer()}), func() -> void:
			trato = Partida.pechinchar(ficha.id, como)
			depois.call())
	historia.show()
	remedios.show()
	remedios.get_child(0).grab_focus()
	return true


# --- A escolha -----------------------------------------------------------------

func botao(onde: Container, texto: String, acao: Callable) -> Button:
	var novo: Button = %Admitir.duplicate(0)  # 0: copia a aparência, sem as ligações
	novo.unique_name_in_owner = false
	novo.text = texto
	novo.show()  # o modelo some nos pedidos
	if onde == perguntas:
		novo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # duas colunas iguais: a frase comprida quebra, e não empurra a tela
	novo.size_flags_horizontal = SIZE_EXPAND_FILL
	novo.pressed.connect(acao)
	onde.add_child(novo)
	return novo


func esvaziar(onde: Container) -> void:
	for filho in onde.get_children():
		onde.remove_child(filho)
		filho.queue_free()


func escolher(acao: String, remedio := "", receita := {}) -> void:
	if acao == "tratar" and regatear(escolher.bind(acao, remedio, receita)):
		return
	var doenca: String = paciente.doenca
	if acao == "tratar":
		ficha.fala = textos.fala_da_receita.replace("{receita}", receita.nome) if receita else textos.remedios[remedio].fala
	var efeito: Dictionary = Partida.atender(ficha.id, acao, doenca, remedio, examinou, receita, jeito, minutos(), extra())
	historia.text = (casos.pechincha.fins[trato.fim] + "\n\n" if trato else "") + casos.agora.get(acao, {}).get(tipo, textos.agora[acao]).format(ficha)
	concluir(efeito)
	# Grava antes da cena: fechar o jogo no meio dela não perde a decisão.
	registrar(acao, efeito, doenca, "receita" if receita else remedio)
	if encenar.is_valid():
		hide()
		await encenar.call(CENAS.get(tipo, acao) if acao == "tratar" else acao, ficha)
		show()
	recomecar.grab_focus()


# O que a Partida guarda com o caso, além da doença e do remédio.
func extra() -> Dictionary:
	var tudo := {"tipo": tipo, "fase": vez.fase, "riscadas": vez.riscadas, "paga": Casos.paga(lembra) * trato.get("paga", 1.0)}
	if vez.has("bicho"):
		tudo.bicho = vez.bicho
	if passos:
		tudo.passos = passos
	return tudo


func concluir(efeito: Dictionary) -> void:
	caderno.visible = tipo != "pedido"
	historia.show()
	lugar.show()
	# Só o dinheiro aparece: é o que Bento tem na mão. O resto a vila conta depois.
	# %+d escreve o número sempre com sinal: +12 ou -4.
	resultado.text = "%+d moedas" % efeito.agora
	resultado.visible = efeito.agora != 0
	perguntas.hide()
	opcoes.hide()
	remedios.hide()
	recomecar.show()


func registrar(acao: String, efeito: Dictionary, doenca: String, remedio: String) -> void:
	var erro := ERR_FILE_NOT_FOUND
	if caminho_do_diario != "":
		erro = Diario.gravar(Diario.criar_evento(Partida.dia, ficha.id, acao, efeito, doenca, remedio), caminho_do_diario)
	if erro != OK:
		aviso.text = "Esta decisão não foi gravada em consultas.jsonl (%s)." % error_string(erro)
		aviso.show()


func minutos() -> int:
	var exames := respostas.keys().filter(func(sinal: String) -> bool: return not sinal in Casos.TIPOS[tipo].perguntas).size()
	return Reputacao.minutos(perguntas_feitas + passos.size(), exames)


# As doenças em ordem de chance, com o que já se descobriu.
func texto_do_caderno() -> String:
	var tabela: Dictionary = Casos.TIPOS[tipo]
	var chances: Dictionary = Doencas.chances(respostas, Partida.chove(), tabela.doencas, tabela.sinais, vez.riscadas)
	var ordem := chances.keys()
	# Bêbado, ele não lê os próprios números, e a ordem também não ajuda.
	var zonzo := "bebado" in Partida.estados()
	if zonzo:
		ordem.sort()
	else:
		ordem.sort_custom(func(a: String, b: String) -> bool: return chances[a] > chances[b])
	var linhas: Array[String] = []
	for doenca: String in ordem:
		if doenca in vez.riscadas:
			linhas.append(casos.prontuario.riscadas.format({"doencas": Casos.nome_de(doenca).trim_prefix("um ")}))
			continue
		var nome: String = Casos.nome_de(doenca).trim_prefix("um ")
		linhas.append("??%%  %s" % nome if zonzo else "%d%%  %s" % [roundi(chances[doenca] * 100), nome])
	var restam := Partida.perguntas_para(tipo) - perguntas_feitas
	if vez.fase > 1:
		linhas.append(casos.prontuario.fase.format({"fase": vez.fase, "chance": Casos.chance_de_salvar(vez.fase, Partida.nivel("prescrever"))}))
	if Partida.chove() and tipo == "doente":
		linhas.append("Chuva junta água parada, e com ela vem a maleita.")
	linhas.append(textos.ritmos[Reputacao.ritmo(minutos())].format({"minutos": minutos()}))
	for estado in Partida.estados():
		if asseio.na_consulta.has(estado):
			linhas.append(asseio.na_consulta[estado])
	return "Seu caderno     (perguntas que faltam: %d)\n%s" % [restam, "\n".join(linhas)]
