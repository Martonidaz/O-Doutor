extends RefCounted
# Os bichos da versão do Unreal, esculpidos de novo. Cada parte é um tubo que engorda e afina, como barro puxado com a mão:
# dão-se algumas seções (onde passa o meio e qual a largura ali) e uma curva liga umas às outras.
# As juntas têm os nomes que unreal/aldeia/animal.gd gira: Corpo, Cabeca, Rabo, Pata0 a Pata3, Asa0 e Asa1.
# A frente é +Z e as medidas são em metros.

const ENTRE := 5  # quantos anéis a curva põe entre duas seções

var pontos := PackedVector3Array()
var normais := PackedVector3Array()
var cores := PackedColorArray()
var indices := PackedInt32Array()
var pelo := FastNoiseLite.new()
var raiz := Node3D.new()
var juntas := {"": raiz}
var tinta: StandardMaterial3D


# Devolve o bicho montado, com "pelagem" como cor de base.
static func fazer(tipo: String, pelagem: Color) -> Node3D:
	var novo: RefCounted = load("res://../../unreal/arte/bichos.gd").new()
	novo.pelo.seed = hash(tipo + pelagem.to_html())
	novo.pelo.frequency = 9.0
	novo.tinta = StandardMaterial3D.new()
	novo.tinta.vertex_color_use_as_albedo = true
	novo.tinta.vertex_color_is_srgb = true
	novo.tinta.roughness = 0.92
	match tipo:
		"cachorro", "gato", "jumento", "cabra", "bode", "caititu":
			novo.quatro_patas(tipo, pelagem)
		"galinha", "asa_branca", "urubu":
			novo.ave(tipo, pelagem)
		"calango":
			novo.calango(pelagem)
	return novo.raiz


func junta(nome: String, onde: Vector3, pai := "Corpo") -> void:
	var nova := Node3D.new()
	nova.name = nome
	nova.position = onde
	juntas[pai].add_child(nova)
	juntas[nome] = nova


# O que foi desenhado até aqui vira a peça presa a esta junta.
func prender(nome: String) -> void:
	var partes := []
	partes.resize(Mesh.ARRAY_MAX)
	partes[Mesh.ARRAY_VERTEX] = pontos
	partes[Mesh.ARRAY_NORMAL] = normais
	partes[Mesh.ARRAY_COLOR] = cores
	partes[Mesh.ARRAY_INDEX] = indices
	var forma := ArrayMesh.new()
	forma.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, partes)
	var peca := MeshInstance3D.new()
	peca.name = "Pele" + nome
	peca.mesh = forma
	peca.material_override = tinta
	juntas[nome].add_child(peca)
	pontos = PackedVector3Array()
	normais = PackedVector3Array()
	cores = PackedColorArray()
	indices = PackedInt32Array()


# Cada seção é [meio, metade da largura, metade da altura]. "cor" recebe o lugar do ponto e quanto do tubo já passou.
func tubo(secoes: Array, cor: Callable, lados := 18) -> void:
	var meios: Array[Vector3] = []
	var raios: Array[Vector2] = []
	for i in secoes.size() - 1:
		for passo in ENTRE:
			var t := float(passo) / ENTRE
			var antes: Array = secoes[maxi(i - 1, 0)]
			var depois: Array = secoes[mini(i + 2, secoes.size() - 1)]
			meios.append((secoes[i][0] as Vector3).cubic_interpolate(secoes[i + 1][0], antes[0], depois[0], t))
			raios.append(Vector2(maxf(0.0005, cubic_interpolate(secoes[i][1], secoes[i + 1][1], antes[1], depois[1], t)),
				maxf(0.0005, cubic_interpolate(secoes[i][2], secoes[i + 1][2], antes[2], depois[2], t))))
	meios.append(secoes[-1][0])
	raios.append(Vector2(secoes[-1][1], secoes[-1][2]))
	var grade: Array[PackedVector3Array] = []
	for i in meios.size():
		var eixo := (meios[mini(i + 1, meios.size() - 1)] - meios[maxi(i - 1, 0)]).normalized()
		var lado := Vector3.RIGHT if absf(eixo.x) < 0.9 else Vector3.BACK
		var cima := eixo.cross(lado).normalized()
		lado = cima.cross(eixo).normalized()
		var anel := PackedVector3Array()
		for j in lados + 1:
			var a := TAU * j / lados
			anel.append(meios[i] + lado * sin(a) * raios[i].x + cima * cos(a) * raios[i].y)
		grade.append(anel)
	var base := pontos.size()
	for i in grade.size():
		for j in lados + 1:
			# A normal sai dos vizinhos: um passo ao longo do tubo e um passo em volta dele.
			var ao_longo := grade[mini(i + 1, grade.size() - 1)][j] - grade[maxi(i - 1, 0)][j]
			var em_volta := grade[i][(j + 1) % lados] - grade[i][(j - 1 + lados) % lados]
			var n := em_volta.cross(ao_longo).normalized()
			if n.dot(grade[i][j] - meios[i]) < 0:
				n = -n
			var p := grade[i][j]
			pontos.append(p)
			normais.append(n if n != Vector3.ZERO else (p - meios[i]).normalized())
			cores.append(cor.call(p, float(i) / (grade.size() - 1)))
	# De que lado o triângulo é visto depende de para onde o tubo corre: pergunta-se ao primeiro do meio.
	var m := grade.size() / 2
	var fora: bool = (grade[m][1] - grade[m][0]).cross(grade[m + 1][0] - grade[m][0]).dot(grade[m][0] - meios[m]) < 0
	for i in grade.size() - 1:
		for j in lados:
			var a := base + i * (lados + 1) + j
			var b := a + lados + 1
			indices.append_array([a, a + 1, b, a + 1, b + 1, b] if fora else [a, b, a + 1, a + 1, b, b + 1])


