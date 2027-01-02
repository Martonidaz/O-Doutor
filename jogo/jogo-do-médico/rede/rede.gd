extends Node
# Jogar junto: liga este aparelho a outros e mostra na vila os doutores que estão neles.
# O Godot cria um só, com o nome Rede, e ele continua vivo quando a vila recomeça de manhã.
# Aqui fica a conexão: quem está junto, o corpo de cada um e as frases prontas.
# A vila em comum está em rede/junta.gd, e quem anda na rua, em rede/vultos.gd.

const Regras = preload("res://regras/rede.gd")
const GuardaRoupa = preload("res://regras/guarda_roupa.gd")
const Companheiro = preload("res://rede/companheiro.gd")
const Sala = preload("res://rede/sala.gd")
const Segundo = preload("res://regras/segundo.gd")
const DE_PORTA_EM_PORTA := 4  # uma em cada quatro perguntas vai também a cada endereço da rede
const Companhia = preload("res://regras/companhia.gd")
const PACIENCIA := 8.0  # segundos à espera de uma vila que não responde

const PACIENCIA_LONGE := 15.0

signal mudou  # a conexão, a lista de quem está junto ou a de vilas achadas

enum { SOZINHO, ENTRANDO, VISITA, DONO }

var arquivo := Segundo.pasta() + "rede.cfg"
var textos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/rede.json"))
var estado := SOZINHO
var nome := Regras.NOME_COMUM
var ultimo_endereco := ""
var recado := ""  # o que aconteceu por último, para o painel contar
var outros := {}  # número de cada um na rede: a ficha dele
var corpos := {}  # número de cada um na rede: o boneco dele na vila
var achadas := {}  # endereço: o anúncio da vila aberta ali

var busca := PacketPeerUDP.new()  # quem procura pergunta por aqui; quem abriu responde por aqui
var procurando := false
var numero := 0  # o sorteio que reconhece a mesma vila achada por dois caminhos
var minha_ficha := {}
var ultima_foto := PackedFloat32Array()
var desde_a_foto := 0.0
var desde_a_ficha := 0.0
var desde_a_pergunta := 0.0
var perguntas := 0  # quantas já saíram nesta procura
var esperando := 0.0
var servidor := Regras.SERVIDOR
var abrindo := false  # esperando o servidor dar a sala
var junta := preload("res://rede/junta.gd").new()
var vultos := preload("res://rede/vultos.gd").new()
var tratos := preload("res://rede/tratos.gd").new()
var cenas := preload("res://rede/cenas.gd").new()
var ao_lado := preload("res://rede/ao_lado.gd").new()
var identidade := ""  # sorteada uma vez por aparelho. Não diz quem joga: só separa um doutor do outro na mesma vila


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS  # com o menu aberto, os outros continuam andando
	junta.name = "Junta"  # o nome precisa ser o mesmo em todos os aparelhos
	add_child(junta)
	vultos.name = "Vultos"
	add_child(vultos)
	tratos.name = "Tratos"
	add_child(tratos)
	cenas.name = "Cenas"
	add_child(cenas)
	add_child(ao_lado)
	multiplayer.peer_connected.connect(chegou)
	multiplayer.peer_disconnected.connect(partiu)
	multiplayer.connected_to_server.connect(entrou)
	multiplayer.connection_failed.connect(func() -> void:
		if not pela_internet():  # lá, quem sabe o motivo é olhar_a_sala
			sair(textos.nao_respondeu))
	multiplayer.server_disconnected.connect(func() -> void:
		if not pela_internet():
			sair(textos.fechou))
	if Segundo.e_o_segundo():
		DirAccess.make_dir_recursive_absolute(Segundo.pasta())
	var guardado := ConfigFile.new()
	guardado.load(arquivo)
	nome = Regras.limpar_nome(str(guardado.get_value("rede", "nome", nome)))
	ultimo_endereco = str(guardado.get_value("rede", "endereco", ""))
	identidade = str(guardado.get_value("rede", "identidade", ""))
	if identidade == "":
		identidade = Crypto.new().generate_random_bytes(8).hex_encode()
		if Segundo.e_o_segundo():
			nome = textos.ao_lado.nome_comum
		guardar()


