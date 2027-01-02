extends Node
# Todos os sons do jogo passam por aqui. O Godot cria um só, com o nome Som.
# Som.tocar("moeda") toca em qualquer lugar; Som.tocar("latido", cachorro) vem do cachorro.

const PASTA := "res://som/arquivos/%s.ogg"
const ARQUIVO_DE_OPCOES := "user://opcoes.cfg"
const CANAIS: Array[String] = ["Musica", "Efeitos", "Voz"]
const FALAS := "res://som/falas/%s.ogg"
const SILABAS := 5
const PASTA_DAS_MINHAS := "user://musicas"
const Trilha = preload("res://regras/trilha.gd")
const Dupla = preload("res://regras/dupla.gd")

# As frases que mudam quando ela está jogando, e as que se dizem sem o nome, que o jogador inventou.
var dela: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://idiomas/ela/falas.json"))
var sem_nome: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/dupla.json")).sem_nome
var volumes := {"Musica": 0.6, "Efeitos": 0.9, "Voz": 0.9}
var tela_cheia := false
var guardados := {}  # cada som lido do disco uma vez só
var musicas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/musicas.json"))
var musica_atual := ""  # o lugar, e não o arquivo
var ultima_musica := ""
var ultimo_forro := ""
var troca: Tween
var descanso := Timer.new()  # o silêncio entre duas músicas
var fala_atual := 0  # muda a cada fala, para a anterior saber que acabou
var fila: Array[AudioStream] = []  # as falas que esperam a vez
var dita := ""  # a última fala com gravação. As legendas usam para saber o que já se ouve
var doentes := {}  # o nome de quem está doente e o que a doença faz com a voz dele: regras/quadro.gd
var boca := AudioStreamPlayer.new()
var boca_da_rua: AudioStreamPlayer3D  # a de quem fala sozinho na rua, uma pessoa por vez
var ambiente := AudioStreamPlayer.new()
var musicos: Array[AudioStreamPlayer] = [AudioStreamPlayer.new(), AudioStreamPlayer.new()]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # a música continua com o jogo parado
	for canal in CANAIS:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, canal)
	ambiente.bus = "Efeitos"
	add_child(ambiente)
	boca.bus = "Voz"
	boca.finished.connect(falar_o_proximo)
	add_child(boca)
	canal_de_doente("Rouca")
	canal_de_doente("Entupida")
	canal_que_cede("Trilha")
	canal_que_cede("Forro")
	for musico in musicos:
		musico.bus = "Trilha"
		musico.finished.connect(acabou_a_musica.bind(musico))
		add_child(musico)
	descanso.one_shot = true
	descanso.timeout.connect(trocar)
	add_child(descanso)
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


# Diz onde o jogo está: "menu", "noite", "consulta"... As músicas de cada lugar estão em
# textos/musicas.json. Quem tem uma só a repete. Quem tem várias alterna, com um silêncio no meio.
func musica(lugar: String) -> void:
	if lugar == musica_atual:
		return
	musica_atual = lugar
	descanso.stop()
	trocar()


# Troca sem corte: uma música desce enquanto a outra sobe.
func trocar() -> void:
	if troca:
		troca.kill()  # senão a troca anterior, ao acabar, calaria a música nova
	musicos.reverse()
	var entra := musicos[0]
	var sai := musicos[1]
	entra.stop()
	troca = create_tween().set_parallel()
	troca.tween_property(sai, "volume_db", -50.0, 1.2)
	var lista: Array = musicas.lugares.get(musica_atual, [])
	if not lista.is_empty():
		ultima_musica = Trilha.sortear(lista, ultima_musica)
		entra.stream = carregar("musica_" + ultima_musica, lista.size() == 1)
		entra.volume_db = -30.0
		entra.play()
		troca.tween_property(entra, "volume_db", 0.0, 1.2)
	troca.chain().tween_callback(sai.stop)


func acabou_a_musica(musico: AudioStreamPlayer) -> void:
	if musico == musicos[0]:
		descanso.start(randf_range(6.0, 14.0))  # só o vento e os bichos, para o ouvido descansar