func bola(meio: Vector3, raio: float, cor: Color, achata := 1.0) -> void:
	tubo([[meio - Vector3(0, 0, raio), 0.0, 0.0], [meio - Vector3(0, 0, raio * 0.7), raio * 0.71, raio * 0.71 * achata], [meio, raio, raio * achata],
		[meio + Vector3(0, 0, raio * 0.7), raio * 0.71, raio * 0.71 * achata], [meio + Vector3(0, 0, raio), 0.0, 0.0]], lisa(cor), 10)


# Folha de dois lados: orelha, pena, crista. Vai de "de" até "ate", e "largura" é a do meio.
func folha(de: Vector3, ate: Vector3, largura: float, para: Vector3, cor: Color, dentro: Color, grossa := 0.004) -> void:
	var n := para.normalized()
	var lado := (ate - de).normalized().cross(n).normalized()
	for face: float in [1.0, -1.0]:
		var base := pontos.size()
		for i in 7:
			var t := i / 6.0
			var larga := largura * sin(PI * clampf(t * 0.82 + 0.16, 0.0, 1.0))
			for j in 3:
				pontos.append(de.lerp(ate, t) + lado * (j - 1) * larga - n * 0.25 * largura * (1.0 - absf(j - 1.0)) + n * face * grossa * (1.0 - t))
				normais.append((n * face + lado * (j - 1) * 0.35).normalized())
				cores.append(cor if face < 0 or j != 1 else dentro)
		for i in 6:
			for j in 2:
				var a := base + i * 3 + j
				var certo := lado.cross(ate - de).dot(n * face) < 0
				indices.append_array([a, a + 1, a + 3, a + 1, a + 4, a + 3] if certo else [a, a + 3, a + 1, a + 1, a + 3, a + 4])


func lisa(cor: Color) -> Callable:
	return func(_p: Vector3, _t: float) -> Color: return cor


# Pelo: a mesma cor, um pouco mais clara ou escura conforme o lugar. Barriga clara, lombo escuro.
func pelagem(cor: Color, barriga: Color, alto: float, baixo: float) -> Callable:
	return func(p: Vector3, _t: float) -> Color:
		var c := cor.lerp(barriga, 1.0 - smoothstep(baixo, alto, p.y + 0.02 * pelo.get_noise_3dv(p * 2.0)))
		return c.darkened(0.16 * (0.5 + 0.5 * pelo.get_noise_3dv(p * Vector3(5, 5, 1.6)))).lightened(0.05 * maxf(0.0, pelo.get_noise_3dv(p * 0.6)))


# As medidas de cada espécie. O vira-lata é magro, e o jumento nordestino é baixo.
#  alto: do chão ao meio do corpo. comp: do peito ao fim da anca. peito: a metade da altura do tórax. largo: a metade da largura.
#  cintura e anca: quanto do peito sobra ali. pescoco: [comprimento, inclinação em graus, grossura]. cabeca: [crânio, focinho, queda em graus]
const MEDIDAS := {
	"cachorro": {"alto": 0.36, "comp": 0.62, "peito": 0.125, "largo": 0.082, "cintura": 0.66, "anca": 0.78, "pescoco": [0.17, 48.0, 0.058], "cabeca": [0.062, 0.13, 12.0], "pe": 0.021},
	"gato": {"alto": 0.19, "comp": 0.37, "peito": 0.066, "largo": 0.05, "cintura": 0.86, "anca": 1.0, "pescoco": [0.075, 42.0, 0.038], "cabeca": [0.046, 0.04, 5.0], "pe": 0.014},
	"jumento": {"alto": 0.76, "comp": 1.08, "peito": 0.245, "largo": 0.175, "cintura": 1.02, "anca": 0.92, "pescoco": [0.5, 46.0, 0.105], "cabeca": [0.105, 0.36, 48.0], "pe": 0.04},
	"cabra": {"alto": 0.46, "comp": 0.68, "peito": 0.16, "largo": 0.115, "cintura": 1.05, "anca": 0.86, "pescoco": [0.27, 55.0, 0.058], "cabeca": [0.058, 0.15, 34.0], "pe": 0.02},
	"bode": {"alto": 0.53, "comp": 0.76, "peito": 0.18, "largo": 0.125, "cintura": 0.92, "anca": 0.84, "pescoco": [0.29, 52.0, 0.08], "cabeca": [0.066, 0.17, 32.0], "pe": 0.023},
	"caititu": {"alto": 0.33, "comp": 0.66, "peito": 0.165, "largo": 0.115, "cintura": 0.9, "anca": 0.84, "pescoco": [0.12, 8.0, 0.115], "cabeca": [0.098, 0.13, 22.0], "pe": 0.018},
}


