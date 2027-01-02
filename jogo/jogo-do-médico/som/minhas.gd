extends Node
# As músicas que o jogador trouxe. Ficam em user://musicas, só neste aparelho: nada daqui vai para a rede.
# Cada uma pode ter ao lado uma letra com o mesmo nome, em .lrc ou .txt. Este nó vive dentro de Som, com o nome Minhas.
# Os testes leem este arquivo antes de Partida existir: não use os nomes das cenas automáticas aqui.

signal escolheu(arquivo: String, erro: String)  # o jogador escolheu um arquivo, e ele já foi copiado. Ou não deu

const Regras = preload("res://regras/minhas.gd")
const PASTA := "user://musicas"
const OUVIDAS := "user://musicas/ouvidas"  # o que já se sabe de cada gravação, para não ouvir duas vezes
const TIPOS: Array[String] = ["mp3", "ogg", "wav"]
const LETRAS: Array[String] = ["lrc", "txt"]
const MAIOR := 80 << 20  # bytes
const FORCA_DO_JOGO := -21.0  # decibéis: a força média das músicas do jogo
const FATIA := 10  # milésimos de segundo ouvindo, a cada quadro, para a tela não travar
const FILTRO_DE_MUSICA := "*.mp3,*.ogg,*.wav;Músicas;audio/mpeg,audio/ogg,audio/wav,audio/x-wav"
const FILTRO_DE_LETRA := "*.lrc,*.txt;Letras;text/plain,application/octet-stream"
const ERROS := {
	"tipo": "Este arquivo não é .mp3, .ogg nem .wav, ou está estragado.",
	"grande": "Este arquivo é grande demais. O limite são 80 megabytes.",
	"abrir": "Não consegui abrir este arquivo.",
	"letra": "Não achei nenhum verso neste texto.",
}

var gravacoes := {}  # a última música aberta, para não ler o arquivo duas vezes seguidas
var andamento := 0.0  # de 0 a 1: quanto da música já se ouviu, enquanto ouvir() trabalha
var ouvindo := ""
var do_navegador: Array[JavaScriptObject] = []  # as respostas do navegador somem se ninguém as guardar


# --- A lista -----------------------------------------------------------------

func lista() -> Array[String]:
	var nomes: Array[String] = []
	if DirAccess.dir_exists_absolute(PASTA):
		for nome in DirAccess.get_files_at(PASTA):
			if nome.get_extension().to_lower() in TIPOS:
				nomes.append(nome)
	return nomes


func titulo(nome: String) -> String:
	return nome.get_basename().replace("_", " ")


func gravacao(nome: String) -> AudioStream:
	if not gravacoes.has(nome):
		var bytes := FileAccess.get_file_as_bytes(PASTA.path_join(nome))
		var som := abrir(bytes)
		if som == null:
			return null
		gravacoes = {nome: som}
	return gravacoes[nome]


# O tipo vem do começo do arquivo, e não do nome: no Android o arquivo escolhido chega sem nome.
static func tipo(bytes: PackedByteArray) -> String:
	if bytes.size() < 12:
		return ""
	var comeco := bytes.slice(0, 4).get_string_from_ascii()
	if comeco == "OggS":
		return "ogg"
	if comeco == "RIFF" and bytes.slice(8, 12).get_string_from_ascii() == "WAVE":
		return "wav"
	# Sem etiqueta, um .mp3 começa por onze bits ligados, e os dois da camada não podem ser zero (isso seria .aac).
	if comeco.begins_with("ID3") or bytes[0] == 0xFF and bytes[1] & 0xE0 == 0xE0 and bytes[1] & 0x06 != 0:
		return "mp3"
	return ""


static func abrir(bytes: PackedByteArray) -> AudioStream:
	var som: AudioStream
	match tipo(bytes):
		"mp3":
			som = AudioStreamMP3.load_from_buffer(bytes)
		"ogg":
			som = AudioStreamOggVorbis.load_from_buffer(bytes)
		"wav":
			som = AudioStreamWAV.load_from_buffer(bytes)
	return som if som and som.get_length() > 1.0 else null


