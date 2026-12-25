extends SceneTree
# Vive os oito encontros com os seres do folclore, do causo ao caderno.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar_folclore.gd
# Com a variável SO, vive só uma parte: SO=mula. Com janela e a variável FOTOS apontando para uma pasta, guarda uma imagem de cada um.

const PARTES: Array[String] = ["causos", "saci", "caipora", "fulozinha", "mula", "lobisomem", "fogo", "mae_dagua", "botija", "caderno"]

var falhas := 0
var partida: Node
var vila: Node3D


func _init() -> void:
	jogar()


func conferir(nome: String, passou: bool) -> void:
	print("ok     " if passou else "FALHOU ", nome)
	if not passou:
		falhas += 1


func quadros(n: int) -> void:
	for i in n:
		await process_frame


func esperar(condicao: Callable, limite := 1800) -> bool:
	for i in limite:
		if condicao.call():
			return true
		await process_frame
	return false


# "data" escolhe o dia da semana e a lua; "noite" fecha o expediente.
func abrir(data: String, noite: bool, itens: Array[String] = [], marcas: Array[String] = [], ano := 1878) -> void:
	partida.comecar()
	partida.historia_ligada = false
	partida.dado.seed = 7
	partida.dia = 5
	partida.ano = ano
	partida.data = preload("res://regras/calendario.gd").ler(data)
	partida.atendidos_hoje = 2 if noite else 0
	partida.itens = itens
	partida.marcas = marcas
	change_scene_to_file("res://vila/vila.tscn")
	await scene_changed
	vila = current_scene
	await quadros(40)


func livre() -> bool:
	return not vila.conversando and vila.jogador.ativo


func escolher(n: int) -> void:
	await esperar(func() -> bool: return vila.painel.visible)
	await quadros(5)
	vila.painel.get_node("%Opcoes").get_child(n).pressed.emit()
	await quadros(5)


func perto(lugar: Vector3) -> void:
	vila.jogador.global_position = lugar + Vector3(0, 0.05, 0)
	vila.jogador.velocity = Vector3.ZERO
	await quadros(5)


func foto(nome: String) -> void:
	if OS.has_environment("FOTOS"):
		await quadros(6)
		root.get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("FOTOS"), nome])


# Chega perto, aperta E, escolhe e segue. Devolve se o ser foi embora com a marca certa.
func viver(id: String, resposta: int, marca: String) -> bool:
	await perto(vila.folclore.seres[id].global_position + Vector3(1.0, 0, 1.0))
	await foto(id)
	vila.alvo_perto().acao.call()
	await esperar(func() -> bool: return vila.painel.visible)
	await foto(id + "-conversa")
	await escolher(resposta)
	await escolher(0)
	return await esperar(func() -> bool: return livre() and not vila.folclore.seres.has(id)) and marca in partida.marcas


func jogar() -> void:
	await process_frame
	partida = root.get_node("Partida")
	partida.valentoes_ligados = false
	partida.casos_ligados = false
	partida.visitas_ligadas = false
	partida.arquivo = "user://teste_folclore/partida.save"
	for parte: String in PARTES:
		if OS.get_environment("SO") in ["", parte]:
			await call(parte)
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func causos() -> void:
	await abrir("1878-03-24", false)
	conferir("sem lenda nenhuma, o caderno está em branco", vila.folclore.paginas() == [vila.folclore.textos.caderno.vazio])
	partida.feito_hoje.append("Zefa")  # a conversa do dia já acabou
	await perto(vila.get_node("Moradores/Zefa").global_position + Vector3(-1.2, 0, 0))
	conferir("depois da conversa do dia, Dona Zefa tem um causo", "causo" in vila.alvo_perto().dica)
	conferir("o fumo ainda não está à venda", not vila.folclore.a_venda("fumo"))
	vila.alvo_perto().acao.call()
	await esperar(func() -> bool: return vila.painel.visible)
	await foto("causo")
	await escolher(0)
	await escolher(0)
	conferir("ouvir o causo põe o fumo à venda", livre() and vila.folclore.a_venda("fumo"))
	conferir("e ela não repete a história", not vila.folclore.tem_assunto("Zefa"))
	vila.abrir_loja()
	var convite: int = vila.painel.get_node("%Opcoes").get_child_count() - 3  # depois dele, só conversar e ir embora
	conferir("Nicolau também conta um", vila.painel.get_node("%Opcoes").get_child(convite).text == vila.folclore.textos.loja_ouvir)
	await escolher(convite)
	await escolher(0)
	await escolher(0)
	conferir("e volta a vender", "ouviu_saci" in partida.marcas and vila.folclore.a_venda("peneira") and livre())