func _exit_tree() -> void:
	Partida.da_casa = {}  # o jogo está fechando, e a partida já foi guardada
	desligar()


func junto() -> bool:
	return estado in [VISITA, DONO]


func mudar_nome(novo: String) -> void:
	nome = Regras.limpar_nome(novo)
	guardar()


func guardar() -> void:
	var guardado := ConfigFile.new()
	guardado.set_value("rede", "nome", nome)
	guardado.set_value("rede", "endereco", ultimo_endereco)
	guardado.set_value("rede", "identidade", identidade)
	guardado.save(arquivo)


# --- Abrir, entrar e sair ----------------------------------------------------

func abrir() -> bool:
	desligar()
	var ponte := ENetMultiplayerPeer.new()
	if ponte.create_server(Regras.PORTA, Regras.GENTE - 1) != OK:
		sair(textos.porta_ocupada)
		return false
	multiplayer.multiplayer_peer = ponte
	estado = DONO
	recado = ""
	numero = randi()
	# No Android, é este aviso que deixa o aparelho ouvir uma pergunta feita à rede toda.
	busca.set_broadcast_enabled(true)
	busca.bind(Regras.PORTA_DA_BUSCA, "0.0.0.0")  # se não der, ainda se entra pelo endereço
	mudou.emit()
	return true


# Para quem está em outra casa. O código da sala é o endereço: quem o tem, entra.
func abrir_na_internet() -> bool:
	return ligar_ao_servidor(Sala.sortear_codigo(), true)


func ligar_ao_servidor(codigo: String, dono: bool) -> bool:
	desligar()
	var ponte := Sala.new()
	if ponte.ligar(servidor, codigo, dono) != OK:
		sair(textos.sem_servidor)
		return false
	multiplayer.multiplayer_peer = ponte
	abrindo = dono
	estado = ENTRANDO
	recado = ""
	esperando = PACIENCIA_LONGE
	mudou.emit()
	return true


func pela_internet() -> bool:
	return multiplayer.multiplayer_peer is Sala


func codigo_da_sala() -> String:
	return multiplayer.multiplayer_peer.codigo if pela_internet() else ""


# O servidor respondeu, recusou ou caiu?
func olhar_a_sala() -> void:
	var ponte: Sala = multiplayer.multiplayer_peer
	match ponte.conexao:
		MultiplayerPeer.CONNECTION_CONNECTED:
			if abrindo:
				abrindo = false
				estado = DONO
				mudou.emit()
		MultiplayerPeer.CONNECTION_DISCONNECTED:
			if abrindo and ponte.motivo == Sala.OCUPADA:
				abrir_na_internet()  # o código sorteado já era de outra sala: sorteia de novo
			else:
				sair(motivo(ponte))


func motivo(ponte: Sala) -> String:
	return textos.get({Sala.DONO_SAIU: "fechou", Sala.CHEIA: "sala_cheia", Sala.NAO_EXISTE: "sala_nao_existe", Sala.TIRADO: "outra_versao"}.get(ponte.motivo, ""),
		textos.caiu if junto() else textos.sem_servidor)


func entrar(texto: String) -> bool:
	var codigo := Sala.ler_codigo(texto)
	if codigo != "" and servidor != "":
		return ligar_ao_servidor(codigo, false)
	var endereco := Regras.ler_endereco(texto)
	if endereco.is_empty():
		sair(textos.endereco_errado)
		return false
	desligar()
	var ponte := ENetMultiplayerPeer.new()
	if ponte.create_client(endereco.onde, endereco.porta) != OK:
		sair(textos.nao_respondeu)
		return false
	multiplayer.multiplayer_peer = ponte
	estado = ENTRANDO
	recado = ""
	esperando = PACIENCIA
	ultimo_endereco = texto.strip_edges()
	guardar()
	mudou.emit()
	return true


func entrou() -> void:
	estado = VISITA
	mudou.emit()


func sair(porque := "") -> void:
	var estava := junto()
	desligar(porque)
	recado = porque
	if estava and porque != "":
		anunciar(porque)
	mudou.emit()


