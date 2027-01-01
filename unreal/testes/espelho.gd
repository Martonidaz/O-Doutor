extends SceneTree
# Joga a mesma partida nos dois motores. Um jogador de mentira faz escolhas sorteadas, e a cada noite o
# estado inteiro da partida vira texto. O texto do Godot e o do C++ têm de ser iguais, letra por letra.
# Quem compara é unreal/testes/conferir.sh.

const RegrasPartida = preload("res://regras/partida.gd")
const Bichos = preload("res://regras/bichos.gd")
const Borboleta = preload("res://regras/borboleta.gd")
const Caca = preload("res://regras/caca.gd")
const Caminhos = preload("res://regras/caminhos.gd")
const Casa = preload("res://regras/casa.gd")
const Casos = preload("res://regras/casos.gd")
const Comercio = preload("res://regras/comercio.gd")
const Doencas = preload("res://regras/doencas.gd")
const Habilidades = preload("res://regras/habilidades.gd")
const Impostos = preload("res://regras/impostos.gd")
const Missoes = preload("res://regras/missoes.gd")
const Namoro = preload("res://regras/namoro.gd")
const Pesca = preload("res://regras/pesca.gd")
const Politica = preload("res://regras/politica.gd")
const Posse = preload("res://regras/posse.gd")
const Roca = preload("res://regras/roca.gd")
const Vida = preload("res://regras/vida.gd")
const Xadrez = preload("res://regras/xadrez.gd")
const Aparencia = preload("res://vila/aparencia.gd")

const PARTIDAS := 4
const NOITES := 150

var falhas := 0
var escolha := RandomNumberGenerator.new()  # o dado do jogador de mentira
var pacientes: Array = JSON.parse_string(FileAccess.get_file_as_string("res://textos/consulta.json")).pacientes


func _init() -> void:
	testar_espelho()
	testar_xadrez()
	testar_corpos()
	quit()


func um_de(lista: Array) -> Variant:
	return lista[escolha.randi() % lista.size()]


func testar_espelho() -> void:
	for qual in PARTIDAS:
		jogar(qual + 1)


func jogar(semente: int) -> void:
	escolha.seed = semente
	var partida: Node = RegrasPartida.new()
	partida.arquivo = "user://espelho/partida.save"
	partida.dado.seed = semente
	partida.comecar()
	partida.semente = semente * 1000
	partida.acaso.seed = semente * 1000
	partida.povo = Vida.nova(partida)
	partida.dinheiro = 60 * semente
	var antes := {}
	for noite in NOITES:
		for vez in 12:
			if partida.tem_paciente():
				atender(partida)
		for vez in 12:
			agir(partida)
		partida.dormir(escolha.randf() < 0.8)
		if noite % 10 == 9:
			partida.guardar()
			print("%d/%d carregou %s" % [semente, noite, partida.carregar()])
		for nome: String in RegrasPartida.GUARDADOS:
			var agora := str(hash(partida.get(nome)) if nome == "mapa_visto" else partida.get(nome))
			if antes.get(nome, "") != agora:
				print("%d/%d %s: %s" % [semente, noite, nome, agora])
				antes[nome] = agora
	partida.free()


func atender(partida: Node) -> void:
	var ficha: Dictionary = pacientes[partida.fila[0]]
	var vez: Dictionary = partida.atendimento()
	var doencas: Array = Doencas.DOENCAS.keys()
	var doenca: String = vez.doenca if vez.doenca else um_de(doencas)
	var acao: String = um_de(["tratar", "tratar", "tratar", "admitir", "tonico"])
	if acao == "tonico" and not partida.tem_tonico():
		acao = "admitir"
	var remedio: String = ""
	if acao == "tratar":
		remedio = Casos.remedio_de(doenca if escolha.randf() < 0.7 else um_de(doencas))
		if not partida.pode_usar(remedio):
			acao = "admitir"
			remedio = ""
	var pechincha: bool = partida.vai_pechinchar(ficha.id)
	if pechincha:
		partida.pechinchar(ficha.id, um_de(["metade", "firme", "ervas"]))
	var extra := {"tipo": vez.tipo, "fase": vez.fase, "riscadas": vez.riscadas}
	var fim: Dictionary = partida.atender(ficha.id, acao, doenca, remedio, escolha.randf() < 0.5, {}, um_de(Habilidades.JEITOS.keys()), 10 + escolha.randi() % 50, extra)
	print("%s %s %s %s %s" % [ficha.id, acao, doenca, pechincha, fim])


