extends Node3D
# A roça do doutor: oito canteiros, o cesto e a cerca, entre o açude e a roça velha.
# Quanto cresce, o que morre e quem traz semente está em regras/roca.gd.

const Roca = preload("res://regras/roca.gd")
const Oficio = preload("res://regras/oficio.gd")
const Lugares = preload("res://regras/lugares.gd")
const Materiais = preload("res://vila/materiais.gd")
const Lavoura = preload("res://vila/lavoura.gd")

const CESTO := Vector3(-40.6, 0, 8.4)
const PERTO := 1.5

var campo: Node3D
var vila: Node3D
var textos: Dictionary
var canteiros: Array[Node3D] = []
var plantas: Array[MeshInstance3D] = []
var terras: Array[MeshInstance3D] = []
var cesto := Marker3D.new()
var cerca := Node3D.new()
var agua := 0  # regas que ainda há na cabaça. De noite ela seca
var escolhida := ""  # a semente que vai no próximo canteiro


func comecar(dono: Node3D) -> void:
	campo = dono
	vila = dono.vila
	textos = dono.textos.roca
	for i in Roca.CANTEIROS:
		var lugar := Marker3D.new()
		lugar.position = Vector3(-51.7 + 3.1 * (i % 4), 0, 9.6 + 2.8 * floori(i / 4.0))
		add_child(lugar)
		canteiros.append(lugar)
		terras.append(vila.get_node("Mapa").bloco(Vector3(2.4, 0.16, 1.7), Vector3(0, 0.06, 0), terra(false), false, lugar))
		var planta := MeshInstance3D.new()
		lugar.add_child(planta)
		plantas.append(planta)
	cesto.position = CESTO
	add_child(cesto)
	montar_cesto()
	add_child(cerca)
	if Partida.campo.roca.cerca:
		montar_cerca()
	for i in Roca.CANTEIROS:
		desenhar(i)


func terra(molhada: bool) -> Material:
	return Materiais.areia(Color("4a2f20") if molhada else Color("7a5236"))


func desenhar(i: int) -> void:
	var canteiro: Dictionary = Partida.campo.roca.canteiros[i]
	terras[i].material_override = terra(canteiro.regado)
	plantas[i].visible = canteiro.planta != ""
	if canteiro.planta == "":
		return
	plantas[i].mesh = Lavoura.canteiro(canteiro.planta, Roca.tamanho(canteiro))
	plantas[i].material_override = Lavoura.material(canteiro.seco > 0 and not canteiro.regado)
	plantas[i].visibility_range_end = 90.0


func montar_cesto() -> void:
	var mapa: Node3D = vila.get_node("Mapa")
	var palha := Materiais.pano(Color("b8975a"))
	for item: Array in [[0.0, 0.32, 0.26, 0.45], [0.62, 0.2, 0.16, 0.3]]:
		var balaio := MeshInstance3D.new()
		balaio.mesh = CylinderMesh.new()
		balaio.mesh.top_radius = item[1]
		balaio.mesh.bottom_radius = item[2]
		balaio.mesh.height = item[3]
		balaio.mesh.radial_segments = 12
		balaio.mesh.rings = 1
		balaio.material_override = palha
		balaio.position = Vector3(item[0], item[3] / 2, 0)
		cesto.add_child(balaio)
	mapa.bloco(Vector3(0.05, 1.5, 0.05), Vector3(-0.5, 0.72, 0.1), Materiais.madeira(Color("8a643f")), false, cesto).rotation.z = 0.12  # o cabo da enxada
	mapa.bloco(Vector3(0.22, 0.05, 0.14), Vector3(-0.58, 0.05, 0.14), Materiais.cal(Color("55504c")), false, cesto)


# Estacas e duas varas. Há duas passagens: uma para o açude e outra para a trilha.
func montar_cerca() -> void:
	var mapa: Node3D = vila.get_node("Mapa")
	var madeira := Materiais.madeira(Color("6b4a30"))
	var r: Rect2 = Lugares.LAVOURA.grow(-0.3)
	var a := Vector3(r.position.x, 0, r.position.y)
	var c := Vector3(r.end.x, 0, r.end.y)
	var lados := [
		[a, Vector3(-48.4, 0, a.z)], [Vector3(-46.2, 0, a.z), Vector3(c.x, 0, a.z)],
		[Vector3(a.x, 0, c.z), c], [a, Vector3(a.x, 0, c.z)],
		[Vector3(c.x, 0, a.z), Vector3(c.x, 0, 10.0)], [Vector3(c.x, 0, 12.2), c]]
	for lado: Array in lados:
		var reta: Vector3 = lado[1] - lado[0]
		var meio: Vector3 = (lado[0] + lado[1]) / 2
		var grossura := Vector3(maxf(absf(reta.x), 0.06), 0.06, maxf(absf(reta.z), 0.06))
		for altura: float in [0.4, 0.8]:
			mapa.bloco(grossura, meio + Vector3.UP * altura, madeira, false, cerca)
		var estacas := maxi(2, ceili(reta.length() / 1.2) + 1)
		for i in estacas:
			mapa.bloco(Vector3(0.09, 1.05, 0.09), lado[0] + reta * i / (estacas - 1) + Vector3.UP * 0.5, madeira, false, cerca).rotation.z = 0.07 * sin(i * 5.0)
		mapa.parede(Vector3(grossura.x + 0.1, 2.0, grossura.z + 0.1), meio + Vector3.UP, cerca)
	mapa.juntar(cerca)


