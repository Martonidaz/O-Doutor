extends RefCounted
# Dois jogadores no mesmo computador são duas cópias do jogo, uma ao lado da outra.
# A segunda cópia nasce com um recado na linha de comando. Aqui ele é escrito e lido, e aqui se fazem as contas das janelas.

const MARCA := "ao-lado="  # o começo do recado
const COMPUTADORES: Array[String] = ["Windows", "Linux", "macOS", "FreeBSD"]  # o celular só roda uma cópia


# O recado: para onde ir, qual controle usar (0 é o primeiro da fila) e quem está do outro lado da mesa.
static func recado(endereco: String, controle: int, vizinho: String) -> String:
	return MARCA + ",".join([endereco, str(controle), vizinho])


# Vazio na cópia que o jogador abriu. Um recado estragado vale o mesmo que nenhum.
static func ler(argumentos: PackedStringArray) -> Dictionary:
	for argumento in argumentos:
		if not argumento.begins_with(MARCA):
			continue
		var partes := argumento.trim_prefix(MARCA).split(",")
		if partes.size() == 3 and partes[0] != "" and partes[1].is_valid_int():
			return {"endereco": partes[0], "controle": partes[1].to_int(), "vizinho": partes[2]}
	return {}


static func e_o_segundo() -> bool:
	return not ler(OS.get_cmdline_user_args()).is_empty()


# Cada jogador guarda as suas coisas numa pasta. Sem isso, uma cópia escreveria por cima da partida da outra.
static func pasta() -> String:
	return "user://segundo/" if e_o_segundo() else "user://"


# O arquivo de opções do jogador desta cópia. Na primeira vez, o segundo jogador começa com as do primeiro.
static func opcoes(nome: String) -> String:
	var meu := pasta() + nome
	if e_o_segundo() and not FileAccess.file_exists(meu):
		DirAccess.make_dir_recursive_absolute(pasta())
		if FileAccess.file_exists("user://" + nome):
			DirAccess.copy_absolute("user://" + nome, meu)
	return meu


# Quem fica com qual controle. Com um só, ele vai para o segundo jogador, e o primeiro fica no teclado e no mouse.
# -2 quer dizer "nenhum". Sem controle não há segundo jogador: o teclado só fala com uma janela de cada vez.
static func repartir(quantos: int) -> Dictionary:
	match quantos:
		0:
			return {}
		1:
			return {"primeiro": -2, "segundo": 0}
	return {"primeiro": 0, "segundo": 1}


# A metade da tela de cada um: 0 é a esquerda. A segunda começa onde a primeira acaba, e fica com a coluna que sobra.
static func metade(tela: Rect2i, qual: int) -> Rect2i:
	@warning_ignore("integer_division")
	var largura := tela.size.x / 2
	if qual == 0:
		return Rect2i(tela.position, Vector2i(largura, tela.size.y))
	return Rect2i(tela.position + Vector2i(largura, 0), Vector2i(tela.size.x - largura, tela.size.y))


# O que o sistema precisa para abrir a segunda cópia. No projeto aberto pelo Godot, é preciso dizer onde o projeto está.
static func argumentos(projeto: String, recado_dela: String) -> PackedStringArray:
	var lista := PackedStringArray()
	if projeto != "":
		lista.append_array(["--path", projeto])
	lista.append_array(["--", recado_dela])
	return lista
