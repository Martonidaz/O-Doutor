extends RefCounted
# A linguagem do corpo de cada um: como fica parado, que cacoete tem, como mexe as mãos ao falar.
# Os gestos são escritos como lugares para a mão ("na cintura", "no queixo"), e a conta do cotovelo sai sozinha.
# Assim a mão do gordo pousa na cintura do gordo, e a do magro na do magro.

const Corpo = preload("res://vila/corpo.gd")

const BRACO := 0.29  # do ombro ao cotovelo, em metros do boneco comum
const ANTEBRACO := 0.285  # do cotovelo à palma da mão
const PARTES: Array[String] = ["%BracoE", "%BracoD", "%CotoveloE", "%CotoveloD", "%Pescoco"]
const FALAS: Array[String] = ["explica", "conta", "abre", "peito", "aponta", "corta", "sobe", "pesa", "nega"]


# A cinemática inversa de dois ossos. Ombro, cotovelo e mão formam um triângulo: dois lados são os ossos, e o
# terceiro é a distância até o alvo. A lei dos cossenos dá os ângulos; "polo" diz para que lado o cotovelo sai.
# Devolve o giro do ombro (três ângulos) e o do cotovelo (um), em radianos. Serve para o braço esquerdo.
static func alcancar(alvo: Vector3, polo: Vector3) -> Array:
	var longe := clampf(alvo.length(), 0.06, (BRACO + ANTEBRACO) * 0.995)
	var rumo := alvo.normalized()
	var fora := (polo - rumo * polo.dot(rumo)).normalized()
	var no_ombro := acos(clampf((BRACO * BRACO + longe * longe - ANTEBRACO * ANTEBRACO) / (2.0 * BRACO * longe), -1.0, 1.0))
	var no_cotovelo := acos(clampf((BRACO * BRACO + ANTEBRACO * ANTEBRACO - longe * longe) / (2.0 * BRACO * ANTEBRACO), -1.0, 1.0))
	var osso := rumo * cos(no_ombro) + fora * sin(no_ombro)
	var dobra := (rumo - osso * rumo.dot(osso)).normalized()
	return [Basis((-osso).cross(dobra), -osso, dobra).get_euler(), no_cotovelo - PI]


# O corpo desta pessoa, no que interessa às mãos: as medidas saem de vila/corpo.gd.
static func medidas(f: Dictionary) -> Dictionary:
	var cintura: Array = Corpo.anel(f, 0.08)
	var peito: Array = Corpo.anel(f, 0.32)
	var cabeca: float = f.get("cabeca", 1.0) * Corpo.proporcao + 0.24 * f.crianca
	return {"ombro": Vector3(Corpo.largura(f, 0.45) + 0.012, 0.52, 0), "lado": cintura[1], "frente": cintura[2] + cintura[3], "costas": cintura[2] - cintura[3],
		"peito": peito[2] + peito[3], "cabeca": cabeca}


