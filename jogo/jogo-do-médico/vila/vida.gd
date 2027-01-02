extends Node3D
# A vida dos moradores à vista de todos: quem trabalha na rua, quem conversa, quem briga,
# e os encontros que esperam o doutor: casamento, velório, partida e chegada.
# As contas estão em regras/vida.gd, e os textos em textos/vida.json.

const Vida = preload("res://regras/vida.gd")
const Pessoa = preload("res://vila/pessoa.tscn")
const Aparencia = preload("res://vila/aparencia.gd")
const Materiais = preload("res://vila/materiais.gd")
const Luta = preload("res://vila/luta.gd")
const Lugares = preload("res://regras/lugares.gd")

const NO_TRABALHO := 8  # gente trabalhando ao mesmo tempo, no computador
const NO_TRABALHO_DO_CELULAR := 4
const LONGE := 48.0  # metros: daqui para lá ninguém se mexe
const OUVE := 7.5  # metros: a que distância dois começam a conversar
const DESCANSO := Vector2(18.0, 34.0)  # segundos entre uma conversa e outra
# Onde param para conversar: longe do cavalo de Bento, das missões em que alguém é seguido e do caminho do gado.
const RODAS: Array[Vector3] = [Vector3(-6.2, 0, 20.2), Vector3(19.4, 0, 2.2), Vector3(-19.4, 0, -9.6)]
const BRIGA := Vector3(2.7, 0, 8.0)
const ALTAR := Vector3(0, 0, -23.7)
const SAIDA := Vector3(3.0, 0, 27.0)
const COVA := Vector3(0, 0, 3.4)  # a mais nova, medida do meio do cemitério
const FILEIRA: Array[float] = [0.0, 2.6, -2.6, 5.2, -5.2]  # as cinco covas da frente
const LIVRO := Vector3(3.6, 0, -24.4)
const POR_PAGINA := 7
const PRESENTE := 5
const LEITE := 3  # o que se deixa para a família no velório

# Cada pose: o ombro e o cotovelo de cada braço, quanto eles balançam, e o corpo.
# "e" é o braço esquerdo e "d" o direito: [ombro em graus, balanço do ombro, cotovelo, balanço do cotovelo].
# "juntos" faz os dois irem ao mesmo tempo. Sem ele, um vai enquanto o outro volta.
const POSES := {
	"lavar": {"e": [Vector3(-52, -8, -6), 16.0, -24.0, 16.0], "d": [Vector3(-52, -8, -6), 16.0, -24.0, 16.0], "curva": 0.5, "agacha": 0.35, "ritmo": 4.0},
	"martelar": {"e": [Vector3(-78, 0, 4), 34.0, -56.0, 26.0], "d": [Vector3(-42, -10, -8), 0.0, -50.0, 0.0], "curva": 0.2, "ritmo": 5.0},
	"vender": {"e": [Vector3(-50, 0, 0), 14.0, -40.0, 14.0], "d": [Vector3(-10, 0, 22), 2.0, -80.0, 0.0], "ritmo": 1.6},
	"puxar": {"e": [Vector3(-78, -14, -12), 28.0, -48.0, 20.0], "d": [Vector3(-78, -14, -12), 28.0, -48.0, 20.0], "curva": 0.14, "ritmo": 2.6},
	"benzer": {"e": [Vector3(-104, 0, 0), 16.0, -26.0, 12.0], "d": [Vector3(-10, -20, -18), 0.0, -92.0, 0.0], "curva": 0.1, "ritmo": 2.0},
	"cavar": {"e": [Vector3(-54, -10, -8), 26.0, -30.0, 12.0], "d": [Vector3(-38, -20, -16), 26.0, -44.0, 12.0], "juntos": true, "curva": 0.42, "mexe": 0.18, "ritmo": 2.4},
	"ensinar": {"e": [Vector3(-112, 26, 20), 10.0, -12.0, 8.0], "d": [Vector3(-30, -10, -6), 0.0, -84.0, 0.0], "ritmo": 1.4},
	"tanger": {"e": [Vector3(-116, 0, 10), 30.0, -24.0, 20.0], "d": [Vector3(0, 0, 8), 3.0, -8.0, 0.0], "ritmo": 1.8},
	"sentar": {"e": [Vector3(-34, -10, -8), 2.0, -52.0, 0.0], "d": [Vector3(-34, -10, -8), 2.0, -52.0, 0.0], "curva": 0.12, "senta": true, "ritmo": 0.9},
	"costurar": {"e": [Vector3(-40, -16, -12), 12.0, -88.0, 18.0], "d": [Vector3(-40, -16, -12), 0.0, -92.0, 0.0], "curva": 0.16, "senta": true, "ritmo": 2.6},
	"baralhar": {"e": [Vector3(-42, -18, -14), 5.0, -86.0, 10.0], "d": [Vector3(-42, -18, -14), 5.0, -86.0, 10.0], "curva": 0.1, "senta": true, "ritmo": 6.0},
	"ceifar": {"e": [Vector3(-56, 0, 0), 14.0, -20.0, 10.0], "d": [Vector3(-46, -14, -10), 8.0, -36.0, 8.0], "curva": 0.46, "gira": 0.4, "ritmo": 2.6},
	"varrer": {"e": [Vector3(-46, -8, -6), 8.0, -40.0, 8.0], "d": [Vector3(-30, -20, -16), 8.0, -66.0, 8.0], "juntos": true, "curva": 0.2, "gira": 0.3, "ritmo": 2.8},
	"tocar": {"e": [Vector3(-52, -26, -20), 14.0, -78.0, 26.0], "d": [Vector3(-66, 20, 14), 0.0, -78.0, 3.0], "curva": 0.06, "ritmo": 4.2},
	"amassar": {"e": [Vector3(-54, -8, -6), 12.0, -20.0, 14.0], "d": [Vector3(-54, -8, -6), 12.0, -20.0, 14.0], "curva": 0.3, "ritmo": 3.4},
	"medir": {"e": [Vector3(-84, -22, -14), 2.0, -92.0, 2.0], "d": [Vector3(-60, 10, 8), 6.0, -30.0, 6.0], "curva": 0.12, "ritmo": 0.8},
	"rezar": {"e": [Vector3(-34, -26, -22), 1.0, -108.0, 0.0], "d": [Vector3(-34, -26, -22), 1.0, -108.0, 0.0], "curva": 0.2, "ritmo": 0.8},
	"levar": {"e": [Vector3(-168, 0, 10), 2.0, -30.0, 0.0], "d": [Vector3(0, 0, 8), 14.0, -6.0, 0.0], "ritmo": 5.0},
	"ouvir": {"e": [Vector3(0, 0, 7), 2.0, -6.0, 2.0], "d": [Vector3(0, 0, 7), 2.0, -6.0, 2.0], "ritmo": 0.9},
	"esperar": {"e": [Vector3(-8, 0, 26), 1.0, -84.0, 0.0], "d": [Vector3(0, 0, 7), 2.0, -6.0, 2.0], "ritmo": 0.9},
}

