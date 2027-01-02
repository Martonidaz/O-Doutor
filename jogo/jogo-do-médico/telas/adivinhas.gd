extends "res://telas/jogo_de_mesa.gd"
# As adivinhas de Dona Merência: três perguntas, quatro respostas cada, e a explicação depois.
# Umas são do povo, e a graça é a imagem. Outras são de conta, e a graça é desconfiar da primeira resposta.

const Regras = preload("res://regras/passatempos.gd")
const ALTO_DA_RESPOSTA := 62.0

var saem: Array[int] = []
var certas := 0
var qual := 0
var respondeu := false
var folha := VBoxContainer.new()
var pergunta: Label


func comecar() -> void:
	var ja_foram: Array = Partida.andancas.adivinhas
	saem = Regras.sortear(textos.perguntas.size(), ja_foram, dado)
	if ja_foram.size() + Regras.PERGUNTAS > textos.perguntas.size():
		ja_foram.clear()
	var fundo := PanelContainer.new()
	fundo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	area.add_child(fundo)
	folha.add_theme_constant_override("separation", 14)
	folha.alignment = BoxContainer.ALIGNMENT_CENTER
	fundo.add_child(folha)
	recado.text = textos.comeca
	perguntar()


func contar() -> void:
	placar.text = textos.placar.format({"qual": mini(qual + 1, saem.size()), "quantas": saem.size(), "certas": certas})


func perguntar() -> void:
	respondeu = false
	for no in folha.get_children():
		folha.remove_child(no)
		no.queue_free()
	for no in botoes.get_children():
		no.queue_free()
	var esta: Dictionary = textos.perguntas[saem[qual]]
	pergunta = rotulo(esta.pergunta, 24)
	folha.add_child(pergunta)
	Som.falar(rival, esta.pergunta)
	# A certa vem sempre em primeiro no arquivo, e aqui se embaralha.
	var ordem: Array = range(esta.respostas.size())
	for i in range(ordem.size() - 1, 0, -1):
		var j := dado.randi_range(0, i)
		var guardado: int = ordem[i]
		ordem[i] = ordem[j]
		ordem[j] = guardado
	for i: int in ordem:
		var opcao := Button.new()
		opcao.text = esta.respostas[i]
		opcao.custom_minimum_size.y = ALTO_DA_RESPOSTA
		opcao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		opcao.set_meta("certa", i == 0)
		opcao.pressed.connect(responder.bind(opcao))
		folha.add_child(opcao)
	folha.get_child(1).grab_focus()
	contar()


func responder(opcao: Button) -> void:
	if respondeu:
		return
	respondeu = true
	var esta: Dictionary = textos.perguntas[saem[qual]]
	Partida.andancas.adivinhas.append(saem[qual])
	var acertou: bool = opcao.get_meta("certa")
	certas += int(acertou)
	for outra in folha.get_children():
		if outra is Button:
			outra.disabled = true
			if outra.get_meta("certa"):
				outra.modulate = Color("9fe08a")
			elif outra == opcao:
				outra.modulate = Color("ff9a8a")
	pergunta.text = esta.explica
	recado.text = textos.certa if acertou else textos.errada
	Som.calar()
	Som.tocar("moeda" if acertou else "madeira")
	qual += 1
	contar()
	if qual < saem.size():
		botao(textos.proxima, perguntar).grab_focus()
	else:
		botao(textos.acabar, acabar).grab_focus()


# Duas de três ganham: quem chuta acerta uma em cada quatro, e só passa em 16 de cada 100 vezes.
func acabar() -> void:
	var como := 1 if certas >= 2 else -1
	encerrar(como, (textos.ganhou if como > 0 else textos.perdeu).format({"certas": certas}))
