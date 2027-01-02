extends RefCounted
# Grava cada decisão como uma linha JSON (formato JSONL), a camada bronze dos dados.

# Para quem joga sem o repositório. "user://" é a pasta de dados que o Godot dá ao jogo.
const Segundo = preload("res://regras/segundo.gd")
const DIARIO_DO_JOGADOR := "user://consultas.jsonl"


static func criar_evento(dia: int, paciente: String, acao: String, resultado: Dictionary, doenca: Variant = null, remedio := "") -> Dictionary:
	return {
		# 16 bytes aleatórios viram 32 letras e números: na prática, nunca se repete.
		"id_evento": Crypto.new().generate_random_bytes(16).hex_encode(),
		"dia": dia,
		"paciente": paciente,
		"acao": acao,
		"acertou": resultado.acertou,
		"dinheiro": resultado.dinheiro,
		"honra": resultado.honra,
		"doenca": doenca,
		"remedio": remedio if remedio != "" else null,
	}


# Acrescenta o evento no fim do arquivo. Devolve OK ou o código do erro.
static func gravar(evento: Dictionary, caminho: String) -> Error:
	var erro := DirAccess.make_dir_recursive_absolute(caminho.get_base_dir())
	if erro != OK:
		return erro
	# READ_WRITE preserva o que já existe, mas não cria arquivo; WRITE cria.
	var existe := FileAccess.file_exists(caminho)
	var arquivo := FileAccess.open(caminho, FileAccess.READ_WRITE if existe else FileAccess.WRITE)
	if arquivo == null:
		return FileAccess.get_open_error()
	var tamanho := arquivo.get_length()
	if tamanho > 0:
		# Se a última linha não terminou em quebra de linha, termina agora.
		arquivo.seek(tamanho - 1)
		var falta_quebra := arquivo.get_8() != 10  # 10 é o código de "\n"
		arquivo.seek_end()
		if falta_quebra:
			arquivo.store_string("\n")
	# "" = sem recuo (uma linha só); false = não reordenar os campos.
	arquivo.store_string(JSON.stringify(evento, "", false) + "\n")
	arquivo.flush()
	return arquivo.get_error()


# Dentro do repositório, grava onde o dbt lê; fora dele, na pasta do jogador.
static func caminho_padrao() -> String:
	return caminho_a_partir_de(ProjectSettings.globalize_path("res://"))


# Sobe de pasta em pasta até achar a que tem .git, a raiz do repositório.
static func caminho_a_partir_de(inicio: String) -> String:
	var pasta := inicio.trim_suffix("/")
	while pasta != "" and pasta != pasta.get_base_dir():
		var git := pasta.path_join(".git")
		if DirAccess.dir_exists_absolute(git) or FileAccess.file_exists(git):
			return pasta.path_join("dados/bronze/consultas.jsonl")
		pasta = pasta.get_base_dir()
	return Segundo.pasta() + DIARIO_DO_JOGADOR.get_file()
