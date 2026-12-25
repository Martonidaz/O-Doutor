extends Node3D
# O incêndio visto de perto: quem corre, quem fica preso, quem o doutor carrega, e o doutor quando a roupa pega.
# As contas estão em regras/fogo.gd e as frases em textos/incendio.json. Quem acende e apaga é vila/borboleta.gd.

const Fogo = preload("res://regras/fogo.gd")
const Borboleta = preload("res://regras/borboleta.gd")
const Vida = preload("res://regras/vida.gd")
const Pessoa = preload("res://vila/pessoa.tscn")
const Aparencia = preload("res://vila/aparencia.gd")
const Materiais = preload("res://vila/materiais.gd")
const Luta = preload("res://vila/luta.gd")
const Interior = preload("res://vila/interior.gd")
const Chamas = preload("res://vila/chamas.gd")

const CORRE := 4.4  # metros por segundo, de quem foge
const GRITA := 7.0  # segundos entre um grito de socorro e outro
const CRIANCAS := 4.0  # segundos: criança acorda antes e sai primeiro
# Os cantos da sala que pegam fogo, na ordem. Entre eles sobra um caminho torto até o fundo.
const FOCOS: Array[Vector3] = [Vector3(1.9, 0, 0.5), Vector3(-3.3, 0, 1.2), Vector3(0.1, 0, -0.9), Vector3(3.3, 0, 2.4),
	Vector3(2.6, 0, -1.0), Vector3(-0.2, 0, -3.3), Vector3(-3.4, 0, -1.6)]
const CAIDOS: Array[Vector3] = [Vector3(-1.7, 0, -2.3), Vector3(1.5, 0, -3.2), Vector3(-2.2, 0, -0.6)]
const QUEIMA_AQUI := 0.7  # metros de um foco

const EM_PANICO := [
	{"e": [Vector3(-168, 0, 34), -20.0], "d": [Vector3(-120, 0, 52), -60.0], "t": 24.0, "c": 0.3},
	{"e": [Vector3(-110, 0, 56), -70.0], "d": [Vector3(-172, 0, 30), -16.0], "t": -24.0, "c": -0.1}]
const CARREGA := {"e": [Vector3(-146, 0, 42), -84.0], "d": [Vector3(-146, 0, 42), -84.0], "c": 0.4}
const DE_LUTO := {"e": [Vector3(-104, -26, -14), -122.0], "d": [Vector3(-104, -26, -14), -122.0], "c": 0.55, "a": 1.0}
# Como cada um fica na rua, olhando a casa queimar.
const OLHANDO := {
	"triste": {"e": [Vector3(-140, -20, -10), -118.0], "d": [Vector3(-140, -20, -10), -118.0], "c": 0.3},
	"resiliente": {"e": [Vector3(-6, 0, 34), -96.0], "d": [Vector3(-6, 0, 34), -96.0], "c": -0.06},
	"otimista": {"e": [Vector3(-60, 10, 30), -40.0], "d": [Vector3(0, 0, 8), -6.0], "c": -0.12},
	"pessimista": {"e": [Vector3(-40, -40, -20), -100.0], "d": [Vector3(-44, -40, -20), -96.0], "c": 0.14},
}

var vila: Node3D
var borboleta: Node3D
var textos: Dictionary
var casos := {}  # cada fogo que tem dono, e quem estava lá
var correm: Array[Dictionary] = []  # {"boneco", "ate", "depois"}
var de_fora: Array[Dictionary] = []  # quem perdeu a casa hoje e está na rua: {"id", "boneco"}

var dentro_de: Node3D  # o fogo em que o doutor entrou, ou nulo
var focos: Array[Node3D] = []
var carregando := {}
var ar := 1.0
var queima := 0.0  # a roupa do doutor: 1 acabou de pegar, 0 apagou
var calor := 0.0
var resto := 0.0  # a vida perdida que ainda não fez um ponto inteiro
var grito := 0.0
var no_corpo: Node3D
var veu := ColorRect.new()
var quadro := Label.new()


func comecar(dona: Node3D, de_quem: Node3D) -> void:
	vila = dona
	borboleta = de_quem
	textos = Fogo.ler()
	vila.jogador.esquivou.connect(rolar)
	var tinta := ShaderMaterial.new()
	tinta.shader = preload("res://vila/veu.gdshader")
	veu.material = tinta
	veu.set_anchors_preset(Control.PRESET_FULL_RECT)
	veu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veu.hide()
	quadro.set_anchors_preset(Control.PRESET_CENTER_TOP)
	quadro.grow_horizontal = Control.GROW_DIRECTION_BOTH
	quadro.position.y = 168
	quadro.add_theme_font_size_override("font_size", 24)
	quadro.add_theme_color_override("font_color", Color("ffd257"))
	quadro.add_theme_color_override("font_outline_color", Color("1a120d"))
	quadro.add_theme_constant_override("outline_size", 8)
	var tela: Node = vila.get_node("Interface")
	tela.add_child(veu)
	tela.move_child(veu, 0)  # por baixo de tudo o que se lê
	tela.add_child(quadro)
	tela.move_child(quadro, vila.get_node("%Cortina").get_index())