func quatro_patas(tipo: String, cor: Color) -> void:
	var f: Dictionary = MEDIDAS[tipo]
	var r: float = f.peito
	var l: float = f.comp
	var w: float = f.largo / r
	var barriga := cor.lightened(0.3) if tipo != "caititu" else cor.darkened(0.25)
	if tipo == "jumento":
		barriga = Color("d3c8b6")
	junta("Corpo", Vector3(0, f.alto, 0), "")
	var pele := pelagem(cor, barriga, 0.1 * r, -1.05 * r)
	match tipo:
		"jumento":  # a cruz escura: uma lista no lombo e outra atravessada na cernelha
			var antes := pele
			pele = func(p: Vector3, t: float) -> Color:
				var lista := maxf(1.0 - smoothstep(0.014, 0.03, absf(p.x)), 1.0 - smoothstep(0.018, 0.036, absf(p.z - 0.24 * l))) * smoothstep(0.0, 0.5 * r, p.y)
				return (antes.call(p, t) as Color).lerp(cor.darkened(0.62), lista)
		"gato":  # rajado
			var antes := pele
			pele = func(p: Vector3, t: float) -> Color:
				var faixa := smoothstep(0.1, 0.6, sin(p.z * 95.0 + 2.5 * pelo.get_noise_3dv(p * 2.0))) * smoothstep(-0.6 * r, 0.3 * r, p.y)
				return (antes.call(p, t) as Color).lerp(cor.darkened(0.45), faixa * 0.75)
		"cachorro":  # malha branca no peito e nas mãos
			var antes := pele
			pele = func(p: Vector3, t: float) -> Color:
				return (antes.call(p, t) as Color).lerp(Color("e6ddcb"), smoothstep(0.3, 0.44, p.z / l + 0.05 * pelo.get_noise_3dv(p)) * (1.0 - smoothstep(-0.5 * r, 0.15 * r, p.y)))
		"caititu":  # o colar de pelo claro
			var antes := pele
			pele = func(p: Vector3, t: float) -> Color:
				return (antes.call(p, t) as Color).lerp(Color("c9c0a8"), 1.0 - smoothstep(0.02, 0.05, absf(p.z - 0.33 * l - 0.35 * p.y)))
		"cabra", "bode":  # malhado, como as cabras sem raça do sertão
			var antes := pele
			pele = func(p: Vector3, t: float) -> Color:
				return (antes.call(p, t) as Color).lerp(Color("e9e2d2"), smoothstep(0.12, 0.2, pelo.get_noise_3dv(p * 0.32)))
	var costas := 0.1 * r
	tubo([[Vector3(0, 0.35 * r, -0.5 * l), 0.02 * r, 0.02 * r],
		[Vector3(0, 0.28 * r, -0.475 * l), 0.5 * r * w * f.anca, 0.5 * r * f.anca],
		[Vector3(0, costas, -0.36 * l), 1.0 * r * w * f.anca, 0.95 * r * f.anca],
		[Vector3(0, costas * 1.1, -0.14 * l), 1.0 * r * w * f.cintura, 0.96 * r * f.cintura],
		[Vector3(0, 0.0, 0.1 * l), 1.06 * r * w, 0.99 * r],
		[Vector3(0, -0.02 * r, 0.28 * l), 0.98 * r * w, 1.04 * r],
		[Vector3(0, 0.0, 0.41 * l), 0.74 * r * w, 0.82 * r],
		[Vector3(0, 0.02 * r, 0.49 * l), 0.4 * r * w, 0.45 * r],
		[Vector3(0, 0.02 * r, 0.52 * l), 0.02 * r, 0.02 * r]], pele, 24)
	if tipo == "cabra":  # o úbere
		tubo([[Vector3(0, -0.75 * r, -0.3 * l), 0.03, 0.02], [Vector3(0, -1.0 * r, -0.26 * l), 0.055, 0.05], [Vector3(0, -0.9 * r, -0.17 * l), 0.02, 0.02]], lisa(Color("c9a08c")), 10)
	prender("Corpo")
	cabeca(tipo, f, cor)
	rabo(tipo, f, cor)
	for i in 4:
		pata(i, tipo, f, cor, barriga)