func saci() -> void:
	await abrir("1878-03-24", false)
	conferir("de manhã cedo não há redemoinho", not vila.folclore.seres.has("saci"))
	partida.atendidos_hoje = 1
	vila.andar_o_dia(true)
	await quadros(40)
	await perto(vila.folclore.seres.saci.global_position + Vector3(1, 0, 0))
	vila.folclore.alvos().filter(func(alvo: Dictionary) -> bool: return alvo.no == vila.folclore.seres.saci)[0].acao.call()
	conferir("sem peneira, ele só ri", "riu" in vila.noticias.text and livre())
	var redemoinho: Node3D = vila.folclore.seres.saci
	redemoinho.set_process(false)
	var cachorro: Node3D = vila.get_node("Bichos/Baleia")
	cachorro.set_physics_process(false)
	cachorro.set_process(false)
	for alguem: Node in vila.get_node("Gente").get_children():
		alguem.queue_free()
	redemoinho.global_position = Vector3(0, 0, -5)
	await perto(redemoinho.global_position + Vector3(0.5, 0, 0))
	cachorro.global_position = vila.jogador.global_position + Vector3(1.5, 0, 0)
	conferir("sem peneira, o redemoinho não rouba o cachorro", vila.alvo_perto().no == cachorro)
	partida.itens.append("peneira")
	conferir("com ela, é o Saci que você quer", vila.alvo_perto().no == redemoinho)
	vila.folclore.encontrar("saci")
	await esperar(func() -> bool: return vila.painel.visible)
	await foto("saci-conversa")
	await escolher(0)
	await escolher(0)
	conferir("devolver o gorro rende o assobio", await esperar(livre) and "assobio" in partida.itens and not "peneira" in partida.itens)


func caipora() -> void:
	await abrir("1878-03-24", false, ["fumo"])
	conferir("sem abuso, só o toco", not vila.folclore.seres.has("caipora"))
	partida.feito_hoje.append_array(["Erva1", "Erva2", "Erva3"])
	await quadros(40)
	conferir("com fumo, a Caipora faz as pazes", await viver("caipora", 0, "caipora_licenca") and "cipo" in partida.itens)


func fulozinha() -> void:
	await abrir("1878-03-24", false)
	vila.cavalo.global_position = Vector3(50, 0, -30)
	await perto(Vector3(48, 0, -31))
	await quadros(40)
	var ser: Node3D = vila.folclore.seres.fulozinha
	vila.folclore.encontrar("fulozinha")
	await esperar(func() -> bool: return vila.painel.visible)
	conferir("sem mingau, não dá para oferecer", vila.painel.get_node("%Opcoes").get_child(0).disabled)
	await escolher(2)
	await escolher(0)
	conferir("ela espera quem promete voltar", await esperar(livre) and vila.folclore.seres.get("fulozinha") == ser)
	partida.itens.append("mingau")
	conferir("com mingau, o cavalo ganha a fita", await viver("fulozinha", 0, "comadre_mingau") and vila.cavalo.pescoco.has_node("Fita"))


func mula() -> void:
	await abrir("1878-03-24", true)
	conferir("no domingo não há mula", not vila.folclore.seres.has("mula"))
	await abrir("1878-03-21", true, [], ["ouviu_mula"])
	conferir("na quinta, a notícia da manhã avisa", "quinta-feira" in vila.noticias.text)
	var bicho: Node3D = vila.folclore.seres.mula
	await perto(Vector3(3, 0, -10))
	await esperar(func() -> bool: return bicho.trecho == 1 and bicho.global_position.z > -12.0)
	conferir("galopando, não dá para pegar o freio", not bicho.pronto)
	await perto(Vector3(0.2, 0, -5))
	await foto("mula-galope")
	conferir("quem fica na frente leva o coice", await esperar(func() -> bool: return partida.vida < 100, 300))
	await perto(Vector3(10, 0, -20))
	conferir("ela para no poço", await esperar(func() -> bool: return bicho.pronto, 3000))
	conferir("tirar o freio devolve a mulher", await viver("mula", 0, "mula_livre") and "freio" in partida.itens)


func lobisomem() -> void:
	await abrir("1878-03-22", true)
	partida.pontos.medicina = 100
	var bicho: Node3D = vila.folclore.seres.lobisomem
	var antes := bicho.global_position
	await perto(antes + Vector3(-12, 0, 0))
	vila.jogador.braco.rotation.y = -PI / 2
	Input.action_press("frente")
	Input.action_press("correr")
	conferir("quem chega correndo espanta o bicho", await esperar(func() -> bool: return bicho.global_position != antes, 300))
	Input.action_release("correr")
	Input.action_release("frente")
	await quadros(30)
	for vez in 20:  # o exame pode falhar: sorteia de novo, como se fosse outra noite
		if "viu_lobisomem" in partida.marcas:
			break
		partida.feito_hoje.erase("ser_lobisomem")
		await quadros(40)
		await viver("lobisomem", 0, "lobo_tratado")
	conferir("o exame acha a doença atrás da lenda", "figa" in partida.itens and "lobo_tratado" in partida.marcas)