# Quando alguém fala, a música abaixa sozinha. O compressor escuta o canal Voz e, se ele
# passa do limite, diminui este canal. Os dois continuam obedecendo ao volume da Música.
func canal_que_cede(nome: String) -> void:
	AudioServer.add_bus()
	var numero := AudioServer.bus_count - 1
	AudioServer.set_bus_name(numero, nome)
	AudioServer.set_bus_send(numero, "Musica")
	var compressor := AudioEffectCompressor.new()
	compressor.sidechain = "Voz"
	compressor.threshold = -18.0
	compressor.ratio = 2.0
	compressor.release_ms = 600.0
	AudioServer.add_bus_effect(numero, compressor)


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
# Devolve a ficha da música, com a gravação em "som". Quem toca é vila/forro.gd.
func sortear_forro() -> Dictionary:
	var lista: Array = JSON.parse_string(FileAccess.get_file_as_string("res://textos/forro.json"))
	var minhas := DirAccess.get_files_at(PASTA_DAS_MINHAS) if DirAccess.dir_exists_absolute(PASTA_DAS_MINHAS) else PackedStringArray()
	for nome in minhas:
		if nome.get_extension().to_lower() in ["mp3", "ogg"]:
			lista.append({"arquivo": PASTA_DAS_MINHAS.path_join(nome), "bpm": 100, "letra": []})
	var arquivo: String = Trilha.sortear(lista.map(func(ficha: Dictionary) -> String: return ficha.arquivo), ultimo_forro)
	ultimo_forro = arquivo
	var escolhida: Dictionary = lista.filter(func(ficha: Dictionary) -> bool: return ficha.arquivo == arquivo)[0]
	if arquivo.begins_with("user://"):
		escolhida.som = AudioStreamMP3.load_from_file(arquivo) if arquivo.to_lower().ends_with("mp3") else AudioStreamOggVorbis.load_from_file(arquivo)
		if escolhida.som == null:  # arquivo estragado
			escolhida = lista[0]
	if not escolhida.has("som"):
		escolhida.som = carregar(escolhida.arquivo)
	return escolhida


func abrir_minhas_musicas() -> void:
	DirAccess.make_dir_recursive_absolute(PASTA_DAS_MINHAS)
	OS.shell_open(ProjectSettings.globalize_path(PASTA_DAS_MINHAS))


# --- Fala --------------------------------------------------------------------

# A voz de quem está doente passa por um canal próprio, que a estraga e a entrega ao canal da voz.
# Rouca: a corda vocal inchada raspa, e perde o grave limpo. Entupida: o nariz fechado corta o agudo.
func canal_de_doente(nome: String) -> void:
	AudioServer.add_bus()
	var qual := AudioServer.bus_count - 1
	AudioServer.set_bus_name(qual, nome)
	AudioServer.set_bus_send(qual, "Voz")
	if nome == "Rouca":
		var raspa := AudioEffectDistortion.new()
		raspa.mode = AudioEffectDistortion.MODE_OVERDRIVE
		raspa.drive = 0.32
		raspa.keep_hf_hz = 5200.0
		raspa.post_gain = -4.0
		AudioServer.add_bus_effect(qual, raspa)
		var sem_grave := AudioEffectHighPassFilter.new()
		sem_grave.cutoff_hz = 240.0
		AudioServer.add_bus_effect(qual, sem_grave)
	else:
		var fechado := AudioEffectLowPassFilter.new()
		fechado.cutoff_hz = 1500.0
		fechado.resonance = 0.75
		AudioServer.add_bus_effect(qual, fechado)


# Ajusta quem toca à doença de quem fala. Quem está bom fala como sempre.
func com_a_voz_de(tocador: Node, quem: String) -> void:
	var voz: Dictionary = doentes.get(quem, {})
	tocador.pitch_scale = voz.get("tom", 1.0)
	tocador.volume_db = -float(voz.get("baixa", 0.0))
	tocador.bus = "Entupida" if voz.get("entupida", 0.0) > 0.5 else "Rouca" if voz.get("rouca", 0.0) > 0.28 else "Voz"


# Cada fala já vem gravada, com a voz de quem fala, por ferramentas/gerar_vozes.py.
# Devolve quantos segundos a fala dura.
func falar(quem: String, texto: String) -> float:
	return falar_em_fila(quem, [texto])


# Vários textos, um depois do outro.
func falar_em_fila(quem: String, textos: Array) -> float:
	calar()
	com_a_voz_de(boca, quem)
	var segundos := 0.0
	for texto: String in textos:
		var arquivo := gravacao_de(quem, texto)
		if ResourceLoader.exists(arquivo):
			var gravacao: AudioStream = load(arquivo)
			fila.append(gravacao)
			segundos += gravacao.get_length() / boca.pitch_scale
			dita = textos[0]
	if not fila.is_empty():
		falar_o_proximo()
	elif textos[0] != "...":  # reticências são silêncio
		balbuciar(quem, textos[0])
	return segundos


