extends SceneTree
# Confere as contas dos caminhos de vida, do namoro e do doutor candidato, sem abrir a vila.
#   godot --headless --path . --script res://testes/testar_caminhos.gd

const Caminhos = preload("res://regras/caminhos.gd")
const Namoro = preload("res://regras/namoro.gd")
const Vida = preload("res://regras/vida.gd")
const Politica = preload("res://regras/politica.gd")
const RegrasPartida = preload("res://regras/partida.gd")
const Dupla = preload("res://regras/dupla.gd")
const Crimes = preload("res://regras/crimes.gd")
const QUEM := "Rita"

var falhas := 0


func _init() -> void:
	testar_entrada()
	testar_conta_do_botao()
	testar_dia_de_trabalho()
	testar_degraus()
	testar_noite()
	testar_economia()
	testar_querer()
	testar_namoro()
	testar_casamento()
	testar_irmaos()
	testar_acusacoes()
	testar_fim()
	testar_candidato()
	testar_guardar()
	testar_textos()
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func conferir(nome: String, veio: Variant, esperado: Variant) -> void:
	if veio == esperado:
		print("ok     ", nome)
	else:
		falhas += 1
		print("FALHOU %s: veio %s, esperado %s" % [nome, veio, esperado])


func nova(qual := "") -> Node:
	var p: Node = RegrasPartida.new()
	p.arquivo = "user://teste_caminhos/partida.save"
	p.acasos_ligados = false
	p.vida_ligada = false
	p.visitas_ligadas = false
	p.valentoes_ligados = false
	Vida.garantir(p)
	if qual:
		Caminhos.comecar_em(p, qual)
	return p


func testar_entrada() -> void:
	var p := nova()
	conferir("todo mundo começa doutor", [p.caminho.qual, Caminhos.LISTA.size()], ["doutor", 7])
	p.dinheiro = 5
	conferir("sem capital não se comercia", Caminhos.o_que_falta(p, "comerciante"), {"dinheiro": 20})
	p.dinheiro = 20
	conferir("com capital, sim", [Caminhos.escolher(p, "comerciante"), p.caminho.qual], [true, "comerciante"])
	conferir("uma vida por dia", [Caminhos.pode_escolher(p, "doutor"), Caminhos.escolher(p, "doutor")], [false, false])
	p.feito_hoje.clear()
	var fama: int = p.fama
	conferir("voltar à medicina não pede nada, só custa fama", [Caminhos.escolher(p, "doutor"), p.fama], [true, fama - Caminhos.SAIR_CUSTA])
	p.honra = 1
	conferir("bandido não se faz de gente boa", Caminhos.o_que_falta(p, "bandido"), {"honra_ate": 0})
	p.honra = 0
	conferir("de honra zero, já serve", Caminhos.o_que_falta(p, "bandido"), {})
	conferir("cangaceiro precisa ter ganhado uma briga", Caminhos.o_que_falta(p, "cangaceiro"), {"vitorias": 1})
	p.brigas["venceu"] = 1
	conferir("e quem ganhou entra", Caminhos.o_que_falta(p, "cangaceiro"), {})
	conferir("veneno pede alquimia", Caminhos.o_que_falta(p, "veneneiro"), {"alquimia": 2})
	p.free()


# Os números do documento: 75% de 16, mais 25% de 4, menos 10.
func testar_conta_do_botao() -> void:
	var p := nova("comerciante")
	conferir("de carisma no primeiro nível, a chance é a da tabela", [p.nivel("carisma"), Caminhos.chance(p, "sal")], [1, 75])
	conferir("0,75 x 16 + 0,25 x 4 - 10 = 3", Caminhos.media(p, "sal"), 3.0)
	p.caminho.feitos.comerciante = 16
	conferir("três degraus somam 12", Caminhos.chance(p, "sal"), 87)
	p.free()
	for qual: String in Caminhos.LISTA:
		p = nova(qual)
		p.dinheiro = 100000
		for id: String in Caminhos.LISTA[qual].trabalhos:
			var ficha: Dictionary = Caminhos.LISTA[qual].trabalhos[id]
			if ficha.has("luta"):
				continue
			var parte := Caminhos.chance(p, id) / 100.0
			var esperado: float = Caminhos.media(p, id)
			var soma := 0.0
			for i in 4000:
				var deu: bool = p.rumo.randf() < parte
				soma += ficha["sim" if deu else "nao"].get("dinheiro", 0) - ficha.get("custo", 0)
			# O erro da média de 4000 sorteios é o desvio dividido pela raiz de 4000. Quatro erros é folga de sobra.
			var tamanho: float = absf(ficha.sim.get("dinheiro", 0) - ficha.nao.get("dinheiro", 0))
			var erro := 4.0 * tamanho * sqrt(parte * (1.0 - parte)) / sqrt(4000.0) + 0.001
			conferir("%s, %s: 4000 vezes dão %.2f, e a conta diz %.2f" % [qual, id, soma / 4000, esperado], absf(soma / 4000 - esperado) <= erro, true)
		p.free()


