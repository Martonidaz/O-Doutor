extends Label
# Conta quantos quadros o computador desenha por segundo. Começa escondido: F3 ou as opções mostram.

const AQUECIMENTO := 3  # segundos ignorados no começo, enquanto o jogo carrega

var quadros := 0
var tempo := 0.0
var segundos := 0
var pior := INF


func _ready() -> void:
	visible = Preferencias.valores.medidor
	Preferencias.mudou.connect(func(_nome: String) -> void: visible = Preferencias.valores.medidor)


func _process(delta: float) -> void:
	quadros += 1
	tempo += delta
	if tempo < 1.0:
		return
	var por_segundo := quadros / tempo
	segundos += 1
	if segundos > AQUECIMENTO:
		pior = minf(pior, por_segundo)
	mostrar(por_segundo)
	quadros = 0
	tempo = 0.0


func mostrar(por_segundo: float) -> void:
	var tela := get_window().size
	var texto_pior := "medindo..." if pior == INF else str(roundi(pior))
	text = "%d quadros por segundo (%.1f ms cada)\nPior segundo: %s\n%d x %d, %s\nF3 esconde" % [
		roundi(por_segundo), 1000.0 / por_segundo, texto_pior,
		tela.x, tela.y, RenderingServer.get_video_adapter_name()]


func _unhandled_key_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("medidor"):
		Preferencias.mudar("medidor", not visible)
