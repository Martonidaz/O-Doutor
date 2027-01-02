extends Node3D
# Planta a caatinga em volta das cidades. Cada espécie é desenhada muitas vezes de uma
# vez só (MultiMesh), em faixas de 60 metros: a placa pula as faixas fora da tela.

const Plantas = preload("res://vila/plantas.gd")
const Materiais = preload("res://vila/materiais.gd")
const Cidades = preload("res://regras/cidades.gd")
const Lugares = preload("res://regras/lugares.gd")

# Jurema, catingueira e marmeleiro são os mais comuns nos levantamentos da caatinga pernambucana.
# Palma e carnaúba não entram: a palma só virou ração de gado no século XX, e os carnaubais são de Ceará, Piauí e Rio Grande do Norte.
# Quantas em cada faixa, e a grossura do tronco que barra o caminho (0 deixa passar).
const ESPECIES := {
	"mandacaru": {"quantas": 6, "tronco": 0.3},
	"facheiro": {"quantas": 3, "tronco": 0.25},
	"xiquexique": {"quantas": 9, "tronco": 0.5},
	"coroa": {"quantas": 12, "tronco": 0.0},
	"macambira": {"quantas": 22, "tronco": 0.0},
	"catingueira": {"quantas": 22, "tronco": 0.12},
	"jurema": {"quantas": 26, "tronco": 0.12},
	"marmeleiro": {"quantas": 20, "tronco": 0.0},
	"barauna": {"quantas": 2, "tronco": 0.3},
	"umbuzeiro": {"quantas": 2, "tronco": 0.4},
	"juazeiro": {"quantas": 2, "tronco": 0.35},
	"ouricuri": {"quantas": 3, "tronco": 0.25},
	"coqueiro": {"quantas": 0, "tronco": 0.2},  # não é do sertão: vila/alem.gd planta na praia
}
const VERSOES := 3  # formas diferentes de cada espécie
const FAIXA := 60.0

var casca := Plantas.tinta(Color.WHITE, true)
var folha_que_cai := Plantas.tinta(Color.WHITE, true)
var folha_que_fica := Plantas.tinta(Color.WHITE, true)
var copas: Array[MultiMeshInstance3D] = []  # as que a seca esconde


# "sortear" devolve um ponto longe das ruas. Quem sabe onde ficam as ruas é o mapa.
func plantar(sortear: Callable, dado: RandomNumberGenerator) -> void:
	var troncos := StaticBody3D.new()
	add_child(troncos)
	var z := -44.0
	while z < Cidades.FIM_DO_MATO:
		for nome: String in ESPECIES:
			var lugares: Array[Transform3D] = []
			for i in ESPECIES[nome].quantas:
				var ponto: Vector3 = sortear.call(z, minf(z + FAIXA, Cidades.FIM_DO_MATO - 2))
				if ponto == Vector3.INF:
					continue
				var limpo := Lugares.na_lavoura(ponto)  # na roça do doutor já arrancaram o mato
				if limpo:
					ponto.y = -20.0
				lugares.append(Transform3D(Basis(Vector3.UP, dado.randf() * TAU).scaled(Vector3.ONE * dado.randf_range(0.8, 1.25)), ponto))
				if ESPECIES[nome].tronco > 0 and not limpo:
					barrar(troncos, ponto, ESPECIES[nome].tronco)
			for versao in VERSOES:
				var destas: Array[Transform3D] = []
				for i in range(versao, lugares.size(), VERSOES):
					destas.append(lugares[i])
				semear(nome, versao, destas)
		z += FAIXA


# Uma planta escolhida a dedo, fora do sorteio.
func plantar_uma(nome: String, ponto: Vector3, tamanho := 1.0) -> void:
	semear(nome, 0, [Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * tamanho), ponto)])


func semear(nome: String, versao: int, lugares: Array[Transform3D]) -> void:
	if lugares.is_empty():
		return
	var planta := Plantas.especie(nome, versao)
	var corpo := desenhar(planta.corpo, casca, lugares)
	if ESPECIES[nome].tronco == 0:  # rente ao chão, a sombra quase não aparece
		corpo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if planta.folhas:
		var copa := desenhar(planta.folhas, folha_que_fica if planta.sempre_verde else folha_que_cai, lugares)
		if not planta.sempre_verde:
			copas.append(copa)


func desenhar(malha: Mesh, material: Material, lugares: Array[Transform3D]) -> MultiMeshInstance3D:
	var varias := MultiMesh.new()
	varias.transform_format = MultiMesh.TRANSFORM_3D
	varias.mesh = malha
	varias.instance_count = lugares.size()
	for i in lugares.size():
		varias.set_instance_transform(i, lugares[i])
	var no := MultiMeshInstance3D.new()
	no.multimesh = varias
	no.material_override = material
	no.visibility_range_end = 110.0  # a névoa já esconde o que está mais longe
	add_child(no)
	return no


func barrar(troncos: StaticBody3D, ponto: Vector3, raio: float) -> void:
	var forma := CylinderShape3D.new()
	forma.radius = raio
	forma.height = 3.0
	var colisao := CollisionShape3D.new()
	colisao.shape = forma
	colisao.position = ponto + Vector3.UP * 1.5
	troncos.add_child(colisao)


# De 0 (seca) a 1 (depois da chuva). Abaixo de 0.3 as copas que caem somem.
func verdejar(quanto: float) -> void:
	for copa in copas:
		copa.visible = quanto >= 0.3
	folha_que_cai.albedo_color = Color(1.15, 0.85, 0.5).lerp(Color.WHITE, quanto)
	folha_que_fica.albedo_color = Color(0.95, 0.85, 0.65).lerp(Color.WHITE, quanto)
	# O capim volta primeiro, e o chão vai ganhando uma penugem verde.
	Materiais.planta(Color("b59a55")).albedo_color = Color("b59a55").lerp(Color("6f9440"), quanto)
	Materiais.areia().albedo_color = Color("a67c58").lerp(Color("7f8650"), quanto * 0.7)
	casca.albedo_color = Color(1.0, 0.93, 0.82).lerp(Color.WHITE, quanto)