func fogo() -> void:
	await abrir("1878-03-24", true)
	var chama: Node3D = vila.folclore.seres.fogo
	await perto(chama.global_position + Vector3(4, 0, 6.5))
	vila.jogador.braco.rotation.y = 0.5
	var antes := chama.global_position
	Input.action_press("frente")
	await quadros(60)
	Input.action_release("frente")
	conferir("o fogo corre atrás de quem anda", chama.global_position.distance_to(antes) > 0.5 and not chama.pronto)
	await foto("fogo-andando")
	conferir("e pousa quando você para", await esperar(func() -> bool: return chama.pronto, 400))
	await quadros(110)
	conferir("dar nome à cruz rende a lamparina", await viver("fogo", 0, "fogo_nome") and vila.jogador.has_node("Lamparina"))
	await abrir("1878-03-24", true)
	vila.folclore.encontrar("fogo")
	await esperar(func() -> bool: return vila.painel.visible)
	await escolher(1)
	var seguir: Button = vila.painel.get_node("%Opcoes").get_child(0)
	seguir.pressed.emit()
	conferir("o botão some no primeiro toque", not vila.painel.visible)
	seguir.pressed.emit()
	conferir("tocar duas vezes em seguir não atrapalha", await esperar(livre) and not vila.folclore.seres.has("fogo"))


func mae_dagua() -> void:
	await abrir("1878-03-24", false)
	await perto(vila.folclore.PENTE + Vector3(1, 0, 0))
	await foto("pente")
	conferir("na seca há um pente no barro", vila.alvo_perto().dica == vila.folclore.textos.seres.mae_dagua.achar)
	vila.alvo_perto().acao.call()
	conferir("o pente vai para a mala", "pente" in partida.itens and not vila.folclore.tem_pente())
	await abrir("1880-04-04", true, ["pente"], ["achou_pente"], 1880)
	var ela: Node3D = vila.folclore.seres.mae_dagua
	var fundo: float = vila.get_node("Mapa").arredores.fundura(ela.global_position)
	conferir("a água dá na cintura dela", fundo > 0.4 and fundo < 0.95)
	await perto(ela.global_position.lerp(vila.folclore.Seres.ACUDE, 0.4))
	conferir("no meio do açude, Bento nada", await esperar(func() -> bool: return vila.jogador.nadando, 60))
	vila.folclore.encontrar("mae_dagua")
	await escolher(1)
	await escolher(0)
	conferir("quem vem a nado também conversa com ela", await esperar(livre))
	await abrir("1880-04-04", true, ["pente"], ["achou_pente"], 1880)
	conferir("devolver o pente rende a concha", await viver("mae_dagua", 0, "mae_pente") and "concha" in partida.itens)


func botija() -> void:
	await abrir("1878-03-24", true, [], ["ouviu_botija"])
	conferir("quem ouviu a história sonha com o lugar", "juazeiro" in vila.noticias.text and vila.folclore.seres.has("botija"))
	vila.get_node("Gente").get_child(0).global_position = vila.folclore.seres.botija.global_position + Vector3(2, 0, 0)
	vila.folclore.cavar()
	conferir("com gente perto, não se cava", livre() and vila.noticias.text == vila.folclore.textos.sozinho)
	for alguem: Node in vila.get_node("Gente").get_children():
		alguem.queue_free()
	await quadros(3)
	conferir("a farinha alivia a velha", await viver("botija", 0, "botija_farinha") and "caco" in partida.itens)


func caderno() -> void:
	var regras := preload("res://regras/folclore.gd")
	var itens: Array[String] = []
	itens.append_array(regras.TESOUROS.values())
	var marcas: Array[String] = ["saci_solto", "mula_livre", "ouviu_mula"]
	marcas.append_array(regras.IDS.map(func(id: String) -> String: return "viu_" + id))
	await abrir("1878-03-24", true, itens, marcas)
	await perto(vila.folclore.caderno.global_position)
	vila.jogador.braco.rotation.y = PI / 2
	await foto("estante")
	conferir("o caderno fica em casa", vila.alvo_perto().dica == vila.folclore.textos.caderno.dica)
	vila.alvo_perto().acao.call()
	await foto("caderno")
	for i in 8:
		await escolher(0)
	conferir("com os oito, há uma última página", vila.painel.get_node("%Texto").text == vila.folclore.textos.caderno.fim)
	await escolher(0)
	conferir("e o caderno fecha", livre())
	vila.folclore.prosear("Elias")
	await esperar(func() -> bool: return vila.painel.visible)
	conferir("Padre Elias reage ao que você fez", vila.painel.get_node("%Texto").text == vila.folclore.textos.seres.mula.conto.mula_livre)
