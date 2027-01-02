extends RefCounted
# As contas da vila em comum: o que é de todos, o que mudou de um instante para o outro, e como juntar duas mudanças.
# Nada daqui abre conexão. Quem manda e recebe é rede/junta.gd.
# A ideia: ninguém manda "o dinheiro é 30". Manda "entraram 10". Assim duas compras ao mesmo tempo se somam, e nenhuma some.

# As variáveis da Partida que são da vila inteira. As que faltam aqui são do corpo e da mala de cada um.
const DE_TODOS: Array[String] = ["dia", "data", "ano", "relogio", "semente",
	"dinheiro", "honra", "fama",
	"fila", "vagas", "atendidos_hoje", "da_vez", "ultimo_tipo", "pendentes", "noticias", "prontuario", "retornos", "obitos",
	"pedidos_feitos", "consultas", "acertos", "tratados", "protegidos", "vendas_hoje", "vendas_ontem", "atendidos_ontem",
	"conversas", "intimidade", "feito_hoje", "vividas", "favores", "mentiras", "pedidos", "promessa", "povo", "contos",
	"inimigos", "fieis", "juras", "cobrancas",
	"marcas", "recados", "ultima_cena", "cidades_abertas", "cidades_vistas",
	"cronica", "ondas", "passaram", "teia", "ecos", "obras", "mudancas", "incendios", "acaso_de_hoje", "acasos_vistos",
	"missoes", "sabem", "boato", "rival", "politica", "cativeiro",
	"casa", "despensa", "descansando", "campo",
	"fisco"]  # o fisco é o último: pôr o dinheiro mexe na renda da semana
# As outras que vão para o arquivo são de cada um. Toda variável nova entra numa das duas listas: o teste cobra.
const DE_CADA_UM: Array[String] = ["vida", "fome", "sede", "doente", "cama", "asseio", "de_pijama", "ressaca", "aparencia", "chapeu_tirado", "pecas_vistas",
	"pontos", "capoeira", "mala", "maleta", "itens", "receitas", "arma", "chumbo", "brigas", "jogos", "suspeita", "acusacoes",
	"cidade", "mapa_visto", "jornada", "levando", "favor", "posses", "emprestados", "bichos", "amigos", "veiculos",
	"avisos", "caminho", "coracao", "dupla"]
# O tempo é um só, e quem o faz andar é o aparelho que abriu a vila.
const SO_DO_DONO: Array[String] = ["dia", "data", "ano", "relogio", "semente"]
const LIMITES := {"honra": [-100, 100], "fama": [0, 100], "dinheiro": [0, 1 << 30]}
# Avisos da manhã que falam do corpo de quem acordou, e não da vila.
const AVISOS_DO_CORPO: Array[String] = ["sarou", "ressaca", "fome", "sede", "noite_em_claro"]
const MAIOR_PACOTE := 4 << 20  # bytes, já aberto. Nenhuma vila chega perto disto

const Rede = preload("res://regras/rede.gd")


# --- O que mudou -------------------------------------------------------------

# Devolve nulo se nada mudou. Senão, um dicionário com um destes jeitos:
#   {"+": 10}                                um número que subiu ou desceu
#   {"=": "novo"}                            uma palavra, um sim ou não
#   {"em": 3, "tira": [...], "poe": [...]}   um pedaço de uma lista
#   {"d": {...}, "n": {...}, "x": [...]}     um dicionário: o que mudou dentro, o que é novo e o que saiu
static func diferenca(antes: Variant, agora: Variant) -> Variant:
	var tipo := typeof(agora)
	if typeof(antes) != tipo:
		return {"=": copia(agora)}
	if antes == agora:
		return null
	match tipo:
		TYPE_INT, TYPE_FLOAT:
			return {"+": agora - antes}
		TYPE_ARRAY:
			return diferenca_de_listas(antes, agora)
		TYPE_DICTIONARY:
			return diferenca_de_dicionarios(antes, agora)
	return {"=": copia(agora)}