func desligar(porque := "") -> void:
	parar_de_procurar()
	estado = SOZINHO
	abrindo = false
	if not multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	tratos.largar()  # devolve o que estava na mesa antes de a partida mudar
	cenas.largar()
	outros.clear()
	for corpo: Node in corpos.values():
		if is_instance_valid(corpo):
			corpo.queue_free()
	corpos.clear()
	minha_ficha = {}
	vultos.largar()
	junta.largar(porque)


# --- Procurar na rede da casa ------------------------------------------------

func procurar() -> void:
	if estado != SOZINHO or procurando:
		return
	achadas.clear()
	busca.set_broadcast_enabled(true)
	procurando = busca.bind(0, "0.0.0.0") == OK  # 0 pede qualquer porta livre
	desde_a_pergunta = INF
	perguntas = 0


func parar_de_procurar() -> void:
	busca.close()
	procurando = false


# O painel fechou. Quem abriu a vila continua respondendo a quem procura.
func parar_de_procurar_se_sozinho() -> void:
	if estado == SOZINHO:
		parar_de_procurar()


func ouvir_a_busca() -> void:
	while busca.is_bound() and busca.get_available_packet_count() > 0:
		var bytes := busca.get_packet()
		var de := busca.get_packet_ip()
		if estado == DONO:
			if bytes == Regras.PERGUNTA.to_utf8_buffer():
				busca.set_dest_address(de, busca.get_packet_port())
				busca.put_packet(Regras.anuncio(nome, outros.size() + 1, numero).to_utf8_buffer())
			continue
		var anuncio := Regras.ler_anuncio(bytes)
		if anuncio.is_empty() or achadas.get(de) == anuncio:
			continue
		if achadas.has(de) or not achadas.values().any(func(outra: Dictionary) -> bool: return outra.numero == anuncio.numero):
			achadas[de] = anuncio
			mudou.emit()


func perguntar() -> void:
	var meus := IP.get_local_addresses()
	var lista := Regras.onde_perguntar(meus)
	if perguntas % DE_PORTA_EM_PORTA == 0:
		lista.append_array(Regras.porta_em_porta(meus))
	perguntas += 1
	for onde in lista:
		busca.set_dest_address(onde, Regras.PORTA_DA_BUSCA)
		busca.put_packet(Regras.PERGUNTA.to_utf8_buffer())


# --- Quem chega e quem parte -------------------------------------------------

func chegou(quem: int) -> void:
	minha_ficha = ficha()
	vultos.esquecer_o_que_contei()
	apresentar.rpc_id(quem, Regras.VERSAO, minha_ficha)


func partiu(quem: int) -> void:
	if outros.has(quem):
		anunciar(textos.partiu.format(outros[quem]))
	outros.erase(quem)
	junta.partiu(quem)
	tratos.partiu(quem)
	cenas.partiu(quem)
	tratos.quem_mudou()
	if is_instance_valid(corpos.get(quem)):
		corpos[quem].queue_free()
	corpos.erase(quem)
	mudou.emit()


@rpc("any_peer", "call_remote", "reliable")
func apresentar(versao: int, vinda: Dictionary) -> void:
	var quem := multiplayer.get_remote_sender_id()
	if versao != Regras.VERSAO:
		if estado == DONO:
			multiplayer.multiplayer_peer.disconnect_peer(quem)
		elif quem == 1:
			sair.call_deferred(textos.outra_versao)
		return
	var nova := not outros.has(quem)
	outros[quem] = Regras.conferir_ficha(vinda)
	if is_instance_valid(corpos.get(quem)):
		corpos[quem].vestir(outros[quem])
	tratos.quem_mudou()
	if nova:
		anunciar(textos.chegou.format(outros[quem]))
	mudou.emit()


# Uma foto perdida não faz falta, porque a próxima já vem. Por isso esta vai sem garantia, e mais depressa.
@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func mover(foto: PackedFloat32Array) -> void:
	var corpo: Variant = corpos.get(multiplayer.get_remote_sender_id())
	if is_instance_valid(corpo) and Regras.foto_serve(foto):
		corpo.receber(foto)


