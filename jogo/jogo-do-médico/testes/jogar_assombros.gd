extends SceneTree
# Vive as seis assombrações, foge delas, explica e desliga todas.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar_assombros.gd
# Com janela e a variável FOTOS apontando para uma pasta, guarda uma imagem de cada uma.

const Regras = preload("res://regras/assombros.gd")
const LADO := Vector3(-1.2, 0.1, 0.9)  # onde ficar para falar com ela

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


func esperar(condicao: Callable, limite := 1500) -> bool:
	for i in limite:
		if condicao.call():
			return true
		await process_frame
	return false


# Uma noite sem forró em que esta assombração sai no sorteio.
func abrir(id: String, marcas: Array[String] = []) -> void:
	partida.comecar()
	partida.historia_ligada = false
	partida.casos_ligados = false
	partida.vida_ligada = false
	partida.acasos_ligados = false
	partida.valentoes_ligados = false
	partida.dia = 5
	partida.cidades_abertas = 5
	partida.cidades_vistas = 5
	partida.fama = 95
	partida.atendidos_hoje = 2
	partida.marcas = marcas
	while id not in Regras.da_noite(partida.data, marcas, Regras.chance(marcas, false, false)):
		partida.data += 1
	change_scene_to_file("res://vila/vila.tscn")
	await scene_changed
	vila = current_scene
	vila.jogador.global_position = Regras.LUGARES[id] + Vector3(2, 0.1, 5)
	await quadros(60)


func escolher(n: int) -> void:
	await esperar(func() -> bool: return vila.painel.visible)
	await quadros(5)
	vila.painel.get_node("%Opcoes").get_child(n).pressed.emit()
	await quadros(5)


func foto(nome: String) -> void:
	if OS.has_environment("FOTOS"):
		await quadros(6)
		root.get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("FOTOS"), nome])


# Chega perto, escolhe e segue. O número é o do botão.
func viver(id: String, n: int) -> void:
	vila.jogador.global_position = vila.assombros.atual[id].global_position + LADO
	await quadros(3)
	vila.assombros.encontrar(id)
	await esperar(func() -> bool: return vila.painel.visible)
	await foto(id + "-conversa")
	await escolher(n)
	await escolher(0)


func livre() -> bool:
	return not vila.conversando and vila.jogador.ativo


func jogar() -> void:
	await process_frame
	partida = root.get_node("Partida")
	partida.arquivo = "user://teste_assombros/partida.save"
	for id: String in Regras.IDS:
		await abrir(id)
		conferir("%s: aparece na noite certa" % id, vila.assombros.atual.has(id))
		conferir("%s: dá um sinal antes" % id, vila.noticias.text == vila.assombros.textos.assombros[id].sinal)
		if OS.has_environment("FOTOS"):
			vila.jogador.braco.rotation.y = 0.0
			await quadros(150)
		await foto(id)
		vila.jogador.global_position = vila.assombros.atual[id].global_position + LADO
		await quadros(3)
		conferir("%s: E, ali do lado, é com ela" % id, vila.alvo_perto().get("dica", "") == vila.assombros.textos.assombros[id].dica)
		var antes: int = partida.honra
		await viver(id, 0)
		conferir("%s: vivida, some e deixa um recado" % id, await esperar(livre) and not vila.assombros.atual.has(id)
			and Regras.marca(id, "viveu") in partida.marcas and vila.assombros.textos.assombros[id].viveu.manha in partida.recados and partida.honra > antes)
		partida.dormir()
		conferir("%s: o recado chega de manhã" % id, vila.assombros.textos.assombros[id].viveu.manha in partida.avisos)
	await abrir("poco")
	await viver("poco", 1)
	conferir("a mesma noite também tem explicação", await esperar(livre) and Regras.marca("poco", "explicou") in partida.marcas)
	await abrir("tropel")
	var retrato := [partida.honra, partida.fama, partida.vida, partida.marcas.duplicate(), partida.recados.duplicate()]
	await viver("tropel", 2)
	await esperar(livre)
	await quadros(60)
	conferir("ir embora não muda nada", retrato == [partida.honra, partida.fama, partida.vida, partida.marcas, partida.recados])
	conferir("e nesta noite ela não insiste", not vila.assombros.atual.has("tropel"))
	partida.feito_hoje.clear()
	conferir("mas pode voltar em outra", await esperar(func() -> bool: return vila.assombros.atual.has("tropel"), 120))
	root.get_node("Preferencias").mudar("assombros", false)
	conferir("desligar nas opções esvazia a noite", await esperar(func() -> bool: return vila.assombros.atual.is_empty(), 120))
	root.get_node("Preferencias").mudar("assombros", true)
	var quase: Array[String] = []
	for id: String in Regras.IDS.slice(1):
		quase.append(Regras.marca(id, "explicou"))
	await abrir("sino", quase)
	await viver("sino", 0)
	conferir("na sexta, Bento pensa no que viu", vila.painel.get_node("%Texto").text == vila.assombros.textos.fechos.cetico)
	await escolher(0)
	conferir("o caderno guarda as sete folhas", await esperar(livre) and vila.assombros.paginas().size() == 7)
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)
