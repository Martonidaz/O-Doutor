extends "res://vila/gente.gd"
# Alguém da rua que é pensado em outro aparelho. Aqui ele só repete os movimentos que chegam pela rede.
# Ele continua sendo gente: dá para esbarrar e bater nele, e a pancada vai para o aparelho que pensa por ele.

const Regras = preload("res://regras/rede.gd")
const Companheiro = preload("res://rede/companheiro.gd")
const DURACAO := 0.15  # segundos entre uma foto e a outra, com folga para uma que atrase

var de_quem := 0  # o aparelho que pensa por ele
var numero := 0  # o número dele lá
var era := ""  # o papel dele lá. Aqui ele é "vulto", e nada na vila o confunde com um dos daqui
var sem_noticia := 0.0
var tem_foto := false
var antes: PackedFloat32Array
var depois: PackedFloat32Array
var atual: PackedFloat32Array
var tempo := 0.0
var parado: Node3D  # o boneco que ele deixou no lugar


func _ready() -> void:
	super()
	papel = "vulto"
	alheia = true  # se ele briga, a briga não é com este doutor
	boneco.posando = true
	boneco.luta = 2
	hide()


func conhecer(ficha: Dictionary) -> void:
	if ficha.get("papel") is String and PAPEIS.has(ficha.papel) and era != ficha.papel:
		era = ficha.papel
		if era == "morador" and ficha.get("quem") is String:
			levantar_do_lugar(ficha.quem)
		vestir(ficha.roupa)
	if ficha.get("arma") is String and DANO_DA_ARMA.has(ficha.arma) and ficha.arma != arma:
		empunhar(ficha.arma)
	estado = "caido" if ficha.get("caido") == true else "passear"


# Um morador entrou numa briga lá. Aqui, o boneco parado dele sai do lugar enquanto isso.
func levantar_do_lugar(id: String) -> void:
	var vila: Node3D = medico.get_parent()
	quem = id
	parado = vila.perigo.rixa.valentes.get(id, vila.moradas.na_rua(id) if vila.moradas.fichas.has(id) else null)
	if is_instance_valid(parado) and parado.visible:
		parado.hide()
	else:
		parado = null


func _exit_tree() -> void:
	if is_instance_valid(parado):
		parado.show()


func receber(foto: PackedFloat32Array) -> void:
	antes = atual if tem_foto else foto
	depois = foto
	tempo = 0.0
	sem_noticia = 0.0
	if not tem_foto:
		tem_foto = true
		atual = foto
		show()


func _physics_process(delta: float) -> void:
	if not tem_foto:
		return
	tempo += delta
	atual = Regras.entre(antes, depois, minf(tempo / DURACAO, 1.0))
	global_position = Regras.lugar(atual)
	Companheiro.por_no_boneco(boneco, atual)


func apanhar(empurrao: Vector3, dano := 1, fura := false, _de: Node3D = null) -> bool:
	if estado == "caido":
		return false
	Rede.vultos.bater(self, empurrao, dano, fura)
	Som.tocar("golpe", self)
	papel = era  # quem responde por esta pancada é este doutor
	if era in ["passante", "visita", "devoto", "soldado"]:
		foi_atingido.emit(self)
	papel = "vulto"
	return true


# O que se faria com alguém daqui não vale para ele: quem decide é o outro aparelho.
func contra_o_medico() -> bool:
	return false


func ficar_tonto(_segundos: float) -> void:
	pass


func segurar(_segundos: float) -> void:
	pass


func assustar() -> void:
	pass
