extends RefCounted
# As regras do xadrez e um adversário que calcula. Só números: quem desenha é telas/xadrez.gd.
#
# O tabuleiro é uma lista de 64 casas. A casa 0 é a8, no alto à esquerda, e a 63 é h1.
# Cada peça é um número: 1 peão, 2 cavalo, 3 bispo, 4 torre, 5 dama, 6 rei.
# As brancas são positivas e as pretas são negativas: -5 é a dama preta. Vazio é 0.

const PEAO := 1
const CAVALO := 2
const BISPO := 3
const TORRE := 4
const DAMA := 5
const REI := 6
const FUNDO: Array[int] = [TORRE, CAVALO, BISPO, DAMA, REI, BISPO, CAVALO, TORRE]
# Quanto vale cada peça, em centésimos de peão. O rei não tem preço: perdê-lo é perder.
const VALOR: Array[int] = [0, 100, 320, 330, 500, 900, 0]
const MATE := 100000
const RETAS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const DIAGONAIS: Array[Vector2i] = [Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]
const EM_L: Array[Vector2i] = [Vector2i(1, 2), Vector2i(2, 1), Vector2i(-1, 2), Vector2i(-2, 1), Vector2i(1, -2), Vector2i(2, -1), Vector2i(-1, -2), Vector2i(-2, -1)]
const CALMA_DEMAIS := 100  # 50 lances de cada um sem captura nem peão dão empate

var casas := PackedInt32Array()
var vez := 1  # 1 são as brancas, -1 as pretas
var roques := 15  # quatro interruptores: 1 e 2 das brancas (lado do rei, da dama), 4 e 8 das pretas
var passagem := -1  # a casa que um peão acabou de pular, onde ele pode ser tomado
var calma := 0  # meio-lances sem captura nem peão
var vistas := {}  # quantas vezes cada posição já apareceu


static func nova() -> RefCounted:
	var jogo: RefCounted = new()
	jogo.casas.resize(64)
	for x in 8:
		jogo.casas[x] = -FUNDO[x]
		jogo.casas[8 + x] = -PEAO
		jogo.casas[48 + x] = PEAO
		jogo.casas[56 + x] = FUNDO[x]
	jogo.vistas[jogo.assinatura()] = 1
	return jogo


# Lê a notação FEN, a mesma dos livros e dos programas de xadrez. Serve aos testes.
static func de_texto(fen: String) -> RefCounted:
	var jogo: RefCounted = new()
	jogo.casas.resize(64)
	var partes := fen.split(" ")
	var casa := 0
	for letra in partes[0]:
		if letra == "/":
			continue
		if letra.is_valid_int():
			casa += int(letra)
			continue
		var peca := " pnbrqk".find(letra.to_lower())
		jogo.casas[casa] = peca if letra == letra.to_upper() else -peca
		casa += 1
	jogo.vez = 1 if partes[1] == "w" else -1
	jogo.roques = 0
	for i in 4:
		if "KQkq"[i] in partes[2]:
			jogo.roques |= 1 << i
	if partes[3] != "-":
		jogo.passagem = "abcdefgh".find(partes[3][0]) + 8 * (8 - int(partes[3][1]))
	jogo.vistas[jogo.assinatura()] = 1
	return jogo


func copia() -> RefCounted:
	var outra: RefCounted = get_script().new()
	outra.casas = casas.duplicate()
	outra.vez = vez
	outra.roques = roques
	outra.passagem = passagem
	outra.calma = calma
	return outra


# Duas posições são a mesma quando as peças, a vez e os direitos são os mesmos.
func assinatura() -> int:
	return hash([casas, vez, roques, passagem])


# --- Os lances ---------------------------------------------------------------

# Um lance é [de, para, promove]. "promove" é a peça em que o peão se transforma, ou 0.
# Primeiro vêm todos os movimentos; depois saem os que deixam o próprio rei em xeque.
func lances() -> Array:
	return movimentos().filter(func(lance: Array) -> bool:
		var depois := copia()
		depois.mover(lance)
		return not depois.atacada(depois.onde_esta_o_rei(vez), -vez))


