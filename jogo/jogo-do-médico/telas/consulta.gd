extends Control
# A tela: mostra os textos, espera a escolha e chama as regras e o diário.

const Doencas = preload("res://regras/doencas.gd")
const Habilidades = preload("res://regras/habilidades.gd")
const Vida = preload("res://regras/vida.gd")
const Reputacao = preload("res://regras/reputacao.gd")
const Diario = preload("res://registro/diario.gd")
const ARQUIVO_DE_TEXTOS := "res://textos/consulta.json"

# Avisa quem abriu a tela que a consulta acabou.
signal terminou

# A vila liga isto antes de abrir a tela, que então ocupa só o lado direito.
var na_vila := false
# A vila entrega aqui a função que mostra a cena da escolha. Sem ela, vai direto ao texto.
var encenar: Callable
var caminho_do_diario := Diario.caminho_padrao()
var dado := RandomNumberGenerator.new()
var textos: Dictionary
var asseio: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/asseio.json"))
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
	titulo.text = textos.titulo
	%Tratar.text = textos.opcoes.tratar
	%Admitir.text = textos.opcoes.admitir
	%Tratar.pressed.connect(mostrar_remedios)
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
	lugar.text = textos.lugar.format({"dia": Partida.dia})
	paciente = Doencas.sortear(dado, Partida.chove())
	respostas = {}
	perguntas_feitas = 0
	examinou = false
	jeito = "simples"
	historia.text = Vida.chegada(Partida, ficha) + "\n\n" + textos.pergunta.format(ficha)
	Som.falar("Narrador", historia.text)
	ver_de_longe()
	%Tonico.text = textos.opcoes.tonico % Partida.preco_do_tonico() if Partida.tem_tonico() else textos.opcoes.sem_tonico
	%Tonico.disabled = not Partida.tem_tonico()
	if Partida.receitas_prontas():
		%Tonico.text = textos.opcoes.tonico_qual
		%Tonico.disabled = false
	resultado.hide()
	aviso.hide()
	recomecar.hide()
	mostrar_opcoes()


func mostrar_opcoes() -> void:
	caderno.text = texto_do_caderno()
	remedios.hide()
	historia.show()
	lugar.show()
	perguntas.show()
	opcoes.show()
	esvaziar(perguntas)
	var restam := Partida.perguntas_por_consulta() - perguntas_feitas
	if restam > 0:
		for sinal in Doencas.PERGUNTAS:
			if not respostas.has(sinal):
				botao(perguntas, textos.sinais[sinal].pergunta, descobrir.bind(sinal))
	for exame in Partida.exames_disponiveis():
		if not respostas.has(exame):
			botao(perguntas, textos.sinais[exame].pergunta, descobrir.bind(exame))
	%Tratar.grab_focus()


# O olho treinado: sinais que o corpo mostra antes de qualquer pergunta. Não gastam pergunta.
func ver_de_longe() -> void:
	var faltam := Habilidades.sinais_de_vista(Partida.nivel("medicina"))
	for sinal in Doencas.PERGUNTAS:
		if faltam > 0 and paciente.sinais[sinal]:
			faltam -= 1
			respostas[sinal] = true
			historia.text += "\n\n" + textos.a_olho[sinal]


# Uma pergunta ou um exame: a resposta entra na conversa e na conta do caderno.
func descobrir(sinal: String) -> void:
	if sinal in Doencas.PERGUNTAS:
		perguntas_feitas += 1
	else:
		examinou = true
	respostas[sinal] = paciente.sinais[sinal]
	var resposta: String = textos.sinais[sinal]["sim" if respostas[sinal] else "nao"]
	historia.text += "\n\n" + resposta
	# Entre aspas, o paciente responde. Sem aspas, o narrador conta o que o exame mostra.
	Som.falar(ficha.nome if resposta.begins_with("\"") else "Narrador", resposta)
	mostrar_opcoes()