# Onde vai a mão, e para onde aponta o cotovelo. Tudo a partir da cintura, com x para fora do corpo.
static func lugar(qual: String, c: Dictionary) -> Array:
	var h: float = c.cabeca
	match qual:
		"cintura": return [Vector3(c.lado + 0.025, 0.09, 0.03), Vector3(1, 0.1, -0.5)]
		"cinto": return [Vector3(c.lado * 0.62, 0.03, c.frente * 0.82 + 0.03), Vector3(1, 0, -0.5)]
		"cruzado_cima": return [Vector3(-0.13, 0.31, c.peito + 0.075), Vector3(0.8, -1, 0.1)]
		"cruzado_baixo": return [Vector3(-0.11, 0.25, c.peito + 0.05), Vector3(0.8, -1, 0.1)]
		"costas": return [Vector3(0.04, 0.02, -c.costas - 0.05), Vector3(1, 0.1, -0.3)]
		"juntas": return [Vector3(0.022, 0.08, maxf(c.frente, c.peito) + 0.05), Vector3(1, -0.2, -0.3)]
		"avental": return [Vector3(0.1, -0.02, c.frente + 0.05), Vector3(1, 0, -0.5)]
		"queixo": return [Vector3(-0.03, 0.62 + 0.0 * h, 0.17 * h + 0.02), Vector3(0.5, -1, 0.2)]
		"apoio": return [Vector3(-0.13, 0.24, c.peito + 0.06), Vector3(1, -0.6, 0)]
		"alto_da_cabeca": return [Vector3(0.1 * h, 0.62 + 0.33 * h, -0.04), Vector3(1, 0.2, 0.2)]
		"aba": return [Vector3(0.22 * h, 0.62 + 0.28 * h, 0.13 * h), Vector3(1, -0.4, 0)]
		"testa": return [Vector3(0.0, 0.62 + 0.25 * h, 0.19 * h), Vector3(1, -0.3, 0.2)]
		"barba": return [Vector3(0.01, 0.62 + 0.02 * h, 0.17 * h), Vector3(0.7, -1, 0)]
		"peito": return [Vector3(-0.05, 0.38, c.peito + 0.045), Vector3(1, -0.7, 0)]
		"ombro_de_la": return [Vector3(-c.ombro.x * 0.8, 0.48, 0.13), Vector3(0.6, -1, 0.3)]
		"ombro_de_ca": return [Vector3(c.ombro.x * 0.7, 0.47, 0.13), Vector3(1, -0.8, -0.3)]
		# Os da doença.
		"abraca": return [Vector3(-0.15, 0.36, c.peito + 0.05), Vector3(0.9, -1, 0.1)]
		"barriga": return [Vector3(0.0, 0.14, c.frente + 0.035), Vector3(1, -0.2, -0.3)]
		"barriga_alta": return [Vector3(0.01, 0.2, c.frente + 0.045), Vector3(1, -0.2, -0.3)]
		"por_baixo": return [Vector3(0.07, -0.01, c.frente * 0.9 + 0.03), Vector3(1, 0, -0.4)]
		"garganta": return [Vector3(0.0, 0.6, 0.12), Vector3(0.9, -1, 0.1)]
		"tempora": return [Vector3(0.17 * h, 0.62 + 0.22 * h, 0.06), Vector3(1, -0.3, 0.3)]
		"boca": return [Vector3(0.0, 0.62 + 0.09 * h, 0.2 * h), Vector3(0.9, -1, 0.1)]
		"olhos": return [Vector3(0.03, 0.62 + 0.19 * h, 0.19 * h), Vector3(1, -0.7, 0.1)]
		"ouvido": return [Vector3(0.2 * h, 0.62 + 0.16 * h, 0.02), Vector3(1, -0.5, 0.2)]
		"coxa": return [Vector3(0.1, -0.16, c.frente + 0.07), Vector3(0.8, 0.5, -0.5)]
		"cadeira": return [Vector3(0.1, 0.04, -c.costas - 0.03), Vector3(1, 0.2, -0.2)]
		"ferido": return [Vector3(0.02, 0.2, c.peito + 0.1), Vector3(1, -0.6, -0.2)]
		"segura": return [Vector3(-0.06, 0.22, c.peito + 0.14), Vector3(0.9, -0.8, -0.1)]
		"estendido": return [Vector3(0.12, 0.22, c.peito + 0.34), Vector3(0.6, -1, -0.1)]
		# Os da fala: a mão solta na frente do corpo.
		"explica": return [Vector3(0.16, 0.27, c.peito + 0.26), Vector3(0.7, -1, -0.3)]
		"conta": return [Vector3(0.06, 0.36, c.peito + 0.2), Vector3(0.8, -1, -0.2)]
		"abre": return [Vector3(0.42, 0.24, c.peito + 0.16), Vector3(0.2, -1, -0.4)]
		"aponta": return [Vector3(0.18, 0.42, c.peito + 0.38), Vector3(0.6, -1, 0)]
		"corta": return [Vector3(0.1, 0.16, c.peito + 0.25), Vector3(0.9, -0.7, -0.4)]
		"sobe": return [Vector3(0.28, 0.62, c.peito + 0.18), Vector3(0.7, -1, 0)]
		"pesa": return [Vector3(0.26, 0.14, c.peito + 0.22), Vector3(0.3, -1, -0.5)]
		"nega": return [Vector3(0.3, 0.4, c.peito + 0.2), Vector3(0.8, -0.8, -0.2)]
	return []


static func giros(qual: String, c: Dictionary, desvio := Vector3.ZERO) -> Array:
	var onde := lugar(qual, c)
	return alcancar(onde[0] + desvio - c.ombro, onde[1]) if onde else []