# --- O que dá para fazer aqui ------------------------------------------------

func alvos() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var medico: Vector3 = vila.jogador.global_position
	if medico.distance_to(Lugares.LISTA.acude.centro) > 26.0:
		return lista  # longe dali, ninguém pergunta pela roça
	lista.append({"no": cesto, "dica": textos.cesto, "acao": abrir, "alcance": 1.6})
	for i in canteiros.size():
		lista.append({"no": canteiros[i], "dica": dica(i), "acao": mexer.bind(i), "alcance": PERTO})
	# A cabaça só pede água de quem tem planta com sede.
	if agua < Roca.CABACA and vila.jogador.arredores.fundura(medico) > 0.0 and Partida.campo.roca.canteiros.any(Roca.quer_agua):
		lista.append({"no": vila.jogador, "dica": textos.encher, "acao": encher, "cede": 1.0})
	return lista


func nome(planta: String) -> String:
	return campo.textos.plantas[planta].nome.to_lower()


func semente_da_vez() -> String:
	return escolhida if int(Partida.campo.roca.sementes.get(escolhida, 0)) > 0 else ""


func dica(i: int) -> String:
	var canteiro: Dictionary = Partida.campo.roca.canteiros[i]
	if canteiro.planta == "":
		return textos.plantar.format({"nome": nome(semente_da_vez())}) if semente_da_vez() else textos.cavar
	var qual: String = "colher" if Roca.madura(canteiro) else "regar" if Roca.quer_agua(canteiro) and agua > 0 else "olhar"
	return textos[qual].format({"nome": nome(canteiro.planta)})


func mexer(i: int) -> void:
	var canteiro: Dictionary = Partida.campo.roca.canteiros[i]
	if canteiro.planta == "":
		if semente_da_vez():
			await semear(i, semente_da_vez())
		else:
			escolher(i)
	elif Roca.madura(canteiro):
		await colher(i)
	elif Roca.quer_agua(canteiro) and agua > 0:
		await regar(i)
	else:
		olhar(canteiro)


func olhar(canteiro: Dictionary) -> void:
	var faltam := Roca.faltam(canteiro)
	campo.avisar((textos.falta_um if faltam <= 1 else textos.falta).format({"nome": campo.textos.plantas[canteiro.planta].nome, "n": faltam})
		+ (textos.regado if canteiro.regado else textos.sede + " " + textos.sem_agua))


# O corpo: chega perto, abaixa, mexe na terra e levanta.
func agachar(i: int, som: String, tom := 1.0) -> void:
	var gestos: Node3D = vila.gestos
	var boneco: Node3D = vila.jogador.boneco
	await gestos.virar(boneco, canteiros[i].global_position)
	boneco.posando = true
	gestos.braco(boneco, "E", "estender", 0.3)
	await gestos.abaixar(1.0, 0.35)
	Som.tocar(som, canteiros[i], tom)
	await gestos.esperar(0.45)
	gestos.braco(boneco, "E", "solto", 0.3)
	await gestos.abaixar(0.0, 0.3)
	boneco.posando = false


func semear(i: int, planta: String) -> void:
	await vila.agir(agachar.bind(i, "folhas", 0.7))
	if not Roca.semear(Partida.campo.roca, i, planta, Partida.chove()):
		return
	desenhar(i)
	var texto: String = textos.semear.format({"agua": textos.molhada if Partida.chove() else textos.agora_agua})
	# Quem vira a terra acha minhoca uma vez em cada duas.
	if Partida.corpo.randf() < 0.5:
		Partida.campo.pesca.iscas += 1
		texto += textos.minhoca
	campo.avisar(texto)
	campo.anotar(Partida, "plantou")


func encher() -> void:
	Som.tocar("liquido", null, 0.8)
	agua = Roca.CABACA
	campo.avisar(textos.encheu)


func regar(i: int) -> void:
	await vila.agir(agachar.bind(i, "liquido"))
	Partida.campo.roca.canteiros[i].regado = true
	agua -= 1
	desenhar(i)
	campo.avisar(textos.regou.format({"n": agua}) if agua > 0 else textos.regou_tudo)


