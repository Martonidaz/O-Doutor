extends RefCounted
# Um caderno de triângulos. Cada forma entra aqui já pintada, e no fim sai uma peça só.
# Uma peça é um pedido à placa de vídeo, tenha ela uma cor ou vinte: por isso juntar deixa o jogo leve.

static var detalhe := 1  # quantas vezes mais redonda sai cada forma: 2 na versão do Unreal

var pontos := PackedVector3Array()
var normais := PackedVector3Array()
var cores := PackedColorArray()
var indices := PackedInt32Array()


# A forma pronta. Sem nenhum ponto, devolve null: a peça não existe.
func fechar() -> ArrayMesh:
	if pontos.is_empty():
		return null
	var partes := []
	partes.resize(Mesh.ARRAY_MAX)
	partes[Mesh.ARRAY_VERTEX] = pontos
	partes[Mesh.ARRAY_NORMAL] = normais
	partes[Mesh.ARRAY_COLOR] = cores
	partes[Mesh.ARRAY_INDEX] = indices
	var pronta := ArrayMesh.new()
	pronta.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, partes)
	return pronta


func ponto(lugar: Vector3, normal: Vector3, cor: Color) -> void:
	pontos.append(lugar)
	normais.append(normal)
	cores.append(cor)


# Um elipsoide: uma bola com um raio para cada eixo. Os pontos andam em latitude (i) e longitude (j).
func bola(centro: Vector3, raios: Vector3, cor: Color, lados := 10, aneis := 6, giro := Basis.IDENTITY) -> void:
	lados *= detalhe
	aneis *= detalhe
	var base := pontos.size()
	var volta := PackedVector2Array()
	for j in lados + 1:
		volta.append(Vector2(sin(TAU * j / lados), cos(TAU * j / lados)))
	for i in aneis + 1:
		var latitude := PI * i / aneis
		var baixo := sin(latitude)
		var alto := cos(latitude)
		for longitude in volta:
			var direcao := Vector3(baixo * longitude.x, alto, baixo * longitude.y)
			# Na superfície esticada, a normal divide pelo raio onde a posição multiplica.
			pontos.append(centro + giro * (direcao * raios))
			normais.append(giro * (direcao / raios).normalized())
			cores.append(cor)
	costurar(base, aneis, lados)


# Uma grade de pontos vira triângulos: cada quadradinho são dois.
func costurar(base: int, linhas: int, colunas: int) -> void:
	for i in linhas:
		for j in colunas:
			var a := base + i * (colunas + 1) + j
			var b := a + colunas + 1
			# Um por um, e não numa lista: criar a lista custa mais do que guardar os seis.
			indices.append(a)
			indices.append(a + 1)
			indices.append(b)
			indices.append(a + 1)
			indices.append(b + 1)
			indices.append(b)


# Um torno de oleiro: cada anel é [altura, raio dos lados, raio da frente, quanto vai para a frente].
# Vai de "de" até "ate", em radianos, com o zero bem na frente. "tinta" dá a cor de cada quadradinho.
func torno(aneis: Array, tinta: Callable, lados := 14, de := 0.0, ate := TAU, centro := Vector3.ZERO) -> void:
	var em_cada := detalhe  # a estampa não muda: cada quadradinho dela vira quatro
	lados *= em_cada
	aneis = alisar(aneis, em_cada)
	var direcoes := PackedVector2Array()
	for j in lados + 1:
		var angulo := lerpf(de, ate, float(j) / lados)
		direcoes.append(Vector2(sin(angulo), cos(angulo)))
	# Primeiro a posição e a normal de cada ponto da grade; depois os quadradinhos, cada um com a sua cor.
	var lugares := PackedVector3Array()
	var setas := PackedVector3Array()
	var ultimo := aneis.size() - 1
	for i in aneis.size():
		var anel: Array = aneis[i]
		var antes: Array = aneis[maxi(i - 1, 0)]
		var depois: Array = aneis[mini(i + 1, ultimo)]
		var largo: float = anel[1]
		var fundo: float = anel[2]
		var eixo := centro + Vector3(0, anel[0], anel[3])
		# A inclinação da parede: se ela abre para baixo, a normal aponta um pouco para cima.
		var sobe: float = 0.0 if is_equal_approx(antes[0], depois[0]) else (depois[1] - antes[1]) / (antes[0] - depois[0])
		for direcao in direcoes:
			lugares.append(eixo + Vector3(direcao.x * largo, 0, direcao.y * fundo))
			setas.append(Vector3(direcao.x * fundo, sobe * fundo, direcao.y * largo).normalized())
	for i in ultimo:
		for j in lados:
			var cor: Color = tinta.call(i / em_cada, j / em_cada)
			var base := pontos.size()
			var a := i * (lados + 1) + j
			var b := a + lados + 1
			pontos.append_array([lugares[a], lugares[a + 1], lugares[b], lugares[b + 1]])
			normais.append_array([setas[a], setas[a + 1], setas[b], setas[b + 1]])
			cores.append_array([cor, cor, cor, cor])
			indices.append_array([base, base + 1, base + 2, base + 1, base + 3, base + 2])


