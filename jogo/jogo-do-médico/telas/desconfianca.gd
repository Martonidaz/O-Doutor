extends RefCounted
# Antes da primeira pergunta: a pessoa que não quer ser atendida por quem joga, e o que o jogador faz com isso.
# E a volta de quem foi embora ontem. As contas estão em regras/preconceito.gd.
# Trabalha em cima de telas/consulta.gd, que chega aqui como "tela".

const Preconceito = preload("res://regras/preconceito.gd")
const ARQUIVO := "res://textos/preconceito.json"

static var textos := {}


static func ler() -> Dictionary:
	if textos.is_empty():
		textos = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO)).consulta
	return textos


# Devolve se a tela ficou ocupada com a desconfiança. Senão, a consulta começa como sempre.
static func abrir(tela: Control) -> bool:
	var t := ler()
	if tela.vez.get("desconfia", false):
		tela.perguntas_feitas = 1  # saiu para buscar a maleta e voltou: continua contando pela metade
	if tela.vez.get("humilde", ""):
		var antes: String = tela.vez.humilde
		# Não é doente que piorou com o remédio, que é o que "volta" quer dizer: ninguém tratou dele ainda.
		tela.vez.merge({"humilde": "", "volta": false, "atitude": "voltou"}, true)
		Preconceito.voltou(Partida, tela.ficha.id, antes)
		comecar(tela, t.volta[antes])
		return false
	var motivo: String = Preconceito.na_consulta(Partida, tela.ficha.id, tela.vez)
	if motivo == "":
		return false
	var falas: Dictionary = t.chega[motivo]
	var lista: Array = falas.get(tela.ficha.id, falas.qualquer)
	contar(tela, lista[Partida.dia % lista.size()])
	tela.caderno.text = t.caderno
	tela.perguntas.hide()
	tela.opcoes.hide()
	tela.esvaziar(tela.remedios)
	for como: String in Preconceito.NO_CONSULTORIO:
		var regra: Dictionary = Preconceito.NO_CONSULTORIO[como]
		var texto: String = t.respostas[motivo][como]
		if regra.has("jeito"):
			texto += "     (%s: %d%%)" % [regra.jeito, Partida.chance_do_jeito(regra.jeito, tela.ficha.id)]
		# A resposta é uma frase inteira: quebra a linha em vez de empurrar a tela.
		tela.botao(tela.remedios, texto, responder.bind(tela, motivo, como)).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tela.remedios.show()
	tela.remedios.get_child(0).grab_focus()
	return true


# A frase nova vai no lugar da chegada: a pessoa não fala das duas coisas ao mesmo tempo.
static func contar(tela: Control, frase: String) -> void:
	tela.historia.text = frase.format(tela.ficha)
	Som.falar_em_fila("Narrador", Som.pedacos(frase, tela.ficha.nome))


# A consulta começa de novo, agora com a pessoa disposta: a frase, o que ela tem, e o que se vê de longe.
static func comecar(tela: Control, frase: String) -> void:
	tela.narrar_chegada(frase)
	tela.ver_de_longe()


static func responder(tela: Control, motivo: String, como: String) -> void:
	var efeito: Dictionary = Preconceito.responder(Partida, tela.ficha.id, motivo, Preconceito.NO_CONSULTORIO, como)
	tela.vez.atitude = como
	var conta: String = ler().fins[como]["sim" if efeito.deu else "nao"]
	if efeito.get("fica", false):
		if efeito.get("desconfia", false):
			tela.vez.desconfia = true
			tela.perguntas_feitas = 1
		comecar(tela, conta)
		tela.mostrar_opcoes()
		return
	contar(tela, conta)
	Preconceito.mandar_embora(Partida, tela.ficha.id, motivo, tela.paciente.doenca, tela.vez)
	tela.concluir({"agora": 0})
	tela.caderno.hide()
	tela.recomecar.text = ler().sair
	tela.recomecar.grab_focus()