var vila: Node3D
var textos: Dictionary
var na_lida := {}  # o id de quem está na rua por conta própria: {"boneco", "pose", "fase", "fixo"}
var rodas: Array[Dictionary] = []  # os pares de conversa: {"quem": [a, b], "falta": segundos, "briga": sim ou não}
var figurantes: Array[Node3D] = []  # convidados do casamento e do velório
var dublados: Array[Node3D] = []  # quem tem boneco fixo na praça e hoje está na capela ou no cemitério
var encontros: Array[Dictionary] = []  # onde o doutor aperta E: {"cena", "no"}
var escrivaninha: Node3D
var montado := ""  # o período para o qual a rua foi arrumada
var falando := false
var escondida := false


func comecar(dona: Node3D) -> void:
	vila = dona
	textos = Vida.ler().textos
	Vida.garantir(Partida)
	ver_os_corpos()
	if not Partida.vida_ligada:
		return
	escrivaninha = livro_da_vila()
	cruzes()


# Escreve em aparencia.gd o que o tempo fez com cada um. Quem se veste depois disto já sai mudado.
func ver_os_corpos() -> void:
	Aparencia.mudancas.clear()
	if not Partida.vida_ligada:
		return
	for id: String in Partida.povo.gente:
		if not id.begins_with("vizinho_"):
			Aparencia.mudancas[Aparencia.chave(Vida.nome(id))] = Vida.corpo(Partida, id)


# --- Arrumar a rua -----------------------------------------------------------

# A vila chama a cada pedaço do dia. Só refaz quando o período muda ou alguém deixou de poder estar ali.
func povoar() -> void:
	if not Partida.vida_ligada:
		return
	var agora: String = vila.moradas.quando()
	if agora == montado:
		for id: String in na_lida.keys():
			if ocupado(id):
				tirar(id)
		return
	if agora != montado and vila.conversando and montado != "":
		return  # ninguém some no meio de uma conversa
	montado = agora
	for id: String in na_lida.keys():
		tirar(id)
	for original in dublados:
		original.show()
	dublados.clear()
	for alguem in figurantes:
		alguem.queue_free()
	figurantes.clear()
	rodas.clear()
	encontros.clear()
	placas()
	if agora == "madrugada":
		return
	armar_encontros(agora)
	armar_rodas(agora)
	trabalhar(agora)
	vila.get_node("Mapa").so_de_perto(self)  # depois de tudo, para as ferramentas também sumirem de longe
	esconder(escondida)


# Está no consultório, numa cena da história ou de cama, esperando a visita do doutor.
func ocupado(id: String) -> bool:
	if not Vida.mora(Partida, id) or vila.moradas.em_cena(id):
		return true
	if Partida.tem_paciente() and Partida.fila[0] == Vida.posicao_na_fila(id):
		return true
	return vila.visitas.any(func(visita: Dictionary) -> bool: return visita.ficha.id == id)


func livre(id: String) -> bool:
	return Vida.pode_ir_a_rua(id) and not na_lida.has(id) and not ocupado(id)


func trabalhar(agora: String) -> void:
	var todos := Vida.moradores(Partida).filter(func(id: String) -> bool:
		return livre(id) and agora in Vida.ficha(id).get("trabalho", {}).get("quando", []) and Partida.povo.gente[id].luto == 0)
	# A mesma ordem o dia inteiro, e outra amanhã: assim todos aparecem, um dia ou outro.
	todos.sort_custom(func(a: String, b: String) -> bool: return hash(a + str(Partida.dia)) < hash(b + str(Partida.dia)))
	for id: String in todos.slice(0, NO_TRABALHO_DO_CELULAR if OS.has_feature("mobile") else NO_TRABALHO):
		var lida: Dictionary = Vida.ficha(id).trabalho
		var onde := Vector3.ZERO
		var giro: float = lida.olha
		if lida.lugar is String:  # trabalha na porta de casa
			var casa: Node3D = vila.moradas.casa_de(id)
			onde = casa.to_global(Vector3(1.75, 0, 3.0)) * Vector3(1, 0, 1)
			giro = casa.global_rotation.y
		else:
			onde = Vector3(lida.lugar[0], 0, lida.lugar[1])
		var novo := por_na_rua(id, onde, giro, lida.pose)
		if lida.has("ate"):
			novo.caminho = [onde, Vector3(lida.ate[0], 0, lida.ate[1])]
		ferramenta(novo.boneco, lida.pose)


func por_na_rua(id: String, onde: Vector3, giro: float, pose: String, por_cima := {}) -> Dictionary:
	var boneco := figura(Vida.nome(id), onde, giro, por_cima)
	boneco.ficar_na_rua()
	na_lida[id] = {"boneco": boneco, "pose": pose, "fase": randf() * TAU, "giro": giro, "caminho": []}
	if POSES[pose].get("senta", false):
		sentar(boneco)
	return na_lida[id]


func figura(nome: String, onde: Vector3, giro: float, por_cima := {}) -> Node3D:
	var boneco := Pessoa.instantiate()
	add_child(boneco)
	Aparencia.vestir(boneco, nome, por_cima)
	boneco.position = onde
	boneco.rotation.y = giro
	return boneco


func tirar(id: String) -> void:
	na_lida[id].boneco.queue_free()
	na_lida.erase(id)
	rodas = rodas.filter(func(roda: Dictionary) -> bool: return not id in roda.quem)


# Durante uma cena da história, a rua é só dela.
func esconder(sim: bool) -> void:
	escondida = sim
	visible = not sim
	process_mode = PROCESS_MODE_DISABLED if sim else PROCESS_MODE_INHERIT


# --- Ferramentas -------------------------------------------------------------

func bloco(onde: Node3D, tamanho: Vector3, lugar: Vector3, material: Material) -> MeshInstance3D:
	return vila.get_node("Mapa").bloco(tamanho, lugar, material, false, onde)


func tubo(onde: Node3D, em_cima: float, embaixo: float, altura: float, material: Material, lugar: Vector3) -> MeshInstance3D:
	return vila.comercio.tubo(onde, em_cima, embaixo, altura, material, lugar)