# As duas mãos de cada jeito de ficar parado: a esquerda e a direita. Vazio é o braço solto.
const PARADO := {
	"solto": ["", ""], "cintura": ["cintura", "cintura"], "um_cintura": ["cintura", ""], "cruzados": ["cruzado_cima", "cruzado_baixo"],
	"atras": ["costas", "costas"], "queixo": ["queixo", "apoio"], "cinto": ["cinto", "cinto"], "juntas": ["juntas", "juntas"], "avental": ["avental", "avental"]}

# As duas mãos de quem está doente. A chave é o campo "mao" de regras/quadro.gd.
const DOENTE := {
	"abraca": ["abraca", "abraca"], "barriga": ["barriga", "barriga_alta"], "peito": ["peito", ""], "apoia": ["por_baixo", "por_baixo"],
	"garganta": ["garganta", ""], "esconde": ["costas", "costas"], "cabeca": ["tempora", "tempora"], "testa": ["testa", ""],
	"segura": ["segura", "ferido"], "estende": ["", "estendido"],
	"coxas": ["coxa", "coxa"], "cadeiras": ["cadeira", "cadeira"]}
# O barulho de cada tique, para quem o tem.
const SONS := {"tossir": "tosse", "espirrar": "espirro", "solucar": "soluco", "gemer": "gemido", "colica": "gemido", "solucinho": "solucinho", "enjoo": "gemido",
	"levantar_o_pe": "gemido", "apertar_a_perna": "gemido", "esfregar_a_junta": "gemido"}


# --- A cada quadro -----------------------------------------------------------

# Só mexe no que está como deixou. Se uma cena, uma briga ou um serviço pegou o braço, ele é dela até o devolver.
static func e_meu(no: Node3D, meu: Vector3, andando: float) -> bool:
	var r := no.rotation
	if absf(r.y - meu.y) < 0.004 and absf(r.z - meu.z) < 0.004 and (absf(r.x - meu.x) < 0.004 or absf(r.x - andando) < 0.004):
		return true
	return absf(r.y) < 0.004 and absf(absf(r.z)) < 0.112 and absf(r.x - andando) < 0.004


static func viver(b: Node3D, delta: float) -> void:
	var t: Dictionary = b.feicoes.tracos
	var livre: bool = not b.posando and b.luta == 0 and b.agachado < 0.01
	var q: Dictionary = b.feicoes.get("quadro", {})
	b.sossego = move_toward(b.sossego, (1.0 - b.passo) if livre else 0.0, delta * 2.2)
	if b.sossego <= 0.0 and b.passo <= 0.0 and not b.mexi:
		return
	var s := smoothstep(0.0, 1.0, b.sossego)
	var p: float = b.passo if livre else 0.0
	b.mexi = s > 0.0 or p > 0.0
	var j: Dictionary = b.jeito
	var tempo: float = b.tempo + b.sorte * 3.0
	# O cacoete: de tantos em tantos segundos, por dois segundos e meio.
	var tique: String = q.get("tique", "")
	var vez := fmod(tempo, t.de_quanto if tique == "" else 4.0 + 0.25 * t.de_quanto)
	var c := sin(PI * clampf(vez / 2.6, 0.0, 1.0)) if vez < 2.6 else 0.0
	c = smoothstep(0.0, 0.75, c) * s
	var gesto: Dictionary = {}
	if c > 0:
		gesto = cacoete(b, t.cacoete, vez, c) if tique == "" else doer(b.medida, tique, vez)
		if tique != "" and not b.tiquei and vez > 0.25:
			soar(b, tique)
	b.tiquei = c > 0 and vez > 0.25
	b.sacode = gesto.get("tronco", Vector3.ZERO) * c
	var abertos: float = j.get("abertos", 0.105)
	for i in 2:
		var espelho := 1.0 if i == 0 else -1.0
		var ombro: Node3D = b.peca(&"BracoE" if i == 0 else &"BracoD")
		var cotovelo: Node3D = b.peca(&"CotoveloE" if i == 0 else &"CotoveloD")
		var andando: float = b.braco_e if i == 0 else b.braco_d
		var x := andando * (1.0 - float(j.get("um_lado", 0.0)) * espelho)
		var alvo := Vector3(x, 0, abertos * espelho)
		var dobra := -float(j.get("cotovelo", 0.0)) * p - 0.12 * s
		var ocupada: bool = i == 1 and (b.tem_maleta or b.feicoes.get("bengala", false)) or cotovelo.get_child_count() > (3 if i == 1 else 2)
		if ocupada:
			dobra = 0.0
		else:
			var descanso: Array = b.descanso[i]
			if descanso:
				alvo = alvo.lerp(descanso[0] * Vector3(1, espelho, espelho), s)
				dobra = lerpf(dobra, descanso[1], s)
			if gesto.has(i):
				alvo = alvo.lerp(gesto[i][0] * Vector3(1, espelho, espelho), c)
				dobra = lerpf(dobra, gesto[i][1], c)
		if not livre and s <= 0.0:
			alvo = Vector3(andando, 0, 0.105 * espelho)
			dobra = 0.0
		if e_meu(ombro, b.meus[i], andando):
			ombro.rotation = alvo
			b.meus[i] = alvo
		if absf(cotovelo.rotation.x - b.meus[i + 2].x) < 0.004 or absf(cotovelo.rotation.x) < 0.004:
			cotovelo.rotation.x = dobra
			b.meus[i + 2].x = dobra
	# A cabeça: acompanha o passo de um lado para o outro e, parada, olha em volta devagar.
	var pescoco: Node3D = b.peca(&"Pescoco")
	if pescoco.rotation.distance_to(b.meus[4]) < 0.004 or pescoco.rotation.length() < 0.004:
		var cabeca: Vector3 = gesto.get("cabeca", Vector3.ZERO) * c
		cabeca += Vector3(0.02 * sin(tempo * 0.5), 0.16 * sin(tempo * 0.23) * sin(tempo * 0.11 + 1.0), 0.05 * t.torto) * s * (1.0 - c)
		cabeca += Vector3(float(j.get("cabeca", 0.0)) * sin(b.fase * 2.0), 0, float(j.get("cabeca", 0.0)) * cos(b.fase)) * p
		pescoco.rotation = cabeca
		b.meus[4] = cabeca


