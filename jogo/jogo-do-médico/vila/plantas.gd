extends RefCounted
# As plantas da caatinga, calculadas ponto a ponto. Cada espécie é uma função que
# devolve duas malhas: "corpo" (caule, sempre visível) e "folhas" (que caem na seca).
#
# A peça mais usada é o tubo: um círculo que caminha por uma linha e deixa uma casca.
# Com gomos, o raio sobe e desce em volta do círculo, e o tubo vira um cacto.

static var prontas := {}


static func tinta(cor: Color, dos_dois_lados := false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.albedo_color = cor
	material.roughness = 0.9
	if dos_dois_lados:
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


# --- Peças -------------------------------------------------------------------

# "linha" são os pontos do meio, "raios" a grossura em cada um.
# gomos = 0 faz um galho liso; gomos = 8 faz as oito quinas do mandacaru.
static func tubo(malha: SurfaceTool, linha: Array, raios: Array, cor: Color, gomos := 0) -> void:
	# Galho com menos de 4 cm de raio fica com três lados: de longe ninguém conta.
	var lados := gomos * 2 if gomos > 0 else (7 if raios[0] > 0.04 else 3)
	var aneis: Array[PackedVector3Array] = []
	for i in linha.size():
		var rumo: Vector3 = (linha[mini(i + 1, linha.size() - 1)] - linha[maxi(i - 1, 0)]).normalized()
		# Dois eixos perpendiculares ao rumo: neles o círculo é desenhado.
		var lado := rumo.cross(Vector3.FORWARD if absf(rumo.z) < 0.9 else Vector3.RIGHT).normalized()
		var outro := rumo.cross(lado)
		var anel := PackedVector3Array()
		for k in lados + 1:
			var angulo := TAU * k / lados
			var raio: float = raios[i]
			if gomos > 0:
				raio *= 1.0 + 0.2 * cos(gomos * angulo)
			anel.append(linha[i] + (lado * cos(angulo) + outro * sin(angulo)) * raio)
		aneis.append(anel)
	for i in aneis.size() - 1:
		for k in lados:
			# No fundo do gomo a cor escurece, como uma sombra que nunca sai de lá.
			var de := cor if gomos == 0 or k % 2 == 0 else cor.darkened(0.38)
			var ate := cor if gomos == 0 or k % 2 == 1 else cor.darkened(0.38)
			quadro(malha, [aneis[i][k], aneis[i][k + 1], aneis[i + 1][k + 1], aneis[i + 1][k]], [de, ate, ate, de])


static func quadro(malha: SurfaceTool, p: Array, cores: Array) -> void:
	for n: int in [0, 1, 2, 0, 2, 3]:
		malha.set_color(cores[n])
		malha.add_vertex(p[n])


# Um galho de cacto: sai de lado, dobra e sobe. É um quarto de círculo e uma reta.
static func braco_de_cacto(malha: SurfaceTool, de: Vector3, giro: float, afasta: float, sobe: float, raio: float, cor: Color, gomos: int) -> void:
	var fora := Vector3(cos(giro), 0, sin(giro))
	var linha := []
	var raios := []
	for i in 4:
		var angulo := PI / 2 * i / 3
		linha.append(de + fora * afasta * sin(angulo) + Vector3.UP * afasta * 0.7 * (1 - cos(angulo)))
		raios.append(raio * 0.8)
	var canto: Vector3 = linha[3]
	linha.append(canto + Vector3.UP * sobe * 0.85)
	raios.append(raio)
	linha.append(canto + Vector3.UP * sobe)
	raios.append(raio * 0.25)
	tubo(malha, linha, raios, cor, gomos)


# Uma copa: folhas soltas espalhadas na casca de um elipsoide. A de baixo é mais escura.
static func copa(malha: SurfaceTool, dado: RandomNumberGenerator, meio: Vector3, raio: Vector3, quantas: int, folha: float, cor: Color) -> void:
	for i in quantas:
		var rumo := Vector3(dado.randfn(), dado.randfn(), dado.randfn()).normalized()
		var lugar := meio + rumo * raio * dado.randf_range(0.65, 1.0)
		var claro := cor.darkened(clampf(0.35 - 0.35 * rumo.y, 0.0, 0.6)).lightened(dado.randf() * 0.1)
		var base := Basis.from_euler(Vector3(dado.randf() * TAU, dado.randf() * TAU, dado.randf() * TAU))
		var a := base.x * folha
		var b := base.y * folha * 0.6
		for n: Vector3 in [-a, a + b, a - b]:  # um triângulo com a mesma área de um losango
			malha.set_color(claro)
			malha.set_normal((rumo + Vector3.UP * 0.4).normalized())
			malha.add_vertex(lugar + n)


# Um galho que se divide em dois, que se dividem em dois. A função chama a si mesma.
static func galhos(malha: SurfaceTool, dado: RandomNumberGenerator, de: Vector3, rumo: Vector3, comprimento: float, raio: float, vezes: int, cor: Color, pontas: Array, abre := 0.6) -> void:
	var meio := de + rumo * comprimento * 0.5 + Vector3(dado.randfn(), 0, dado.randfn()) * comprimento * 0.05
	var fim := de + rumo * comprimento
	if vezes == 0:
		tubo(malha, [de, fim], [raio, raio * 0.6], cor)
		pontas.append(fim)
		return
	tubo(malha, [de, meio, fim], [raio, raio * 0.8, raio * 0.6], cor)
	var filhos := 3 if vezes > 2 else 2
	var sorte := dado.randf() * TAU
	for i in filhos:
		var giro := sorte + TAU * i / filhos + dado.randf_range(-0.4, 0.4)
		var novo := (rumo + Vector3(cos(giro), dado.randf_range(-0.1, 0.25), sin(giro)) * abre).normalized()
		galhos(malha, dado, fim, novo, comprimento * dado.randf_range(0.6, 0.82), raio * 0.6, vezes - 1, cor, pontas, abre)


# --- Espécies ----------------------------------------------------------------

static func especie(nome: String, versao: int) -> Dictionary:
	var chave := "%s %d" % [nome, versao]
	if prontas.has(chave):
		return prontas[chave]
	var dado := RandomNumberGenerator.new()
	dado.seed = hash(chave)
	var corpo := SurfaceTool.new()
	corpo.begin(Mesh.PRIMITIVE_TRIANGLES)
	var folhas := SurfaceTool.new()
	folhas.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tem_folhas := true
	var sempre_verde := false
	match nome:
		"mandacaru":
			tem_folhas = false
			var verde := Color("4f7347")
			var altura := dado.randf_range(3.2, 4.6)
			tubo(corpo, [Vector3.ZERO, Vector3.UP * altura * 0.5, Vector3.UP * altura * 0.95, Vector3.UP * altura], [0.17, 0.16, 0.14, 0.03], verde, 7)
			for i in dado.randi_range(4, 7):
				braco_de_cacto(corpo, Vector3.UP * dado.randf_range(1.0, altura * 0.6), i * 2.4 + dado.randf(), dado.randf_range(0.4, 0.75), dado.randf_range(0.9, 2.0), 0.12, verde, 7)
		"xiquexique":
			tem_folhas = false
			for i in 9:
				braco_de_cacto(corpo, Vector3(0, 0.05, 0), i * 2.4, dado.randf_range(0.3, 1.0), dado.randf_range(0.3, 1.1), 0.075, Color("6f8a52"), 6)
		"facheiro":
			tem_folhas = false
			tubo(corpo, [Vector3.ZERO, Vector3.UP * 5.4, Vector3.UP * 5.6], [0.12, 0.1, 0.02], Color("5c7f63"), 8)
			for i in 9:
				braco_de_cacto(corpo, Vector3.UP * dado.randf_range(1.6, 3.4), i * 2.4, dado.randf_range(0.25, 0.5), dado.randf_range(1.2, 2.4), 0.075, Color("5c7f63"), 8)
		"coroa":
			# Coroa-de-frade: uma bola de gomos com um gorro vermelho.
			tem_folhas = false
			var linha := []
			var raios := []
			for i in 9:
				linha.append(Vector3.UP * (0.15 - 0.15 * cos(PI * i / 8)))
				raios.append(maxf(0.17 * sin(PI * i / 8), 0.005))
			tubo(corpo, linha, raios, Color("587a45"), 10)
			tubo(corpo, [Vector3(0, 0.27, 0), Vector3(0, 0.36, 0), Vector3(0, 0.39, 0)], [0.075, 0.07, 0.01], Color("b0402e"))
		"palma":
			tem_folhas = false
			raquetes(corpo, dado, Vector3.ZERO, Vector3.UP, 3)
		"macambira":
			tem_folhas = false
			for i in 26:
				var giro := i * 2.4
				var fora := Vector3(cos(giro), 0, sin(giro))
				var lado := fora.cross(Vector3.UP) * 0.035
				var alto := 0.14 + 0.013 * i
				var cor := Color("8d8f58").lerp(Color("a5553a"), dado.randf() * 0.5)
				var joelho := fora * 0.32 + Vector3.UP * alto
				var ponta := fora * (0.62 - 0.012 * i) + Vector3.UP * alto * 0.75
				quadro(corpo, [-lado, lado, joelho + lado * 0.8, joelho - lado * 0.8], [cor.darkened(0.4), cor.darkened(0.4), cor, cor])
				quadro(corpo, [joelho - lado * 0.8, joelho + lado * 0.8, ponta, ponta], [cor, cor, cor, cor])
		"erva":
			# Uma roseta de folhas largas, como o boldo e a malva do sertão.
			tem_folhas = false
			for i in 16:
				var giro := i * 2.4
				var fora := Vector3(cos(giro), 0, sin(giro))
				var lado := fora.cross(Vector3.UP) * 0.075
				var alto := 0.12 + 0.022 * i
				var cor := Color("5f9a48").lightened(0.02 * i)
				var meio := fora * (0.2 - 0.004 * i) + Vector3.UP * alto
				var ponta := fora * (0.4 - 0.012 * i) + Vector3.UP * (alto * 1.05)
				quadro(corpo, [Vector3.UP * alto * 0.4, meio + lado, ponta, meio - lado], [cor.darkened(0.4), cor, cor.lightened(0.15), cor])
		"aroeira":
			# Tronco reto e escuro. O pedaço claro é onde já tiraram a casca.
			sempre_verde = true
			var pontas := []
			tubo(corpo, [Vector3(0, 0.5, 0), Vector3(0, 1.3, 0)], [0.212, 0.2], Color("b5714a"))
			galhos(corpo, dado, Vector3.ZERO, Vector3.UP, 2.1, 0.2, 3, Color("4a3f38"), pontas, 0.65)
			for ponta: Vector3 in pontas:
				copa(folhas, dado, ponta, Vector3(0.8, 0.6, 0.8), 45, 0.13, Color("5f8240"))
		"cumaru":
			# A casca é lisa, avermelhada, e solta em lâminas.
			sempre_verde = true
			var pontas := []
			galhos(corpo, dado, Vector3.ZERO, Vector3(0.1, 1, 0).normalized(), 1.6, 0.17, 3, Color("a8603f"), pontas, 0.75)
			for ponta: Vector3 in pontas:
				copa(folhas, dado, ponta, Vector3(0.65, 0.5, 0.65), 34, 0.11, Color("86a052"))
		"mamona":
			# A folha é uma mão aberta, e o cacho de frutos tem espinhos moles.
			tem_folhas = false
			for i in 9:
				var giro := i * 2.4
				var mao := Vector3(cos(giro) * 0.55, 0.7 + 0.13 * i, sin(giro) * 0.55)
				tubo(corpo, [Vector3(0, 0.45 + 0.12 * i, 0), mao], [0.014, 0.01], Color("9a4a3a"))
				for k in 7:
					var rumo := Vector3(cos(giro + (k - 3) * 0.42), -0.25, sin(giro + (k - 3) * 0.42)) * 0.34
					var lado := rumo.cross(Vector3.UP).normalized() * 0.055
					var verde := Color("4f7f3a").lightened(0.02 * i)
					quadro(corpo, [mao, mao + rumo * 0.55 + lado, mao + rumo, mao + rumo * 0.55 - lado], [verde.darkened(0.3), verde, verde, verde])
			tubo(corpo, [Vector3.ZERO, Vector3(0.03, 0.9, 0), Vector3(0, 1.75, 0)], [0.05, 0.04, 0.02], Color("8a5a48"))
			for i in 9:
				var onde := Vector3(cos(i * 2.4) * 0.07, 1.62 + 0.05 * i, sin(i * 2.4) * 0.07)
				tubo(corpo, [onde, onde + Vector3.UP * 0.04, onde + Vector3.UP * 0.08], [0.012, 0.045, 0.008], Color("a83a34"))
		"trombeta":
			tem_folhas = false
			for i in 12:
				var giro := i * 2.4
				var fora := Vector3(cos(giro), 0, sin(giro))
				var lado := fora.cross(Vector3.UP) * 0.09
				var de := Vector3.UP * (0.2 + 0.05 * i)
				var verde := Color("4a6e40")
				quadro(corpo, [de, de + fora * 0.25 + lado, de + fora * 0.5 + Vector3.DOWN * 0.04, de + fora * 0.25 - lado], [verde.darkened(0.3), verde, verde, verde])
			tubo(corpo, [Vector3.ZERO, Vector3.UP * 0.8], [0.045, 0.02], Color("6a7a4a"))
			for i in 5:
				# A flor é um tubo que abre na boca, como a corneta que lhe dá o nome.
				var rumo := Vector3(cos(i * 1.26) * 0.7, 1, sin(i * 1.26) * 0.7).normalized()
				var base := Vector3.UP * (0.5 + 0.07 * i) + rumo * 0.08
				tubo(corpo, [base, base + rumo * 0.2, base + rumo * 0.3], [0.041, 0.055, 0.13], Color("f1ece0"))
		"juazeiro":
			# Fica verde a seca inteira, porque a raiz vai buscar água no fundo.
			sempre_verde = true
			var pontas := []
			galhos(corpo, dado, Vector3.ZERO, Vector3.UP, 1.5, 0.22, 2, Color("6d5a48"), pontas, 0.8)
			for ponta: Vector3 in pontas:
				copa(folhas, dado, ponta + Vector3.UP * 0.3, Vector3(1.25, 0.95, 1.25), 130, 0.17, Color("4b7a35"))
		"umbuzeiro":
			# Tronco curto e copa larga e baixa, como um guarda-chuva.
			var pontas := []
			galhos(corpo, dado, Vector3.ZERO, Vector3.UP, 0.8, 0.3, 4, Color("7d6d5d"), pontas, 1.35)
			for ponta: Vector3 in pontas:
				copa(folhas, dado, ponta, Vector3(0.9, 0.4, 0.9), 26, 0.13, Color("7d9b45"))
		"catingueira":
			# Na seca é só galho branco. "Caatinga" quer dizer mata branca, em tupi.
			var pontas := []
			galhos(corpo, dado, Vector3.ZERO, Vector3(dado.randfn() * 0.15, 1, dado.randfn() * 0.15).normalized(), 1.1, 0.075, 4, Color("b3a592"), pontas, 0.75)
			for ponta: Vector3 in pontas:
				copa(folhas, dado, ponta, Vector3(0.4, 0.35, 0.4), 12, 0.1, Color("6d9440"))
		"carnauba":
			sempre_verde = true
			var altura := dado.randf_range(6.0, 8.0)
			tubo(corpo, [Vector3.ZERO, Vector3(0.1, altura * 0.5, 0), Vector3(0.05, altura, 0)], [0.17, 0.13, 0.11], Color("8a7d68"))
			for i in 24:
				# O ângulo de ouro (2,4 radianos) espalha as folhas sem repetir direção.
				leque(folhas, Vector3(0.05, altura, 0), i * 2.4, lerpf(1.3, -0.7, i / 23.0), Color("6f8f52"))
	corpo.generate_normals()
	var pronta := {"corpo": corpo.commit(), "folhas": null, "sempre_verde": sempre_verde}
	if tem_folhas:
		if nome == "carnauba":
			folhas.generate_normals()
		pronta.folhas = folhas.commit()
	prontas[chave] = pronta
	return pronta


# As raquetes da palma: uma nasce da borda da outra.
static func raquetes(malha: SurfaceTool, dado: RandomNumberGenerator, de: Vector3, rumo: Vector3, vezes: int) -> void:
	var giro := dado.randf() * PI
	var lado := rumo.cross(Vector3(cos(giro), 0.1, sin(giro))).normalized()
	var frente := lado.cross(rumo).normalized() * 0.04
	var alto := 0.24 + 0.05 * dado.randf()
	var meio := de + rumo * alto * 0.9
	var cor := Color("6d8f58").lightened(dado.randf() * 0.12)
	for k in 12:
		var a := lado * cos(TAU * k / 12) * alto * 0.65 + rumo * sin(TAU * k / 12) * alto
		var b := lado * cos(TAU * (k + 1) / 12) * alto * 0.65 + rumo * sin(TAU * (k + 1) / 12) * alto
		for face: Vector3 in [frente, -frente]:
			var volta := [meio + face, meio + a, meio + b] if face == frente else [meio + face, meio + b, meio + a]
			for ponto: Vector3 in volta:
				malha.set_color(cor)
				malha.add_vertex(ponto)
	if vezes == 0:
		return
	for i in dado.randi_range(1, 2) + int(vezes == 3) * 2:
		var novo := (rumo + lado * dado.randf_range(-0.9, 0.9) + frente * dado.randf_range(-12, 12)).normalized()
		raquetes(malha, dado, meio + novo * alto * 0.75, novo, vezes - 1)


# A folha da carnaúba é um leque de lâminas na ponta de um cabo.
static func leque(malha: SurfaceTool, de: Vector3, giro: float, subida: float, cor: Color) -> void:
	var fora := Vector3(cos(giro) * cos(subida), sin(subida), sin(giro) * cos(subida))
	var lado := Vector3(-sin(giro), 0, cos(giro))
	var mao := de + fora * 0.7
	quadro(malha, [de - lado * 0.02, de + lado * 0.02, mao + lado * 0.02, mao - lado * 0.02], [cor, cor, cor, cor])
	for i in 9:
		var abre := lerpf(-1.25, 1.25, i / 8.0)
		var rumo := (fora * cos(abre) + lado * sin(abre)).normalized()
		var largo := rumo.cross(fora.cross(lado)).normalized() * 0.055
		var ponta := mao + rumo * 0.75 + Vector3.DOWN * 0.08
		var tom := cor if subida > -0.2 else Color("a58f5c")  # as de baixo já secaram
		quadro(malha, [mao, mao + rumo * 0.4 - largo, ponta, mao + rumo * 0.4 + largo], [tom.darkened(0.3), tom, tom, tom])
