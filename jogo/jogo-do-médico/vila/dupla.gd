extends Node3D
# Os dois protagonistas na vila. Um está na mão do jogador; o outro fica onde foi deixado, com a própria roupa.
# Trocar é como nos jogos de mundo aberto: a câmera sobe, a tela escurece e ela desce em cima do outro.

const Dupla = preload("res://regras/dupla.gd")
const GuardaRoupa = preload("res://regras/guarda_roupa.gd")
const Figurino = preload("res://vila/figurino.gd")
const Pessoa = preload("res://vila/pessoa.tscn")
const PERTO_DE_CASA := Vector3(5.1, 0, -19.4)  # na primeira vila: ao lado da porta, sem tapar a entrada
const NA_CHEGADA := Vector3(2.4, 0, 1.0)  # nas outras: a dois passos de onde o dia começa
const FOLGA := 0.7  # metros livres em volta de quem espera
const ALTO := 24.0  # metros: até onde a câmera sobe
const DE_CIMA := -1.35  # radianos: quase a prumo
const SUBIDA := 0.7  # segundos
const DESCIDA := 0.9

var vila: Node3D
var textos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/dupla.json"))
var outro: Node3D = Pessoa.instantiate()  # o corpo de quem não está jogando
var cidade := 0  # onde ele ficou
var trocando := false


func comecar(dona: Node3D) -> void:
	vila = dona
	cidade = Partida.cidade
	outro.cor_chapeu = vila.jogador.boneco.cor_chapeu
	outro.cor_pele = vila.jogador.boneco.cor_pele
	add_child(outro)
	vestir()
	outro.ficar_na_rua()
	# A física só responde depois do primeiro quadro dela.
	for i in 2:
		if not is_inside_tree():
			return
		await get_tree().physics_frame
	if is_inside_tree():
		esperar_em(lugar_livre(PERTO_DE_CASA if cidade == 0 else vila.na_rua + NA_CHEGADA))


func vestir() -> void:
	Figurino.arrumar(outro, GuardaRoupa.no_corpo_do_outro(Partida))


func esperar_em(lugar: Vector3, giro := 0.0) -> void:
	outro.global_position = lugar
	outro.rotation = Vector3(0, giro, 0)


# Se há parede, gente ou bicho no ponto escolhido, procura em volta, cada vez mais longe.
func lugar_livre(perto_de: Vector3) -> Vector3:
	var busca := PhysicsShapeQueryParameters3D.new()
	busca.shape = SphereShape3D.new()
	busca.shape.radius = FOLGA
	busca.collision_mask = 1 | 2 | 4
	busca.exclude = [outro.corpo.get_rid()]
	for volta in 5:
		for i in maxi(1, volta * 6):
			var ponto := perto_de + Vector3(volta * 0.9, 0, 0).rotated(Vector3.UP, TAU * i / maxi(1, volta * 6))
			busca.transform.origin = ponto + Vector3.UP * (FOLGA + 0.2)
			if get_world_3d().direct_space_state.intersect_shape(busca, 1).is_empty():
				return ponto
	return perto_de


func alvos() -> Array[Dictionary]:
	return [{"no": outro, "dica": textos.falar.format({"nome": Dupla.nome_do_outro(Partida.dupla)}), "alcance": 2.0, "cede": 0.3,
		"acao": conversar}]


# Os irmãos não se chamam de doutor.
func conversar() -> void:
	var ela_fala := not Partida.e_ela()
	vila.prosear(outro, "Irmã" if ela_fala else "Irmão", textos.prosa_dela if ela_fala else textos.prosa_dele)
	vila.legenda.text = vila.legenda.text.replace("Irmã:" if ela_fala else "Irmão:", Dupla.nome_do_outro(Partida.dupla) + ":")


# --- A troca -----------------------------------------------------------------

