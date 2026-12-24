extends Node3D
# As mesas de jogo na rua: quem espera em cada uma, a aposta e a partida.
# As regras de dinheiro estão em regras/mesas.gd, e cada jogo tem a sua tela em telas/.

const Mesas = preload("res://regras/mesas.gd")
const Pessoa = preload("res://vila/pessoa.tscn")
const Aparencia = preload("res://vila/aparencia.gd")
const Materiais = preload("res://vila/materiais.gd")
const TELAS := {
	"xadrez": preload("res://telas/xadrez.gd"),
	"bisca": preload("res://telas/bisca.gd"),
	"domino": preload("res://telas/domino.gd"),
	"pescaria": preload("res://telas/pescaria.gd"),
}
const APARENCIAS := {
	"praca": {"usa_saia": false, "idade": "velho", "cor_roupa": "4a5a6a"},
	"bodega": {"usa_saia": false, "idade": "adulto", "cor_roupa": "a3703c"},
	"feira": {"usa_saia": false, "idade": "velho", "cor_roupa": "7a8a5a"},
	"pedra_branca": {"usa_saia": true, "idade": "velho", "cor_roupa": "2a2630", "cor_calca": "2a2630"},
	"serra_dourada": {"usa_saia": false, "idade": "velho", "cor_roupa": "22201f"},
}

var vila: Node3D
var textos: Dictionary
var rivais := {}  # a mesa e quem espera nela
var fala := {}


func comecar(dona: Node3D) -> void:
	vila = dona
	textos = JSON.parse_string(FileAccess.get_file_as_string("res://textos/jogos.json"))
	for id: String in Mesas.LISTA:
		if Mesas.LISTA[id].cidade < Mesas.Cidades.LISTA.size():
			por_a_mesa(id)
	recolher()


func por_a_mesa(id: String) -> void:
	var mapa: Node3D = vila.get_node("Mapa")
	var mesa: Dictionary = Mesas.LISTA[id]
	var lugar := Node3D.new()
	lugar.name = id
	lugar.position = mesa.onde
	lugar.rotation.y = mesa.giro * PI / 2
	add_child(lugar)
	var madeira := Materiais.madeira(Color("7a5638"))
	mapa.bloco(Vector3(0.95, 0.06, 0.95), Vector3(0, 0.76, 0), madeira, false, lugar)
	for x: float in [-0.4, 0.4]:
		for z: float in [-0.4, 0.4]:
			mapa.bloco(Vector3(0.07, 0.74, 0.07), Vector3(x, 0.37, z), madeira, false, lugar)
	mapa.parede(Vector3(0.95, 0.8, 0.95), Vector3(0, 0.4, 0), lugar)
	mapa.bloco(Vector3(0.45, 0.42, 0.36), Vector3(0.95, 0.21, -0.25), madeira, false, lugar)
	match mesa.jogo:
		"xadrez":
			tabuleiro(mapa, lugar)
		"bisca":
			for i in 7:
				var carta: MeshInstance3D = mapa.bloco(Vector3(0.1, 0.006, 0.15), Vector3(-0.3 + 0.1 * i, 0.795 + 0.002 * i, 0.08 * sin(i * 2.4)), Materiais.pano(Color("f4ead0") if i % 3 else Color("a3271b")), false, lugar)
				carta.rotation.y = i * 0.7
		"domino":
			for i in 9:
				var pedra: MeshInstance3D = mapa.bloco(Vector3(0.12, 0.02, 0.06), Vector3(-0.34 + 0.085 * i, 0.8, 0.1 * cos(i * 1.1)), Materiais.cal(Color("f0e8d4")), false, lugar)
				pedra.rotation.y = i * 0.5
	mapa.so_de_perto(lugar)
	var rival := Pessoa.instantiate()
	lugar.add_child(rival)
	rival.position = Vector3(0, 0, -0.95)
	Aparencia.vestir(rival, textos.mesas[id].rival, APARENCIAS[id].merged({"bengala": false}))
	rival.ficar_na_rua()
	rivais[id] = rival


func tabuleiro(mapa: Node3D, lugar: Node3D) -> void:
	mapa.bloco(Vector3(0.62, 0.03, 0.62), Vector3(0, 0.8, 0), Materiais.madeira(Color("a4683c")), false, lugar)
	for i in 8:
		mapa.bloco(Vector3(0.035, 0.08 + 0.02 * (i % 3), 0.035), Vector3(-0.26 + 0.075 * i, 0.86, -0.25), Materiais.madeira(Color("2a1a14")), false, lugar)
		mapa.bloco(Vector3(0.035, 0.08 + 0.02 * (i % 3), 0.035), Vector3(-0.26 + 0.075 * i, 0.86, 0.25), Materiais.cal(Color("efe6d2")), false, lugar)


