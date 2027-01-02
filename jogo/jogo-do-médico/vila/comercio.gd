extends Node3D
# Constrói as lojas de regras/comercio.gd, põe os donos na porta e abre o painel de compras.
# A venda de Nicolau, o mascate, continua em vila.gd.

const Comercio = preload("res://regras/comercio.gd")
const GuardaRoupa = preload("res://regras/guarda_roupa.gd")
const Fogo = preload("res://regras/fogo.gd")
const Pessoa = preload("res://vila/pessoa.tscn")
const Aparencia = preload("res://vila/aparencia.gd")
const Materiais = preload("res://vila/materiais.gd")
const LUGAR_DO_DONO := Vector3(0.95, 0, 1.75)  # do lado do balcão, para dar para chegar perto

# O que se vê na prateleira: a forma, a cor e o tamanho de cada mercadoria.
const NA_PRATELEIRA := {
	"cuscuz": ["cone", "e8c45a", 0.2], "carne_de_sol": ["caixa", "7a3428", 0.26], "rapadura": ["caixa", "8a5a2a", 0.18],
	"cafe": ["tubo", "3a2a22", 0.2], "cajuina": ["garrafa", "e0a03a", 0.3], "caju": ["bola", "e0662a", 0.16],
	"melancia": ["bola", "3f7a3a", 0.32], "queijo": ["tubo", "f0e2b0", 0.18], "mel": ["garrafa", "c07a1a", 0.26],
	"peixe": ["bola", "9ab0b8", 0.24], "ervas": ["cone", "5f8a45", 0.26], "dose": ["garrafa", "7fb0a8", 0.24],
	"unguento": ["tubo", "d8d0b8", 0.14], "almofariz": ["tubo", "4a4a50", 0.24], "balanca": ["caixa", "b0903a", 0.24],
	"caderneta": ["caixa", "7a2a26", 0.2], "termometro": ["garrafa", "d8e4e4", 0.3], "guia_de_plantas": ["livro", "4f7a45", 0.3],
	"manual_de_quimica": ["livro", "3f5f8a", 0.3], "livro_de_retorica": ["livro", "8a3a4a", 0.3], "livro_de_xadrez": ["livro", "2f2a28", 0.3],
	"cartilhas": ["livro", "e3b23c", 0.24], "rede": ["rolo", "e8d8c0", 0.4], "botas": ["bota", "6b4326", 0.34],
	"sela": ["rolo", "7a4a28", 0.44], "alforje": ["caixa", "8a5a34", 0.32], "relogio": ["bola", "e3c069", 0.13],
	"alianca": ["tubo", "e3c069", 0.08], "baralho_marcado": ["caixa", "a3271b", 0.12], "camisa_xadrez": ["caixa", "b5382c", 0.3],
	"gravata": ["rolo", "2f6f5a", 0.2], "cartola": ["cartola", "18161a", 0.28], "agasalhos": ["caixa", "8a8f9a", 0.34],
	"enxada": ["cabo", "8a643f", 1.1],
	"lupa": ["bola", "c8d8dc", 0.14], "martelo_de_reflexo": ["cabo", "3a3a40", 0.3], "pincas": ["rolo", "b8bcc4", 0.18],
	"lampiao_de_exame": ["garrafa", "f0d890", 0.3], "microscopio": ["garrafa", "b08a3a", 0.36],
	"aguardente": ["garrafa", "e8e4d0", 0.34], "acucar": ["cone", "a87a48", 0.28], "fruta": ["bola", "c8a838", 0.22], "sebo": ["tubo", "ece4cc", 0.2],
	"colete": ["caixa", "4a5a7a", 0.28], "panama": ["cartola", "e8dcb8", 0.26], "boina": ["bola", "4a4a44", 0.24],
	"flor": ["bola", "e8e0f0", 0.14], "lenco_de_chita": ["rolo", "d0486a", 0.22], "poncho": ["caixa", "9a3a2a", 0.34],
	"gibao_de_veado": ["caixa", "a8743f", 0.34], "chapeu_de_couro": ["cartola", "9a6a3a", 0.26], "dente_no_cordao": ["cone", "efe6cf", 0.12],
	"monoculo": ["bola", "d8c070", 0.1], "fraque": ["caixa", "1c1b20", 0.34],
	# Estas não se vendem: são só para se ver onde não há mercadoria.
	"cadeira": ["caixa", "8a5a34", 0.4], "caixa": ["caixa", "a9764a", 0.3], "banco": ["caixa", "6b4326", 0.44], "cabide": ["cabo", "9a7248", 0.5],
	"papelada": ["caixa", "efe6cf", 0.28], "livro_caixa": ["livro", "6a2a2a", 0.36], "carimbo": ["tubo", "5a3a24", 0.16], "saca": ["bola", "c8b088", 0.42],
}

