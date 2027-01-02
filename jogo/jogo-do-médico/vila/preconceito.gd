extends Node
# O preconceito de alguns moradores, à vista: a piada na rua, a resposta do jogador e, mais tarde, a desculpa.
# As contas estão em regras/preconceito.gd, e as falas em textos/preconceito.json. No consultório é telas/desconfianca.gd.

const Preconceito = preload("res://regras/preconceito.gd")
const PRIMEIRA := Vector2(50.0, 110.0)  # segundos de rua até alguém dizer alguma coisa
const DEPOIS := Vector2(90.0, 180.0)
const PASSANDO := 5.0  # metros

var vila: Node3D
var textos: Dictionary
var espera := INF


func comecar(dona: Node3D) -> void:
	vila = dona
	textos = JSON.parse_string(FileAccess.get_file_as_string("res://textos/preconceito.json"))
	if Partida.visitas_ligadas:
		espera = randf_range(PRIMEIRA.x, PRIMEIRA.y)


func _process(delta: float) -> void:
	if espera == INF or is_instance_valid(vila.sentimentos.vindo) or not vila.sentimentos.livre():
		return
	espera -= delta
	if espera <= 0:
		espera = randf_range(DEPOIS.x, DEPOIS.y) if acontecer() else 3.0


# A desculpa vem primeiro. A piada, no máximo uma por dia na rua, para o jogo não virar só isto.
func acontecer() -> bool:
	var deve: Dictionary = Preconceito.quem_deve(Partida)
	if deve and not "desculpou" in Partida.feito_hoje and not vila.moradas.em_cena(deve.quem):
		if perto(deve.quem):
			desculpar(deve.quem, vila.moradas.na_rua(deve.quem))
			return true
		if vila.moradas.fichas.has(deve.quem) and vila.moradas.em_casa(deve.quem):
			vila.sentimentos.mandar(deve.quem, desculpar)
			return true
	if "provocou" in Partida.feito_hoje:
		return false
	for id: String in quem_provoca():
		if perto(id) and not vila.moradas.em_cena(id):
			provocar(id)
			return true
	return false


func quem_provoca() -> Array:
	var todos := {}
	for motivo: String in Preconceito.GENTE:
		for id: String in Preconceito.GENTE[motivo]:
			if Preconceito.vai_provocar(Partida, id) and Partida.nivel_de_afinidade(id) != "inimigo":
				todos[id] = true
	return todos.keys()


func perto(id: String) -> bool:
	var pessoa: Node3D = vila.moradas.na_rua(id)
	return pessoa != null and pessoa.is_visible_in_tree() and vila.distancia(pessoa) < PASSANDO


# --- A piada -----------------------------------------------------------------

# Quem ia conversar ouve primeiro o que a pessoa tem entalado. Devolve se tomou a conversa.
func atalhar(id: String, alguem: Node3D = null) -> bool:
	if not id in quem_provoca():
		return false
	provocar(id, alguem)
	return true


func provocar(id: String, alguem: Node3D = null) -> void:
	var motivo: String = Preconceito.motivo(Partida, id)
	Preconceito.provocou(Partida, id)
	vila.prosa.chegar(id, alguem)
	var falas: Dictionary = textos.rua.fala[motivo]
	var lista: Array = falas.get(id, falas.qualquer)
	var opcoes: Array[Dictionary] = []
	# Seguir andando fica por último: é o que o Esc faz.
	for como: String in Preconceito.NA_RUA.keys().filter(func(um: String) -> bool: return um != "ignorar") + ["ignorar"]:
		var defensor: String = Preconceito.defensor(Partida, motivo) if como == "defensor" else ""
		if como == "defensor" and defensor in ["", id]:
			continue
		opcoes.append({"texto": escrever(id, textos.rua.respostas[como], Preconceito.NA_RUA[como]).replace("{defensor}", vila.prosa.apelido(defensor) if defensor else ""),
			"acao": responder.bind(id, motivo, como, defensor), "sai": como == "ignorar"})
	# Quem demora a responder passou direto: é o mesmo que ignorar.
	vila.prosa.mostrar(id, lista[Partida.dia % lista.size()], opcoes, responder.bind(id, motivo, "ignorar", ""))


