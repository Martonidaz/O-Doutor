extends RefCounted
# Quem é quem: devolve a aparência de cada pessoa. Quem tem nome tem ficha em textos/aparencias.json.
# Quem só passa na rua é sorteado, sempre do mesmo jeito: o vizinho de ontem é o vizinho de hoje.

const Tracos = preload("res://vila/tracos.gd")
const ARQUIVO := "res://textos/aparencias.json"
const CORES := ["cor_roupa", "cor_calca", "cor_pele", "cor_chapeu"]
const INTERRUPTORES := ["usa_chapeu", "usa_saia", "usa_veu", "cangaco", "tem_maleta", "tem_febre"]

# Dez tons de pele, do mais claro ao mais escuro. Entre um e outro, o sorteio faz os do meio.
const PELES: Array[String] = ["e9c6ab", "dfb594", "d2a07b", "c8926b", "b27a54", "986143", "7d4d34", "633a27", "4b2b1e", "35201a"]
# A ordem em que os tons são distribuídos. É um baralho: só repete depois que os dez saíram.
const BARALHO: Array[int] = [6, 2, 8, 4, 0, 9, 5, 3, 7, 1]
const PRETOS: Array[String] = ["120d0c", "1b1411", "241813"]
const CASTANHOS: Array[String] = ["3a2417", "4d3020", "5e3c26"]
const CLAROS: Array[String] = ["8a6236", "a8834e", "8c4322", "a3552b"]  # louros e ruivos
const GRISALHOS: Array[String] = ["6a625c", "8d8680", "c9c4bc", "e4e0d8"]
# Pano de 1878, no sertão: o algodão da terra, cru ou lavado, e o que se tingia com anil, casca de pau, urucum e barro.
# Sol e barrela desbotam tudo, e por isso não há cor viva em roupa de trabalho.
const PANOS: Array[String] = ["d9cfb8", "c9bb9c", "6b7a8c", "8a6650", "b8a888", "7d6a4a", "4f6074", "93805f", "9c5a48", "a8865c", "e0d6bf", "7a5a5c", "66705c", "8d99a2"]
const CALCAS: Array[String] = ["3a3128", "4a3b2a", "5a4a38", "6d5a43", "2f3440", "8a7a62"]
const CHAPEUS := {"palha": "cdb06e", "couro": "7a4c2a", "feltro": "4a3626", "gorro": "6a4a3a", "coco": "2c2624"}

static var fichas := {}
static var mudancas := {}  # o que o tempo fez com cada um, em regras/vida.gd: o nome e o que somar à ficha


static func ler() -> Dictionary:
	if fichas.is_empty():
		fichas = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO))
	return fichas


# "Cravina, a cozinheira" e "Cravina" são a mesma pessoa.
static func chave(nome: String) -> String:
	if ler().pessoas.has(nome):
		return nome
	var limpo := nome.get_slice(",", 0).strip_edges()
	return ler().apelidos.get(nome, ler().apelidos.get(limpo, limpo))


static func tem(nome: String) -> bool:
	return ler().pessoas.has(chave(nome))


# Veste o boneco conforme quem ele é: alguém com ficha, o parente de um paciente, ou um papel com uniforme.
# "por_cima" é a roupa que a cena pede, e vale mais que a da ficha. "semente" separa dois soldados iguais.
static func vestir(boneco: Node3D, nome: String, por_cima := {}, semente := 0) -> void:
	var do_paciente := nome.trim_prefix("parente de ")
	boneco.set_meta("pessoa", chave(nome).get_slice(",", 0))  # "Inácia, moça" é Inácia
	if tem(nome):
		var ficha := envelhecer(ler().pessoas[chave(nome)], mudancas.get(chave(nome), {}))
		por(boneco, ficha.merged({"tracos": Tracos.de_nome(chave(nome), ler().pessoas[chave(nome)])}), por_cima)
	elif nome != do_paciente and ler().parentes.has(do_paciente):
		por(boneco, parente(do_paciente), por_cima)
	elif ler().papeis.has(nome):
		por(boneco, uniforme(ler().papeis[nome], semente, por_cima))
	else:
		por(boneco, sortear(semente + hash(nome), 0, por_cima))


