extends Node3D
# Os bichos do mato que brigam: quem aparece no caminho, e o que se faz com quem perdeu.
# O corpo e o bote estão em vila/bicho.gd, os números em regras/feras.gd e as frases em textos/feras.json.

const Regras = preload("res://regras/feras.gd")
const Despojos = preload("res://regras/despojos.gd")
const Caca = preload("res://regras/caca.gd")
const Bichos = preload("res://regras/bichos.gd")
const Cidades = preload("res://regras/cidades.gd")
const CORES := {"caititu": "4a423a", "onca": "b98a55", "pintada": "c8944a", "cobra": "7a6238", "jacare": "4c5638", "teiu": "4a4a3c"}
const LONGE := 11.0  # metros: ele aparece daqui, e dá tempo de ver
const SOME := 26.0  # e de mais longe que isto quem veio de passagem some
const PARA_DECIDIR := 10.0
const PERTO := 6.0  # metros: daqui ele repara no que o médico faz
const HONRA_DE_CUIDAR := 3

var vila: Node3D
var briga: Node3D
var textos: Dictionary
var vieram := 0


func comecar(dona: Node3D, das_brigas: Node3D) -> void:
	vila = dona
	briga = das_brigas
	textos = JSON.parse_string(FileAccess.get_file_as_string("res://textos/feras.json"))
	beira_do_acude()
	for bicho in vila.get_node("Bichos").get_children():
		ligar(bicho)


func ligar(bicho: Node3D) -> void:
	bicho.medico = vila.jogador
	bicho.maltratado.connect(vila.perigo.maltratou)
	bicho.caiu.connect(caiu)


# Dois jacarés moram onde há água, e o lugar da água é da conta de vila/arredores.gd.
func beira_do_acude() -> void:
	var agua: Node3D = vila.jogador.arredores.agua
	for angulo: float in [2.2, 4.4]:
		var ponto := agua.global_position + Vector3(cos(angulo) * 9.6 * agua.scale.x, 0, sin(angulo) * 9.6 * agua.scale.z)
		vila.get_node("Mapa").soltar_bicho("jacare", Color(CORES.jacare), ponto * Vector3(1, 0, 1), 2.0, "jacare_do_acude")


# Fora da rua: entre as cidades, ou para lá das casas.
func no_mato() -> bool:
	var daqui: Vector3 = vila.jogador.global_position
	var centro: Vector3 = Cidades.LISTA[Cidades.onde_estou(daqui.z)].centro
	return absf(daqui.z - centro.z + 3.0) > 32.0 or absf(daqui.x) > (31.0 if centro == Vector3.ZERO else 14.0)


# Um bicho sai do mato e vem. É um dos acasos de regras/acasos.gd.
func aparecer(tipo := "") -> Node3D:
	var jogador: CharacterBody3D = vila.jogador
	var fora := no_mato()
	if tipo == "":
		tipo = Regras.quem_vem(Partida.dia, fora, vila.jogador.arredores.fundura(jogador.global_position) > 0.0, randf())
	vieram += 1
	var nome := "%s_que_veio_%d" % [tipo, vieram]
	var centro := jogador.global_position * Vector3(1, 0, 1)
	if not fora:
		centro = Cidades.LISTA[Cidades.onde_estou(centro.z)].centro
	vila.get_node("Mapa").soltar_bicho(tipo, Color(CORES[tipo]), centro, 14.0 if fora else 0.0, nome)
	var bicho: Node3D = vila.get_node("Bichos").get_child(-1)
	bicho.de_passagem = true
	ligar(bicho)
	bicho.mordeu.connect(vila.montarias.morder)
	bicho.avisou.connect(vila.montarias.avisar)
	# De frente para a câmera, para ninguém ser mordido sem ver de quem.
	var frente: Vector3 = -jogador.braco.global_basis.z * Vector3(1, 0, 1)
	bicho.global_position = bicho.na_rua(jogador.global_position * Vector3(1, 0, 1) + frente.normalized().rotated(Vector3.UP, randf_range(-0.5, 0.5)) * LONGE)
	Som.tocar(vila.montarias.VOZES[tipo], bicho)
	vila.noticias.text = textos.vem[tipo] + textos.porte[bicho.porte] + ("" if fora else " " + textos.na_vila)
	bicho.encarar()
	return bicho


func _process(_delta: float) -> void:
	if vila == null:
		return
	for bicho in vila.get_node("Bichos").get_children():
		if bicho.de_passagem and not bicho.brigando and vila.jogador.global_position.distance_to(bicho.global_position) > SOME:
			bicho.queue_free()


# --- Conversar com bicho bravo -----------------------------------------------

func nome_de(bicho: Node3D) -> String:
	return tr(textos.nomes[bicho.tipo]) + tr(textos.do_porte[bicho.porte])


