extends Node
# Todos os sons do jogo passam por aqui. O Godot cria um só, com o nome Som.
# Som.tocar("moeda") toca em qualquer lugar; Som.tocar("latido", cachorro) vem do cachorro.

const PASTA := "res://som/arquivos/%s.ogg"
const ARQUIVO_DE_OPCOES := "user://opcoes.cfg"
const CANAIS: Array[String] = ["Musica", "Efeitos", "Voz"]
const SILABAS := 5
const PASTA_DAS_MINHAS := "user://musicas"

var volumes := {"Musica": 0.6, "Efeitos": 0.9, "Voz": 0.9}
var falar_de_verdade := true  # usa a voz do sistema, se houver uma em português
var tela_cheia := false
var guardados := {}  # cada som lido do disco uma vez só
var musica_atual := ""
var fala_atual := 0  # muda a cada fala, para a anterior saber que acabou
var ambiente := AudioStreamPlayer.new()
var musicos: Array[AudioStreamPlayer] = [AudioStreamPlayer.new(), AudioStreamPlayer.new()]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # a música continua com o jogo parado
	for canal in CANAIS:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, canal)
	ambiente.bus = "Efeitos"
	add_child(ambiente)
	for musico in musicos:
		musico.bus = "Musica"
		add_child(musico)
	ler_opcoes()


func carregar(nome: String, repete := false) -> AudioStream:
	if not guardados.has(nome):
		guardados[nome] = load(PASTA % nome)
	var som: AudioStream = guardados[nome]
	som.loop = repete
	return som


# Sem lugar, o som é igual nos dois ouvidos. Com lugar, enfraquece com a distância.
func tocar(nome: String, lugar: Node3D = null, tom := 1.0, volume := 0.0) -> void:
	var tocador: Node
	if lugar:
		var no_mundo := AudioStreamPlayer3D.new()
		no_mundo.unit_size = 4.0
		no_mundo.max_distance = 35.0
		tocador = no_mundo
		lugar.add_child(tocador)
	else:
		tocador = AudioStreamPlayer.new()
		add_child(tocador)
	tocador.stream = carregar(nome)
	tocador.bus = "Efeitos"
	# Dois passos iguais seguidos soam falsos: o tom varia um pouco a cada vez.
	tocador.pitch_scale = tom * randf_range(0.93, 1.07)
	tocador.volume_db = volume
	tocador.finished.connect(tocador.queue_free)
	tocador.play()


# Troca de música sem corte: uma desce enquanto a outra sobe.
func musica(nome: String) -> void:
	if nome == musica_atual:
		return
	musica_atual = nome
	musicos.reverse()
	var entra := musicos[0]
	var sai := musicos[1]
	var troca := create_tween().set_parallel()
	troca.tween_property(sai, "volume_db", -50.0, 1.2)
	if nome != "":
		entra.stream = carregar("musica_" + nome, true)
		entra.volume_db = -30.0
		entra.play()
		troca.tween_property(entra, "volume_db", 0.0, 1.2)
	troca.chain().tween_callback(sai.stop)


func fundo(nome: String, volume := 0.0) -> void:
	ambiente.volume_db = volume
	if nome == "":
		ambiente.stop()
	elif ambiente.stream != carregar(nome, true) or not ambiente.playing:
		ambiente.stream = carregar(nome, true)
		ambiente.play()


# --- Forró -------------------------------------------------------------------

# Os forrós do jogo foram compostos para ele. As letras ficam em textos/forro.json.
# Quem quiser ouvir as próprias músicas põe arquivos .mp3 ou .ogg na pasta "musicas":
# elas entram no sorteio, tocam só neste computador e nunca saem dele.
func sortear_forro() -> Dictionary:
	var lista: Array = JSON.parse_string(FileAccess.get_file_as_string("res://textos/forro.json"))
	var minhas := DirAccess.get_files_at(PASTA_DAS_MINHAS) if DirAccess.dir_exists_absolute(PASTA_DAS_MINHAS) else PackedStringArray()
	for nome in minhas:
		if nome.get_extension().to_lower() in ["mp3", "ogg"]:
			lista.append({"arquivo": PASTA_DAS_MINHAS.path_join(nome), "bpm": 100, "letra": [], "batidas_por_verso": 8})
	var escolhida: Dictionary = lista.pick_random()
	if escolhida.arquivo.begins_with("user://"):
		var minha: AudioStream = AudioStreamMP3.load_from_file(escolhida.arquivo) if escolhida.arquivo.to_lower().ends_with("mp3") else AudioStreamOggVorbis.load_from_file(escolhida.arquivo)
		if minha == null:
			escolhida = lista[0]
			minha = load(PASTA % escolhida.arquivo)
		guardados["musica_forro"] = minha
	else:
		guardados["musica_forro"] = load(PASTA % escolhida.arquivo)
	musica("forro")
	return escolhida