# Um gesto que a pessoa nem percebe que faz. Devolve os giros de cada braço (0 e 1) e o da cabeça.
static func cacoete(b: Node3D, qual: String, vez: float, _c: float) -> Dictionary:
	var c: Dictionary = b.medida
	var vai := sin(vez * 11.0)
	match qual:
		"cocar_cabeca": return {0: giros("alto_da_cabeca", c, Vector3(0.02 * vai, 0, 0.02 * vai)), "cabeca": Vector3(0.14, 0, -0.14)}
		"ajeitar_chapeu": return {0: giros("aba", c, Vector3(0, 0.012 * vai, 0)), "cabeca": Vector3(0.12, 0, 0.05 * vai)}
		"enxugar_testa": return {0: giros("testa", c, Vector3(0.11 - 0.085 * vez, 0, 0)), "cabeca": Vector3(-0.1, 0, 0)}
		"cocar_barba": return {0: giros("barba", c, Vector3(0, 0.014 * vai, 0)), "cabeca": Vector3(-0.12, 0.1, 0)}
		"esfregar_maos": return {0: giros("juntas", c, Vector3(0, 0.1 + 0.025 * vai, 0.04)), 1: giros("juntas", c, Vector3(0, 0.1 - 0.025 * vai, 0.04)), "cabeca": Vector3(0.08, 0, 0)}
		"olhar_lados": return {"cabeca": Vector3(0, 0.75 * sin(vez * TAU / 2.6), 0)}
		"balancar_cabeca": return {"cabeca": Vector3(0.1, 0.22 * sin(vez * 8.0), 0)}
		"olhar_ceu": return {"cabeca": Vector3(-0.5, 0.25, 0)}
		"estalar_pescoco": return {"cabeca": Vector3(0, 0, 0.42 * sin(vez * TAU / 2.6))}
		"ombros": return {0: giros("pesa", c, Vector3(0.1, 0.02 * vai, 0)), 1: giros("pesa", c, Vector3(0.1, 0.02 * vai, 0)), "cabeca": Vector3(0, 0, 0.2)}
		"bater_pe":
			b.peca(&"PernaD").rotation.x = -0.1 * absf(sin(vez * 9.0)) * _c
			return {"cabeca": Vector3(0.06 * sin(vez * 18.0), 0, 0)}
		"benzer":  # em nome do Pai, do Filho, do Espírito Santo: a mão direita
			var onde: String = ["testa", "peito", "ombro_de_la", "ombro_de_ca"][clampi(int((vez - 0.35) / 0.5), 0, 3)]
			return {1: giros(onde, c), "cabeca": Vector3(0.22, 0, 0)}
	return {}