func cabeca(tipo: String, f: Dictionary, cor: Color) -> void:
	var r: float = f.peito
	var longo: float = f.pescoco[0]
	var sobe := deg_to_rad(f.pescoco[1])
	var grosso: float = f.pescoco[2]
	var c: float = f.cabeca[0]
	var focinho: float = f.cabeca[1]
	junta("Cabeca", Vector3(0, r * 0.3, f.comp * 0.36))
	var nuca := Vector3(0, sin(sobe), cos(sobe)) * longo
	var pele := pelagem(cor, cor.lightened(0.18), 0.1, -0.15)
	tubo([[Vector3(0, -0.02, -0.25 * r), f.largo * 0.6, r * 0.62], [nuca * 0.35, lerpf(f.largo * 0.66, grosso, 0.5), lerpf(r * 0.66, grosso * 1.15, 0.45)],
		[nuca * 0.75, grosso * 0.95, grosso * 1.2], [nuca, grosso * 0.8, grosso], [nuca * 1.1, grosso * 0.1, grosso * 0.1]], pele, 18)
	var cai := deg_to_rad(f.cabeca[2])
	var rumo := Vector3(0, -sin(cai), cos(cai))
	var cima := Vector3(0, cos(cai), sin(cai))
	var n := nuca + cima * c * 0.25
	var ponta := cor.darkened(0.55)
	match tipo:
		"jumento": ponta = Color("cfc6b8")  # focinho claro
		"caititu": ponta = Color("6d5650")
		"cachorro", "gato": ponta = cor.lightened(0.3)
	var cara := func(p: Vector3, t: float) -> Color: return (pele.call(p, t) as Color).lerp(ponta, smoothstep(0.62, 0.9, t))
	var fino := 0.5 if tipo in ["cachorro", "gato"] else 0.56
	tubo([[n - rumo * c * 1.05, 0.05 * c, 0.05 * c], [n - rumo * c * 0.75, 0.66 * c, 0.66 * c], [n, 0.98 * c, 1.0 * c],
		[n + rumo * c * 0.75, 0.76 * c, 0.88 * c], [n + rumo * (c * 0.8 + focinho * 0.45) - cima * c * 0.12, fino * c, fino * 1.15 * c],
		[n + rumo * (c * 0.8 + focinho * 0.85) - cima * c * 0.15, fino * 0.95 * c, fino * c],
		[n + rumo * (c * 0.8 + focinho) - cima * c * 0.16, fino * 0.6 * c, fino * 0.66 * c],
		[n + rumo * (c * 0.8 + focinho * 1.04) - cima * c * 0.16, 0.03 * c, 0.03 * c]], cara, 20)
	var bico := n + rumo * (c * 0.8 + focinho * 1.0) + cima * c * 0.12
	if tipo in ["cachorro", "gato"]:
		bola(bico, c * (0.2 if tipo == "cachorro" else 0.12), Color("1c1513") if tipo == "cachorro" else Color("a8706a"), 0.75)
	else:
		for lado: float in [1.0, -1.0]:  # as ventas
			bola(bico - rumo * c * 0.1 + Vector3(c * 0.24 * lado, -c * 0.16, 0), c * 0.1, Color("241a18"), 1.3)
	for lado: float in [1.0, -1.0]:
		var de_lado := 0.84 if tipo in ["jumento", "cabra", "bode", "caititu"] else 0.62
		var olho := n + rumo * c * (0.5 if de_lado < 0.8 else 0.42) + cima * c * 0.34 + Vector3(c * de_lado * lado, 0, 0)
		bola(olho, c * (0.13 if tipo == "jumento" else 0.1 if tipo == "caititu" else 0.18), Color("15100e") if tipo != "gato" else Color("b9a040"))
		if tipo in ["gato", "cabra", "bode"]:
			bola(olho + Vector3(0.0, 0, c * 0.05) + Vector3(c * 0.06 * lado, 0, c * 0.03), c * 0.13, Color("15100e") if tipo == "gato" else Color("b8934a"), 1.2)
		var raiz_da_orelha := n - rumo * c * 0.35 + cima * c * 0.72 + Vector3(c * 0.52 * lado, 0, 0)
		var rosa := cor.lerp(Color("c99a88"), 0.55)
		match tipo:
			"jumento":
				folha(raiz_da_orelha, raiz_da_orelha + Vector3(0.07 * lado, 0.27, -0.06), 0.042, Vector3(0.4 * lado, 0.1, 1), cor.darkened(0.3), Color("cbbfae"), 0.01)
			"cachorro":  # dobrada
				folha(raiz_da_orelha, raiz_da_orelha + Vector3(0.042 * lado, 0.02, 0.012), 0.03, Vector3(0, 1, 0.3), cor.darkened(0.25), rosa)
				folha(raiz_da_orelha + Vector3(0.036 * lado, 0.02, 0.012), raiz_da_orelha + Vector3(0.056 * lado, -0.055, 0.03), 0.028, Vector3(lado, 0.2, 0.3), cor.darkened(0.3), cor.darkened(0.3))
			"gato":
				folha(raiz_da_orelha - Vector3(0, 0.008, 0), raiz_da_orelha + Vector3(0.012 * lado, 0.042, 0), 0.021, Vector3(0.2 * lado, 0, 1), cor.darkened(0.15), rosa)
			"caititu":
				folha(raiz_da_orelha, raiz_da_orelha + Vector3(0.03 * lado, 0.055, -0.01), 0.024, Vector3(0.3 * lado, 0, 1), cor.darkened(0.3), cor)
			_:  # a da cabra cai para o lado
				folha(raiz_da_orelha - cima * c * 0.2, raiz_da_orelha + Vector3(0.125 * lado, -0.045, 0.01), 0.028, Vector3(0, 0.6, 1), cor.darkened(0.2), rosa)
				var h := 0.24 if tipo == "bode" else 0.14
				var chifre := n + cima * c * 0.75 + Vector3(c * 0.3 * lado, 0, 0)
				tubo([[chifre, 0.017, 0.021], [chifre + Vector3(0.01 * lado, h * 0.5, -h * 0.15), 0.014, 0.017], [chifre + Vector3(0.035 * lado, h * 0.85, -h * 0.55), 0.009, 0.011],
					[chifre + Vector3(0.07 * lado, h * 0.95, -h * 1.0), 0.002, 0.002]], func(_p: Vector3, t: float) -> Color: return Color("6a5d4e").darkened(0.25 * absf(sin(t * 34.0))), 10)
	if tipo in ["cabra", "bode"]:  # a barbicha
		var queixo := n + rumo * (c * 0.8 + focinho * 0.55) - cima * c * 0.6
		tubo([[queixo, 0.018, 0.014], [queixo + Vector3(0, -0.05, -0.005), 0.014, 0.01], [queixo + Vector3(0, -0.1, -0.02), 0.001, 0.001]], lisa(cor.darkened(0.35)), 8)
	if tipo == "jumento":  # a crina curta, em pé, acompanha o pescoço
		for i in 9:
			var p := nuca * (0.12 + 0.11 * i) + Vector3(0, cos(sobe), -sin(sobe)) * grosso * lerpf(1.55, 1.05, i / 8.0)
			folha(p - Vector3(0, 0.03, 0), p + Vector3(0, 0.05 * cos(sobe) + 0.02, -0.05 * sin(sobe)), 0.035, Vector3(1, 0, 0), cor.darkened(0.62), cor.darkened(0.55), 0.012)
	prender("Cabeca")


