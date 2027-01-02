extends Node
# O que um doutor faz pelo outro: dar e trocar coisas, falar bem dele ao povo, assumir a culpa dele.
# E de quem cada morador gosta mais. As contas estão em regras/trocas.gd e regras/companhia.gd.
# Este nó vive dentro de Rede, com o nome Tratos.

const Trocas = preload("res://regras/trocas.gd")
const Companhia = preload("res://regras/companhia.gd")
const POR_PAGINA := 7
const ESPERA := 60.0  # segundos até uma proposta sem resposta voltar para o bolso

var rede: Node
var textos: Dictionary
var proximo := 1
var na_mesa := {}  # número da proposta: o que saiu do meu bolso e espera resposta
var recebidas := {}  # quem propôs: a proposta dele, à espera da minha resposta
var aceitas := {}  # "quem propôs:número": o que eu já pus na mesa para fechar
var bolso_dele: Array[Dictionary] = []  # o que o outro tem para trocar
var preferidos := {}  # o morador e de quem ele gosta mais, para avisar quando muda


func _ready() -> void:
	rede = get_parent()
	textos = rede.textos.tratos


func _process(delta: float) -> void:
	for numero: int in na_mesa.keys():
		na_mesa[numero].falta -= delta
		if na_mesa[numero].falta <= 0.0:
			desistir(numero)
			rede.anunciar(textos.sem_resposta)


func nome_de(quem: int) -> String:
	return rede.outros[quem].nome if rede.outros.has(quem) else rede.Regras.NOME_COMUM


# --- O painel ----------------------------------------------------------------

func mostrar(quem: int, texto: String, opcoes: Array[Dictionary]) -> void:
	var aqui: Node3D = rede.vila()
	if aqui == null or not rede.outros.has(quem):
		if aqui:
			aqui.fechar_painel()
		return
	aqui.painel.mostrar(nome_de(quem), texto, opcoes)


func abrir(quem: int) -> void:
	var aqui: Node3D = rede.vila()
	var ele: Dictionary = rede.outros.get(quem, {})
	if ele.is_empty():
		aqui.fechar_painel()
		return
	var opcoes: Array[Dictionary] = []
	if recebidas.has(quem):
		opcoes.append({"texto": textos.ver_proposta, "acao": ver_proposta.bind(quem)})
	opcoes.append({"texto": textos.falar, "acao": rede.frases.bind(quem)})
	opcoes.append({"texto": textos.dar, "acao": escolher_bem.bind(quem, {}, 0, false)})
	opcoes.append({"texto": textos.trocar, "acao": pedir_o_bolso.bind(quem)})
	var custo := Companhia.custo_de_falar_bem(ele.suspeita)
	var chance := Companhia.chance_de_falar_bem(Partida.fama, Partida.honra, ele.suspeita)
	opcoes.append({"texto": textos.falar_bem.format({"nome": ele.nome, "chance": chance, "ganho": Companhia.ganho_de_fama(Partida.fama, ele.fama), "custo": custo}),
		"ativa": Companhia.pode_falar_bem(Partida.fama, ele.fama) and not ja_intercedi(quem), "acao": falar_bem.bind(quem)})
	var culpa := Companhia.culpa_que_passa(ele.suspeita)
	opcoes.append({"texto": textos.culpa.format({"nome": ele.nome, "n": culpa}), "ativa": culpa > 0 and not ja_intercedi(quem), "acao": assumir_a_culpa.bind(quem)})
	opcoes.append({"texto": rede.textos.fechar, "acao": aqui.fechar_painel, "sai": true})
	mostrar(quem, textos.como_esta.format({"fama": ele.fama, "suspeita": ele.suspeita}) + quem_prefere(quem), opcoes)


func fechar_com(texto: String) -> void:
	var aqui: Node3D = rede.vila()
	if aqui:
		aqui.fechar_painel()
		aqui.noticias.text = texto


# --- Dar e trocar ------------------------------------------------------------

func nome_do_bem(bem: Dictionary) -> String:
	if bem.is_empty():
		return textos.nada
	match bem.tipo:
		"dinheiro":
			return textos.moeda if bem.n == 1 else textos.moedas.format(bem)
		"item":
			return load("res://menu/menu.gd").ITENS.get(bem.id, bem.id)
		"produto":
			var aqui: Node3D = rede.vila()
			return quantia(bem.n, aqui.propriedade.textos.produtos.get(bem.id, bem.id) if aqui else bem.id)
	return quantia(bem.n, textos.coisas.get(bem.id if bem.tipo == "mala" else bem.tipo, bem.id))


func quantia(n: int, nome: String) -> String:
	return (textos.unidade if n == 1 else textos.quantia).format({"n": n, "nome": nome})