# O que a doença faz o corpo fazer, mesmo sem ele querer. "tronco" soma à inclinação das costas.
static func doer(c: Dictionary, qual: String, vez: float) -> Dictionary:
	match qual:
		"tossir":  # três tossidas, cada uma dobra o corpo
			var bate := pow(maxf(0.0, sin(vez * 9.0)), 3.0)
			return {0: giros("boca", c), "cabeca": Vector3(0.1 + 0.28 * bate, 0, 0), "tronco": Vector3(0.1 + 0.2 * bate, 0, 0)}
		"espirrar":  # enche o peito, para, e vai tudo de uma vez
			var t := clampf(vez / 1.5, 0.0, 1.0)
			var foi := smoothstep(1.5, 1.58, vez) * smoothstep(2.3, 1.8, vez)
			return {0: giros("boca", c, Vector3(0, 0.02, 0.03 * (1.0 - foi))), "cabeca": Vector3(-0.42 * t * (1.0 - foi) + 0.5 * foi, 0, 0), "tronco": Vector3(-0.1 * t * (1.0 - foi) + 0.34 * foi, 0, 0)}
		"calafrio":
			var bate := sin(vez * 46.0)
			return {0: giros("abraca", c), 1: giros("abraca", c, Vector3(0, -0.05, -0.02)), "cabeca": Vector3(0.2, 0.05 * bate, 0), "tronco": Vector3(0.14, 0.02 * bate, 0.022 * bate)}
		"colica":
			return {0: giros("barriga", c), 1: giros("barriga_alta", c), "cabeca": Vector3(0.32, 0, 0.05 * sin(vez * 7.0)), "tronco": Vector3(0.42, 0, 0)}
		"boca": return {0: giros("boca", c, Vector3(0.05, -0.02, -0.01)), "cabeca": Vector3(0.16, 0, 0.12)}
		"ofegar":
			var ar := sin(vez * 7.5)
			return {"cabeca": Vector3(-0.2 + 0.05 * ar, 0, 0), "tronco": Vector3(0.05 * ar, 0, 0)}
		"cambalear": return {"cabeca": Vector3(0.1, 0, -0.12 * sin(vez * 2.4)), "tronco": Vector3(0.06 * sin(vez * 1.7), 0, 0.16 * sin(vez * 2.4))}
		"desviar": return {"cabeca": Vector3(0.2, 0.95, 0), "tronco": Vector3(0.04, 0.25, 0)}
		"engolir": return {0: giros("garganta", c), "cabeca": Vector3(-0.3 + 0.35 * smoothstep(0.9, 1.5, vez), 0, 0)}
		"solucar":
			var bate := maxf(0.0, sin(vez * 13.0))
			return {0: giros("olhos", c), 1: giros("olhos", c), "cabeca": Vector3(0.36, 0, 0), "tronco": Vector3(0.14 - 0.06 * bate, 0, 0)}
		"sobressalto":
			var foi := smoothstep(0.2, 0.3, vez)
			return {0: giros("peito", c), "cabeca": Vector3(-0.1, 1.0 * foi * cos(maxf(0.0, vez - 1.2) * 4.0), 0), "tronco": Vector3(-0.12 * foi, 0.3 * foi, 0)}
		"bocejar": return {0: giros("boca", c, Vector3(0, 0, 0.03)), "cabeca": Vector3(-0.3, 0, 0.08), "tronco": Vector3(-0.08, 0, 0)}
		"escutar": return {0: giros("ouvido", c), "cabeca": Vector3(0.05, 0.5 * signf(sin(vez * 2.2)), 0.3)}
		"delirar": return {1: giros("aponta", c, Vector3(0.1 * sin(vez * 5.0), 0.05 * cos(vez * 4.0), 0)), "cabeca": Vector3(-0.15, 0.6 * sin(vez * 3.1), 0.1), "tronco": Vector3(0, 0.15 * sin(vez * 3.1), 0.06)}
		"solucinho":
			var bate := pow(maxf(0.0, sin(vez * 4.6)), 14.0)
			return {"cabeca": Vector3(0.1 - 0.3 * bate, 0, 0.1), "tronco": Vector3(-0.1 * bate, 0, 0.08 * sin(vez * 2.0))}
		"enjoo": return {0: giros("boca", c), 1: giros("barriga", c), "cabeca": Vector3(0.42, 0, 0), "tronco": Vector3(0.34 + 0.05 * sin(vez * 8.0), 0, 0)}
		"gemer": return {"cabeca": Vector3(-0.3, 0.14 * sin(vez * 6.0), 0.1), "tronco": Vector3(0.1, 0, 0)}
		"levantar_o_pe": return {"cabeca": Vector3(0.3, 0.12, 0), "tronco": Vector3(0.06, 0, 0.13 + 0.02 * sin(vez * 9.0))}
		"apertar_a_perna": return {0: giros("coxa", c, Vector3(0, -0.04, 0)), 1: giros("coxa", c, Vector3(0, -0.04, 0)), "cabeca": Vector3(0.3, 0, 0), "tronco": Vector3(0.4 + 0.03 * sin(vez * 5.0), 0, 0)}
		"esfregar_a_junta":
			var vai := 0.035 * sin(vez * 7.0)
			return {0: giros("segura", c, Vector3(0, vai, 0)), 1: giros("ferido", c), "cabeca": Vector3(0.3, 0.1, 0), "tronco": Vector3(0.05, 0, 0)}
		"soprar": return {1: giros("estendido", c, Vector3(-0.08, 0.14, -0.14)), "cabeca": Vector3(0.34, -0.12, 0), "tronco": Vector3(0.08, 0, 0)}
	return {}