func rabo(tipo: String, f: Dictionary, cor: Color) -> void:
	var r: float = f.peito
	junta("Rabo", Vector3(0, r * 0.45, -f.comp * 0.47))
	var escuro := cor.darkened(0.35)
	match tipo:
		"cachorro":  # em foice, para cima
			tubo([[Vector3(0, -0.01, 0.02), 0.018, 0.018], [Vector3(0, 0.05, -0.07), 0.016, 0.016], [Vector3(0, 0.14, -0.12), 0.014, 0.014], [Vector3(0, 0.23, -0.1), 0.01, 0.01], [Vector3(0, 0.27, -0.06), 0.001, 0.001]], pelagem(cor, cor, 0, -1), 10)
		"gato":
			tubo([[Vector3(0, -0.01, 0.02), 0.014, 0.014], [Vector3(0, -0.02, -0.07), 0.013, 0.013], [Vector3(0, 0.0, -0.16), 0.013, 0.013], [Vector3(0, 0.06, -0.23), 0.012, 0.012], [Vector3(0, 0.12, -0.24), 0.002, 0.002]],
				func(p: Vector3, _t: float) -> Color: return cor.lerp(escuro, smoothstep(0.0, 0.5, sin(p.z * 110.0))), 10)
		"jumento":  # fino, com a vassoura na ponta
			tubo([[Vector3(0, 0, 0.03), 0.026, 0.026], [Vector3(0, -0.06, -0.06), 0.02, 0.02], [Vector3(0, -0.3, -0.09), 0.014, 0.014], [Vector3(0, -0.4, -0.09), 0.03, 0.03], [Vector3(0, -0.55, -0.09), 0.03, 0.03], [Vector3(0, -0.66, -0.09), 0.002, 0.002]],
				func(_p: Vector3, t: float) -> Color: return cor.lerp(cor.darkened(0.65), smoothstep(0.45, 0.6, t)), 10)
		"caititu":
			tubo([[Vector3(0, 0, 0), 0.01, 0.01], [Vector3(0, -0.02, -0.02), 0.006, 0.006], [Vector3(0, -0.04, -0.025), 0.001, 0.001]], lisa(cor), 8)
		_:  # curto e de pé
			tubo([[Vector3(0, -0.01, 0.02), 0.024, 0.02], [Vector3(0, 0.05, -0.03), 0.022, 0.014], [Vector3(0, 0.11, -0.035), 0.012, 0.008], [Vector3(0, 0.13, -0.03), 0.001, 0.001]], lisa(cor.darkened(0.15)), 10)
	prender("Rabo")