func testar_dia_de_trabalho() -> void:
	var p := nova("comerciante")
	p.dinheiro = 100
	var vagas: int = p.vagas
	var doente: int = p.fila[0]
	var hora: float = p.relogio
	Caminhos.trabalhar(p, "sal")
	conferir("um trabalho leva uma hora, como uma consulta", p.relogio - hora, 1.0)
	conferir("um trabalho gasta a vez de um doente, e ele continua na fila", [p.atendidos_hoje, p.fila[0]], [1, doente])
	for i in vagas - 1:
		Caminhos.trabalhar(p, "sal")
	conferir("sem doente, ainda cabe o serão", [p.tem_paciente(), Caminhos.tem_tempo(p)], [false, true])
	Caminhos.trabalhar(p, "sal")
	conferir("e depois do serão, acabou", [Caminhos.tem_tempo(p), Caminhos.trabalhar(p, "sal")], [false, {}])
	p.free()
	p = nova("comerciante")
	Caminhos.fechar_o_consultorio(p)
	conferir("fechado o consultório, já se pode dormir", p.tem_paciente(), false)
	p.dinheiro = 9
	conferir("sem o custo, não se trabalha", Caminhos.pode_trabalhar(p, "sal"), false)
	p.free()
	p = nova("bandido")
	p.dinheiro = 2
	Caminhos.acabar(p, "bolso", false)
	Caminhos.sofrer(p, {"dinheiro": -5})
	conferir("ninguém fica devendo", p.dinheiro, 0)
	p.vida = 15
	Caminhos.sofrer(p, {"vida": -20})
	conferir("um trabalho machuca, mas não derruba", p.vida, 10)
	p.vida = 5
	Caminhos.sofrer(p, {"vida": -20})
	conferir("e também não cura", p.vida, 5)
	p.free()


func testar_degraus() -> void:
	var p := nova("santo")
	var subiu: Array[int] = []
	for i in 16:
		subiu.append(Caminhos.acabar(p, "rezar", true).subiu)
	conferir("sobe no 3, no 8 e no 16", [subiu[2], subiu[7], subiu[15], subiu.count(0)], [1, 2, 3, 13])
	conferir("o último degrau fica na história", "caminho_santo" in p.marcas, true)
	conferir("falhar não conta", [Caminhos.acabar(p, "rezar", false).subiu, Caminhos.feitos(p, "santo")], [0, 16])
	Caminhos.comecar_em(p, "doutor")
	Caminhos.comecar_em(p, "santo")
	conferir("quem volta não recomeça do zero, nem festeja de novo", [Caminhos.degrau(p), Caminhos.subir(p)], [3, 0])
	p.free()
	p = nova()
	p.acertos = 3
	p.dormir()
	conferir("do doutor quem conta é a cura", ["doutor_subiu_1" in p.avisos, Caminhos.degrau(p)], [true, 1])
	p.dormir()
	conferir("e só festeja uma vez", "doutor_subiu_1" in p.avisos, false)
	p.free()


func testar_noite() -> void:
	var p := nova("veneneiro")
	p.caminho.feitos.veneneiro = 8
	var antes: int = p.mala.venenos
	Caminhos.amanhecer(p)
	conferir("Dona Cicuta deixa um vidro por noite, seja qual for o degrau", p.mala.venenos, antes + 1)
	p.free()
	p = nova("santo")
	p.honra = -5
	Caminhos.amanhecer(p)
	conferir("santo sem honra cai", [p.caminho.qual, "caiu_santo" in p.avisos], ["doutor", true])
	p.free()
	p = nova("coronel")
	p.fama = 10
	Caminhos.amanhecer(p)
	conferir("coronel sem fama também", [p.caminho.qual, "caiu_coronel" in p.avisos], ["doutor", true])
	p.free()