# A ficha que vila/forro.gd, vila/roda.gd e vila/cantoria.gd sabem tocar, ou vazio se o arquivo não abre.
func ficha(nome: String) -> Dictionary:
	var som := gravacao(nome)
	if som == null:
		return {}
	var ouvida := ja_ouvida(nome)
	var nova := {"arquivo": PASTA.path_join(nome), "titulo": titulo(nome), "som": som, "minha": true, "bpm": ouvida.get("bpm", 100.0),
		"entrada": 0, "batidas_por_verso": 8, "palmas": 4, "coro": [], "letra": [], "ganho": ouvida.get("ganho", 0.0)}
	if not ouvida.is_empty():
		nova.pulsos = PackedFloat32Array(ouvida.pulsos)
		nova.forca = Marshalls.base64_to_raw(ouvida.forca)
	var versos := letra(nome)
	if not versos.letra.is_empty():
		nova.letra = versos.letra
		nova.tempos = versos.tempos if not versos.tempos.is_empty() else Regras.espalhar(versos.letra, som.get_length())
	return nova


# --- A letra -----------------------------------------------------------------

func letra(nome: String) -> Dictionary:
	for final in LETRAS:
		var caminho := PASTA.path_join(nome.get_basename() + "." + final)
		if FileAccess.file_exists(caminho):
			return Regras.ler_letra(decifrar(FileAccess.get_file_as_bytes(caminho)))
	return Regras.ler_letra("")


# O Bloco de Notas antigo e muitos .lrc não usam UTF-8.
static func decifrar(bytes: PackedByteArray) -> String:
	if bytes.size() >= 2 and bytes[0] == 0xFF and bytes[1] == 0xFE:
		return bytes.slice(2).get_string_from_utf16()
	if bytes.size() >= 3 and bytes[0] == 0xEF and bytes[1] == 0xBB and bytes[2] == 0xBF:
		bytes = bytes.slice(3)
	if e_utf8(bytes):
		return bytes.get_string_from_utf8()
	var texto := ""
	for letra_solta in bytes:  # em Latin-1, o número do byte é o número da letra
		texto += String.chr(letra_solta) if letra_solta else ""
	return texto


# Em UTF-8, uma letra com acento diz no primeiro byte quantos vêm depois, e todos eles começam por 10.
static func e_utf8(bytes: PackedByteArray) -> bool:
	var faltam := 0
	for b in bytes:
		if faltam > 0:
			if b & 0xC0 != 0x80:
				return false
			faltam -= 1
		elif b >= 0xF0:
			faltam = 3
		elif b >= 0xE0:
			faltam = 2
		elif b >= 0xC0:
			faltam = 1
		elif b >= 0x80:
			return false
	return faltam == 0


# Falso se o texto não tem verso nenhum. A letra de antes só sai quando a nova serve.
func guardar_letra(nome: String, texto: String) -> bool:
	var lida := Regras.ler_letra(texto)
	if lida.letra.all(func(verso: String) -> bool: return verso == ""):
		return false
	tirar_letra(nome)
	var final := "txt" if lida.tempos.is_empty() else "lrc"
	return escrever(PASTA.path_join(nome.get_basename() + "." + final), texto.to_utf8_buffer())


func tirar_letra(nome: String) -> void:
	for final in LETRAS:
		apagar_arquivo(PASTA.path_join(nome.get_basename() + "." + final))


# --- Guardar e apagar --------------------------------------------------------

# Copia a música para a pasta. Devolve o nome dela lá, ou "" e o motivo em erro[0].
func guardar(nome: String, bytes: PackedByteArray, erro: Array[String]) -> String:
	if bytes.size() > MAIOR:
		erro.append(ERROS.grande)
		return ""
	if abrir(bytes) == null:
		erro.append(ERROS.tipo)
		return ""
	DirAccess.make_dir_recursive_absolute(PASTA)
	var livre := nome_livre(nome, tipo(bytes))
	if not escrever(PASTA.path_join(livre), bytes):
		erro.append(ERROS.abrir)
		return ""
	return livre


func nome_livre(nome: String, final: String) -> String:
	var limpo := nome.validate_filename().strip_edges().left(60).lstrip(".")
	if limpo == "":
		limpo = "Minha música"
	var tenta := limpo
	var numero := 1
	var usados := lista().map(func(outro: String) -> String: return outro.get_basename().to_lower())
	while tenta.to_lower() in usados:  # a letra é achada pelo nome, e duas músicas não podem dividir a mesma
		numero += 1
		tenta = "%s %d" % [limpo, numero]
	return tenta + "." + final