func _unhandled_input(evento: InputEvent) -> void:
	if vila and evento.is_action_pressed("trocar"):
		get_viewport().set_input_as_handled()
		if pode():
			trocar()
		elif not vila.conversando:
			vila.noticias.text = textos.agora_nao


# Ninguém troca no meio de uma briga, de uma conversa, de uma visita ou com alguém para levar.
func pode() -> bool:
	var medico: CharacterBody3D = vila.jogador
	return not trocando and not vila.relogio.virando and medico.ativo and not vila.conversando and not vila.ocupado and vila.na_mao == null \
		and medico.cavalo == null and not medico.nadando and medico.guarda_ha < 0 and medico.destino == Vector3.INF \
		and not vila.moradas.dentro and vila.andancas.gruta == null and not vila.tiroteio.ligado and not vila.perigo.encerrado \
		and vila.perigo.briga.adversario() == null and not vila.perigo.roda.ligada and not vila.perigo.perseguido() \
		and vila.perigo.escolha.opcoes.is_empty() and vila.campo.pesca.estado == "" and vila.borboleta.socorro.queima <= 0 \
		and Partida.levando.is_empty() and not vila.missoes.leva_alguem()


func trocar() -> void:
	trocando = true
	vila.largar_prosa()
	vila.legenda.text = ""
	vila.frase_atual += 1
	Som.calar()
	vila.ocio.largar(true)
	vila.conversando = true
	vila.jogador.ativo = false
	vila.jogador.velocity = Vector3.ZERO
	var braco: SpringArm3D = vila.jogador.braco
	var antes := {"longe": braco.spring_length, "altura": braco.rotation.x, "barreira": braco.collision_mask}
	Som.tocar("folhas", null, 0.6, -6.0)
	if not em_casa(vila.jogador.global_position):  # dentro de casa há um teto
		braco.collision_mask = 0
		await voar(braco, ALTO, DE_CIMA, SUBIDA, Tween.EASE_IN)
	await vila.escurecer(1.0)
	virar_o_outro()
	var na_rua := not em_casa(vila.jogador.global_position)
	braco.collision_mask = 0 if na_rua else antes.barreira
	braco.spring_length = ALTO if na_rua else antes.longe
	braco.rotation.x = DE_CIMA if na_rua else antes.altura
	vila.escurecer(0.0)
	apresentar()
	if na_rua:
		await voar(braco, antes.longe, antes.altura, DESCIDA, Tween.EASE_OUT)
	braco.collision_mask = antes.barreira
	vila.jogador.ativo = true
	vila.conversando = false
	trocando = false
	Partida.guardar()


# No escuro: os dois trocam de lugar, de corpo e de roupa.
func virar_o_outro() -> void:
	var medico: CharacterBody3D = vila.jogador
	var meu_lugar := medico.global_position
	var meu_giro: float = medico.boneco.global_rotation.y
	var minha_cidade: int = Partida.cidade
	var destino := outro.global_position
	var giro := outro.global_rotation.y
	esperar_em(meu_lugar, meu_giro)
	medico.global_position = destino
	medico.boneco.rotation.y = giro
	medico.braco.rotation.y = giro - PI  # a câmera fica nas costas
	medico.exausto = false
	Partida.trocar_de_protagonista()
	if cidade != minha_cidade:
		vila.mudar_de_cidade(cidade, false)
	cidade = minha_cidade
	vestir()
	vila.caminhos.morar_junto()
	vila.caminhos.arrumar()
	vila.bau.arrumar()
	vila.bau.avisar_a_vila()


func voar(braco: SpringArm3D, longe: float, altura: float, segundos: float, jeito: Tween.EaseType) -> void:
	var voo := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(jeito).set_parallel()
	voo.tween_property(braco, "spring_length", longe, segundos)
	voo.tween_property(braco, "rotation:x", altura, segundos)
	await voo.finished


func apresentar() -> void:
	vila.noticias.text = textos.agora.format({"nome": Partida.meu_nome()})


static func em_casa(lugar: Vector3) -> bool:
	return lugar.x > 60
