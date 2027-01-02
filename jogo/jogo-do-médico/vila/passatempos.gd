extends Node3D
# Os passatempos de rua: quem espera em cada lugar, o convite, a aposta e a partida.
# As contas estão em regras/passatempos.gd, os textos em textos/passatempos.json e as telas em telas/.
# A corrida das argolinhas não tem tela: ela acontece na estrada, em vila/argolinhas.gd.

const Regras = preload("res://regras/passatempos.gd")
const Mesas = preload("res://regras/mesas.gd")
const Pessoa = preload("res://vila/pessoa.tscn")
const Aparencia = preload("res://vila/aparencia.gd")
const Materiais = preload("res://vila/materiais.gd")
const Argolinhas = preload("res://vila/argolinhas.gd")
const TELAS := {
	"queda": preload("res://telas/queda.gd"),
	"malha": preload("res://telas/malha.gd"),
	"badoque": preload("res://telas/badoque.gd"),
	"coco": preload("res://telas/coco.gd"),
	"adivinhas": preload("res://telas/adivinhas.gd"),
}
const APARENCIAS := {
	"queda": {"usa_saia": false, "idade": "adulto", "cor_roupa": "8a4b32"},
	"malha": {"usa_saia": false, "idade": "velho", "cor_roupa": "6b7a5a", "usa_chapeu": true},
	"badoque": {"usa_saia": true, "idade": "velho", "cor_roupa": "9a5a6a"},
	"adivinhas": {"usa_saia": true, "idade": "velho", "cor_roupa": "4a5a7a"},
	"argolinhas": {"usa_saia": false, "idade": "adulto", "cor_roupa": "2f5f9a", "usa_chapeu": true},
	"coco": {"usa_saia": true, "idade": "adulto", "cor_roupa": "c8503c"},
	"queda_da_mina": {"usa_saia": false, "idade": "adulto", "cor_roupa": "5a5046"},
	"coco_da_barra": {"usa_saia": false, "idade": "velho", "cor_roupa": "e3c069", "usa_chapeu": true},
}
# O que se treina em cada um, na árvore das habilidades.
const TREINA := {"queda": "vigor", "malha": "vigor", "badoque": "vigor", "coco": "carisma", "adivinhas": "oratoria", "argolinhas": "montaria"}

signal acabou(lugar: String, resultado: int)  # quem ouve são as missões

var vila: Node3D
var textos: Dictionary
var rivais := {}
var fala := {}
var corrida := Argolinhas.new()


func comecar(dona: Node3D) -> void:
	vila = dona
	textos = JSON.parse_string(FileAccess.get_file_as_string("res://textos/passatempos.json"))
	for id: String in Regras.LISTA:
		por_no_lugar(id)
	corrida.name = "Argolinhas"
	add_child(corrida)
	corrida.comecar(self)
	recolher()


func por_no_lugar(id: String) -> void:
	var mapa: Node3D = vila.get_node("Mapa")
	var ficha: Dictionary = Regras.LISTA[id]
	var lugar := Node3D.new()
	lugar.name = id
	lugar.position = ficha.onde
	lugar.rotation.y = ficha.giro * PI / 2
	add_child(lugar)
	var rival := Pessoa.instantiate()
	lugar.add_child(rival)
	call("montar_" + ficha.jogo, mapa, lugar, rival)
	Aparencia.vestir(rival, textos.lugares[id].rival, APARENCIAS[id].merged({"bengala": false}))
	rival.ficar_na_rua()
	mapa.so_de_perto(lugar)
	rivais[id] = rival


# --- O que há em volta de cada um --------------------------------------------

# A frente do lugar é o z positivo, e o rival fica atrás do que é dele.
func montar_queda(mapa: Node3D, lugar: Node3D, rival: Node3D) -> void:
	var madeira := Materiais.madeira(Color("6b4a30"))
	mapa.alem.forma(mapa.alem.cilindro(0.42, 0.86, 0.46), Vector3(0, 0.43, 0), madeira, lugar)  # um barril em pé serve de mesa
	for y: float in [0.16, 0.7]:
		mapa.alem.forma(mapa.alem.cilindro(0.46, 0.05), Vector3(0, y, 0), Materiais.cal(Color("3a3632")), lugar)
	mapa.parede(Vector3(0.8, 0.9, 0.8), Vector3(0, 0.45, 0), lugar)
	for lado: float in [-1.0, 1.0]:
		mapa.bloco(Vector3(0.42, 0.4, 0.36), Vector3(1.15 * lado, 0.2, 0.3), madeira, false, lugar)
	rival.position = Vector3(0, 0, -0.9)


