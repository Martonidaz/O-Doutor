extends RefCounted
# Os dois protagonistas: ele e ela, irmãos, que chegaram juntos com a mala do doutor Anselmo.
# O jogador escolhe com quem começa e troca quando quer. O dinheiro, a fama e a história são dos dois.
# O corpo é de cada um: a fome, a doença, o banho e a roupa. O coração também.

const Namoro = preload("res://regras/namoro.gd")

const ELE := 0
const ELA := 1
const NOMES: Array[String] = ["Bento", "Teresa"]  # estes dois têm voz gravada
const LETRAS_DO_NOME := 16
# O que cada um leva no próprio corpo. São nomes de variáveis da Partida.
const DO_CORPO: Array[String] = ["vida", "fome", "sede", "folego", "embriaguez", "ressaca", "doente", "cama",
	"asseio", "de_pijama", "aparencia", "chapeu_tirado", "arma", "coracao"]
# Uma letra que não se vê. Dentro de um nome, ela diz: este é o outro, não troque pelo nome de quem joga.
const MARCA := "\u200b"
const DESCANSO := 60  # quanto de vida volta por noite para quem ficou em casa


# Um dicionário só, que vai inteiro para o arquivo da partida.
static func nova(quem := ELE, nomes: Array = NOMES) -> Dictionary:
	return {"agora": quem, "nomes": nomes.duplicate(), "outro": corpo_novo(1 - quem, false)}


# Quem começa a história veste o paletó do doutor. Quem fica veste a própria camisa.
static func corpo_novo(quem: int, de_paleto: bool) -> Dictionary:
	var roupa := {"roupa": "camisa", "chapeu": "sem_chapeu", "barba": "limpo", "pescoco": "sem_pescoco",
		"lembranca": "sem_lembranca", "cabelo": "comprido" if quem == ELA else "curto"}
	if de_paleto:
		roupa.merge({"roupa": "anselmo", "chapeu": "preto"}, true)
	return {"vida": 100, "fome": 20, "sede": 20, "folego": 1.0, "embriaguez": 0.0, "ressaca": false, "doente": "", "cama": 0,
		"asseio": asseio_novo(quem), "de_pijama": false, "aparencia": roupa, "chapeu_tirado": "preto", "arma": "",
		"coracao": Namoro.novo()}


# Ela não faz a barba: o cuidado nem existe na lista dela.
static func asseio_novo(quem: int) -> Dictionary:
	return {"banho": 1, "cabelo": 1} if quem == ELA else {"banho": 1, "barba": 1, "cabelo": 1}


# --- Os nomes ----------------------------------------------------------------

# Tira quebras de linha e chaves, que os textos do jogo usam, e corta o que passa da conta. Vazio é o nome de sempre.
static func limpar_nome(nome: String, quem: int) -> String:
	var limpo := ""
	for letra in nome:
		if letra.unicode_at(0) >= 32 and letra.unicode_at(0) != 127 and letra not in ["{", "}", "|", MARCA]:
			limpo += letra
	limpo = limpo.strip_edges().left(LETRAS_DO_NOME).strip_edges()
	return limpo if limpo != "" else NOMES[quem]


static func nome_de(quem: int, dupla: Dictionary) -> String:
	return dupla.nomes[quem]


# O nome de quem não está na mão do jogador, pronto para entrar num texto.
static func nome_do_outro(dupla: Dictionary) -> String:
	return proteger(dupla.nomes[1 - dupla.agora], dupla.nomes[dupla.agora])


# Quem joga com Teresa lê "Teresa" onde está escrito "Bento". O irmão dela, que é Bento mesmo, precisa da marca.
static func proteger(nome: String, de_quem_joga: String) -> String:
	if de_quem_joga == NOMES[ELE]:
		return nome
	return nome.replace(NOMES[ELE], NOMES[ELE][0] + MARCA + NOMES[ELE].substr(1))


# --- A troca -----------------------------------------------------------------

# Guarda o corpo de quem estava jogando e põe na partida o corpo do outro.
static func trocar(partida: Object) -> void:
	var sai := corpo_de_agora(partida)
	var entra: Dictionary = partida.dupla.outro
	for campo in DO_CORPO:
		partida.set(campo, entra[campo])
	if partida.arma != "" and not partida.arma in partida.armas():
		partida.arma = ""  # a arma era dos dois, e já não está mais com eles
	partida.dupla.outro = sai
	partida.dupla.agora = 1 - partida.dupla.agora


static func corpo_de_agora(partida: Object) -> Dictionary:
	var corpo := {}
	for campo in DO_CORPO:
		corpo[campo] = partida.get(campo)
	return corpo


# Uma noite de quem ficou em casa: come, dorme, toma banho e sara um pouco.
static func descansar(dupla: Dictionary) -> void:
	var corpo: Dictionary = dupla.outro
	corpo.vida = mini(100, corpo.vida + DESCANSO)
	corpo.merge({"fome": 20, "sede": 20, "folego": 1.0, "embriaguez": 0.0, "ressaca": false, "de_pijama": false}, true)
	corpo.asseio = asseio_novo(1 - dupla.agora).merged({"cabelo": corpo.asseio.get("cabelo", 0) + 1}, true)
	if corpo.asseio.cabelo > 15:
		corpo.asseio.cabelo = 0  # corta sozinho antes de alguém reparar
	if corpo.coracao.com != "":  # o namoro de quem ficou em casa não esfria, e o casamento espera por ele
		corpo.coracao.dia += 1
		corpo.coracao.gesto += 1
	if corpo.doente != "":
		corpo.cama -= 1
		if corpo.cama <= 0:
			corpo.doente = ""
			corpo.cama = 0


# Uma partida de antes dos dois, ou com um pedaço faltando, ganha o que falta.
static func conferir(lida: Dictionary) -> Dictionary:
	var quem: int = ELA if str(lida.get("agora", ELE)) == str(ELA) else ELE
	var pronta := nova(quem)
	var nomes: Variant = lida.get("nomes", [])
	if nomes is Array and nomes.size() == 2:
		for i in 2:
			pronta.nomes[i] = limpar_nome(str(nomes[i]), i)
	var outro: Variant = lida.get("outro", {})
	if outro is Dictionary:
		for campo in DO_CORPO:
			if typeof(outro.get(campo)) == typeof(pronta.outro[campo]):
				if outro[campo] is Dictionary:
					pronta.outro[campo].merge(outro[campo], true)
				else:
					pronta.outro[campo] = outro[campo]
	return pronta