# A ficha é a pessoa em 1878. Aqui entram os anos, o peso, a gravidez e o luto.
static func envelhecer(ficha: Dictionary, mudou: Dictionary) -> Dictionary:
	if mudou.is_empty():
		return ficha
	var agora := ficha.duplicate()
	agora.porte = clampf(ficha.get("porte", 1.0) + mudou.porte, 0.72, 1.5)
	agora.barriga = ficha.get("barriga", 0.0) + mudou.barriga
	agora.altura = ficha.get("altura", 1.65) + mudou.altura
	agora.postura = minf(ficha.get("postura", 0.0) + mudou.postura, 0.35)
	agora.rugas = ficha.get("rugas", false) or mudou.rugas
	if ficha.has("cor_cabelo"):
		agora.cor_cabelo = Color(ficha.cor_cabelo).lerp(Color("e4e0d8"), mudou.branco).to_html(false)
	if mudou.luto:
		agora.cor_roupa = "24222a"
		if agora.get("usa_saia", false):
			agora.cor_calca = "24222a"
	return agora


# O corpo é sorteado, e a roupa é a do papel: todo soldado usa farda, mas nenhum é igual ao outro.
# O que a cena pede entra antes do sorteio: se ela pede saia, o rosto e o cabelo são de mulher.
static func uniforme(papel: String, semente: int, por_cima := {}) -> Dictionary:
	return sortear(semente, 0, ler().uniformes[papel].merged(por_cima, true))


# Irmão, filho e neto têm um tom de pele perto do tom do paciente. Marido e patrão, não.
static func parente(de_quem: String) -> Dictionary:
	var fixo: Dictionary = ler().parentes[de_quem].duplicate()
	var semente := hash(de_quem)
	if fixo.has("sangue"):
		var paciente: Dictionary = ler().pessoas[chave(de_quem)]
		var pele := Color(paciente.cor_pele)
		fixo.cor_pele = (pele.lightened(0.07) if semente % 2 else pele.darkened(0.1)).to_html(false)
		fixo.erase("sangue")
	return sortear(semente, 0, fixo)


# Na história, a mesma pessoa aparece em idades diferentes: "Ismael" é menino em 1878 e moço em 1885.
static func na_cena(cena: String, nome: String) -> String:
	return ler().por_cena.get(cena, {}).get(nome, nome)


static func por(boneco: Node3D, ficha: Dictionary, por_cima := {}) -> void:
	var tudo := ficha.duplicate()
	tudo.merge(por_cima, true)
	var feicoes := {}
	for campo: String in tudo:
		if campo in CORES:
			boneco.set(campo, Color(tudo[campo]))
		elif campo in INTERRUPTORES:
			boneco.set(campo, tudo[campo])
		else:
			feicoes[campo] = tudo[campo]
	boneco.feicoes = feicoes


# A mesma pessoa em outro boneco: quem mora na rua e também aparece dentro de casa.
static func copiar(de_quem: Node3D, para: Node3D) -> void:
	for campo: String in CORES + ["usa_chapeu", "usa_saia", "usa_veu", "cangaco"]:
		para.set(campo, de_quem.get(campo))
	para.feicoes = de_quem.feicoes
	para.set_meta("pessoa", de_quem.get_meta("pessoa", ""))


# --- Quem não tem nome -------------------------------------------------------