# Escolhe o que sai do meu bolso. Com "pede", é a segunda metade de uma troca.
func escolher_bem(quem: int, pede: Dictionary, pagina: int, troca: bool) -> void:
	var opcoes: Array[Dictionary] = []
	for bem: Dictionary in Trocas.bens(Partida):
		opcoes.append({"texto": nome_do_bem(bem), "acao": escolher_quanto.bind(bem, func(certo: Dictionary) -> void: propor(quem, certo, pede),
			escolher_bem.bind(quem, pede, pagina, troca), quem)})
	listar(quem, textos.o_que_oferece.format({"pede": nome_do_bem(pede)}) if troca else textos.o_que_da, opcoes, pagina,
		func(outra: int) -> void: escolher_bem(quem, pede, outra, troca))


func listar(quem: int, texto: String, opcoes: Array[Dictionary], pagina: int, abrir_em: Callable) -> void:
	if opcoes.is_empty():
		texto = textos.vazio
	if opcoes.size() > POR_PAGINA + 1:
		var paginas := ceili(opcoes.size() / float(POR_PAGINA))
		opcoes = opcoes.slice(pagina % paginas * POR_PAGINA, (pagina % paginas + 1) * POR_PAGINA)
		opcoes.append({"texto": textos.mais, "acao": abrir_em.bind((pagina + 1) % paginas)})
	opcoes.append({"texto": rede.textos.voltar, "acao": abrir.bind(quem), "sai": true})
	mostrar(quem, texto, opcoes)


func escolher_quanto(bem: Dictionary, pronto: Callable, voltar: Callable, quem: int) -> void:
	if bem.n == 1:
		pronto.call(bem)
		return
	var opcoes: Array[Dictionary] = []
	for n: int in Trocas.quantias(bem.n):
		var certo := {"tipo": bem.tipo, "id": bem.id, "n": n}
		opcoes.append({"texto": nome_do_bem(certo), "acao": pronto.bind(certo)})
	opcoes.append({"texto": rede.textos.voltar, "acao": voltar, "sai": true})
	mostrar(quem, textos.quanto, opcoes)


# Para propor uma troca é preciso saber o que o outro tem. Ele responde com a lista, e o painel abre quando ela chega.
func pedir_o_bolso(quem: int) -> void:
	mostrar(quem, textos.esperando_lista, [{"texto": rede.textos.voltar, "acao": abrir.bind(quem), "sai": true}] as Array[Dictionary])
	o_que_voce_tem.rpc_id(quem)


@rpc("any_peer", "call_remote", "reliable")
func o_que_voce_tem() -> void:
	if rede.outros.has(multiplayer.get_remote_sender_id()):
		isto_eu_tenho.rpc_id(multiplayer.get_remote_sender_id(), Trocas.bens(Partida))


@rpc("any_peer", "call_remote", "reliable")
func isto_eu_tenho(bens: Array) -> void:
	var quem := multiplayer.get_remote_sender_id()
	var aqui: Node3D = rede.vila()
	if aqui == null or not aqui.painel.visible or aqui.painel.get_node("%Texto").text != textos.esperando_lista:
		return  # ele já fechou o painel
	bolso_dele.assign(bens.slice(0, 200).filter(Trocas.serve))
	escolher_pedido(quem, 0)


func escolher_pedido(quem: int, pagina: int) -> void:
	var opcoes: Array[Dictionary] = []
	for bem in bolso_dele:
		opcoes.append({"texto": nome_do_bem(bem), "ativa": Trocas.cabe(bem, Partida), "acao": escolher_quanto.bind(bem,
			func(certo: Dictionary) -> void: escolher_bem(quem, certo, 0, true), escolher_pedido.bind(quem, pagina), quem)})
	listar(quem, textos.o_que_pede.format({"nome": nome_de(quem)}), opcoes, pagina, func(outra: int) -> void: escolher_pedido(quem, outra))


# O que se oferece sai do bolso na hora, para não ser gasto enquanto o outro pensa.
func propor(quem: int, da: Dictionary, pede: Dictionary) -> void:
	if not rede.outros.has(quem) or not Trocas.tem(da, Partida):
		fechar_com(textos.nao_deu)
		return
	Trocas.tirar(da, Partida)
	arrumar()
	na_mesa[proximo] = {"quem": quem, "da": da, "pede": pede, "falta": ESPERA}
	receber_proposta.rpc_id(quem, proximo, da, pede)
	proximo += 1
	fechar_com((textos.deu if pede.is_empty() else textos.propos).format({"nome": nome_de(quem), "da": nome_do_bem(da), "pede": nome_do_bem(pede)}))


