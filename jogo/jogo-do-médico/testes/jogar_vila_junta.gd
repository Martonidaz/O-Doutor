extends SceneTree
# A mesma vila em dois jogos de verdade: doentes, dinheiro, gente da rua, inimigos e a noite em comum.
#   godot --headless --path . --script res://testes/jogar_vila_junta.gd
# Pela internet, com o servidor ligado neste computador (cd servidor && npx wrangler dev --port 8787):
#   godot --headless --path . --script res://testes/jogar_vila_junta.gd -- ws://127.0.0.1:8787
# Sem --fixed-fps: a rede corre no relógio de verdade, e as esperas daqui também.

const PASTA := "user://teste_vila/"
const LIMITE := 20000  # milésimos de segundo

var falhas := 0
var servidor := "".join(Array(OS.get_cmdline_user_args()).filter(func(texto: String) -> bool: return texto.begins_with("ws")))
var visita := "visita" in OS.get_cmdline_user_args()
var terceiro := "terceiro" in OS.get_cmdline_user_args()
var rede: Node
var partida: Node
var vila: Node3D


func _init() -> void:
	jogar()


func conferir(nome: String, passou: bool) -> void:
	print("ok     " if passou else "FALHOU ", nome)
	if not passou:
		falhas += 1


func esperar(condicao: Callable, limite := LIMITE) -> bool:
	var fim := Time.get_ticks_msec() + limite
	while Time.get_ticks_msec() < fim:
		if condicao.call():
			return true
		await process_frame
	return false


# Os dois combinam os passos por arquivos: um escreve "pronto", o outro espera.
func avisar(passo: String, texto := "sim") -> void:
	var arquivo := FileAccess.open(PASTA + passo, FileAccess.WRITE)
	arquivo.store_string(texto)


func aviso(passo: String) -> bool:
	return FileAccess.get_file_as_string(PASTA + passo) != "" if FileAccess.file_exists(PASTA + passo) else false


func preparar(nome: String) -> void:
	await process_frame
	rede = root.get_node("Rede")
	partida = root.get_node("Partida")
	rede.arquivo = PASTA + nome + ".cfg"
	rede.nome = nome
	partida.arquivo = PASTA + nome + ".save"
	partida.valentoes_ligados = false
	partida.casos_ligados = false
	partida.vida_ligada = false
	partida.acasos_ligados = false
	partida.visitas_ligadas = false
	partida.historia_ligada = false
	partida.acorda_em_casa = false
	change_scene_to_file("res://vila/vila.tscn")
	await scene_changed
	vila = current_scene