# Só vai o número da frase. Assim ninguém escreve o que quiser na tela do outro.
@rpc("any_peer", "call_remote", "reliable")
func dizer(qual: int) -> void:
	var quem := multiplayer.get_remote_sender_id()
	if not outros.has(quem) or qual < 0 or qual >= textos.frases.size():
		return
	anunciar(textos.disse.format({"nome": outros[quem].nome, "frase": textos.frases[qual]}))
	if is_instance_valid(corpos.get(quem)):
		corpos[quem].falar(textos.frases[qual])


# --- A cada quadro -----------------------------------------------------------

func _process(delta: float) -> void:
	ouvir_a_busca()
	if pela_internet():
		olhar_a_sala()
	if procurando:
		desde_a_pergunta += delta
		if desde_a_pergunta >= 1.0:
			desde_a_pergunta = 0.0
			perguntar()
	if estado == ENTRANDO:
		esperando -= delta
		if esperando <= 0.0:
			sair(textos.sem_servidor if pela_internet() else textos.nao_respondeu)
	if not junto():
		return
	desde_a_ficha += delta
	if desde_a_ficha >= 0.25:
		contar_quem_sou()
	var aqui := vila()
	if aqui == null:
		return
	mostrar_os_outros(aqui)
	desde_a_foto += delta
	if desde_a_foto >= 1.0 / (Regras.POR_SEGUNDO_LONGE if pela_internet() else Regras.POR_SEGUNDO) and not outros.is_empty():
		var foto := fotografar(aqui.jogador)
		# Parado, basta uma foto a cada meio segundo.
		if foto != ultima_foto or desde_a_foto >= 0.5:
			desde_a_foto = 0.0
			ultima_foto = foto
			mover.rpc(foto)


func contar_quem_sou() -> void:
	desde_a_ficha = 0.0
	var agora := ficha()
	if agora != minha_ficha:
		minha_ficha = agora
		apresentar.rpc(Regras.VERSAO, agora)
		tratos.quem_mudou()


# A vila, quando é ela que está na tela e já terminou de se montar.
func vila() -> Node3D:
	var cena := get_tree().current_scene
	return cena as Node3D if cena and cena.is_node_ready() and cena.has_node("Jogador") and "moradas" in cena else null


# De manhã a vila é montada de novo, e os bonecos dos outros vão embora com a antiga. Aqui eles voltam.
func mostrar_os_outros(aqui: Node3D) -> void:
	for quem: int in outros:
		if not is_instance_valid(corpos.get(quem)):
			var novo := Companheiro.new()
			aqui.add_child(novo)
			novo.vestir(outros[quem])
			corpos[quem] = novo
			if pela_internet():  # as fotos chegam mais espaçadas e com mais atraso
				novo.duracao = 2.0 / Regras.POR_SEGUNDO_LONGE
			var mapa: Control = aqui.get_node("%Minimapa")
			if not mapa.draw.is_connected(marcar_no_mapa):
				mapa.draw.connect(marcar_no_mapa)
		corpos[quem].visible = corpos[quem].tem_foto and outros[quem].onde == minha_ficha.get("onde") and outros[quem].onde != "fora"


func marcar_no_mapa() -> void:
	var aqui := vila()
	if aqui == null or aqui.jogador.global_position.x > 60:
		return
	for corpo: Variant in corpos.values():
		if is_instance_valid(corpo) and corpo.visible:
			aqui.get_node("%Minimapa").ponto(corpo.global_position, Companheiro.COR, 4.5, true)


# --- O que este aparelho conta aos outros ------------------------------------

