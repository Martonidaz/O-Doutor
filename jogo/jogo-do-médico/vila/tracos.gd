extends RefCounted
# O que faz cada pessoa ser uma só: uns quarenta números e um punhado de palavras.
# A ficha (textos/aparencias.json) diz como alguém é "por alto": altura, roupa, cabelo, o nome do andar.
# Aqui entra o resto: o formato do queixo, o nariz torto, a cicatriz, a marca do chapéu na testa, como balança
# o braço, como fica parado, que cacoete tem e como briga. A mesma semente dá sempre a mesma pessoa.
#
# Por que duas pessoas não saem iguais: são 53 números sorteados de modo igual entre -1 e 1. Num só número, dois
# estranhos ficam a 0,67 um do outro em média. A distância de verdade junta os 53 (Pitágoras, com 53 lados), e
# testes/testar_gente.gd mede a menor distância entre todos os pares para provar que ninguém ficou perto demais.

const ARQUIVO := "res://textos/tracos.json"

# No rosto: 0 é o rosto médio, e -1 e 1 são as pontas. Quem dá forma a eles é vila/rosto.gd.
const ROSTO: Array[String] = ["testa", "testa_frente", "macas", "mandibula", "queixo_largo", "queixo_frente", "papada",
	"arco", "olho_fundo", "olho_longe", "olho_alto", "olho_tamanho", "olho_canto", "olheira", "sobrancelha_grossa",
	"sobrancelha_alta", "sobrancelha_arco", "nariz_ponte", "nariz_frente", "nariz_ponta", "nariz_dorso", "nariz_torto",
	"nariz_asas", "boca_larga", "boca_alta", "labios", "sorriso", "bochecha", "covinha", "torto", "orelha", "cabelo_alto"]
# No corpo. Quem dá forma a eles é vila/corpo.gd.
const CORPO: Array[String] = ["altura", "peso", "largo", "pescoco", "ombro_caido", "peito", "quadril", "bracos", "pernas", "pele", "pele_quente"]
# No jeito de andar: veja pessoal(), em regras/passada.gd.
const ANDAR: Array[String] = ["abre", "balanca", "ginga", "torce", "inclina", "cabeca", "abertos", "cotovelo", "um_lado", "pontas"]

const MARCAS: Array[String] = ["corte_face", "corte_sobrancelha", "corte_labio", "corte_queixo", "corte_testa", "corte_nariz", "pinta", "verruga", "bexigas", "manchas", "queimadura", "vitiligo", "melasma", "nascenca", "olho_branco"]
const REPOUSOS: Array[String] = ["solto", "cintura", "um_cintura", "cruzados", "atras", "queixo", "cinto", "juntas", "avental"]
const CACOETES: Array[String] = ["cocar_cabeca", "ajeitar_chapeu", "enxugar_testa", "olhar_lados", "balancar_cabeca", "cocar_barba", "esfregar_maos", "olhar_ceu", "bater_pe", "estalar_pescoco", "ombros", "benzer"]
const LUTAS: Array[String] = ["murro", "touro", "galo", "gato", "capoeira", "encolhido", "faca", "bengala", "matuto", "manso", "moleque"]

static var fixos := {}
static var prontos := {}


static func ler() -> Dictionary:
	if fixos.is_empty():
		fixos = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO))
	return fixos


# Os traços de quem tem nome. A idade não muda o rosto: "Ismael, menino" e "Ismael" têm a mesma semente.
static func de_nome(nome: String, ficha: Dictionary) -> Dictionary:
	var guardado: String = nome + str(ficha.get("rugas", false))
	if not prontos.has(guardado):
		prontos[guardado] = sortear(nome.get_slice(",", 0), ficha, ler().get(nome, {}))
	return prontos[guardado]