@rpc("any_peer", "call_remote", "reliable")
func receber_proposta(numero: int, da: Dictionary, pede: Dictionary) -> void:
	var quem := multiplayer.get_remote_sender_id()
	if not rede.outros.has(quem) or not Trocas.serve(da) or not (pede.is_empty() or Trocas.serve(pede)):
		return
	if not Trocas.cabe(da, Partida):
		responder.rpc_id(quem, numero, false)
		return
	if pede.is_empty():  # presente não pede resposta
		aceitas["%d:%d" % [quem, numero]] = {"da": da, "pede": {}}
		responder.rpc_id(quem, numero, true)
		return
	if recebidas.has(quem):
		responder.rpc_id(quem, recebidas[quem].numero, false)
	recebidas[quem] = {"numero": numero, "da": da, "pede": pede}
	rede.anunciar(textos.chegou_proposta.format({"nome": nome_de(quem)}))
	if is_instance_valid(rede.corpos.get(quem)):
		rede.corpos[quem].falar(textos.proposta_curta.format({"da": nome_do_bem(da), "pede": nome_do_bem(pede)}))


func ver_proposta(quem: int) -> void:
	var proposta: Dictionary = recebidas.get(quem, {})
	if proposta.is_empty():
		abrir(quem)
		return
	mostrar(quem, textos.proposta.format({"nome": nome_de(quem), "da": nome_do_bem(proposta.da), "pede": nome_do_bem(proposta.pede)}), [
		{"texto": textos.aceitar, "ativa": Trocas.tem(proposta.pede, Partida) and Trocas.cabe(proposta.da, Partida), "acao": decidir.bind(quem, true)},
		{"texto": textos.recusar, "acao": decidir.bind(quem, false)},
		{"texto": rede.textos.voltar, "acao": abrir.bind(quem), "sai": true}] as Array[Dictionary])


func decidir(quem: int, sim: bool) -> void:
	var proposta: Dictionary = recebidas.get(quem, {})
	recebidas.erase(quem)
	if proposta.is_empty() or not rede.outros.has(quem):
		fechar_com(textos.nao_deu)
		return
	sim = sim and Trocas.tem(proposta.pede, Partida) and Trocas.cabe(proposta.da, Partida)
	if sim:
		Trocas.tirar(proposta.pede, Partida)
		arrumar()
		aceitas["%d:%d" % [quem, proposta.numero]] = proposta
	responder.rpc_id(quem, proposta.numero, sim)
	fechar_com("" if sim else textos.voce_recusou)


# Quem propôs fecha a conta: só ele sabe se a proposta ainda está de pé.
@rpc("any_peer", "call_remote", "reliable")
func responder(numero: int, sim: bool) -> void:
	var quem := multiplayer.get_remote_sender_id()
	var trato: Dictionary = na_mesa.get(numero, {})
	if trato.is_empty() or trato.quem != quem:
		fechar_trato.rpc_id(quem, numero, false)
		return
	na_mesa.erase(numero)
	if not sim:
		Trocas.por(trato.da, Partida)
		arrumar()
		rede.anunciar(textos.recusou.format({"nome": nome_de(quem)}))
		return
	Trocas.por(trato.pede, Partida)
	arrumar()
	fechar_trato.rpc_id(quem, numero, true)
	if not trato.pede.is_empty():
		Som.tocar("moeda")
		rede.anunciar(textos.fechou.format({"recebe": nome_do_bem(trato.pede)}))


@rpc("any_peer", "call_remote", "reliable")
func fechar_trato(numero: int, valeu: bool) -> void:
	var quem := multiplayer.get_remote_sender_id()
	var trato: Dictionary = aceitas.get("%d:%d" % [quem, numero], {})
	if trato.is_empty():
		return
	aceitas.erase("%d:%d" % [quem, numero])
	Trocas.por(trato.da if valeu else trato.pede, Partida)
	arrumar()
	if valeu:
		Som.tocar("moeda")
	rede.anunciar((textos.nao_deu if not valeu else textos.ganhou if trato.pede.is_empty() else textos.fechou).format({"nome": nome_de(quem), "recebe": nome_do_bem(trato.da)}))


func desistir(numero: int) -> void:
	Trocas.por(na_mesa[numero].da, Partida)
	na_mesa.erase(numero)
	arrumar()


# O que saiu da mão sai também do corpo e da rua.
func arrumar() -> void:
	var aqui: Node3D = rede.vila()
	if aqui:
		aqui.propriedade.mudou_de_dono()


func partiu(quem: int) -> void:
	recebidas.erase(quem)
	for numero: int in na_mesa.keys():
		if na_mesa[numero].quem == quem:
			desistir(numero)
	for qual: String in aceitas.keys():
		if qual.begins_with("%d:" % quem):
			Trocas.por(aceitas[qual].pede, Partida)
			aceitas.erase(qual)


func largar() -> void:
	for quem: int in rede.outros:
		partiu(quem)
	recebidas.clear()
	preferidos.clear()
	Partida.comprometidos = {}


# --- Interceder --------------------------------------------------------------

func chave(quem: int) -> String:
	return "interceder:" + rede.outros[quem].id


