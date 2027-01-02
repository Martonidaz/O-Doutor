extends Node
# Uma conversa que não para o jogo: a pessoa fala, você responde na hora que quiser, ou não responde.
# Quem espera demais se cansa. Dá para encerrar no meio, e a última frase vem atrás de você pela rua.
# As contas estão em regras/prosa.gd e regras/partida.gd. As frases, em textos/prosas.json.

const Prosa = preload("res://regras/prosa.gd")
const Historia = preload("res://regras/historia.gd")

const CABEM := 9  # opções: com mais que isto o painel do celular fica apertado
const NA_LISTA := 6  # nomes por linha no menu

var vila: Node3D
var textos: Dictionary
var gente: Dictionary  # o que cada um diz a cada jeito. Quem não tem frases suas usa as de "qualquer"
var com := ""  # o id de quem está na conversa
var figurante: Node3D  # quem passa ou trabalha na rua, sem casa nem ficha. Com os moradores, é null


func comecar(dona: Node3D) -> void:
	vila = dona
	var tudo: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/prosas.json"))
	textos = tudo.textos
	gente = tudo.gente


func frases(id: String) -> Dictionary:
	return gente.get(id, gente.qualquer)


# O nome no alto do painel. A voz é a mesma da ficha de quem abre a porta.
func nome(id: String) -> String:
	return vila.moradas.fichas[id].nome if vila.moradas.fichas.has(id) else vila.chamado(id)


func apelido(id: String) -> String:
	return nome(id).split(",")[0]


func voz(id: String) -> String:
	return vila.moradas.fichas[id].voz if vila.moradas.fichas.has(id) else vila.textos.nomes.get(id, id)


# Os moradores guardam o que sentem por você. De quem só passa, o jogo não promete isso.
func e_morador(id: String) -> bool:
	return vila.moradas.fichas.has(id) or vila.textos.nomes.has(id)


# Uma linha para saber em que pé está a amizade e o que a pessoa sente.
func como_vai(id: String) -> String:
	return "(%s %s%s.)" % [apelido(id), vila.moradas.textos.intimidade[Partida.nivel_de_afinidade(id)],
		vila.sentimentos.textos.como.get(Partida.sentimento(id), "") + vila.preconceito.como(id)]


# Para o menu: quem gosta de você e quem não quer ver você, do mais próximo ao mais distante.
func quem_gosta() -> String:
	var linhas: Array[String] = []
	var todos: Array[String] = Partida.gente_com("inimigo")
	for degrau: String in textos.lista:
		var nomes := todos.filter(func(id: String) -> bool:
			return Partida.nivel_de_afinidade(id) == degrau and (vila.moradas.fichas.has(id) or vila.textos.nomes.has(id))).map(apelido)
		if not nomes.is_empty():
			var resto: String = "" if nomes.size() <= NA_LISTA else textos.e_mais.format({"n": nomes.size() - NA_LISTA})
			linhas.append(textos.lista[degrau] + ", ".join(nomes.slice(0, NA_LISTA)) + resto)
	return "\n".join(linhas)


func boneco(id: String) -> Node3D:
	if id == com and is_instance_valid(figurante):
		return vila.corpo_de(figurante)
	if vila.moradas.id_do_companheiro == id:
		return vila.moradas.companheiro
	return vila.moradas.dono if vila.moradas.dentro == id and vila.moradas.dono else vila.moradas.na_rua(id)


# --- Abrir a conversa --------------------------------------------------------

# O painel abre já. O médico chega mais perto e a câmera anda enquanto a pessoa fala.
func chegar(id: String, alguem: Node3D = null) -> void:
	com = id
	figurante = alguem
	vila.abrir_painel()
	if alguem is CharacterBody3D:
		alguem.estado = "conversa"
		alguem.calado = 20.0
		alguem.falta = maxf(alguem.falta, 5.0)  # depois da conversa, não sai correndo
		alguem.fala.hide()
		vila.interlocutor = alguem
		vila.gestos.aproximar(alguem.boneco)
		return
	var pessoa := boneco(id)
	if pessoa and vila.interlocutor != pessoa:
		if "atento" in pessoa:
			vila.interlocutor = pessoa
			pessoa.atento = true
		vila.gestos.aproximar(pessoa)


# O assunto de hoje, de textos/conversas.json. Com quem não quer ver você, primeiro vem a desculpa.
func assunto(id: String, alguem: Node3D = null) -> void:
	if vila.preconceito.atalhar(id, alguem):
		return
	chegar(id, alguem)
	if e_morador(id) and Partida.nivel_de_afinidade(id) == "inimigo":
		de_mal(id)
		return
	var conversa: Dictionary = Partida.proxima_conversa(id, vila.conversas[id])
	# Quem lembra do que você fez começa a mesma conversa de outro jeito.
	var fala: String = (Historia.filtrar(conversa.get("lembra", []), Partida.marcas) + [conversa])[0].fala
	rodada(id, fala, conversa.respostas, true)


