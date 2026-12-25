extends Node3D
# Uma casa ou loja sendo erguida de novo: esteios, varas, barro, caibros e telhas, nessa ordem, como na taipa.
# Todas as peças já existem desde o começo. O que muda é quantas a placa de vídeo desenha.
# Fica dentro da construção de verdade, no lugar das paredes, enquanto a obra dura.

const Materiais = preload("res://vila/materiais.gd")
const Luta = preload("res://vila/luta.gd")
const Pessoa = preload("res://vila/pessoa.tscn")
const Aparencia = preload("res://vila/aparencia.gd")
const Borboleta = preload("res://regras/borboleta.gd")

# Em que parte da obra (de 0 a 1) cada etapa começa. A última acaba em 1.
const ETAPAS := {"esteios": 0.0, "varas": 0.1, "barro": 0.3, "caibros": 0.68, "telhas": 0.8, "fim": 1.0}
const ALTURA := 3.0
const CUME := 4.4
const DIA_DE_TRABALHO := 300.0  # segundos que a parte de hoje leva para aparecer, com o jogador olhando
const DE_PERTO := 40.0  # metros: mais longe, ninguém vê martelo, e cada pessoa pesa para o celular

var ficha: Dictionary  # a mesma de Partida.obras: "feito", "total", "vai"...
var medidas := Vector2(5.0, 4.0)  # largura e fundo
var mostra := 0.0  # a parte que se vê agora
var pecas := {}  # cada etapa e a sua MultiMesh
var pilha: Node3D  # o material que espera no chão
var gente: Array[Node3D] = []
var espera: Array[float] = []
var medico: Node3D
var hora := 7.5
var chove := false


func montar(nova: Dictionary, tamanho: Vector2, cor: Color, dono: Callable, doutor: Node3D) -> void:
	ficha = nova
	medidas = tamanho
	medico = doutor
	esqueleto(cor)
	empilhar()
	mostra = parte()
	desenhar()
	if ficha.vai:
		for i in 2 + int("ferramentas" in Partida.mudancas):
			contratar(i, dono)


# --- As contas ---------------------------------------------------------------

# Quanto da obra está pronto nesta hora: o que já estava ontem mais o pedaço do dia que passou.
func parte() -> float:
	return (ficha.feito + Borboleta.ritmo(Partida, ficha) * andado(hora)) / ficha.total


# Das 7h30 às 18h. Antes é 0, depois é 1.
static func andado(que_horas: float) -> float:
	return clampf((que_horas - 7.5) / 10.5, 0.0, 1.0)


# Quantas peças de uma etapa aparecem quando a obra está em "t".
static func quantas(etapa: String, t: float, total: int) -> int:
	var nomes := ETAPAS.keys()
	var fim: float = ETAPAS[nomes[nomes.find(etapa) + 1]]
	return roundi(total * clampf((t - ETAPAS[etapa]) / (fim - ETAPAS[etapa]), 0.0, 1.0))


# --- As peças ----------------------------------------------------------------

func esqueleto(cor: Color) -> void:
	var l := medidas.x / 2
	var f := medidas.y / 2
	var esteios: Array[Transform3D] = []
	for x: float in [-l, -l / 3, l / 3, l]:
		for z: float in [-f, f]:
			esteios.append(em(Vector3(x, ALTURA / 2, z), Vector3(0.16, ALTURA, 0.16)))
	# As varas amarram os esteios, de baixo para cima.
	var varas: Array[Transform3D] = []
	for i in 7:
		var y := 0.3 + 0.4 * i
		for lado: float in [-1.0, 1.0]:
			varas.append(em(Vector3(0, y, f * lado), Vector3(medidas.x, 0.05, 0.05)))
			varas.append(em(Vector3(l * lado, y, 0), Vector3(0.05, 0.05, medidas.y)))
	# O barro sobe em fiadas, dando a volta na casa, e respeita a porta e as janelas.
	var barro: Array[Transform3D] = []
	var bloco := Vector3(0.5, 0.375, 0.2)
	for fiada in 8:
		var y := bloco.y * (fiada + 0.5)
		for i in roundi(medidas.x / bloco.x):
			var x := -l + bloco.x * (i + 0.5)
			var vao := absf(x) < 0.5 and y < 2.1 or absf(absf(x) - 1.6) < 0.45 and y > 1.1 and y < 2.2
			if not vao:
				barro.append(em(Vector3(x, y, f - 0.1), bloco))
			barro.append(em(Vector3(x, y, -f + 0.1), bloco))
		for i in roundi(medidas.y / bloco.x):
			var z := -f + bloco.x * (i + 0.5)
			for lado: float in [-1.0, 1.0]:
				barro.append(em(Vector3((l - 0.1) * lado, y, z), Vector3(bloco.z, bloco.y, bloco.x)))
	# O telhado: duas águas que se encontram no cume, em cima do meio da casa.
	var agua := Vector2(f + 0.6, CUME - ALTURA)
	var ladeira := atan2(agua.y, agua.x)
	var caibros: Array[Transform3D] = []
	var telhas: Array[Transform3D] = []
	for i in 7:
		var x := -l + medidas.x * i / 6.0
		for lado: float in [-1.0, 1.0]:  # aos pares: um caibro escora o outro
			caibros.append(em(Vector3(x, ALTURA + agua.y / 2, agua.x / 2 * lado), Vector3(0.08, 0.08, agua.length()), ladeira * lado))
	for fila in 6:  # da beira para o cume
		for lado: float in [-1.0, 1.0]:
			for i in 10:
				var t := (fila + 0.5) / 6.0
				telhas.append(em(Vector3(-l + medidas.x * (i + 0.5) / 10.0, ALTURA + 0.08 + agua.y * t, agua.x * (1 - t) * lado),
					Vector3(medidas.x / 10.0 - 0.03, 0.07, agua.length() / 6.0 + 0.06), ladeira * lado))
	var madeira := Materiais.madeira(Color("7a5638"))
	pecas = {"esteios": muitas(esteios, madeira), "varas": muitas(varas, Materiais.madeira(Color("9a7a50"))),
		"barro": muitas(barro, Materiais.cal(Color("a8714a").lerp(cor, 0.15))), "caibros": muitas(caibros, madeira), "telhas": muitas(telhas, Materiais.telha())}