# --- Quem está dentro --------------------------------------------------------

func voz(id: String) -> String:
	return Fogo.nome_de(Partida, id) if id.begins_with("loja:") else vila.prosa.voz(id)


func nome(id: String) -> String:
	return Fogo.nome_de(Partida, id) if id.begins_with("loja:") else vila.prosa.apelido(id)


func boneco_de(id: String) -> Node3D:
	if not id.begins_with("loja:"):
		return vila.moradas.boneco_de(id)
	var novo := Pessoa.instantiate()
	Aparencia.copiar(vila.comercio.donos[id.get_slice(":", 1)], novo)
	return novo


# Todos os que moram neste lugar, e entre eles os que estão lá agora.
func moradores(lugar: String, dono: String) -> Array:
	if lugar.begins_with("loja:"):
		return [lugar]
	if dono == "":
		return []
	var todos := [dono]
	var junto: String = vila.moradas.quem_mora_junto(dono)
	if junto != "":
		todos.append(junto)
	todos.append_array(vila.moradas.fichas[dono].get("junto", []))
	return todos


# Quem tem loja está sempre nela: de dia no balcão, e de madrugada na rede dos fundos.
func esta_la(id: String) -> bool:
	if id.begins_with("loja:"):
		return true
	return vila.moradas.em_casa(id) if vila.moradas.fichas.has(id) else vila.moradas.filha_em_casa()


func enfeites(fogo: Node3D) -> Array:
	if fogo.lugar.begins_with("loja:"):
		return Fogo.loja(fogo.lugar).enfeites
	return vila.moradas.fichas[fogo.dono].get("enfeites", []) if fogo.dono != "" else []


func bebe(id: String) -> bool:
	return vila.moradas.fichas.get(id, {}).get("cachaca", false)


func comecou(fogo: Node3D) -> void:
	var periodo: String = vila.moradas.quando()
	var todos := moradores(fogo.lugar, fogo.dono)
	var gente: Array[Dictionary] = []
	for id: String in todos:
		if esta_la(id):
			gente.append({"id": id, "nome": nome(id), "estado": "dentro", "boneco": null, "la": null, "grita": 0.0,
				"quando": Fogo.demora(periodo, Partida.acaso.randf(), bebe(id))})
	var porque := Fogo.causa(Fogo.pesos(enfeites(fogo), bebe(fogo.dono), periodo, vila.tempo_de_hoje()), Partida.acaso.randf())
	if fogo.de_proposito:
		porque = "viram" if alguem_viu(fogo, gente, periodo) else "posto"
	Fogo.anotar(Partida, fogo.lugar, porque, todos)
	casos[fogo] = {"gente": gente, "criancas": criancas(fogo.dono), "tempo": 0.0, "caiu": false}
	if fogo.lugar.begins_with("loja:"):
		vila.comercio.donos[fogo.lugar.get_slice(":", 1)].hide()
	if not gente.is_empty():
		vila.noticias.text = textos.rua.tem_gente.format({"nome": borboleta.chamar_de(fogo.lugar, fogo.dono), "quem": nomes(gente)})
	if fogo.dono != "" and vila.moradas.dentro == fogo.dono:
		pegar_com_ele_dentro(fogo)


func nomes(gente: Array) -> String:
	var lista := gente.map(func(g: Dictionary) -> String: return g.nome)
	return lista[0] if lista.size() == 1 else ", ".join(lista.slice(0, -1)) + " e " + lista[-1]


# De madrugada ninguém vê. De resto, basta alguém em casa ou alguém passando perto.
func alguem_viu(fogo: Node3D, gente: Array, periodo: String) -> bool:
	if periodo == "madrugada":
		return false
	return not gente.is_empty() or vila.perigo.do_papel("passante").any(func(quem: Node3D) -> bool:
		return quem.global_position.distance_to(fogo.global_position) < Fogo.QUEM_VE)


func criancas(dono: String) -> Array:
	return Partida.povo.get("gente", {}).get(dono, {}).get("filhos", []).filter(func(filho: Dictionary) -> bool:
		return Partida.data - int(filho.nasceu) < 14 * 365)


# Está pegando fogo agora? Nessa porta ninguém bate.
func arde(casa: Node3D) -> bool:
	return casos.keys().any(func(fogo: Node3D) -> bool: return fogo.get_parent() == casa)


func fora_do_balcao(id: String) -> bool:
	return casos.keys().any(func(fogo: Node3D) -> bool: return fogo.lugar == "loja:" + id) \
		or de_fora.any(func(g: Dictionary) -> bool: return g.id == "loja:" + id)


# --- A cada quadro -----------------------------------------------------------

func passo(delta: float) -> void:
	for fogo: Node3D in casos.keys():
		andar(fogo, casos[fogo], delta)
	for corrida: Dictionary in correm.duplicate():
		correr(corrida, delta)
	if vila.perigo.encerrado:
		return
	if dentro_de:
		na_fumaca(delta)
	esquentar(delta)
	if queima > 0:
		arder(delta)
	mostrar()


