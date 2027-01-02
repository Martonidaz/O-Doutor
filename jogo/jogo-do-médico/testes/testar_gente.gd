extends SceneTree
# Ninguém é igual a ninguém: compara duas a duas as pessoas com nome e mil passantes sorteados,
# e confere se cada doença tem uma cara só dela.
#   godot --headless --path . -s testes/testar_gente.gd

const Aparencia = preload("res://vila/aparencia.gd")
const Tracos = preload("res://vila/tracos.gd")
const Quadro = preload("res://regras/quadro.gd")
const Casos = preload("res://regras/casos.gd")
const Luta = preload("res://vila/luta.gd")
const Passada = preload("res://regras/passada.gd")
# A distância entre duas pessoas é a de Pitágoras, só que com 53 lados em vez de 2: tira-se a diferença de cada
# número, eleva-se ao quadrado, soma-se tudo e tira-se a raiz. Dois números sorteados entre -1 e 1 distam em média
# 2/3, e por isso duas pessoas ao acaso ficam perto de 6. Abaixo de 2,5 um olho atento já as confundiria.
const LONGE := 2.5

var falhas := 0


func conferir(nome: String, certo: bool) -> void:
	print("%s %s" % ["ok    " if certo else "FALHOU", nome])
	falhas += int(not certo)


func _init() -> void:
	# A Partida ainda não existe aqui, e estes arquivos não precisam dela.
	gente()
	doencas()
	brigas()
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func mais_perto(filas: Array[PackedFloat64Array], nomes: Array) -> Array:
	var menor := INF
	var par := ""
	for i in filas.size():
		for j in range(i + 1, filas.size()):
			var soma := 0.0
			for k in filas[i].size():
				var d := filas[i][k] - filas[j][k]
				soma += d * d
			if soma < menor:
				menor = soma
				par = "%s e %s" % [nomes[i], nomes[j]]
	return [sqrt(menor), par]


func gente() -> void:
	var pessoas: Dictionary = Aparencia.ler().pessoas
	var escritos := Tracos.ler()
	conferir("as %d pessoas com nome têm traços escritos" % pessoas.size(), pessoas.keys().all(func(nome: String) -> bool: return escritos.has(nome)))
	conferir("e não sobra traço de quem não existe", escritos.keys().all(func(nome: String) -> bool: return pessoas.has(nome)))
	var filas: Array[PackedFloat64Array] = []
	var nomes: Array = []
	var modos := {}
	var andares := {}
	for nome: String in pessoas:
		if "," in nome and pessoas.has(nome.get_slice(",", 0)):  # "Inácia, moça" é a própria Inácia, mais nova
			continue
		var t := Tracos.de_nome(nome, pessoas[nome])
		filas.append(Tracos.em_fila(t))
		nomes.append(nome)
		modos[str([t.repouso, t.cacoete, t.luta])] = nome
		andares[str(Passada.pessoal(Passada.JEITOS[pessoas[nome].get("andar", "comum")], t.andar))] = nome
	var perto := mais_perto(filas, nomes)
	conferir("as duas pessoas mais parecidas (%s) distam %.2f" % [perto[1], perto[0]], perto[0] > LONGE)
	conferir("ninguém repete o jeito de parar, o cacoete e a luta de outro", modos.size() == nomes.size())
	conferir("ninguém anda igual a outro", andares.size() == nomes.size())
	# Quem passa pela rua é sorteado, e não pode ser sósia de ninguém.
	for i in 400:
		filas.append(Tracos.em_fila(Aparencia.sortear(i * 7919 + 3).tracos))
		nomes.append("passante %d" % i)
	perto = mais_perto(filas, nomes)
	conferir("com 400 passantes, os mais parecidos (%s) distam %.2f" % [perto[1], perto[0]], perto[0] > LONGE)
	conferir("o mesmo passante volta com a mesma cara", Aparencia.sortear(77).tracos == Aparencia.sortear(77).tracos)


func doencas() -> void:
	var caras := {}
	var quantas := 0
	for tipo: String in Casos.TIPOS:
		if tipo == "bicho":
			continue
		for doenca: String in Casos.TIPOS[tipo].doencas:
			quantas += 1
			var q := Quadro.de(doenca, {}, 1, "alguém")
			conferir("%s aparece no corpo" % doenca, not q.is_empty() and q.has("voz") and q.size() > 6)
			conferir("%s: a voz é uma cópia, e não a tabela" % doenca, not q.get("voz", {}).is_read_only())
			q.erase("doenca")
			caras[str(q)] = doenca
	conferir("as %d doenças têm quadros diferentes" % quantas, caras.size() == quantas)
	conferir("o mesmo mal em duas pessoas não é igual", Quadro.de("maleita", {}, 1, "Juca") != Quadro.de("maleita", {}, 1, "Zefa"))
	var caso := [{"dia": 3, "doenca": "maleita", "tipo": "doente", "desfecho": "certo", "fase": 1}]
	var quanto := func(hoje: int) -> float: return Quadro.na_vila(caso, {}, {}, hoje, "Juca").get("suor", 0.0)
	conferir("quem se curou sua menos a cada dia, até parar", quanto.call(3) > quanto.call(4) and quanto.call(4) > quanto.call(5) and quanto.call(9) == 0.0)
	caso[0].desfecho = "errado"
	var volta := {"fase": 2}
	conferir("quem não se curou piora até voltar", Quadro.na_vila(caso, {}, volta, 5, "Juca").suor > Quadro.na_vila(caso, {}, volta, 3, "Juca").suor)


func brigas() -> void:
	conferir("todo estilo de luta existe", Tracos.LUTAS.all(func(estilo: String) -> bool: return Luta.ESTILOS.has(estilo)))
	for estilo: String in Luta.ESTILOS:
		var golpes: Array = Luta.ESTILOS[estilo].golpes
		conferir("%s: cinco golpes que existem, e um só de perna" % estilo, golpes.size() == 5
			and golpes.all(func(golpe: String) -> bool: return Luta.GOLPES.has(golpe))
			and golpes.filter(func(golpe: String) -> bool: return golpe in Luta.PERNAS).size() == 1)