# Nenhuma vida pode ser tão boa que as outras percam a graça. Vinte dias de trabalho, cem vezes.
func testar_economia() -> void:
	var rende := {}
	for qual: String in Caminhos.LISTA:
		if qual == "doutor":
			continue
		var soma := 0
		for vez in 60:
			var p := nova(qual)
			p.dinheiro = 60
			p.honra = 30
			p.fama = 70
			p.rumo.seed = vez
			for dia in 20:
				while Caminhos.tem_tempo(p):
					var pode: Array = Caminhos.LISTA[qual].trabalhos.keys().filter(func(id: String) -> bool:
						return not Caminhos.trabalho(p, id).has("luta") and Caminhos.pode_trabalhar(p, id))
					if pode.is_empty():
						Caminhos.gastar_a_vez(p)
						continue
					pode.sort_custom(func(a: String, b: String) -> bool: return Caminhos.media(p, a) > Caminhos.media(p, b))
					Caminhos.trabalhar(p, pode[0])
				Caminhos.amanhecer(p)
				p.atendidos_hoje = 0
				p.feito_hoje.clear()
				p.fama = maxi(p.fama, 40)
				p.suspeita = 0
			soma += p.dinheiro - 60
			p.free()
		rende[qual] = soma / 60 / 20
	print("       moedas por dia, só com o trabalho que mais rende: ", rende)
	conferir("nenhum caminho dá prejuízo a quem insiste", rende.values().all(func(n: int) -> bool: return n >= 0), true)
	conferir("santo é o que menos rende", rende.values().min(), rende.santo)


func testar_querer() -> void:
	var p := nova()
	conferir("ninguém começa decidido", p.coracao.quer, "")
	p.intimidade[QUEM] = 80
	p.povo.gente[QUEM].estado = "solteiro"
	conferir("sem dizer sim, não há namoro", Namoro.pode_cortejar(p, QUEM), false)
	Namoro.decidir(p, false)
	conferir("quem não quer deixa a marca", ["viveu_so" in p.marcas, Namoro.pode_cortejar(p, QUEM)], [true, false])
	Namoro.decidir(p, true)
	conferir("e pode mudar de ideia", ["viveu_so" in p.marcas, Namoro.pode_cortejar(p, QUEM)], [false, true])
	for id: String in p.povo.gente:
		if Vida.idade(p, id) < Namoro.ADULTO:
			p.intimidade[id] = 100
			conferir("%s é jovem demais, e o jogo não oferece" % id, Namoro.pode_cortejar(p, id), false)
	p.free()


func par(p: Node) -> void:
	p.intimidade[QUEM] = 80
	p.povo.gente[QUEM].estado = "solteiro"
	Namoro.decidir(p, true)
	Namoro.cortejar(p, QUEM)


func testar_namoro() -> void:
	var p := nova()
	par(p)
	conferir("o namoro começa com 20", [p.coracao.fase, p.coracao.amor], ["namoro", 20])
	conferir("um de cada vez", Namoro.cortejar(p, "Juca"), false)
	conferir("quem namora não diz não sem terminar", Namoro.decidir(p, false), false)
	# Rita pensa [1, -2, 1]. Com o cangaceiro, [0, -1, 0], o cosseno é 2 / raiz de 6.
	Caminhos.comecar_em(p, "cangaceiro")
	conferir("Rita gosta de quem enfrenta coronel", snappedf(Namoro.combina(p, QUEM), 0.001), snappedf(2.0 / sqrt(6.0), 0.001))
	conferir("e o passeio vale 11 em vez de 8", Namoro.quanto_vale(p, "passeio"), 11)
	Caminhos.comecar_em(p, "coronel")
	conferir("com coronel, vale 5", Namoro.quanto_vale(p, "passeio"), 5)
	Caminhos.comecar_em(p, "doutor")
	p.dinheiro = 5
	conferir("o presente custa 5", [Namoro.fazer(p, "presente"), p.dinheiro], [true, 0])
	conferir("cada gesto uma vez por dia", Namoro.fazer(p, "presente"), false)
	p.coracao.gesto = p.dia - 3
	var antes: int = p.coracao.amor
	Namoro.amanhecer(p)
	conferir("sem gesto, esfria 3", p.coracao.amor, antes - 3)
	p.coracao.amor = 2
	Namoro.amanhecer(p)
	conferir("no zero, acaba", [p.coracao.com, "namoro_cansou:" + QUEM in p.avisos, Namoro.pode_cortejar(p, QUEM)], ["", true, false])
	p.free()


