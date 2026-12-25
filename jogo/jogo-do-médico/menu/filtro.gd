extends CanvasLayer
# Um vidro na frente de tudo: acerta o brilho, o contraste e as cores de quem é daltônico.
# Copiar a tela custa um pouco no celular, então o vidro só existe quando alguma opção saiu do original.

const MODOS := {"nao": 0, "protanopia": 1, "deuteranopia": 2, "tritanopia": 3}

var vidro := ColorRect.new()


func _init() -> void:
	layer = 120  # acima dos menus e dos botões de toque
	process_mode = PROCESS_MODE_ALWAYS
	vidro.set_anchors_preset(Control.PRESET_FULL_RECT)
	vidro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vidro.material = ShaderMaterial.new()
	vidro.material.shader = preload("res://menu/filtro.gdshader")
	add_child(vidro)
	hide()


func acertar(valores: Dictionary) -> void:
	visible = valores.daltonico != "nao" or valores.brilho != 1.0 or valores.contraste != 1.0
	vidro.material.set_shader_parameter("modo", MODOS[valores.daltonico])
	vidro.material.set_shader_parameter("brilho", valores.brilho)
	vidro.material.set_shader_parameter("contraste", valores.contraste)