# "tamanho" estica um cubo de 1 metro, e "inclina" o deita como uma água de telhado.
static func em(onde: Vector3, tamanho: Vector3, inclina := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, inclina) * Basis.from_scale(tamanho), onde)


func muitas(lugares: Array[Transform3D], material: Material) -> MultiMesh:
	var cubo := BoxMesh.new()
	cubo.material = material
	var todas := MultiMesh.new()
	todas.transform_format = MultiMesh.TRANSFORM_3D
	todas.mesh = cubo
	todas.instance_count = lugares.size()
	for i in lugares.size():
		todas.set_instance_transform(i, lugares[i])
	var no := MultiMeshInstance3D.new()
	no.multimesh = todas
	no.visibility_range_end = 110.0
	add_child(no)
	return todas


# Um monte de tábuas e outro de telhas, que baixam conforme a obra sobe.
func empilhar() -> void:
	pilha = Node3D.new()
	pilha.position = Vector3(medidas.x / 2 + 0.9, 0, medidas.y / 2 + 0.4)
	add_child(pilha)
	for item: Array in [[Vector3(0.7, 0.5, 1.6), Vector3(0, 0.25, 0), Materiais.madeira(Color("9a7a50"))],
			[Vector3(0.6, 0.45, 0.6), Vector3(0, 0.22, 1.4), Materiais.telha()]]:
		var forma := BoxMesh.new()
		forma.size = item[0]
		var monte := MeshInstance3D.new()
		monte.mesh = forma
		monte.position = item[1]
		monte.material_override = item[2]
		monte.visibility_range_end = 50.0
		pilha.add_child(monte)


func desenhar() -> void:
	for etapa: String in pecas:
		pecas[etapa].visible_instance_count = quantas(etapa, mostra, pecas[etapa].instance_count)
	pilha.scale.y = maxf(1.0 - mostra, 0.08)


# --- Quem trabalha -----------------------------------------------------------

func contratar(i: int, dono: Callable) -> void:
	var alguem: Node3D = dono.call() if i == 0 and dono.is_valid() else null
	if alguem == null:
		alguem = Pessoa.instantiate()
		Aparencia.vestir(alguem, "ajudante %d" % i, {"usa_saia": false, "idade": "adulto"}, absi(hash(ficha.quem)) % 900 + i)
	add_child(alguem)
	alguem.position = posto(i)
	alguem.rotation.y = PI
	Luta.empunhar(alguem, "cacete")
	gente.append(alguem)
	espera.append(0.5 * i)


func posto(i: int) -> Vector3:
	return Vector3([-1.0, 1.4, -2.2][i] * medidas.x / 5.0, 0, medidas.y / 2 + 0.65)


# Na chuva e de noite, ninguém bate prego.
func trabalhando() -> bool:
	return ficha.vai and not chove and hora < 18.0


func _process(delta: float) -> void:
	var certo := parte()
	var de_hoje: float = Borboleta.ritmo(Partida, ficha) / ficha.total
	if trabalhando():
		# Quem fica olhando vê a parte de hoje subir, mesmo que a hora não ande.
		certo = maxf(certo, minf(mostra + de_hoje * delta / DIA_DE_TRABALHO, ficha.feito / ficha.total + de_hoje))
	if certo != mostra:
		mostra = certo if certo < mostra or absf(certo - mostra) < 0.02 else move_toward(mostra, certo, delta * 0.06)
		desenhar()
	var perto: bool = medico != null and medico.global_position.distance_to(global_position) < DE_PERTO
	for i in gente.size():
		gente[i].visible = perto and trabalhando()
		if perto and trabalhando():
			espera[i] -= delta
			if espera[i] <= 0:
				espera[i] = martelar(i)


# Três batidas e uma folga. De vez em quando, muda de lugar.
func martelar(i: int) -> float:
	var golpe: Dictionary = Luta.GOLPES.pancada
	var gesto: Tween = Luta.comecar(gente[i], 1)
	for n in 3:
		Luta.ir(gesto, gente[i], golpe.antes, 0.28)
		Luta.ir(gesto, gente[i], golpe.bate, 0.1)
		gesto.tween_callback(func() -> void: Som.tocar("madeira", self, 1.5, -8.0))
	return randf_range(1.8, 3.4)
