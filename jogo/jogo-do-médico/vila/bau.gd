extends RefCounted
# O baú de roupas, na casa do Bento: escolhe cada peça e vê no corpo, na hora.

const GuardaRoupa = preload("res://regras/guarda_roupa.gd")
const Figurino = preload("res://vila/figurino.gd")
const DIANTE := Vector3(-2.2, 0, -1.1)  # onde Bento fica dentro da casa, com o baú atrás
# O painel cobre a direita da tela. A câmera anda para esse lado, e Bento aparece no meio do que sobra.
const DESVIO := 0.48  # metros para o lado, a cada metro de distância

var vila: Node3D
var textos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/guarda_roupa.json"))


func comecar(dona: Node3D) -> void:
	vila = dona
	arrumar()


func arrumar() -> void:
	Figurino.arrumar(vila.jogador.boneco, GuardaRoupa.no_corpo(Partida))


# O que chegou desde ontem, numa linha só.
func noticia() -> String:
	var novas := GuardaRoupa.novas(Partida)
	if novas.is_empty():
		return ""
	if novas.size() == 1:
		return "\n" + textos.chegou.format(textos.pecas[novas[0]])
	var nomes := ", ".join(novas.map(func(peca: String) -> String: return textos.pecas[peca].nome.to_lower()))
	return "\n" + textos.chegaram.format({"quantas": novas.size(), "nomes": nomes})


func abrir() -> void:
	vila.abrir_painel()
	var jogador: CharacterBody3D = vila.jogador
	jogador.velocity = Vector3.ZERO
	jogador.global_position = vila.casa.global_position + DIANTE
	jogador.boneco.global_rotation.y = atan(DESVIO)  # de frente para a câmera, que está um pouco para o lado
	Som.tocar("porta_abre", null, 1.3, -8.0)
	mostrar_tudo()


# O corpo inteiro e um botão para cada lugar dele.
func mostrar_tudo(foco := 0) -> void:
	filmar(3.0, 0.95)
	var opcoes: Array[Dictionary] = []
	for lugar: String in GuardaRoupa.lugares(Partida):
		opcoes.append({"texto": "%s:   %s" % [textos.lugares[lugar], textos.pecas[Partida.aparencia[lugar]].nome],
			"acao": mostrar.bind(lugar)})
	opcoes.append({"texto": textos.fechar, "acao": fechar})
	vila.painel.mostrar(textos.titulo, textos.texto, opcoes)
	focar(foco)


# As peças de um lugar só. A câmera chega perto, porque bigode de longe não se vê.
func mostrar(lugar: String) -> void:
	if lugar == "roupa":
		filmar(3.0, 0.95)
	else:
		filmar(1.7, 1.42)
	var pecas := GuardaRoupa.no_bau(lugar, Partida)
	var em_uso: String = Partida.aparencia[lugar]
	var opcoes: Array[Dictionary] = []
	for peca: String in pecas:
		var texto: String = textos.pecas[peca].nome
		if peca == em_uso:
			texto += "     (%s)" % textos.em_uso
		opcoes.append({"texto": texto, "acao": func() -> void:
			usar(lugar, peca)
			Som.tocar("folhas", null, 0.7)
			mostrar(lugar)})
	opcoes.append({"texto": textos.voltar, "acao": mostrar_tudo.bind(GuardaRoupa.lugares(Partida).find(lugar))})
	var texto: String = textos.pecas[em_uso].historia
	if pecas.size() < GuardaRoupa.pecas_de(lugar, Partida).size():
		texto += "\n\n" + textos.faltam
	vila.painel.mostrar(textos.lugares[lugar], texto, opcoes)
	focar(pecas.find(em_uso))


func usar(lugar: String, peca: String) -> void:
	GuardaRoupa.usar(lugar, peca, Partida)
	arrumar()
	avisar_a_vila()


# Quem tem opinião sobre a roupa nova fala dela no próximo encontro.
func avisar_a_vila() -> void:
	for morador in vila.get_node("Moradores").get_children():
		morador.novidade = ""
		for peca: String in GuardaRoupa.PECAS.keys().map(func(lugar: String) -> String: return Partida.aparencia[lugar]):
			if "vestiu_" + peca in Partida.feito_hoje and textos.comentarios.get(peca, {}).has(morador.name):
				morador.novidade = textos.comentarios[peca][morador.name]
				morador.calado = 0.0


# Sem isto, o teclado voltaria ao primeiro botão a cada troca.
func focar(qual: int) -> void:
	vila.painel.get_node("%Opcoes").get_child(qual).grab_focus()


func filmar(distancia: float, altura: float) -> void:
	var alvo: Vector3 = vila.jogador.global_position + Vector3.UP * altura
	var de := alvo + Vector3(0, 0.1, distancia)
	vila.gestos.filmar(Transform3D(Basis.IDENTITY, de).looking_at(alvo), distancia * DESVIO)


func fechar() -> void:
	vila.fechar_painel()