# Um banco baixo, e as pernas para a frente.
func sentar(boneco: Node3D) -> void:
	bloco(boneco, Vector3(0.46, 0.3, 0.4), Vector3(0, 0.62, -0.05), Materiais.madeira(Color("6d4a2e")))
	boneco.position.y -= 0.42
	for perna: String in ["%PernaE", "%PernaD"]:
		boneco.get_node(perna).rotation.x = -1.3


# O que a pessoa tem na mão ou na frente dela.
func ferramenta(boneco: Node3D, pose: String) -> void:
	var madeira := Materiais.madeira(Color("6d4a2e"))
	var ferro := Materiais.cal(Color("5a5a60"))
	var barro := Materiais.cal(Color("a8603a"))
	var mao: Node3D = boneco.get_node("%CotoveloE")
	match pose:
		"lavar":
			tubo(boneco, 0.42, 0.34, 0.4, madeira, Vector3(0, 0.2, 0.62))
			tubo(boneco, 0.38, 0.38, 0.02, Materiais.cal(Color("cfe0e6")), Vector3(0, 0.39, 0.62))
			bloco(boneco, Vector3(0.3, 0.1, 0.22), Vector3(0.05, 0.42, 0.62), Materiais.pano(Color("ece6d8"))).rotation.y = 0.4
		"martelar":
			tubo(boneco, 0.2, 0.24, 0.62, madeira, Vector3(0, 0.31, 0.62))
			tubo(boneco, 0.19, 0.13, 0.16, Materiais.cal(Color("b5703a")), Vector3(0, 0.7, 0.62))
			Luta.vara(mao, 0.014, 0.014, 0.3, Vector3(0, -0.32, 0.1), madeira)
			bloco(mao, Vector3(0.07, 0.16, 0.07), Vector3(0, -0.32, 0.26), ferro)
		"vender":
			bloco(boneco, Vector3(1.1, 0.05, 0.6), Vector3(0, 0.82, 0.72), madeira)
			for x: float in [-0.48, 0.48]:
				bloco(boneco, Vector3(0.06, 0.8, 0.5), Vector3(x, 0.4, 0.72), madeira)
			for i in 8:
				var cor := Color(["d8a04a", "f0e6cc", "a8542c"][i % 3])
				tubo(boneco, 0.06, 0.07, 0.07, Materiais.cal(cor), Vector3(-0.39 + 0.26 * (i % 4), 0.88, 0.6 + 0.22 * floorf(i / 4.0)))
		"cavar", "ceifar":
			Luta.vara(mao, 0.016, 0.018, 0.95 if pose == "cavar" else 0.3, Vector3(0, -0.32, 0.25 if pose == "cavar" else 0.1), madeira)
			bloco(mao, Vector3(0.2, 0.03, 0.24) if pose == "cavar" else Vector3(0.02, 0.07, 0.5), Vector3(0, -0.32, 0.78 if pose == "cavar" else 0.45), ferro)
			if pose == "cavar":
				tubo(boneco, 0.12, 0.75, 0.42, Materiais.areia(Color("8f5f42")), Vector3(-1.1, 0.2, 0.7))
				tubo(boneco, 0.62, 0.62, 0.03, Materiais.cal(Color("2c1c14")), Vector3(0, 0.02, 1.0))
		"ensinar":
			bloco(boneco, Vector3(1.1, 0.75, 0.05), Vector3(0.85, 1.35, -0.25), Materiais.cal(Color("24332c")))
			for x: float in [0.4, 1.3]:
				bloco(boneco, Vector3(0.06, 1.75, 0.06), Vector3(x, 0.87, -0.3), madeira)
			for i in 3:
				bloco(boneco, Vector3(0.7 - 0.14 * i, 0.03, 0.01), Vector3(0.8 - 0.05 * i, 1.55 - 0.18 * i, -0.215), Materiais.cal(Color("e8e4d8")))
			bloco(boneco.get_node("%CotoveloD"), Vector3(0.18, 0.04, 0.24), Vector3(0, -0.33, 0.08), Materiais.pano(Color("7a3a2e")))
		"tanger":
			Luta.vara(mao, 0.012, 0.018, 1.7, Vector3(0, -0.3, 0.5), madeira)
		"costurar":
			bloco(boneco, Vector3(0.5, 0.04, 0.5), Vector3(0, 0.98, 0.34), Materiais.pano(Color("d8c0a8")))
			bloco(boneco, Vector3(0.44, 0.4, 0.03), Vector3(0, 0.79, 0.6), Materiais.pano(Color("d8c0a8")))
		"baralhar":
			for i in 4:
				bloco(mao, Vector3(0.07, 0.005, 0.1), Vector3(0.02 * i, -0.34, 0.06 + 0.01 * i), Materiais.cal(Color("f0ead8")))
			tubo(boneco, 0.4, 0.4, 0.04, madeira, Vector3(0, 0.98, 0.85))
			tubo(boneco, 0.05, 0.07, 0.96, madeira, Vector3(0, 0.5, 0.85))
		"benzer":
			for i in 4:
				bloco(mao, Vector3(0.05, 0.26, 0.05), Vector3(0.04 * (i - 1.5), -0.42, 0.06), Materiais.planta(Color("55753f"))).rotation.z = 0.25 * (i - 1.5)
		"varrer":
			# O antebraço está quase deitado: a frente dele é o chão da vassoura.
			var cabo := Node3D.new()
			mao.add_child(cabo)
			cabo.position = Vector3(0, -0.33, 0.04)
			cabo.rotation.x = 2.5
			Luta.vara(cabo, 0.012, 0.014, 1.2, Vector3(0, 0, 0.32), madeira)
			bloco(cabo, Vector3(0.3, 0.1, 0.24), Vector3(0, 0, 1.0), Materiais.planta(Color("b59a55")))
		"tocar":
			var ombro: Node3D = boneco.get_node("%CotoveloD")
			bloco(ombro, Vector3(0.2, 0.06, 0.34), Vector3(0, -0.2, 0.12), Materiais.madeira(Color("8a4a24")))
			bloco(ombro, Vector3(0.04, 0.03, 0.26), Vector3(0, -0.36, 0.12), madeira)
			Luta.vara(mao, 0.006, 0.008, 0.6, Vector3(0, -0.32, 0.16), madeira)
		"amassar":
			bloco(boneco, Vector3(0.95, 0.05, 0.55), Vector3(0, 0.82, 0.62), madeira)
			for x: float in [-0.4, 0.4]:
				bloco(boneco, Vector3(0.06, 0.8, 0.45), Vector3(x, 0.4, 0.62), madeira)
			tubo(boneco, 0.14, 0.2, 0.12, barro if boneco.usa_saia else Materiais.cal(Color("eee0c0")), Vector3(0, 0.9, 0.62))
		"medir":
			for giro: float in [0.0, TAU / 3, TAU * 2 / 3]:
				var pe := tubo(boneco, 0.018, 0.018, 1.35, madeira, Vector3(0.2 * sin(giro), 0.66, 0.75 + 0.2 * cos(giro)))
				pe.rotation = Vector3(-0.3 * cos(giro), 0, 0.3 * sin(giro))
			var luneta := tubo(boneco, 0.045, 0.035, 0.34, Materiais.cal(Color("b08a3a")), Vector3(0, 1.42, 0.72))
			luneta.rotation.x = PI / 2
		"levar":
			var pote := tubo(boneco.get_node("%Pescoco"), 0.11, 0.2, 0.3, barro, Vector3(0, 0.52, 0))
			pote.name = "Pote"