# 0 e 1 são as mãos; 2 e 3, os pés. A mão é quase reta. O pé tem coxa, e o jarrete aponta para trás.
func pata(i: int, tipo: String, f: Dictionary, cor: Color, barriga: Color) -> void:
	var lado := 1.0 if i % 2 == 0 else -1.0
	var alto: float = f.alto
	var r: float = f.peito
	var pe: float = f.pe
	var casco := not tipo in ["cachorro", "gato"]
	var da_frente := i < 2
	junta("Pata%d" % i, Vector3(f.largo * 0.58 * lado, 0, f.comp * (0.31 if da_frente else -0.35)))
	var meia := Color("e6ddcb") if tipo == "cachorro" else cor.darkened(0.3) if tipo != "jumento" else barriga
	var pele := pelagem(cor, cor.lightened(0.06), 0, -alto)
	var cor_da_pata := func(p: Vector3, t: float) -> Color:
		if casco and p.y < -alto + pe * 1.7:
			return Color("221a16")
		return (pele.call(p, t) as Color).lerp(meia, smoothstep(alto * 0.5, alto * 0.85, -p.y) * 0.7)
	var fundo := -alto
	var secoes: Array
	if da_frente:
		secoes = [[Vector3(0, r * 0.35, 0.0), r * 0.12, r * 0.18], [Vector3(0.05 * r * lado, -r * 0.1, 0.0), f.largo * 0.42, r * 0.48], [Vector3(0, -r * 0.75, -0.02 * alto), f.largo * 0.34, r * 0.3],
			[Vector3(0, fundo * 0.56, 0), pe * 1.15, pe * 1.3], [Vector3(0, fundo * 0.64, 0.004), pe * 0.95, pe * 0.95], [Vector3(0, fundo * 0.86, 0), pe * 0.8, pe * 0.85]]
	else:
		secoes = [[Vector3(0, r * 0.4, 0.0), r * 0.12, r * 0.2], [Vector3(0.05 * r * lado, r * 0.0, 0.02 * alto), f.largo * 0.5, r * 0.68], [Vector3(0, -r * 0.72, 0.05 * alto), f.largo * 0.4, r * 0.42],
			[Vector3(0, fundo * 0.52, -0.07 * alto), pe * 1.1, pe * 1.6], [Vector3(0, fundo * 0.6, -0.1 * alto), pe * 0.9, pe * 1.1], [Vector3(0, fundo * 0.86, -0.045 * alto), pe * 0.8, pe * 0.85]]
	var z: float = secoes[-1][0].z
	if casco:
		secoes.append_array([[Vector3(0, fundo + pe * 1.6, z + pe * 0.3), pe * 0.95, pe * 1.05], [Vector3(0, fundo + pe * 0.15, z + pe * 0.55), pe * 1.1, pe * 1.3], [Vector3(0, fundo, z + pe * 0.55), pe * 0.05, pe * 0.05]])
	else:
		secoes.append_array([[Vector3(0, fundo + pe * 1.0, z + pe * 0.3), pe * 1.05, pe * 1.3], [Vector3(0, fundo + pe * 0.3, z + pe * 0.9), pe * 1.15, pe * 1.6], [Vector3(0, fundo, z + pe * 0.9), pe * 0.05, pe * 0.05]])
	tubo(secoes, cor_da_pata, 14)
	prender("Pata%d" % i)