var vila: Node3D
var mapa: Node3D
var textos: Dictionary
var donos := {}  # a loja e quem atende nela
var fala := {}  # o que o dono está dizendo no painel, por loja


func comecar(dona: Node3D) -> void:
	vila = dona
	mapa = vila.get_node("Mapa")
	textos = JSON.parse_string(FileAccess.get_file_as_string("res://textos/comercio.json"))
	for id: String in Fogo.ler().lojas:
		textos.lojas[id].dono = Fogo.nome_de(Partida, "loja:" + id)  # quem morreu no fogo deixou o balcão para outro
	for id: String in Comercio.LOJAS:
		if Comercio.LOJAS[id].has("onde") and Comercio.existe(id):
			erguer(id)
	recolher()


# --- As casas do comércio ----------------------------------------------------

func erguer(id: String) -> void:
	var loja: Dictionary = Comercio.LOJAS[id]
	var lugar := Node3D.new()
	lugar.name = id
	lugar.position = loja.onde
	lugar.rotation.y = loja.giro * PI / 2
	add_child(lugar)
	if loja.get("barraca", false):
		# A barraca já existe na feira: faltam a dona e a placa.
		placa(lugar, textos.lojas[id].placa, Vector3(0, 0.5, 0.75), 0.62)
		contratar(id, lugar, Vector3(1.75, 0, 1.0))
		return
	predio(lugar, Color(loja.cor), textos.lojas[id].placa)
	expor(lugar, loja.get("mostra", Comercio.a_venda(id)))
	if id == "ferraria":
		forja(lugar)
	mapa.so_de_perto(lugar)
	mapa.juntar(lugar)
	contratar(id, lugar, LUGAR_DO_DONO)


func bloco(tamanho: Vector3, onde: Vector3, material: Material, pai: Node3D, solido := false) -> MeshInstance3D:
	return mapa.bloco(tamanho, onde, material, solido, pai)


# Uma casa sem a parede da frente: de fora já se vê a mercadoria.
func predio(lugar: Node3D, cor: Color, nome: String) -> void:
	var cal := Materiais.cal(cor)
	var madeira := Materiais.madeira(Color("6b4a30"))
	bloco(Vector3(4.4, 3.0, 0.2), Vector3(0, 1.5, -1.6), cal, lugar, true)
	for lado: float in [-1.0, 1.0]:
		bloco(Vector3(0.2, 3.0, 3.0), Vector3(2.1 * lado, 1.5, -0.1), cal, lugar, true)
		bloco(Vector3(0.12, 2.3, 0.12), Vector3(2.05 * lado, 1.15, 2.7), madeira, lugar, true)
	bloco(Vector3(4.0, 0.04, 3.0), Vector3(0, 0.02, -0.1), Materiais.madeira(Color("8a643f")), lugar)
	bloco(Vector3(4.4, 0.75, 0.2), Vector3(0, 2.95, 1.4), cal, lugar)
	bloco(Vector3(4.7, 0.14, 3.5), Vector3(0, 3.35, -0.1), Materiais.madeira(Color("7a3a2a")), lugar).rotation.x = 0.05
	# O balcão, que fecha a metade esquerda. Do outro lado fica quem atende.
	bloco(Vector3(2.3, 0.95, 0.5), Vector3(-0.8, 0.48, 1.1), madeira, lugar, true)
	bloco(Vector3(2.5, 0.06, 0.62), Vector3(-0.8, 0.98, 1.1), Materiais.madeira(Color("9a7248")), lugar)
	toldo(lugar, cor.darkened(0.25), Vector3(0, 2.45, 2.12), 4.4)
	placa(lugar, nome, Vector3(0, 2.95, 1.52), 1.0)


