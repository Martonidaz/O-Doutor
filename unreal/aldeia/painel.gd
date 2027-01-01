extends Control
# O painel de conversa, sem as teclas e sem o tamanho das letras, que são do motor.
# recorta telas/painel.gd: esperar ajudar mostrar pedir_nome nome_escrito

var saida: Button
var espera := 0.0
var espera_toda := 0.0
var ao_cansar: Callable


# O motor chama a cada quadro, enquanto o painel está aberto.
func passar(delta: float) -> void:
	if espera <= 0.0 or not visible:
		return
	espera -= delta
	%Paciencia.value = espera / espera_toda
	if espera <= 0.0:
		ao_cansar.call()
