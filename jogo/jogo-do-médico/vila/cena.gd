extends Node3D
# Conta a história: monta o elenco, move a câmera, mostra as falas e guarda a escolha.

const Historia = preload("res://regras/historia.gd")
const Pessoa = preload("res://vila/pessoa.tscn")
const Cavalo = preload("res://vila/cavalo.gd")
const Materiais = preload("res://vila/materiais.gd")
const LUGARES := {
	"praca": Vector3(0, 0, 6),
	"entrada": Vector3(-14, 0, -36),
	"estrada": Vector3(0, 0, 30),
	"acampamento": Vector3(22, 0, 82),
	"venda": Vector3(13, 0, 32),
	"olaria": Vector3(-14, 0, 31),
}
const LUGAR_DO_MEDICO := Vector3(-3.0, 0, 1.7)

signal terminou
signal avancou

var vila: Node3D
var historia: Dictionary
var cena: Dictionary
var atores := {}  # o nome de cada um e o boneco dele
var fichas := {}
var palco := Node3D.new()  # tudo o que é só desta cena
var tocando := false


func _ready() -> void:
	add_child(palco)


func comecar(dona: Node3D) -> void:
	vila = dona
	historia = JSON.parse_string(FileAccess.get_file_as_string("res://textos/historia.json"))
	cena = Historia.proxima(historia.cenas, Partida)
	if cena.is_empty():
		return
	if cena.quando == "rua":
		Partida.ano = maxi(Partida.ano, int(cena.get("ano", 0)))
		montar()


func espera_na_rua() -> bool:
	return cena and cena.quando == "rua" and not tocando


func espera_a_noite() -> bool:
	return cena and cena.quando == "noite"


# --- Montar ------------------------------------------------------------------

func montar() -> void:
	palco.global_position = LUGARES[cena.lugar]
	for objeto: Dictionary in cena.objetos:
		por(objeto.tipo, Vector3(objeto.x, objeto.get("y", 0.0), objeto.z))
	for ficha: Dictionary in Historia.filtrar(cena.elenco, Partida.marcas):
		var ator := Pessoa.instantiate()
		palco.add_child(ator)
		if ficha.has("como"):
			# Quem já mora na vila empresta a roupa, e some da rua enquanto está aqui.
			var morador: Node3D = vila.get_node("Moradores").get_node(ficha.como)
			for campo: String in ["cor_roupa", "cor_calca", "cor_pele", "cor_chapeu", "usa_chapeu", "usa_saia", "usa_veu"]:
				ator.set(campo, morador.get(campo))
			morador.visible = false
		for campo: String in ficha.get("veste", {}):
			var valor: Variant = ficha.veste[campo]
			ator.set(campo, Color(valor) if valor is String else valor)
		ator.scale = Vector3.ONE * float(ficha.get("escala", 1.0))
		ator.position = Vector3(ficha.x, ficha.get("y", 0.0), ficha.z)
		if ficha.has("deitado"):
			# Deitar é girar um quarto de volta: a cabeça vai para o fundo da cena.
			ator.posando = true
			ator.rotation.x = -PI / 2
			ator.position += Vector3(0, float(ficha.deitado) + 0.12, 0.85 * ator.scale.x)
		atores[ficha.id] = ator
		fichas[ficha.id] = ficha
	if cena.quando == "rua":
		var sinal := Label3D.new()
		sinal.name = "Sinal"
		sinal.text = "!"
		sinal.font_size = 160
		sinal.outline_size = 30
		sinal.modulate = Color("ffd76a")
		sinal.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sinal.pixel_size = 0.006
		sinal.position.y = 3.0
		palco.add_child(sinal)


