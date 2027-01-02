extends RefCounted
# As contas do jogo em rede: o que um aparelho conta ao outro e o que aceita ouvir dele.
# Nada daqui abre conexão. Quem fala com a rede é rede/rede.gd.
# O que chega de fora pode vir errado ou de má-fé, então tudo passa por uma conferência antes de ser usado.

const GuardaRoupa = preload("res://regras/guarda_roupa.gd")
const Cidades = preload("res://regras/cidades.gd")

const VERSAO := 3  # aumenta quando a conversa entre os aparelhos muda. Versões diferentes não jogam juntas
# O servidor das salas, para jogar de casas diferentes: pasta servidor/. Vazio, a opção da internet não aparece.
const SERVIDOR := "wss://o-doutor-salas.o-doutor.workers.dev"
const PORTA := 24878  # a porta do jogo
const PORTA_DA_BUSCA := 24879  # a porta em que a vila aberta responde a quem procura
const GENTE := 4  # quantos cabem numa vila, contando quem a abriu
const POR_SEGUNDO := 20.0  # quantas fotos do corpo saem por segundo
const POR_SEGUNDO_LONGE := 15.0  # e pela internet
const PERGUNTA := "o-doutor: tem vila aberta?"
const NOME_COMUM := "Doutor"
const LETRAS_DO_NOME := 16
const SALTO := 6.0  # metros: mais longe que isto entre duas fotos, ele não andou, mudou de lugar
const LONGE := 4000.0  # metros: nenhum lugar do jogo fica além disto

# Uma foto do corpo é uma lista de números, sempre nesta ordem.
const X := 0
const Y := 1
const Z := 2
const ALTO := 3  # quanto o boneco sobe ou desce em relação ao chão
const AGACHADO := 4
const ANDOU := 5  # metros por segundo
const ANGULOS := 6  # daqui em diante, tudo é ângulo em radianos
const GIRO := 6
const TOMBO := 7
const TRONCO := 8  # dois números: para a frente e para o lado
const MEMBROS := 10
const JUNTAS: Array[String] = ["%BracoE", "%BracoD", "%PernaE", "%PernaD", "%CotoveloE", "%CotoveloD"]  # três números de cada
const TAMANHO := MEMBROS + 18

const MONTARIAS: Array[String] = ["", "cavalo", "jumento", "mula", "carroca", "charrete", "velocipede"]


# --- A foto do corpo ---------------------------------------------------------

static func foto_serve(foto: PackedFloat32Array) -> bool:
	if foto.size() != TAMANHO:
		return false
	for numero in foto:
		if not is_finite(numero) or absf(numero) > LONGE:
			return false
	return true


static func lugar(foto: PackedFloat32Array) -> Vector3:
	return Vector3(foto[X], foto[Y], foto[Z])


# Um ponto do caminho entre duas fotos: 0 é a primeira, 1 é a segunda, 0,5 é o meio.
static func entre(antes: PackedFloat32Array, depois: PackedFloat32Array, quanto: float) -> PackedFloat32Array:
	if lugar(antes).distance_to(lugar(depois)) > SALTO:
		return depois.duplicate()
	var meio := PackedFloat32Array()
	meio.resize(TAMANHO)
	for i in TAMANHO:
		# Um ângulo vai pelo lado mais curto: de 350 para 10 graus são 20, e não 340.
		meio[i] = lerp_angle(antes[i], depois[i], quanto) if i >= ANGULOS else lerpf(antes[i], depois[i], quanto)
	return meio


# --- Quem é o outro ----------------------------------------------------------

static func limpar_nome(nome: String) -> String:
	var limpo := ""
	for letra in nome:
		if letra.unicode_at(0) >= 32 and letra.unicode_at(0) != 127 and letra not in ["{", "}"]:  # as chaves são dos textos do jogo
			limpo += letra
	limpo = limpo.strip_edges().left(LETRAS_DO_NOME).strip_edges()
	return limpo if limpo != "" else NOME_COMUM


# A ficha diz o que muda pouco: o nome, a roupa, a montaria e onde ele está. O que não existe vira o comum.
static func conferir_ficha(vinda: Dictionary) -> Dictionary:
	var montaria := palavra(vinda, "montaria")
	return {
		"nome": limpar_nome(palavra(vinda, "nome")),
		"roupa": conferir_roupa(vinda.get("roupa")),
		"montaria": montaria if montaria in MONTARIAS else "cavalo",
		"pelo": palavra(vinda, "pelo") if Color.html_is_valid(palavra(vinda, "pelo")) else "6b4226",
		"onde": palavra(vinda, "onde").left(40),
		"usa": palavra(vinda, "usa").left(60),
		"id": palavra(vinda, "id").left(40),
		"fama": clampi(vinda.fama, 0, 100) if vinda.get("fama") is int else 0,
		"suspeita": clampi(vinda.suspeita, 0, 1000) if vinda.get("suspeita") is int else 0,
		"namora": palavra(vinda, "namora").left(40),
		"gostam": conferir_gostam(vinda.get("gostam")),
	}