func andar(fogo: Node3D, caso: Dictionary, delta: float) -> void:
	caso.tempo += delta
	if caso.tempo > CRIANCAS:
		for i in caso.criancas.size():
			var filho: Dictionary = caso.criancas[i]
			var pequeno := Pessoa.instantiate()
			Aparencia.vestir(pequeno, filho.nome + fogo.dono, {"usa_saia": filho.ela, "idade": "jovem", "altura": Vida.altura_de_crianca(maxi(3, floori((Partida.data - int(filho.nasceu)) / 365.25))),
				"barba": "limpa", "bengala": false, "usa_chapeu": false, "porte": 0.9})
			por_na_rua(fogo, pequeno, -2.4 - 0.7 * i, Callable())
			de_fora.append({"id": "", "boneco": pequeno, "lugar": fogo.lugar})
		caso.criancas = []
	for g: Dictionary in caso.gente:
		match g.estado:
			"dentro":
				g.quando -= delta
				if fogo.dano >= Fogo.PASSAGEM:
					prender(fogo, g)
				elif g.quando <= 0:
					escapar(fogo, g)
			"preso":
				pedir_socorro(fogo, g, delta)
				if fogo.dano >= Fogo.MORRE:
					perder(fogo, g)
				elif fogo.dano >= Fogo.VIZINHO_ENTRA and dentro_de != fogo and Fogo.da_historia(Partida, g.id):
					tirar(fogo, g)
					vila.noticias.text = textos.rua.vizinho_tirou.format({"quem": g.nome})
	if fogo.dano >= Fogo.MORRE and not caso.caiu:
		caso.caiu = true
		if dentro_de == fogo:
			cair_o_telhado()


# --- Sair correndo -----------------------------------------------------------

# Aparece na porta e corre para o meio da rua. Quem saiu tarde sai com a roupa queimando, e rola no chão.
func escapar(fogo: Node3D, g: Dictionary) -> void:
	g.estado = "fora"
	var queimando: bool = fogo.dano >= Fogo.ROUPA_PEGA
	if is_instance_valid(g.la):  # o doutor está na sala e vê a pessoa correr para a porta
		var ali: Node3D = g.la
		correm.append({"boneco": ali, "ate": vila.moradas.sala.saida.global_position, "depois": ali.queue_free})
	var pessoa := boneco_de(g.id)
	sair_para(fogo, g, pessoa, func() -> void:
		if queimando:
			await rolar_no_chao(pessoa)
		if is_instance_valid(pessoa):
			ficar_olhando(g.id, pessoa))
	if queimando:
		var fogo_na_roupa := Chamas.new()
		fogo_na_roupa.no_corpo = true
		fogo_na_roupa.largura = 0.42
		fogo_na_roupa.position.y = 0.7
		pessoa.add_child(fogo_na_roupa)
		pessoa.set_meta("chamas", fogo_na_roupa)
	vila.noticias.text = (textos.rua.saiu_queimando if queimando else textos.rua.saiu).format({"quem": g.nome})
	gritar(pessoa, g, textos.jeitos[Fogo.jeito(g.id)].grito)


func sair_para(fogo: Node3D, g: Dictionary, pessoa: Node3D, depois: Callable) -> void:
	g.boneco = pessoa
	por_na_rua(fogo, pessoa, -1.1 + 1.5 * de_fora.filter(func(outro: Dictionary) -> bool: return outro.lugar == fogo.lugar and outro.id != "").size(), depois)
	de_fora.append({"id": g.id, "boneco": pessoa, "lugar": fogo.lugar})


func por_na_rua(fogo: Node3D, pessoa: Node3D, x: float, depois: Callable) -> void:
	var casa: Node3D = fogo.get_parent()
	var folha: Node3D = casa.get_node_or_null("%Porta")
	if folha and not folha.esta_aberta():
		Som.tocar("porta_abre", folha)
		folha.mover(folha.ABERTA, 0.2)
	add_child(pessoa)
	pessoa.global_position = casa.to_global(Vector3(0, 0, fogo.tamanho.z / 2 + 0.3)) * Vector3(1, 0, 1)
	Luta.ir(em_panico(pessoa), pessoa, EM_PANICO[0], 0.2)
	correm.append({"boneco": pessoa, "ate": casa.to_global(Vector3(x, 0, fogo.tamanho.z / 2 + 4.4)) * Vector3(1, 0, 1), "depois": depois, "vira": casa.global_position})


# Os braços no ar, um de cada vez, até alguém mandar parar.
func em_panico(pessoa: Node3D) -> Tween:
	var gesto := Luta.comecar(pessoa, 1).set_loops()
	for pose: Dictionary in EM_PANICO:
		Luta.ir(gesto, pessoa, pose, 0.22)
	return gesto


func correr(corrida: Dictionary, delta: float) -> void:
	var pessoa: Variant = corrida.boneco
	if not is_instance_valid(pessoa):
		correm.erase(corrida)
		return
	var falta: Vector3 = (corrida.ate - pessoa.global_position) * Vector3(1, 0, 1)
	pessoa.global_rotation.y = atan2(falta.x, falta.z)
	pessoa.global_position = pessoa.global_position.move_toward(pessoa.global_position + falta, CORRE * delta)
	pessoa.animar(CORRE, delta)
	if falta.length() > 0.1:
		return
	correm.erase(corrida)
	pessoa.animar(0.0, delta)
	Luta.soltar(pessoa)
	if corrida.has("vira"):
		var reta: Vector3 = corrida.vira - pessoa.global_position
		pessoa.global_rotation.y = atan2(reta.x, reta.z)
	if corrida.depois.is_valid():
		corrida.depois.call()


