extends Node3D
# A maleta do doutor quando ela não está na mão. G solta e pega, e E também pega, de perto.
# Ela é uma só: quem solta pode ser um irmão, e quem pega, o outro. Onde ela está fica em Partida.maleta.

const AO_ALCANCE := 1.8  # metros
const NA_CONSULTA := 4.0  # metros: deixada perto do doente, ela conta como estar com você
const AO_LADO := Vector3(-0.5, 0, 0.3)  # metros: à direita e um pouco à frente, do lado da mão que a leva
const ALTURA := 0.17  # do chão ao meio da maleta
const PASSO := 0.7  # metros

var vila: Node3D
var textos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/maleta.json"))
var placa := Label3D.new()  # o nome em cima, para achar de longe


func comecar(dona: Node3D) -> void:
	vila = dona
	# A mesma que o boneco leva na mão, copiada.
	var copia: Node3D = vila.jogador.boneco.get_node("%Maleta").duplicate()
	copia.transform = Transform3D.IDENTITY
	copia.show()
	add_child(copia)
	placa.text = "Maleta"
	placa.position.y = 0.55
	placa.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	placa.pixel_size = 0.004
	placa.font_size = 40
	placa.outline_size = 12
	placa.modulate = Color("ffe08a")
	add_child(placa)
	arrumar()


# Põe o mundo de acordo com a partida: na mão ou no chão.
func arrumar() -> void:
	vila.jogador.boneco.tem_maleta = Partida.com_maleta()
	visible = not Partida.com_maleta()
	if visible:
		global_position = Partida.maleta.lugar
		rotation.y = Partida.maleta.giro


func longe() -> float:
	return vila.distancia(self)


# De mãos livres e com os pés no chão. Dentro da casa dos outros, a maleta não sai da mão.
func pode(em_visita := false) -> bool:
	var medico: CharacterBody3D = vila.jogador
	return medico.ativo and not vila.conversando and not vila.ocupado and vila.na_mao == null and medico.cavalo == null \
		and not medico.nadando and (em_visita or not vila.moradas.dentro) and not vila.tiroteio.ligado and not vila.perigo.encerrado \
		and not vila.dupla.trocando and vila.campo.pesca.estado == ""


# O botão do celular só aparece quando faz alguma coisa.
func serve() -> bool:
	return pode() and (Partida.com_maleta() or longe() <= AO_ALCANCE)


func alvos() -> Array[Dictionary]:
	if Partida.com_maleta():
		return []
	return [{"no": self, "dica": textos.pegar, "acao": pegar, "alcance": AO_ALCANCE, "cede": 0.2}]


func _unhandled_input(evento: InputEvent) -> void:
	if vila == null or not evento.is_action_pressed("maleta"):
		return
	get_viewport().set_input_as_handled()
	usar()


func usar() -> void:
	if not pode():
		if not vila.conversando:
			vila.noticias.text = textos.agora_nao
	elif Partida.com_maleta():
		soltar()
	elif longe() <= AO_ALCANCE:
		pegar()
	else:
		vila.noticias.text = textos.longe.format({"passos": roundi(longe() / PASSO)})


func soltar() -> void:
	var medico: CharacterBody3D = vila.jogador
	await vila.agir(func() -> void:
		await abaixar(1.0)
		Partida.maleta = {"lugar": lugar_no_chao(), "giro": medico.boneco.global_rotation.y}
		arrumar()
		Som.tocar("madeira", self, 1.3, -8.0)
		await abaixar(0.0))
	vila.noticias.text = textos.soltou
	Partida.guardar()


func pegar() -> void:
	await vila.agir(func() -> void:
		await vila.gestos.virar(vila.jogador.boneco, global_position)
		await abaixar(1.0)
		Partida.maleta = {}
		arrumar()
		await abaixar(0.0))
	vila.noticias.text = textos.pegou
	Partida.guardar()


func abaixar(quanto: float) -> void:
	vila.jogador.boneco.posando = true
	await vila.gestos.abaixar(quanto, 0.3)
	vila.jogador.boneco.posando = quanto > 0


# Do lado da mão, se não houver parede. Uma linha para baixo diz a altura do chão ali.
func lugar_no_chao() -> Vector3:
	var medico: CharacterBody3D = vila.jogador
	var aqui := medico.global_position
	var ali: Vector3 = aqui + AO_LADO.rotated(Vector3.UP, medico.boneco.global_rotation.y)
	if bate(aqui + Vector3.UP * 0.5, ali + Vector3.UP * 0.5):
		ali = aqui
	var chao := bate(ali + Vector3.UP * 0.8, ali + Vector3.DOWN * 1.5)
	ali.y = chao.position.y if chao else aqui.y
	return ali + Vector3.UP * ALTURA


func bate(de: Vector3, ate: Vector3) -> Dictionary:
	var linha := PhysicsRayQueryParameters3D.create(de, ate, 1, [vila.jogador.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(linha)


# No começo da consulta, com a tela preta: a que ficou ao lado do doente volta para a mão.
func trazer_para(doente: Node3D) -> void:
	if not Partida.com_maleta() and global_position.distance_to(doente.global_position) <= NA_CONSULTA:
		Partida.maleta = {}
		arrumar()
