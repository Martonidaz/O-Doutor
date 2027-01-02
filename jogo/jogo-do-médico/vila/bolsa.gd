extends Node
# Os painéis do dinheiro: a caderneta da Caixa Econômica, na coletoria, a casa comissária da vila e a praça do
# comércio da capital. As contas estão em regras/bolsa.gd, e os preços, em regras/mercado.gd.

const Comercio = preload("res://regras/comercio.gd")
const Mercado = preload("res://regras/mercado.gd")
const Regras = preload("res://regras/bolsa.gd")
const Dinheiro = preload("res://regras/dinheiro.gd")
const PARTES: Array[int] = [10, 50]  # de quanto em quanto se guarda e se tira
const LOTES: Array[int] = [1, 5]

var vila: Node3D
var comercio: Node3D
var textos: Dictionary


func comecar(dona: Node3D) -> void:
	vila = dona
	comercio = vila.comercio
	textos = JSON.parse_string(FileAccess.get_file_as_string("res://textos/mercado.json"))


# --- O que o resto da vila mostra --------------------------------------------

func noticia() -> String:
	var linhas := ""
	for recado: Dictionary in Partida.cofre.recados:
		linhas += "\n" + textos.recados[recado.chave].format({"valor": Dinheiro.escrever(recado.valor)})
	var saiu := Mercado.noticia(Partida)
	return linhas + ("\n" + textos.manha.format({"texto": textos.noticias[saiu]}) if saiu else "")


# A linha que explica por que hoje está mais caro. Sem nada a dizer, fica vazia.
func na_loja(id: String) -> String:
	var falados := Mercado.comentario(Comercio.a_venda(id), Partida)
	var partes := falados.keys().map(func(genero: String) -> String: return textos[falados[genero]][genero])
	return textos.loja.format({"lista": ", ".join(partes)}) if partes else ""


# --- O painel ----------------------------------------------------------------

func abrir(id: String, texto: String, opcoes: Array[Dictionary], foco := 0) -> void:
	vila.painel.mostrar(comercio.textos.lojas[id].placa, "\"%s\"\n\n%s" % [comercio.fala[id], texto], opcoes, 1, foco)


func bolso() -> String:
	return Dinheiro.escrever(Partida.dinheiro)


# O dono fala uma vez por dia de cada assunto: ninguém quer ouvir a mesma frase seis vezes.
func comentar(id: String, assunto: String) -> void:
	Som.tocar("moeda")
	var chave := "praca_%s_%s" % [id, assunto]
	if not chave in Partida.feito_hoje:
		Partida.feito_hoje.append(chave)
		comercio.dizer(id, textos.falas[id][assunto])


func balcao(id: String, foco := 0) -> void:
	var opcoes: Array[Dictionary] = [
		{"texto": textos.generos, "acao": lista.bind(id, "genero")},
		{"texto": textos.titulos, "acao": lista.bind(id, "titulo")},
	]
	if id == "comissaria":
		opcoes.append({"texto": textos.conta, "acao": conta})
	opcoes.append({"texto": textos.novidades, "acao": novidades.bind(id)})
	opcoes.append_array(comercio.pechincha_e_saida(id))
	abrir(id, textos[id + "_texto"].format({"comissao": roundi(Regras.COMISSAO[id] * 100), "bolso": bolso(),
		"guardado": Dinheiro.escrever(Regras.guardado(Partida))}), opcoes, foco)


func novidades(id: String) -> void:
	var partes: Array[String] = []
	for uma: Dictionary in Mercado.noticias(Partida, Partida.dia):
		var faz: int = Partida.dia - int(uma.dia)
		partes.append(textos["saiu_faz" if faz > 0 else "saiu_hoje"].format({"texto": textos.noticias[uma.id], "n": faz}))
	vila.painel.mostrar(textos.novidades, "\n\n".join(partes) if partes else textos.sem_novidade,
		[{"texto": vila.propriedade.textos.voltar, "acao": balcao.bind(id), "sai": true}] as Array[Dictionary])


# --- Gêneros e títulos -------------------------------------------------------

func rumo(qual: String) -> String:
	var antes := Mercado.preco(qual, Partida, Partida.dia - 7)
	var por_cento := roundi((Mercado.preco(qual, Partida, Partida.dia) - antes) * 100.0 / antes)
	if por_cento == 0:
		return textos.parado
	return textos["subiu" if por_cento > 0 else "desceu"].format({"n": absi(por_cento)})


func lista(id: String, tipo: String, foco := 0) -> void:
	var opcoes: Array[Dictionary] = []
	for qual: String in Mercado.LISTA:
		if Mercado.LISTA[qual].tipo != tipo:
			continue
		var tem := Regras.quantos(qual, Partida)
		opcoes.append({"texto": textos.linha.format({"nome": textos.nomes[qual], "preco": Dinheiro.escrever(Mercado.preco(qual, Partida, Partida.dia)),
			"rumo": rumo(qual), "tem": textos.tenho.format({"n": tem}) if tem > 0 else ""}), "acao": ficha.bind(id, qual, opcoes.size())})
	opcoes.append({"texto": vila.propriedade.textos.voltar, "acao": balcao.bind(id), "sai": true})
	vila.painel.mostrar(textos[tipo + "s"], textos[tipo + "s_texto"].format({"bolso": bolso()}), opcoes, 1, foco)