func colher(i: int) -> void:
	await vila.agir(agachar.bind(i, "folhas"))
	var planta: String = Partida.campo.roca.canteiros[i].planta
	var veio := Roca.colher(Partida, i)
	if veio.is_empty():
		return
	desenhar(i)
	campo.avisar(textos.colheu.format({"n": veio.quanto, "coisa": campo.textos.plantas[planta].coisa}))
	campo.anotar(Partida, "colheu")


# --- O cesto e as sementes ---------------------------------------------------

func abrir() -> void:
	vila.abrir_painel()
	vila.gestos.virar(vila.jogador.boneco, cesto.global_position)
	mostrar()


func mostrar(antes := "") -> void:
	var roca: Dictionary = Partida.campo.roca
	var tem: Array = Oficio.COLHEITAS.keys().filter(func(coisa: String) -> bool: return Oficio.quanto_tem(coisa, Partida) > 0)
	var sementes: Array = roca.sementes.keys().filter(func(planta: String) -> bool: return roca.sementes[planta] > 0)
	var texto: String = textos.texto.format({
		"tem": lista(tem, vila.propriedade.textos.colheitas, func(coisa: String) -> int: return Oficio.quanto_tem(coisa, Partida)),
		"sementes": lista(sementes, null, func(planta: String) -> int: return roca.sementes[planta]),
		"iscas": Partida.campo.pesca.iscas, "cerca": textos.fechada if roca.cerca else textos.aberta})
	var opcoes: Array[Dictionary] = [
		{"texto": textos.escolher, "acao": escolher.bind(-1), "ativa": not sementes.is_empty()},
		{"texto": textos.cesta.format({"n": Roca.CESTA}), "acao": dar_cesta, "ativa": Roca.pode_dar_cesta(Partida)}]
	if not roca.cerca:
		opcoes.append({"texto": textos.cerca.format({"n": Roca.PRECO_DA_CERCA}), "acao": cercar, "ativa": Partida.dinheiro >= Roca.PRECO_DA_CERCA})
	if roca.sementes.size() < Roca.PLANTAS.size():
		opcoes.append({"texto": textos.novas, "acao": novas})
	opcoes.append({"texto": textos.fechar, "acao": vila.fechar_painel, "sai": true})
	vila.painel.mostrar(textos.titulo, antes + ("\n\n" if antes else "") + texto, opcoes)


func lista(ids: Array, nomes: Variant, quanto: Callable) -> String:
	if ids.is_empty():
		return textos.nada
	return ", ".join(ids.map(func(id: String) -> String:
		return "%s %d" % [nomes[id].to_lower() if nomes else nome(id), quanto.call(id)]))


# "i" é o canteiro à espera, ou -1 quando se escolhe no cesto.
func escolher(i: int) -> void:
	if i >= 0:
		vila.abrir_painel()
	var opcoes: Array[Dictionary] = []
	for planta: String in Partida.campo.roca.sementes:
		var n: int = Partida.campo.roca.sementes[planta]
		var regra: Dictionary = Roca.PLANTAS[planta]
		opcoes.append({"texto": textos.opcao.format({"nome": campo.textos.plantas[planta].nome, "n": n, "dias": regra.dias,
			"rustica": textos.rustica if regra.rustica else "", "coisa": campo.textos.plantas[planta].coisa}),
			"ativa": n > 0, "acao": separar.bind(planta, i)})
	opcoes.append({"texto": textos.voltar, "acao": vila.fechar_painel if i >= 0 else mostrar, "sai": true})
	vila.painel.mostrar(textos.titulo, textos.qual, opcoes)


func separar(planta: String, i: int) -> void:
	escolhida = planta
	vila.fechar_painel()
	if i >= 0:
		await semear(i, planta)
	else:
		campo.avisar(textos.escolheu.format({"nome": nome(planta)}))


func novas() -> void:
	var linhas: Array[String] = []
	for planta: String in Roca.PLANTAS:
		if not Partida.campo.roca.sementes.has(planta):
			linhas.append("%s: %s" % [campo.textos.plantas[planta].nome, campo.textos.plantas[planta].falta])
	var opcoes: Array[Dictionary] = [{"texto": textos.voltar, "acao": mostrar, "sai": true}]
	vila.painel.mostrar(textos.novas_titulo, "\n".join(linhas), opcoes)


func cercar() -> void:
	if Roca.cercar(Partida):
		montar_cerca()
		Som.tocar("moeda")
		mostrar(textos.cercou)


func dar_cesta() -> void:
	if Roca.dar_cesta(Partida):
		campo.anotar(Partida, "deu_cesta")
		mostrar(textos.deu_cesta)