# Listras: uma cor, a outra, e a ponta de cada tira caída na frente.
func toldo(lugar: Node3D, cor: Color, onde: Vector3, largura: float) -> void:
	var tiras := 8
	for i in tiras:
		var pano := Materiais.pano(cor if i % 2 else Color("f0e4c8"))
		var x := (i + 0.5 - tiras / 2.0) * largura / tiras
		var tira := bloco(Vector3(largura / tiras, 0.04, 1.4), onde + Vector3(x, 0, 0), pano, lugar)
		tira.rotation.x = 0.28
		bloco(Vector3(largura / tiras, 0.2, 0.03), onde + Vector3(x, -0.29, 0.68), pano, lugar)


func placa(lugar: Node3D, nome: String, onde: Vector3, tamanho: float) -> void:
	bloco(Vector3(3.6, 0.55, 0.06) * tamanho, onde, Materiais.madeira(Color("3a2a1e")), lugar)
	var letra := Label3D.new()
	letra.text = nome
	letra.font_size = 64
	letra.pixel_size = 0.0048 * tamanho
	letra.outline_size = 0
	letra.modulate = Color("f3dfb4")
	letra.position = onde + Vector3(0, 0, 0.04)
	letra.visibility_range_end = 45.0
	lugar.add_child(letra)


# Duas prateleiras na parede do fundo, e o que couber em cima do balcão.
func expor(lugar: Node3D, itens: Array) -> void:
	var madeira := Materiais.madeira(Color("7a5638"))
	for y: float in [1.15, 1.95]:
		bloco(Vector3(3.8, 0.06, 0.42), Vector3(0, y, -1.28), madeira, lugar)
	var vagas := 12
	for n in vagas:
		var item: String = itens[n % itens.size()]
		var x := -1.65 + 0.66 * (n % 6)
		mercadoria(lugar, item, Vector3(x, 1.18 if n < 6 else 1.98, -1.25))
	for n in mini(3, itens.size()):
		mercadoria(lugar, itens[n], Vector3(-1.6 + 0.75 * n, 1.01, 1.1))


func mercadoria(lugar: Node3D, item: String, onde: Vector3) -> void:
	if not NA_PRATELEIRA.has(item):
		return
	var forma: String = NA_PRATELEIRA[item][0]
	var cor := Materiais.cal(Color(NA_PRATELEIRA[item][1]))
	var t: float = NA_PRATELEIRA[item][2]
	match forma:
		"caixa":
			bloco(Vector3(t * 1.3, t * 0.7, t), onde + Vector3(0, t * 0.35, 0), cor, lugar)
		"livro":
			for i in 3:
				bloco(Vector3(0.07, t * (1.0 - 0.1 * i), t * 0.7), onde + Vector3(0.08 * i - 0.08, t / 2, 0), cor, lugar)
		"bola":
			var bola := SphereMesh.new()
			bola.radius = t / 2
			bola.height = t
			peca(lugar, bola, cor, onde + Vector3(0, t / 2, 0))
		"tubo", "cone":
			tubo(lugar, t * (0.5 if forma == "tubo" else 0.08), t * 0.5, t * 0.9, cor, onde + Vector3(0, t * 0.45, 0))
		"garrafa":
			tubo(lugar, t * 0.24, t * 0.26, t * 0.7, cor, onde + Vector3(0, t * 0.35, 0))
			tubo(lugar, t * 0.08, t * 0.12, t * 0.3, cor, onde + Vector3(0, t * 0.85, 0))
		"rolo":
			tubo(lugar, t * 0.22, t * 0.22, t, cor, onde + Vector3(0, t * 0.22, 0)).rotation.z = PI / 2
		"bota":
			for lado: float in [-0.08, 0.08]:
				bloco(Vector3(0.12, t, 0.13), onde + Vector3(lado, t / 2, -0.05), cor, lugar)
				bloco(Vector3(0.12, 0.1, 0.27), onde + Vector3(lado, 0.05, 0.03), cor, lugar)
		"cartola":
			tubo(lugar, 0.19, 0.19, 0.02, cor, onde + Vector3(0, 0.01, 0))
			tubo(lugar, 0.13, 0.115, 0.22, cor, onde + Vector3(0, 0.12, 0))
		"cabo":
			bloco(Vector3(0.05, t, 0.05), onde + Vector3(0, t / 2, 0.1), cor, lugar)
			bloco(Vector3(0.24, 0.16, 0.03), onde + Vector3(0, t, 0.14), Materiais.cal(Color("5a5a60")), lugar)


