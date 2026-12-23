extends Control
# A tela: mostra os textos, espera a escolha e chama as regras e o diário.

const Consulta = preload("res://regras/consulta.gd")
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
var ficha: Dictionary  # quem é o paciente: nome, parente e chegada
var paciente: Dictionary
var examinou := false

@onready var titulo: Label = %Titulo
@onready var lugar: Label = %Lugar
@onready var historia: Label = %Historia
@onready var caderno: Label = %Caderno
@onready var opcoes: VBoxContainer = %Opcoes
@onready var resultado: Label = %Resultado
@onready var aviso: Label = %Aviso
@onready var recomecar: Button = %Recomecar


func _ready() -> void:
	textos = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO_DE_TEXTOS))
	titulo.text = textos.titulo
	lugar.text = textos.lugar.format({"dia": Partida.dia})
	ficha = textos.pacientes[Partida.numero_do_paciente() % textos.pacientes.size()]
	%Examinar.text = textos.opcoes.examinar
	%Examinar.pressed.connect(examinar)
	%Tratar.text = textos.opcoes.tratar
	%Admitir.text = textos.opcoes.admitir
	%Tonico.text = textos.opcoes.tonico
	%Tratar.pressed.connect(escolher.bind("tratar"))
	%Admitir.pressed.connect(escolher.bind("admitir"))
	%Tonico.pressed.connect(escolher.bind("tonico"))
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
	paciente = Consulta.sortear_paciente(dado)
	var resposta: String = textos.com_calafrio if paciente.calafrio else textos.sem_calafrio
	historia.text = "\n\n".join([ficha.chegada, resposta, textos.pergunta.format(ficha)])
	caderno.text = texto_do_caderno(paciente.calafrio)
	examinou = false
	%Examinar.visible = Partida.nivel("medicina") >= 2
	opcoes.show()
	resultado.hide()
	aviso.hide()
	recomecar.hide()
	%Tratar.grab_focus()


# Apalpar o baço dá uma segunda pista. O que fazer com ela é escolha do jogador.
func examinar() -> void:
	examinou = true
	%Examinar.hide()
	caderno.text = texto_do_exame(paciente.calafrio, paciente.baco)
	%Tratar.grab_focus()


func escolher(acao: String) -> void:
	var efeito: Dictionary = Consulta.resolver(acao, paciente.doente, Partida.nivel("plantas"))
	# Só o dinheiro aparece: é o que Bento tem na mão. O resto a vila conta depois.
	var moedas: int = Partida.efeito_agora(acao).dinheiro
	Partida.atender(ficha.id, acao, paciente.doente, examinou)
	historia.text = textos.agora[acao].format(ficha)
	# %+d escreve o número sempre com sinal: +12 ou -4.
	resultado.text = "%+d moedas" % moedas
	resultado.visible = moedas != 0
	opcoes.hide()
	recomecar.show()
	# Grava antes da cena: fechar o jogo no meio dela não perde a decisão.
	registrar(acao, efeito)
	if encenar.is_valid():
		hide()
		await encenar.call(acao)
		show()
	recomecar.grab_focus()


func registrar(acao: String, efeito: Dictionary) -> void:
	var erro := ERR_FILE_NOT_FOUND
	if caminho_do_diario != "":
		erro = Diario.gravar(Diario.criar_evento(Partida.dia, ficha.id, acao, efeito), caminho_do_diario)
	if erro != OK:
		aviso.text = "Esta decisão não foi gravada em consultas.jsonl (%s)." % error_string(erro)
		aviso.show()


# Bayes contado em pessoas: imagina 100 febris e separa quem tem a mesma pista.
func texto_do_caderno(tem_calafrio: bool) -> String:
	var doentes := Consulta.CHANCE_INICIAL * 100
	var outros := 100 - doentes
	var parte_doente := Consulta.CALAFRIO_SE_DOENTE
	var parte_outra := Consulta.CALAFRIO_SE_OUTRA_FEBRE
	if not tem_calafrio:
		parte_doente = 1 - parte_doente
		parte_outra = 1 - parte_outra
	var a := roundi(doentes * parte_doente)
	var b := roundi(outros * parte_outra)
	var pista := "com esse calafrio" if tem_calafrio else "sem calafrio"
	return "Seu caderno\nDe cada 100 febris da vila, %d têm maleita.\nEntre os febris %s: %d com maleita e %d com outra febre.\nChance de maleita: %d em %d, ou %d%%." % [
		roundi(doentes), pista, a, b, a, a + b, roundi(Consulta.chance_de_maleita(tem_calafrio) * 100)]


# Continua a conta de onde ela parou: só entre as pessoas que têm a mesma primeira pista.
func texto_do_exame(tem_calafrio: bool, inchado: bool) -> String:
	var chance := Consulta.chance_de_maleita(tem_calafrio)
	var pista := "inchado" if inchado else "normal"
	var parte_doente := Consulta.BACO_SE_DOENTE if inchado else 1 - Consulta.BACO_SE_DOENTE
	var parte_outra := Consulta.BACO_SE_OUTRA_FEBRE if inchado else 1 - Consulta.BACO_SE_OUTRA_FEBRE
	return "Seu caderno\nVocê apalpa abaixo das costelas: o baço está %s.\nAntes do exame, a chance de maleita era %d%%.\nBaço %s aparece em %d%% de quem tem maleita e em %d%% dos outros.\nChance de maleita agora: %d%%." % [
		pista, roundi(chance * 100), pista, roundi(parte_doente * 100), roundi(parte_outra * 100),
		roundi(Consulta.chance_com_baco(tem_calafrio, inchado) * 100)]
