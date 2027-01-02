extends Node3D
# As 66 casas: quem mora em cada uma, quem atende à porta e o que acontece lá dentro.
# A visita inteira corre no painel. A sala em 3D vem numa etapa seguinte.
# recorta vila/moradas.gd: instalar quem_mora_junto quem_atende quando opcao escrever contar perguntar resolver mudar uma_vez_por_dia
# recorta vila/moradas.gd: acolhida receber como_vai dizer_na_porta pedir_para_entrar engrossar errar_de_casa falar responder mostrar
# recorta vila/moradas.gd: favor_na_mao favor_daqui oferecer_ajuda pedir para_quem_recebe posicao_na_fila

const Convivio = preload("res://regras/convivio.gd")
const Vida = preload("res://regras/vida.gd")
const Crimes = preload("res://regras/crimes.gd")
const FLAGRANTE := 0.45  # a chance de o dono voltar enquanto o médico mexe no que não é seu
const CASA_DO_BENTO := 6

var vila: Node3D
var textos: Dictionary
var tudo: Dictionary
var fichas := {}
var portas := {}  # o número da casa de cada um
var dentro := ""
var dono: Node3D
var companheiro: Node3D
var id_do_companheiro := ""
var bem_vindo := false
var objeto := {}


func comecar(dona: Node3D) -> void:
	vila = dona
	tudo = JSON.parse_string(FileAccess.get_file_as_string("res://textos/moradas.json"))
	textos = tudo.textos
	fichas = {}
	portas = {}
	dentro = ""
	if Partida.favor != "" and not Vida.favor_vale(Partida, favor_na_mao()):
		Partida.favor = ""
	for id: String in tudo.moradores:
		var ficha: Dictionary = tudo.moradores[id]
		ficha.nome = ficha.get("nome", vila.textos.nomes.get(id, vila.ficha_de(id).get("nome", id)))
		ficha.apelido = ficha.nome.split(",")[0]
		ficha.voz = ficha.nome
		morar(id, ficha)
	for id: String in Vida.ler().vindos:
		if Vida.mora(Partida, id):
			var ficha: Dictionary = Vida.ler().vindos[id].duplicate()
			ficha.apelido = ficha.nome
			ficha.voz = ficha.nome
			morar(id, ficha)
	var n := 0
	var com_nome: Array = Vida.casas_do_comeco().values()
	for i: int in vila.lugares.casas.size():
		if i == CASA_DO_BENTO or i in com_nome:
			continue
		if i in portas.values() or not Vida.mora(Partida, "vizinho_%d" % i):
			n += 1
			continue
		var modelo: Dictionary = tudo.vizinhos[n % tudo.vizinhos.size()]
		var ficha := modelo.duplicate()
		ficha.nome = modelo.nomes[n / tudo.vizinhos.size() % modelo.nomes.size()]
		ficha.apelido = ficha.nome
		por_na_casa("vizinho_%d" % i, ficha, i)
		n += 1


func morar(id: String, ficha: Dictionary) -> void:
	if ficha.get("vida", {}).has("trabalho"):
		ficha.sai = ficha.vida.trabalho.quando
	var casa: int = Vida.casa_de(Partida, id)
	if casa >= 0 and Vida.mora(Partida, id):
		por_na_casa(id, ficha, casa)
	else:
		ficha.dica = ""
		fichas[id] = ficha


func por_na_casa(id: String, ficha: Dictionary, casa: int) -> void:
	ficha.dica = textos.chamar.format({"nome": ficha.apelido})
	fichas[id] = ficha
	portas[id] = casa


# Como em vila/moradas.gd, sem o que ainda não existe aqui: obras, cenas, forró e gente no trabalho.
func em_casa(id: String) -> bool:
	if not fichas.has(id):  # Inácia, que segue a rotina do pai. No primeiro dia ela está com ele no consultório
		return Partida.dia == 1 or quando() in ["noite", "madrugada"]
	var ficha: Dictionary = fichas[id]
	if not Partida.vivo(id):
		return false
	if Partida.tem_paciente() and Partida.fila[0] == posicao_na_fila(id):
		return false
	if ficha.has("em_casa"):
		return quando() in ficha.em_casa
	return not quando() in ficha.get("sai", [])