func escrever(caminho: String, bytes: PackedByteArray) -> bool:
	var arquivo := FileAccess.open(caminho, FileAccess.WRITE)
	if arquivo == null:
		return false
	return arquivo.store_buffer(bytes)


func apagar_arquivo(caminho: String) -> void:
	if FileAccess.file_exists(caminho):
		DirAccess.remove_absolute(caminho)


func apagar(nome: String) -> void:
	gravacoes.clear()
	tirar_letra(nome)
	apagar_arquivo(PASTA.path_join(nome))
	apagar_arquivo(caminho_da_ouvida(nome))


# A letra e o que se ouviu mudam de nome junto.
func renomear(nome: String, novo: String) -> String:
	if novo.strip_edges() == "" or novo.strip_edges() == nome.get_basename():
		return nome
	var livre := nome_livre(novo, nome.get_extension())
	gravacoes.clear()
	for final: String in LETRAS + ([nome.get_extension()] as Array[String]):
		var de := PASTA.path_join(nome.get_basename() + "." + final)
		if FileAccess.file_exists(de):
			DirAccess.rename_absolute(de, PASTA.path_join(livre.get_basename() + "." + final))
	if FileAccess.file_exists(caminho_da_ouvida(nome)):
		DirAccess.rename_absolute(caminho_da_ouvida(nome), caminho_da_ouvida(livre))
	return livre


# --- Ouvir: as batidas e a força ---------------------------------------------

func caminho_da_ouvida(nome: String) -> String:
	return OUVIDAS.path_join(nome + ".json")


func ja_ouvida(nome: String) -> Dictionary:
	var caminho := caminho_da_ouvida(nome)
	if not FileAccess.file_exists(caminho):
		return {}
	var lida: Variant = JSON.parse_string(FileAccess.get_file_as_string(caminho))
	# O jogador pode ter trocado o arquivo por outro com o mesmo nome.
	if not lida is Dictionary or not lida.has_all(["tamanho", "pulsos", "forca", "bpm", "ganho"]) or lida.tamanho != tamanho(nome):
		return {}
	return lida


func tamanho(nome: String) -> float:
	var arquivo := FileAccess.open(PASTA.path_join(nome), FileAccess.READ)
	return arquivo.get_length() if arquivo else 0


# Ouve a gravação inteira, mais depressa que o tempo e sem som, um pedaço a cada quadro. Quem chama usa await.
func ouvir(nome: String) -> void:
	while ouvindo != "":
		await get_tree().process_frame
	var som := gravacao(nome)
	if som == null or not ja_ouvida(nome).is_empty():
		return
	ouvindo = nome
	andamento = 0.0
	var leitor := som.instantiate_playback()
	leitor.start()
	var por_medida := roundi(AudioServer.get_mix_rate() / Regras.POR_SEGUNDO)
	var todas := floori(som.get_length() * Regras.POR_SEGUNDO)
	var ataques := PackedFloat32Array()
	var volumes := PackedFloat32Array()
	var grave := 0.0
	var antes := Vector2.ZERO  # a força do grave e a do resto, na medida anterior
	var quadrados := 0.0
	var comecou := Time.get_ticks_msec()
	for n in todas:
		var pedaco := leitor.mix_audio(1.0, por_medida)
		if pedaco.is_empty():
			break
		var forca := Vector2.ZERO
		for i in range(0, pedaco.size(), 4):  # uma amostra em quatro basta para medir força
			var onda := pedaco[i].x + pedaco[i].y
			grave += 0.1 * (onda - grave)  # o que muda devagar é o grave: uns 180 hertz para baixo
			forca.x += grave * grave
			forca.y += (onda - grave) * (onda - grave)
		forca /= pedaco.size() / 4.0
		quadrados += (forca.x + forca.y) / 4.0
		volumes.append(sqrt(forca.y))
		# O ouvido compara: o que conta é quantas vezes o som cresceu, e por isso o logaritmo.
		var agora := Vector2(log(forca.x + 0.0001), log(forca.y + 0.0001))
		ataques.append(0.0 if n == 0 else maxf(agora.x - antes.x, 0.0) + maxf(agora.y - antes.y, 0.0))
		antes = agora
		if Time.get_ticks_msec() - comecou > FATIA:
			andamento = float(n) / todas
			await get_tree().process_frame
			comecou = Time.get_ticks_msec()
	leitor.stop()
	var pulsos := Regras.achar_batidas(ataques)
	# A boca abre até o fim no trecho mais forte, sem contar os poucos estouros.
	var ordem := volumes.duplicate()
	ordem.sort()
	var forte := maxf(ordem[floori(ordem.size() * 0.95)], 0.001) if not ordem.is_empty() else 1.0
	var bocas := PackedByteArray()
	for volume in volumes:
		bocas.append(roundi(255.0 * clampf(volume / forte, 0.0, 1.0)))
	var media := 10.0 * log(maxf(quadrados / maxi(volumes.size(), 1), 0.000001)) / log(10.0)
	DirAccess.make_dir_recursive_absolute(OUVIDAS)
	escrever(caminho_da_ouvida(nome), JSON.stringify({"tamanho": tamanho(nome), "bpm": Regras.andamento(pulsos), "pulsos": Array(pulsos),
		"forca": Marshalls.raw_to_base64(bocas), "ganho": clampf(FORCA_DO_JOGO - media, -14.0, 8.0)}).to_utf8_buffer())
	ouvindo = ""


