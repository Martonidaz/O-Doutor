extends Node
# Quem sente alguma coisa pelo doutor não espera ele apertar E: vem até ele, diz, faz e vai embora.
# Quem já está na rua fala quando ele passa. Nada disto para o jogo.
# As contas estão em regras/sentimentos.gd e em Partida.demonstrar.

const Sentimentos = preload("res://regras/sentimentos.gd")
const Aparencia = preload("res://vila/aparencia.gd")
const PRIMEIRA := Vector2(20.0, 45.0)  # segundos de rua até alguém aparecer
const DEPOIS := Vector2(50.0, 110.0)
const PASSANDO := 4.0  # metros: daqui, quem está parado na rua chama

var vila: Node3D
var textos: Dictionary
var espera := INF
var vindo: CharacterBody3D  # quem está a caminho


func comecar(dona: Node3D) -> void:
	vila = dona
	textos = JSON.parse_string(FileAccess.get_file_as_string("res://textos/sentimentos.json"))
	if Partida.visitas_ligadas:
		espera = randf_range(PRIMEIRA.x, PRIMEIRA.y)


func _process(delta: float) -> void:
	if vila == null or espera == INF or is_instance_valid(vindo) or not livre():
		return
	espera -= delta
	if espera > 0:
		return
	var id := escolher()
	if id == "":
		espera = 5.0  # ninguém por perto, por enquanto
		return
	espera = randf_range(DEPOIS.x, DEPOIS.y)
	if vila.moradas.na_rua(id):
		demonstrar(id, vila.moradas.na_rua(id))
	else:
		mandar(id)


# O doutor está na rua, a pé, sem conversa, briga nem cena. Uma cantiga ao fundo não conta: numa festa ela não para.
func livre() -> bool:
	var jogador: Node3D = vila.jogador
	return jogador.ativo and not vila.conversando and not vila.perigo.encerrado and jogador.global_position.x < 60 \
		and jogador.cavalo == null and not jogador.nadando and vila.proseando == null and (vila.legenda.text == "" or vila.legenda.text.begins_with("♪")) \
		and Partida.cidade == 0 and not vila.cena.espera_na_rua() and not vila.tiroteio.ligado \
		and vila.perigo.briga.adversario() == null and vila.perigo.escolha.opcoes.is_empty() and not vila.perigo.perseguido() \
		and vila.moradas.quando() != "madrugada"


# Quem está na rua só vale de perto. Quem está em casa sai para procurar. Quem sente mais forte vem primeiro.
func escolher() -> String:
	var servem: Array = Partida.quem_quer_vir().filter(func(id: String) -> bool:
		if vila.moradas.em_cena(id):
			return false
		var pessoa: Node3D = vila.moradas.na_rua(id)
		if pessoa:
			return pessoa.is_visible_in_tree() and vila.distancia(pessoa) < PASSANDO
		return vila.moradas.fichas.has(id) and vila.moradas.em_casa(id))
	return "" if servem.is_empty() else servem[0]


# Sai da porta de casa e vem andando. "faz" é o que acontece quando chega: vila/preconceito.gd traz quem pede desculpa.
func mandar(id: String, faz := demonstrar) -> CharacterBody3D:
	vindo = vila.perigo.chamar("visita", porta(id), Partida.cidade)
	vindo.quem = id
	vindo.voz = vila.prosa.voz(id)
	Aparencia.vestir(vindo.boneco, vila.moradas.fichas[id].nome)
	vindo.encarou.connect(chegou.bind(id, vindo, faz))
	vindo.foi_atingido.connect(apanhou.bind(id))
	return vindo


# Da porta mais perto entre a casa dela e as ruas do doutor, para ninguém andar a vila inteira.
func porta(id: String) -> Vector3:
	var frente: Vector3 = vila.moradas.casa_de(id).get_node("Frente").global_position
	if frente.distance_to(vila.jogador.global_position) < 25.0:
		return frente
	return vila.perigo.briga.ponto_a(20.0)


func chegou(id: String, alguem: CharacterBody3D, faz := demonstrar) -> void:
	if not livre():
		return  # o doutor está ocupado: a pessoa espera e tenta de novo
	alguem.estado = "conversa"
	await vila.gestos.esperar(0.35)  # acaba o passo antes de falar, senão a perna fica no ar
	if not is_instance_valid(alguem) or alguem.papel != "visita":
		return
	await faz.call(id, alguem.boneco)
	if is_instance_valid(alguem) and alguem.papel == "visita":
		alguem.ir_embora(vila.perigo.frases_da_rua)
		vindo = null


# Diz e faz. A legenda leva a frase, e o aviso conta o que mudou.
func demonstrar(id: String, pessoa: Node3D) -> void:
	var sente: String = Partida.sentimento(id)
	var ato := ato_de(sente, id)
	if ato.is_empty():
		return
	var antes: int = Partida.dinheiro
	var ganhou: int = Partida.demonstrar(id, ato)
	if Partida.dinheiro != antes:
		Som.tocar("moeda")
	if int(ato.get("vida", 0)) < 0:
		Som.tocar("golpe")
		vila.jogador.tremer()
	vila.gestos.virar(pessoa, vila.jogador.global_position)
	vila.noticias.text = ato.conta.format({"nome": vila.prosa.apelido(id), "moedas": ganhou})
	vila.perigo.policiar()
	await vila.legendar(pessoa, vila.prosa.voz(id), ato.fala)


func ato_de(sente: String, id: String) -> Dictionary:
	if textos.proprios.get(id, {}).has(sente):
		return textos.proprios[id][sente]  # Seu João não faz nada igual aos outros
	var lista: Array = textos.atos.get(sente, [])
	return {} if lista.is_empty() else lista[Sentimentos.costume(id, lista.size())]


# Bateu em quem vinha falar com ele.
func apanhou(_quem: Node, id: String) -> void:
	Partida.aproximar(id, -30)
	if is_instance_valid(vindo):
		vindo.ir_embora(vila.perigo.frases_da_rua)
		vindo.assustar()
	vindo = null