# --- Encontros que esperam o doutor ------------------------------------------

func armar_encontros(agora: String) -> void:
	for cena: Dictionary in Partida.povo.cenas:
		if cena.get("feito", false) or cena.get("data", Partida.data) > Partida.data:
			continue
		if [cena.quem, cena.get("com", "")].any(func(id: String) -> bool: return id != "" and cena.tipo != "velorio" and ocupado(id)):
			continue
		var no := Node3D.new()
		add_child(no)
		figurantes.append(no)  # some junto com os outros
		match cena.tipo:
			"casamento":
				if agora == "noite":
					continue
				no.position = ALTAR + Vector3(0, 0, 1.2)
				casamento(cena)
			"velorio":
				if agora == "noite":
					continue
				no.position = Lugares.LISTA.cemiterio.centro + COVA + Vector3(0, 0, 1.6)
				velorio(cena)
			"partida":
				no.position = SAIDA
				var quem := por_na_rua(cena.quem, SAIDA, -2.4, "esperar")
				trouxa(quem.boneco, Vector3(0.7, 0, 0.1))
			"chegada":
				var casa: Node3D = vila.moradas.casa_de(cena.quem)
				no.position = casa.to_global(Vector3(1.4, 0, 4.0)) * Vector3(1, 0, 1)
				var quem := por_na_rua(cena.quem, no.position, casa.global_rotation.y, "esperar")
				trouxa(quem.boneco, Vector3(0.9, 0, -0.3))
				bloco(quem.boneco, Vector3(0.7, 0.45, 0.5), Vector3(-0.95, 0.23, -0.3), Materiais.madeira(Color("7a5230")))
			"briga":
				if agora == "noite":
					continue
				no.position = BRIGA
				por_na_rua(cena.quem, BRIGA + Vector3(0, 0, -0.55), 0.0, "ouvir")
				por_na_rua(cena.com, BRIGA + Vector3(0, 0, 0.55), PI, "ouvir")
				rodas.append({"quem": [cena.quem, cena.com], "falta": 0.0, "briga": true})
		encontros.append({"cena": cena, "no": no})


func trouxa(onde: Node3D, lugar: Vector3) -> void:
	var pano := Materiais.pano(Color("b5533f"))
	var bola := SphereMesh.new()
	bola.radius = 0.28
	bola.height = 0.46
	var saco := MeshInstance3D.new()
	saco.mesh = bola
	saco.material_override = pano
	saco.position = lugar + Vector3(0, 0.23, 0)
	onde.add_child(saco)
	bloco(onde, Vector3(0.16, 0.14, 0.05), lugar + Vector3(0, 0.5, 0), pano)


func casamento(cena: Dictionary) -> void:
	var lado := -0.55
	for id: String in [cena.quem, cena.com]:
		var noiva: bool = Vida.ficha(id).ela if id != "" else false
		var roupa := {"cor_roupa": "f4efe2", "cor_calca": "f4efe2", "lenco": "faf7ee"} if noiva else {"cor_roupa": "2f3440", "cor_calca": "2b2622"}
		if id == "":
			roupa.usa_saia = false
			roupa.idade = "jovem"
			roupa.bengala = false
			figurantes.append(figura(textos.noivo, ALTAR + Vector3(lado, 0, 0), PI, roupa))
		else:
			dublar(id)
			por_na_rua(id, ALTAR + Vector3(lado, 0, 0), PI, "rezar", roupa)
		lado = -lado
	padre(ALTAR + Vector3(0, 0, -0.85))
	convidar([Vector3(-1.9, 0, 2.6), Vector3(-0.9, 0, 3.1), Vector3(1.2, 0, 3.0), Vector3(2.2, 0, 2.5)], ALTAR, {})


func velorio(cena: Dictionary) -> void:
	var meio: Vector3 = Lugares.LISTA.cemiterio.centro + COVA
	padre(meio + Vector3(0, 0, -0.6))
	convidar([Vector3(-1.4, 0, 1.0), Vector3(-1.5, 0, -0.1), Vector3(1.4, 0, 0.9), Vector3(1.5, 0, -0.2)], meio,
		{"cor_roupa": "24222a", "cor_calca": "24222a"}, cena.quem)


# Juca e o padre têm boneco e rotina na praça. Hoje quem aparece é o da cerimônia, e o outro espera escondido.
func dublar(id: String) -> void:
	var original: Node3D = vila.get_node("Moradores").get_node_or_null(id)
	if original and original.visible:
		original.hide()
		dublados.append(original)


# Com um favor na mão do doutor, o padre não sai do lugar: pode ser ele quem recebe.
func padre(onde: Vector3) -> void:
	if Partida.favor == "" and not ocupado("Elias") and not na_lida.has("Elias"):
		dublar("Elias")
		por_na_rua("Elias", onde, 0.0, "ensinar", {})


# Vêm primeiro os que mais gostam dela. Se falta gente conhecida, a roda fica menor.
func convidar(lugares: Array, meio: Vector3, roupa: Dictionary, por_quem := "") -> void:
	var gente := Vida.moradores(Partida).filter(livre)
	if por_quem != "":
		gente.sort_custom(func(a: String, b: String) -> bool: return Vida.laco(Partida, a, por_quem) > Vida.laco(Partida, b, por_quem))
	else:
		gente.sort_custom(func(a: String, b: String) -> bool: return hash(a + str(Partida.dia)) < hash(b + str(Partida.dia)))
	for i in mini(lugares.size(), gente.size()):
		var onde: Vector3 = meio + lugares[i]
		var ate: Vector3 = meio - onde
		por_na_rua(gente[i], onde, atan2(ate.x, ate.z), "rezar" if por_quem else "ouvir", roupa)


