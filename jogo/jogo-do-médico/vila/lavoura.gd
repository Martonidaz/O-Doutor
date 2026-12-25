extends RefCounted
# O desenho do que cresce na roça. Um canteiro inteiro é uma malha só, com a cor em cada ponta:
# oito pés de milho custam à placa de vídeo o mesmo que um. "t" vai de 0 (semente) a 1 (maduro).

const Plantas = preload("res://vila/plantas.gd")
const PES := 8
const FASES := 6  # de quantos tamanhos cada planta é desenhada
const MUDANCA := {"cana": 5, "jerimum": 3, "melancia": 3}  # as que ocupam mais lugar têm menos pés

static var prontas := {}
static var tinta: StandardMaterial3D
static var com_sede: StandardMaterial3D


static func material(sede: bool) -> StandardMaterial3D:
	if tinta == null:
		tinta = Plantas.tinta(Color.WHITE, true)
		com_sede = Plantas.tinta(Color(1.0, 0.82, 0.5), true)  # folha com sede amarela
	return com_sede if sede else tinta


static func canteiro(planta: String, t: float) -> ArrayMesh:
	var fase := floori(t * FASES)  # arredonda para baixo: só o maduro de verdade tem cara de maduro
	var chave := "%s %d" % [planta, fase]
	if prontas.has(chave):
		return prontas[chave]
	var malha := SurfaceTool.new()
	malha.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pes: int = MUDANCA.get(planta, PES)
	var dado := RandomNumberGenerator.new()
	dado.seed = hash(planta)
	for i in pes:
		# Duas fileiras. O segundo pé da fileira de lá fica no meio de dois da fileira de cá.
		var onde := Vector3(lerpf(-0.95, 0.95, (i + 0.5) / pes), 0.1, 0.4 if i % 2 == 0 else -0.4)
		if fase == 0:
			Plantas.tubo(malha, [onde, onde + Vector3.UP * 0.05], [0.09, 0.02], Color("5c3c26"))
			Plantas.quadro(malha, [onde + Vector3(-0.03, 0.05, 0), onde + Vector3(0.03, 0.05, 0), onde + Vector3(0.05, 0.12, 0.02), onde + Vector3(-0.05, 0.12, 0.02)],
				[Color("7fae50"), Color("7fae50"), Color("a5cf6a"), Color("a5cf6a")])
		else:
			pe(malha, planta, onde, lerpf(0.25, 1.0, float(fase) / FASES) * dado.randf_range(0.9, 1.1), dado.randf() * TAU, fase == FASES)
	malha.generate_normals()
	prontas[chave] = malha.commit()
	return prontas[chave]


# Uma folha: sai de "de", abre no meio e fecha na ponta.
static func folha(malha: SurfaceTool, de: Vector3, ate: Vector3, largura: float, cor: Color) -> void:
	var rumo := ate - de
	var lado := rumo.cross(Vector3.UP)
	lado = (Vector3.RIGHT if lado.length() < 0.001 else lado.normalized()) * largura
	var meio := de + rumo * 0.5 + Vector3.UP * rumo.length() * 0.12
	Plantas.quadro(malha, [de, meio + lado, ate, meio - lado], [cor.darkened(0.35), cor, cor.lightened(0.12), cor])


static func bola(malha: SurfaceTool, onde: Vector3, raio: float, cor: Color, gomos := 0) -> void:
	Plantas.tubo(malha, [onde + Vector3.UP * raio * 0.05, onde + Vector3.UP * raio * 0.5, onde + Vector3.UP * raio * 1.1, onde + Vector3.UP * raio * 1.6, onde + Vector3.UP * raio * 1.8],
		[raio * 0.45, raio * 0.92, raio, raio * 0.6, 0.01], cor, gomos)