func peca(lugar: Node3D, forma: Mesh, material: Material, onde: Vector3) -> MeshInstance3D:
	var nova := MeshInstance3D.new()
	nova.mesh = forma
	nova.material_override = material
	nova.position = onde
	nova.visibility_range_end = 35.0
	lugar.add_child(nova)
	return nova


func tubo(lugar: Node3D, em_cima: float, embaixo: float, altura: float, material: Material, onde: Vector3) -> MeshInstance3D:
	var forma := CylinderMesh.new()
	forma.top_radius = em_cima
	forma.bottom_radius = embaixo
	forma.height = altura
	forma.radial_segments = 14
	return peca(lugar, forma, material, onde)


# A bigorna em cima do cepo e a brasa acesa do lado de fora.
func forja(lugar: Node3D) -> void:
	var ferro := Materiais.cal(Color("3a3a40"))
	var fora := Vector3(3.1, 0, 1.4)
	tubo(lugar, 0.26, 0.3, 0.55, Materiais.madeira(Color("6b4a30")), fora + Vector3(0, 0.27, 0))
	bloco(Vector3(0.62, 0.16, 0.24), fora + Vector3(0, 0.68, 0), ferro, lugar)
	bloco(Vector3(0.26, 0.12, 0.2), fora + Vector3(0, 0.57, 0), ferro, lugar)
	bloco(Vector3(0.9, 0.7, 0.9), fora + Vector3(0.1, 0.35, -1.6), Materiais.cal(Color("7a6a5a")), lugar, true)
	var brasa := StandardMaterial3D.new()
	brasa.albedo_color = Color("ff7a30")
	brasa.emission_enabled = true
	brasa.emission = Color("ff5a18")
	brasa.emission_energy_multiplier = 2.5
	bloco(Vector3(0.7, 0.06, 0.7), fora + Vector3(0.1, 0.72, -1.6), brasa, lugar)


func contratar(id: String, lugar: Node3D, onde: Vector3) -> Node3D:
	var dono := Pessoa.instantiate()
	lugar.add_child(dono)
	mapa.so_de_perto(dono)
	dono.position = onde
	var fixo: Dictionary = Comercio.LOJAS[id].fixo.duplicate()
	fixo.bengala = false
	if Fogo.herdou(Partida, "loja:" + id):
		fixo.idade = "adulto"
	if fixo.usa_saia and fixo.has("cor_roupa"):
		fixo.cor_calca = fixo.cor_roupa
	Aparencia.vestir(dono, textos.lojas[id].dono, fixo)
	dono.ficar_na_rua()
	donos[id] = dono
	return dono


# De madrugada, e no meio de uma cena da história, não há ninguém no balcão.
func recolher(escondidos := false) -> void:
	for id: String in donos:
		if Comercio.LOJAS[id].has("onde"):
			donos[id].visible = not escondidos and vila.moradas.quando() != "madrugada" and not Partida.obras.has("loja:" + id) \
				and not vila.borboleta.socorro.fora_do_balcao(id)


# Uma câmera na frente de alguém. "de" e "para" são medidos a partir da pessoa; o desvio a põe à esquerda do painel.
func filmar_de_frente(quem: Node3D, de: Vector3, para: Vector3, desvio: float) -> void:
	vila.gestos.filmar(Transform3D(Basis.IDENTITY, quem.to_global(de)).looking_at(quem.to_global(para)), desvio)


# --- Comprar -----------------------------------------------------------------

func alvos() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for id: String in donos:
		if donos[id].is_visible_in_tree():
			lista.append({"no": donos[id], "dica": textos.lojas[id].get("dica", textos.dica.format(textos.lojas[id])), "acao": entrar.bind(id)})
	return lista