# Quem passa na rua fala de onde está: longe é baixo, e de lado soa num ouvido só.
func falar_na_rua(lugar: Node3D, quem: String, texto: String) -> float:
	var arquivo := gravacao_de(quem, texto)
	if alguem_fala() or not ResourceLoader.exists(arquivo):
		return 0.0
	boca_da_rua = AudioStreamPlayer3D.new()
	boca_da_rua.stream = load(arquivo)
	com_a_voz_de(boca_da_rua, quem)
	boca_da_rua.unit_size = 6.0
	boca_da_rua.max_distance = 25.0
	boca_da_rua.position.y = 1.6
	boca_da_rua.finished.connect(boca_da_rua.queue_free)
	lugar.add_child(boca_da_rua)
	boca_da_rua.play()
	dita = texto
	return boca_da_rua.stream.get_length() / boca_da_rua.pitch_scale


func alguem_fala() -> bool:
	return boca.playing or (is_instance_valid(boca_da_rua) and boca_da_rua.playing)


# A gravação que serve para quem está jogando: no feminino, com a voz dela e com o nome certo.
# Quando essa não existe, fica a de sempre. É melhor ouvir "doutor" que não ouvir nada.
func gravacao_de(quem: String, texto: String) -> String:
	# Os testes leem este arquivo antes de a Partida existir, então ela é procurada só na hora de falar.
	var partida := get_node("/root/Partida")
	var ela: bool = partida.e_ela()
	var padrao: String = Dupla.NOMES[int(ela)]
	var dito := texto
	if partida.meu_nome() != padrao:
		dito = sem_nome.get(texto, texto)
	if ela:
		dito = dela.get(dito, dito).replace(Dupla.NOMES[Dupla.ELE], padrao)
		if quem == Dupla.NOMES[Dupla.ELE]:
			quem = padrao
		# As mesmas palavras, mas com a voz dela no lugar da voz dele, dentro da fala de outra pessoa.
		var com_ela := arquivo_da_fala(quem + " e Teresa", dito)
		if ResourceLoader.exists(com_ela):
			return com_ela
	var arquivo := arquivo_da_fala(quem, dito)
	return arquivo if ResourceLoader.exists(arquivo) else arquivo_da_fala(voz_de_sempre(quem), texto)


func voz_de_sempre(quem: String) -> String:
	return Dupla.NOMES[Dupla.ELE] if quem == Dupla.NOMES[Dupla.ELA] else quem


# O nome do arquivo é uma conta feita com quem fala e o texto. O gerador faz a mesma.
static func arquivo_da_fala(quem: String, texto: String) -> String:
	return FALAS % (quem + "|" + texto).md5_text()


# Um texto com {nome} serve a muita gente. O nome é gravado à parte, uma vez por pessoa, e entra no meio.
static func pedacos(texto: String, nome: String) -> Array[String]:
	var lista: Array[String] = []
	for parte: String in texto.replace("{nome}", "|" + nome + "|").split("|"):
		parte = parte.strip_edges().lstrip("., ")
		if parte != "":
			lista.append(parte)
	return lista


func falar_o_proximo() -> void:
	if not fila.is_empty():
		boca.stream = fila.pop_front()
		boca.play()


# Fala nova, ainda sem gravação: sílabas sem sentido, no ritmo do texto.
func balbuciar(quem: String, texto: String) -> void:
	var minha := fala_atual
	var tom := 0.8 + (quem.hash() % 70) / 100.0  # sempre o mesmo para a mesma pessoa
	for i in mini(ceili(texto.length() / 3.0), 45):
		if minha != fala_atual:
			return
		var silaba := AudioStreamPlayer.new()
		silaba.stream = carregar("silaba%d" % randi_range(0, SILABAS - 1))
		silaba.bus = "Voz"
		silaba.volume_db = -8.0
		silaba.pitch_scale = tom * randf_range(0.9, 1.12)
		add_child(silaba)
		silaba.finished.connect(silaba.queue_free)
		silaba.play()
		await get_tree().create_timer(randf_range(0.09, 0.14)).timeout


func calar() -> void:
	fala_atual += 1
	dita = ""
	fila.clear()
	boca.stop()
	if is_instance_valid(boca_da_rua):
		boca_da_rua.stop()
		boca_da_rua.queue_free()  # uma conversa cala a rua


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
	if arquivo.get_value("tela", "cheia", false):
		mudar_tela_cheia(true)


func guardar_opcoes() -> void:
	var arquivo := ConfigFile.new()
	for canal in CANAIS:
		arquivo.set_value("som", canal, volumes[canal])
	arquivo.set_value("tela", "cheia", tela_cheia)
	arquivo.save(ARQUIVO_DE_OPCOES)
