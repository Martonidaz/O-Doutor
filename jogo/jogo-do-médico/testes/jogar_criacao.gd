extends SceneTree
# Criar um personagem no menu e viver na vila com ele: o corpo, a piada na rua, a recusa no consultório,
# a desculpa, e quem gosta de quem.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar_criacao.gd
# Com FOTOS=/pasta e uma janela, guarda uma imagem de cada parte.

const Dupla = preload("res://regras/dupla.gd")
const LIMITE := 900

var falhas := 0
var partida: Node
var vila: Node3D
var jogador: CharacterBody3D
var Preconceito: GDScript


func _init() -> void:
	jogar()


func conferir(nome: String, passou: bool) -> void:
	print("ok     " if passou else "FALHOU ", nome)
	if not passou:
		falhas += 1


func esperar(condicao: Callable, limite := LIMITE) -> bool:
	for i in limite:
		if condicao.call():
			return true
		await process_frame
	return false


func quadros(quantos: int) -> void:
	for i in quantos:
		await physics_frame


func foto(nome: String) -> void:
	if OS.get_environment("FOTOS") == "":
		return
	await quadros(20)
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("FOTOS"), nome])
	RenderingServer.render_loop_enabled = false


func livre() -> bool:
	return jogador.ativo and not vila.conversando and vila.cortina.modulate.a < 0.01


func tela() -> Control:
	return vila.lugar_da_consulta.get_child(0) if vila.lugar_da_consulta.get_child_count() > 0 else null


func botao_com(texto: String, onde: Node) -> Button:
	for botao: Button in onde.find_children("*", "Button", true, false):
		if texto in botao.text and botao.is_visible_in_tree():
			return botao
	return null


func apertar(texto: String, onde: Node = vila.painel) -> bool:
	var botao := botao_com(texto, onde)
	if botao == null:
		conferir("há um botão \"%s\"" % texto, false)
		return false
	botao.pressed.emit()
	await quadros(3)
	return true


func lido(onde: Node) -> String:
	return "\n".join(onde.find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return l.is_visible_in_tree()).map(func(l: Label) -> String: return l.text))


func jogar() -> void:
	await process_frame
	RenderingServer.render_loop_enabled = false  # só se desenha na hora da foto; precisa de --fixed-fps
	Preconceito = load("res://regras/preconceito.gd")
	partida = root.get_node("Partida")
	partida.arquivo = "user://teste_criacao/partida.save"
	partida.acorda_em_casa = false
	partida.acasos_ligados = false
	partida.valentoes_ligados = false
	partida.visitas_ligadas = false
	partida.historia_ligada = false
	for lugar in [1, 2, 3]:
		partida.apagar(lugar)
	await testar_menu()
	await testar_rua()
	await testar_consulta()
	await testar_desculpa()
	await testar_afetos()
	partida.apagar(1)
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func testar_menu() -> void:
	change_scene_to_file("res://menu/inicio.tscn")
	await scene_changed
	await quadros(3)
	var inicio := current_scene
	inicio.novo_jogo()
	var quem: Control = inicio.get_node("%Quem")
	var criar: Control = inicio.get_node("%Criar")
	conferir("há Bento, Teresa e um terceiro caminho", quem.botoes[0].text == "Bento" and quem.botoes[1].text == "Teresa" and quem.criar.is_visible_in_tree())
	quem.criar.pressed.emit()
	await quadros(3)
	conferir("que abre a tela de criar", criar.visible and not quem.visible)
	var folha := criar.get_global_rect()
	conferir("e ela cabe %s" % folha, root.get_visible_rect().encloses(folha))
	criar.fechar()
	conferir("Voltar devolve a escolha", quem.visible and not criar.visible)
	quem.criar.pressed.emit()
	criar.sexos[1].pressed.emit()
	conferir("ser mulher muda a altura e o cabelo", criar.corpo.altura == 1.70 and criar.penteado == "comprido")
	for i in 20:
		criar.andar("altura", -1)
	conferir("a altura para na menor", is_equal_approx(criar.corpo.altura, 1.50))
	for qual: String in ["peso", "rosto", "nariz", "olhos", "cabelo", "penteado", "origem"]:
		var antes: Variant = criar.agora(qual)
		for i in criar.lista_de(qual).size():
			criar.andar(qual, 1)
			if criar.valores[qual].text == "":
				conferir("todo valor de %s tem nome" % qual, false)
		conferir("%s dá a volta" % qual, criar.agora(qual) == antes)
	for i in 10:
		criar.sortear()
	conferir("sortear não troca o sexo nem o nome", criar.quem == Dupla.ELA and criar.nomes[1] == "Teresa")
	criar.tons[8].pressed.emit()
	criar.corpo.merge({"altura": 1.6, "peso": 0.5}, true)
	criar.origem = "enfermaria"
	criar.penteado = "trancas"
	criar.vestir()
	criar.campo.text = "Dandara"
	criar.campo.text_changed.emit("Dandara")
	conferir("o botão diz o nome", criar.comecar.text == "Começar com Dandara" and "Bento" in criar.irmao.text)
	await foto("criar")
	criar.comecar.pressed.emit()
	await scene_changed
	conferir("a história começa com quem foi criada", partida.meu_nome() == "Dandara" and partida.e_ela() and partida.aparencia.corpo.pele == 8 and partida.relacoes.origem == "enfermaria")
	await foto("abertura_criada")
	change_scene_to_file("res://vila/vila.tscn")
	await scene_changed
	vila = current_scene
	jogador = vila.get_node("Jogador")
	await quadros(10)
	conferir("o corpo é o dela", is_equal_approx(jogador.boneco.scale.y, 1.6 / 1.79) and jogador.boneco.cor_pele.is_equal_approx(Color("4b2b1e")))
	conferir("o irmão é parecido", vila.dupla.outro.cor_pele.is_equal_approx(Color("633a27")))


