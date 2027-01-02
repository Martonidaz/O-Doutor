extends RefCounted
# As peças de que as construções são feitas: parede com vão, tábua, telha. Cada material junta as suas numa forma só.

var tecidos := {}  # "parede" -> o SurfaceTool que vai juntando as peças dela
var dado := RandomNumberGenerator.new()
var ondas := FastNoiseLite.new()
var grupo := 0


func _init(semente: int) -> void:
	dado.seed = semente
	ondas.seed = semente
	ondas.frequency = 0.5


func tecido(nome: String) -> SurfaceTool:
	if not tecidos.has(nome):
		tecidos[nome] = SurfaceTool.new()
		tecidos[nome].begin(Mesh.PRIMITIVE_TRIANGLES)
	return tecidos[nome]


func prontas() -> Dictionary:
	var malhas := {}
	for nome: String in tecidos:
		if nome != "telha":  # as telhas já dizem para onde cada ponto olha
			tecidos[nome].generate_normals()
		malhas[nome] = tecidos[nome].commit()
	return malhas


# Quatro cantos em volta. "para" diz de que lado a peça é vista, e a ordem dos pontos se acerta sozinha.
func quadro(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, para: Vector3, cor := Color.WHITE) -> void:
	var ordem := [a, b, c, a, c, d] if (c - a).cross(b - a).dot(para) >= 0 else [a, c, b, a, d, c]
	for ponto: Vector3 in ordem:
		st.set_color(cor)
		st.add_vertex(ponto)


func caixa(nome: String, meio: Vector3, tamanho: Vector3, base := Basis.IDENTITY, cor := Color.WHITE) -> void:
	var st := tecido(nome)
	st.set_smooth_group(-1)  # quina viva
	for eixo in 3:
		for sinal: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[eixo] = sinal
			var u := Vector3.ZERO
			u[(eixo + 1) % 3] = tamanho[(eixo + 1) % 3] / 2
			var w := Vector3.ZERO
			w[(eixo + 2) % 3] = tamanho[(eixo + 2) % 3] / 2
			var face := n * tamanho[eixo] / 2
			quadro(st, meio + base * (face - u - w), meio + base * (face + u - w), meio + base * (face + u + w), meio + base * (face - u + w), base * n, cor)


# Uma parede lisa é lisa demais. Esta é dividida em quadros de um palmo, e cada canto entra ou sai até "torto" metros.
# "buracos" são os vãos, em metros a partir do canto de baixo. Eles ganham a espessura da parede.
func parede(nome: String, canto: Vector3, u: Vector3, v: Vector3, tamanho: Vector2, buracos: Array[Rect2] = [], funda := 0.18, torto := 0.012) -> void:
	var st := tecido(nome)
	grupo += 1
	st.set_smooth_group(grupo)
	var fora := u.cross(v)
	var em_u := cortes(tamanho.x, buracos, 0)
	var em_v := cortes(tamanho.y, buracos, 1)
	var ponto := func(x: float, y: float) -> Vector3:
		var p := canto + u * x + v * y
		return p + fora * ondas.get_noise_3dv(p * 2.0) * torto * 2.0
	for i in em_u.size() - 1:
		for j in em_v.size() - 1:
			var meio := Vector2((em_u[i] + em_u[i + 1]) / 2, (em_v[j] + em_v[j + 1]) / 2)
			if buracos.any(func(b: Rect2) -> bool: return b.has_point(meio)):
				continue
			quadro(st, ponto.call(em_u[i], em_v[j]), ponto.call(em_u[i + 1], em_v[j]), ponto.call(em_u[i + 1], em_v[j + 1]), ponto.call(em_u[i], em_v[j + 1]), fora)
	st.set_smooth_group(-1)
	for b in buracos:
		var cantos := [canto + u * b.position.x + v * b.position.y, canto + u * b.end.x + v * b.position.y, canto + u * b.end.x + v * b.end.y, canto + u * b.position.x + v * b.end.y]
		var meio := (cantos[0] + cantos[2]) / 2 as Vector3
		for k in 4:
			var a: Vector3 = cantos[k]
			var c: Vector3 = cantos[(k + 1) % 4]
			quadro(st, a, c, c - fora * funda, a - fora * funda, meio - (a + c) / 2)