# Deitado e girando sobre o próprio comprimento. A ordem das voltas: primeiro o rolo, depois deitar, depois o rumo.
static func deitar(pessoa: Node3D, rumo: float, rolo: float) -> void:
	var tamanho := pessoa.scale
	pessoa.basis = Basis(Vector3.UP, rumo) * Basis(Vector3.RIGHT, -PI / 2) * Basis(Vector3.UP, rolo) * Basis.from_scale(tamanho)


static func levantar(pessoa: Node3D, rumo: float) -> void:
	var tamanho := pessoa.scale
	pessoa.basis = Basis(Vector3.UP, rumo) * Basis.from_scale(tamanho)
	pessoa.position.y = 0.0


func rolar_no_chao(pessoa: Node3D) -> void:
	var rumo := pessoa.rotation.y
	Luta.soltar_ja(pessoa)
	pessoa.posando = true
	pessoa.position.y = 0.22
	var de := pessoa.position
	var volta := pessoa.create_tween()
	volta.tween_method(func(t: float) -> void:
		deitar(pessoa, rumo, TAU * t)
		pessoa.position = de + Vector3(cos(rumo), 0, -sin(rumo)) * 0.5 * sin(PI * t), 0.0, 2.0, 1.6)
	await volta.finished
	if not is_instance_valid(pessoa):
		return
	apagar_a_roupa(pessoa)
	levantar(pessoa, rumo)
	pessoa.posando = false


func apagar_a_roupa(pessoa: Node3D) -> void:
	if pessoa.has_meta("chamas"):
		pessoa.get_meta("chamas").morrer()
		pessoa.remove_meta("chamas")
	Som.tocar("liquido", pessoa, 0.6)


func ficar_olhando(id: String, pessoa: Node3D) -> void:
	Luta.ir(Luta.comecar(pessoa, 1), pessoa, OLHANDO[Fogo.jeito(id)], 0.6)


# --- Ficar preso -------------------------------------------------------------

func prender(fogo: Node3D, g: Dictionary) -> void:
	g.estado = "preso"
	g.grita = 1.5
	vila.noticias.text = textos.rua.preso.format({"quem": g.nome})
	if is_instance_valid(g.la):
		derrubar(g)
	Som.tocar("sino", null, 1.6)


func pedir_socorro(fogo: Node3D, g: Dictionary, delta: float) -> void:
	g.grita -= delta
	if g.grita > 0:
		return
	g.grita = GRITA
	gritar(fogo.get_parent() if dentro_de != fogo else g.la, g, Fogo.costume(g.id, textos.socorro))


# De longe ninguém ouve. De perto, a legenda diz de quem é a voz.
func gritar(de_onde: Node3D, g: Dictionary, frase: String) -> void:
	if not is_instance_valid(de_onde) or vila.distancia(de_onde) > 30.0 or vila.legenda.text != "":
		return
	Som.falar_na_rua(de_onde, voz(g.id), frase)
	var linha: String = vila.textos.disse.format({"nome": g.nome, "frase": frase})
	vila.legenda.text = linha
	get_tree().create_timer(2.6, false).timeout.connect(func() -> void:
		if vila.legenda.text == linha:
			vila.legenda.text = "")


# Alguém tirou a pessoa de lá, com vida: aparece sentada na rua, tossindo.
func tirar(fogo: Node3D, g: Dictionary) -> void:
	g.estado = "fora"
	g.tirado = true
	if is_instance_valid(g.la):
		g.la.queue_free()
	var pessoa := boneco_de(g.id)
	add_child(pessoa)
	var casa: Node3D = fogo.get_parent()
	pessoa.global_position = casa.to_global(Vector3(-1.1 + 1.5 * de_fora.size(), 0, fogo.tamanho.z / 2 + 3.0)) * Vector3(1, 0, 1)
	pessoa.global_rotation.y = casa.global_rotation.y
	g.boneco = pessoa
	de_fora.append({"id": g.id, "boneco": pessoa, "lugar": fogo.lugar})
	tossir(pessoa)


func tossir(pessoa: Node3D) -> void:
	var gesto := Luta.comecar(pessoa, 1).set_loops()
	for curva: float in [0.62, 0.4, 0.62, 0.36]:
		Luta.ir(gesto, pessoa, {"e": [Vector3(-60, -40, -20), -118.0], "d": [Vector3(-20, 0, 10), -40.0], "c": curva, "a": 1.0}, 0.22)
	gesto.tween_interval(1.3)


func perder(fogo: Node3D, g: Dictionary) -> void:
	if Fogo.da_historia(Partida, g.id):  # o doutor estava lá dentro, e o vizinho não pôde entrar
		tirar(fogo, g)
		vila.noticias.text = textos.rua.vizinho_tirou.format({"quem": g.nome})
		return
	g.estado = "morto"
	if is_instance_valid(g.la):
		g.la.queue_free()
	vila.noticias.text = textos.rua.morreu.format({"quem": g.nome})
	Som.tocar("sino", null, 0.55)
	Fogo.matar(Partida, fogo.lugar, g.id)