func jogar() -> void:
	if visita:
		await ser_visita()
		return
	if terceiro:
		await ser_terceiro()
		return
	DirAccess.make_dir_recursive_absolute(PASTA)
	for velho in DirAccess.get_files_at(PASTA):
		DirAccess.remove_absolute(PASTA + velho)
	await preparar("Ana")
	partida.relogio_ligado = false
	partida.dinheiro = 50
	partida.intimidade["Zefa"] = 33
	if servidor:
		rede.servidor = servidor
		rede.abrir_na_internet()
		conferir("o servidor dá uma sala", await esperar(func() -> bool: return rede.estado == rede.DONO))
		avisar("codigo", rede.codigo_da_sala())
	else:
		rede.abrir()
	var outro := OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"),
		"--script", "res://testes/jogar_vila_junta.gd", "--", "visita", servidor])
	conferir("a visita entra na vila", await esperar(aviso.bind("entrei"), 60000))
	if not aviso("entrei"):
		OS.kill(outro)
		quit(1)
		return
	var quem: int = rede.outros.keys()[0]

	partida.dinheiro += 10
	avisar("gaste")
	conferir("o dinheiro dos dois se soma (%d)" % partida.dinheiro, await esperar(func() -> bool: return partida.dinheiro == 56))

	var doente: String = vila.ficha.nome
	avisar("atenda")
	conferir("o doente que ela atendeu sai da minha fila", await esperar(func() -> bool: return partida.atendidos_hoje == 1))
	conferir("e o próximo já está no alpendre", await esperar(func() -> bool: return vila.ficha.nome != doente))
	conferir("o prontuário é um só", partida.pendentes.size() == 1)
	rede.junta.meu_uso = "consulta"
	vila.conversando = true
	avisar("espere")
	await esperar(aviso.bind("esperei"))
	vila.conversando = false

	var rua: Array = rede.vultos.meus(vila)
	conferir("a gente da rua é minha (%d)" % rua.size(), rua.size() > 9)
	conferir("ela passa pelo lado dela também", await esperar(aviso.bind("vi a rua")))
	var honra: int = partida.honra
	avisar("bata")
	conferir("quem ela acerta cai aqui", await esperar(func() -> bool: return rua.any(func(alguem: Variant) -> bool: return is_instance_valid(alguem) and alguem.estado == "caido")))
	conferir("e a honra é de todos", await esperar(func() -> bool: return partida.honra < honra))

	await esperar(aviso.bind("longe de todos"))
	await esperar(func() -> bool: return rede.corpos[quem].global_position.distance_to(Vector3(2, 0, 6)) < 1.0)
	# Um inimigo daqui, do lado dela, vai atrás dela.
	vila.jogador.global_position = Vector3(-19, 0, 14)
	var capanga: CharacterBody3D = vila.perigo.chamar("capanga", rede.corpos[quem].global_position + Vector3(0, 0, -9), 0)
	capanga.quem = "Firmino"
	capanga.golpeou.connect(vila.perigo.sofrer)
	capanga.empunhar("cacete")
	vila.perigo.briga.preparar(capanga, "frio")
	conferir("o inimigo passa para quem está mais perto", await esperar(aviso.bind("veio a mim")))
	conferir("e aqui anda só o vulto dele", await esperar(func() -> bool: return vila.get_node("Gente").get_children().any(func(alguem: Node) -> bool: return alguem.papel == "vulto" and alguem.era == "capanga" and alguem.arma == "cacete")))
	avisar("chega dele")
	await esperar(aviso.bind("foi-se"))

	partida.atendidos_hoje = partida.vagas
	await esperar(aviso.bind("deitei"))
	conferir("ela se deita e o dia espera por mim", await esperar(func() -> bool: return quem in rede.junta.querem_dormir) and partida.dia == 1)
	vila.dormir()
	conferir("com os dois deitados, o dia vira", await esperar(func() -> bool: return partida.dia == 2 and rede.vila() != null and rede.vila() != vila))
	conferir("lá também", await esperar(aviso.bind("amanheceu")))
	vila = current_scene

	OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"),
		"--script", "res://testes/jogar_vila_junta.gd", "--", "terceiro", servidor])
	conferir("cabe mais um", await esperar(aviso.bind("somos tres"), 60000) and rede.outros.size() == 2)
	var tinha: int = partida.dinheiro
	avisar("terceiro paga")
	conferir("o que ele ganha chega aqui", await esperar(func() -> bool: return partida.dinheiro == tinha + 3))
	conferir("e em Beto, que não é dono de nada", await esperar(aviso.bind("beto viu")))

	partida.dinheiro += 100
	avisar("saia")
	conferir("a visita também passou", await esperar(aviso.bind("fim")) and FileAccess.get_file_as_string(PASTA + "fim") == "0")
	conferir("a minha vila continua", partida.dia == 2 and not partida.e_visita() and partida.dinheiro > 100)
	rede.sair()
	conferir("fechada a vila, o terceiro também volta para casa", await esperar(aviso.bind("fim do terceiro")) and FileAccess.get_file_as_string(PASTA + "fim do terceiro") == "0")
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func ser_visita() -> void:
	await preparar("Beto")
	partida.dinheiro = 7
	partida.vida = 80
	partida.pontos.medicina = 30
	if servidor:
		rede.servidor = servidor
		rede.entrar("ZZZ ZZZ")
		conferir("código errado é recusado", await esperar(func() -> bool: return rede.estado == rede.SOZINHO) and rede.recado == rede.textos.sala_nao_existe)
		rede.entrar(FileAccess.get_file_as_string(PASTA + "codigo").to_lower())
	else:
		rede.entrar("127.0.0.1")
	conferir("entra na vila", await esperar(func() -> bool: return partida.e_visita() and rede.vila() != null and rede.vila() != vila))
	vila = current_scene
	conferir("o dinheiro e os moradores são os de Ana", partida.dinheiro == 50 and partida.intimidade.get("Zefa") == 33)
	conferir("o corpo e o saber são os meus", partida.vida == 80 and partida.pontos.medicina == 30)
	conferir("ninguém passa na rua por conta própria", rede.vultos.meus(vila).is_empty())
	avisar("entrei")
	await esperar(aviso.bind("gaste"))
	partida.dinheiro -= 4
	conferir("o dinheiro dos dois se soma aqui (%d)" % partida.dinheiro, await esperar(func() -> bool: return partida.dinheiro == 56))
	conferir("e todas as contas batem", await esperar(func() -> bool: return rede.junta.enviadas.is_empty()) and rede.junta.base.fisco == partida.fisco)
	await esperar(aviso.bind("atenda"))
	partida.atender(vila.ficha.id, "admitir", "maleita")
	await esperar(aviso.bind("espere"))
	conferir("com Ana na consulta, eu espero", await esperar(func() -> bool: return rede.outros[1].usa == "consulta") and rede.junta.barrado({"no": vila.tonho}))
	conferir("mas falo com outra pessoa", not rede.junta.barrado({"no": vila.get_node("Moradores/Zefa")}))
	rede.junta.meu_uso = ""
	avisar("esperei")

	vila.jogador.global_position = Vector3(0, 0, 8)
	var gente := vila.get_node("Gente")
	conferir("vejo quem passa", await esperar(func() -> bool: return gente.get_children().any(func(alguem: Node) -> bool: return alguem.papel == "vulto" and alguem.visible and alguem.era == "passante")))
	# Num aparelho sobrecarregado a rede perde posições por um instante, e os vultos saem e voltam: quem volta conta de onde voltou.
	var antes := {}
	conferir("e eles andam", await esperar(func() -> bool:
		for alguem in gente.get_children():
			if not antes.has(alguem.get_instance_id()):
				antes[alguem.get_instance_id()] = alguem.global_position if alguem.visible and alguem.global_position != Vector3.ZERO else null
			elif antes[alguem.get_instance_id()] == null:
				antes.erase(alguem.get_instance_id())
			elif alguem.global_position.distance_to(antes[alguem.get_instance_id()]) > 0.5:
				return true
		return false))
	avisar("vi a rua")
	await esperar(aviso.bind("bata"))
	var alvo: Node3D = gente.get_children().filter(func(alguem: Node) -> bool: return alguem.papel == "vulto" and alguem.era == "passante" and alguem.visible)[0]
	vila.jogador.global_position = alvo.global_position + Vector3(1, 0, 0)
	await create_timer(0.3).timeout
	alvo.apanhar(Vector3(1, 0, 0), 2)
	conferir("quem eu acerto cai aqui também", await esperar(func() -> bool: return is_instance_valid(alvo) and alvo.estado == "caido"))
	vila.jogador.global_position = Vector3(2, 0, 6)
	partida.suspeita = 0  # a pancada chamou a polícia, e ela não faz parte deste teste
	vila.perigo.policiar()
	avisar("longe de todos")
	conferir("o inimigo de Ana vem a mim", await esperar(func() -> bool: return rede.vultos.meus(vila).any(func(alguem: Node) -> bool: return alguem.papel == "capanga" and alguem.quem == "Firmino")))
	avisar("veio a mim")
	await esperar(aviso.bind("chega dele"))
	vila.perigo.escolha.fechar()
	for alguem in rede.vultos.meus(vila):
		if alguem.papel == "capanga":
			alguem.queue_free()
	avisar("foi-se")
	await esperar(func() -> bool: return not partida.tem_paciente())
	vila.dormir()
	conferir("deitado, o dia não vira sozinho", partida.dia == 1)
	avisar("deitei")
	conferir("o dia vira quando Ana se deita", await esperar(func() -> bool: return partida.dia == 2 and rede.vila() != null and rede.vila() != vila))
	vila = current_scene
	conferir("e a noite passou no meu corpo", partida.vida == 100 and partida.feito_hoje.is_empty())
	conferir("a minha vila espera na gaveta", partida.da_casa.dia == 1 and partida.da_casa.dinheiro == 7)
	avisar("amanheceu")
	await esperar(aviso.bind("terceiro paga"), 60000)
	conferir("o terceiro também anda na minha rua", await esperar(func() -> bool: return rede.corpos.size() == 2))
	conferir("e o dinheiro dele chega a mim", await esperar(func() -> bool: return aviso("pagou") and partida.dinheiro == int(FileAccess.get_file_as_string(PASTA + "pagou"))))
	avisar("beto viu")
	await esperar(aviso.bind("saia"))
	await esperar(func() -> bool: return partida.dinheiro > 100)
	rede.sair()
	conferir("de volta, a vila é a minha", await esperar(func() -> bool: return rede.vila() != null and rede.vila() != vila) and partida.dinheiro == 7 and partida.dia == 1 and not partida.intimidade.has("Zefa"))
	conferir("e o que aprendi veio comigo", partida.pontos.medicina >= 30 and partida.visitas_ligadas == false)
	conferir("o arquivo também é o meu", partida.carregar() and partida.dinheiro == 7 and partida.dia == 1)
	avisar("fim", str(falhas))
	quit(falhas)


func ser_terceiro() -> void:
	await preparar("Caio")
	partida.dinheiro = 1
	rede.servidor = servidor
	rede.entrar(FileAccess.get_file_as_string(PASTA + "codigo") if servidor else "127.0.0.1")
	conferir("o terceiro entra no segundo dia", await esperar(func() -> bool: return partida.e_visita() and rede.vila() != null and rede.vila() != vila and rede.corpos.size() == 2) and partida.dia == 2)
	vila = current_scene
	avisar("somos tres")
	await esperar(aviso.bind("terceiro paga"))
	partida.dinheiro += 3
	avisar("pagou", str(partida.dinheiro))
	conferir("quando a vila fecha, eu volto para a minha", await esperar(func() -> bool: return rede.estado == rede.SOZINHO and rede.vila() != null and rede.vila() != vila) and partida.dinheiro == 1 and partida.dia == 1)
	avisar("fim do terceiro", str(falhas))
	quit(falhas)