# Uma rodada: a pessoa fala e você escolhe. Só na primeira o silêncio pesa: depois, você já respondeu.
func rodada(id: String, fala: String, respostas: Array, primeira: bool) -> void:
	var opcoes: Array[Dictionary] = []
	for resposta: Dictionary in Historia.filtrar(respostas, Partida.marcas):
		# Só dá para dar as moedas que se tem, mesmo se a conversa der errado.
		var gasto: int = mini(int(resposta.get("dinheiro", 0)), int(resposta.get("falha", {}).get("dinheiro", 0)))
		opcoes.append({"texto": com_a_chance(id, resposta), "acao": responder.bind(id, resposta), "ativa": Partida.dinheiro + gasto >= 0})
	if primeira:
		opcoes.append({"texto": textos.ignorar, "acao": ignorar.bind(id)})
	opcoes.append({"texto": textos.embora if primeira else textos.encerrar, "acao": deixar.bind(id), "sai": true})
	mostrar(id, fala, opcoes, (ignorar if primeira else deixar).bind(id))


func com_a_chance(id: String, resposta: Dictionary) -> String:
	if resposta.has("jeito"):
		return escrever_chance(id, resposta.texto, resposta.jeito)
	return resposta.texto + (Partida.chance_escrita(resposta) if resposta.has("falha") else "")


func escrever_chance(id: String, texto: String, jeito: String) -> String:
	return "%s     (%s)" % [texto, textos.chances[jeito] % Partida.chance_do_jeito(jeito, id)]


# "calou" é o que acontece se o tempo acabar sem resposta.
func mostrar(id: String, fala: String, opcoes: Array[Dictionary], calou: Callable) -> void:
	var segundos: float = Som.falar(voz(id), fala)
	if boneco(id):
		vila.gestos.falar(boneco(id))
	if opcoes.size() < CABEM:  # a de ir embora continua sendo a última
		for a_mais: Dictionary in vila.perigo.rixa.opcao(figurante if is_instance_valid(figurante) else boneco(id)):
			opcoes.insert(opcoes.size() - 1, a_mais)
	vila.painel.mostrar(nome(id), fala + ("\n\n" + como_vai(id) if e_morador(id) else ""), opcoes)
	vila.painel.ajudar(textos.ajuda.format({"n": opcoes.size()}))
	vila.painel.esperar(segundos + Prosa.paciencia(fala, Partida.afinidade(id)), calou)


# --- Responder ---------------------------------------------------------------

func responder(id: String, resposta: Dictionary) -> void:
	var antes: int = Partida.dinheiro
	var efeito: Dictionary = Partida.responder(id, resposta)
	tinir(antes)
	# O que a pessoa responde pode trazer outra rodada: a lista "respostas" dentro da resposta.
	if efeito.has("respostas"):
		rodada(id, efeito.fim, efeito.respostas, false)
	else:
		seguir(id, efeito.fim)


# O silêncio também é resposta: o assunto passa, e a pessoa repara.
func ignorar(id: String) -> void:
	Partida.ignorar(id)
	vila.despedir_falando(boneco(id), voz(id), frases(id).ignorar)


# Encerrar no meio não gasta o assunto: ele espera por você.
func deixar(id: String) -> void:
	vila.despedir_falando(boneco(id), voz(id), frases(id).deixado)


# A pessoa disse o que tinha a dizer. Se ainda há o que fazer com ela, a conversa continua. Senão, acaba sozinha.
func seguir(id: String, fala: String) -> void:
	var opcoes: Array[Dictionary] = []
	if e_morador(id):
		opcoes = caminhos(id)
	if opcoes.is_empty():
		vila.despedir_falando(boneco(id), voz(id), fala)
		return
	opcoes.append({"texto": textos.embora, "acao": vila.fechar_painel, "sai": true})
	mostrar(id, fala, opcoes, vila.fechar_painel)


func tinir(antes: int) -> void:
	if Partida.dinheiro != antes:
		Som.tocar("moeda")
	vila.perigo.policiar()


# --- Conversa solta ----------------------------------------------------------

# Sem assunto marcado: o que dá para pedir, tentar ou oferecer.
func solta(id: String, fala: String, alguem: Node3D = null) -> void:
	if vila.preconceito.atalhar(id, alguem):
		return
	chegar(id, alguem)
	if Partida.nivel_de_afinidade(id) == "inimigo":
		de_mal(id)
	else:
		seguir(id, fala)