func por(tipo: String, lugar: Vector3) -> void:
	var madeira := Materiais.madeira(Color("5a3f2a"))
	match tipo:
		"caixao":
			vila.get_node("Mapa").bloco(Vector3(0.75, 0.12, 2.1), lugar + Vector3(0, 0.55, 0), madeira, false, palco)
			for x: float in [-0.36, 0.36]:
				vila.get_node("Mapa").bloco(Vector3(0.05, 0.3, 2.1), lugar + Vector3(x, 0.72, 0), madeira, false, palco)
			for z: float in [-0.8, 0.8]:
				vila.get_node("Mapa").bloco(Vector3(0.8, 0.5, 0.08), lugar + Vector3(0, 0.25, z), madeira, false, palco)
		"esteira":
			vila.get_node("Mapa").bloco(Vector3(0.95, 0.06, 2.1), lugar + Vector3(0, 0.05, 0), Materiais.pano(Color("b8975a")), false, palco)
		"trouxa":
			var pano := SphereMesh.new()
			pano.radius = 0.24
			pano.height = 0.36
			forma(pano, Materiais.pano(Color("b9a27a")), lugar + Vector3(0, 0.17, 0))
		"gaiola":
			for i in 10:
				var angulo := TAU * i / 10
				var vareta := vila.get_node("Mapa").bloco(Vector3(0.012, 0.3, 0.012), lugar + Vector3(cos(angulo) * 0.13, 0.17, sin(angulo) * 0.13), madeira, false, palco) as MeshInstance3D
				vareta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			for y: float in [0.02, 0.33]:
				var fundo := CylinderMesh.new()
				fundo.top_radius = 0.15 if y < 0.1 else 0.04
				fundo.bottom_radius = 0.15
				fundo.height = 0.03 if y < 0.1 else 0.1
				forma(fundo, madeira, lugar + Vector3(0, y, 0))
		"casa":
			var casa := preload("res://vila/casa.tscn").instantiate()
			casa.cor_parede = Color("e3c069")
			casa.cor_detalhe = Color("2f5d50")
			palco.add_child(casa)
			casa.position = lugar
		"pipa":
			var papel := BoxMesh.new()
			papel.size = Vector3(0.5, 0.5, 0.012)
			var pipa := forma(papel, Materiais.pano(Color("c8323a")), lugar)
			pipa.rotation = Vector3(-0.5, 0.2, PI / 4)
			for i in 6:
				var laco := forma(papel, Materiais.pano(Color("f0d060")), lugar + Vector3(0.08 * sin(i * 2.0), -0.36 - 0.03 * i, 0.4 + 0.13 * i))
				laco.scale = Vector3(0.16, 0.12, 1)
		"grade":
			for i in 11:
				vila.get_node("Mapa").bloco(Vector3(0.05, 2.3, 0.05), lugar + Vector3(-1.5 + 0.3 * i, 1.15, 0), Materiais.madeira(Color("38322e")), false, palco)
			for y: float in [0.1, 1.2, 2.3]:
				vila.get_node("Mapa").bloco(Vector3(3.1, 0.07, 0.07), lugar + Vector3(0, y, 0), Materiais.madeira(Color("38322e")), false, palco)
		"urna":
			vila.get_node("Mapa").bloco(Vector3(0.6, 0.7, 0.5), lugar + Vector3(0, 0.35, 0), madeira, false, palco)
			vila.get_node("Mapa").bloco(Vector3(0.4, 0.32, 0.32), lugar + Vector3(0, 0.86, 0), Materiais.madeira(Color("a8743c")), false, palco)
			vila.get_node("Mapa").bloco(Vector3(0.2, 0.01, 0.03), lugar + Vector3(0, 1.025, 0), Materiais.cal(Color("1c1512")), false, palco)
		"fogueira":
			vila.fogueira(palco, lugar)
		"bode":
			# O mesmo corpo do cavalo, em tamanho de bode, com chifres.
			var bode := Cavalo.new()
			bode.cor = Color("d8cfc0")
			bode.de_sela = false
			palco.add_child(bode)
			bode.position = lugar
			bode.scale = Vector3(0.5, 0.48, 0.42)
			bode.rotation.y = 0.5
			for lado: float in [-1.0, 1.0]:
				var chifre := CylinderMesh.new()
				chifre.top_radius = 0.01
				chifre.bottom_radius = 0.05
				chifre.height = 0.42
				var osso := forma(chifre, Materiais.madeira(Color("4a4036")), Vector3.ZERO)
				osso.reparent(bode.pescoco, false)
				osso.position = Vector3(0.08 * lado, 0.88, 0.2)
				osso.rotation_degrees = Vector3(-45, 0, -18 * lado)