func abrir_minhas_musicas() -> void:
	DirAccess.make_dir_recursive_absolute(PASTA_DAS_MINHAS)
	OS.shell_open(ProjectSettings.globalize_path(PASTA_DAS_MINHAS))


# --- Fala --------------------------------------------------------------------

# "tom" muda a voz: 0.8 é grave, 1.3 é aguda.
func falar(texto: String, tom := 1.0, feminina := false) -> void:
	calar()
	var minha := fala_atual
	var voz := voz_do_sistema(feminina)
	if voz != "":
		var alto := int(100 * volumes.Voz)
		DisplayServer.tts_speak(limpar(texto), voz, alto, clampf(tom, 0.5, 1.6), 1.05)
		return
	# Sem voz em português: sílabas sem sentido, no ritmo do texto.
	for i in mini(ceili(limpar(texto).length() / 3.0), 45):
		if minha != fala_atual:
			return
		var boca := AudioStreamPlayer.new()
		boca.stream = carregar("silaba%d" % randi_range(0, SILABAS - 1))
		boca.bus = "Voz"
		boca.volume_db = -8.0
		boca.pitch_scale = tom * (1.45 if feminina else 1.0) * randf_range(0.9, 1.12)
		add_child(boca)
		boca.finished.connect(boca.queue_free)
		boca.play()
		await get_tree().create_timer(randf_range(0.09, 0.14)).timeout


func calar() -> void:
	fala_atual += 1
	if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH) and DisplayServer.tts_is_speaking():
		DisplayServer.tts_stop()


# Tira aspas e o que está entre parênteses, que não se lê em voz alta.
static func limpar(texto: String) -> String:
	var entre_parenteses := RegEx.create_from_string("\\([^)]*\\)")
	return entre_parenteses.sub(texto, "", true).replace("\"", "").strip_edges()


func voz_do_sistema(feminina: bool) -> String:
	if not falar_de_verdade or not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		return ""
	var vozes := DisplayServer.tts_get_voices().filter(func(voz: Dictionary) -> bool:
		return String(voz.language).to_lower().begins_with("pt"))
	if vozes.is_empty():
		return ""
	# No Windows, Daniel é a voz masculina e Maria e Francisca são femininas.
	for voz: Dictionary in vozes:
		var mulher := false
		for nome: String in ["Maria", "Francisca", "Helia", "Luciana", "Joana"]:
			mulher = mulher or nome in String(voz.name)
		if mulher == feminina:
			return voz.id
	return vozes[0].id


# --- Opções ------------------------------------------------------------------

func mudar_volume(canal: String, valor: float) -> void:
	volumes[canal] = valor
	var numero := AudioServer.get_bus_index(canal)
	# O ouvido percebe volume em decibéis: linear_to_db faz a conversão.
	AudioServer.set_bus_volume_db(numero, linear_to_db(maxf(valor, 0.0001)))
	AudioServer.set_bus_mute(numero, valor <= 0.0)


func mudar_tela_cheia(valor: bool) -> void:
	tela_cheia = valor
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(
			DisplayServer.WINDOW_MODE_FULLSCREEN if valor else DisplayServer.WINDOW_MODE_WINDOWED)


func ler_opcoes() -> void:
	var arquivo := ConfigFile.new()
	arquivo.load(ARQUIVO_DE_OPCOES)  # se não existir, ficam os valores de cima
	for canal in CANAIS:
		mudar_volume(canal, arquivo.get_value("som", canal, volumes[canal]))
	falar_de_verdade = arquivo.get_value("som", "voz_do_sistema", true)
	if arquivo.get_value("tela", "cheia", false):
		mudar_tela_cheia(true)


func guardar_opcoes() -> void:
	var arquivo := ConfigFile.new()
	for canal in CANAIS:
		arquivo.set_value("som", canal, volumes[canal])
	arquivo.set_value("som", "voz_do_sistema", falar_de_verdade)
	arquivo.set_value("tela", "cheia", tela_cheia)
	arquivo.save(ARQUIVO_DE_OPCOES)
