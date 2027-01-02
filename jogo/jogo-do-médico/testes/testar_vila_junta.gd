extends SceneTree
# As contas da vila em comum, sem abrir conexão:
#   godot --headless --path . --script res://testes/testar_vila_junta.gd

var Regras: GDScript
var falhas := 0


func _init() -> void:
	comecar.call_deferred()  # a Partida precisa existir antes


func comecar() -> void:
	Regras = load("res://regras/vila_junta.gd")
	testar_diferencas()
	testar_ao_mesmo_tempo()
	testar_ma_fe()
	testar_partida()
	testar_vulto()
	testar_sorteio()
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func conferir(nome: String, passou: bool) -> void:
	print("ok     " if passou else "FALHOU ", nome)
	if not passou:
		falhas += 1


# Tirar a diferença e juntar de novo tem de dar no mesmo.
func ida_e_volta(antes: Variant, agora: Variant) -> bool:
	return Regras.juntar(Regras.copia(antes), Regras.diferenca(antes, agora)) == agora


func testar_diferencas() -> void:
	conferir("o que não mudou não viaja", Regras.diferenca({"a": [1, {"b": 2}]}, {"a": [1, {"b": 2}]}) == null)
	conferir("um número viaja como a diferença", Regras.diferenca(20, 30) == {"+": 10})
	for caso: Array in [[20, 7], [0.5, 2.25], ["a", "b"], [true, false], [[1, 2, 3], [2, 3, 4]], [[1, 2], []], [[], [1]],
			[{"a": 1, "b": {"c": [1]}}, {"b": {"c": [1, 2]}, "d": 4}], [{"a": 1}, {"a": "um"}], [[{"x": 1}, {"x": 2}], [{"x": 1}, {"x": 3}]]]:
		if caso[0] is Dictionary and caso[0].get("a") is int and caso[1].get("a") is String:
			conferir("o que muda de tipo é recusado", Regras.juntar({"a": 1}, Regras.diferenca(caso[0], caso[1])) == {"a": 1})
			continue
		conferir("vai e volta: %s para %s" % [str(caso[0]), str(caso[1])], ida_e_volta(caso[0], caso[1]))


func testar_ao_mesmo_tempo() -> void:
	# Ana gasta 4 e Beto ganha 10, os dois a partir de 20.
	var ana: Variant = Regras.diferenca(20, 16)
	var beto: Variant = Regras.diferenca(20, 30)
	conferir("duas contas ao mesmo tempo se somam", Regras.juntar(Regras.juntar(20, ana), beto) == 26)
	var lista := ["a"]
	var um: Variant = Regras.diferenca(lista, ["a", "b"])
	var outro: Variant = Regras.diferenca(lista, ["a", "c"])
	var junta: Array = Regras.juntar(Regras.juntar(["a"], um), outro)
	conferir("duas novidades na mesma lista ficam as duas", junta.size() == 3 and "b" in junta and "c" in junta)
	var fila: Variant = Regras.diferenca([5, 6, 7], [6, 7])
	conferir("o mesmo doente não sai da fila duas vezes", Regras.juntar(Regras.juntar([5, 6, 7], fila), fila) == [6, 7])


func testar_ma_fe() -> void:
	for errada: Variant in [null, 5, {"+": "x"}, {"+": NAN}, {"=": []}, {"em": "a", "tira": [], "poe": []}, {"d": 1, "n": {}, "x": []}]:
		conferir("mudança torta não muda nada: " + str(errada), Regras.juntar(10, errada) == 10)
	var inteiros: Array[int] = [1, 2]
	conferir("palavra não entra em lista de números", Regras.juntar(inteiros, {"em": 2, "tira": [], "poe": ["x"]}) == [1, 2])
	conferir("pacote que não abre vira vazio", Regras.abrir(PackedByteArray()) == {})


func testar_partida() -> void:
	var partida: Node = root.get_node("Partida")
	partida.comecar()
	var nomes: Array = Regras.campos(partida)
	conferir("tudo o que é da vila vai para o arquivo", nomes.all(func(nome: String) -> bool: return nome in partida.GUARDADOS))
	var sem_dono: Array = partida.GUARDADOS.filter(func(nome: String) -> bool: return (nome in Regras.DE_TODOS) == (nome in Regras.DE_CADA_UM))
	conferir("cada variável é de todos ou de cada um %s" % str(sem_dono), sem_dono.is_empty())
	var sombra: Dictionary = Regras.fotografar(partida)
	var dono: Dictionary = Regras.copia(sombra)
	conferir("sem mexer, nada mudou", Regras.o_que_mudou(sombra, partida).is_empty())
	partida.protegidos += 7
	partida.fila.pop_front()
	partida.povo["teste"] = 12
	partida.dinheiro += 7  # isto é só meu, e não viaja
	partida.marcas.append_array(["cena_bode", "bento_casou"])
	var mudou: Dictionary = Regras.abrir(Regras.fechar(Regras.o_que_mudou(sombra, partida)))
	conferir("só o que mudou viaja", mudou.has_all(["protegidos", "fila", "povo", "marcas"]) and mudou.size() == 4)
	conferir("o casamento de um não vira o dos outros", mudou.marcas.poe == ["cena_bode"])
	for nome: String in dono:
		Regras.por(partida, nome, dono[nome])
	conferir("dá para voltar atrás", partida.protegidos == dono.protegidos and not partida.povo.has("teste") and partida.fila.size() == 20 and not "cena_bode" in partida.marcas)
	conferir("e o que é meu fica comigo", partida.dinheiro == 17 and "bento_casou" in partida.marcas)
	var fila: Array = partida.fila
	Regras.juntar_na_partida(partida, mudou)
	conferir("e refazer do outro lado", partida.protegidos == dono.protegidos + 7 and partida.fila.size() == 19 and partida.povo.teste == 12 and "cena_bode" in partida.marcas)
	conferir("a lista continua a mesma na mão de quem a tem", is_same(fila, partida.fila) and partida.fila.is_typed())
	partida.da_casa = dono
	conferir("em visita, a noite é só do corpo", not noite_de_visita(partida))
	partida.comecar()
	conferir("outra partida acaba a visita", not partida.e_visita())
	print("       a vila inteira viaja em %d bytes" % Regras.fechar(Regras.fotografar(partida)).size())


func noite_de_visita(partida: Node) -> bool:
	var dia: int = partida.dia
	partida.vida = 40
	partida.dormir()
	return partida.dia != dia or partida.vida <= 40


func testar_vulto() -> void:
	var foto := PackedFloat32Array()
	foto.resize(28)
	for i in 28:
		foto[i] = -123.456 if i < 3 else 0.1 * (i - 14)
	var volta: PackedFloat32Array = Regras.esticar(Regras.encolher(foto), 0)
	var erro := 0.0
	for i in 28:
		erro = maxf(erro, absf(volta[i] - foto[i]))
	conferir("encolher a foto erra menos de um milésimo", erro < 0.001 and Regras.encolher(foto).size() == 62)


func testar_sorteio() -> void:
	var partida: Node = root.get_node("Partida")
	conferir("os avisos de um doutor ficam com ele", Regras.e_de_um("doente_maleita") and Regras.e_de_um("jura:Firmino") and not Regras.e_de_um("nicolau_vendeu_bem"))
	conferir("o tempo é só do dono", Regras.SO_DO_DONO.all(func(nome: String) -> bool: return nome in Regras.DE_TODOS) and partida != null)