func lances_de(casa: int) -> Array:
	return lances().filter(func(lance: Array) -> bool: return lance[0] == casa)


func movimentos(so_capturas := false) -> Array:
	var lista := []
	for casa in 64:
		var peca := casas[casa] * vez
		if peca <= 0:
			continue
		match peca:
			PEAO:
				do_peao(casa, lista, so_capturas)
			CAVALO:
				andar(casa, EM_L, 1, lista, so_capturas)
			BISPO:
				andar(casa, DIAGONAIS, 7, lista, so_capturas)
			TORRE:
				andar(casa, RETAS, 7, lista, so_capturas)
			DAMA:
				andar(casa, RETAS, 7, lista, so_capturas)
				andar(casa, DIAGONAIS, 7, lista, so_capturas)
			REI:
				andar(casa, RETAS, 1, lista, so_capturas)
				andar(casa, DIAGONAIS, 1, lista, so_capturas)
				if not so_capturas:
					rocar(casa, lista)
	return lista


# Anda em cada direção até bater em algo: na borda, numa peça sua ou numa do outro, que é tomada.
func andar(casa: int, direcoes: Array[Vector2i], alcance: int, lista: Array, so_capturas: bool) -> void:
	for direcao in direcoes:
		var x := casa % 8
		var y := casa / 8
		for passo in alcance:
			x += direcao.x
			y += direcao.y
			if x < 0 or x > 7 or y < 0 or y > 7:
				break
			var alvo := casas[y * 8 + x] * vez
			if alvo > 0:
				break
			if alvo < 0 or not so_capturas:
				lista.append([casa, y * 8 + x, 0])
			if alvo < 0:
				break


func do_peao(casa: int, lista: Array, so_capturas: bool) -> void:
	var frente := casa - 8 * vez  # as brancas sobem no tabuleiro, e subir é diminuir o número
	var x := casa % 8
	if casas[frente] == 0 and (not so_capturas or frente / 8 in [0, 7]):
		avancar(casa, frente, lista)
		var saida := 6 if vez == 1 else 1
		if casa / 8 == saida and casas[frente - 8 * vez] == 0 and not so_capturas:
			lista.append([casa, frente - 8 * vez, 0])
	for lado: int in [-1, 1]:
		if x + lado < 0 or x + lado > 7:
			continue
		var alvo := frente + lado
		if casas[alvo] * vez < 0 or alvo == passagem:
			avancar(casa, alvo, lista)


# Na última fileira o peão vira outra peça, e cada escolha é um lance.
func avancar(de: int, para: int, lista: Array) -> void:
	if para / 8 in [0, 7]:
		for peca: int in [DAMA, TORRE, BISPO, CAVALO]:
			lista.append([de, para, peca])
	else:
		lista.append([de, para, 0])


# O rei anda duas casas e a torre pula por cima. Ele não pode sair de um xeque nem passar por um.
func rocar(casa: int, lista: Array) -> void:
	var direitos := roques if vez == 1 else roques >> 2
	if direitos & 3 == 0 or casa != (60 if vez == 1 else 4) or atacada(casa, -vez):
		return
	if direitos & 1 and casas[casa + 1] == 0 and casas[casa + 2] == 0 and not atacada(casa + 1, -vez):
		lista.append([casa, casa + 2, 0])
	if direitos & 2 and casas[casa - 1] == 0 and casas[casa - 2] == 0 and casas[casa - 3] == 0 and not atacada(casa - 1, -vez):
		lista.append([casa, casa - 2, 0])


# Alguma peça da cor "quem" pode chegar a esta casa? A conta sai da casa para fora, como se
# ela atirasse em todas as direções: se um cavalo dali alcança um cavalo de lá, ele a ataca.
func atacada(casa: int, quem: int) -> bool:
	var x := casa % 8
	var y := casa / 8
	for salto in EM_L:
		if em(x + salto.x, y + salto.y) == CAVALO * quem:
			return true
	for lado: int in [-1, 1]:
		if em(x + lado, y + quem) == PEAO * quem:
			return true
	for reto: bool in [true, false]:
		for direcao: Vector2i in RETAS if reto else DIAGONAIS:
			for passo in range(1, 8):
				var achou := em(x + direcao.x * passo, y + direcao.y * passo) * quem
				if achou == 0:
					continue
				if achou == DAMA or achou == (TORRE if reto else BISPO) or achou == REI and passo == 1:
					return true
				break
	return false


