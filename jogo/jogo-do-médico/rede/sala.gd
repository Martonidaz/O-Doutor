extends MultiplayerPeerExtension
# A ponte para outra casa. Dois aparelhos em redes diferentes quase nunca conseguem se ligar direto: o roteador de
# cada um barra quem vem de fora. Então os dois ligam para o mesmo servidor (pasta servidor/), que repassa as cartas.
# Para o resto do jogo, esta ponte é igual à do Wi-Fi: o Godot pede "entregue isto", e aqui se decide como.

const ENVELOPE := 9  # bytes antes de cada carta: para quem (4), como viaja (1) e o tamanho (4)
const A_CADA := 0.06  # segundos entre um pacote e outro: uns 15 por segundo. As cartas de um mesmo instante vão juntas
const ENTUPIU := 1 << 16  # bytes à espera: acima disto, foto velha não entra na fila
const ALFABETO := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"  # sem I, O, 0 e 1, que se confundem ao ditar
const LETRAS := 6

# Por que o servidor encerrou: os mesmos números de servidor/index.js.
const DONO_SAIU := 4001
const OCUPADA := 4002
const CHEIA := 4003
const NAO_EXISTE := 4004
const TIRADO := 4006

var codigo := ""
var motivo := 0  # o número com que o servidor encerrou, ou 0
var fio := WebSocketPeer.new()
var eu := 0
var conexao := CONNECTION_CONNECTING
var gente := {}  # os números de quem está do outro lado
var chegaram: Array[Dictionary] = []  # {"de", "modo", "canal", "bytes"}
var saida := PackedByteArray()
var ultima_saida := 0
var para := 0
var modo := TRANSFER_MODE_RELIABLE
var canal := 0


# Devolve um código novo. São 32 letras e 6 lugares: 32 vezes 32, seis vezes, dá pouco mais de um bilhão.
static func sortear_codigo() -> String:
	var novo := ""
	for byte in Crypto.new().generate_random_bytes(LETRAS):
		novo += ALFABETO[byte % ALFABETO.length()]
	return novo


# "abc 234" também vale. Devolve "" se não é um código.
static func ler_codigo(texto: String) -> String:
	var limpo := texto.to_upper().replace(" ", "").replace("-", "")
	if limpo.length() != LETRAS:
		return ""
	for letra in limpo:
		if not letra in ALFABETO:
			return ""
	return limpo


func ligar(servidor: String, qual: String, dono: bool) -> Error:
	codigo = qual
	fio.inbound_buffer_size = 1 << 20
	fio.outbound_buffer_size = 1 << 20
	fio.max_queued_packets = 4096
	return fio.connect_to_url("%s/sala/%s?papel=%s" % [servidor, codigo, "dono" if dono else "visita"])


# --- O que vem e o que vai ---------------------------------------------------

# O Godot chama isto uma vez por quadro.
func _poll() -> void:
	if conexao == CONNECTION_DISCONNECTED:
		return
	fio.poll()
	if fio.get_ready_state() == WebSocketPeer.STATE_CLOSED:
		motivo = maxi(0, fio.get_close_code())
		acabar()
		return
	while fio.get_available_packet_count() > 0:
		var pacote := fio.get_packet()
		if fio.was_string_packet():
			recado_do_servidor(pacote.get_string_from_utf8())
		else:
			abrir_pacote(pacote)
	if not saida.is_empty() and Time.get_ticks_msec() - ultima_saida >= A_CADA * 1000:
		despachar()


func despachar() -> void:
	ultima_saida = Time.get_ticks_msec()
	if not saida.is_empty() and fio.get_ready_state() == WebSocketPeer.STATE_OPEN:
		fio.send(saida)
	saida = PackedByteArray()


func recado_do_servidor(texto: String) -> void:
	var lido: Variant = JSON.parse_string(texto)
	if not lido is Dictionary:
		return
	if lido.has("eu"):
		eu = int(lido.eu)
		conexao = CONNECTION_CONNECTED
		for outro: float in lido.outros:
			chegou(int(outro))
	elif lido.has("chegou"):
		chegou(int(lido.chegou))
	elif lido.has("partiu"):
		gente.erase(int(lido.partiu))
		peer_disconnected.emit(int(lido.partiu))


func chegou(quem: int) -> void:
	gente[quem] = true
	peer_connected.emit(quem)


func abrir_pacote(pacote: PackedByteArray) -> void:
	var onde := 0
	while onde + ENVELOPE <= pacote.size():
		var fim := onde + ENVELOPE + pacote.decode_u32(onde + 5)
		if fim > pacote.size():
			return
		var de := pacote.decode_s32(onde)
		if gente.has(de):
			var jeito := pacote[onde + 4]
			chegaram.append({"de": de, "modo": jeito & 3, "canal": jeito >> 2, "bytes": pacote.slice(onde + ENVELOPE, fim)})
		onde = fim


func acabar() -> void:
	conexao = CONNECTION_DISCONNECTED
	chegaram.clear()
	for quem: int in gente.keys():
		gente.erase(quem)
		peer_disconnected.emit(quem)


# --- O que o Godot pergunta --------------------------------------------------

func _put_packet_script(bytes: PackedByteArray) -> Error:
	if conexao != CONNECTION_CONNECTED:
		return ERR_UNCONFIGURED
	if modo != TRANSFER_MODE_RELIABLE and fio.get_current_outbound_buffered_amount() > ENTUPIU:
		return OK  # a próxima foto já vem, e mais nova
	var envelope := PackedByteArray()
	envelope.resize(ENVELOPE)
	envelope.encode_s32(0, para)
	envelope[4] = modo | canal << 2
	envelope.encode_u32(5, bytes.size())
	saida.append_array(envelope)
	saida.append_array(bytes)
	return OK


func _get_packet_script() -> PackedByteArray:
	return chegaram.pop_front().bytes if not chegaram.is_empty() else PackedByteArray()


func _get_available_packet_count() -> int:
	return chegaram.size()


func _get_packet_peer() -> int:
	return chegaram[0].de if not chegaram.is_empty() else 0


func _get_packet_mode() -> TransferMode:
	return chegaram[0].modo if not chegaram.is_empty() else TRANSFER_MODE_RELIABLE


func _get_packet_channel() -> int:
	return chegaram[0].canal if not chegaram.is_empty() else 0


func _get_max_packet_size() -> int:
	return 1 << 19


func _get_connection_status() -> ConnectionStatus:
	return conexao


func _get_unique_id() -> int:
	return eu


func _is_server() -> bool:
	return eu == 1


# O servidor já leva uma carta de qualquer um para qualquer um. O dono não precisa repassar.
func _is_server_relay_supported() -> bool:
	return false


func _set_target_peer(quem: int) -> void:
	para = quem


func _set_transfer_mode(qual: TransferMode) -> void:
	modo = qual


func _get_transfer_mode() -> TransferMode:
	return modo


func _set_transfer_channel(qual: int) -> void:
	canal = qual


func _get_transfer_channel() -> int:
	return canal


func _set_refuse_new_connections(_sim: bool) -> void:
	pass  # quem diz que a sala está cheia é o servidor


func _is_refusing_new_connections() -> bool:
	return false


func _disconnect_peer(quem: int, _ja: bool) -> void:
	despachar()
	fio.send_text("tire %d" % quem)


func _close() -> void:
	if conexao == CONNECTION_DISCONNECTED:
		return
	despachar()
	fio.close(1000)
	acabar()