func tem_caminho(id: String) -> bool:
	return Partida.nivel_de_afinidade(id) == "inimigo" and not "perdao:" + id in Partida.feito_hoje \
		or caminhos(id).any(func(opcao: Dictionary) -> bool: return opcao.get("ativa", true))


func caminhos(id: String) -> Array[Dictionary]:
	var opcoes: Array[Dictionary] = []
	if id == "Joao" and vila.joao.espera_pergunta():
		opcoes.append({"texto": vila.joao.textos.depois, "acao": perguntar_o_resto})
	var favor: Dictionary = vila.moradas.favor_daqui(id)
	if favor and favor.has("intimidade") and Partida.favor == "":
		opcoes.append({"texto": textos.favor.format({"nome": apelido(id)}), "acao": vila.moradas.pedir.bind(favor)})
	for degrau: String in ["amigo", "compadre"]:
		var pedido: Dictionary = frases(id).pedidos[degrau]
		var dias: int = Partida.dias_para_pedir(id, degrau)
		if not Partida.tem_afinidade(id, degrau):
			# Mostra só o próximo degrau, para dar vontade de chegar lá.
			opcoes.append({"texto": "%s     (%s)" % [pedido.texto, textos.so_para[degrau]], "ativa": false, "acao": vila.fechar_painel})
			break
		var quando: String = "" if dias == 0 else "     (%s)" % (textos.amanha if dias == 1 else textos.daqui_a.format({"dias": dias}))
		opcoes.append({"texto": pedido.texto + quando, "ativa": dias == 0, "acao": pedir.bind(id, degrau, pedido)})
	opcoes.append_array(vila.vida.opcoes_da_prosa(id))
	opcoes.append_array(vila.caminhos.opcoes_da_prosa(id))
	opcoes.append_array(vila.borboleta.socorro.caminhos(id))
	if not "jeito:" + id in Partida.feito_hoje:
		for jeito: String in textos.jeitos:
			opcoes.append({"texto": escrever_chance(id, textos.jeitos[jeito], jeito), "acao": tentar.bind(id, jeito)})
	opcoes.append_array(vila.politica.caminhos(id))
	# Se nada disso serve agora, não há o que escolher.
	if not opcoes.any(func(opcao: Dictionary) -> bool: return opcao.get("ativa", true)):
		opcoes.clear()
	else:  # perguntar de quem a pessoa gosta é bom, mas sozinho não prende ninguém num painel
		opcoes.append_array(vila.afetos.opcoes_da_prosa(id))
	return opcoes


# Quem desmascarou Seu João conserta com a pergunta que ele mais gosta de ouvir.
func perguntar_o_resto() -> void:
	Partida.ouvir_conto("perguntou")
	seguir("Joao", vila.joao.textos.curou)


func pedir(id: String, degrau: String, pedido: Dictionary) -> void:
	var antes: int = Partida.dinheiro
	Partida.pedir_a(id, degrau, pedido)
	tinir(antes)
	seguir(id, pedido.fim)


func tentar(id: String, jeito: String) -> void:
	var antes: int = Partida.dinheiro
	var deu: bool = Partida.falar_solto(jeito, id)
	tinir(antes)
	var fala: String = frases(id)[jeito]["sim" if deu else "nao"]
	if Partida.nivel_de_afinidade(id) == "inimigo":
		vila.despedir_falando(boneco(id), voz(id), fala)  # acabou a conversa, e não foi você quem acabou
	else:
		seguir(id, fala)


# --- Quem não quer ver você --------------------------------------------------

func de_mal(id: String) -> void:
	var fala: String = vila.moradas.fichas[id].falas.frio if vila.moradas.fichas.has(id) else frases(id).ignorar
	var opcoes: Array[Dictionary] = []
	if not "perdao:" + id in Partida.feito_hoje:
		opcoes.append({"texto": escrever_chance(id, textos.desculpa, "convencer"), "acao": desculpar.bind(id)})
	if not "jeito:" + id in Partida.feito_hoje:
		opcoes.append({"texto": escrever_chance(id, textos.jeitos.intimidar, "intimidar"), "acao": tentar.bind(id, "intimidar")})
	opcoes.append_array(vila.borboleta.socorro.caminhos(id))
	opcoes.append_array(vila.politica.caminhos(id))  # com um inimigo também se negocia
	if opcoes.is_empty():
		vila.despedir_falando(boneco(id), voz(id), fala)
		return
	opcoes.append({"texto": textos.embora, "acao": vila.fechar_painel, "sai": true})
	mostrar(id, fala, opcoes, vila.fechar_painel)


func desculpar(id: String) -> void:
	vila.despedir_falando(boneco(id), voz(id), textos.perdao["sim" if Partida.pedir_perdao(id) else "nao"])