# A mesma semente dá sempre a mesma pessoa. O corpo depende só dela; a roupa muda com o dia.
static func sortear(semente: int, dia := 0, fixo := {}) -> Dictionary:
	var dado := RandomNumberGenerator.new()
	dado.seed = hash("corpo %d" % semente)
	var dela: bool = fixo.get("usa_saia", dado.randf() < 0.48)
	var idade: String = fixo.get("idade", peso(dado, {"jovem": 0.35, "adulto": 0.42, "velho": 0.23}))
	# Quem passa da ponta volta para dentro (-0,2 vira 0,2 e 9,2 vira 8,8). Cortar daria o mesmo tom a muita gente.
	var tom := 9.0 - absf(9.0 - absf(BARALHO[posmod(semente, BARALHO.size())] + dado.randf_range(-0.45, 0.45)))
	var f := {
		"usa_saia": dela,
		"cor_pele": tom_de_pele(tom).to_html(false),
		# A altura segue a curva do sino: a maioria perto da média, poucos muito altos ou baixos.
		"altura": clampf(dado.randfn(1.56, 0.06) if dela else dado.randfn(1.67, 0.07), 1.40, 1.90),
		"porte": clampf(dado.randfn(1.02, 0.15), 0.76, 1.45),
		"ombros": clampf(dado.randfn(1.0, 0.06), 0.86, 1.14),
		"rosto": clampf(dado.randfn(1.0, 0.045), 0.9, 1.1),
		"comprido": clampf(dado.randfn(1.0, 0.035), 0.93, 1.08),
		"nariz": clampf(dado.randfn(1.0, 0.2), 0.65, 1.5),
		"queixo": clampf(dado.randfn(0.9 if dela else 1.0, 0.06), 0.8, 1.15),
		"palpebra": dado.randf_range(0.1, 0.8),
		"cenho": dado.randf_range(-0.8, 0.8),
	}
	if f.porte > 1.12:
		f.barriga = dado.randf_range(0.03, 0.1)
	pelos(dado, f, tom, idade, dela)
	f.andar = andar_de(dado, idade, dela, f.porte)
	if idade == "velho":
		f.altura -= 0.04  # a coluna encolhe com os anos
		f.rugas = true
		f.postura = dado.randf_range(0.04, 0.2)
		f.bengala = f.andar == "manco" or f.andar == "arrastado" and dado.randf() < 0.5
	dado.seed = hash("roupa %d %d" % [semente, dia])
	roupas(dado, f, idade, dela)
	f.merge(fixo, true)
	f.erase("idade")
	f.tracos = Tracos.sortear(semente, f)
	return f


# Um tom entre dois da lista: 2,3 é o tom 2 com 30% do tom 3.
static func tom_de_pele(tom: float) -> Color:
	var de := floori(tom)
	return Color(PELES[de]).lerp(Color(PELES[mini(de + 1, PELES.size() - 1)]), tom - de)


# Escolhe uma chave do dicionário, com a chance que está ao lado dela.
static func peso(dado: RandomNumberGenerator, chances: Dictionary) -> String:
	var bola: float = dado.randf() * chances.values().reduce(func(a: float, b: float) -> float: return a + b, 0.0)
	for nome: String in chances:
		bola -= chances[nome]
		if bola <= 0:
			return nome
	return chances.keys()[-1]


static func de(dado: RandomNumberGenerator, lista: Array) -> Variant:
	return lista[dado.randi() % lista.size()]


# Cabelo, barba e olhos. As chances dependem do tom da pele e da idade, mas nenhuma é zero.
static func pelos(dado: RandomNumberGenerator, f: Dictionary, tom: float, idade: String, dela: bool) -> void:
	var claro := clampf(1.0 - tom / 5.0, 0.0, 1.0)  # 1 no tom mais claro, 0 do meio em diante
	var cor := peso(dado, {"preto": 0.6 - 0.35 * claro, "castanho": 0.32, "claro": 0.04 + 0.5 * claro})
	f.cor_cabelo = de(dado, {"preto": PRETOS, "castanho": CASTANHOS, "claro": CLAROS}[cor])
	f.olhos = de(dado, ["2a1a12", "3a2415", "5a3a1e"]) if dado.randf() > 0.06 + 0.5 * claro else de(dado, ["4f7a8c", "5f7a4a", "7a6a3a"])
	if idade == "velho":
		f.cor_cabelo = de(dado, GRISALHOS)
	var crespo := clampf((tom - 2.0) / 6.0, 0.08, 0.85)
	if dela:
		f.cabelo = peso(dado, {"crespo": crespo, "trancas": 0.25, "nago": crespo * 0.5, "cacheado": 0.35, "liso": 0.6 - 0.5 * crespo, "ondulado": 0.4, "coque": 0.45, "coque_alto": 0.2, "rabo": 0.2, "tranca": 0.25})
		f.comprimento = dado.randf_range(0.08, 0.34)
		f.brincos = dado.randf() < 0.4
	else:
		f.cabelo = peso(dado, {"crespo": crespo, "curto": 0.6, "raspado": 0.2, "cacheado": 0.25, "topete": 0.15, "calvo": 0.6 if idade == "velho" else 0.05, "careca": 0.12})
		f.barba = peso(dado, {"limpa": 0.6 if idade == "jovem" else 0.3, "por_fazer": 0.3, "bigode": 0.3, "cavanhaque": 0.12, "bigodao": 0.1, "cheia": 0.2, "costeletas": 0.08, "comprida": 0.15 if idade == "velho" else 0.02})
	f.volume = dado.randf_range(0.5, 1.3)
	f.sardas = claro > 0.4 and dado.randf() < 0.5
	if dado.randf() < 0.06:
		f.cicatriz = de(dado, [-1.0, 1.0])


