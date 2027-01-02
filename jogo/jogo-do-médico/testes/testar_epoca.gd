extends SceneTree
# As regras da época: nenhuma notícia chega antes do fato, toda coisa tem texto, e o código Morse está certo.
#   godot --headless --path . --script res://testes/testar_epoca.gd

const Regras = preload("res://regras/epoca.gd")
const Calendario = preload("res://regras/calendario.gd")
const Comercio = preload("res://regras/comercio.gd")
const Dinheiro = preload("res://regras/dinheiro.gd")

var falhas := 0


func _init() -> void:
	var textos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/epoca.json"))
	testar_dinheiro()
	testar_jornal(textos)
	testar_coisas(textos)
	testar_telegrafo()
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func conferir(nome: String, passou: bool) -> void:
	print("ok     " if passou else "FALHOU ", nome)
	if not passou:
		falhas += 1


func testar_dinheiro() -> void:
	conferir("doze mil-réis", Dinheiro.escrever(12) == "12$000")
	conferir("um conto e duzentos e cinquenta", Dinheiro.escrever(1250) == "1:250$000")
	conferir("um conto e cinco: os zeros ficam", Dinheiro.escrever(1005) == "1:005$000")
	conferir("nada", Dinheiro.escrever(0) == "0$000")
	conferir("dívida", Dinheiro.escrever(-1250) == "-1:250$000")
	conferir("o ganho leva o sinal de mais", Dinheiro.com_sinal(3) == "+3$000" and Dinheiro.com_sinal(-3) == "-3$000")


func testar_jornal(textos: Dictionary) -> void:
	var edicoes: Array = textos.edicoes
	# "fato" pode ser só o ano, quando a fonte não dá o dia. Aí a comparação é só do ano.
	var cedo := edicoes.filter(func(e: Dictionary) -> bool: return e.chega.left(e.fato.length()) < e.fato or e.chega <= e.fato)
	conferir("nenhuma notícia chega antes do fato %s" % [cedo.map(func(e: Dictionary) -> String: return e.id)], cedo.is_empty())
	var ids := {}
	for edicao: Dictionary in edicoes:
		ids[edicao.id] = true
	conferir("cada notícia tem o seu nome", ids.size() == edicoes.size())
	var dia := Calendario.ler("1878-12-10")
	conferir("no dia da varíola, a vila ainda não sabe", not "variola" in nomes(edicoes, dia))
	conferir("no mês seguinte, sabe", "variola" in nomes(edicoes, Calendario.ler("1879-01-02")))
	conferir("a mais nova vem primeiro", nomes(edicoes, Calendario.ler("1878-06-20"))[0] == "patrocinio")
	conferir("em 1877 não há nada de 1878", nomes(edicoes, Calendario.ler("1877-12-31")).is_empty())
	conferir("Brás Cubas só depois da revista", Regras.chegaram(textos.anuncios, Calendario.ler("1880-03-01")).size() == 4)


func nomes(edicoes: Array, data: int) -> Array:
	return Regras.chegaram(edicoes, data).map(func(e: Dictionary) -> String: return e.id)


func testar_coisas(textos: Dictionary) -> void:
	for id: String in Regras.ACHADOS:
		var ficha: Dictionary = Regras.ACHADOS[id]
		conferir("%s: tem texto, dica e lugar" % id, textos.achados.has(id) and textos.dicas.has(id) and textos.almanaque.onde.has(id)
			and (ficha.has("onde") or Comercio.LOJAS.has(ficha.loja)))
	conferir("nenhum texto sobra", textos.achados.size() == Regras.ACHADOS.size())
	conferir("só conta o que é da época", Regras.achados(["epoca_moedas", "jornal_moedas", "epoca_nada"]) == ["moedas"])


func testar_telegrafo() -> void:
	conferir("antes do cabo do mar, sem fio", not Regras.ha_fio(Calendario.ler("1882-03-31")) and Regras.ha_fio(Calendario.ler("1882-04-01")))
	for vez in Regras.PALAVRA.length():
		var letra: String = Regras.PALAVRA[vez]
		var toques := Regras.toques(letra, vez)
		var iguais := toques.filter(func(t: String) -> bool: return toques.count(t) > 1)
		conferir("%s: três escolhas diferentes, e uma é a certa" % letra, toques.size() == 3 and iguais.is_empty() and Regras.MORSE[letra] in toques)
	var primeiros := range(Regras.PALAVRA.length()).map(func(vez: int) -> int: return Regras.toques(Regras.PALAVRA[vez], vez).find(Regras.MORSE[Regras.PALAVRA[vez]]))
	conferir("a certa não fica sempre no mesmo botão %s" % [primeiros], primeiros.count(primeiros[0]) < primeiros.size())