# --- O fim do fogo -----------------------------------------------------------

# Antes de contar o estrago: quem ficou lá dentro, e de quem é a casa agora.
func acertar(fogo: Node3D) -> void:
	if not casos.has(fogo):
		return
	for g: Dictionary in casos[fogo].gente:
		if g.estado == "preso" and fogo.dano >= Fogo.MORRE:
			perder(fogo, g)
		elif g.estado == "preso":
			tirar(fogo, g)
		elif g.estado == "dentro" and is_instance_valid(g.la):
			g.la.queue_free()
	if fogo.dono != "" and not Partida.vivo(fogo.dono):
		fogo.dono = Borboleta.dono_da(Partida, int(fogo.lugar.get_slice(":", 1)))


# Depois de contar o estrago. Devolve o que há para dizer das pessoas, ou "".
func terminou(fogo: Node3D) -> String:
	if not casos.has(fogo):
		return ""
	var gente: Array = casos[fogo].gente
	Fogo.fechar(Partida, fogo.lugar, fogo.dano)
	if Partida.incendios[fogo.lugar].causa == "viram":
		Fogo.acusar(Partida, fogo.lugar)
	casos.erase(fogo)
	var folha: Node3D = fogo.get_parent().get_node_or_null("%Porta")
	if folha:
		folha.mover(0.0)
	var frase := ""
	var tirados := gente.filter(func(g: Dictionary) -> bool: return g.has("tirado"))
	var mortos := gente.filter(func(g: Dictionary) -> bool: return g.estado == "morto")
	if not mortos.is_empty():
		frase = " " + textos.rua.morreu.format({"quem": nomes(mortos)})
	elif not tirados.is_empty():
		frase = " " + textos.rua.rua_tirou.format({"quem": nomes(tirados)})
	if dentro_de == fogo:
		sair_do_fogo()
	return frase


# Quem tem lugar na rua volta para ele. Quem não perdeu a casa entra nela. Os outros ficam olhando a cinza.
func arrumar() -> void:
	for g: Dictionary in de_fora.duplicate():
		if casos.keys().any(func(fogo: Node3D) -> bool: return fogo.lugar == g.lugar):
			continue
		var na_rua: Node3D = vila.moradas.na_rua(g.id) if g.id != "" and not g.id.begins_with("loja:") else null
		if not Partida.obras.has(g.lugar) or na_rua and na_rua.is_visible_in_tree():
			de_fora.erase(g)
			g.boneco.queue_free()


# Quem não teve ânimo de recomeçar senta no que sobrou da porta.
func velar(ficha: Dictionary, obra: Node3D) -> void:
	if ficha.vai or ficha.causa != "fogo" or not vila.moradas.fichas.has(ficha.quem) or not Partida.vivo(ficha.quem) \
			or de_fora.any(func(g: Dictionary) -> bool: return g.id == ficha.quem) or vila.moradas.na_rua(ficha.quem) != null:
		return
	var pessoa: Node3D = vila.moradas.boneco_de(ficha.quem)
	obra.add_child(pessoa)
	pessoa.position = obra.posto(0)
	pessoa.name = "DeLuto"
	Luta.ir(Luta.comecar(pessoa, 1), pessoa, DE_LUTO, 0.05)
	vila.get_node("Mapa").so_de_perto(pessoa)


# --- Entrar no fogo ----------------------------------------------------------

func alvos() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	if queima > 0 and borboleta.balde:
		lista.append({"no": vila.jogador, "dica": textos.rua.molhar_se, "acao": molhar_se, "cede": -30.0})
	for fogo: Node3D in casos:
		if casos[fogo].caiu:
			continue  # não há mais por onde entrar
		var la: Array = casos[fogo].gente.filter(func(g: Dictionary) -> bool: return g.estado in ["dentro", "preso"])
		var porta: Node3D = fogo.get_parent().get_node_or_null("Frente")
		lista.append({"no": porta if porta else fogo, "dica": textos.rua.entrar_vazia if la.is_empty() else textos.rua.entrar.format({"quem": nomes(la)}),
			"acao": entrar.bind(fogo), "alcance": 1.5 if porta else 3.4, "cede": -7.0 if not la.is_empty() else 1.0})
	for g: Dictionary in de_fora:
		if g.id != "" and not correm.any(func(corrida: Dictionary) -> bool: return is_same(corrida.boneco, g.boneco)):
			lista.append({"no": g.boneco, "dica": textos.rua.falar.format({"nome": nome(g.id)}), "acao": perguntar.bind(g.id, g.boneco), "alcance": 2.0, "cede": 0.2})
	return lista