# O começo igual e o fim igual ficam de fora. Sobra o miolo: o que saiu e o que entrou no lugar.
static func diferenca_de_listas(antes: Array, agora: Array) -> Dictionary:
	var menor := mini(antes.size(), agora.size())
	var comeco := 0
	while comeco < menor and antes[comeco] == agora[comeco]:
		comeco += 1
	var fim := 0
	while fim < menor - comeco and antes[-1 - fim] == agora[-1 - fim]:
		fim += 1
	return {"em": comeco, "tira": solta(antes.slice(comeco, antes.size() - fim)), "poe": solta(agora.slice(comeco, agora.size() - fim))}


static func diferenca_de_dicionarios(antes: Dictionary, agora: Dictionary) -> Dictionary:
	var dentro := {}
	var novas := {}
	var fora := []
	for chave: Variant in agora:
		if not antes.has(chave):
			novas[chave] = copia(agora[chave])
			continue
		var mudou: Variant = diferenca(antes[chave], agora[chave])
		if mudou != null:
			dentro[chave] = mudou
	for chave: Variant in antes:
		if not agora.has(chave):
			fora.append(chave)
	return {"d": dentro, "n": novas, "x": fora}


# --- Juntar ------------------------------------------------------------------

# Listas e dicionários mudam no lugar, porque outras partes do jogo podem estar com eles na mão.
# O resto vem na resposta. Uma mudança que não combina com o valor é ignorada: pode ter vindo errada, ou de má-fé.
static func juntar(valor: Variant, mudou: Variant) -> Variant:
	if not mudou is Dictionary:
		return valor
	if mudou.has("+"):
		var quanto: Variant = mudou["+"]
		if typeof(quanto) == typeof(valor) and (quanto is int or quanto is float and is_finite(quanto)):
			return valor + quanto
	elif mudou.has("="):
		if valor == null or typeof(mudou["="]) == typeof(valor):
			return copia(mudou["="])
	elif valor is Array and mudou.get("em") is int and mudou.get("tira") is Array and mudou.get("poe") is Array:
		juntar_lista(valor, mudou)
	elif valor is Dictionary and mudou.get("d") is Dictionary and mudou.get("n") is Dictionary and mudou.get("x") is Array:
		for chave: Variant in mudou.x:
			valor.erase(chave)
		for chave: Variant in mudou.n:
			valor[chave] = copia(mudou.n[chave])
		for chave: Variant in mudou.d:
			if valor.has(chave):
				valor[chave] = juntar(valor[chave], mudou.d[chave])
	return valor


static func juntar_lista(lista: Array, mudou: Dictionary) -> void:
	var entram: Array = mudou.poe
	if lista.is_typed() and entram.any(func(coisa: Variant) -> bool: return typeof(coisa) != lista.get_typed_builtin()):
		return
	var em := clampi(mudou.em, 0, lista.size())
	if solta(lista.slice(em, em + mudou.tira.size())) == mudou.tira:
		for i in mudou.tira.size():
			lista.remove_at(em)
	else:  # a lista mudou por aqui também: sai só o que ainda está nela
		for coisa: Variant in mudou.tira:
			lista.erase(coisa)
		em = mini(em, lista.size())
	for i in entram.size():
		lista.insert(em + i, copia(entram[i]))


static func copia(valor: Variant) -> Variant:
	return valor.duplicate(true) if valor is Array or valor is Dictionary else valor


# A mesma lista, sem a marca do tipo: duas listas de tipos diferentes nunca são iguais para o Godot.
static func solta(lista: Array) -> Array:
	var livre := []
	for coisa: Variant in lista:
		livre.append(copia(coisa))
	return livre


# --- A partida ---------------------------------------------------------------

static func campos(partida: Object) -> Array[String]:
	return DE_TODOS.filter(func(nome: String) -> bool: return nome in partida)