func ficha() -> Dictionary:
	var minha := {"nome": nome, "roupa": GuardaRoupa.no_corpo(Partida), "montaria": "", "pelo": "", "onde": "fora", "usa": junta.meu_uso,
		"id": identidade, "fama": Partida.fama, "suspeita": Partida.suspeita,
		"namora": Partida.coracao.get("com", ""), "gostam": Partida.intimidade.duplicate()}
	var aqui := vila()
	if aqui == null:
		return minha
	if aqui.cena.tocando:  # em cena, só aparece quem está na mesma
		minha.onde = "fora" if cenas.plano.is_empty() or aqui.cena.cena.get("sem_medico", false) else "cena:" + cenas.plano.id
	elif aqui.moradas.dentro != "":
		minha.onde = "casa:" + aqui.moradas.dentro
	else:
		minha.onde = "em casa:" + identidade if aqui.jogador.global_position.x > 60 else "rua"
	var animal: Node3D = aqui.jogador.cavalo
	if animal:
		minha.montaria = animal.tipo
		minha.pelo = animal.cor.to_html(false) if "cor" in animal else ""
	return minha


# As juntas todas, e não o nome da ação: assim o outro vê andar, nadar, brigar e dançar sem código para cada um.
func fotografar(jogador: Node3D) -> PackedFloat32Array:
	var boneco: Node3D = jogador.boneco
	var lugar := jogador.global_position
	var tronco: Vector3 = boneco.get_node("%Tronco").rotation
	var andou := Vector2(jogador.velocity.x, jogador.velocity.z).length()
	var foto := PackedFloat32Array([lugar.x, lugar.y, lugar.z, boneco.position.y, boneco.agachado, andou,
		boneco.rotation.y, boneco.rotation.x, tronco.x, tronco.y])
	for junta in Regras.JUNTAS:
		var giro: Vector3 = boneco.get_node(junta).rotation
		foto.append_array(PackedFloat32Array([giro.x, giro.y, giro.z]))
	return foto


# --- Conversar e ir até o outro ----------------------------------------------

func anunciar(texto: String) -> void:
	var aqui := vila()
	if aqui:
		aqui.noticias.text = texto


# A tecla E perto de outro doutor. Quem pergunta é vila.gd.
func alvos() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for quem: int in corpos:
		if is_instance_valid(corpos[quem]) and corpos[quem].visible and outros.has(quem):
			lista.append({"no": corpos[quem], "dica": textos.dica.format(outros[quem]), "acao": conversar.bind(quem)})
	return lista


func conversar(quem: int) -> void:
	var aqui := vila()
	aqui.abrir_painel()
	tratos.abrir(quem)


# As frases prontas.
func frases(quem: int) -> void:
	var aqui := vila()
	var opcoes: Array[Dictionary] = []
	for i in textos.frases.size():
		opcoes.append({"texto": textos.frases[i], "acao": func() -> void:
			aqui.fechar_painel()
			if junto():
				dizer.rpc(i)
			aqui.noticias.text = textos.voce_disse.format({"frase": textos.frases[i]})})
	opcoes.append({"texto": textos.voltar, "acao": tratos.abrir.bind(quem), "sai": true})
	aqui.painel.mostrar(outros[quem].nome, "", opcoes)


# Devolve por que não dá, ou nada quando dá.
func impedimento(quem: int) -> String:
	var aqui := vila()
	if aqui == null or not is_instance_valid(corpos.get(quem)) or not corpos[quem].tem_foto or outros[quem].onde != "rua":
		return textos.ele_nao_esta_na_rua
	if aqui.conversando or aqui.tiroteio.ligado or aqui.cena.tocando or aqui.moradas.dentro != "" or aqui.jogador.global_position.x > 60:
		return textos.voce_nao_esta_na_rua
	if not Regras.pode_ir(corpos[quem].global_position.z, Partida.cidades_abertas):
		return textos.porteira_fechada
	return ""


func ir_ate(quem: int) -> void:
	if impedimento(quem) == "":
		var corpo: Node3D = corpos[quem]
		# Para ao lado dele, e não em cima. Ele pode andar enquanto a tela escurece: a conta é refeita na chegada.
		var ao_lado := func() -> Vector3: return corpo.global_position + corpo.boneco.global_basis.x.normalized() * 1.2
		vila().levar_para(ao_lado.call(), vila().jogador.braco.rotation.y, func() -> void:
			if is_instance_valid(corpo) and corpo.is_inside_tree():
				vila().jogador.global_position = ao_lado.call())