func entrar(fogo: Node3D) -> void:
	var casa: Node3D = fogo.get_parent()
	var folha: Node3D = casa.get_node_or_null("%Porta")
	await vila.agir(func() -> void:
		if folha and not folha.esta_aberta():
			Som.tocar("quebra", folha)
			await folha.mover(folha.ABERTA, 0.2)
		await vila.escurecer(1.0))
	var moradas: Node3D = vila.moradas
	moradas.dentro = "fogo"
	var sala := Interior.new()
	moradas.add_child(sala)
	moradas.sala = sala
	sala.global_position = moradas.LONGE
	var da_casa: bool = not fogo.lugar.begins_with("loja:")
	sala.montar(vila.get_node("Mapa"), casa.cor_parede if da_casa else Color("d9c4a0"), casa.cor_detalhe if da_casa else Color("6b4a30"), enfeites(fogo), vila.hora_de_agora())
	pegar_fogo_na_sala(fogo)
	await vila.levar_para(sala.entrada.global_position, 0.0)
	vila.noticias.text = textos.dentro.entrou if not de_dentro().is_empty() else textos.dentro.entrou_vazia


# A visita acabou antes da hora: o fogo começou na casa em que o doutor toma café.
func pegar_com_ele_dentro(fogo: Node3D) -> void:
	var moradas: Node3D = vila.moradas
	for parte in moradas.sala.get_children():
		if "feicoes" in parte:
			parte.hide()
	for pessoa: Node3D in moradas.emprestados:
		pessoa.hide()
	moradas.soltar_dono()
	moradas.companheiro = null
	moradas.id_do_companheiro = ""
	moradas.dentro = "fogo"
	pegar_fogo_na_sala(fogo)
	vila.noticias.text = textos.dentro.comecou
	vila.jogador.tremer()


func pegar_fogo_na_sala(fogo: Node3D) -> void:
	dentro_de = fogo
	ar = 1.0
	focos.clear()
	var i := 0
	for g: Dictionary in casos[fogo].gente:
		if g.estado in ["dentro", "preso"]:
			g.la = boneco_de(g.id)
			vila.moradas.sala.add_child(g.la)
			g.la.position = CAIDOS[i % CAIDOS.size()]
			g.la.rotation.y = 0.4 * i
			if g.estado == "preso":
				derrubar(g)
			else:
				em_panico(g.la)
			i += 1
	acender_focos()


func derrubar(g: Dictionary) -> void:
	Luta.soltar_ja(g.la)
	g.la.posando = true
	g.la.position.y = 0.2
	deitar(g.la, g.la.rotation.y, 0.5)


# Quanto mais a casa queima, mais cantos da sala pegam.
func acender_focos() -> void:
	var certos := mini(FOCOS.size(), 2 + floori(dentro_de.dano * 8.0))
	while focos.size() < certos:
		var novo := Chamas.new()
		novo.altura = 2.4
		novo.largura = 0.62
		novo.quantas = 26
		novo.fumaca = true
		novo.clareia = focos.size() < 2
		novo.position = FOCOS[focos.size()]
		vila.moradas.sala.add_child(novo)
		focos.append(novo)


func de_dentro() -> Array:
	return casos[dentro_de].gente.filter(func(g: Dictionary) -> bool: return g.estado in ["dentro", "preso"] and is_instance_valid(g.la)) if casos.has(dentro_de) else []


func alvos_de_dentro() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	if queima > 0 and borboleta.balde:
		lista.append({"no": vila.jogador, "dica": textos.rua.molhar_se, "acao": molhar_se, "cede": -30.0})
	lista.append({"no": vila.moradas.sala.saida, "dica": textos.dentro.sair if carregando.is_empty() else textos.dentro.sair_com.format({"quem": carregando.nome}),
		"acao": sair_do_fogo, "alcance": 1.8})
	if carregando.is_empty():
		for g: Dictionary in de_dentro():
			lista.append({"no": g.la, "dica": textos.dentro.pegar.format({"quem": g.nome}), "acao": carregar.bind(g), "alcance": 1.9})
	return lista


# Ergue a pessoa e a põe atravessada nos ombros. Os braços a seguram, e as pernas andam mais devagar.
func carregar(g: Dictionary) -> void:
	carregando = g
	g.estado = "costas"
	Luta.soltar_ja(g.la)
	vila.legendar(null, "Bento", textos.bento.carrega)
	await vila.agir(func() -> void:
		await vila.gestos.chegar(g.la.global_position, 0.7)
		vila.jogador.boneco.posando = true
		await vila.gestos.abaixar(1.0, 0.3)
		nas_costas(g.la)
		await vila.gestos.abaixar(0.0, 0.45)
		vila.jogador.boneco.posando = false)
	vila.jogador.carga = Fogo.PESO
	Luta.ir(Luta.comecar(vila.jogador.boneco, 1), vila.jogador.boneco, CARREGA, 0.2)


func nas_costas(pessoa: Node3D) -> void:
	var tamanho := pessoa.scale
	pessoa.posando = true
	pessoa.reparent(vila.jogador.boneco, false)
	# O comprimento do corpo vai de um ombro ao outro, com o rosto para baixo.
	pessoa.basis = Basis(Vector3.BACK, PI / 2) * Basis(Vector3.UP, -PI / 2) * Basis.from_scale(tamanho)
	pessoa.position = Vector3(0.85 * tamanho.y, 1.52, -0.12)