func mostrar_remedios() -> void:
	perguntas.hide()
	opcoes.hide()
	esvaziar(remedios)
	for remedio: String in textos.remedios:
		var custo: int = Partida.custo_do_remedio(remedio)
		var preco := "sem custo"
		if custo > 0:
			preco = "1 moeda" if custo == 1 else "%d moedas" % custo
		if custo > 0 and Partida.mala.doses > 0:
			preco = "usa uma dose caseira"
		var novo := botao(remedios, "%s     (%s)" % [textos.remedios[remedio].nome, preco], escolher.bind("tratar", remedio))
		novo.disabled = not Partida.pode_usar(remedio)
	if Partida.receitas_prontas():
		botao(remedios, textos.opcoes.receitas, mostrar_receitas.bind("tratar"))
	botao_do_jeito()
	abrir_remedios()


# Sem receita própria com garrafa cheia, vende o tônico de sempre. Com ela, pergunta qual.
func vender() -> void:
	if Partida.receitas_prontas():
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
	for receita in Partida.receitas_prontas():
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


func botao(onde: Container, texto: String, acao: Callable) -> Button:
	var novo: Button = %Admitir.duplicate(0)  # 0: copia a aparência, sem as ligações
	novo.unique_name_in_owner = false
	novo.text = texto
	novo.size_flags_horizontal = SIZE_EXPAND_FILL
	novo.pressed.connect(acao)
	onde.add_child(novo)
	return novo


func esvaziar(onde: Container) -> void:
	for filho in onde.get_children():
		onde.remove_child(filho)
		filho.queue_free()


func escolher(acao: String, remedio := "", receita := {}) -> void:
	var doenca: String = paciente.doenca
	if acao == "tratar":
		ficha.fala = textos.fala_da_receita.replace("{receita}", receita.nome) if receita else textos.remedios[remedio].fala
	var efeito: Dictionary = Partida.atender(ficha.id, acao, doenca, remedio, examinou, receita, jeito, minutos())
	historia.text = textos.agora[acao].format(ficha)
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
	# Grava antes da cena: fechar o jogo no meio dela não perde a decisão.
	registrar(acao, efeito, doenca, "receita" if receita else remedio)
	if encenar.is_valid():
		hide()
		await encenar.call(acao, ficha)
		show()
	recomecar.grab_focus()


func registrar(acao: String, efeito: Dictionary, doenca: String, remedio: String) -> void:
	var erro := ERR_FILE_NOT_FOUND
	if caminho_do_diario != "":
		erro = Diario.gravar(Diario.criar_evento(Partida.dia, ficha.id, acao, efeito, doenca, remedio), caminho_do_diario)
	if erro != OK:
		aviso.text = "Esta decisão não foi gravada em consultas.jsonl (%s)." % error_string(erro)
		aviso.show()


func minutos() -> int:
	var exames := respostas.keys().filter(func(sinal: String) -> bool: return not sinal in Doencas.PERGUNTAS).size()
	return Reputacao.minutos(perguntas_feitas, exames)


# As doenças em ordem de chance, com o que já se descobriu.
func texto_do_caderno() -> String:
	var chances: Dictionary = Doencas.chances(respostas, Partida.chove())
	var ordem := chances.keys()
	# Bêbado, ele não lê os próprios números, e a ordem também não ajuda.
	var zonzo := "bebado" in Partida.estados()
	if zonzo:
		ordem.sort()
	else:
		ordem.sort_custom(func(a: String, b: String) -> bool: return chances[a] > chances[b])
	var linhas: Array[String] = []
	for doenca: String in ordem:
		var nome: String = Doencas.DOENCAS[doenca].nome.trim_prefix("um ")
		linhas.append("??%%  %s" % nome if zonzo else "%d%%  %s" % [roundi(chances[doenca] * 100), nome])
	var restam := Partida.perguntas_por_consulta() - perguntas_feitas
	if Partida.chove():
		linhas.append("Chuva junta água parada, e com ela vem a maleita.")
	linhas.append(textos.ritmos[Reputacao.ritmo(minutos())].format({"minutos": minutos()}))
	for estado in Partida.estados():
		if asseio.na_consulta.has(estado):
			linhas.append(asseio.na_consulta[estado])
	return "Seu caderno     (perguntas que faltam: %d)\n%s" % [restam, "\n".join(linhas)]
