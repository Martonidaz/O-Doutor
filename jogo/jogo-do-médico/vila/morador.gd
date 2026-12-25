@tool
extends "res://vila/pessoa.gd"
# Um morador que reage ao médico quando ele passa perto.

const Movimento = preload("res://regras/movimento.gd")
const Tempo = preload("res://regras/tempo.gd")
const PERTO := 5.0  # metros
const DESCANSO := 25.0  # segundos até cumprimentar de novo

var nome := ""
var frase := ""
var novidade := ""  # um comentário sobre a roupa do médico, dito uma vez só
var calado := 0.0  # segundos até poder falar de novo
var legenda := 0.0  # segundos que o texto ainda fica na tela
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
func preparar(chamado: String, frases: Dictionary, faixa: String, quem: Node3D) -> void:
	nome = chamado
	frase = frases[faixa]
	evita = faixa == "baixa"
	medico = quem


func _process(delta: float) -> void:
	super(delta)
	calado -= delta
	legenda -= delta
	fala.visible = legenda > 0 and not atento
	if medico == null or atento:
		return
	var ate_ele := medico.global_position - global_position
	var perto := ate_ele.length() < PERTO
	if perto and calado <= 0 and is_visible_in_tree() and not Som.alguem_fala():
		cumprimentar()
	if perto:
		# Quem confia olha para o médico. Quem não confia dá as costas.
		var direcao := -ate_ele if evita else ate_ele
		rotation.y = lerp_angle(rotation.y, Movimento.giro_para(direcao), Movimento.suavizar(5.0, delta))


# O texto aparece só enquanto a pessoa fala.
func cumprimentar() -> void:
	calado = DESCANSO
	fala.text = novidade if novidade else Tempo.saudar(frase, medico.get_parent().ceu.hora)
	novidade = ""
	legenda = maxf(3.0, Som.falar_na_rua(self, nome, fala.text))
	fala.layers = 0 if Preferencias.ja_se_ouve(fala.text) else 1
