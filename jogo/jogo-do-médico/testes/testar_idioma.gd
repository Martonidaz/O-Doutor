extends SceneTree
# Confere as traduções e lista o que ainda está só em português.
#   godot --headless --path . --script res://testes/testar_idioma.gd
#   godot --headless --path . --script res://testes/testar_idioma.gd -- historia conversas
# Texto novo sem tradução não é falha: ele aparece em português. Falha é tradução quebrada.

const Idioma = preload("res://regras/idioma.gd")
const NoToque = preload("res://toque/traducao.gd")
const TEXTOS := "res://textos/"

var falhas := 0
var lingua: Translation


func _init() -> void:
	lingua = Idioma.criar("en")
	testar_lacunas()
	testar_frases()
	testar_quem_e_mulher()
	listar_o_que_falta()
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func conferir(nome: String, passou: bool) -> void:
	print("ok     " if passou else "FALHOU ", nome)
	if not passou:
		falhas += 1


func diz(texto: String) -> String:
	return String(lingua._get_message(texto, ""))


# "{nome}" que some na tradução deixaria a frase sem o nome.
func testar_lacunas() -> void:
	var quebradas: Array[String] = []
	for original: String in lingua.frases:
		var de := lacunas(original)
		var para := lacunas(lingua.frases[original])
		if "{" in "".join(de):  # as que têm nome podem trocar de ordem; %d e %s, não
			de.sort()
			para.sort()
		if de != para:
			quebradas.append(original)
	conferir("as lacunas da tradução são as do original: %s" % [quebradas], quebradas.is_empty())


func lacunas(texto: String) -> Array:
	return lingua.lacuna.search_all(texto).map(func(achado: RegExMatch) -> String: return achado.get_string())


func testar_frases() -> void:
	conferir("frase inteira", diz("Novo jogo") == "New game")
	conferir("lacuna com nome", diz("E   Falar com Dona Zefa") == "E   Talk to Dona Zefa")
	conferir("a lacuna também é traduzida", diz("Seu Tonho melhorou: era maleita, e a sua garrafa levava remédio de verdade. Você mentiu e acertou. Ninguém na vila sabe da primeira parte.").begins_with("Seu Tonho got better: it was malaria"))
	conferir("número", diz("Apostar 12 mil-réis") == "Bet 12 mil-réis" and diz("1:250$000") == "1:250$000")
	conferir("porcento", diz("Entrar no meio e apartar     (40%)") == "Step in and break it up     (40%)")
	conferir("duas frases coladas", diz("Boa tarde, doutor. A paz.") == "Good afternoon, doctor. Peace.")
	conferir("linhas coladas", diz("Sair\nVoltar") == "Quit\nBack")
	conferir("lista de coisas", diz("2 ervas, 1 tônicos simples, 0 especiais, 0 doses caseiras, 0 venenos, peneira, relho") == "2 herbs, 1 plain tonics, 0 special, 0 homemade doses, 0 poisons, sieve, whip")
	conferir("lacuna vazia no fim da palavra", diz("Milho     (3 sementes, 4 dias, dá milho)") == "Corn     (3 seeds, 4 days, gives corn)")
	conferir("lacunas encostadas", diz("Dona Mocinha, 44 anos, bodegueiro, com Seu Tonho, de luto.") == "Dona Mocinha, 44 years old, tavern keeper, with Seu Tonho, in mourning.")
	conferir("dois nomes juntos", diz("Hoje tem casamento na capela: Filó e Seu Chico.") == "Today there is a wedding at the chapel: Filó and Seu Chico.")
	conferir("o aviso depois da opção", diz("Pedir para entrar     (convencer: 40%)").ends_with("     (persuade: 40%)"))
	conferir("de noite, o bom dia vira boa noite", diz("Noite, doutor.") == "Evening, doctor.")
	conferir("opção com número e chance", diz("5   Brigar") == "5   Fight" and diz("Brigar  (esse já viu coisa pior)").begins_with("Fight  (") and not "esse" in diz("Brigar  (esse já viu coisa pior)"))
	conferir("minúscula de uma palavra traduzida com maiúscula", diz("milho verde 4.") == diz("Milho verde 4.").to_lower())
	conferir("a lacuna não leva a frase seguinte", "'s house. " in diz("Não sobrou parede. Quem morava ali vai dormir na casa dos outros até refazer a casa de Seu Juca. O telhado caiu. Seu Juca não saiu."))
	conferir("o que ninguém traduziu fica em português", diz("Isto ninguém traduziu ainda.") == "Isto ninguém traduziu ainda.")
	lingua.comandos = NoToque.new(NoToque.TROCAS_EM_INGLES)
	lingua.memoria.clear()
	conferir("no celular, a dica em inglês fala do dedo", diz("E   Falar com Dona Zefa") == "Talk to Dona Zefa" and "tap Sleep" in diz("Por hoje acabou. Siga as letras no mapa, ou aperte N para dormir e virar o dia. Sua casa é a azul, perto da capela."))


# Cada troca precisa ser de uma frase que existe, com as mesmas lacunas.
func testar_quem_e_mulher() -> void:
	var trocas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://idiomas/en_ela/trocas.json"))
	var soltas := trocas.keys().filter(func(frase: String) -> bool:
		return not lingua.frases.has(frase) or lacunas(frase) != lacunas(trocas[frase]))
	conferir("as trocas para mulher são de frases traduzidas: %s" % [soltas], soltas.is_empty())
	var dela := Idioma.criar("en", "en_ela")
	conferir("para mulher, \"meu filho\" vira \"my daughter\"", "My daughter" in dela.traduzir("Meu filho! A sua penitência hoje sou eu."))
	conferir("e para homem continua \"my son\"", "My son" in diz("Meu filho! A sua penitência hoje sou eu."))
	conferir("em português, de noite a doutora ouve boa noite", Idioma.criar("ela").traduzir("Boa noite, doutor. Com todo o respeito, e de longe.") == "Boa noite, doutora. Com todo o respeito, e de longe.")


func listar_o_que_falta() -> void:
	var pedidos := OS.get_cmdline_user_args()
	for arquivo in DirAccess.get_files_at(TEXTOS):
		var faltam: Array[String] = []
		juntar(JSON.parse_string(FileAccess.get_file_as_string(TEXTOS + arquivo)), faltam)
		if faltam:
			print("%s: faltam %d textos em inglês" % [arquivo, faltam.size()])
		if arquivo.get_basename() in pedidos:
			for texto in faltam:
				print("\t", JSON.stringify(texto), ": \"\",")


# Só frases: uma palavra sozinha costuma ser um nome ou uma chave do código.
func juntar(coisa: Variant, faltam: Array[String]) -> void:
	if coisa is String:
		if " " in coisa and not lingua.frases.has(coisa) and coisa not in faltam and not nome_proprio(coisa):
			faltam.append(coisa)
	elif coisa is Array:
		for parte: Variant in coisa:
			juntar(parte, faltam)
	elif coisa is Dictionary:
		for chave: Variant in coisa:
			if str(chave) not in ["_leia", "sem_nome"]:  # uma nota para quem programa, e o que só se ouve
				juntar(coisa[chave], faltam)


func nome_proprio(texto: String) -> bool:
	return Array(texto.split(" ")).all(func(palavra: String) -> bool: return palavra.left(1) != palavra.left(1).to_lower() or palavra in ["da", "de", "do", "das", "dos"] or palavra.is_valid_int())