# Fora do tabuleiro devolve 99, que não é peça de ninguém e faz a busca parar.
func em(x: int, y: int) -> int:
	return casas[y * 8 + x] if x >= 0 and x < 8 and y >= 0 and y < 8 else 99


func onde_esta_o_rei(cor: int) -> int:
	return casas.find(REI * cor)


func em_xeque() -> bool:
	return atacada(onde_esta_o_rei(vez), -vez)


# Muda as peças de lugar, sem perguntar se pode.
func mover(lance: Array) -> void:
	var de: int = lance[0]
	var para: int = lance[1]
	var peca := casas[de]
	var tipo := absi(peca)
	calma = 0 if tipo == PEAO or casas[para] != 0 else calma + 1
	if tipo == PEAO and para == passagem:
		casas[para + 8 * vez] = 0  # o peão tomado de passagem está ao lado, e não na casa de chegada
	passagem = (de + para) / 2 if tipo == PEAO and absi(de - para) == 16 else -1
	if tipo == REI and absi(de - para) == 2:
		var canto := para + 1 if para > de else para - 2
		casas[(de + para) / 2] = casas[canto]
		casas[canto] = 0
	casas[para] = int(lance[2]) * vez if lance[2] else peca
	casas[de] = 0
	# Quem mexe o rei ou a torre, ou perde a torre, perde o direito de rocar daquele lado.
	for canto: Array in [[63, 1], [56, 2], [7, 4], [0, 8], [60, 3], [4, 12]]:
		if de == canto[0] or para == canto[0]:
			roques &= ~int(canto[1])
	vez = -vez


# O lance de verdade: move e anota a posição, para contar as repetições.
func jogar(lance: Array) -> void:
	mover(lance)
	var aqui := assinatura()
	vistas[aqui] = vistas.get(aqui, 0) + 1


# "" enquanto há jogo. Depois "mate" (perde quem está na vez) ou "empate".
func fim() -> String:
	if lances().is_empty():
		return "mate" if em_xeque() else "empate"
	if calma >= CALMA_DEMAIS or vistas.get(assinatura(), 0) >= 3 or faltam_pecas():
		return "empate"
	return ""


# Só com os reis, ou com um cavalo ou bispo a mais, ninguém consegue dar mate.
func faltam_pecas() -> bool:
	var miudas := 0
	for peca in casas:
		match absi(peca):
			PEAO, TORRE, DAMA:
				return false
			CAVALO, BISPO:
				miudas += 1
	return miudas <= 1


# --- O adversário ------------------------------------------------------------

# Quanto a posição vale para quem está na vez: as peças, mais um pouco por estar no meio.
func avaliar() -> int:
	var soma := 0
	for casa in 64:
		var peca := casas[casa]
		if peca == 0:
			continue
		var tipo := absi(peca)
		var cor := signi(peca)
		var x := casa % 8
		var y := casa / 8
		var subiu := 6 - y if cor == 1 else y - 1  # quantas fileiras o peão já andou
		var centro := 6 - absi(2 * x - 7) / 2 - absi(2 * y - 7) / 2  # de 0, no canto, a 6, no meio
		var lugar := 0
		match tipo:
			PEAO:
				lugar = subiu * subiu * 2 + (12 if x in [3, 4] and subiu >= 2 else 0)
			CAVALO:
				lugar = centro * 8 - 24
			BISPO:
				lugar = centro * 4 - 8
			DAMA:
				lugar = centro
			REI:
				lugar = -centro * 8  # no começo e no meio do jogo, o rei se esconde
		soma += cor * (VALOR[tipo] + lugar)
	return soma * vez


