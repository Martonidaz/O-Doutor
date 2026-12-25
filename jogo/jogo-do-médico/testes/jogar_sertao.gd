extends SceneTree
# Anda pelo sertão novo: planta, gente das outras vilas, bichos, chuva e nado.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar_sertao.gd

const Lugares = preload("res://regras/lugares.gd")
const Som = preload("res://som/som.gd")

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


func abrir(dia: int, ano: int) -> void:
	partida.comecar()
	partida.historia_ligada = false
	partida.dia = dia
	partida.ano = ano
	partida.cidades_abertas = 3
	change_scene_to_file("res://vila/vila.tscn")
	await scene_changed
	vila = current_scene
	await quadros(20)


func jogar() -> void:
	await process_frame
	partida = root.get_node("Partida")
	partida.vida_ligada = false
	partida.valentoes_ligados = false
	partida.casos_ligados = false
	partida.acasos_ligados = false
	partida.visitas_ligadas = false
	partida.arquivo = "user://teste_sertao/partida.save"
	await abrir(8, 1878)
	await testar_achados()
	await testar_bichos()
	await testar_nado()
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func testar_achados() -> void:
	for id: String in Lugares.ACHADOS:
		var no: Node3D = vila.sertao.get_node(id)
		vila.jogador.global_position = no.global_position + Vector3(0, 0.1, 1.2)
		await quadros(30)
		var alvo: Dictionary = vila.alvo_perto()
		conferir("%s está ao alcance" % id, alvo.get("no") == no and absf(vila.jogador.global_position.y) < 0.3)
		if alvo.get("no") != no:
			continue
		alvo.acao.call()
		await quadros(2)
		var achado: Dictionary = vila.sertao.textos.achados[id]
		if id == "aroeira":
			conferir("sem estudar, a planta não tem nome", vila.painel.get_node("%Texto").text == achado.duvida)
		var ditas: Array = achado.respostas.map(func(resposta: Dictionary) -> Array: return ["Narrador", resposta.fim])
		for campo: String in ["texto", "duvida"]:
			if achado.has(campo):
				ditas.append([vila.sertao.quem_fala(achado), achado[campo]])
		conferir("%s: toda fala tem gravação" % id, ditas.all(func(dita: Array) -> bool:
			return ResourceLoader.exists(Som.arquivo_da_fala(dita[0], dita[1]))))
		var antes: int = partida.honra
		vila.sertao.responder(no, achado.respostas[0])
		conferir("%s: a escolha vale na hora" % id, partida.honra == clampi(antes + int(achado.respostas[0].get("honra", 0)), -100, 100) and id in partida.feito_hoje)
		vila.fechar_painel()
		alvo.acao.call()
		conferir("%s: uma vez por dia" % id, not vila.painel.visible)


func bicho(tipo: String) -> Node3D:
	return vila.get_node("Bichos").get_children().filter(func(b: Node3D) -> bool: return b.tipo == tipo)[0]


func testar_bichos() -> void:
	conferir("na seca a asa-branca foi embora", not bicho("asa_branca").visible)
	for tipo: String in ["jumento", "caititu", "galinha", "urubu"]:
		var ele := bicho(tipo)
		vila.jogador.global_position = ele.centro + Vector3(3, 0.1, 3)
		var longe := 0.0
		for i in 300:
			await process_frame
			var reta: Vector3 = ele.position - ele.centro
			longe = maxf(longe, Vector2(reta.x, reta.z).length())
		conferir("%s não sai do seu canto" % tipo, ele.cercado == 0 or longe <= ele.cercado + 0.05)
	conferir("o jumento aceita carinho e o caititu, não", bicho("jumento").manso() and not bicho("caititu").manso())


func testar_nado() -> void:
	var meio: Vector3 = Lugares.LISTA.acude.centro
	vila.jogador.global_position = meio + Vector3(0, 0.1, 0)
	await quadros(20)
	conferir("na seca o açude não dá pé de nado", not vila.jogador.nadando)
	await abrir(6, 1878)
	conferir("a trovoada molha a rua e junta poça", vila.ceu.tempo == "chuva" and vila.ceu.pocas.visible)
	conferir("com a chuva a asa-branca volta", bicho("asa_branca").visible)
	await abrir(4, 1880)
	var jogador: CharacterBody3D = vila.jogador
	partida.embriaguez = 0.5
	jogador.global_position = meio + Vector3(0, 0.1, 9.5)
	await quadros(10)
	conferir("na margem ele pisa", not jogador.nadando and jogador.boneco.position.y > -0.1)
	jogador.destino = meio
	var trocas := 0
	var antes := false
	for i in 500:
		await process_frame
		trocas += int(jogador.nadando != antes)
		antes = jogador.nadando
	conferir("no fundo ele nada, e entra na água uma vez só", jogador.nadando and trocas == 1)
	conferir("a água fria cura a bebedeira", partida.embriaguez < 0.2)
	vila.atacar()
	conferir("nadando ninguém dá soco", not vila.ocupado)
	jogador.destino = meio + Vector3(0, 0, 10.5)
	await quadros(700)
	conferir("de volta ao seco ele anda de novo", not jogador.nadando and not jogador.boneco.posando
		and absf(jogador.boneco.position.y) < 0.01 and jogador.boneco.curvatura == 0.0)
	# De um lugar para outro sem passar pela margem, como fazem as cenas.
	jogador.destino = Vector3.INF
	jogador.global_position = meio + Vector3(0, 0.1, 0)
	await quadros(20)
	jogador.montar(vila.cavalo)
	await quadros(10)
	conferir("a cavalo ele não nada", not jogador.nadando and jogador.boneco.posando)