func montar_malha(mapa: Node3D, lugar: Node3D, rival: Node3D) -> void:
	# A cancha corre para o lado, para não atravessar o caminho de quem chega.
	mapa.estrada(Vector3(-2.6, 0.012, -1.6), Vector2(8.4, 1.7), lugar)
	var ferro := Materiais.cal(Color("3a3632"))
	mapa.alem.forma(mapa.alem.cilindro(0.045, 0.34), Vector3(-6.2, 0.17, -1.6), Materiais.madeira(Color("a3271b")), lugar)
	for onde: Vector3 in [Vector3(-5.9, 0.03, -1.35), Vector3(-6.6, 0.03, -1.9), Vector3(-5.2, 0.03, -1.7), Vector3(0.75, 0.03, -0.9), Vector3(0.78, 0.07, -0.88)]:
		mapa.alem.forma(mapa.alem.cilindro(0.13, 0.035), onde, ferro, lugar)
	mapa.bloco(Vector3(0.06, 0.01, 1.7), Vector3(1.3, 0.022, -1.6), Materiais.cal(Color("f4ead0")), false, lugar)
	rival.position = Vector3(0, 0, -0.6)


func montar_badoque(mapa: Node3D, lugar: Node3D, rival: Node3D) -> void:
	var madeira := Materiais.madeira(Color("6b4a30"))
	for x: float in [-2.2, 2.2]:
		mapa.bloco(Vector3(0.12, 2.5, 0.12), Vector3(x, 1.25, -3.4), madeira, true, lugar)
	mapa.bloco(Vector3(4.7, 0.1, 0.1), Vector3(0, 2.45, -3.4), madeira, false, lugar)
	var cabaca := Materiais.pano(Color("d8b25a"))
	for i in 5:
		var x := -1.7 + 0.85 * i
		var desce := 0.5 + 0.22 * (i * 2 % 3)
		mapa.bloco(Vector3(0.012, desce, 0.012), Vector3(x, 2.4 - desce / 2, -3.4), Materiais.pano(Color("4a3a2a")), false, lugar)
		for bola: Array in [[0.15, 0.0], [0.085, 0.17]]:
			var esfera := SphereMesh.new()
			esfera.radius = bola[0]
			esfera.height = bola[0] * 2
			esfera.radial_segments = 12
			esfera.rings = 6
			mapa.alem.forma(esfera, Vector3(x, 2.25 - desce + bola[1], -3.4), cabaca, lugar)
	rival.position = Vector3(0, 0, -0.3)


func montar_adivinhas(mapa: Node3D, lugar: Node3D, rival: Node3D) -> void:
	mapa.alem.banco(lugar, Vector3(1.3, 0, -0.5), 0.0, 1.5)
	mapa.bloco(Vector3(0.5, 0.42, 0.4), Vector3(-0.95, 0.21, -0.5), Materiais.madeira(Color("7a5638")), false, lugar)
	mapa.alem.forma(mapa.alem.cilindro(0.1, 0.16, 0.13), Vector3(-0.95, 0.5, -0.5), Materiais.cal(Color("b5623d")), lugar)
	rival.position = Vector3(0, 0, -0.5)


func montar_coco(mapa: Node3D, lugar: Node3D, rival: Node3D) -> void:
	# O chão de barro batido da casa nova, e o tambor ao lado.
	mapa.alem.forma(mapa.alem.cilindro(2.3, 0.02), Vector3(0, 0.014, 0.9), Materiais.areia(Color("b5764a")), lugar)
	mapa.alem.forma(mapa.alem.cilindro(0.2, 0.74, 0.27), Vector3(1.1, 0.37, -0.7), Materiais.madeira(Color("8a4b32")), lugar)
	mapa.alem.forma(mapa.alem.cilindro(0.28, 0.03), Vector3(1.1, 0.755, -0.7), Materiais.cal(Color("e8d9b8")), lugar)
	mapa.parede(Vector3(0.5, 0.8, 0.5), Vector3(1.1, 0.4, -0.7), lugar)
	rival.position = Vector3(0, 0, -0.6)


func montar_argolinhas(mapa: Node3D, lugar: Node3D, rival: Node3D) -> void:
	mapa.bloco(Vector3(0.07, 2.6, 0.07), Vector3(0.9, 1.3, -0.4), Materiais.madeira(Color("6b4a30")), false, lugar)
	mapa.bloco(Vector3(0.9, 0.6, 0.02), Vector3(1.36, 2.25, -0.4), Materiais.pano(Color("2f5f9a")), false, lugar)
	mapa.bloco(Vector3(0.9, 0.1, 0.03), Vector3(1.36, 2.25, -0.4), Materiais.pano(Color("f4ead0")), false, lugar)
	rival.position = Vector3(0, 0, -0.3)