# Quem morreu aqui tem cruz com nome, na beira do cemitério.
func cruzes() -> void:
	var madeira := Materiais.madeira(Color("7a5a3c"))
	var n := 0
	var foram: Array = Partida.povo.foram.keys()
	foram.reverse()
	for id: String in foram:
		var fim: Dictionary = Partida.povo.foram[id]
		if fim.como != "morreu" or n == FILEIRA.size():
			continue
		var nova := Node3D.new()
		add_child(nova)
		# A mais nova fica na frente, no lugar do velório. As outras vão para os lados.
		nova.position = Lugares.LISTA.cemiterio.centro + COVA + Vector3(FILEIRA[n], 0, 0)
		n += 1
		bloco(nova, Vector3(0.75, 0.2, 1.6), Vector3(0, 0.1, 0.85), Materiais.areia(Color("9a6a44")))
		bloco(nova, Vector3(0.1, 1.25, 0.1), Vector3(0, 0.62, 0), madeira)
		bloco(nova, Vector3(0.66, 0.1, 0.1), Vector3(0, 0.9, 0), madeira)
		letreiro(nova, "%s\n%d a %d" % [Vida.nome(id), Vida.ficha(id).nasceu, Vida.Calendario.partes(fim.data).year], Vector3(0, 1.6, 0))


func letreiro(onde: Node3D, texto: String, lugar: Vector3) -> Label3D:
	var novo := Label3D.new()
	novo.text = texto
	novo.position = lugar
	novo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	novo.pixel_size = 0.004
	novo.font_size = 44
	novo.outline_size = 12
	novo.modulate = Color("ffe9c0")
	novo.visibility_range_end = 14.0
	onde.add_child(novo)
	return novo


# Uma tábua na porta de cada casa que ficou sem dono.
func placas() -> void:
	for casa: String in Partida.povo.vagas:
		var dona: Node3D = vila.get_node("Casas").get_child(int(casa))
		if not dona.has_node("Vazia"):
			var tabua := letreiro(dona, textos.vazia, Vector3(0, 2.6, 3.2))
			tabua.name = "Vazia"


# --- Conversas entre eles ----------------------------------------------------

func armar_rodas(agora: String) -> void:
	var dado := RandomNumberGenerator.new()
	dado.seed = hash("rodas %d %s" % [Partida.dia, agora])  # as mesmas rodas se o jogo fechar e abrir hoje
	var pares: Array = []
	var escritas: Array = Vida.ler().duplas.map(func(dupla: Dictionary) -> Array: return dupla.quem).filter(func(par: Array) -> bool:
		return par.all(func(id: String) -> bool: return livre(id) or not Vida.pode_ir_a_rua(id) and a_vista(id)))
	if not escritas.is_empty():
		pares.append(escritas[dado.randi() % escritas.size()])
	var gente := Vida.moradores(Partida).filter(func(id: String) -> bool:
		return livre(id) and not pares.any(func(par: Array) -> bool: return id in par))
	for i in range(gente.size() - 1, 0, -1):  # embaralha: cada posição troca com uma sorteada antes dela
		var j := dado.randi_range(0, i)
		var guardado: String = gente[i]
		gente[i] = gente[j]
		gente[j] = guardado
	while pares.size() < (2 if agora == "noite" else RODAS.size()) and gente.size() >= 2:
		pares.append([gente.pop_back(), gente.pop_back()])
	for i in pares.size():
		var falas := Vida.conversa(pares[i][0], pares[i][1])
		if falas.is_empty():
			pares[i].reverse()
			falas = Vida.conversa(pares[i][0], pares[i][1])
		if falas.is_empty():
			continue
		var meio := RODAS[i]
		for k in 2:
			var id: String = pares[i][k]
			var lado := -0.62 if k == 0 else 0.62
			if livre(id):
				# Quem conversa com um dos moradores da praça vai até onde ele está.
				var outro: String = pares[i][1 - k]
				var onde := meio + Vector3(lado, 0, 0)
				if not Vida.pode_ir_a_rua(outro):
					onde = vila.moradas.na_rua(outro).global_position * Vector3(1, 0, 1) + Vector3(1.2 if vila.moradas.na_rua(outro).global_position.x < 0 else -1.2, 0, 0.2)
				var ate: Vector3 = meio - onde
				if not Vida.pode_ir_a_rua(outro):
					ate = vila.moradas.na_rua(outro).global_position - onde
				por_na_rua(id, onde, atan2(ate.x, ate.z), "ouvir")
		rodas.append({"quem": pares[i], "falta": randf_range(0.0, 3.0), "briga": false})


# Os da praça têm rotina própria: só servem quando estão mesmo ali.
func a_vista(id: String) -> bool:
	var boneco: Node3D = vila.moradas.na_rua(id)
	return boneco != null and boneco.visible and not vila.moradas.em_casa(id) and not vila.moradas.em_cena(id)


func ninguem_fala() -> bool:
	return vila.jogador.ativo and not vila.conversando and vila.proseando == null and (vila.legenda.text == "" or vila.legenda.text.begins_with("♪")) and not Som.alguem_fala()


# Uma fala por vez, com a voz de cada um saindo de onde ele está. O doutor pode ouvir ou passar direto.
func conversar(roda: Dictionary) -> void:
	falando = true
	var a: String = roda.quem[0]
	var b: String = roda.quem[1]
	var falas: Array = [Vida.costume(a, Vida.ler().replicas.ataca), Vida.costume(b, Vida.ler().replicas.revida)] if roda.briga else Vida.conversa(a, b)
	for i in falas.size():
		var id: String = roda.quem[i % 2]
		if not await dizer(id, falas[i]):
			break
	roda.falta = 6.0 if roda.briga else randf_range(DESCANSO.x, DESCANSO.y)
	# Conversar aproxima quem concorda e afasta quem discorda. Vale uma vez por dia.
	var chave := "roda:" + Vida.chave(a, b)
	if not roda.briga and not chave in Partida.feito_hoje:
		Partida.feito_hoje.append(chave)
		Vida.mudar_laco(Partida, a, b, 3 if Vida.afinidade_de_ideias(a, b) >= 0 else -3)
	falando = false


# Devolve falso se a conversa se desfez: alguém foi chamado, ou o doutor se afastou.
func dizer(id: String, texto: String) -> bool:
	var boneco: Node3D = vila.moradas.na_rua(id)
	if boneco == null or not is_instance_valid(boneco) or not ninguem_fala():
		return false
	var balao := letreiro(boneco, texto, Vector3(0, 2.15, 0))
	balao.autowrap_mode = TextServer.AUTOWRAP_WORD
	balao.width = 640
	balao.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	balao.visibility_range_begin = 1.6
	if na_lida.has(id):
		na_lida[id].fala = true
	var segundos := maxf(Som.falar_na_rua(boneco, vila.prosa.voz(id), texto), 1.2 + texto.length() / 18.0) + 0.35
	while segundos > 0:
		await get_tree().process_frame
		if not is_inside_tree() or not is_instance_valid(boneco):
			return false
		segundos -= get_process_delta_time()
		if vila.conversando or vila.distancia(boneco) > OUVE * 1.8:
			segundos = 0.0
	if na_lida.has(id):
		na_lida[id].fala = false
	balao.queue_free()
	return not vila.conversando and vila.distancia(boneco) <= OUVE * 1.8