func na_rua(id: String) -> Node3D:
	return vila.get_node("Moradores").get_node_or_null(id)


func chegar_perto(_pessoa: Node3D) -> void:
	pass


# --- Na porta ------------------------------------------------------------------

func chamar(id: String) -> void:
	id = quem_atende(id)
	vila.abrir_painel()
	if entregar_aqui(id):
		return
	if not em_casa(id):
		ninguem_responde(id, "vazia")
	elif Convivio.ocupado(id, Partida.dia, quando()):
		ninguem_responde(id, "invadiu")
	else:
		receber(id)


func ninguem_responde(id: String, como: String) -> void:
	var opcoes: Array[Dictionary] = [
		opcao(textos.opcoes.sem_licenca, entrar.bind(id, como)),
		opcao(textos.opcoes.recado, func() -> void:
			uma_vez_por_dia("recado:", id, {"intimidade": 3})
			dizer_na_porta(id, textos.recado, "Narrador")),
		opcao(textos.opcoes.embora, despedir.bind(id)).merged({"sai": true})]
	vila.painel.mostrar(fichas[id].nome, textos.vazia if como == "vazia" else textos.ocupado, opcoes)


func despedir(_id: String) -> void:
	vila.fechar_painel()


func forcar(id: String) -> void:
	mudar(id, {"honra": -6, "fama": -2, "suspeita": 20, "crime": "invasao", "intimidade": -20})
	vila.avisar(textos.forcou)
	dentro = id
	expulsar()


# --- Lá dentro -----------------------------------------------------------------

func entrar(id: String, como: String) -> void:
	dentro = ""
	vila.fechar_painel()
	dentro = id
	bem_vindo = como == "convidado"
	objeto = tudo.objetos[absi(id.hash()) % tudo.objetos.size()] if como == "vazia" else {}
	if not Partida.tem_paciente():
		Partida.relogio += Convivio.HORA_POR_VISITA
		Partida.feito_hoje.append("serao")
	vila.avisar(textos.entrou[como])
	var cenas := Convivio.cenas_para(tudo.cenas, dentro, como, quando(), Partida.marcas, Partida.vividas)
	var chance: float = {"convidado": 0.3, "vazia": 0.5, "invadiu": 1.0}[como]
	if not cenas.is_empty() and (cenas[0].has("quem") or Partida.dado.randf() < chance):
		viver(cenas[Partida.dado.randi() % cenas.size()])
	else:
		voltar_a_sala()


# O que dá para fazer na sala. Vem de novo sempre que um painel se fecha, até o doutor sair.
func voltar_a_sala() -> void:
	if dentro == "":
		return
	var opcoes: Array[Dictionary] = []
	var aqui: Dictionary = fichas[dentro]
	if objeto:
		if not "objeto:" + dentro in Partida.feito_hoje:
			opcoes.append(opcao(sem_tecla(objeto.dica), mexer))
		if Partida.aconteceu("cometeu_roubo", dentro, Crimes.DIAS_ENTRE_ROUBOS) == 0:
			opcoes.append(opcao(sem_tecla(vila.perigos.crimes.gaveta), roubar_gaveta))
	else:
		opcoes.append(opcao(sem_tecla(textos.falar.format({"nome": aqui.apelido})), falar))
		if bem_vindo and not "cafe:" + dentro in Partida.feito_hoje:
			opcoes.append(opcao(sem_tecla(textos.cachaca if aqui.get("cachaca", false) else textos.cafe), tomar_cafe))
	opcoes.append(opcao(sem_tecla(textos.sair), sair).merged({"sai": true}))
	vila.abrir_painel()
	vila.painel.mostrar(aqui.nome, "", opcoes)


# As dicas começam com a tecla: "E   Falar com Zefa". Num botão ela não faz sentido.
func sem_tecla(texto: String) -> String:
	return texto.trim_prefix("E").strip_edges()


func viver(cena: Dictionary) -> void:
	Partida.vividas.append(cena.id)
	vila.abrir_painel()
	contar(cena.fala, dentro)
	perguntar(dentro, cena.fala, cena.respostas, depois_da_escolha, not cena.has("quem"))