# "s" é o tamanho. O ângulo de ouro (2,4 radianos) espalha as folhas sem repetir direção.
static func pe(malha: SurfaceTool, planta: String, onde: Vector3, s: float, giro: float, maduro: bool) -> void:
	match planta:
		"feijao":
			for i in 9:
				var fora := Vector3(cos(giro + i * 2.4), 0, sin(giro + i * 2.4))
				folha(malha, onde + Vector3.UP * 0.05 * i * s, onde + (fora * 0.34 + Vector3.UP * (0.14 + 0.05 * i)) * s, 0.09 * s, Color("5f9440"))
			for i in 5 if maduro else 0:
				var fora := Vector3(cos(giro + i * 1.26), 0, sin(giro + i * 1.26)) * 0.24
				Plantas.tubo(malha, [onde + fora + Vector3.UP * 0.42, onde + fora * 1.15 + Vector3.UP * 0.18], [0.02, 0.012], Color("d9c07a"))
		"milho":
			Plantas.tubo(malha, [onde, onde + Vector3.UP * 1.75 * s], [0.03, 0.012], Color("8aa04a"))
			for i in 8:
				var fora := Vector3(cos(giro + i * 2.4), 0, sin(giro + i * 2.4))
				var de := onde + Vector3.UP * (0.25 + 0.17 * i) * s
				folha(malha, de, de + (fora * 0.5 + Vector3.UP * 0.1) * s, 0.045 * s, Color("7da344"))
			folha(malha, onde + Vector3.UP * 1.7 * s, onde + Vector3(0.05, 2.0 * s, 0), 0.05 * s, Color("d8b866"))
			if maduro:
				var fora := Vector3(cos(giro), 0, sin(giro)) * 0.07
				Plantas.tubo(malha, [onde + fora + Vector3.UP * 0.85, onde + fora * 1.5 + Vector3.UP * 1.0, onde + fora * 2.0 + Vector3.UP * 1.16], [0.03, 0.05, 0.015], Color("f0c23a"))
		"mandioca":
			Plantas.tubo(malha, [onde, onde + Vector3(0.05, 0.6 * s, 0), onde + Vector3(0, 1.15 * s, 0.04)], [0.03, 0.025, 0.015], Color("8a6a52"))
			for i in 8:
				var fora := Vector3(cos(giro + i * 2.4), 0, sin(giro + i * 2.4))
				var mao := onde + (fora * 0.3 + Vector3.UP * (0.7 + 0.08 * i)) * s
				Plantas.tubo(malha, [onde + Vector3.UP * (0.6 + 0.07 * i) * s, mao], [0.008, 0.006], Color("a8483a"))
				for k in 5:  # a folha é uma mão de dedos finos
					var dedo := fora.rotated(Vector3.UP, (k - 2) * 0.55) * 0.22 * s + Vector3.DOWN * 0.05 * s
					folha(malha, mao, mao + dedo, 0.022 * s, Color("4f7f3a"))
			for i in 3 if maduro else 0:  # a raiz já aparece rachando a terra
				var fora := Vector3(cos(giro + i * 2.1), 0, sin(giro + i * 2.1))
				Plantas.tubo(malha, [onde + Vector3.UP * 0.02, onde + fora * 0.2 + Vector3.UP * 0.03, onde + fora * 0.36], [0.045, 0.05, 0.01], Color("7a4f34"))
		"jerimum", "melancia":
			for i in 11:
				var longe := (0.12 + 0.045 * i) * s
				var fora := Vector3(cos(giro + i * 2.4), 0, sin(giro + i * 2.4) * 0.9)
				var alto := onde + fora * longe + Vector3.UP * (0.12 + 0.02 * (i % 3)) * s
				folha(malha, alto - fora * 0.1 * s, alto + fora * 0.16 * s, 0.13 * s, Color("58863c") if planta == "jerimum" else Color("6f9a55"))
			for i in 2 if maduro else 0:
				var fora := Vector3(cos(giro + i * 2.6), 0, sin(giro + i * 2.6)) * 0.34
				bola(malha, onde + fora, 0.17, Color("d98a35") if planta == "jerimum" else Color("3f6e35"), 8 if planta == "jerimum" else 0)
				if planta == "melancia":
					for k in 6:  # as listras claras, um pouco para fora da casca
						var rumo := Vector3(cos(k * TAU / 6), 0, sin(k * TAU / 6)) * 0.172
						folha(malha, onde + fora + rumo * 0.75 + Vector3.UP * 0.06, onde + fora + rumo * 0.7 + Vector3.UP * 0.27, 0.02, Color("b9cf86"))
		"mastruz", "gergelim":
			var alto := 0.55 if planta == "mastruz" else 1.05
			var verde := Color("6f9a4a") if planta == "mastruz" else Color("7f9f58")
			Plantas.tubo(malha, [onde, onde + Vector3.UP * alto * s], [0.016, 0.008], Color("7a8a4a"))
			for i in 14:
				var fora := Vector3(cos(giro + i * 2.4), 0.25, sin(giro + i * 2.4))
				var de := onde + Vector3.UP * alto * (0.1 + 0.065 * i) * s
				folha(malha, de, de + fora * (0.24 - 0.008 * i) * s, 0.035 * s, verde.lightened(0.012 * i))
			for i in 6 if maduro and planta == "gergelim" else 0:
				var fora := Vector3(cos(giro + i * 1.9), 0, sin(giro + i * 1.9)) * 0.05
				bola(malha, onde + fora + Vector3.UP * (0.45 + 0.1 * i), 0.03, Color("efe6da"))
		"capim_santo":
			for i in 22:
				var fora := Vector3(cos(giro + i * 2.4), 0, sin(giro + i * 2.4))
				var alto := 0.62 + 0.012 * i
				folha(malha, onde + fora * 0.04, onde + (fora * (0.42 - 0.012 * i) + Vector3.UP * alto) * s, 0.02 * s, Color("8fb455").lightened(0.01 * i))
		"babosa":
			for i in 12:
				var fora := Vector3(cos(giro + i * 2.4), 0, sin(giro + i * 2.4))
				var ponta := onde + (fora * (0.36 - 0.018 * i) + Vector3.UP * (0.24 + 0.026 * i)) * s
				Plantas.tubo(malha, [onde + fora * 0.03, onde.lerp(ponta, 0.5) + fora * 0.03 * s, ponta], [0.04 * s, 0.032 * s, 0.003], Color("6f9c7a"))
		"cana":
			for i in 4:
				var pende := Vector3(cos(giro + i * 1.6), 0, sin(giro + i * 1.6))
				var topo := onde + (pende * 0.22 + Vector3.UP * (1.7 + 0.12 * i)) * s
				Plantas.tubo(malha, [onde + pende * 0.06, onde + (pende * 0.1 + Vector3.UP * 0.9) * s, topo], [0.03, 0.028, 0.02], Color("a98a4a") if maduro else Color("8fa04e"))
				for k in 5:
					var fora := Vector3(cos(giro + i + k * 2.4), 0.45, sin(giro + i + k * 2.4))
					var de := topo - Vector3.UP * 0.14 * k * s
					folha(malha, de, de + fora * 0.55 * s, 0.03 * s, Color("8cb04e"))
		"algodao":
			Plantas.tubo(malha, [onde, onde + Vector3.UP * 0.95 * s], [0.025, 0.012], Color("7a5a44"))
			for i in 9:
				var fora := Vector3(cos(giro + i * 2.4), 0.35, sin(giro + i * 2.4))
				var de := onde + Vector3.UP * (0.25 + 0.075 * i) * s
				var ponta := de + fora * (0.4 - 0.02 * i) * s
				Plantas.tubo(malha, [de, ponta], [0.009, 0.005], Color("7a5a44"))
				folha(malha, ponta - fora * 0.08 * s, ponta + fora * 0.12 * s, 0.09 * s, Color("5f8a45"))
				if maduro:
					bola(malha, ponta + Vector3.UP * 0.01, 0.055, Color("faf7ee"))
