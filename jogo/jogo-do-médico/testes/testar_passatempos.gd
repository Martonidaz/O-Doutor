extends SceneTree
# Confere as contas dos passatempos de rua e das andanças, sem abrir a vila.
#   godot --headless --path . --script res://testes/testar_passatempos.gd

const Partida = preload("res://regras/partida.gd")
const Jogos = preload("res://regras/passatempos.gd")
const Andancas = preload("res://regras/andancas.gd")
const Missoes = preload("res://regras/missoes.gd")

var falhas := 0
var dado := RandomNumberGenerator.new()


func _init() -> void:
	dado.seed = 1878
	testar_sorte()
	testar_queda()
	testar_malha()
	testar_badoque()
	testar_coco()
	testar_adivinhas()
	testar_argolinhas()
	testar_gruta()
	testar_colecoes()
	testar_textos()
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func conferir(nome: String, valor: Variant, esperado: Variant) -> void:
	var passou: bool = valor == esperado
	print("ok     " if passou else "FALHOU ", nome, "" if passou else ": veio %s, devia ser %s" % [valor, esperado])
	if not passou:
		falhas += 1


func ler(nome: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://textos/%s.json" % nome))


# --- As contas dos jogos -----------------------------------------------------

# Dez mil rodadas de dez tentativas com 40% de erro. A média da binomial é n(1 - p) = 6, e o desvio padrão de uma
# rodada é raiz(n p (1 - p)) = 1,55. O da média é esse dividido por raiz(10000) = 0,0155. Quatro desvios são 0,062.
func testar_sorte() -> void:
	var soma := 0
	for i in 10000:
		soma += Jogos.acertos(10, 0.4, dado)
	conferir("o rival que erra 40%% acerta 6 em 10, na média: %.3f" % (soma / 10000.0), absf(soma / 10000.0 - 6.0) < 0.062, true)
	conferir("sem descuido não erra, com descuido inteiro não acerta", [Jogos.acertos(10, 0.0, dado), Jogos.acertos(10, 1.0, dado)], [10, 0])
	conferir("mais ponto ganha", [Jogos.quem_ganhou(5, 3), Jogos.quem_ganhou(3, 5), Jogos.quem_ganhou(4, 4)], [1, -1, 0])


func testar_queda() -> void:
	conferir("no meio vale o empurrão inteiro", is_equal_approx(Jogos.empurrao(0.0, 1), Jogos.EMPURRAO), true)
	conferir("a meio caminho não vale nada", is_zero_approx(Jogos.empurrao(0.5, 1)), true)
	conferir("na ponta perde, dos dois lados igual", Jogos.empurrao(1.0, 1) < 0.0 and Jogos.empurrao(1.0, 1) == Jogos.empurrao(-1.0, 1), true)
	conferir("vigor ajuda", Jogos.empurrao(0.0, 5) > Jogos.empurrao(0.0, 1), true)
	conferir("o arranco vem no fim de cada cinco segundos", [Jogos.no_arranco(1.0), Jogos.no_arranco(4.0), Jogos.no_arranco(6.0), Jogos.no_arranco(9.0)], [false, true, false, true])
	conferir("quem se descuida empurra menos", Jogos.forca_do_rival(1.0, 0.8) < Jogos.forca_do_rival(1.0, 0.1), true)


func testar_malha() -> void:
	conferir("o dobro da velocidade leva quatro vezes mais longe", is_equal_approx(Jogos.corrida_do_disco(8.0), 4.0 * Jogos.corrida_do_disco(4.0)), true)
	conferir("velocidade_para é a conta ao contrário", is_equal_approx(Jogos.corrida_do_disco(Jogos.velocidade_para(Jogos.PINO)), Jogos.PINO), true)
	conferir("há força para passar do pino", Jogos.corrida_do_disco(Jogos.FORCA_MAXIMA) > Jogos.PINO + 2.0, true)
	conferir("reto, com a força certa, derruba", Jogos.pontos_da_malha([Jogos.onde_para(0.0, Jogos.velocidade_para(Jogos.PINO))], [Vector2(1, 11)]), [3, 0] as Array[int])
	conferir("sem derrubar, só o mais perto marca", Jogos.pontos_da_malha([Vector2(0.9, 11)], [Vector2(0.5, 11), Vector2(3, 9)]), [0, 1] as Array[int])
	# A distância ao pino é a raiz de dois erros normais somados ao quadrado: a curva de Rayleigh, de média 1,2533 x erro.
	var soma := 0.0
	for i in 10000:
		soma += Jogos.disco_do_rival(0.4, dado).distance_to(Vector2(0, Jogos.PINO))
	conferir("o rival erra, na média, 1,2533 x 0,61 = 0,765 m: %.3f" % (soma / 10000.0), absf(soma / 10000.0 - 0.7645) < 0.02, true)


func testar_badoque() -> void:
	conferir("a 26 m a bolinha leva um segundo e cai 4,9 m", [Jogos.tempo_de_voo(26.0), is_equal_approx(Jogos.queda(26.0), 4.9)], [1.0, true])
	for i in Jogos.CABACAS.size():
		var metros: float = Jogos.CABACAS[i].longe
		var la := Jogos.cabaca(i, 3.0 + Jogos.tempo_de_voo(metros))
		var mira := (la - Vector2(0, 1.5) + Vector2(0, Jogos.queda(metros))) / metros
		conferir("quem soma a queda e o balanço acerta a cabaça %d" % i, Jogos.acertou(mira, 3.0, range(i)), i)
		conferir("quebrada, não conta de novo", Jogos.acertou(mira, 3.0, range(i + 1)) != i, true)
	var longe: Dictionary = Jogos.CABACAS[4]
	conferir("quem mira direto na de longe erra", Jogos.acertou((Jogos.cabaca(4, 3.0) - Vector2(0, 1.5)) / float(longe.longe), 3.0, [0, 1, 2, 3]), -1)


func testar_coco() -> void:
	var notas := Jogos.toada(dado)
	var em_ordem := range(1, notas.size()).all(func(i: int) -> bool: return notas[i].quando >= notas[i - 1].quando)
	conferir("a toada vem na ordem do tempo", em_ordem, true)
	conferir("tem dez compassos de pelo menos quatro batidas", notas.size() >= 40, true)
	conferir("na hora, quase e fora", [Jogos.valor_da_batida(0.05), Jogos.valor_da_batida(-0.15), Jogos.valor_da_batida(0.3)], [1.0, 0.5, 0.0])


func testar_adivinhas() -> void:
	var perguntas: Array = ler("passatempos").adivinhas.perguntas
	var ruins := perguntas.filter(func(p: Dictionary) -> bool: return p.respostas.size() != 4 or p.get("explica", "") == "" or p.respostas.any(func(r: String) -> bool: return p.respostas.count(r) > 1))
	conferir("toda adivinha tem quatro respostas diferentes e um porquê", ruins, [])
	var saem := Jogos.sortear(perguntas.size(), range(perguntas.size() - 3), dado)
	saem.sort()
	conferir("só saem as que ainda não caíram", saem, range(perguntas.size() - 3, perguntas.size()))
	conferir("quando acabam, começa de novo", Jogos.sortear(perguntas.size(), range(perguntas.size()), dado).size(), Jogos.PERGUNTAS)
	# As contas que as respostas afirmam.
	var sem_par := 1.0
	for i in 23:
		sem_par *= (365.0 - i) / 365.0
	conferir("com 23 pessoas passa da metade, com 22 não: %.3f" % (1.0 - sem_par), [1.0 - sem_par > 0.5, 1.0 - sem_par / ((365.0 - 22) / 365.0) > 0.5], [true, false])
	conferir("nove doentes em cento e oito línguas manchadas é um em doze", 9.0 / 108.0, 1.0 / 12.0)
	var trocou := 0
	for i in 30000:  # a caixa do prêmio e a escolhida: trocar ganha sempre que a primeira escolha errou
		trocou += int(dado.randi() % 3 != dado.randi() % 3)
	conferir("trocar de caixa ganha duas em três: %.3f" % (trocou / 30000.0), absf(trocou / 30000.0 - 2.0 / 3.0) < 0.011, true)


func testar_argolinhas() -> void:
	var z := Jogos.argola(0).z
	var x := Jogos.argola(0).x
	conferir("a galope e por baixo, pega", Jogos.pegou_argola(0, Vector3(x, 0, z - 0.1), Vector3(x, 0, z + 0.1), 8.0), true)
	conferir("a passo, não", Jogos.pegou_argola(0, Vector3(x, 0, z - 0.1), Vector3(x, 0, z + 0.1), 3.0), false)
	conferir("do outro lado da estrada, não", Jogos.pegou_argola(0, Vector3(x - 2.0, 0, z - 0.1), Vector3(x - 2.0, 0, z + 0.1), 8.0), false)
	conferir("o que vale é o x na hora de cruzar, e não no fim do quadro", Jogos.pegou_argola(0, Vector3(x, 0, z - 0.1), Vector3(x + 3.0, 0, z + 2.9), 8.0), true)
	conferir("no tempo dado, o galope mais lento chega ao fim", Jogos.fim_da_pista() - Jogos.LARGADA < Jogos.TEMPO_DA_CORRIDA * Jogos.GALOPE, true)


# --- As andanças -------------------------------------------------------------

func testar_gruta() -> void:
	conferir("as linhas da gruta têm o mesmo tamanho", Andancas.GRUTA.all(func(linha: String) -> bool: return linha.length() == Andancas.GRUTA[0].length()), true)
	var longe := {}
	for achado: String in Andancas.achados_de("gruta"):
		longe[achado] = Andancas.passos_ate(Andancas.ACHADOS[achado].letra)
	conferir("da entrada se chega a tudo: %s" % longe, longe.values().min() > 0, true)
	conferir("a arca é o mais fundo ou quase", longe.values().filter(func(n: int) -> bool: return n > longe.arca).size() <= 1, true)


func testar_colecoes() -> void:
	var partida: Node = Partida.new()
	partida.comecar()
	var fama: int = partida.fama
	conferir("a primeira folha não fecha nada", Andancas.achar(partida, "folhas", 0).fechou, false)
	conferir("a mesma folha não conta duas vezes", [Andancas.achar(partida, "folhas", 0), Andancas.quantos(partida, "folhas")], [{}, 1])
	conferir("seis folhas pedem seis", Andancas.tem(partida, {"folhas": 6}), false)
	for i in range(1, Andancas.FOLHAS.size()):
		Andancas.achar(partida, "folhas", i)
	conferir("com as doze, fecha e dá fama", [Andancas.tem(partida, {"folhas": 12}), partida.fama - fama], [true, 4])
	conferir("um achado pedido pelo nome", Andancas.tem(partida, {"achados": ["arca"]}), false)
	Andancas.achar(partida, "achados", "arca")
	conferir("e depois de achado", Andancas.tem(partida, {"achados": ["arca"]}), true)
	Missoes.aplicar(partida, {"item": "caderno_de_campo"})
	Missoes.aplicar(partida, {"item": "caderno_de_campo"})
	conferir("uma missão dá o item uma vez só", partida.itens.count("caderno_de_campo"), 1)
	partida.free()


func testar_textos() -> void:
	var jogos := ler("passatempos")
	var textos := ler("andancas")
	conferir("todo passatempo tem rival, e todo rival tem passatempo", jogos.lugares.keys(), Jogos.LISTA.keys())
	conferir("todo lugar tem nome", textos.lugares.keys(), Andancas.LUGARES.keys())
	conferir("todo achado tem texto", textos.achados.keys(), Andancas.ACHADOS.keys())
	conferir("todo bicho tem texto", textos.bichos.keys(), Andancas.BICHOS)
	conferir("toda folha tem uma sextilha", textos.folhas.map(func(f: String) -> int: return f.count("\n") + 1), Andancas.FOLHAS.map(func(_f: Vector3) -> int: return 6))
	var mudas := []
	for lugar: Dictionary in jogos.lugares.values():
		for frase: String in lugar.falas + lugar.conversa + [lugar.ganhou, lugar.perdeu, lugar.empatou]:
			ouvir(lugar.rival, frase, mudas)
	for pergunta: Dictionary in jogos.adivinhas.perguntas:
		ouvir(jogos.lugares.adivinhas.rival, pergunta.pergunta, mudas)
	for coisa: Dictionary in textos.achados.values() + textos.bichos.values():
		ouvir("Narrador", coisa.texto, mudas)
	for folha: String in textos.folhas:
		ouvir("Romão do Vento", folha, mudas)
	conferir("tudo o que se fala tem voz", mudas, [])


# O nome do arquivo é a mesma conta de Som.arquivo_da_fala.
func ouvir(quem: String, frase: String, mudas: Array) -> void:
	if not ResourceLoader.exists("res://som/falas/%s.ogg" % (quem + "|" + frase).md5_text()):
		mudas.append([quem, frase.left(30)])