func depois_da_escolha(resultado: Dictionary) -> void:
	match resultado.get("depois", ""):
		"sai":
			sair()
		"briga":
			expulsar()
		_:
			bem_vindo = Partida.intimidade.get(dentro, 0) > -15
			vila.fechar_painel()


func mexer() -> void:
	Partida.feito_hoje.append("objeto:" + dentro)
	contar(objeto.fala, dentro)
	perguntar(dentro, objeto.fala, objeto.respostas, func(_resultado: Dictionary) -> void:
		if Partida.dado.randf() < FLAGRANTE:
			flagrar()
		else:
			vila.fechar_painel(), true)


# Ninguém em casa, e a gaveta não tem chave. Se o dono chega no meio, ele vê.
func roubar_gaveta() -> void:
	var quanto := Partida.dado.randi_range(Crimes.RENDE_DA_CASA.x, Crimes.RENDE_DA_CASA.y)
	var visto: bool = Partida.dado.randf() < FLAGRANTE
	Partida.dinheiro += quanto
	Som.tocar("moeda")
	Partida.cometer("roubo", dentro, visto)
	Partida.aproximar(dentro, -25 if visto else -8)
	vila.avisar(vila.perigos.crimes.gavetou.format({"n": "1 moeda" if quanto == 1 else "%d moedas" % quanto}))
	if visto:
		flagrar()
	else:
		voltar_a_sala()


func flagrar() -> void:
	objeto = {}
	Som.tocar("porta_abre")
	if Partida.intimidade.get(dentro, 0) >= 45:
		mudar(dentro, {"intimidade": 4})
		bem_vindo = true
		contar(textos.flagra.amigo, dentro)
		mostrar(escrever(textos.flagra.amigo, dentro))
	else:
		contar(textos.flagra.outro, dentro)
		perguntar(dentro, textos.flagra.outro, textos.flagra.respostas, depois_da_escolha, true)


# Por enquanto todo mundo usa a vassoura. A briga com as mãos vem com a etapa das lutas.
func expulsar() -> void:
	vila.abrir_painel()
	Partida.conviver(dentro, {"vida": -8})
	Som.tocar("golpe")
	contar(textos.vassoura, dentro)
	var opcoes: Array[Dictionary] = [opcao(textos.opcoes.seguir, sair)]
	vila.painel.mostrar(fichas[dentro].nome, escrever(textos.vassoura, dentro), opcoes)


func tomar_cafe() -> void:
	var id := dentro
	var tem_cachaca: bool = fichas[id].get("cachaca", false)
	uma_vez_por_dia("cafe:", id, {"intimidade": 9, "vida": 0 if tem_cachaca else 10, "fome": 15, "sede": -5 if tem_cachaca else 20})
	if tem_cachaca:
		Partida.embriaguez = minf(Partida.embriaguez + 0.3, 0.95)
	var fala: String = fichas[id].cafe[Partida.dia % 2]
	Som.falar(fichas[id].voz, fala)
	var opcoes: Array[Dictionary] = [opcao(textos.opcoes.seguir, func() -> void:
		var favor := favor_daqui()
		if favor and Partida.favor == "":
			pedir(favor)
		else:
			vila.fechar_painel())]
	vila.painel.mostrar(fichas[id].nome, fala, opcoes)


func sair() -> void:
	dentro = ""
	objeto = {}
	vila.fechar_painel()


# --- Favores -------------------------------------------------------------------

# Quem espera a encomenda recebe na porta de casa.
func entregar_aqui(id: String) -> bool:
	var favor := favor_na_mao()
	if favor.is_empty() or favor.leva_a != id:
		return false
	if not em_casa(id):
		return false
	Som.falar(fichas[id].voz, favor.chega)
	perguntar(id, favor.chega, favor.respostas.map(para_quem_recebe), func(resultado: Dictionary) -> void:
		if not resultado.is_empty():
			mudar(favor.quem, {"intimidade": resultado.de_quem_pediu})
			Partida.favores.append(favor.id)
			Partida.favor = ""
		vila.fechar_painel())
	return true