# Quanto cada morador gosta dele: {"Zefa": 50}.
static func conferir_gostam(vindos: Variant) -> Dictionary:
	var certos := {}
	if vindos is Dictionary and vindos.size() <= 200:
		for quem: Variant in vindos:
			if quem is String and quem.length() <= 40 and (vindos[quem] is int or vindos[quem] is float):
				certos[quem] = clampi(int(vindos[quem]), -100, 100)
	return certos


static func palavra(vinda: Dictionary, chave: String) -> String:
	var valor: Variant = vinda.get(chave, "")
	return valor if valor is String else ""


static func conferir_roupa(vinda: Variant) -> Dictionary:
	var roupa: Dictionary = GuardaRoupa.NO_COMECO.duplicate()
	if not vinda is Dictionary:
		return roupa
	for parte: String in roupa:
		var peca := palavra(vinda, parte)
		if GuardaRoupa.PECAS[parte].has(peca) or [parte, peca] in [["roupa", "pijama"], ["chapeu", "touca"]]:
			roupa[parte] = peca
	for sinal: String in ["barba_por_fazer", "cabelo_grande", "ela"]:
		roupa[sinal] = vinda.get(sinal) is bool and vinda[sinal]
	return roupa


# --- Achar a vila na rede da casa --------------------------------------------

static func anuncio(nome: String, gente: int, numero: int) -> String:
	return JSON.stringify({"jogo": "o-doutor", "versao": VERSAO, "nome": nome, "gente": gente, "numero": str(numero)})


# Devolve um dicionário vazio se a resposta não é de uma vila aberta.
static func ler_anuncio(bytes: PackedByteArray) -> Dictionary:
	if bytes.size() > 400:
		return {}
	var leitor := JSON.new()
	if leitor.parse(bytes.get_string_from_utf8()) != OK or not leitor.data is Dictionary:
		return {}
	var lido: Dictionary = leitor.data
	if palavra(lido, "jogo") != "o-doutor" or not lido.get("versao") is float or not lido.get("gente") is float:
		return {}
	return {"nome": limpar_nome(palavra(lido, "nome")), "numero": palavra(lido, "numero"),
		"mesma_versao": int(lido.versao) == VERSAO, "cheia": int(lido.gente) >= GENTE}


# Onde perguntar: a todos da rede, a cada rede em que o aparelho está, e a este mesmo aparelho.
static func onde_perguntar(meus: Array) -> Array[String]:
	var lista: Array[String] = ["255.255.255.255", "127.0.0.1"]
	for endereco: String in de_casa(meus):
		lista.append(endereco.get_slice(".", 0) + "." + endereco.get_slice(".", 1) + "." + endereco.get_slice(".", 2) + ".255")
	return lista


# O iPhone não ouve nem faz pergunta à rede toda sem uma licença especial da Apple.
# Então, de vez em quando, se pergunta também de porta em porta: de 1 a 254, menos o próprio aparelho.
static func porta_em_porta(meus: Array) -> Array[String]:
	var lista: Array[String] = []
	for endereco: String in de_casa(meus).slice(0, 1):
		var rua := endereco.left(endereco.rfind(".") + 1)
		for casa in range(1, 255):
			if rua + str(casa) != endereco:
				lista.append(rua + str(casa))
	return lista


# Dos endereços do aparelho, só os que uma rede de casa usa. Os do Wi-Fi comum vêm primeiro.
static func de_casa(meus: Array) -> Array[String]:
	var lista: Array[String] = []
	for comeco: String in ["192.168.", "10.", "172."]:
		for endereco: String in meus:
			var segundo := endereco.get_slice(".", 1).to_int()
			if endereco.begins_with(comeco) and (comeco != "172." or segundo >= 16 and segundo <= 31):
				lista.append(endereco)
	return lista


# "192.168.0.7" ou "192.168.0.7:5000". Sem a porta, vale a do jogo. Devolve vazio se não dá para entender.
static func ler_endereco(texto: String) -> Dictionary:
	var limpo := texto.strip_edges()
	var partes := limpo.split(":")
	if limpo == "" or " " in limpo or partes.size() > 2 or partes[0] == "":
		return {}
	var porta := PORTA
	if partes.size() == 2:
		porta = partes[1].to_int() if partes[1].is_valid_int() else 0
	return {"onde": partes[0], "porta": porta} if porta > 0 and porta < 65536 else {}


# --- Ir até o outro ----------------------------------------------------------

# A porteira que a sua fama ainda não abriu continua fechada, mesmo com um amigo do outro lado.
static func pode_ir(z: float, abertas: int) -> bool:
	return abertas > Cidades.PORTEIRAS.size() or z < Cidades.PORTEIRAS[abertas - 1]