func testar_rua() -> void:
	jogador.global_position = vila.dupla.outro.global_position + Vector3(0.6, 0, 1.0)
	await foto("na_vila")
	partida.intimidade = {}
	conferir("o coronel tem uma piada pronta", "Honorio" in vila.preconceito.quem_provoca())
	vila.prosa.solta("Honorio", "Boa tarde.")
	await quadros(3)
	conferir("e diz antes do assunto", vila.conversando and botao_com("Seguir andando", vila.painel) != null)
	conferir("o painel diz o que ele pensa", "não aceita" in lido(vila.painel))
	conferir("sem amigo por perto, ninguém responde por ela", botao_com("responda por você", vila.painel) == null)
	await foto("piada")
	var honra: int = partida.honra
	await apertar("Seguir andando")
	conferir("ignorar custa nada e vale honra", partida.honra == honra + 1)
	await apertar("Ir embora")
	conferir("a conversa acaba", await esperar(livre))
	vila.prosa.solta("Honorio", "Boa tarde.")
	await quadros(3)
	conferir("no mesmo dia ele não repete", botao_com("Seguir andando", vila.painel) == null)
	vila.fechar_painel()
	partida.intimidade.Rita = 40
	vila.prosa.solta("Ambrosio", "Boa tarde.")
	await quadros(3)
	await foto("defensora")
	await apertar("responda por você")
	conferir("quem gosta dela responde, e a frase é de Rita", "Dona Rita" in lido(vila.painel))
	await apertar("Seguir com a conversa")
	conferir("e a conversa de antes continua", vila.conversando and botao_com("Seguir com a conversa", vila.painel) == null)
	vila.fechar_painel()
	await esperar(livre)
	# E quem está parado na rua diz quando ela passa, sem ninguém apertar nada.
	partida.relacoes.disse = {}
	conferir("uma piada por dia já basta", not vila.preconceito.acontecer())
	partida.feito_hoje = [] as Array[String]
	var na_rua: Array = vila.preconceito.quem_provoca().filter(func(id: String) -> bool:
		var pessoa: Node3D = vila.moradas.na_rua(id)
		return pessoa != null and pessoa.is_visible_in_tree() and not vila.moradas.em_cena(id))
	conferir("há quem provoque na rua %s" % [na_rua], not na_rua.is_empty())
	if na_rua:
		jogador.global_position = vila.moradas.na_rua(na_rua[0]).global_position + Vector3(0, 0, 2)
		await quadros(3)
		conferir("quem está na rua provoca quem passa", vila.preconceito.acontecer() and vila.conversando)
		vila.fechar_painel()
		await esperar(livre)
	partida.relacoes.disse = {}
	for como: String in ["firme", "respeito"]:
		for quem: String in ["Perpetua", "Damasio", "Belmira", "Januario"]:
			if Preconceito.vai_provocar(partida, quem):
				vila.prosa.solta(quem, "Boa tarde.")
				await quadros(2)
				vila.preconceito.responder(quem, Preconceito.motivo(partida, quem), como, "")
				conferir("%s com %s mostra o fim, sem lacuna" % [como, quem], not "{" in lido(vila.painel) and botao_com("Ir embora", vila.painel) != null)
				vila.fechar_painel()
				break
	await esperar(livre)


func chamar(id: String) -> void:
	var ficha: int = vila.vida.Vida.posicao_na_fila(id)
	partida.fila.erase(ficha)
	partida.fila.push_front(ficha)
	partida.da_vez = {"tipo": "doente", "doenca": "maleita", "fase": 1, "riscadas": [], "volta": false, "vez": [partida.dia, partida.atendidos_hoje, ficha]}
	partida.relacoes.mudou = {}
	vila.abrir_consulta()
	await esperar(func() -> bool: return tela() != null and vila.cortina.modulate.a < 0.01)


