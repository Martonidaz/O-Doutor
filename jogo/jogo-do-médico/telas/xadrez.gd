extends "res://telas/jogo_de_mesa.gd"
# A tela do xadrez. Você joga com as brancas: toque na peça e depois na casa de destino.

const Xadrez = preload("res://regras/xadrez.gd")
const CLARA := Color("e8d3a4")
const ESCURA := Color("a4683c")

var fundo := 2  # quantos lances o rival olha adiante
var tem_livro := false  # com o livro de xadrez, dá para pedir conselho
var jogo: RefCounted = Xadrez.nova()
var casas: Array[Button] = []
var escolhida := -1
var destinos: Array = []  # os lances da peça escolhida
var ultimo: Array = []
var conselho: Array = []
var pensando := false
var tarefa := -1
var pede: Button


func comecar() -> void:
	var lado := floorf(minf(area.size.x, area.size.y) / 8.0)
	var tabuleiro := GridContainer.new()
	tabuleiro.columns = 8
	tabuleiro.add_theme_constant_override("h_separation", 0)
	tabuleiro.add_theme_constant_override("v_separation", 0)
	area.add_child(tabuleiro)
	for i in 64:
		var nova := casa(Vector2.ONE * lado, desenhar_casa.bind(i), tocar.bind(i))
		casas.append(nova)
		tabuleiro.add_child(nova)
	tabuleiro.position = ((area.size - Vector2.ONE * lado * 8) / 2).floor()
	if tem_livro:
		pede = botao(textos.conselho, aconselhar)
	recado.text = textos.comeca
	contar_pecas()
	casas[52].grab_focus()


func desenhar_casa(i: int) -> void:
	var no := casas[i]
	var tudo := Rect2(Vector2.ZERO, no.size)
	no.draw_rect(tudo, CLARA if (i % 8 + i / 8) % 2 == 0 else ESCURA)
	if i in ultimo:
		no.draw_rect(tudo, Color("e3b23c", 0.45))
	if i in conselho:
		no.draw_rect(tudo, Color("3f7f8f", 0.6))
	if i == escolhida:
		no.draw_rect(tudo, Color("5b8a3a", 0.7))
	if no.is_hovered() and not pensando and not acabou:
		no.draw_rect(tudo, Color(1, 1, 1, 0.15))
	var peca: int = jogo.casas[i]
	if absi(peca) == Xadrez.REI and signi(peca) == jogo.vez and jogo.em_xeque():
		no.draw_rect(tudo, Color(VERMELHO, 0.6))
	if peca != 0:
		figura(no, absi(peca) - 1 + (6 if peca < 0 else 0), tudo.grow(-no.size.x * 0.05))
	if destinos.any(func(lance: Array) -> bool: return lance[1] == i):
		if peca == 0:
			no.draw_circle(no.size / 2, no.size.x * 0.14, Color(TINTA, 0.55))
		else:
			no.draw_arc(no.size / 2, no.size.x * 0.44, 0, TAU, 32, Color(VERMELHO, 0.9), 5.0, true)


func redesenhar() -> void:
	for no in casas:
		no.queue_redraw()


func tocar(i: int) -> void:
	if pensando or acabou or not botoes_de_promover.is_empty():
		return
	conselho = []
	var possiveis := destinos.filter(func(lance: Array) -> bool: return lance[1] == i)
	if possiveis.size() == 1:
		mexer(possiveis[0])
	elif possiveis.size() > 1:
		promover(possiveis)
	elif jogo.casas[i] > 0:
		escolhida = i
		destinos = jogo.lances_de(i)
		recado.text = textos.sem_lance if destinos.is_empty() else textos.sua_vez
	else:
		escolhida = -1
		destinos = []
	redesenhar()


var botoes_de_promover: Array[Button] = []


# O peão chegou ao fim: vira a peça que você quiser.
func promover(opcoes: Array) -> void:
	recado.text = textos.promove
	for lance: Array in opcoes:
		botoes_de_promover.append(botao(textos.pecas[str(int(lance[2]))], func() -> void:
			for no in botoes_de_promover:
				no.queue_free()
			botoes_de_promover.clear()
			mexer(lance)))
	botoes_de_promover[0].grab_focus()


func mexer(lance: Array) -> void:
	aplicar(lance)
	if acabou:
		return
	pensando = true
	if pede:
		pede.disabled = true
	recado.text = textos.pensando.format({"rival": rival})
	# O rival calcula em outro núcleo do processador, para a tela não congelar.
	var resposta := await calcular(fundo, descuido, 0.5)
	pensando = false
	if pede:
		pede.disabled = false
	aplicar(resposta)
	if not acabou:
		recado.text = textos.xeque if jogo.em_xeque() else textos.respondeu.format({"rival": rival, "de": Xadrez.nome_da_casa(resposta[0]), "para": Xadrez.nome_da_casa(resposta[1])})


# "demora" é o mínimo de segundos: uma resposta na hora parece máquina.
func calcular(quanto: int, erro: float, demora: float) -> Array:
	var posicao: RefCounted = jogo.copia()
	posicao.vistas = jogo.vistas.duplicate()
	var guardado := []
	tarefa = WorkerThreadPool.add_task(func() -> void: guardado.append(posicao.pensar(quanto, erro, dado)))
	await esperar(demora)
	while not WorkerThreadPool.is_task_completed(tarefa):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(tarefa)
	tarefa = -1
	return guardado[0]


func aplicar(lance: Array) -> void:
	jogo.jogar(lance)
	ultimo = [lance[0], lance[1]]
	escolhida = -1
	destinos = []
	Som.tocar("madeira", null, 1.5, -6.0)
	contar_pecas()
	redesenhar()
	match jogo.fim():
		"mate":
			# Quem está na vez não tem saída: se são as pretas, você ganhou.
			encerrar(1 if jogo.vez == -1 else -1, (textos.ganhou if jogo.vez == -1 else textos.perdeu).format({"rival": rival}))
		"empate":
			encerrar(0, textos.empatou)


func contar_pecas() -> void:
	var saldo := 0
	for peca: int in jogo.casas:
		saldo += signi(peca) * Xadrez.VALOR[absi(peca)] / 100
	placar.text = textos.placar.format({"rival": rival, "saldo": "%+d" % saldo})


func aconselhar() -> void:
	if pensando or acabou:
		return
	pensando = true
	recado.text = textos.folheando
	conselho = (await calcular(2, 0.0, 0.3)).slice(0, 2)
	pensando = false
	escolhida = -1
	destinos = []
	recado.text = textos.aconselhou.format({"de": Xadrez.nome_da_casa(conselho[0]), "para": Xadrez.nome_da_casa(conselho[1])})
	redesenhar()


func fechar() -> void:
	if not acabou and pensando:
		return  # espera a conta acabar: ela está em outro núcleo
	super()


func _exit_tree() -> void:
	if tarefa >= 0:
		WorkerThreadPool.wait_for_task_completion(tarefa)
