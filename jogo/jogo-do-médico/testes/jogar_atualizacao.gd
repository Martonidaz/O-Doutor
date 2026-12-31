extends SceneTree
# Atualiza de verdade um jogo exportado, com um GitHub de mentira neste computador.
# Quem prepara os pacotes e chama cada parte é ferramentas/testar_atualizacao.sh.
#   parte 1: acha a versão nova, recusa um pacote estragado e baixa o certo
#   parte 2: abre com o pacote e confere que a versão nova está valendo
#   abre:    abre com o pacote e chega até a vila (usado antes de publicar)
#   caiu:    abre e fecha à força, como num defeito
#   parte 3: depois de cair duas vezes, volta à versão instalada
#   parte 4: um .apk novo apaga o pacote do antigo

var falhas := 0
var atualizador: Node


func _init() -> void:
	jogar()


func conferir(nome: String, passou: bool) -> void:
	print("ok     " if passou else "FALHOU ", nome)
	if not passou:
		falhas += 1


func ate(estado: int) -> bool:
	var fim := Time.get_ticks_msec() + 20000
	while atualizador.estado != estado and Time.get_ticks_msec() < fim:
		await process_frame
	return atualizador.estado == estado


func jogar() -> void:
	await process_frame
	atualizador = root.get_node("Atualizador")
	var partes := OS.get_cmdline_user_args()
	var base := partes[1]
	var nova := partes[2]
	conferir("a cópia avulsa se atualiza sozinha", atualizador.ligado)
	match partes[0]:
		"1":
			await baixar(base, nova)
		"2":
			conferir("a versão que roda é a nova", atualizador.versao == nova and atualizador.instalada == base)
			conferir("o texto novo chegou", FileAccess.file_exists("res://textos/prova_da_atualizacao.json"))
			conferir("o código novo já roda", root.get_node("Partida").get_script().get_script_constant_map().get("PROVA_DA_ATUALIZACAO") == 99)
			change_scene_to_file("res://menu/inicio.tscn")
			await scene_changed
			conferir("o menu abre", current_scene.has_node("%Atualizar"))
			atualizador.endereco = "http://127.0.0.1:8765/bom/"
			atualizador.procurar()
			await create_timer(2.0).timeout
			conferir("quem já está em dia não vê o aviso", atualizador.estado == atualizador.NADA)
		"abre":
			conferir("a versão que roda é a nova", atualizador.versao == nova and atualizador.instalada == base)
			change_scene_to_file("res://menu/inicio.tscn")
			await scene_changed
			root.get_node("Partida").arquivo = "user://prova/partida.save"
			root.get_node("Partida").comecar()
			change_scene_to_file("res://vila/vila.tscn")
			await scene_changed
			await create_timer(3.0).timeout
			conferir("chega até a vila", current_scene.name == "Vila")
		"caiu":
			OS.kill(OS.get_process_id())
		"3":
			conferir("depois de cair duas vezes, volta à instalada", atualizador.versao == base and not FileAccess.file_exists(atualizador.PACOTE))
			atualizador.endereco = "http://127.0.0.1:8765/bom/"
			atualizador.procurar()
			await create_timer(2.0).timeout
			conferir("a versão que caiu não é oferecida de novo", atualizador.estado == atualizador.NADA)
		"4":
			conferir("o pacote do .apk antigo foi apagado", atualizador.versao == atualizador.instalada and not FileAccess.file_exists(atualizador.PACOTE))
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func baixar(base: String, nova: String) -> void:
	conferir("começa na instalada", atualizador.versao == base)
	for ruim: String in ["", "[]", "{}", "{\"versao\":\"1.0\"}", "{\"versao\":\"../x\",\"base\":\"0.1\",\"sha256\":\"\",\"tamanho\":1}"]:
		conferir("recusa a notícia %s" % ruim, atualizador.entender(ruim).is_empty())
	conferir("0.10 vem depois de 0.9", atualizador.mais_nova("0.10", "0.9") and not atualizador.mais_nova("0.9", "0.9"))
	atualizador.endereco = "http://127.0.0.1:8765/nada/"
	atualizador.procurar()
	await create_timer(2.0).timeout
	conferir("sem notícia, o jogo segue", atualizador.estado == atualizador.NADA)
	atualizador.endereco = "http://127.0.0.1:8765/apk/"
	atualizador.procurar()
	conferir("outra base pede para instalar", await ate(atualizador.INSTALAR))
	atualizador.estado = atualizador.NADA
	atualizador.endereco = "http://127.0.0.1:8765/ruim/"
	atualizador.procurar()
	conferir("acha a versão nova", await ate(atualizador.TEM) and atualizador.nova.versao == nova)
	atualizador.baixar()
	conferir("recusa o pacote estragado", await ate(atualizador.FALHOU) and not FileAccess.file_exists(atualizador.PRONTO) and not FileAccess.file_exists(atualizador.PARTE))
	atualizador.endereco = "http://127.0.0.1:8765/bom/"
	atualizador.baixar()
	conferir("baixa o pacote bom", await ate(atualizador.PRONTA))