func agir(partida: Node) -> void:
	var quem: String = um_de(partida.intimidade.keys() + ["Tonho", "Zefa", "Firmino", "Rita"])
	match escolha.randi() % 30:
		0:
			partida.falar_solto(um_de(["convencer", "mentir", "intimidar"]), quem)
		1:
			partida.aproximar(quem, escolha.randi_range(-25, 25))
		2:
			partida.colher()
		3:
			partida.alimentar(40, 60)
		4:
			for receita: String in RegrasPartida.RECEITAS:
				if partida.pode_preparar(receita):
					partida.preparar(receita)
		5:
			var item: String = um_de(RegrasPartida.LOJA.keys())
			if partida.pode_comprar(item):
				partida.comprar(item)
		6:
			var loja: String = um_de(Comercio.LOJAS.keys())
			var venda := Comercio.a_venda(loja)
			if not venda.is_empty():
				Comercio.comprar(um_de(venda), loja, partida)
		7:
			var caminho: String = um_de(Caminhos.LISTA.keys())
			if Caminhos.pode_escolher(partida, caminho):
				Caminhos.escolher(partida, caminho)
		8:
			var trabalhos: Dictionary = Caminhos.LISTA[partida.caminho.qual].trabalhos
			for id: String in trabalhos:
				if not trabalhos[id].has("luta") and Caminhos.pode_trabalhar(partida, id):
					print(Caminhos.trabalhar(partida, id))
					break
		9:
			Namoro.decidir(partida, true)
			Namoro.cortejar(partida, quem)
		10:
			for gesto: String in Namoro.GESTOS:
				if Namoro.pode_o_gesto(partida, gesto):
					Namoro.fazer(partida, gesto)
		11:
			if Namoro.pode_pedir(partida):
				print("pedido: ", Namoro.pedir(partida))
		12:
			Politica.apoiar(um_de(Politica.candidatos(partida) + ["ninguem"]), partida)
		13:
			if Politica.pode_se_candidatar(partida):
				Politica.candidatar(partida)
		14:
			if Politica.em_campanha(partida):
				print(Politica.pesquisar(partida))
				if partida.politica.apoio:
					Politica.discursar(um_de(Politica.TEMAS.keys()), partida)
		15:
			Roca.semear(partida.campo.roca, escolha.randi() % 4, um_de(Roca.PLANTAS.keys()), partida.chove())
		16:
			for onde in partida.campo.roca.canteiros.size():
				if Roca.madura(partida.campo.roca.canteiros[onde]):
					Roca.colher(partida, onde)
		17:
			var lugar: String = um_de(Pesca.POR_DIA.keys())
			print(Pesca.levar(Pesca.sortear(lugar, escolha.randf() < 0.5, partida.dado), lugar, partida))
		18:
			if not Caca.fechado(partida):
				Caca.levar(um_de(Caca.BICHOS.keys()), partida)
		19:
			for conta in partida.fisco.contas.size():
				Impostos.pagar(0, partida)
		20:
			if not partida.fisco.contas.is_empty():
				Impostos.pedir_prazo(0, partida)
		21:
			for bicho: Dictionary in Posse.a_venda(partida):
				Posse.comprar(bicho.id, partida)
				break
		22:
			for bicho: Dictionary in Posse.meus(partida):
				if Posse.come(bicho.id) != "" and Bichos.pode_dar_comida(partida, bicho.id, Posse.come(bicho.id)):
					Bichos.dar_comida(partida, bicho.id, Posse.come(bicho.id))
		23:
			partida.acabar_briga(um_de(["venceu", "perdeu", "fugiu"]), escolha.randf() < 0.3)
		24:
			partida.levantar_suspeita(escolha.randi_range(-10, 10))
		25:
			partida.anotar(um_de(["curou", "errou", "matou", "mentiu"]), quem)
		26:
			if partida.pode_se_tratar():
				partida.tratar_de_si()
			partida.correr(0.4)
			partida.descansar(1.5)
		27:
			partida.cuidar_de_si(um_de(partida.asseio.keys()))
		28:
			Casa.comprar_escritura(partida)
			Casa.comprar(um_de(Casa.MOVEIS.keys()), 10, partida)
		29:
			if not partida.acaso_de_hoje.is_empty():
				print(partida.acaso_de_hoje)
			if quem in partida.inimigos:
				partida.fazer_as_pazes(quem)


# O adversário do xadrez joga sozinho: trinta lances de cada lado.
func testar_xadrez() -> void:
	escolha.seed = 64
	var jogo: RefCounted = Xadrez.nova()
	for lance in 60:
		var opcoes: Array = jogo.lances()
		if opcoes.is_empty():
			break
		var qual: Variant = um_de(opcoes)
		print(qual)
		jogo.jogar(qual)
	print(jogo.casas)


# Mil passantes: as contas de altura, peso e cor dependem de cada casa decimal.
func testar_corpos() -> void:
	for semente in 1000:
		print(Aparencia.sortear(semente, semente % 7))