# "linha" é o lugar da coisa na lista, para voltar com o foco nela.
func ficha(id: String, qual: String, linha: int, foco := 0) -> void:
	var tem := Regras.quantos(qual, Partida)
	var opcoes: Array[Dictionary] = []
	for n: int in LOTES:
		opcoes.append({"texto": textos.comprar.format({"n": n, "valor": Dinheiro.escrever(Regras.para_comprar(qual, n, id, Partida))}),
			"ativa": Regras.pode_comprar(qual, n, id, Partida), "acao": func(onde: int) -> void:
				if Regras.comprar(qual, n, id, Partida):
					comentar(id, "comprou")
				ficha(id, qual, linha, onde)})
	opcoes.append({"texto": textos.vender.format({"n": 1, "valor": Dinheiro.escrever(Regras.para_vender(qual, 1, id, Partida))}),
		"ativa": tem > 0, "acao": vender.bind(id, qual, 1, linha)})
	if tem > 1:
		opcoes.append({"texto": textos.vender_tudo.format({"n": tem, "valor": Dinheiro.escrever(Regras.para_vender(qual, tem, id, Partida))}),
			"acao": vender.bind(id, qual, tem, linha)})
	for i in opcoes.size():
		opcoes[i].acao = opcoes[i].acao.bind(i)
	opcoes.append({"texto": vila.propriedade.textos.voltar, "acao": lista.bind(id, Mercado.LISTA[qual].tipo, linha), "sai": true})
	var semana: Array = range(7, -1, -1).map(func(ha: int) -> String: return str(Mercado.preco(qual, Partida, Partida.dia - ha)))
	var juro := ""
	if Mercado.LISTA[qual].has("juro"):
		juro = textos.juro.format({"juro": ("%.2f" % Mercado.LISTA[qual].juro).replace(".", "$") + "0"})
	vila.painel.mostrar(textos.nomes[qual], textos.ficha.format({"sobre": textos.sobre[qual], "juro": juro,
		"hoje": Dinheiro.escrever(Mercado.preco(qual, Partida, Partida.dia)), "media": Dinheiro.escrever(Mercado.media(qual, Partida)),
		"semana": ", ".join(semana), "bolso": bolso(),
		"posse": textos.nada_seu.format({"limite": Regras.LIMITE}) if tem == 0 else textos.posse.format({"n": tem,
			"custo": Dinheiro.escrever(Partida.cofre.custo[qual]), "venda": Dinheiro.escrever(Regras.para_vender(qual, tem, id, Partida))})}), opcoes, 1, foco)


func vender(onde: int, id: String, qual: String, n: int, linha: int) -> void:
	if Regras.vender(qual, n, id, Partida):
		comentar(id, "vendeu")
	ficha(id, qual, linha, onde)


# --- Guardar e tirar ---------------------------------------------------------

# Os botões de 5, 20, 50 e tudo. "acao" recebe quanto.
func partes(um: String, tudo: String, cabe: int, acao: Callable) -> Array[Dictionary]:
	var opcoes: Array[Dictionary] = []
	for n: int in PARTES:
		if n < cabe:
			opcoes.append({"texto": textos[um].format({"valor": Dinheiro.escrever(n)}), "acao": acao.bind(n)})
	opcoes.append({"texto": textos[tudo].format({"valor": Dinheiro.escrever(cabe)}), "ativa": cabe > 0, "acao": acao.bind(cabe)})
	return opcoes


func conta() -> void:
	var opcoes := partes("guardar", "guardar_tudo", Partida.dinheiro, func(n: int) -> void:
		if Regras.confiar(n, Partida):
			comentar("comissaria", "guardou")
		conta())
	opcoes.append_array(partes("tirar", "tirar_tudo", Partida.cofre.conta, func(n: int) -> void:
		if Regras.cobrar(n, Partida):
			comentar("comissaria", "tirou")
		conta()))
	opcoes.append({"texto": vila.propriedade.textos.voltar, "acao": balcao.bind("comissaria"), "sai": true})
	vila.painel.mostrar(textos.conta, textos.conta_texto.format({"conta": Dinheiro.escrever(Partida.cofre.conta), "bolso": bolso()}), opcoes)


# O decreto de 1874 deixava a coletoria servir de agência da Caixa onde não houvesse uma.
func porta_da_caixa() -> Dictionary:
	return {"texto": textos.caixa, "acao": caixa}


func caixa() -> void:
	var opcoes := partes("guardar", "guardar_tudo", Regras.cabe_na_caixa(Partida), func(n: int) -> void:
		if Regras.depositar(n, Partida):
			comentar("coletoria", "depositou")
		caixa())
	opcoes.append_array(partes("tirar", "tirar_tudo", Partida.cofre.caixa, func(n: int) -> void:
		var quando := Regras.retirar(n, Partida)
		if quando:
			comentar("coletoria", "retirou" if quando == "agora" else "amanha")
		caixa()))
	opcoes.append({"texto": vila.propriedade.textos.voltar, "acao": vila.propriedade.coletoria, "sai": true})
	vila.painel.mostrar(textos.caixa_titulo, textos.caixa_texto.format({"caixa": Dinheiro.escrever(Partida.cofre.caixa),
		"aviso": textos.aviso.format({"valor": Dinheiro.escrever(Partida.cofre.aviso)}) if Partida.cofre.aviso > 0 else "",
		"cabe": Dinheiro.escrever(Regras.POR_SEMANA - int(Partida.cofre.depositou)), "bolso": bolso()}), opcoes)