func forma(malha: Mesh, material: Material, lugar: Vector3) -> MeshInstance3D:
	var nova := MeshInstance3D.new()
	nova.mesh = malha
	nova.material_override = material
	nova.position = lugar
	palco.add_child(nova)
	return nova


# --- Tocar -------------------------------------------------------------------

# Do cartão com o título até a escolha. Quem chama usa await.
func tocar() -> void:
	tocando = true
	var jogador: CharacterBody3D = vila.jogador
	var de_onde := jogador.global_position
	vila.abrir_painel()
	await vila.escurecer(1.0)
	if cena.quando == "noite":
		Partida.ano = maxi(Partida.ano, int(cena.get("ano", 0)))
		montar()
	esconder_a_rua(true)
	if cena.quando == "noite" or cena.get("tempo", "") == "sangue":
		# De noite, uma luz fraca do lado da plateia, como a ribalta de um teatro.
		var ribalta := OmniLight3D.new()
		ribalta.light_color = Color("ffd9a8")
		ribalta.light_energy = 0.9
		ribalta.omni_range = 9.0
		ribalta.position = Vector3(-1.2, 2.6, 4.2)
		palco.add_child(ribalta)
	if palco.has_node("Sinal"):
		palco.get_node("Sinal").hide()
	jogador.velocity = Vector3.ZERO
	jogador.global_position = palco.global_position + LUGAR_DO_MEDICO
	jogador.boneco.rotation.y = atan2(-LUGAR_DO_MEDICO.x, -LUGAR_DO_MEDICO.z)
	jogador.boneco.visible = cena.get("tempo", "") != "lembranca"
	vila.ceu.marcar(cena.hora, cena.get("tempo", vila.tempo_de_hoje()), true)
	Som.musica(cena.get("musica", "tensao" if cena.quando == "noite" else "vila"))
	if cena.get("forro", false):
		vila.forro.comecar(palco.global_position + Vector3(0, 0, -4.5))
	vila.painel.deitar(true)
	filmar({"quem": "", "plano": "geral"}, 0.0)
	await vila.cartao(cena.capitulo, cena.titulo, cena.get("epigrafe", ""), 2.6 if cena.has("epigrafe") else 1.6)
	await vila.escurecer(0.0)
	await falas(cena.passos)
	var resultado := await escolher()
	await falas(resultado.passos)
	vila.painel.hide()
	if resultado.has("final"):
		await vila.escurecer(1.0)
		await vila.cartao(resultado.final, resultado.epilogo, "", 9.0)
		var lembrados: Array = historia.epilogos.keys().filter(func(marca: String) -> bool: return marca in Partida.marcas)
		await vila.cartao("", "\n".join(lembrados.map(func(marca: String) -> String: return historia.epilogos[marca])), historia.fim, 12.0)
	Partida.viver(cena, resultado)
	for ator in atores.values():
		vila.gestos.calar(ator)
	if cena.has("depois") and not resultado.get("sem_depois", false):
		vila.fechar_painel()
		vila.forro.parar()  # os pares correm, e a praça fica para as balas
		vila.painel.deitar(false)
		await vila.tiroteio.comecar(palco.global_position)
		vila.abrir_painel()
	await vila.escurecer(1.0)
	vila.painel.deitar(false)
	vila.gestos.camera.v_offset = 0.0
	jogador.boneco.show()
	vila.forro.parar()
	palco.queue_free()
	palco = Node3D.new()
	add_child(palco)
	cena = {}
	tocando = false
	esconder_a_rua(false)
	jogador.global_position = de_onde
	vila.fechar_painel()
	terminou.emit()


