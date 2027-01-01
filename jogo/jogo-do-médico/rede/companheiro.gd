extends Node3D
# O doutor de outro aparelho, como ele aparece nesta vila: só o corpo. Ninguém esbarra nele.

const Regras = preload("res://regras/rede.gd")
const Pessoa = preload("res://vila/pessoa.tscn")
const Figurino = preload("res://vila/figurino.gd")
const Cavalo = preload("res://vila/cavalo.gd")
const Veiculo = preload("res://vila/veiculo.gd")
const COR := Color("ffb84a")
# Um pouco mais que o tempo entre duas fotos. Se uma atrasa, ele ainda está andando e não dá tranco.
const DURACAO := 1.5 / Regras.POR_SEGUNDO

var boneco := Pessoa.instantiate()
var placa := Label3D.new()
var fala := Label3D.new()
var animal: Node3D
var montaria := ""
var pelo := ""
var tem_foto := false
var antes: PackedFloat32Array  # como ele estava na tela quando a última foto chegou
var depois: PackedFloat32Array  # a última foto
var atual: PackedFloat32Array  # como ele está na tela agora
var tempo := 0.0
var falta_falar := 0.0


func _ready() -> void:
	hide()
	# As mesmas cores do Bento, em jogador.tscn.
	boneco.cor_chapeu = Color(0.114, 0.102, 0.102)
	boneco.cor_pele = Color(0.753, 0.553, 0.4)
	boneco.tem_maleta = true
	add_child(boneco)
	boneco.posando = true  # quem mexe nas juntas são as fotos
	boneco.luta = 2
	for letreiro: Label3D in [placa, fala]:
		letreiro.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		letreiro.font_size = 48
		letreiro.pixel_size = 0.004
		letreiro.outline_size = 14
		letreiro.outline_modulate = Color("1d1512")
		add_child(letreiro)
	placa.modulate = COR
	placa.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED  # nome de gente não se traduz
	fala.width = 700.0
	fala.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fala.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM


func vestir(ficha: Dictionary) -> void:
	placa.text = ficha.nome
	Figurino.arrumar(boneco, ficha.roupa)
	if ficha.montaria == montaria and ficha.pelo == pelo:
		return
	montaria = ficha.montaria
	pelo = ficha.pelo
	if animal:
		animal.queue_free()
		animal = null
	if montaria == "":
		return
	if montaria in ["carroca", "charrete", "velocipede"]:
		animal = Veiculo.new()
		animal.tipo = montaria
	elif montaria == "jumento":
		animal = Cavalo.jumento(Color(pelo))
	else:
		animal = Cavalo.new()
		animal.cor = Color(pelo)
	add_child(animal)
	if animal.corpo:
		animal.corpo.collision_layer = 0  # nem o cavalo dele segura alguém


func receber(foto: PackedFloat32Array) -> void:
	antes = atual if tem_foto else foto
	depois = foto
	tempo = 0.0
	if not tem_foto:
		tem_foto = true
		atual = foto


func falar(frase: String) -> void:
	fala.text = frase
	falta_falar = 3.0 + frase.length() / 13.0


func _process(delta: float) -> void:
	falta_falar -= delta
	fala.visible = falta_falar > 0.0
	if not tem_foto:
		return
	tempo += delta
	atual = Regras.entre(antes, depois, minf(tempo / DURACAO, 1.0))
	posar(atual, delta)


func posar(foto: PackedFloat32Array, delta: float) -> void:
	global_position = Regras.lugar(foto)
	por_no_boneco(boneco, foto)
	if animal:
		animal.rotation.y = foto[Regras.GIRO]
		animal.animar(foto[Regras.ANDOU], delta)
	var topo := foto[Regras.ALTO] + 2.0
	placa.position.y = topo
	fala.position.y = topo + 0.32


# Serve também para quem anda na rua de outro aparelho: rede/vulto.gd.
static func por_no_boneco(qual: Node3D, foto: PackedFloat32Array) -> void:
	qual.position.y = foto[Regras.ALTO]
	qual.agachado = clampf(foto[Regras.AGACHADO], 0.0, 1.0)
	qual.rotation = Vector3(foto[Regras.TOMBO], foto[Regras.GIRO], 0)
	qual.curvatura = foto[Regras.TRONCO]
	qual.torcao = foto[Regras.TRONCO + 1]
	for i in Regras.JUNTAS.size():
		var onde := Regras.MEMBROS + i * 3
		qual.get_node(Regras.JUNTAS[i]).rotation = Vector3(foto[onde], foto[onde + 1], foto[onde + 2])