# Põe anéis entre os anéis, por uma curva que passa por todos eles. Onde há quina de propósito, a curva a respeita.
static func alisar(aneis: Array, vezes: int) -> Array:
	if vezes == 1 or aneis.size() < 3:
		if vezes > 1:
			return range(vezes + 1).map(func(i: int) -> Array: return range(4).map(func(n: int) -> float: return lerpf(aneis[0][n], aneis[1][n], float(i) / vezes)))
		return aneis
	var novos := []
	for i in aneis.size() - 1:
		for passo in vezes:
			var t := float(passo) / vezes
			var novo := []
			for n in 4:
				var de: float = aneis[i][n]
				var ate: float = aneis[i + 1][n]
				var antes: float = aneis[maxi(i - 1, 0)][n]
				var depois: float = aneis[mini(i + 2, aneis.size() - 1)][n]
				novo.append(clampf(cubic_interpolate(de, ate, antes, depois, t), minf(de, ate), maxf(de, ate)) if n else lerpf(de, ate, t))
			novos.append(novo)
	novos.append(aneis[-1])
	return novos


# Um cano entre dois pontos, com as pontas fechadas.
func cano(de: Vector3, ate: Vector3, raio_de: float, raio_ate: float, cor: Color, lados := 6) -> void:
	lados *= detalhe
	var eixo := (ate - de).normalized()
	var lado := eixo.cross(Vector3.RIGHT if absf(eixo.x) < 0.9 else Vector3.UP).normalized()
	var outro := lado.cross(eixo)
	var base := pontos.size()
	for ponta in 2:
		for j in lados + 1:
			var volta := lado * cos(TAU * j / lados) + outro * sin(TAU * j / lados)
			ponto((de if ponta == 0 else ate) + volta * (raio_de if ponta == 0 else raio_ate), volta, cor)
	costurar(base, 1, lados)
	for ponta in 2:
		var tampa := pontos.size()
		var para_fora := -eixo if ponta == 0 else eixo
		for j in lados:
			var volta := lado * cos(TAU * j / lados) + outro * sin(TAU * j / lados)
			ponto((de if ponta == 0 else ate) + volta * (raio_de if ponta == 0 else raio_ate), para_fora, cor)
		for j in lados - 2:
			indices.append_array([tampa, tampa + j + 2, tampa + j + 1] if ponta == 0 else [tampa, tampa + j + 1, tampa + j + 2])


# A aba virada para cima na frente: alta no meio e sumindo para os lados. Tem frente e verso.
func meia_lua(raio_embaixo: float, raio_em_cima: float, altura: float, cor: Color) -> void:
	for face: float in [1.0, -1.0]:
		var base := pontos.size()
		for i in 2:
			for j in 15:
				var angulo := lerpf(-1.45, 1.45, j / 14.0)
				var raio := raio_em_cima if i == 0 else raio_embaixo
				var sobe := altura * cos(angulo * PI / 2.9) if i == 0 else 0.0
				ponto(Vector3(sin(angulo) * raio, sobe, cos(angulo) * lerpf(raio_embaixo, raio, 0.6)), Vector3(sin(angulo), -0.3, cos(angulo)).normalized() * face, cor if face > 0 else cor.darkened(0.12))
		for j in 14:
			var a := base + j
			var b := a + 15
			indices.append_array([a, a + 1, b, a + 1, b + 1, b] if face > 0 else [a, b, a + 1, a + 1, b, b + 1])


func caixa(centro: Vector3, tamanho: Vector3, cor: Color, giro := Basis.IDENTITY) -> void:
	var meio := tamanho / 2
	for eixo in 3:
		for sentido: float in [-1.0, 1.0]:
			var normal := Vector3.ZERO
			normal[eixo] = sentido
			var u := Vector3.ZERO
			u[(eixo + 1) % 3] = 1.0
			var v := normal.cross(u)
			var base := pontos.size()
			for canto: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				ponto(centro + giro * ((normal + u * canto.x + v * canto.y) * meio), giro * normal, cor)
			indices.append_array([base, base + 2, base + 1, base, base + 3, base + 2])