func sair_do_fogo() -> void:
	var fogo := dentro_de
	var g := carregando
	var casa: Node3D = fogo.get_parent()
	# Uns passos adiante da porta: colada na parede, a câmera ficaria dentro das chamas.
	var ate: Vector3 = casa.to_global(Vector3(1.0, 0, fogo.tamanho.z / 2 + 3.2)) * Vector3(1, 0, 1)
	dentro_de = null
	carregando = {}
	await vila.levar_para(ate, casa.global_rotation.y + PI, func() -> void:
		focos.clear()
		vila.jogador.carga = 1.0
		if not g.is_empty():
			Luta.soltar_ja(vila.jogador.boneco)
			g.la.queue_free()
			tirar(fogo, g)
			g.erase("tirado")  # este quem tirou foi o doutor
		vila.moradas.desmontar())
	if queima > 0:
		em_panico(vila.jogador.boneco)
	if g.is_empty() or vila.perigo.encerrado:
		return
	Fogo.salvou(Partida, fogo.lugar, g.id)
	vila.noticias.text = textos.dentro.salvou.format({"quem": g.nome})
	vila.legendar(null, voz(g.id), Fogo.costume(g.id, textos.salvo))
	arrumar()


func cair_o_telhado() -> void:
	Som.tocar("quebra", null, 0.6)
	vila.jogador.tremer()
	vila.noticias.text = textos.dentro.telhado
	var mapa: Node3D = vila.get_node("Mapa")
	for i in 5:
		var viga: Node3D = mapa.bloco(Vector3(2.6, 0.18, 0.18), Vector3(-2.4 + 1.2 * i, 3.2, -1.8 + 0.7 * (i % 3)), Materiais.madeira(Color("1c1510")), false, vila.moradas.sala)
		viga.rotation.y = 0.8 * i
		var queda := viga.create_tween().set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		queda.tween_property(viga, "position:y", 0.12 + 0.05 * i, 0.5 + 0.08 * i)
	ferir(Fogo.TELHADO, "queimado")


# --- O doutor no fogo --------------------------------------------------------

func na_fumaca(delta: float) -> void:
	acender_focos()
	var antes := ar
	ar = Fogo.respirar(ar, dentro_de.forca, delta)
	if ar <= 0.4 and antes > 0.4:
		vila.legendar(null, "Bento", textos.bento.fumaca)
	if ar <= 0:
		if antes > 0:
			vila.noticias.text = textos.dentro.sem_ar
		perder_vida(Fogo.FUMACA_TIRA * delta, "fumaca")


# A que distância do fogo ele está, e se passou do ponto.
func esquentar(delta: float) -> void:
	var antes := calor
	calor = clampf(calor + (Fogo.ESQUENTA if encostou() else -Fogo.ESFRIA) * delta, 0.0, 1.0)
	if queima > 0:
		return
	if calor > 0.35 and antes <= 0.35:
		vila.noticias.text = textos.rua.calor
	if calor >= 1:
		pegar_fogo()


func encostou() -> bool:
	var ponto: Vector3 = vila.jogador.global_position
	if vila.jogador.cavalo or vila.jogador.nadando:
		return false
	if dentro_de:
		return focos.any(func(foco: Node3D) -> bool: return vila.distancia(foco) < QUEIMA_AQUI)
	return ponto.x < 60 and borboleta.fogos.any(func(fogo: Node3D) -> bool:
		return fogo.forca > 0.25 and Fogo.distancia_da_parede(fogo.to_local(ponto), fogo.tamanho) < (Fogo.ENCOSTA if fogo.lugar != "" else 0.1))


func pegar_fogo() -> void:
	if queima > 0:
		return
	queima = 1.0
	grito = 0.0
	no_corpo = Chamas.new()
	no_corpo.no_corpo = true
	no_corpo.quantas = 34
	no_corpo.largura = 0.45
	no_corpo.position.y = 0.7
	vila.jogador.boneco.add_child(no_corpo)
	vila.jogador.tremer()
	if carregando.is_empty():
		em_panico(vila.jogador.boneco)
	vila.noticias.text = textos.rua.queimando.format({"como": textos.rua.como_apagar})


# A roupa queima até alguém apagar. A chuva ajuda, a água resolve, e rolar no chão também.
func arder(delta: float) -> void:
	if vila.jogador.arredores and vila.jogador.arredores.fundura(vila.jogador.global_position) > 0.4:
		apagar()
		return
	if vila.tempo_de_hoje() == "chuva" and not dentro_de:
		diminuir(0.16 * delta)
	grito -= delta
	if grito <= 0 and queima > 0:
		grito = 5.0
		vila.legendar(null, "Bento", textos.bento.queima.pick_random())
	perder_vida(Fogo.CHAMA_TIRA * delta, "queimado")


func diminuir(quanto: float) -> void:
	queima = maxf(queima - quanto, 0.0)
	if queima <= 0:
		apagar()


func apagar() -> void:
	queima = 0.0
	calor = 0.0
	if is_instance_valid(no_corpo):
		no_corpo.morrer()
	no_corpo = null
	if carregando.is_empty():
		Luta.soltar(vila.jogador.boneco)
	Som.tocar("liquido", null, 0.6)
	vila.noticias.text = textos.rua.apagou
	vila.legendar(null, "Bento", textos.bento.apagou.pick_random())