func ave(tipo: String, cor: Color) -> void:
	var g: float = {"galinha": 0.085, "asa_branca": 0.058, "urubu": 0.11}[tipo]  # a metade da altura do corpo
	var perna: float = {"galinha": 0.13, "asa_branca": 0.05, "urubu": 0.0}[tipo]
	junta("Corpo", Vector3(0, perna + g, 0), "")
	var penas := func(p: Vector3, _t: float) -> Color:
		# Escamas: fileiras de pena, cada uma com a beira mais escura.
		var beira := absf(fposmod(p.z / g * 2.6 + 0.5 * floorf(p.y / g * 3.0), 1.0) - 0.5) * 2.0
		var c := cor.darkened(0.22 * smoothstep(0.55, 1.0, beira) + 0.12 * (0.5 + 0.5 * pelo.get_noise_3dv(p * 3.0)))
		return c.lerp(Color("a58a86"), 0.5 * (1.0 - smoothstep(-0.7 * g, 0.1 * g, p.y))) if tipo == "asa_branca" else c
	var z0 := Vector3(0, 0.35 * g, -1.9 * g)
	tubo([[z0, 0.02 * g, 0.02 * g], [Vector3(0, 0.25 * g, -1.4 * g), 0.55 * g, 0.42 * g], [Vector3(0, 0.02 * g, -0.5 * g), 0.86 * g, 0.9 * g], [Vector3(0, -0.05 * g, 0.4 * g), 0.88 * g, 0.98 * g],
		[Vector3(0, 0.15 * g, 1.1 * g), 0.58 * g, 0.72 * g], [Vector3(0, 0.45 * g, 1.5 * g), 0.05 * g, 0.05 * g]], penas, 20)
	# A cauda em leque. A da galinha sobe; as outras ficam deitadas.
	for i in 7:
		var abre := (i - 3) * 0.13
		var sobe := 0.95 if tipo == "galinha" else 0.02
		folha(Vector3(0, 0.3 * g, -1.3 * g), Vector3(sin(abre) * 2.0 * g, (0.3 + sobe * 1.6 - 0.08 * absf(i - 3)) * g, -(1.3 + cos(abre) * (1.5 if tipo == "galinha" else 2.3)) * g), 0.3 * g,
			Vector3(0.6 * (i - 3) / 3.0, 1, 0.5 * sobe) if tipo != "galinha" else Vector3(1, 0.1, 0.1), cor.darkened(0.3 + 0.05 * (i % 2)), cor.darkened(0.38), 0.003)
	if tipo != "urubu":  # a asa fechada, colada no corpo. Aberta, ela é outra peça: Asa0 e Asa1
		for lado: float in [1.0, -1.0]:
			for i in 4:
				folha(Vector3(0.8 * g * lado, (0.42 - 0.2 * i) * g, 0.75 * g), Vector3(0.5 * g * lado, (0.34 - 0.13 * i) * g, (-1.5 + 0.18 * i) * g), 0.27 * g, Vector3(lado, 0.25, 0),
					cor.darkened(0.1 + 0.07 * i), cor.darkened(0.16 + 0.07 * i), 0.004)
	prender("Corpo")
	junta("Cabeca", Vector3(0, 0.45 * g, 1.05 * g))
	var rosto: Color = {"galinha": Color("b8392c"), "asa_branca": cor.lightened(0.06), "urubu": Color("3b3436")}[tipo]
	var alto: float = {"galinha": 1.55, "asa_branca": 0.95, "urubu": 0.5}[tipo]
	var nuca := Vector3(0, alto * g, 0.55 * g)
	tubo([[Vector3(0, -0.5 * g, -0.35 * g), 0.5 * g, 0.5 * g], [nuca * 0.45, 0.42 * g, 0.44 * g], [nuca, 0.3 * g, 0.32 * g], [nuca + Vector3(0, 0.3 * g, 0.08 * g), 0.31 * g, 0.34 * g], [nuca + Vector3(0, 0.55 * g, 0.12 * g), 0.03 * g, 0.03 * g]],
		func(p: Vector3, t: float) -> Color: return (penas.call(p, t) as Color).lerp(rosto, smoothstep(0.72, 0.82, t) if tipo == "galinha" else smoothstep(0.5, 0.6, t)), 14)
	var cara := nuca + Vector3(0, 0.28 * g, 0.3 * g)
	tubo([[cara, 0.14 * g, 0.16 * g], [cara + Vector3(0, -0.02 * g, 0.28 * g), 0.09 * g, 0.1 * g], [cara + Vector3(0, -0.1 * g, 0.5 * g), 0.01 * g, 0.01 * g]], lisa(Color("c8a04a") if tipo == "galinha" else Color("2c2726")), 8)
	for lado: float in [1.0, -1.0]:
		bola(cara + Vector3(0.25 * g * lado, 0.1 * g, -0.12 * g), 0.07 * g, Color("17110f") if tipo != "asa_branca" else Color("b0542a"))
	if tipo == "galinha":
		for i in 4:
			bola(cara + Vector3(0, (0.34 + 0.05 * sin(i * 2.2)) * g, (0.05 - 0.17 * i) * g), 0.12 * g, rosto, 1.5)
		for lado: float in [1.0, -1.0]:
			bola(cara + Vector3(0.08 * g * lado, -0.3 * g, 0.08 * g), 0.1 * g, rosto, 1.7)
	prender("Cabeca")
	var palmo: float = {"galinha": 2.6, "asa_branca": 3.1, "urubu": 6.6}[tipo] * g
	for i in 2:
		var lado := 1.0 if i == 0 else -1.0
		junta("Asa%d" % i, Vector3(0.6 * g * lado, 0.45 * g, 0.5 * g))
		tubo([[Vector3.ZERO, 0.28 * g, 0.16 * g], [Vector3(palmo * 0.3 * lado, 0.04 * g, 0.12 * g), 0.22 * g, 0.11 * g], [Vector3(palmo * 0.62 * lado, 0, 0.0), 0.12 * g, 0.06 * g], [Vector3(palmo * 0.68 * lado, 0, 0), 0.01 * g, 0.01 * g]], penas, 10)
		for k in 14:
			var t := k / 13.0
			var ponta_da_asa := t > 0.6
			var de := Vector3(palmo * 0.62 * t * lado, 0, 0.05 * g)
			var fim := Vector3(palmo * lerpf(0.1, 1.0, t) * lado, 0.02 * g, lerpf(-1.5 * g, -0.45 * g, t * t) if not ponta_da_asa else lerpf(-1.4 * g, 0.1 * g, (t - 0.6) / 0.4))
			var tom := cor.darkened(0.2 + 0.25 * t)
			if tipo == "asa_branca" and t > 0.25 and t < 0.7:
				tom = Color("efece4")  # a faixa que dá o nome, e só aparece de asa aberta
			if tipo == "urubu" and ponta_da_asa:
				tom = Color("8d8a88")  # o urubu-de-cabeça-preta tem a ponta da asa clara
			folha(de, fim, 0.24 * g, Vector3.UP, tom, tom.darkened(0.08), 0.003)
		prender("Asa%d" % i)
		if perna > 0:
			junta("Pata%d" % i, Vector3(0.38 * g * lado, -0.55 * g, 0.05 * g))
			var osso := Color("c2a04c") if tipo == "galinha" else Color("a84a48")
			var baixo := -(perna + 0.45 * g)
			tubo([[Vector3(0, 0.3 * g, 0), 0.3 * g, 0.36 * g], [Vector3(0, -0.25 * g, 0), 0.2 * g, 0.22 * g], [Vector3(0, baixo * 0.45, -0.05 * g), 0.07 * g, 0.07 * g], [Vector3(0, baixo + 0.01, 0), 0.06 * g, 0.06 * g]],
				func(p: Vector3, t: float) -> Color: return (penas.call(p, t) as Color).lerp(osso, smoothstep(0.45, 0.6, t)), 8)
			for dedo: float in [-0.5, 0.0, 0.5, PI]:
				tubo([[Vector3(0, baixo + 0.01, 0), 0.06 * g, 0.06 * g], [Vector3(sin(dedo) * 0.25 * g, baixo + 0.008, cos(dedo) * 0.25 * g), 0.05 * g, 0.05 * g], [Vector3(sin(dedo) * 0.55 * g, baixo + 0.002, cos(dedo) * 0.55 * g), 0.01 * g, 0.01 * g]], lisa(osso), 6)
			prender("Pata%d" % i)