# O bicho que está brigando com o médico agora. Ele não para para ouvir: a briga continua enquanto se escolhe.
func alvos() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	if vila.perigo.escolha.opcoes.is_empty() and not vila.ocupado:
		for bicho: Node3D in vila.get_node("Bichos").get_children():
			if bicho.brigando and bicho.estado != "caido":
				lista.append({"no": bicho, "dica": textos.conversa.dica, "acao": conversar.bind(bicho), "alcance": PERTO})
	return lista


func conversar(bicho: Node3D) -> void:
	var opcoes: Array[Dictionary] = []
	for jeito: String in textos.conversa.jeitos:
		opcoes.append(opcao_de(bicho, jeito))
	vila.perigo.escolha.mostrar(nome_de(bicho), "", opcoes, PARA_DECIDIR, Callable(),
		func() -> bool: return is_instance_valid(bicho) and bicho.brigando and bicho.estado != "caido")


func chance(bicho: Node3D, jeito: String) -> int:
	var medo: int = vila.perigo.briga.Regras.ARMAS[Partida.arma].medo if Partida.arma else 0
	return Regras.chance(jeito, bicho.tipo, bicho.porte, Partida.nivel("intimidacao" if jeito == "espantar" else "animais"), medo, bicho.vida * 2 <= bicho.folego())


# O botão diz a chance, ou por que não adianta.
func opcao_de(bicho: Node3D, jeito: String) -> Dictionary:
	var t: Dictionary = textos.conversa
	var texto: String = t.jeitos[jeito]
	var porque := ""
	if not Regras.entende(bicho.tipo, jeito):
		porque = t.nao_entende[jeito]
	elif jeito in bicho.ouviu:
		porque = t.ja_tentou
	elif jeito == "distrair" and Partida.Oficio.quanto_tem(Regras.ISCA, Partida) < 1:
		porque = t.sem_isca
	return {"texto": "%s  (%s)" % [tr(texto), tr(porque) if porque else "%d%%" % chance(bicho, jeito)], "ativa": porque == "", "acao": tentar.bind(bicho, jeito)}


# Dando certo, ele larga a briga e some no mato. Dando errado, ele pula na hora.
func tentar(bicho: Variant, jeito: String) -> void:
	if not is_instance_valid(bicho) or not bicho.brigando or bicho.estado == "caido":
		return
	var quanto := chance(bicho, jeito)  # antes de a prática mudar o nível
	if jeito == "distrair":
		Partida.Oficio.por(Regras.ISCA, -1, Partida)
	Partida.praticar("intimidacao" if jeito == "espantar" else "animais", Partida.PONTOS_POR_USO)
	if Partida.dado.randf() * 100 < quanto:
		vila.noticias.text = textos.conversa.sim[jeito]
		bicho.largar(6.0)
		return
	bicho.ouviu.append(jeito)
	bicho.conta = 0.0
	vila.noticias.text = textos.conversa.nao[jeito]


# --- Quem perdeu -------------------------------------------------------------

func caiu(bicho: Node3D) -> void:
	await get_tree().create_timer(0.6).timeout
	if not is_instance_valid(bicho) or vila.perigo.encerrado:
		return
	if briga.adversario() or not vila.perigo.escolha.opcoes.is_empty():
		return resolver(bicho, "deixar")  # há coisa mais urgente
	var opcoes: Array[Dictionary] = [
		{"texto": textos.cuidar, "acao": resolver.bind(bicho, "cuidar")},
		{"texto": textos.couro.format({"lista": vila.propriedade.coisas(Despojos.de(bicho.tipo, bicho.porte))}), "acao": resolver.bind(bicho, "couro")},
		{"texto": textos.deixar, "acao": resolver.bind(bicho, "deixar")}]
	vila.perigo.escolha.mostrar(nome_de(bicho), textos.caiu, opcoes, PARA_DECIDIR, resolver.bind(bicho, "deixar"),
		func() -> bool: return is_instance_valid(bicho) and vila.distancia(bicho) < 6.0)


func resolver(bicho: Variant, como: String) -> void:
	if not is_instance_valid(bicho) or bicho.estado != "caido":
		return
	match como:
		"cuidar":
			Partida.aplicar({"dinheiro": 0, "honra": HONRA_DE_CUIDAR, "fama": 0})
			Partida.aprender_com_bicho(String(bicho.name))
			vila.noticias.text = textos.cuidou
			bicho.levantar()
		"couro":
			Despojos.levar(bicho.tipo, Partida, bicho.porte)
			Som.tocar("folhas", null, 0.8)
			vila.noticias.text = textos.levou.format({"lista": vila.propriedade.coisas(Despojos.de(bicho.tipo, bicho.porte))})
			# Quem só fugia conta na semana da caça: matar demais fecha o mato.
			if Despojos.FOLEGO.has(bicho.tipo) and Caca.contar(Partida):
				vila.noticias.text += vila.campo.textos.caca.demais
				vila.campo.caca.fechar()
			bicho.queue_free()
		_:
			vila.noticias.text = textos.deixou
			bicho.levantar()