func cortes(ate: float, buracos: Array[Rect2], eixo: int) -> Array:
	var lista := [0.0, ate]
	for b in buracos:
		lista.append(maxf(b.position[eixo], 0.0))
		lista.append(b.end[eixo])
	lista.sort()
	var todos := [lista[0]]
	for i in range(1, lista.size()):
		var falta: float = lista[i] - lista[i - 1]
		if falta < 0.001:
			continue
		var pedacos := ceili(falta / 0.3)
		for k in pedacos:
			todos.append(lista[i - 1] + falta * (k + 1) / pedacos)
	return todos


# Uma folha de porta ou janela: tábuas em pé, com fresta, e duas travessas.
func folha(meio: Vector3, tamanho: Vector2, tabuas: int, base := Basis.IDENTITY) -> void:
	var largura := tamanho.x / tabuas
	for i in tabuas:
		var x := -tamanho.x / 2 + largura * (i + 0.5)
		caixa("madeira", meio + base * Vector3(x, 0, dado.randf_range(-0.004, 0.004)), Vector3(largura - 0.009, tamanho.y - dado.randf_range(0.0, 0.012), 0.032), base)
	for y: float in [-0.32, 0.32]:
		caixa("madeira", meio + base * Vector3(0, tamanho.y * y, 0.026), Vector3(tamanho.x - 0.05, 0.09, 0.024), base)
		caixa("ferro", meio + base * Vector3(-tamanho.x / 2 + 0.09, tamanho.y * y, 0.041), Vector3(0.17, 0.03, 0.006), base)


# O portal: dois esteios, a verga que passa deles, e a soleira.
func portal(meio: Vector3, tamanho: Vector2, soleira: bool) -> void:
	for lado: float in [-1.0, 1.0]:
		caixa("madeira", meio + Vector3((tamanho.x / 2 - 0.03) * lado, 0, 0), Vector3(0.09, tamanho.y, 0.13))
	caixa("madeira", meio + Vector3(0, tamanho.y / 2 + 0.03, 0.01), Vector3(tamanho.x + 0.3, 0.13, 0.15), Basis(Vector3.BACK, dado.randf_range(-0.012, 0.012)))
	if soleira:
		caixa("madeira", meio + Vector3(0, -tamanho.y / 2 - 0.02, 0.03), Vector3(tamanho.x + 0.16, 0.07, 0.19))


const BARROS: Array[String] = ["a4563a", "b5684a", "94492f", "bd7a58", "9c5b43", "ad6140"]


# Telha de barro, a "capa e bica": uma fileira de boca para cima leva a água, e outra de boca para baixo cobre a emenda.
# O cume corre em x. "onde" gira e põe o telhado no lugar.
func telhado(meio_x: float, meio_z: float, beiral: float, cume: float, onde := Transform3D.IDENTITY) -> void:
	var quantas := roundi(meio_x * 2 / 0.21)
	var passo := meio_x * 2 / quantas
	for lado: float in [-1.0, 1.0]:
		var desce := Vector3(0, beiral - cume, meio_z * lado)
		var comprido := desce.length()
		var rumo := desce.normalized()
		var fora := Vector3(0, meio_z, (cume - beiral) * lado).normalized()
		var fileiras := ceili(comprido / 0.36)
		var anda := comprido / fileiras
		for coluna in quantas + 1:
			var x := -meio_x + passo * coluna
			for fila in fileiras:
				var topo := Vector3(x, cume, 0) + rumo * anda * fila
				if coluna < quantas:
					telha(topo + Vector3(passo / 2, 0, 0) + fora * 0.07, rumo, fora, anda * 1.22, -1.0, false, onde)
				telha(topo + fora * (0.05 + 0.012 * dado.randf()), rumo, fora, anda * 1.25, 1.0, fila == fileiras - 1, onde)
		# Por baixo, o ripado escuro e os caibros, que aparecem no beiral.
		var st := tecido("madeira_crua")
		st.set_smooth_group(-1)
		var a := onde * Vector3(-meio_x, cume - 0.03, 0)
		var b := onde * Vector3(meio_x, cume - 0.03, 0)
		var c := onde * (Vector3(meio_x, cume - 0.03, 0) + desce)
		var d := onde * (Vector3(-meio_x, cume - 0.03, 0) + desce)
		quadro(st, a, b, c, d, onde.basis * -fora)
		var giro := Basis(Vector3.RIGHT, rumo, Vector3.RIGHT.cross(rumo))
		for i in roundi(meio_x * 2 / 0.5) + 1:
			var x := lerpf(-meio_x + 0.08, meio_x - 0.08, i / float(roundi(meio_x * 2 / 0.5)))
			caixa("madeira_crua", onde * (Vector3(x, cume - 0.09, 0) + desce * 0.5), Vector3(0.07, comprido - 0.04, 0.09), onde.basis * giro)
	for i in ceili(meio_x * 2 / 0.38):
		var x := -meio_x + 0.38 * i
		telha(Vector3(x, cume + 0.07, 0), Vector3.RIGHT, Vector3.UP, 0.44, 1.35, i == 0 or (i + 1) * 0.38 >= meio_x * 2, onde)