func recolher(escondidos := false) -> void:
	for rival: Node3D in rivais.values():
		rival.visible = not escondidos and vila.moradas.quando() != "madrugada"


# --- Sentar e jogar ----------------------------------------------------------

func alvos() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for id: String in rivais:
		if rivais[id].is_visible_in_tree():
			lista.append({"no": rivais[id], "alcance": 2.8, "acao": sentar.bind(id),
				"dica": textos.dica.format({"jogo": textos.nomes[Mesas.LISTA[id].jogo], "rival": textos.mesas[id].rival})})
	return lista


func sentar(id: String) -> void:
	vila.abrir_painel()
	await vila.gestos.virar(vila.jogador.boneco, rivais[id].global_position)
	vila.comercio.filmar_de_frente(rivais[id], Vector3(2.9, 1.9, 2.3), Vector3(0, 1.0, 0.9), 1.45)
	vila.gestos.falar(rivais[id])
	dizer(id, textos.mesas[id].falas.pick_random())
	convidar(id)


func dizer(id: String, frase: String) -> void:
	fala[id] = "\"%s\"" % frase
	Som.falar(textos.mesas[id].rival, frase)


func convidar(id: String) -> void:
	var mesa: Dictionary = Mesas.LISTA[id]
	var valendo := Mesas.aposta_hoje(id, Partida)
	var conta: Dictionary = Mesas.historico(id, Partida).merged({"dinheiro": Partida.dinheiro})
	var opcoes: Array[Dictionary] = [{"texto": textos.amizade, "acao": jogar.bind(id, 0, false)}]
	for moedas: int in mesa.apostas if valendo else []:
		opcoes.append({"texto": textos.apostar.format({"n": moedas}), "ativa": Partida.dinheiro >= moedas, "acao": jogar.bind(id, moedas, false)})
	if mesa.jogo == "bisca" and valendo and "baralho_marcado" in Partida.itens:
		var maior: int = mesa.apostas.back()
		opcoes.append({"texto": textos.marcado.format({"n": maior}), "ativa": Partida.dinheiro >= maior, "acao": jogar.bind(id, maior, true)})
	opcoes.append({"texto": textos.conversar, "acao": func() -> void:
		dizer(id, textos.mesas[id].conversa.pick_random())
		convidar(id)})
	opcoes.append({"texto": textos.sair, "acao": levantar.bind(id)})
	var texto: String = fala[id] + "\n\n" + textos.saldo.format(conta)
	if not valendo:
		texto += "\n" + textos.chega
	vila.painel.mostrar(textos.mesas[id].rival, texto, opcoes)


func levantar(id: String) -> void:
	vila.gestos.calar(rivais[id])
	vila.fechar_painel()


func jogar(id: String, aposta: int, marcado: bool) -> void:
	var mesa: Dictionary = Mesas.LISTA[id]
	var ajuste := {"rival": textos.mesas[id].rival, "descuido": Mesas.descuido(id, Partida)}
	if mesa.jogo == "xadrez":
		ajuste.fundo = mesa.fundo
		ajuste.tem_livro = "livro_de_xadrez" in Partida.itens
	elif mesa.jogo == "bisca":
		ajuste.marcado = marcado
	var resultado: int = await abrir_tela(mesa.jogo, ajuste)
	var fim := Mesas.fechar_a_conta(id, resultado, aposta, marcado, Partida)
	if fim == "apanhado":
		fala[id] = textos.apanhado.format({"rival": textos.mesas[id].rival})
	else:
		dizer(id, textos.mesas[id][fim])
	if aposta > 0 and fim != "empatou":
		Som.tocar("moeda")
		fala[id] += "\n" + (textos.recebeu if fim == "ganhou" else textos.pagou).format({"n": aposta})
	convidar(id)


# Abre a tela de um jogo por cima de tudo e espera a partida acabar.
func abrir_tela(jogo: String, ajuste: Dictionary) -> int:
	vila.painel.hide()
	var tela: Control = TELAS[jogo].new()
	tela.textos = textos[jogo]
	for campo: String in ajuste:
		tela.set(campo, ajuste[campo])
	vila.lugar_da_consulta.add_child(tela)
	var resultado: int = await tela.terminou
	tela.queue_free()
	return resultado
