extends RefCounted
# As contas da vila em comum: o que é de todos, o que mudou de um instante para o outro, e como juntar duas mudanças.
# Nada daqui abre conexão. Quem manda e recebe é rede/junta.gd.
# A ideia: ninguém manda "a vila tem 30 protegidos". Manda "mais 10". Assim duas mudanças ao mesmo tempo se somam, e nenhuma some.

# As variáveis da Partida que são da vila inteira: o tempo, os doentes, a história e o que aconteceu com os moradores.
const DE_TODOS: Array[String] = ["dia", "data", "ano", "relogio", "semente",
	"fila", "vagas", "atendidos_hoje", "atendidos_ontem", "da_vez", "ultimo_tipo", "pendentes", "noticias", "prontuario", "retornos", "obitos",
	"pedidos_feitos", "protegidos", "povo",
	"marcas", "recados", "ultima_cena", "cidades_abertas", "cidades_vistas",
	"cronica", "ondas", "passaram", "teia", "ecos", "obras", "mudancas", "incendios", "acaso_de_hoje", "acasos_vistos",
	"missoes", "sabem", "boato", "rival", "politica"]
# As outras que vão para o arquivo são de cada um, e viajam com ele de uma vila para a outra.
# Toda variável nova entra numa das duas listas: o teste cobra.
const DE_CADA_UM: Array[String] = ["vida", "fome", "sede", "doente", "cama", "asseio", "de_pijama", "ressaca", "aparencia", "chapeu_tirado", "pecas_vistas",
	"dinheiro", "honra", "fama", "fisco",
	"conversas", "intimidade", "feito_hoje", "vividas", "favores", "mentiras", "pedidos", "promessa", "contos",
	"inimigos", "fieis", "juras", "cobrancas",
	"consultas", "acertos", "tratados", "vendas_hoje", "vendas_ontem",
	"casa", "despensa", "descansando", "campo",
	"pontos", "capoeira", "mala", "maleta", "itens", "receitas", "arma", "chumbo", "brigas", "jogos", "suspeita", "acusacoes",
	"cidade", "mapa_visto", "jornada", "levando", "favor", "posses", "emprestados", "bichos", "amigos", "veiculos",
	"avisos", "caminho", "coracao", "dupla"]
# As marcas da história são da vila. Estas contam a vida de um doutor: o casamento, o caminho, os ritos, a viagem.
const MARCAS_DE_UM: Array[String] = ["viu_o_passeio", "viveu_so", "bento_casou", "roda", "seis_portas", "joao_aprendiz", "joao_mudo"]
const COMECOS_DA_MARCA: Array[String] = ["caminho_", "rito_"]
# O tempo é um só, e quem o faz andar é o aparelho que abriu a vila.
const SO_DO_DONO: Array[String] = ["dia", "data", "ano", "relogio", "semente"]
# Avisos da manhã que falam de um doutor só: o corpo, a casa, a roça, os bichos e os tratos dele. Cada aparelho faz os seus.
const AVISOS_DE_UM: Array[String] = ["sarou", "ressaca", "fome", "sede", "noite_em_claro", "maleta_voltou", "verdade_sim", "verdade_nao",
	"venda_sim", "venda_nao", "fome_no_curral", "bicho_fugiu", "amigo_se_foi"]
const COMECOS_DE_UM: Array[String] = ["doente_", "falta_", "jurou:", "jura:", "mentira:", "namoro_", "caiu_", "doutor_subiu_", "roca_", "vaca_"]
const MAIOR_PACOTE := 4 << 20  # bytes, já aberto. Nenhuma vila chega perto disto

const Rede = preload("res://regras/rede.gd")


# --- O que mudou -------------------------------------------------------------

# Devolve nulo se nada mudou. Senão, um dicionário com um destes jeitos:
#   {"+": 10}                                um número que subiu ou desceu
#   {"=": "novo"}                            uma palavra, um sim ou não
#   {"em": 3, "tira": [...], "poe": [...]}   um pedaço de uma lista
#   {"d": {...}, "n": {...}, "x": [...]}     um dicionário: o que mudou dentro, o que é novo e o que saiu
static var da_jornada := {}  # as marcas de textos/jornada.json, lidas uma vez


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


# A parte de todos de uma variável. Quase sempre é ela inteira. Das marcas saem as que são de um doutor só.
static func valor(partida: Object, nome: String) -> Variant:
	var tudo: Variant = partida.get(nome)
	if nome != "marcas":
		return tudo
	var da_vila: Array = tudo.duplicate()
	for i in range(da_vila.size() - 1, -1, -1):
		if e_marca_de_um(da_vila[i]):
			da_vila.remove_at(i)
	return da_vila


static func e_marca_de_um(marca: String) -> bool:
	if da_jornada.is_empty():
		for missao: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://textos/jornada.json")).missoes:
			for etapa: Dictionary in missao.etapas:
				juntar_marcas(etapa, da_jornada)
	return marca in MARCAS_DE_UM or da_jornada.has(marca) or COMECOS_DA_MARCA.any(func(comeco: String) -> bool: return marca.begins_with(comeco))


static func juntar_marcas(parte: Variant, lista: Dictionary) -> void:
	if parte is Dictionary:
		for marca: String in parte.get("marcas", []):
			lista[marca] = true
		for dentro: Variant in parte.values():
			juntar_marcas(dentro, lista)
	elif parte is Array:
		for dentro: Variant in parte:
			juntar_marcas(dentro, lista)


static func fotografar(partida: Object) -> Dictionary:
	var foto := {}
	for nome in campos(partida):
		foto[nome] = copia(valor(partida, nome))
	return foto


# O que mudou na partida desde a sombra, que é a cópia da última vez. A sombra já sai em dia.
static func o_que_mudou(sombra: Dictionary, partida: Object, menos: Array[String] = []) -> Dictionary:
	var tudo := {}
	for nome: String in sombra:
		if nome in menos:
			continue
		var agora: Variant = valor(partida, nome)
		var mudou: Variant = diferenca(sombra[nome], agora)
		if mudou != null:
			tudo[nome] = mudou
			sombra[nome] = copia(agora)
	return tudo


static func juntar_na_partida(partida: Object, mudancas: Dictionary) -> void:
	for nome in campos(partida):  # na ordem da lista
		if mudancas.has(nome):
			por(partida, nome, juntar(valor(partida, nome), mudancas[nome]))


# Troca o valor inteiro. Listas e dicionários continuam os mesmos, com outro conteúdo.
static func por(partida: Object, nome: String, novo: Variant) -> void:
	var atual: Variant = partida.get(nome)
	if typeof(atual) != typeof(novo):
		return
	if nome == "marcas":  # as que são só deste doutor ficam, no fim da lista
		novo = solta(novo) + solta(atual).filter(e_marca_de_um)
	if atual is Array:
		if not is_same(atual, novo):
			atual.assign(copia(novo))
	elif atual is Dictionary:
		if not is_same(atual, novo):
			atual.clear()
			atual.merge(copia(novo))
	else:
		partida.set(nome, novo)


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


static func e_de_um(aviso: String) -> bool:
	return aviso in AVISOS_DE_UM or COMECOS_DE_UM.any(func(comeco: String) -> bool: return aviso.begins_with(comeco))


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
