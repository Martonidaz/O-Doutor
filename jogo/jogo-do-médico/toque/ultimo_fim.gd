extends PanelContainer
# Só nas versões de teste do Android. Quando o jogo fecha sozinho, o Android guarda o motivo.
# Na vez seguinte, este aviso mostra o motivo e deixa copiar o relatório.

const PASSOS := "user://passos.txt"  # o que o jogo fazia, uma linha a cada dois segundos
const VISTO := "user://ultimo_fim_visto.txt"  # a hora do último fechamento já mostrado
const TENTANDO := "user://ultimo_fim_tentando.txt"
const LINHAS := 15
# Os números vêm da classe ApplicationExitInfo, do Android.
const MOTIVOS := {
	2: "o sistema mandou parar",
	3: "faltou memória",
	4: "erro no Java",
	5: "erro no motor ou na placa de vídeo",
	6: "o jogo parou de responder",
	9: "gastou recursos demais",
}

var relatorio := ""
var passos: Array[String] = []
var relogio := 0.0


static func serve() -> bool:
	return OS.get_name() == "Android" and OS.is_debug_build()


func _ready() -> void:
	hide()
	if not serve():
		set_process(false)
		return
	var antes := FileAccess.get_file_as_string(PASSOS)
	# Se a própria consulta derrubar o jogo, o arquivo sobra, e ela não é feita de novo.
	if FileAccess.file_exists(TENTANDO):
		return
	FileAccess.open(TENTANDO, FileAccess.WRITE).close()
	relatorio = ler_do_android()
	DirAccess.remove_absolute(TENTANDO)
	if relatorio != "":
		relatorio += "\n\nÚltimos passos (hora, cena, quadros, memória em MB):\n" + antes
		mostrar()


# Anota onde o jogo estava. Se ele fechar, o arquivo fica.
func _process(delta: float) -> void:
	relogio += delta
	if relogio < 2.0:
		return
	relogio = 0.0
	var cena := get_tree().current_scene
	var medico := cena.get_node_or_null("Jogador") if cena else null
	passos.append("%s %s%s %d %d" % [
		Time.get_time_string_from_system(), cena.name if cena else &"-",
		" a cavalo" if medico and medico.cavalo else "",
		Engine.get_frames_per_second(), memoria_em_uso()])
	if passos.size() > LINHAS:
		passos.pop_front()
	var arquivo := FileAccess.open(PASSOS, FileAccess.WRITE)
	if arquivo:
		arquivo.store_string("\n".join(passos))


# Toda a memória do jogo, contada pelo sistema: inclui a do motor e a da placa de vídeo.
static func memoria_em_uso() -> int:
	var arquivo := FileAccess.open("/proc/self/status", FileAccess.READ)
	if arquivo == null:
		return 0
	for i in 60:
		var linha := arquivo.get_line()
		if linha.begins_with("VmRSS:"):
			return int(linha) / 1024  # int() pega só os algarismos; o sistema conta em KB
	return 0


# Pergunta ao Android por que o jogo fechou nas últimas vezes. Vazio se nada novo aconteceu.
func ler_do_android() -> String:
	var ponte: Object = Engine.get_singleton("AndroidRuntime") if Engine.has_singleton("AndroidRuntime") else null
	if ponte == null:
		return ""
	var versao: Object = JavaClassWrapper.wrap("android.os.Build$VERSION")
	if versao == null or int(versao.SDK_INT) < 30:  # esta consulta existe desde o Android 11
		return ""
	var contexto: Object = ponte.getApplicationContext()
	var gerente: Object = contexto.getSystemService("activity")
	if gerente == null:
		return ""
	var fins: Object = gerente.getHistoricalProcessExitReasons(contexto.getPackageName(), 0, 5)
	if fins == null:
		return ""
	var visto := int(FileAccess.get_file_as_string(VISTO)) if FileAccess.file_exists(VISTO) else 0
	var mais_novo := visto
	var linhas: Array[String] = []
	var rastro := ""
	# toArray, porque "get" e outros nomes do Java já têm outro sentido no Godot.
	var lista: Variant = fins.toArray()
	if not lista is Array:
		return ""
	for fim: Object in lista:
		var hora := int(fim.getTimestamp())
		var motivo := int(fim.getReason())
		if hora <= visto or not MOTIVOS.has(motivo):
			continue
		mais_novo = maxi(mais_novo, hora)
		linhas.append("%s: %s (motivo %d, sinal %d, %d MB). %s" % [
			Time.get_datetime_string_from_unix_time(hora / 1000, true), MOTIVOS[motivo], motivo,
			int(fim.getStatus()), int(fim.getRss()) / 1024, str(fim.getDescription())])
		if rastro == "":
			rastro = ler_rastro(fim, int(versao.SDK_INT))
	if linhas.is_empty():
		return ""
	var arquivo := FileAccess.open(VISTO, FileAccess.WRITE)
	if arquivo:
		arquivo.store_string(str(mais_novo))
	return "%s, Android %s, %s\n%s\n\n%s" % [
		OS.get_model_name(), OS.get_version(), RenderingServer.get_video_adapter_name(), "\n".join(linhas), rastro]


# O rastro diz em que função o jogo caiu. Vem em formato binário: aqui ficam só os pedaços de texto.
func ler_rastro(fim: Object, android: int) -> String:
	if android < 33:  # readAllBytes existe desde o Android 13
		return ""
	var fluxo: Object = fim.getTraceInputStream()
	if fluxo == null:
		return ""
	var bytes: Variant = fluxo.readAllBytes()
	return textos_de(bytes) if bytes is PackedByteArray else ""


static func textos_de(bytes: PackedByteArray) -> String:
	var linhas: Array[String] = []
	var atual := PackedByteArray()
	for byte in bytes.slice(0, 60000):
		if byte >= 32 and byte < 127:
			atual.append(byte)
			continue
		if atual.size() >= 6:
			linhas.append(atual.get_string_from_ascii())
		atual.clear()
	return "\n".join(linhas).left(6000)


func mostrar() -> void:
	theme = preload("res://menu/tema.tres")
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 14)
	add_child(coluna)
	var texto := Label.new()
	texto.custom_minimum_size.x = 620
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.text = "Versão de teste: o jogo fechou sozinho.\n\n%s\n\nToque em Copiar e cole na conversa com o Claude." % relatorio.left(420)
	coluna.add_child(texto)
	var copiar := Button.new()
	copiar.text = "Copiar o relatório"
	copiar.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(relatorio)
		copiar.text = "Copiado")
	coluna.add_child(copiar)
	var fechar := Button.new()
	fechar.text = "Fechar"
	fechar.pressed.connect(hide)
	coluna.add_child(fechar)
	show()