func recolher(escondidos := false) -> void:
	for rival: Node3D in rivais.values():
		rival.visible = not escondidos and vila.moradas.quando() != "madrugada"


# --- O convite ---------------------------------------------------------------

func alvos() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for id: String in rivais:
		if rivais[id].is_visible_in_tree():
			lista.append({"no": rivais[id], "alcance": 2.8, "acao": chegar.bind(id),
				"dica": textos.dica.format({"jogo": textos.nomes[Regras.LISTA[id].jogo], "rival": textos.lugares[id].rival})})
	return lista


func chegar(id: String) -> void:
	vila.abrir_painel()
	await vila.gestos.virar(vila.jogador.boneco, rivais[id].global_position)
	vila.comercio.filmar_de_frente(rivais[id], Vector3(2.9, 1.9, 2.9), Vector3(0, 1.0, 0.5), 1.45)
	vila.gestos.falar(rivais[id])
	dizer(id, textos.lugares[id].falas.pick_random())
	convidar(id)


func dizer(id: String, frase: String) -> void:
	fala[id] = "\"%s\"" % frase
	Som.falar(textos.lugares[id].rival, frase)


func convidar(id: String) -> void:
	var ficha: Dictionary = Regras.LISTA[id]
	var valendo := Mesas.aposta_hoje(id, Partida)
	var opcoes: Array[Dictionary] = []
	if ficha.jogo == "argolinhas" and corrida.armada:
		opcoes.append({"texto": textos.argolinhas.desistir, "acao": func() -> void:
			corrida.desistir()
			convidar(id)})
	else:
		opcoes.append({"texto": textos.amizade, "acao": jogar.bind(id, 0)})
		for moedas: int in ficha.apostas if valendo else []:
			opcoes.append({"texto": textos.apostar.format({"n": moedas}), "ativa": Partida.dinheiro >= moedas, "acao": jogar.bind(id, moedas)})
	opcoes.append({"texto": textos.conversar, "acao": func() -> void:
		dizer(id, textos.lugares[id].conversa.pick_random())
		convidar(id)})
	opcoes.append({"texto": textos.sair, "acao": levantar.bind(id)})
	var conta := Mesas.historico(id, Partida).merged({"dinheiro": Partida.dinheiro, "rival": textos.lugares[id].rival})
	var texto: String = fala[id] + "\n\n" + textos.saldo.format(conta)
	if not valendo:
		texto += "\n" + textos.chega
	vila.painel.mostrar(textos.lugares[id].rival, texto, opcoes)


func levantar(id: String) -> void:
	vila.gestos.calar(rivais[id])
	vila.fechar_painel()


# Quem perde presta mais atenção na próxima vez, como nas mesas.
func descuido(id: String) -> float:
	return maxf(0.05, Regras.LISTA[id].descuido - Mesas.APRENDE * Mesas.historico(id, Partida).ganhas)


func jogar(id: String, aposta: int) -> void:
	if Regras.LISTA[id].jogo == "argolinhas":
		corrida.armar(id, aposta, descuido(id))
		levantar(id)
		return
	var resultado := await abrir_tela(id, textos.lugares[id].rival)
	fechar_a_conta(id, resultado, aposta)
	convidar(id)


# Só a tela, sem dinheiro: é por aqui que uma missão chama um jogo.
func abrir_tela(id: String, rival: String, a_mais := 0.0) -> int:
	vila.painel.hide()
	var jogo: String = Regras.LISTA[id].jogo
	var tela: Control = TELAS[jogo].new()
	tela.textos = textos[jogo]
	tela.rival = rival
	tela.descuido = clampf(descuido(id) + a_mais, 0.05, 0.9)
	vila.lugar_da_consulta.add_child(tela)
	var resultado: int = await tela.terminou
	tela.queue_free()
	return resultado


func fechar_a_conta(id: String, resultado: int, aposta: int) -> void:
	var fim := Mesas.fechar_a_conta(id, resultado, aposta, false, Partida)
	Partida.praticar(TREINA[Regras.LISTA[id].jogo], 2 if resultado > 0 else 1)
	var na_estrada: bool = Regras.LISTA[id].jogo == "argolinhas"
	if not na_estrada:  # no fim da pista ele está longe demais para se ouvir
		dizer(id, textos.lugares[id][fim])
	if aposta > 0 and fim != "empatou":
		var conta: String = (textos.recebeu if fim == "ganhou" else textos.pagou).format({"n": aposta})
		Som.tocar("moeda")
		if na_estrada:
			vila.noticias.text += "\n" + conta
		else:
			fala[id] += "\n" + conta
	acabou.emit(id, resultado)