func entrar(id: String) -> void:
	vila.abrir_painel()
	await vila.gestos.aproximar(donos[id])
	vila.gestos.falar(donos[id])
	dizer(id, textos.lojas[id].falas.pick_random())
	mostrar(id)


func sair(id: String) -> void:
	vila.gestos.calar(donos[id])
	vila.fechar_painel()


func dizer(id: String, frase: String) -> void:
	fala[id] = frase
	Som.falar(textos.lojas[id].dono, frase)


func em_moedas(n: int) -> String:
	return textos.moeda if n == 1 else textos.moedas.format({"n": n})


func mostrar(id: String, foco := 0) -> void:
	if Comercio.LOJAS[id].has("painel"):
		vila.propriedade.mostrar(id, foco)
		return
	var opcoes: Array[Dictionary] = []
	for item: String in Comercio.a_venda(id):
		var situacao := Comercio.situacao(item, Partida)
		var preco: String = em_moedas(Comercio.preco(item, id, Partida)) if situacao == "" else textos[situacao]
		opcoes.append({"texto": textos.opcao.format({"nome": textos.itens[item], "preco": preco}),
			"ativa": Comercio.pode(item, id, Partida), "acao": levar.bind(id, item, opcoes.size())})
	if Comercio.LOJAS[id].get("compra_ervas", false):
		opcoes.append({"texto": textos.vender_erva.format({"n": Comercio.ERVA_VENDIDA}), "ativa": Partida.mala.ervas > 0,
			"acao": func() -> void:
				Comercio.vender_erva(Partida)
				Som.tocar("moeda")
				mostrar(id, Comercio.a_venda(id).size())})
	if Comercio.LOJAS[id].get("armas", false) and vila.perigo.has_method("abrir_arsenal"):
		opcoes.append({"texto": textos.armas, "acao": vila.perigo.abrir_arsenal.bind(textos.lojas[id].placa, fala[id], mostrar.bind(id))})
	opcoes.append_array(vila.propriedade.opcoes_da_loja(id))
	opcoes.append_array(vila.borboleta.socorro.da_loja(id))
	opcoes.append_array(pechincha_e_saida(id))
	vila.painel.mostrar(textos.lojas[id].placa,
		"\"%s\"\n%s%s" % [fala[id], textos.mala.format({"dinheiro": Partida.dinheiro}), vila.propriedade.bolsa.na_loja(id)], opcoes, 1, foco)


func pechincha_e_saida(id: String) -> Array[Dictionary]:
	var opcoes: Array[Dictionary] = []
	if textos.lojas[id].sim != "" and Comercio.pechincha(id, Partida) == "":
		opcoes.append({"texto": textos.pechinchar.format({"chance": Partida.chance_de_convencer()}), "acao": pechinchar.bind(id)})
	opcoes.append({"texto": textos.sair, "acao": sair.bind(id)})
	return opcoes


func levar(id: String, item: String, foco: int) -> void:
	var antes: int = Partida.itens.size()
	if not Comercio.comprar(item, id, Partida):
		return
	Som.tocar("moeda")
	var efeito: Dictionary = Comercio.ITENS[item].get("efeito", {})
	if efeito.has("fome") or efeito.has("sede"):
		Som.tocar("liquido", null, 1.4)
	if Partida.itens.size() > antes:
		vestir(item)
	# Só no primeiro item o dono agradece em voz alta: ninguém quer ouvir a mesma frase seis vezes.
	if not "agradeceu_" + id in Partida.feito_hoje:
		Partida.feito_hoje.append("agradeceu_" + id)
		dizer(id, textos.lojas[id].levou.pick_random())
	mostrar(id, foco)


# Roupa comprada já sai no corpo.
func vestir(item: String) -> void:
	for lugar: String in GuardaRoupa.PECAS:
		for nome: String in GuardaRoupa.PECAS[lugar]:
			if GuardaRoupa.PECAS[lugar][nome].get("item", "") == item:
				vila.bau.usar(lugar, nome)


func pechinchar(id: String) -> void:
	var conseguiu := Comercio.pechinchar(id, Partida)
	dizer(id, textos.lojas[id].sim if conseguiu else textos.lojas[id].nao)
	mostrar(id)
