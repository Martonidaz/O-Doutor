@tool
extends "res://vila/pessoa.gd"
# Um morador que reage ao médico quando ele passa perto.

const Movimento = preload("res://regras/movimento.gd")
const Tempo = preload("res://regras/tempo.gd")
const PERTO := 5.0  # metros

var frase := ""
var evita := false
var atento := false  # numa conversa: quem manda no corpo são os gestos
var medico: Node3D
var fala := Label3D.new()


func _ready() -> void:
	super()
	fala.position.y = 2.15
	fala.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	fala.pixel_size = 0.004
	fala.font_size = 48
	fala.outline_size = 14
	fala.autowrap_mode = TextServer.AUTOWRAP_WORD
	fala.width = 700
	fala.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	fala.hide()
	fala.visibility_range_begin = 2.5  # colada na câmera, a fala taparia a tela
	add_child(fala)
	if not Engine.is_editor_hint():
		ficar_na_rua()


# A vila chama uma vez por dia, com a faixa da fama ou da honra.
func preparar(frases: Dictionary, faixa: String, quem: Node3D) -> void:
	frase = frases[faixa]
	evita = faixa == "baixa"
	medico = quem


func _process(delta: float) -> void:
	super(delta)
	fala.visible = fala.visible and not atento
	if medico == null or atento:
		return
	var ate_ele := medico.global_position - global_position
	var perto := ate_ele.length() < PERTO
	fala.visible = perto
	fala.text = Tempo.saudar(frase, medico.get_parent().ceu.hora)
	if perto:
		# Quem confia olha para o médico. Quem não confia dá as costas.
		var direcao := -ate_ele if evita else ate_ele
		rotation.y = lerp_angle(rotation.y, Movimento.giro_para(direcao), Movimento.suavizar(5.0, delta))