# --- Mexer os corpos ---------------------------------------------------------

func _process(delta: float) -> void:
	if vila == null:
		return
	if not falando and ninguem_fala():
		for roda in rodas:
			roda.falta -= delta
			var boneco: Node3D = vila.moradas.na_rua(roda.quem[0])
			if roda.falta <= 0 and boneco and vila.distancia(boneco) < OUVE:
				conversar(roda)
				break
	for id: String in na_lida:
		var dele: Dictionary = na_lida[id]
		var boneco: Node3D = dele.boneco
		var perto: bool = vila.distancia(boneco) < LONGE
		boneco.process_mode = PROCESS_MODE_INHERIT if perto else PROCESS_MODE_DISABLED
		# Numa conversa com o doutor, quem manda nos braços é vila/gestos.gd.
		if not perto or vila.gestos.gesticulando.has(boneco) or vila.conversando and vila.prosa.com == id:
			dele.voltou = 0.4
			continue
		dele.voltou = move_toward(dele.get("voltou", 0.0), 0.0, delta)
		if dele.voltou > 0:
			continue
		mexer(dele, delta)


func mexer(dele: Dictionary, delta: float) -> void:
	var boneco: Node3D = dele.boneco
	var pose: Dictionary = POSES["vender" if dele.get("fala", false) and dele.pose in ["ouvir", "esperar"] else dele.pose]
	dele.fase += delta * float(pose.ritmo)
	var onda := sin(dele.fase)
	if not dele.caminho.is_empty():
		caminhar(dele, delta)
	else:
		boneco.posando = true
		boneco.rotation.y = lerp_angle(boneco.rotation.y, dele.giro + float(pose.get("gira", 0.0)) * onda, minf(1.0, delta * 6.0))
	boneco.curvatura = float(pose.get("curva", 0.0)) + float(pose.get("mexe", 0.0)) * onda
	boneco.agachado = float(pose.get("agacha", 0.0))
	braco(boneco.get_node("%BracoE"), boneco.get_node("%CotoveloE"), pose.e, onda, 1.0)
	braco(boneco.get_node("%BracoD"), boneco.get_node("%CotoveloD"), pose.d, onda if pose.get("juntos", false) else -onda, -1.0)


# O braço direito é o esquerdo no espelho: dois dos ângulos trocam de sinal.
func braco(ombro: Node3D, cotovelo: Node3D, como: Array, onda: float, espelho: float) -> void:
	var alvo: Vector3 = como[0] * Vector3(1, espelho, espelho) + Vector3(como[1] * onda, 0, 0)
	ombro.rotation_degrees = ombro.rotation_degrees.lerp(alvo, 0.25)
	cotovelo.rotation_degrees.x = lerpf(cotovelo.rotation_degrees.x, como[2] + como[3] * onda, 0.25)


# Vai e volta pela rua, com o pote na cabeça.
func caminhar(dele: Dictionary, delta: float) -> void:
	var boneco: Node3D = dele.boneco
	var ate: Vector3 = dele.caminho[1] - boneco.position
	if ate.length() < 0.5:
		dele.caminho.reverse()
		return
	boneco.rotation.y = lerp_angle(boneco.rotation.y, atan2(ate.x, ate.z), minf(1.0, delta * 5.0))
	boneco.posando = false
	# Quem encontra o doutor no caminho espera ele sair da frente.
	var rapidez := 0.0 if vila.distancia(boneco) < 1.3 else 1.1
	boneco.position += ate.normalized() * rapidez * delta
	boneco.animar(rapidez, delta)


# --- O que E faz -------------------------------------------------------------

func alvos() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	if not Partida.vida_ligada or escondida:
		return lista
	lista.append({"no": escrivaninha, "dica": textos.livro.dica, "acao": abrir_livro, "alcance": 1.8, "cede": 0.4})
	var presos: Array = []  # quem está num encontro responde pelo encontro
	for encontro in encontros:
		if encontro.cena.get("feito", false):
			continue
		var cena: Dictionary = encontro.cena
		presos.append_array([cena.quem, cena.get("com", "")])
		lista.append({"no": encontro.no, "dica": textos[cena.tipo].dica.format(nomes(cena)), "acao": abrir.bind(encontro), "alcance": 3.0, "cede": -0.6})
	for id: String in na_lida:
		if not id in presos:
			lista.append({"no": na_lida[id].boneco, "dica": textos.dica_falar.format({"nome": apelido(id)}), "acao": falar.bind(id), "alcance": 2.2, "cede": 0.3})
	return lista


func apelido(id: String) -> String:
	return Vida.nome(id)


func nomes(cena: Dictionary) -> Dictionary:
	var com: String = cena.get("com", "")
	return {"nome": apelido(cena.quem), "outro": apelido(com) if com else "", "e_outro": " e " + (apelido(com) if com else textos.noivo) if cena.tipo == "casamento" else ""}


func falar(id: String) -> void:
	vila.prosa.solta(id, vila.moradas.fichas[id].cafe[Partida.dia % 2])


# Entra na lista de vila/prosa.gd. Uma vez por dia cada pessoa.
func opcoes_da_prosa(id: String) -> Array[Dictionary]:
	var opcoes: Array[Dictionary] = []
	if Partida.vida_ligada and Partida.povo.gente.has(id) and Vida.ficha(id).dor != "" and not "dor:" + id in Partida.feito_hoje:
		opcoes.append({"texto": textos.dor, "acao": perguntar_da_dor.bind(id)})
	return opcoes


func perguntar_da_dor(id: String) -> void:
	Partida.feito_hoje.append("dor:" + id)
	Partida.conviver(id, {"intimidade": 4})
	vila.noticias.text = textos.dor_fim.format({"nome": apelido(id), "n": 4})
	vila.prosa.seguir(id, Vida.dor(Partida, id))


func opcao(texto: String, acao: Callable, ativa := true) -> Dictionary:
	return {"texto": texto, "acao": acao, "ativa": ativa}


func moedas(texto: String, quanto: int, acao: Callable) -> Dictionary:
	return opcao(texto, acao, Partida.dinheiro >= quanto)


func convencendo(texto: String) -> String:
	return texto + Partida.chance_escrita({})