# --- Escolher um arquivo no aparelho -----------------------------------------

# No iPhone o Godot não sabe abrir a janela de arquivos: lá se usa o aplicativo Arquivos.
func sabe_escolher() -> bool:
	return OS.has_feature("web") or DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE)


# Responde pelo sinal "escolheu". Com "da_musica", o arquivo escolhido é a letra dela.
func escolher(da_musica := "") -> void:
	if OS.has_feature("web"):
		escolher_no_navegador(da_musica)
		return
	DisplayServer.file_dialog_show("", OS.get_system_dir(OS.SYSTEM_DIR_MUSIC), "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_FILE,
		[FILTRO_DE_LETRA if da_musica else FILTRO_DE_MUSICA], func(sim: bool, caminhos: PackedStringArray, _filtro: int) -> void:
			if sim and not caminhos.is_empty():
				# A resposta pode chegar por outra linha de execução.
				trazer.call_deferred(caminhos[0], da_musica))


func trazer(caminho: String, da_musica := "") -> void:
	var arquivo := FileAccess.open(caminho, FileAccess.READ)
	if arquivo == null:
		escolheu.emit("", ERROS.abrir)
	elif arquivo.get_length() > MAIOR:
		escolheu.emit("", ERROS.grande)
	else:
		chegou(caminho.get_file() if not caminho.begins_with("content:") else nome_no_endereco(caminho), arquivo.get_buffer(arquivo.get_length()), da_musica)


# O Android dá um endereço, como content://.../primary%3AMusic%2FXote.mp3. Às vezes ele termina no nome; às vezes, num número.
static func nome_no_endereco(endereco: String) -> String:
	var fim := endereco.uri_decode().get_file().get_slice(":", endereco.uri_decode().get_file().get_slice_count(":") - 1)
	return fim if fim.get_extension().to_lower() in TIPOS else ""


func chegou(nome: String, bytes: PackedByteArray, da_musica: String) -> void:
	if da_musica:
		escolheu.emit(da_musica, "" if guardar_letra(da_musica, decifrar(bytes)) else ERROS.letra)
		return
	var erro: Array[String] = []
	var guardada := guardar(nome.get_basename(), bytes, erro)
	escolheu.emit(guardada, "" if erro.is_empty() else erro[0])


# O navegador só entrega o arquivo que a pessoa escolher, e ele fica na memória da página: nada é enviado.
func escolher_no_navegador(da_musica: String) -> void:
	do_navegador.clear()
	var documento := JavaScriptBridge.get_interface("document")
	var entrada: JavaScriptObject = documento.createElement("input")
	entrada.type = "file"
	entrada.accept = ".lrc,.txt" if da_musica else ".mp3,.ogg,.wav"
	var mudou := JavaScriptBridge.create_callback(func(_evento: Array) -> void:
		if entrada.files.length == 0:
			return
		var arquivo: JavaScriptObject = entrada.files.item(0)
		if arquivo.size > MAIOR:
			escolheu.emit("", ERROS.grande)
			return
		var nome: String = arquivo.name
		var leu := JavaScriptBridge.create_callback(func(partes: Array) -> void:
			chegou(nome, JavaScriptBridge.js_buffer_to_packed_byte_array(partes[0]), da_musica))
		do_navegador.append(leu)
		arquivo.arrayBuffer().then(leu))
	do_navegador.append_array([entrada, mudou])
	entrada.onchange = mudou
	entrada.click()
