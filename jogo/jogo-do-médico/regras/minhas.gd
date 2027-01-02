extends RefCounted
# A música que o jogador trouxe: a letra com hora marcada, as batidas achadas na gravação e a resposta de quem toca.
# Só contas, para dar para testar sem abrir o jogo. Quem mexe em arquivo é som/minhas.gd, e quem conversa é vila/pedidos.gd.

const POR_SEGUNDO := 50  # quantas medidas de força por segundo de gravação
const BPM := Vector2(60.0, 180.0)  # entre estes andamentos se procura a batida
const BPM_COMUM := 105.0  # na dúvida entre um andamento e o dobro dele, ganha o mais perto deste
const FIRMEZA := 100.0  # quanto custa uma batida fora do passo: alto demais não segue quem acelera

# A soma que decide a resposta, do melhor para o pior.
const GOSTA := 22
const TANTO_FAZ := 2
const COBRA := -25
const SORTE := 10  # o humor do dia soma ou tira até isto


# --- A letra -----------------------------------------------------------------

# Um .lrc traz a hora de cada verso: "[01:12.50] Olha o xote". Um texto comum traz só os versos, e "tempos" volta vazio.
static func ler_letra(texto: String) -> Dictionary:
	var hora := RegEx.create_from_string("\\[(\\d+):(\\d+(?:[.:]\\d+)?)\\]")
	var de_palavra := RegEx.create_from_string("<\\d+:\\d+(?:[.:]\\d+)?>")
	var ficha := RegEx.create_from_string("^\\[[^\\d\\]][^\\]]*\\]$")  # "[ar:Fulano]", "[Refrão]": não se canta
	var adianta := 0.0
	var achado := RegEx.create_from_string("(?i)\\[offset:\\s*([+-]?\\d+)\\s*\\]").search(texto)
	if achado:
		adianta = achado.get_string(1).to_int() / 1000.0  # o número diz quantos milésimos antes a letra aparece
	var com_hora: Array[Array] = []
	var soltas: Array[String] = []
	for linha: String in texto.replace("\r", "\n").split("\n"):
		linha = linha.strip_edges()
		if ficha.search(linha):
			continue
		var horas := hora.search_all(linha)
		var verso := de_palavra.sub(hora.sub(linha, "", true), "", true).strip_edges()
		for uma in horas:  # um refrão pode ter várias horas na mesma linha
			var segundos := uma.get_string(1).to_int() * 60.0 + uma.get_string(2).replace(":", ".").to_float()
			com_hora.append([maxf(segundos - adianta, 0.0), verso])
		if horas.is_empty() and verso != "":
			soltas.append(verso)
	if com_hora.is_empty():
		return {"letra": soltas, "tempos": PackedFloat32Array()}
	com_hora.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var tempos := PackedFloat32Array()
	var letra: Array[String] = []
	for par in com_hora:
		tempos.append(par[0])
		letra.append(par[1])
	return {"letra": letra, "tempos": tempos}


# Sem hora marcada, cada verso ganha um pedaço da música do tamanho dele. É um palpite: o menu deixa acertar.
static func espalhar(letra: Array, duracao: float) -> PackedFloat32Array:
	var tempos := PackedFloat32Array()
	var letras := 0.0
	for verso: String in letra:
		letras += verso.length() + 8.0
	var agora := duracao * 0.08  # a introdução
	for verso: String in letra:
		tempos.append(agora)
		agora += duracao * 0.87 * (verso.length() + 8.0) / letras
	return tempos


static func escrever_lrc(letra: Array, tempos: PackedFloat32Array) -> String:
	var linhas: Array[String] = []
	for i in mini(letra.size(), tempos.size()):
		var centesimos := roundi(tempos[i] * 100.0)
		linhas.append("[%02d:%02d.%02d]%s" % [centesimos / 6000, centesimos / 100 % 60, centesimos % 100, letra[i]])
	return "\n".join(linhas) + "\n"


# --- A batida ----------------------------------------------------------------