# O registro do efeito borboleta, se ele já existir nesta versão.
func anotar(verbo: String, id: String) -> void:
	if Partida.has_method("anotar"):
		Partida.call("anotar", verbo, id)


# O fim de um encontro: o que mudou, quem fala por último e o botão de seguir.
func concluir(encontro: Dictionary, titulo: String, texto: String, voz := "", fala := "") -> void:
	encontro.cena.feito = true
	if fala != "":
		Som.falar(voz, fala)
		texto = "\"%s\"\n\n%s" % [fala, texto] if texto else "\"%s\"" % fala
	vila.painel.mostrar(titulo, texto, [opcao(textos.livro.voltar, vila.fechar_painel)] as Array[Dictionary])


func abrir(encontro: Dictionary) -> void:
	vila.abrir_painel()
	var cena: Dictionary = encontro.cena
	if cena.tipo == "casamento":  # de lado e um pouco da frente, para ver o rosto dos noivos
		vila.gestos.filmar(Transform3D(Basis.IDENTITY, ALTAR + Vector3(3.0, 1.9, -0.7)).looking_at(ALTAR + Vector3.UP * 1.1), 1.4)
	else:
		vila.gestos.enquadrar(vila.jogador.global_position, encontro.no.global_position)
	call("abrir_" + cena.tipo, encontro, cena, textos[cena.tipo], nomes(cena))


func sair_sem_nada(texto: String) -> Dictionary:
	return opcao(texto, vila.fechar_painel).merged({"sai": true})


func abrir_briga(encontro: Dictionary, cena: Dictionary, t: Dictionary, quem: Dictionary) -> void:
	var a: String = cena.quem
	var b: String = cena.com
	var opcoes: Array[Dictionary] = [
		opcao(convencendo(t.apartar), func() -> void:
			if Partida.convencer():
				Vida.fazer_as_pazes(Partida, a, b)
				Partida.conviver(a, {"intimidade": 6, "fama": 2, "honra": 2})
				Partida.conviver(b, {"intimidade": 6})
				anotar("apartou", a)
				concluir(encontro, t.titulo, t.sim, vila.prosa.voz(b), Vida.costume(b, Vida.ler().replicas.pazes))
			else:
				Som.tocar("golpe")
				Partida.conviver(a, {"vida": -5, "intimidade": -2})
				concluir(encontro, t.titulo, t.nao)
			desfazer(encontro))]
	for lado: Array in [[a, b], [b, a]]:
		opcoes.append(opcao(t.razao.format({"nome": apelido(lado[0])}), func() -> void:
			Partida.conviver(lado[0], {"intimidade": 9})
			Partida.conviver(lado[1], {"intimidade": -11})
			Vida.mudar_laco(Partida, a, b, -10)
			anotar("tomou_partido", lado[0])
			concluir(encontro, t.titulo, t.tomou.format({"nome": apelido(lado[0]), "outro": apelido(lado[1])}))
			desfazer(encontro)))
	opcoes.append(opcao(t.deixar, func() -> void:
		Vida.mudar_laco(Partida, a, b, -5)
		concluir(encontro, t.titulo, t.deixou)
		desfazer(encontro)).merged({"sai": true}))
	vila.painel.mostrar(t.titulo, t.texto.format(quem), opcoes)


# Acabou o bate-boca: cada um olha para o seu lado e a roda se cala.
func desfazer(encontro: Dictionary) -> void:
	var par: Array = [encontro.cena.quem, encontro.cena.com]
	rodas = rodas.filter(func(roda: Dictionary) -> bool: return roda.quem != par)
	for id: String in par:
		if na_lida.has(id):
			na_lida[id].giro += PI * 0.7


func abrir_casamento(encontro: Dictionary, cena: Dictionary, t: Dictionary, quem: Dictionary) -> void:
	var gostam := func(quanto: int) -> void:
		for id: String in [cena.quem, cena.com]:
			if id != "":
				Partida.conviver(id, {"intimidade": quanto})
	var opcoes: Array[Dictionary] = [
		moedas(t.presente, PRESENTE, func() -> void:
			Partida.conviver(cena.quem, {"dinheiro": -PRESENTE, "honra": 3, "fama": 2})
			gostam.call(12)
			Som.tocar("moeda")
			anotar("presenteou", cena.quem)
			concluir(encontro, t.titulo, t.fim_presente, "Padre Elias", t.padre)),
		opcao(t.palmas, func() -> void:
			gostam.call(6)
			concluir(encontro, t.titulo, t.fim_palmas, "Padre Elias", t.padre)),
		sair_sem_nada(t.ir)]
	vila.painel.mostrar(t.titulo, t.texto.format(quem), opcoes)


func abrir_velorio(encontro: Dictionary, cena: Dictionary, t: Dictionary, quem: Dictionary) -> void:
	var fim: Dictionary = Partida.povo.foram[cena.quem]
	var datas := {"de": int(Vida.ficha(cena.quem).nasceu), "ate": Vida.Calendario.partes(fim.data).year}
	# Quem está em volta da cova lembra de quem veio.
	var de_luto := na_lida.keys().filter(func(id: String) -> bool: return na_lida[id].pose == "rezar")
	var gostam := func(quanto: int) -> void:
		for id: String in de_luto:
			Partida.conviver(id, {"intimidade": quanto})
	var opcoes: Array[Dictionary] = [
		opcao(t.rezar, func() -> void:
			gostam.call(4)
			Partida.conviver(cena.quem, {"honra": 1})
			anotar("velou", cena.quem)
			concluir(encontro, t.titulo, t.fim_rezar, "Padre Elias", t.padre)),
		opcao(t.contar, func() -> void:
			gostam.call(6)
			anotar("velou", cena.quem)
			concluir(encontro, t.titulo, t.fim_contar, "Padre Elias", t.padre)),
		moedas(t.ajudar, LEITE, func() -> void:
			gostam.call(5)
			Partida.conviver(cena.quem, {"dinheiro": -LEITE, "honra": 4, "fama": 1})
			Som.tocar("moeda")
			anotar("velou", cena.quem)
			concluir(encontro, t.titulo, t.fim_ajudar, "Padre Elias", t.padre)),
		sair_sem_nada(t.ir)]
	vila.painel.mostrar(t.titulo, t.texto.format(quem).format(datas), opcoes)