# Escolhe um lance. "fundo" é quantos meio-lances ele olha adiante. "descuido" é a chance, de 0 a 1,
# de jogar sem pensar. "prazo" é em milésimos de segundo: quando acaba, vale o melhor até ali.
func pensar(fundo: int, descuido: float, dado: RandomNumberGenerator, prazo := 2500) -> Array:
	var opcoes := lances()
	if opcoes.is_empty():
		return []
	if dado.randf() < descuido:
		return opcoes[dado.randi() % opcoes.size()]
	limite = Time.get_ticks_msec() + prazo
	var melhor: Array = opcoes[0]
	# Olha 1 lance adiante, depois 2, depois 3. Assim sempre há uma resposta pronta se o tempo acabar.
	for nivel in range(1, fundo + 1):
		ordenar(opcoes)
		opcoes.erase(melhor)
		opcoes.push_front(melhor)
		var maior := -MATE * 2
		var candidato := melhor
		for lance: Array in opcoes:
			var depois := copia()
			depois.limite = limite
			depois.mover(lance)
			# A posição repetida vale zero: quem está ganhando foge dela, e quem perde a procura.
			var nota: int = 0 if vistas.get(depois.assinatura(), 0) >= 2 else -depois.procurar(nivel - 1, -MATE * 2, -maior)
			if Time.get_ticks_msec() > limite:
				return melhor
			if nota > maior:
				maior = nota
				candidato = lance
		melhor = candidato
	return melhor


var limite := 0


# Negamax com poda alfa-beta. O que é bom para mim é ruim para você, então basta trocar o sinal.
# Se um lance já é pior para o outro do que algo que ele pode evitar, o resto nem é olhado.
func procurar(fundo: int, alfa: int, beta: int) -> int:
	if Time.get_ticks_msec() > limite:
		return 0
	var rei := onde_esta_o_rei(vez)
	if fundo <= 0:
		if not atacada(rei, -vez):
			return acalmar(alfa, beta, 4)
		fundo = 1  # em xeque a conta não para: pode ser mate
	var opcoes := movimentos()
	ordenar(opcoes)
	var algum := false
	for lance: Array in opcoes:
		var depois := copia()
		depois.limite = limite
		depois.mover(lance)
		if depois.atacada(depois.onde_esta_o_rei(vez), -vez):
			continue
		algum = true
		var nota: int = -depois.procurar(fundo - 1, -beta, -alfa)
		if nota >= beta:
			return beta
		alfa = maxi(alfa, nota)
	if not algum:
		return -MATE - fundo if atacada(rei, -vez) else 0  # o mate mais próximo vale mais
	return alfa


# No fim da conta, segue só as capturas. Sem isto, ele tomaria um peão com a dama sem ver a resposta.
func acalmar(alfa: int, beta: int, fundo: int) -> int:
	var parado := avaliar()
	if parado >= beta or fundo == 0:
		return mini(parado, beta) if parado >= beta else maxi(alfa, parado)
	alfa = maxi(alfa, parado)
	var capturas := movimentos(true)
	ordenar(capturas)
	for lance: Array in capturas:
		if absi(casas[lance[1]]) == REI:
			return beta  # o lance anterior deixou o rei exposto: não valia
		var depois := copia()
		depois.mover(lance)
		var nota: int = -depois.acalmar(-beta, -alfa, fundo - 1)
		if nota >= beta:
			return beta
		alfa = maxi(alfa, nota)
	return alfa


# Primeiro as capturas de peça cara por peça barata. Quanto melhor a ordem, mais a poda corta.
func ordenar(lista: Array) -> void:
	var notas := {}
	for lance: Array in lista:
		var tomada := VALOR[absi(casas[lance[1]])]
		notas[lance] = (10 * tomada - VALOR[absi(casas[lance[0]])] + 1000 if tomada else 0) + VALOR[lance[2]]
	lista.sort_custom(func(a: Array, b: Array) -> bool: return notas[a] > notas[b])


# --- Palavras ----------------------------------------------------------------

static func nome_da_casa(casa: int) -> String:
	return "abcdefgh"[casa % 8] + str(8 - casa / 8)