func noivar(p: Node) -> void:
	par(p)
	p.coracao.amor = 100
	p.itens.append("alianca")
	while p.coracao.fase == "namoro":
		p.feito_hoje.clear()
		p.coracao.amor = 100
		Namoro.pedir(p)


func testar_casamento() -> void:
	var p := nova()
	par(p)
	p.coracao.amor = 70
	conferir("sem aliança não se pede", Namoro.pode_pedir(p), false)
	p.free()
	p = nova()
	noivar(p)
	conferir("o sim gasta a aliança e marca o dia", ["alianca" in p.itens, p.coracao.dia], [false, p.dia + 3])
	conferir("ainda não é o dia", Namoro.e_o_dia(p), false)
	p.dia += 3
	Namoro.casar(p)
	conferir("casados", [p.coracao.fase, p.povo.gente[QUEM].estado, "bento_casou" in p.marcas], ["casado", "casado", true])
	p.dinheiro = 0
	p.vida = 50
	Namoro.amanhecer(p)
	conferir("são dois trabalhando e um cuidando do outro", [p.dinheiro, p.vida], [Namoro.DOTE, 50 + Namoro.CUIDADO])
	conferir("quem casou com o doutor não casa com mais ninguém", Vida.em_cena(p, QUEM), true)
	p.free()


# Cada irmão tem o seu amor: quem casou foi Bento, e Teresa continua solteira.
func testar_irmaos() -> void:
	var p := nova()
	noivar(p)
	var marcado: int = p.coracao.dia
	p.trocar_de_protagonista()
	conferir("Teresa não herda o noivado do irmão", [p.coracao.com, p.dupla.outro.coracao.com], ["", QUEM])
	Namoro.decidir(p, true)
	conferir("nem pode namorar a noiva dele", Namoro.pode_cortejar(p, QUEM), false)
	conferir("que também não noiva com mais ninguém", Vida.em_cena(p, QUEM), true)
	for _noite in 5:
		p.dia += 1
		Dupla.descansar(p.dupla)
	p.trocar_de_protagonista()
	conferir("o casamento esperou por ele", [p.coracao.dia, Namoro.e_o_dia(p)], [marcado + 5, false])
	p.dia = p.coracao.dia
	Namoro.casar(p)
	p.trocar_de_protagonista()
	p.coracao.merge({"quer": "sim", "com": "Juca", "fase": "casado", "amor": 50}, true)
	Namoro.terminar(p, "terminou")
	conferir("se um se separa, o outro continua casado", ["bento_casou" in p.marcas, p.dupla.outro.coracao.fase], [true, "casado"])
	p.guardar()
	var lida := nova()
	lida.carregar()
	conferir("a partida guarda os dois amores", [lida.coracao.com, lida.dupla.outro.coracao.com], ["", QUEM])
	p.free()
	lida.free()


# O soldado diz de que acusa quem trabalha fora da lei.
func testar_acusacoes() -> void:
	for qual: String in Caminhos.LISTA:
		for id: String in Caminhos.LISTA[qual].trabalhos:
			var ficha: Dictionary = Caminhos.LISTA[qual].trabalhos[id]
			if ficha.sim.get("suspeita", 0) <= 0:
				continue
			var p := nova(qual)
			conferir("%s, %s: o crime é um dos que a polícia conhece" % [qual, id], Caminhos.crime(p, id) in Crimes.TODOS, true)
			Caminhos.sofrer(p, ficha.sim, 1, Caminhos.crime(p, id))
			conferir("%s, %s: e vai para a ficha" % [qual, id], p.acusacoes.keys(), [Caminhos.crime(p, id)])
			p.free()