# "ataques" diz quanto o som cresceu em cada instante: a zabumba e a palma são saltos. Devolve a hora de cada batida,
# em segundos, ou uma lista vazia se a música não tem pulso. O método é o de Daniel Ellis (2007): cada instante guarda a
# melhor soma de saltos até ele, perdendo pontos quando o passo foge do andamento. No fim, volta-se pelo melhor caminho.
static func achar_batidas(ataques: PackedFloat32Array) -> PackedFloat32Array:
	var quantos := ataques.size()
	var nada := PackedFloat32Array()
	if quantos < POR_SEGUNDO * 4:
		return nada
	var media := 0.0
	for a in ataques:
		media += a / quantos
	var desvio := 0.0
	for a in ataques:
		desvio += (a - media) * (a - media) / quantos
	desvio = sqrt(desvio)
	if desvio < 0.001:
		return nada
	var forte := PackedFloat32Array()
	forte.resize(quantos)
	for i in quantos:
		forte[i] = (ataques[i] - media) / desvio
	var passo := achar_passo(forte)
	# O preço de cada distância possível entre duas batidas: zero no passo certo.
	var de := roundi(passo / 2.0)
	var ate := roundi(passo * 2.0)
	var preco := PackedFloat32Array()
	for d in range(de, ate + 1):
		preco.append(FIRMEZA * pow(log(d / passo), 2.0))
	var soma := PackedFloat32Array()
	var veio := PackedInt32Array()
	soma.resize(quantos)
	veio.resize(quantos)
	for i in quantos:
		var melhor := 0.0
		var qual := -1
		for d in range(de, mini(ate, i) + 1):
			var nota := soma[i - d] - preco[d - de]
			if nota > melhor:
				melhor = nota
				qual = i - d
		soma[i] = forte[i] + melhor
		veio[i] = qual
	var fim := quantos - 1
	for i in range(maxi(0, quantos - ate), quantos):
		if soma[i] > soma[fim]:
			fim = i
	var batidas := PackedFloat32Array()
	while fim >= 0:
		batidas.append(fim / float(POR_SEGUNDO))
		fim = veio[fim]
	batidas.reverse()
	return batidas if batidas.size() > 3 else nada


# De quantos em quantos instantes a música se repete. Compara a gravação com ela mesma atrasada: no atraso certo,
# zabumba cai em cima de zabumba e a soma dos produtos é a maior.
static func achar_passo(forte: PackedFloat32Array) -> float:
	var de := floori(60.0 * POR_SEGUNDO / BPM.y)
	var ate := ceili(60.0 * POR_SEGUNDO / BPM.x)
	var iguais := PackedFloat32Array()
	iguais.resize(ate * 2 + 2)
	var usa := mini(forte.size(), POR_SEGUNDO * 90)  # um minuto e meio já basta
	for atraso in range(de - 1, iguais.size()):
		var soma := 0.0
		for i in range(atraso, usa):
			soma += forte[i] * forte[i - atraso]
		iguais[atraso] = soma
	var melhor := de
	var maior := -INF
	for atraso in range(de, ate + 1):
		var oitavas := log(60.0 * POR_SEGUNDO / atraso / BPM_COMUM) / log(2.0)
		var nota := (iguais[atraso] + 0.5 * iguais[atraso * 2]) * exp(-0.5 * oitavas * oitavas)
		if nota > maior:
			maior = nota
			melhor = atraso
	# O passo certo quase nunca é um número inteiro de instantes: a parábola pelos três vizinhos diz onde está o pico.
	var antes := iguais[melhor - 1]
	var depois := iguais[melhor + 1]
	var curva := antes - 2.0 * iguais[melhor] + depois
	return melhor + (clampf(0.5 * (antes - depois) / curva, -0.5, 0.5) if curva < 0.0 else 0.0)


static func andamento(batidas: PackedFloat32Array) -> float:
	if batidas.size() < 2:
		return 100.0
	return 60.0 * (batidas.size() - 1) / (batidas[-1] - batidas[0])


# --- A resposta de quem toca -------------------------------------------------

# A afinidade pesa inteira, porque é com a pessoa. A fama e a honra são só o que se ouviu dizer.
static func acolhida(afinidade: int, fama: int, honra: int, sorte: int) -> int:
	return afinidade + roundi((fama - 50) / 2.0) + roundi(honra / 8.0) + sorte


# O humor de cada um é o mesmo o dia inteiro: pedir de novo não muda a sorte.
static func sorte(quem: String, dia: int) -> int:
	return absi(hash("pedido %s %d" % [quem, dia])) % (SORTE * 2 + 1) - SORTE


static func resposta(soma: int, inimigo := false) -> String:
	if inimigo or soma < COBRA:
		return "recusa"
	return "gosta" if soma >= GOSTA else "tanto_faz" if soma >= TANTO_FAZ else "cobra"


# De 2 a 6: quanto menos a pessoa vai com a sua cara, mais caro.
static func preco(soma: int) -> int:
	return clampi(2 + (TANTO_FAZ - soma) / 6, 2, 6)