# "fixo" é o que a história já decidiu sobre a pessoa. O que ela não disse, o dado diz.
static func sortear(semente: Variant, ficha: Dictionary, fixo := {}) -> Dictionary:
	var dado := RandomNumberGenerator.new()
	dado.seed = hash("tracos %s" % semente)
	var t := {}
	for campo in ROSTO + CORPO:
		t[campo] = snappedf(dado.randf_range(-1.0, 1.0), 0.001)
	var andar := {}
	for campo in ANDAR:
		andar[campo] = snappedf(dado.randf_range(-1.0, 1.0), 0.001)
	t.andar = andar
	# No sertão quase todo mundo trabalha no sol, e quem usa chapéu o usa por isso.
	t.sol = fixo.get("sol", snappedf(clampf(dado.randfn(0.62, 0.24), 0.05, 1.0), 0.001))
	var velho: bool = ficha.get("rugas", false)
	var dela: bool = ficha.get("usa_saia", false)
	var marcas: Array = fixo.get("marcas", sortear_marcas(dado, velho, dela))
	t.marcas = marcas.map(func(marca: String) -> Array:
		return [marca.get_slice(" ", 0), 1.0 if marca.ends_with("esquerda") else -1.0, snappedf(dado.randf_range(-1.0, 1.0), 0.001), snappedf(dado.randf_range(-1.0, 1.0), 0.001)])
	t.repouso = fixo.get("repouso", escolher(dado, REPOUSOS, ["avental"] if not dela else ["cinto"]))
	t.cacoete = fixo.get("cacoete", escolher(dado, CACOETES, (["cocar_barba"] if dela else []) + ([] if ficha.get("usa_chapeu", false) else ["ajeitar_chapeu"])))
	t.de_quanto = snappedf(dado.randf_range(7.0, 19.0), 0.01)  # segundos entre um cacoete e outro
	t.fala = [snappedf(dado.randf_range(0.65, 1.35), 0.001), snappedf(dado.randf_range(0.75, 1.3), 0.001)]  # o tamanho e a pressa do gesto
	t.luta = {
		"estilo": fixo.get("luta", "bengala" if velho and dado.randf() < 0.5 else escolher(dado, LUTAS, ["bengala", "moleque"] if ficha.get("altura", 1.6) > 1.45 else ["bengala", "touro"])),
		"canhoto": fixo.get("canhoto", dado.randf() < 0.1),  # uma pessoa em cada dez
		"gira": snappedf(dado.randf_range(-9.0, 9.0), 0.01), "sobe": snappedf(dado.randf_range(-13.0, 13.0), 0.01),
		"dobra": snappedf(dado.randf_range(-14.0, 14.0), 0.01), "abre": snappedf(dado.randf_range(-8.0, 8.0), 0.01),
		"curva": snappedf(dado.randf_range(-0.09, 0.09), 0.001), "agacha": snappedf(dado.randf_range(0.0, 0.14), 0.001),
		"balanca": snappedf(dado.randf_range(0.4, 1.6), 0.001), "ritmo": snappedf(dado.randf_range(0.7, 1.5), 0.001)}
	return t


static func sortear_marcas(dado: RandomNumberGenerator, velho: bool, dela: bool) -> Array:
	var lista: Array = []
	# A chance de cada uma. A bexiga (varíola) ainda corria solta: a de 1878 matou milhares de retirantes.
	var chances := {"pinta": 0.5, "verruga": 0.12, "bexigas": 0.14, "manchas": 0.6 if velho else 0.0, "queimadura": 0.04, "vitiligo": 0.03,
		"melasma": 0.18 if dela else 0.0, "nascenca": 0.03, "olho_branco": 0.1 if velho else 0.015, "corte_face": 0.03 if dela else 0.1,
		"corte_sobrancelha": 0.05 if dela else 0.13, "corte_labio": 0.06, "corte_queixo": 0.08, "corte_testa": 0.08, "corte_nariz": 0.05}
	for qual: String in chances:
		var bola := dado.randf()
		var lado := " esquerda" if dado.randf() < 0.5 else " direita"
		if bola < chances[qual] and lista.size() < 3:
			lista.append(qual + lado)
	return lista


static func escolher(dado: RandomNumberGenerator, lista: Array[String], menos: Array) -> String:
	var qual := lista[dado.randi() % lista.size()]
	while qual in menos:
		qual = lista[dado.randi() % lista.size()]
	return qual


# Os números de uma pessoa, em fila: é com eles que o teste mede a distância entre duas.
static func em_fila(t: Dictionary) -> PackedFloat64Array:
	var fila := PackedFloat64Array()
	for campo in ROSTO + CORPO:
		fila.append(t[campo])
	for campo in ANDAR:
		fila.append(t.andar[campo])
	return fila