static func andar_de(dado: RandomNumberGenerator, idade: String, dela: bool, porte: float) -> String:
	if idade == "velho":
		return peso(dado, {"arrastado": 0.4, "manco": 0.25, "miudo": 0.3, "comum": 0.2})
	if porte > 1.2:
		return "pesado"
	if dela:
		return peso(dado, {"leve": 0.4, "miudo": 0.2, "apressado": 0.2, "firme": 0.1, "comum": 0.2})
	return peso(dado, {"comum": 0.25, "firme": 0.15, "gingado": 0.2, "vaqueiro": 0.2, "apressado": 0.15, "saltitante": 0.08, "manco": 0.06, "bebado": 0.03})


static func roupas(dado: RandomNumberGenerator, f: Dictionary, idade: String, dela: bool) -> void:
	f.cor_roupa = de(dado, PANOS)
	f.cor2 = de(dado, PANOS)
	f.cor3 = de(dado, PANOS)
	f.estampa = peso(dado, {"lisa": 0.72, "listras": 0.18, "xadrez": 0.08, "barras": 0.02})  # o listrado é o algodão riscado
	f.pe = peso(dado, {"alpercata": 0.5, "descalco": 0.4, "sapato": 0.1, "bota": 0.0 if dela else 0.12})
	f.manga = peso(dado, {"comprida": 0.4, "arregacada": 0.35, "curta": 0.2, "bufante": 0.25 if dela else 0.0})
	if dela:
		f.cor_calca = f.cor_roupa
		f.usa_chapeu = dado.randf() < 0.12
		f.chapeu = "palha"
		f.cor_chapeu = CHAPEUS.palha
		f.roda = dado.randf_range(0.8, 1.15)
		f.barrado = dado.randf() < 0.35
		f.pecas = [peso(dado, {"avental": 0.35, "xale": 0.3 if idade == "velho" else 0.12, "babado": 0.2, "colar": 0.25, "rosario": 0.15, "lisa": 0.2})]
		if not f.usa_chapeu and dado.randf() < (0.55 if idade == "velho" else 0.25):
			f.lenco = de(dado, PANOS)
	else:
		f.cor_calca = de(dado, CALCAS)
		f.usa_chapeu = dado.randf() < 0.65
		f.chapeu = peso(dado, {"palha": 0.48, "couro": 0.36, "feltro": 0.12, "gorro": 0.04})
		f.cor_chapeu = CHAPEUS[f.chapeu]
		f.calca = peso(dado, {"comprida": 0.65, "arregacada": 0.35})
		f.pecas = ["camisa"]
		f.pecas.append(peso(dado, {"suspensorio": 0.15, "colete": 0.07, "lenco": 0.15, "bornal": 0.25, "cinta": 0.12, "gibao": 0.18, "lisa": 0.4}))
		if "gibao" in f.pecas or "bornal" in f.pecas:
			f.cor2 = "7a5230"