# O mesmo salto da esquiva. Com a roupa em chamas, ele vira uma volta inteira no chão.
func rolar() -> void:
	if queima <= 0 or not carregando.is_empty():
		return
	var boneco: Node3D = vila.jogador.boneco
	var rumo := boneco.rotation.y
	Luta.largar(boneco)
	boneco.posando = true
	boneco.position.y = 0.25
	var volta := create_tween()
	volta.tween_method(func(t: float) -> void: deitar(boneco, rumo, TAU * t), 0.0, 1.0, 0.45)
	await volta.finished
	levantar(boneco, rumo)
	boneco.posando = false
	if vila.perigo.encerrado:
		return
	diminuir(Fogo.ROLAR)
	if queima > 0:
		em_panico(boneco)


func molhar_se() -> void:
	borboleta.balde.queue_free()
	borboleta.balde = null
	borboleta.espirrar(vila.jogador.global_position + Vector3.UP * 2.0, vila.jogador.global_position + vila.jogador.boneco.global_basis.z)
	apagar()


# A vida é um número inteiro, e o fogo tira aos pedacinhos: o que não fez um ponto fica guardado em "resto".
func perder_vida(quanto: float, de: String) -> void:
	resto += quanto
	var pontos := floori(resto)
	resto -= pontos
	if pontos > 0:
		ferir(pontos, de)


func ferir(pontos: int, de: String) -> void:
	if vila.perigo.encerrado:
		return
	Partida.vida = maxi(0, Partida.vida - pontos)
	if Partida.vida == 0:
		vila.perigo.sina.morrer("", de)


func mostrar() -> void:
	veu.visible = dentro_de != null or queima > 0
	veu.material.set_shader_parameter("fumaca", 1.0 - 0.85 * ar if dentro_de else 0.0)
	veu.material.set_shader_parameter("brasa", queima)
	quadro.text = textos.dentro.ar.format({"n": roundi(ar * 100)}) if dentro_de else ""
	quadro.position.y = maxf(168.0, vila.noticias.get_rect().end.y + 2.0)  # um recado de duas linhas empurra o ar para baixo


# --- Falar do que houve ------------------------------------------------------

func opcao(texto: String, acao: Callable, ativa := true) -> Dictionary:
	return {"texto": texto, "acao": acao, "ativa": ativa}


# Na conversa com um morador, uma vez por dia.
func caminhos(id: String) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	if not Fogo.de_quem(Partida, id).is_empty() and not "fogo:" + id in Partida.feito_hoje:
		lista.append(opcao(textos.conversa.pergunta, func() -> void:
			Partida.feito_hoje.append("fogo:" + id)
			contar(id, vila.prosa.boneco(id))))
	return lista


func da_loja(id: String) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	if not Fogo.de_quem(Partida, "loja:" + id).is_empty():
		lista.append(opcao(textos.conversa.pergunta, contar.bind("loja:" + id, vila.comercio.donos[id])))
	return lista


# No painel da obra: o que a cinza mostra, e com quem dá para falar.
func pista(lugar: String) -> String:
	return "\n\n" + textos.causas[Partida.incendios[lugar].causa].pista if Partida.incendios.has(lugar) else ""


func da_obra(lugar: String) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	if Partida.incendios.has(lugar):
		for id: String in Partida.incendios[lugar].gente:
			if not Fogo.de_quem(Partida, id).is_empty():
				lista.append(opcao(textos.conversa.da_obra.format({"nome": nome(id)}), contar.bind(id, null)))
	return lista


func perguntar(id: String, pessoa: Node3D) -> void:
	vila.abrir_painel()
	Luta.soltar_ja(pessoa)
	vila.gestos.aproximar(pessoa)
	contar(id, pessoa)


# Primeiro o que aconteceu, depois o que a pessoa fez com aquilo. São duas gravações, uma atrás da outra.
func contar(id: String, pessoa: Node3D) -> void:
	var frases := Fogo.depoimento(Partida, id)
	Som.falar_em_fila(voz(id), frases)
	if pessoa:
		vila.gestos.falar(pessoa)
	var causa: String = Fogo.de_quem(Partida, id).causa
	var opcoes: Array[Dictionary] = []
	if causa == "posto":
		opcoes.append(opcao(textos.conversa.confessar, func() -> void:
			Fogo.confessar(Partida, id)
			vila.perigo.policiar()
			fechar(id, textos.conversa.confessou)))
	if causa != "viram":
		opcoes.append(opcao(textos.conversa.consolar, func() -> void:
			Fogo.consolar(Partida, id)
			fechar(id, textos.conversa.consolou[Fogo.jeito(id)]), not "consolou:" + id in Partida.feito_hoje))
	opcoes.append(opcao(textos.conversa.fechar, vila.fechar_painel).merged({"sai": true}))
	vila.painel.mostrar(nome(id), "\n\n".join(frases), opcoes)


func fechar(id: String, texto: String) -> void:
	Som.falar("Narrador", texto)
	vila.painel.mostrar(nome(id), texto, [opcao(textos.conversa.fechar, vila.fechar_painel)] as Array[Dictionary])