func sair() -> void:
	tela().recomecar.pressed.emit()
	await esperar(func() -> bool: return tela() == null and livre())


func testar_consulta() -> void:
	await chamar("Belmira")
	conferir("Belmira não quer ser atendida", "Dona Belmira puxa a neta" in tela().historia.text and not tela().perguntas.visible)
	await foto("recusa")
	await apertar("Não responder", tela())
	conferir("ignorar começa a consulta, com uma pergunta a menos", tela().perguntas.visible and tela().perguntas_feitas == 1)
	conferir("e ela conta o que sente", tela().historia.text.length() > 200)
	await foto("depois_da_recusa")
	var antes: int = Preconceito.maior_grau(partida, "Belmira")
	tela().escolher("tratar", "quinino")
	await esperar(func() -> bool: return tela().visible and tela().recomecar.visible)
	await sair()
	await chamar("Ambrosio")
	var quantos: int = partida.atendidos_hoje
	await apertar("Então procure outro", tela())
	conferir("mandar embora acaba a consulta", tela().recomecar.visible and not tela().perguntas.visible and partida.atendidos_hoje == quantos + 1)
	await foto("mandou_embora")
	await sair()
	partida.dormir()
	conferir("Ambrósio é o primeiro da fila", partida.fila[0] == vila.vida.Vida.posicao_na_fila("Ambrosio"))
	vila.abrir_consulta()
	await esperar(func() -> bool: return tela() != null and vila.cortina.modulate.a < 0.01)
	conferir("e volta mais humilde, sem conversa de remédio que falhou", "está de volta" in tela().historia.text and tela().perguntas.visible)
	await foto("voltou")
	tela().escolher("tratar", "repouso")
	await esperar(func() -> bool: return tela().visible and tela().recomecar.visible)
	await sair()


	while not partida.pendentes.is_empty():  # a notícia da cura leva uns dias para correr a vila
		partida.dormir()
	conferir("curada, Belmira desconfia menos", Preconceito.maior_grau(partida, "Belmira") < antes)


func testar_desculpa() -> void:
	partida.relacoes.deve = ["Belmira:cor"]
	partida.relacoes.mudou = {"Belmira:cor": -20, "Belmira:sexo": 0}
	partida.feito_hoje = [] as Array[String]
	partida.cidade = 0
	jogador.global_position = vila.sentimentos.porta("Belmira") + Vector3(6.5, 0, -0.5)  # perto da porta, longe da fogueira da festa
	await esperar(func() -> bool: return vila.sentimentos.livre())
	var visita: CharacterBody3D = vila.sentimentos.mandar("Belmira", vila.preconceito.desculpar)
	conferir("Belmira vem de casa e pede desculpa", await esperar(func() -> bool:
		return vila.conversando, 3000) and "fui à feira" in lido(vila.painel))
	await foto("desculpa")
	await apertar("Aceitar a desculpa")
	conferir("aceitar encerra o assunto", await esperar(livre) and partida.relacoes.deve.is_empty())
	await quadros(5)
	conferir("e ela vai embora", not is_instance_valid(visita) or visita.estado != "conversa")
	vila.legenda.text = ""
	for chave: String in ["preconceito:aprendeu:Belmira:cor", "preconceito:calou:Honorio:sexo", "afeto:chegou:Nicolau", "afeto:sumiram:Nicolau"]:
		if vila.aviso(chave) == chave or "{" in vila.aviso(chave):
			conferir("o aviso %s tem texto" % chave, false)


func testar_afetos() -> void:
	partida.feito_hoje = [] as Array[String]
	partida.intimidade.Juca = 20
	vila.prosa.solta("Juca", "Boa tarde.")
	await quadros(3)
	await foto("pergunta_de_quem_gosta")
	await apertar("gosta nesta vila")
	conferir("Juca fala de Rita", "Rita?" in lido(vila.painel) and "Juca>Rita" in partida.relacoes.sabe)
	await foto("juca_gosta")
	await apertar("levar um recado")
	conferir("o recado vai", partida.relacoes.disse.has("Juca>Rita") and vila.noticias.text != "")
	vila.fechar_painel()
	await esperar(livre)
	partida.relacoes.sabe.append("Perpetua>Ifigenia")
	partida.relacoes.puxa = ["Nicolau"]
	var linhas: Array = vila.afetos.linhas()
	conferir("o livro da vila conta quem se dá com quem (%d)" % linhas.size(), "Nicolau" in linhas[0] and linhas.any(func(l: String) -> bool: return "suspira" in l) and not linhas.any(func(l: String) -> bool: return "{" in l))
	vila.abrir_painel()
	vila.vida.capa()
	await apertar("se dá com quem")
	await foto("livro")
	vila.fechar_painel()
	conferir("elogiar é o ofício de quem bajula", vila.sentimentos.ato_de("bajula", "Nicolau").has("fala"))