func testar_fim() -> void:
	var p := nova()
	noivar(p)
	p.dia = p.coracao.dia + Namoro.ESPERA
	Namoro.amanhecer(p)
	conferir("quem se atrasa um dia ainda casa", Namoro.e_o_dia(p), true)
	p.dia += 1
	var honra: int = p.honra
	Namoro.amanhecer(p)
	conferir("quem falta perde o par e a honra", [p.coracao.com, p.honra < honra, "namoro_altar:" + QUEM in p.avisos], ["", true, true])
	p.free()
	p = nova()
	noivar(p)
	p.dia += 3
	Namoro.casar(p)
	Namoro.terminar(p, "terminou")
	conferir("terminar solta os dois", [p.povo.gente[QUEM].estado, "bento_casou" in p.marcas, QUEM in p.coracao.foram], ["solteiro", false, true])
	p.free()


func testar_candidato() -> void:
	var p := nova("coronel")
	p.dinheiro = 100
	p.fama = 70
	Politica.abrir_campanha(p)
	conferir("fazendeiro sem fazenda não se candidata", Politica.candidatar(p), false)
	p.caminho.feitos.coronel = 8
	conferir("coronel, sim", [Politica.candidatar(p), p.politica.apoio, p.dinheiro], [true, "Bento", 70])
	conferir("e o nome entra na lista", Politica.candidatos(p).back(), "Bento")
	conferir("não se apoia outro depois", Politica.apoiar("Honorio", p), false)
	p.free()
	var ganhou := {"parado": 0, "trabalhando": 0}
	for modo: String in ganhou:
		for i in 200:
			p = nova("coronel")
			p.urna.seed = i
			p.dado.seed = i
			p.dinheiro = 300
			p.fama = 70
			p.caminho.feitos.coronel = 8
			Politica.abrir_campanha(p)
			Politica.candidatar(p)
			for dia in (4 if modo == "trabalhando" else 0):
				Politica.discursar("cabresto", p)
				for bloco: String in Politica.JURADOS:
					Politica.pedir(bloco, "comprar" if p.dinheiro >= Politica.preco_da_turma(bloco, p) else "convencer", p)
				p.feito_hoje.clear()
			var conta := Politica.apurar(p, "Bento")
			ganhou[modo] += int(conta.vencedor == "Bento")
			if conta.vencedor == "Bento" and ganhou[modo] == 1:
				conferir("ganhar vale oito feitos e a cadeira", [Caminhos.feitos(p, "coronel"), p.politica.governo, "governo_Bento" in p.marcas], [16, "Bento", true])
			p.free()
	print("       vitórias do doutor em 200: ", ganhou)
	conferir("parado ganha pouco, e com campanha ganha quase sempre", ganhou.parado < 60 and ganhou.trabalhando > 130, true)


func testar_guardar() -> void:
	var p := nova("cangaceiro")
	p.caminho.feitos.cangaceiro = 5
	par(p)
	DirAccess.make_dir_recursive_absolute("user://teste_caminhos")
	p.guardar()
	var outra := nova()
	outra.carregar()
	conferir("o caminho e o coração voltam com a partida", [outra.caminho.qual, Caminhos.degrau(outra), outra.coracao.com], ["cangaceiro", 1, QUEM])
	DirAccess.remove_absolute(p.arquivo)
	p.free()
	outra.free()


func testar_textos() -> void:
	var t: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/caminhos.json"))
	conferir("cada caminho tem texto", t.caminhos.keys(), Caminhos.LISTA.keys())
	for qual: String in Caminhos.LISTA:
		var ficha: Dictionary = t.caminhos[qual]
		conferir("%s: quatro nomes, três festas e todos os trabalhos" % qual,
			[ficha.degraus.size(), ficha.subiu.size(), ficha.get("trabalhos", {}).keys()], [4, 3, Caminhos.LISTA[qual].trabalhos.keys()])
		for exigencia: String in Caminhos.LISTA[qual].exige:
			conferir("%s: a exigência %s tem nome" % [qual, exigencia], t.exige.has(exigencia), true)
	for qual: String in ["santo", "coronel"]:
		conferir("quem cai ouve por quê: " + qual, t.caminhos[qual].has("caiu"), true)
	conferir("cada gesto tem fala", [t.namoro.gestos.keys(), t.namoro.gostou.keys()], [Namoro.GESTOS.keys(), Namoro.GESTOS.keys()])
	var fim: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/historia.json")).epilogos
	conferir("cada vida tem uma linha no fim", Caminhos.LISTA.keys().all(func(qual: String) -> bool: return fim.has("caminho_" + qual)) and fim.has_all(["bento_casou", "viveu_so"]), true)
