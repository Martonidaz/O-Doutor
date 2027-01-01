extends Node
# As telas da receita inventada: escolher os ingredientes, dar nome, guardar no caderno e preparar.
# As contas ficam em regras/receitas.gd e regras/partida.gd. As frases, em textos/receitas.json.

const Receitas = preload("res://regras/receitas.gd")

var vila: Node3D
var textos: Dictionary
var escolhidos: Array = []
var sugestao := 0


func comecar(dona: Node3D) -> void:
	vila = dona
	textos = JSON.parse_string(FileAccess.get_file_as_string("res://textos/receitas.json"))


# O que a bancada mostra a mais, depois dos três preparos de sempre.
func opcoes_da_bancada() -> Array[Dictionary]:
	return [
		{"texto": textos.bancada.criar, "ativa": Partida.receitas.size() < Receitas.NO_CADERNO,
			"acao": func() -> void:
				escolhidos = []
				criar()},
		{"texto": textos.bancada.caderno.format({"quantas": Partida.receitas.size(), "cabem": Receitas.NO_CADERNO}),
			"acao": abrir}]


# --- Inventar ----------------------------------------------------------------

func criar(foco := 0) -> void:
	var frases: Dictionary = textos.criar
	var opcoes: Array[Dictionary] = []
	var ids := Partida.ingredientes_a_mao()
	for i in ids.size():
		var nome := nome_do(ids[i])
		opcoes.append({"texto": frases.marcado.format({"nome": nome}) if ids[i] in escolhidos else nome,
			"ativa": ids[i] in escolhidos or Receitas.mexer(escolhidos, ids[i]) != escolhidos,
			"acao": func() -> void:
				escolhidos = Receitas.mexer(escolhidos, ids[i])
				criar(i)})
	opcoes.append({"texto": frases.misturar, "ativa": Partida.pode_misturar(escolhidos), "acao": dar_nome})
	opcoes.append({"texto": frases.voltar, "acao": vila.abrir_bancada})
	var linhas: Array = escolhidos.map(dica_do) if escolhidos else [frases.vazio]
	var custo := Receitas.custo(escolhidos)
	linhas.append(frases.custo.format({"custo": gasto(custo.moedas, custo.ervas), "rende": quantos(Partida.rendimento(), "garrafa"),
		"tem": gasto(Partida.dinheiro, Partida.mala.ervas)}))
	vila.painel.mostrar(frases.titulo, "\n".join(linhas), opcoes, 2, foco)


func dar_nome() -> void:
	var frases: Dictionary = textos.nome
	var opcoes: Array[Dictionary] = [
		{"texto": frases.guardar, "acao": guardar},
		{"texto": frases.outro, "acao": func() -> void:
			sugestao += 1
			dar_nome()},
		{"texto": frases.voltar, "acao": criar}]
	vila.painel.mostrar(frases.titulo, frases.texto.format({"ingredientes": lista(escolhidos)}), opcoes)
	vila.painel.pedir_nome(textos.sugestoes[sugestao % textos.sugestoes.size()], Receitas.TAMANHO_DO_NOME, guardar)
	if Controle.ligado:
		vila.painel.ajudar(Controle.no_aparelho(tr("Para escrever outro nome, suba até ele e aperte A.")))


func guardar() -> void:
	var receita := Partida.criar_receita(vila.painel.nome_escrito(), escolhidos)
	if receita.is_empty():
		return  # sem nome não há rótulo: a tela continua aberta
	sugestao += 1
	preparar(receita)


func preparar(receita: Dictionary) -> void:
	await vila.misturar_na_mesa(Receitas.custo(receita.ingredientes).ervas > 0)
	Partida.preparar_receita(receita)
	vila.arrumar_prateleira()
	ver(receita)


# --- O caderno ---------------------------------------------------------------

func abrir() -> void:
	var frases: Dictionary = textos.caderno
	var opcoes: Array[Dictionary] = []
	for receita in Partida.receitas:
		opcoes.append({"texto": com_nome(frases.linha.format({"garrafas": receita.garrafas}), receita), "acao": ver.bind(receita)})
	opcoes.append({"texto": frases.voltar, "acao": vila.abrir_bancada})
	vila.painel.mostrar(frases.titulo, frases.texto if Partida.receitas else frases.vazio, opcoes)


func ver(receita: Dictionary, certeza := false) -> void:
	var frases: Dictionary = textos.receita
	var custo := Receitas.custo(receita.ingredientes)
	var opcoes: Array[Dictionary] = [
		{"texto": frases.preparar.format({"rende": quantos(Partida.rendimento(), "garrafa"), "custo": gasto(custo.moedas, custo.ervas)}),
			"ativa": Partida.pode_misturar(receita.ingredientes), "acao": preparar.bind(receita)},
		{"texto": frases.voltar, "acao": abrir},
		{"texto": frases.certeza if certeza else frases.riscar, "acao": riscar.bind(receita) if certeza else ver.bind(receita, true)}]
	var linhas: Array[String] = [
		frases.leva.format({"ingredientes": lista(receita.ingredientes)}),
		textos.efeitos[efeito_conhecido(receita)],
		(frases.usos if receita.usos > 0 else frases.sem_uso).format(receita),
		frases.contas.format({"garrafas": quantos(receita.garrafas, "garrafa"), "preco": Partida.preco_da_receita(receita)})]
	vila.painel.mostrar(receita.nome, "\n\n".join(linhas), opcoes, 1, 1 if certeza else 0)


func riscar(receita: Dictionary) -> void:
	Partida.receitas.erase(receita)
	vila.arrumar_prateleira()
	abrir()


# --- Palavras ----------------------------------------------------------------

func efeito_conhecido(receita: Dictionary) -> String:
	if not Partida.conhece(receita):
		return "duvida"
	var efeito := Receitas.efeito(receita.ingredientes)
	return efeito if efeito else "nada"


# Quem não estudou plantas chama as do sertão pelo que vê, e não pelo nome.
func desconhece(id: String) -> bool:
	return textos.ingredientes[id].has("duvida") and Partida.nivel("plantas") < 2


func nome_do(id: String) -> String:
	return textos.ingredientes[id]["duvida" if desconhece(id) else "nome"]


func dica_do(id: String) -> String:
	return textos.dica_da_duvida if desconhece(id) else textos.ingredientes[id].dica


func lista(ids: Array) -> String:
	return ", ".join(ids.map(nome_do)).to_lower()


static func quantos(n: int, coisa: String) -> String:
	return "%d %s" % [n, coisa if n == 1 else coisa + "s"]


static func gasto(moedas: int, ervas: int) -> String:
	return quantos(moedas, "moeda") + " e " + quantos(ervas, "erva")


# O nome é do jogador e pode ter chaves: entra por último, para não ser lido como parte do modelo.
static func com_nome(frase: String, receita: Dictionary) -> String:
	return frase.replace("{nome}", receita.nome)
