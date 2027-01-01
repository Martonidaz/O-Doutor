extends Node
# Atualiza o jogo sem reinstalar: baixa um pacote só com o que mudou e o põe por cima do jogo instalado.
# O Godot cria este antes de todos, com o nome Atualizador. Por isso o pacote já vale para os outros.
# Este arquivo é o único que um pacote não troca: ele roda antes. Mudou aqui, precisa de .apk novo.

signal mudou

enum {NADA, TEM, BAIXANDO, PRONTA, INSTALAR, FALHOU}

const VERSAO := "res://versao.txt"
const PASTA := "user://atualizacoes/"
const PACOTE := PASTA + "atualizacao.pck"
const PARTE := PASTA + "atualizacao.parte"  # o que ainda está chegando
const PRONTO := PASTA + "nova.pck"  # chegou inteiro e espera o jogo abrir de novo
const FICHA := PASTA + "ficha.cfg"
const TENTATIVAS := 2  # vezes seguidas em que o jogo pode fechar logo ao abrir antes de largar o pacote
const FIRME := 10.0  # segundos aberto para o pacote ser considerado bom
const PAGINA := "https://github.com/Martonidaz/O-Doutor/releases/tag/v%s"  # a do .apk

var endereco := "https://github.com/Martonidaz/O-Doutor/releases/"
# Só o .apk avulso tem esta marca. Na Play Store e na App Store quem atualiza é a loja, e as regras
# delas proíbem o jogo de trocar o próprio código.
var ligado := OS.has_feature("atualiza_sozinho")
var estado := NADA
var instalada := ler_versao()  # a do .apk
var versao := instalada  # a que está rodando, com o pacote
var nova := {}  # o que o GitHub diz da versão mais recente
var ficha := ConfigFile.new()
var pedido: HTTPRequest


func _init() -> void:
	if ligado:
		aplicar()


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	if versao != instalada:
		get_tree().create_timer(FIRME).timeout.connect(anotar.bind("tentativas", 0))


# Quem sai por vontade própria não conta como defeito. Um jogo que fecha sozinho não passa por aqui.
func _notification(aviso: int) -> void:
	if aviso in [NOTIFICATION_EXIT_TREE, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST] and versao != instalada:
		anotar("tentativas", 0)


# --- Ao abrir o jogo ---------------------------------------------------------

func aplicar() -> void:
	ficha.load(FICHA)
	if ficha.get_value("pacote", "base", instalada) != instalada:
		largar()  # um .apk novo foi instalado, e o pacote era do antigo
		ficha.clear()
		ficha.save(FICHA)
	if FileAccess.file_exists(PRONTO) and DirAccess.rename_absolute(PRONTO, PACOTE) == OK:
		ficha.set_value("pacote", "versao", ficha.get_value("pacote", "chegou", ""))
		anotar("tentativas", 0)
	if not FileAccess.file_exists(PACOTE):
		return
	var tentativas: int = ficha.get_value("pacote", "tentativas", 0)
	if tentativas >= TENTATIVAS:
		anotar("recusada", ficha.get_value("pacote", "versao", ""))
		largar()
		return
	anotar("tentativas", tentativas + 1)
	if ProjectSettings.load_resource_pack(PACOTE):
		versao = ler_versao()
	else:
		largar()


func largar() -> void:
	for arquivo: String in [PACOTE, PRONTO, PARTE]:
		if FileAccess.file_exists(arquivo):
			DirAccess.remove_absolute(arquivo)


func anotar(nome: String, valor: Variant) -> void:
	ficha.set_value("pacote", nome, valor)
	ficha.save(FICHA)


static func ler_versao() -> String:
	return FileAccess.get_file_as_string(VERSAO).strip_edges()


# --- Procurar ----------------------------------------------------------------

func procurar() -> void:
	if not ligado or estado != NADA or pedido:
		return
	pedir(endereco + "latest/download/atualizacao.json", "", 15.0, chegou_a_noticia)