func ja_intercedi(quem: int) -> bool:
	return chave(quem) in Partida.feito_hoje


func falar_bem(quem: int) -> void:
	if not rede.outros.has(quem) or ja_intercedi(quem):
		return
	var ele: Dictionary = rede.outros[quem]
	var deu := randi_range(1, 100) <= Companhia.chance_de_falar_bem(Partida.fama, Partida.honra, ele.suspeita)
	var ganho := Companhia.ganho_de_fama(Partida.fama, ele.fama)
	Partida.feito_hoje.append(chave(quem))
	Partida.aplicar({"dinheiro": 0, "honra": 0, "fama": -Companhia.custo_de_falar_bem(ele.suspeita)})
	Partida.praticar("carisma", Partida.PONTOS_POR_USO)
	receber_ajuda.rpc_id(quem, ganho if deu else 0)
	fechar_com((textos.falou_bem if deu else textos.falou_em_vao).format(ele))


@rpc("any_peer", "call_remote", "reliable")
func receber_ajuda(ganho: int) -> void:
	var quem := multiplayer.get_remote_sender_id()
	if not rede.outros.has(quem):
		return
	if ganho > 0:
		ganho = mini(ganho, 15)
		Partida.aplicar({"dinheiro": 0, "honra": 0, "fama": ganho})
		esfriar(Companhia.alivio(ganho))
	rede.anunciar((textos.falaram_bem if ganho > 0 else textos.falaram_em_vao).format(rede.outros[quem]))


func esfriar(quanto: int) -> void:
	Partida.suspeita = maxi(0, Partida.suspeita - quanto)
	if rede.vila():
		rede.vila().perigo.policiar()


func assumir_a_culpa(quem: int) -> void:
	if not rede.outros.has(quem) or ja_intercedi(quem):
		return
	Partida.feito_hoje.append(chave(quem))
	dividir_a_culpa.rpc_id(quem)
	fechar_com(textos.assumiu.format(rede.outros[quem]))


# A conta é feita aqui, com a suspeita de agora, e quem assumiu recebe o que de fato saiu.
@rpc("any_peer", "call_remote", "reliable")
func dividir_a_culpa() -> void:
	var quem := multiplayer.get_remote_sender_id()
	if not rede.outros.has(quem):
		return
	var culpa := Companhia.culpa_que_passa(Partida.suspeita)
	esfriar(culpa)
	receber_a_culpa.rpc_id(quem, culpa)
	rede.anunciar(textos.assumiram.format(rede.outros[quem]))


@rpc("any_peer", "call_remote", "reliable")
func receber_a_culpa(culpa: int) -> void:
	if not rede.outros.has(multiplayer.get_remote_sender_id()):
		return
	Partida.levantar_suspeita(clampi(culpa, 0, 50))
	if rede.vila():
		rede.vila().perigo.policiar()


# --- O preferido -------------------------------------------------------------

# Quanto cada doutor é querido por esta pessoa. O número deste aparelho entra com os outros.
func afinidades(morador: String) -> Dictionary:
	var lista := {multiplayer.get_unique_id(): Partida.afinidade(morador)}
	for quem: int in rede.outros:
		lista[quem] = rede.outros[quem].gostam.get(morador, 0)
	return lista


func preferido(morador: String) -> int:
	return Companhia.preferido(afinidades(morador)) if Partida.vivo(morador) else 0


func quem_prefere(doutor: int) -> String:
	var aqui: Node3D = rede.vila()
	var nomes: Array = preferidos.keys().filter(func(morador: String) -> bool: return preferidos[morador] == doutor)
	if nomes.is_empty() or aqui == null:
		return ""
	return "\n" + textos.preferem.format({"nome": nome_de(doutor), "nomes": ", ".join(nomes.slice(0, 4).map(aqui.chamado))})


# A ficha de alguém mudou. Quem namora quem, e de quem cada um gosta mais?
func quem_mudou() -> void:
	var casados := {}
	for ele: Dictionary in rede.outros.values():
		if ele.namora != "":
			casados[ele.namora] = ele.nome
	Partida.comprometidos = casados
	var moradores := Partida.intimidade.duplicate()
	for ele: Dictionary in rede.outros.values():
		moradores.merge(ele.gostam)
	var primeira_vez := preferidos.is_empty()
	var agora := {}
	for morador: String in moradores:
		var quem := preferido(morador)
		if quem != 0:
			agora[morador] = quem
	var aqui: Node3D = rede.vila()
	for morador: String in agora:
		if not primeira_vez and aqui and agora[morador] != preferidos.get(morador, 0):
			rede.anunciar((textos.prefere_voce if agora[morador] == multiplayer.get_unique_id() else textos.prefere).format(
				{"morador": aqui.chamado(morador), "nome": nome_de(agora[morador])}))
	preferidos = agora