func escrever(id: String, texto: String, regra: Dictionary) -> String:
	return vila.prosa.escrever_chance(id, texto, regra.jeito) if regra.has("jeito") else texto


func responder(id: String, motivo: String, como: String, defensor: String) -> void:
	var efeito: Dictionary = Preconceito.responder(Partida, id, motivo, Preconceito.NA_RUA, como)
	if defensor:
		Partida.aproximar(defensor, 2)
	vila.perigo.policiar()
	var conta := fim(textos.rua.fins[como], motivo, efeito.deu, defensor)
	Som.falar_em_fila("Narrador", Som.pedacos(conta, vila.prosa.apelido(id)))
	var opcoes: Array[Dictionary] = [{"texto": textos.rua.embora, "acao": vila.fechar_painel, "sai": true}]
	if como != "ignorar" and Partida.nivel_de_afinidade(id) != "inimigo":
		opcoes.push_front({"texto": textos.rua.continuar, "acao": continuar.bind(id)})
	vila.painel.mostrar(vila.prosa.nome(id), conta.format({"nome": vila.prosa.apelido(id)}), opcoes)


# O fim pode ser um para cada defensor, um para cada motivo, ou um só para todos.
func fim(fins: Dictionary, motivo: String, deu: bool, defensor := "") -> String:
	if defensor:
		return fins[defensor]
	if deu and fins.has(motivo):
		return fins[motivo].sim
	return fins["sim" if deu else "nao"]


func continuar(id: String) -> void:
	var alguem: Node3D = vila.prosa.figurante
	if vila.tem_conversa(id):
		vila.prosa.assunto(id, alguem)
	else:
		vila.prosa.seguir(id, textos.rua.segue)


# --- A desculpa --------------------------------------------------------------

# Na rua, ou na visita que vila/sentimentos.gd traz. Só termina quando o painel fecha.
func desculpar(id: String, pessoa: Node3D) -> void:
	var deve: Dictionary = Preconceito.quem_deve(Partida)
	if deve.get("quem", "") != id:
		return
	Partida.feito_hoje.append("desculpou")
	var visita: CharacterBody3D = vila.sentimentos.vindo
	vila.prosa.chegar(id, visita if is_instance_valid(visita) and visita.boneco == pessoa else null)
	var falas: Dictionary = textos.desculpa.fala[deve.motivo]
	var opcoes: Array[Dictionary] = []
	for como: String in Preconceito.DESCULPA:
		opcoes.append({"texto": escrever(id, textos.desculpa.respostas[como], Preconceito.DESCULPA[como]), "acao": desculpado.bind(id, deve.motivo, como)})
	vila.prosa.mostrar(id, falas.get(id, falas.qualquer), opcoes, vila.fechar_painel)
	while vila.conversando:
		await get_tree().process_frame


func desculpado(id: String, motivo: String, como: String) -> void:
	Partida.relacoes.deve.erase(id + ":" + motivo)
	var efeito: Dictionary = Preconceito.responder(Partida, id, motivo, Preconceito.DESCULPA, como)
	vila.despedir_falando(vila.prosa.boneco(id), vila.prosa.voz(id), textos.desculpa.fins[como]["sim" if efeito.deu else "nao"])


# --- O que se lê em outros lugares -------------------------------------------

# O pedaço que entra em "(Seu Januário é seu conhecido e não aceita a sua cor.)".
func como(id: String) -> String:
	var estado: String = Preconceito.estado(Partida, id)
	return textos.como[Preconceito.motivo(Partida, id)][estado] if estado else ""


# "preconceito:aprendeu:Belmira:cor", nos avisos da manhã.
func aviso(chave: String) -> String:
	var partes := chave.split(":")
	var frase: Variant = textos.avisos[partes[1]]
	return (frase if frase is String else frase[partes[3]]).format({"nome": vila.prosa.apelido(partes[2])})