static func fotografar(partida: Object) -> Dictionary:
	var foto := {}
	for nome in campos(partida):
		foto[nome] = copia(partida.get(nome))
	return foto


# O que mudou na partida desde a sombra, que é a cópia da última vez. A sombra já sai em dia.
static func o_que_mudou(sombra: Dictionary, partida: Object, menos: Array[String] = []) -> Dictionary:
	var tudo := {}
	for nome: String in sombra:
		if nome in menos:
			continue
		var agora: Variant = partida.get(nome)
		var mudou: Variant = diferenca(sombra[nome], agora)
		if mudou != null:
			tudo[nome] = mudou
			sombra[nome] = copia(agora)
	return tudo


static func juntar_na_partida(partida: Object, mudancas: Dictionary) -> void:
	for nome in campos(partida):  # na ordem da lista, com o fisco no fim
		if mudancas.has(nome):
			por(partida, nome, juntar(partida.get(nome), mudancas[nome]))


# Troca o valor inteiro. Listas e dicionários continuam os mesmos, com outro conteúdo.
static func por(partida: Object, nome: String, valor: Variant) -> void:
	var atual: Variant = partida.get(nome)
	if typeof(atual) != typeof(valor):
		return
	if atual is Array:
		if not is_same(atual, valor):
			atual.assign(copia(valor))
	elif atual is Dictionary:
		if not is_same(atual, valor):
			atual.clear()
			atual.merge(copia(valor))
	else:
		if LIMITES.has(nome):
			valor = clampi(valor, LIMITES[nome][0], LIMITES[nome][1])
		var renda: Dictionary = partida.fisco.duplicate(true) if nome == "dinheiro" else {}
		partida.set(nome, valor)
		if nome == "dinheiro":  # a moeda que o outro ganhou já conta na renda que ele mandou junto
			partida.fisco.merge(renda, true)


# --- Para viajar -------------------------------------------------------------

static func fechar(tudo: Dictionary) -> PackedByteArray:
	return var_to_bytes(tudo).compress(FileAccess.COMPRESSION_DEFLATE)


# Devolve vazio se o pacote não abre. Só dados passam: bytes_to_var não cria objetos.
static func abrir(pacote: PackedByteArray) -> Dictionary:
	if pacote.is_empty() or pacote.size() > MAIOR_PACOTE:
		return {}
	var bytes := pacote.decompress_dynamic(MAIOR_PACOTE, FileAccess.COMPRESSION_DEFLATE)
	var tudo: Variant = bytes_to_var(bytes) if bytes.size() >= 4 else null
	return tudo if tudo is Dictionary else {}


static func e_do_corpo(aviso: String) -> bool:
	return aviso in AVISOS_DO_CORPO or aviso.begins_with("doente_") or aviso.begins_with("falta_")


# --- Quem anda na rua --------------------------------------------------------

const BYTES_DO_VULTO := 12 + (Rede.TAMANHO - 3) * 2


# A foto de um corpo em 62 bytes, e não 112: o lugar vai inteiro, e cada ângulo vira um número de milésimos.
static func encolher(foto: PackedFloat32Array) -> PackedByteArray:
	var bytes := PackedByteArray()
	bytes.resize(BYTES_DO_VULTO)
	for i in Rede.TAMANHO:
		if i < 3:
			bytes.encode_float(i * 4, foto[i])
		else:
			var valor := wrapf(foto[i], -PI, PI) if i >= Rede.ANGULOS else clampf(foto[i], -30.0, 30.0)
			bytes.encode_s16(12 + (i - 3) * 2, roundi(valor * 1000.0))
	return bytes


static func esticar(bytes: PackedByteArray, desde: int) -> PackedFloat32Array:
	var foto := PackedFloat32Array()
	foto.resize(Rede.TAMANHO)
	for i in Rede.TAMANHO:
		foto[i] = bytes.decode_float(desde + i * 4) if i < 3 else bytes.decode_s16(desde + 12 + (i - 3) * 2) / 1000.0
	return foto