func chegou_a_noticia(resultado: int, codigo: int, _cabecalhos: PackedStringArray, corpo: PackedByteArray) -> void:
	largar_o_pedido()
	if resultado != HTTPRequest.RESULT_SUCCESS or codigo != 200:
		return  # sem internet, o jogo segue como está
	var lida := entender(corpo.get_string_from_utf8())
	if lida.is_empty() or not mais_nova(lida.versao, versao) or lida.versao == ficha.get_value("pacote", "recusada", ""):
		return
	nova = lida
	passar_a(TEM if nova.base == instalada else INSTALAR)


# O que vem da internet só é usado depois de conferido. Vazio quer dizer que não serve.
static func entender(texto: String) -> Dictionary:
	var json := JSON.new()
	if json.parse(texto) != OK or not json.data is Dictionary:
		return {}
	var lida: Dictionary = json.data
	for nome: String in ["versao", "base", "sha256"]:
		if not lida.get(nome) is String:
			return {}
	if not lida.get("tamanho") is float or not numeros(lida.versao) or not numeros(lida.base):
		return {}
	return {"versao": lida.versao, "base": lida.base, "sha256": lida.sha256, "tamanho": int(lida.tamanho)}


# "0.24" vira [0, 24]. Lista vazia se não for um número de versão.
static func numeros(texto: String) -> Array[int]:
	var lista: Array[int] = []
	for parte in texto.split("."):
		if not parte.is_valid_int() or int(parte) < 0:
			return []
		lista.append(int(parte))
	return lista


# Compara parte por parte, como números: 0.10 vem depois de 0.9.
static func mais_nova(uma: String, outra: String) -> bool:
	return numeros(uma) > numeros(outra)


# --- Baixar ------------------------------------------------------------------

func baixar() -> void:
	if estado not in [TEM, FALHOU]:
		return
	DirAccess.make_dir_recursive_absolute(PASTA)
	passar_a(BAIXANDO)
	if not pedir(endereco + "download/v%s/atualizacao.pck" % nova.versao, PARTE, 0.0, chegou_o_pacote):
		passar_a(FALHOU)


func parar() -> void:
	if estado == BAIXANDO:
		largar_o_pedido()
		DirAccess.remove_absolute(PARTE)
		passar_a(TEM)


# De 0 a 1.
func andamento() -> float:
	return clampf(pedido.get_downloaded_bytes() / maxf(nova.tamanho, 1.0), 0.0, 1.0) if estado == BAIXANDO and pedido else 0.0


func chegou_o_pacote(resultado: int, codigo: int, _cabecalhos: PackedStringArray, _corpo: PackedByteArray) -> void:
	largar_o_pedido()
	# A impressão digital (SHA-256) muda inteira se um só byte chegar errado.
	if resultado != HTTPRequest.RESULT_SUCCESS or codigo != 200 or FileAccess.get_sha256(PARTE) != nova.sha256:
		DirAccess.remove_absolute(PARTE)
		passar_a(FALHOU)
		return
	# Trocar o nome é de uma vez só: ou o pacote está inteiro no lugar, ou não está. O pacote em uso só
	# é trocado na próxima abertura, porque o jogo ainda lê dele.
	if DirAccess.rename_absolute(PARTE, PRONTO) != OK:
		passar_a(FALHOU)
		return
	ficha.set_value("pacote", "base", instalada)
	anotar("chegou", nova.versao)
	passar_a(PRONTA)


# --- As peças ----------------------------------------------------------------

func pedir(de_onde: String, para: String, limite: float, ao_chegar: Callable) -> bool:
	pedido = HTTPRequest.new()
	pedido.use_threads = true
	pedido.timeout = limite
	pedido.download_file = para
	add_child(pedido)
	pedido.request_completed.connect(ao_chegar)
	if pedido.request(de_onde) == OK:
		return true
	largar_o_pedido()
	return false


func largar_o_pedido() -> void:
	if pedido:
		pedido.cancel_request()
		pedido.queue_free()
		pedido = null


func passar_a(novo: int) -> void:
	estado = novo
	mudou.emit()