# Só quem está perto se ouve, e a voz do barulho é a da pessoa: fina, grossa ou de criança.
static func soar(b: Node3D, tique: String) -> void:
	var som: Node = b.get_node_or_null("/root/Som")
	if not SONS.has(tique) or som == null or not b.is_inside_tree():
		return
	var camera: Camera3D = b.get_viewport().get_camera_3d()
	if camera and camera.global_position.distance_to(b.global_position) < 12.0:
		som.tocar(SONS[tique], b, (1.22 if b.usa_saia else 1.0) * (1.0 + 0.12 * b.feicoes.tracos.mandibula * -1.0), -6.0)


# --- Falar -------------------------------------------------------------------

# Os três gestos que esta pessoa repete quando conversa, e a mão que ela usa. Saem dos traços dela.
static func da_fala(t: Dictionary) -> Array[String]:
	var lista: Array[String] = []
	var de := int(absf(t.boca_larga * 7919.0))
	for i in 3:
		lista.append(FALAS[(de + i * (1 + int(absf(t.sorriso * 97.0)) % 4)) % FALAS.size()])
	return lista


# A animação de quem fala, que se repete até alguém mandar calar.
static func falar(b: Node3D, gesto: Tween) -> void:
	var t: Dictionary = b.feicoes.tracos
	var grande: float = t.fala[0]
	var passo: float = 0.42 / float(t.fala[1])
	var canhoto: bool = t.luta.canhoto or b.tem_maleta or b.feicoes.get("bengala", false)
	var lado := "E" if canhoto or t.torto > 0 else "D"
	var espelho := 1.0 if lado == "E" else -1.0
	var ombro: Node3D = b.peca("Braco" + lado)
	var cotovelo: Node3D = b.peca("Cotovelo" + lado)
	var pescoco: Node3D = b.peca(&"Pescoco")
	for qual in da_fala(t):
		for volta in 2:
			var desvio := Vector3(0.05, 0.05 if volta else -0.03, 0.02) * grande
			var alvo := giros(qual, b.medida, desvio)
			gesto.tween_property(ombro, "rotation", alvo[0] * Vector3(1, espelho, espelho), passo)
			gesto.parallel().tween_property(cotovelo, "rotation:x", alvo[1], passo)
			# Uns acenam com a cabeça, outros a balançam, outros a deixam de lado.
			var cabeca := Vector3(0.14 * (1 if volta else -0.5), 0.1 * t.sorriso * (1 if volta else -1), 0.09 * t.torto) * grande
			if qual == "nega":
				cabeca = Vector3(0, 0.22 * (1 if volta else -1), 0) * grande
			gesto.parallel().tween_property(pescoco, "rotation", cabeca, passo * 0.8)
		gesto.tween_interval(0.25 + 0.5 * absf(t.labios))
	gesto.tween_property(ombro, "rotation_degrees", Vector3(0, 0, 6 * espelho), 0.5)
	gesto.parallel().tween_property(cotovelo, "rotation:x", 0.0, 0.5)
	gesto.parallel().tween_property(pescoco, "rotation", Vector3.ZERO, 0.4)
	gesto.tween_interval(0.5)