func abrir_partida(encontro: Dictionary, cena: Dictionary, t: Dictionary, quem: Dictionary) -> void:
	var id: String = cena.quem
	var voz: String = vila.prosa.voz(id)
	var fala: String = Vida.costume(id, Vida.ler().estados.partida)
	var adeus: String = Vida.costume(id, Vida.ler().estados.adeus)
	Som.falar(voz, fala)
	var opcoes: Array[Dictionary] = [
		opcao(convencendo(t.convencer), func() -> void:
			if Partida.convencer():
				concluir(encontro, apelido(id), "", voz, Vida.costume(id, Vida.ler().estados.fica))
				Vida.ficar(Partida, id)
				Partida.conviver(id, {"intimidade": 10})
				anotar("convenceu_a_ficar", id)
			else:
				concluir(encontro, apelido(id), t.fim.format(quem), voz, adeus)),
		moedas(t.moedas, PRESENTE, func() -> void:
			Partida.conviver(id, {"dinheiro": -PRESENTE, "honra": 5, "fama": 1})
			Som.tocar("moeda")
			anotar("ajudou_a_partir", id)
			concluir(encontro, apelido(id), t.fim.format(quem), voz, adeus)),
		opcao(t.adeus, func() -> void:
			Partida.conviver(id, {"honra": 1})
			concluir(encontro, apelido(id), t.fim.format(quem), voz, adeus)),
		sair_sem_nada(t.ir)]
	vila.painel.mostrar(apelido(id), "\"%s\"" % fala, opcoes)


func abrir_chegada(encontro: Dictionary, cena: Dictionary, t: Dictionary, quem: Dictionary) -> void:
	var id: String = cena.quem
	var ficha: Dictionary = Vida.ler().vindos[id]
	Som.falar(ficha.nome, ficha.chega)
	var receber := func(efeito: Dictionary) -> void:
		Partida.conviver(id, efeito)
		anotar("acolheu", id)
		concluir(encontro, ficha.nome, t.fim.format(quem), ficha.nome, ficha.grato)
	var opcoes: Array[Dictionary] = [
		opcao(t.carregar, receber.bind({"intimidade": 16, "honra": 2, "vida": -4, "fome": -4, "sede": -6})),
		opcao(t.receber, receber.bind({"intimidade": 8})),
		opcao(t.avisar, receber.bind({"intimidade": 6, "fama": 1})),
		sair_sem_nada(t.ir)]
	vila.painel.mostrar(ficha.nome, "\"%s\"\n\n(%s)" % [ficha.chega, textos.livro.origem.strip_edges().format(ficha)], opcoes)


# --- O livro da vila ---------------------------------------------------------

func livro_da_vila() -> Node3D:
	var mesa := Node3D.new()
	add_child(mesa)
	mesa.position = LIVRO
	mesa.rotation.y = -0.5
	var madeira := Materiais.madeira(Color("6d4a2e"))
	bloco(mesa, Vector3(0.14, 1.0, 0.14), Vector3(0, 0.5, 0), madeira)
	bloco(mesa, Vector3(0.5, 0.08, 0.5), Vector3(0, 0.04, 0), madeira)
	bloco(mesa, Vector3(0.7, 0.05, 0.5), Vector3(0, 1.05, 0), madeira).rotation.x = 0.35
	for lado: float in [-1.0, 1.0]:
		var folha := bloco(mesa, Vector3(0.28, 0.03, 0.38), Vector3(0.145 * lado, 1.1, 0.01), Materiais.cal(Color("f0e6cc")))
		folha.rotation = Vector3(0.35, 0, 0.08 * lado)
	vila.get_node("Mapa").parede(Vector3(0.5, 1.1, 0.4), Vector3(0, 0.55, 0), mesa)
	vila.get_node("Mapa").so_de_perto(mesa)
	letreiro(mesa, textos.livro.titulo, Vector3(0, 1.6, 0)).visibility_range_end = 9.0
	return mesa


func abrir_livro() -> void:
	vila.abrir_painel()
	capa()


func capa() -> void:
	var t: Dictionary = textos.livro
	var vazias: int = Partida.povo.vagas.size()
	var casas: String = t.casas.get(str(vazias), t.casas.n).format({"n": vazias})
	var foram: Array = Partida.povo.foram.keys()
	foram.reverse()
	var opcoes: Array[Dictionary] = [
		opcao(t.novidades, pagina.bind(t.novidades, novidades(), 0)),
		opcao(t.quem, pagina.bind(t.quem, Vida.moradores(Partida).map(linha), 0)),
		opcao(vila.afetos.textos.livro.titulo, func() -> void: pagina(vila.afetos.textos.livro.titulo, vila.afetos.linhas(), 0)),
		opcao(t.foram, pagina.bind(t.foram, foram.map(despedida), 0)),
		opcao(t.fechar, vila.fechar_painel).merged({"sai": true})]
	vila.painel.mostrar(t.titulo, t.texto.format({"gente": Vida.moradores(Partida).size(), "vazias": casas}), opcoes)


func pagina(titulo: String, linhas: Array, qual: int) -> void:
	var t: Dictionary = textos.livro
	var de := qual * POR_PAGINA
	var opcoes: Array[Dictionary] = []
	if linhas.size() > de + POR_PAGINA:
		opcoes.append(opcao(t.seguinte, pagina.bind(titulo, linhas, qual + 1)))
	opcoes.append(opcao(t.voltar, capa).merged({"sai": true}))
	vila.painel.mostrar(titulo, "\n".join(linhas.slice(de, de + POR_PAGINA)) if linhas else t.nada, opcoes)


# As mais novas primeiro, com a data da folhinha.
func novidades() -> Array:
	var lista: Array = Partida.povo.novidades.map(func(nova: Dictionary) -> String:
		return "%s   %s" % [Vida.Calendario.escrever(nova.data), nova.texto])
	lista.reverse()
	return lista


func linha(id: String) -> String:
	var dela: Dictionary = Partida.povo.gente[id]
	var t: Dictionary = textos.estado
	var como := ""
	if dela.com != "":
		como += t.casado.format({"com": apelido(dela.com)})
	elif dela.estado == "casado":
		como += t.casado_so
	if dela.luto > 0:
		como += t.viuvo
	if dela.gravida > 0:
		como += t.gravida
	if not dela.filhos.is_empty():
		como += t.filhos.format({"n": dela.filhos.size()})
	var texto: String = textos.livro.linha.format({"nome": apelido(id), "idade": Vida.idade(Partida, id), "oficio": Vida.ficha(id).oficio, "estado": como})
	return texto + textos.livro.origem.format(Vida.ler().vindos[id]) if Vida.ler().vindos.has(id) else texto


func despedida(id: String) -> String:
	var fim: Dictionary = Partida.povo.foram[id]
	var molde: String = textos.novidade["morreu_longe" if fim.como == "morreu" else "partiu"]
	return "%s   %s" % [Vida.Calendario.escrever(fim.data), molde.format({"nome": apelido(id), "idade": fim.idade})]
