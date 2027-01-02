extends Node
# Quem gosta de quem, na boca deles: o doutor pergunta, leva recado, discorda. O livro da vila junta tudo.
# As contas estão em regras/afetos.gd, e as falas em textos/afetos.json.

const Afetos = preload("res://regras/afetos.gd")
const Vida = preload("res://regras/vida.gd")
const NO_LIVRO := 6  # amizades e brigas que o livro conta: só as mais fortes, senão vira lista de gente
const UNHA_E_CARNE := 45  # de laço, para dois serem amigos
const CONFIA := 0  # de afinidade: daqui para baixo, ninguém conta de quem gosta

var vila: Node3D
var textos: Dictionary


func comecar(dona: Node3D) -> void:
	vila = dona
	textos = Afetos.ler()


# --- Na conversa -------------------------------------------------------------

# Uma opção de cada vez, que o painel é pequeno: primeiro perguntar, depois fazer alguma coisa com a resposta.
func opcoes_da_prosa(id: String) -> Array[Dictionary]:
	var t: Dictionary = textos.prosa
	for afeto: Dictionary in Afetos.de(Partida, id):
		var nomes := {"nome": vila.prosa.apelido(id), "outro": vila.prosa.apelido(afeto.por)}
		if not Afetos.chave(afeto) in Partida.relacoes.sabe:
			if not "gosta:" + id in Partida.feito_hoje:
				return [{"texto": t.gosta.format(nomes), "acao": perguntar.bind(id, afeto)}]
		elif Afetos.pode_levar(Partida, afeto):
			return [{"texto": vila.prosa.escrever_chance(id, t.levar.format(nomes), "convencer"), "acao": levar.bind(id, afeto, nomes)}]
		elif Afetos.pode_discordar(Partida, afeto):
			return [{"texto": vila.prosa.escrever_chance(id, t.discordar.format(nomes), "convencer"), "acao": discordar.bind(id, afeto, nomes)}]
	return []


func perguntar(id: String, afeto: Dictionary) -> void:
	Partida.feito_hoje.append("gosta:" + id)
	if Partida.afinidade(id) < CONFIA:
		vila.prosa.seguir(id, textos.nao_conta)
		return
	Partida.relacoes.sabe.append(Afetos.chave(afeto))
	Partida.aproximar(id, 2)
	vila.prosa.seguir(id, afeto.fala)


func levar(id: String, afeto: Dictionary, nomes: Dictionary) -> void:
	terminar(id, Afetos.levar(Partida, afeto), "levar", textos.prosa.levou, textos.prosa.nao_levou, nomes)


func discordar(id: String, afeto: Dictionary, nomes: Dictionary) -> void:
	terminar(id, Afetos.discordar(Partida, afeto), "discordar", textos.prosa.mudou, "", nomes)


func terminar(id: String, deu: bool, qual: String, sim: String, nao: String, nomes: Dictionary) -> void:
	if deu or nao:
		vila.noticias.text = (sim if deu else nao).format(nomes)
	vila.prosa.seguir(id, textos.prosa[qual + ("_sim" if deu else "_nao")])


# --- O livro da vila e os avisos ---------------------------------------------

# Só o que o doutor ouviu de alguém, ou o que a rua inteira já sabe.
func linhas() -> Array[String]:
	var lista: Array[String] = []
	var t: Dictionary = textos.livro
	for quem: String in Partida.relacoes.puxa:
		lista.append(t.puxa.format({"nome": vila.prosa.apelido(quem)}))
	var ditos := []
	for afeto: Dictionary in textos.afetos:
		if Afetos.chave(afeto) in Partida.relacoes.sabe and Afetos.vale(Partida, afeto):
			lista.append(par(t[afeto.tipo], afeto.quem, afeto.por))
			ditos.append(Vida.chave(afeto.quem, afeto.por))
	var outros := []  # [laço, a, b] dos pares que a rua comenta
	var gente: Array = Vida.moradores(Partida)
	for i in gente.size():
		for j in range(i + 1, gente.size()):
			var a: String = gente[i]
			var b: String = gente[j]
			if Partida.povo.gente[a].com == b:
				lista.append(par(t.casados, a, b))
			elif not Vida.chave(a, b) in ditos:
				outros.append([Vida.laco(Partida, a, b), a, b])
	outros.sort()
	for um: Array in outros.slice(-NO_LIVRO).filter(func(este: Array) -> bool: return este[0] >= UNHA_E_CARNE):
		lista.append(par(t.amigos, um[1], um[2]))
	for um: Array in outros.slice(0, NO_LIVRO).filter(func(este: Array) -> bool: return este[0] <= Vida.BRIGADOS):
		lista.append(par(t.brigados, um[1], um[2]))
	return lista


func par(molde: String, a: String, b: String) -> String:
	return molde.format({"nome": vila.prosa.apelido(a), "outro": vila.prosa.apelido(b)})


# "afeto:chegou:Nicolau", nos avisos da manhã.
func aviso(chave: String) -> String:
	return textos.avisos[chave.get_slice(":", 1)].format({"nome": vila.prosa.apelido(chave.get_slice(":", 2))})