func calango(cor: Color) -> void:
	junta("Corpo", Vector3(0, 0.03, 0), "")
	var couro := func(p: Vector3, _t: float) -> Color:
		var c := cor.lerp(Color("cfc49a"), 1.0 - smoothstep(-0.016, 0.0, p.y))
		c = c.lerp(cor.lightened(0.4), 1.0 - smoothstep(0.002, 0.005, absf(absf(p.x) - 0.014)))  # duas listas claras no lombo
		return c.darkened(0.35 * smoothstep(0.25, 0.7, pelo.get_noise_3dv(p * 9.0)))
	tubo([[Vector3(0, 0, -0.085), 0.01, 0.009], [Vector3(0, 0, -0.06), 0.018, 0.014], [Vector3(0, 0, 0), 0.028, 0.019], [Vector3(0, 0, 0.05), 0.026, 0.018], [Vector3(0, 0.004, 0.085), 0.016, 0.014], [Vector3(0, 0.005, 0.1), 0.002, 0.002]], couro, 16)
	prender("Corpo")
	junta("Cabeca", Vector3(0, 0.006, 0.085))
	tubo([[Vector3(0, 0, -0.01), 0.014, 0.012], [Vector3(0, 0.002, 0.018), 0.019, 0.014], [Vector3(0, 0, 0.042), 0.011, 0.009], [Vector3(0, -0.002, 0.056), 0.001, 0.001]], couro, 14)
	for lado: float in [1.0, -1.0]:
		bola(Vector3(0.0155 * lado, 0.007, 0.024), 0.0042, Color("120e0c"))
	prender("Cabeca")
	junta("Rabo", Vector3(0, 0, -0.075))
	tubo([[Vector3(0, 0, 0.01), 0.013, 0.011], [Vector3(0, -0.004, -0.06), 0.009, 0.008], [Vector3(0, -0.018, -0.14), 0.005, 0.005], [Vector3(0, -0.026, -0.23), 0.001, 0.001]], couro, 10)
	prender("Rabo")
	for i in 4:
		var lado := 1.0 if i % 2 == 0 else -1.0
		junta("Pata%d" % i, Vector3(0.02 * lado, 0, 0.055 if i < 2 else -0.05))
		var para := 0.012 if i < 2 else -0.016
		tubo([[Vector3.ZERO, 0.008, 0.008], [Vector3(0.03 * lado, 0.006, para), 0.006, 0.006], [Vector3(0.042 * lado, -0.024, para * 0.4), 0.004, 0.004], [Vector3(0.05 * lado, -0.029, para * 0.4 + 0.012), 0.004, 0.002], [Vector3(0.053 * lado, -0.029, para * 0.4 + 0.022), 0.001, 0.001]], couro, 8)
		prender("Pata%d" % i)