func esconder_a_rua(escondida: bool) -> void:
	for nome: String in ["Gente", "Moradores", "Interface/Minimapa", "Interface/Objetivo", "Interface/Noticias", "Interface/Controles"]:
		var no: Node = vila.get_node(nome)
		no.visible = not escondida
		no.process_mode = PROCESS_MODE_DISABLED if escondida else PROCESS_MODE_INHERIT
	for alguem: Node3D in vila.cultura.pessoas:
		alguem.visible = not escondida
	if is_instance_valid(vila.pacientes):
		vila.pacientes.visible = not escondida
	if not escondida:
		for morador in vila.get_node("Moradores").get_children():
			morador.visible = morador.name != "Inacia" or Partida.dia > 1


func falas(passos: Array) -> void:
	for passo: Dictionary in Historia.filtrar(passos, Partida.marcas):
		var ficha: Dictionary = fichas.get(passo.quem, {"nome": "Bento"})
		var ator: Node3D = atores.get(passo.quem, vila.jogador.boneco)
		if passo.has("plano") or ator != vila.jogador.boneco:
			filmar(passo, 0.6)
		if passo.has("som"):
			Som.tocar(passo.som)
		if passo.has("sentar"):
			levantar(atores[passo.sentar])
		if not ator.posando and ator != vila.jogador.boneco:
			vila.gestos.falar(ator)
		var voz: Array = ficha.get("voz", vila.VOZES.get(ficha.get("como", ""), [0.95, false]))
		Som.falar(passo.fala, voz[0], voz[1])
		var opcoes: Array[Dictionary] = [{"texto": historia.seguir, "acao": avancou.emit}]
		vila.painel.mostrar(ficha.nome, passo.fala, opcoes)
		await avancou
		if ator != vila.jogador.boneco:
			vila.gestos.calar(ator)
	Som.calar()


func escolher() -> Dictionary:
	var escolhida := {}
	var opcoes: Array[Dictionary] = []
	for escolha: Dictionary in Historia.filtrar(cena.escolhas, Partida.marcas):
		var texto: String = escolha.texto
		if escolha.has("convencer"):
			texto += "     (%s: %d%%)" % ["medicina" if escolha.convencer is String else "convencer", Partida.chance_na_cena(escolha.convencer)]
		var pode: bool = Partida.dinheiro >= int(escolha.get("custo", 0)) and (Partida.tem_tonico() or not escolha.get("precisa_garrafa", false))
		opcoes.append({"texto": texto, "ativa": pode, "acao": func() -> void:
			escolhida.merge(escolha)
			avancou.emit()})
	filmar({"quem": "", "plano": "geral"}, 1.0)
	vila.painel.mostrar(cena.titulo, historia.pergunta, opcoes)
	await avancou
	if escolhida.has("convencer") and not Partida.tentar(escolhida.convencer):
		return escolhida.falha
	return escolhida


# A câmera fica do lado da plateia, como num palco.
func filmar(passo: Dictionary, tempo: float) -> void:
	var plano: String = passo.get("plano", passo.quem)
	var alvo := palco.global_position + Vector3(0, float(cena.get("alto", 1.0)), 0)
	var de := alvo + Vector3(0.6, 1.1, float(cena.get("longe", 5.2)))
	if plano == "medico" or plano == "Bento":
		alvo = vila.jogador.global_position + Vector3.UP * 1.55
		de = alvo + Vector3(1.5, 0.1, -1.3)
	elif atores.has(plano):
		var ator: Node3D = atores[plano]
		alvo = ator.get_node("%Pescoco").global_position + ator.global_basis.y.normalized() * 0.12
		de = alvo + (Vector3(0.9, 1.1, 1.3) if absf(ator.rotation.x) > 0.5 else Vector3(0.35, 0.12, 2.0))
	var fim := Transform3D(Basis.IDENTITY, de).looking_at(alvo)
	# A legenda cobre a parte de baixo, então a câmera desce e o assunto sobe na tela.
	vila.gestos.camera.v_offset = -0.15 * de.distance_to(alvo)
	vila.gestos.filmar(fim, 0.0, tempo)


func levantar(ator: Node3D) -> void:
	var susto := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	susto.tween_property(ator, "rotation:x", 0.0, 0.45)
	susto.tween_property(ator, "position", Vector3(ator.position.x, 0.0, 0.55), 0.45)