# Uma meia-cana que abre um pouco para baixo. "vira" 1 é a capa, -1 é a bica, e o tamanho dele engorda a peça.
func telha(topo: Vector3, rumo: Vector3, fora: Vector3, comprida: float, vira: float, ponta: bool, onde: Transform3D) -> void:
	var st := tecido("telha")
	var lado := rumo.cross(fora).normalized()
	rumo = (rumo + lado * dado.randf_range(-0.025, 0.025)).normalized()
	var cor := Color(BARROS[dado.randi() % BARROS.size()])
	if dado.randf() < 0.14:
		cor = cor.lerp(Color("4f443c"), dado.randf_range(0.3, 0.75))  # o limo que a chuva deixou
	var gorda := absf(vira)
	var giro := signf(vira)
	for k in 6:
		var cantos: Array[Array] = []
		for n: int in [k, k + 1]:
			var angulo := PI * n / 6.0
			var para := lado * cos(angulo) + fora * sin(angulo) * giro
			cantos.append([topo + para * 0.088 * gorda, topo + rumo * comprida + para * 0.106 * gorda, para])
		var tom := cor.darkened(0.3) if giro < 0 else cor
		face(st, cantos, tom, giro, onde)
		if ponta and giro > 0:
			# A espessura do barro, na boca da telha do beiral.
			var p: Vector3 = cantos[0][1]
			var q: Vector3 = cantos[1][1]
			var dentro := [p - cantos[0][2] * 0.016, q - cantos[1][2] * 0.016]
			for ponto: Vector3 in virados([p, q, dentro[1], dentro[0]], rumo):
				st.set_color(cor.darkened(0.15))
				st.set_normal(onde.basis * rumo)
				st.add_vertex(onde * ponto)


# Uma tira da meia-cana. Cada canto é [em cima, embaixo, para onde se afasta do eixo]. A bica é vista por dentro: nela, "giro" é -1.
func face(st: SurfaceTool, cantos: Array[Array], cor: Color, giro: float, onde: Transform3D) -> void:
	var pontos := [cantos[0][0], cantos[1][0], cantos[1][1], cantos[0][1]]
	var de_cada := [cantos[0][2], cantos[1][2], cantos[1][2], cantos[0][2]]
	var olha: Vector3 = (cantos[0][2] + cantos[1][2]) * giro
	for n: int in [0, 1, 2, 0, 2, 3] if (pontos[2] - pontos[0]).cross(pontos[1] - pontos[0]).dot(olha) >= 0 else [0, 2, 1, 0, 3, 2]:
		st.set_color(cor)
		st.set_normal(onde.basis * (de_cada[n] * giro))
		st.add_vertex(onde * pontos[n])


func virados(p: Array, para: Vector3) -> Array:
	return [p[0], p[1], p[2], p[0], p[2], p[3]] if (p[2] - p[0]).cross(p[1] - p[0]).dot(para) >= 0 else [p[0], p[2], p[1], p[0], p[3], p[2]]
