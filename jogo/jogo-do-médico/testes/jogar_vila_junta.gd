extends SceneTree
# A mesma vila em três jogos de verdade: doentes, gente da rua, história e noite em comum; dinheiro, fama e amizades de cada um.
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
	partida.intimidade["Zefa"] = 60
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

	avisar("gaste")
	conferir("ela me dá quatro moedas", await esperar(func() -> bool: return partida.dinheiro == 54))
	var ervas: int = partida.mala.ervas
	rede.tratos.propor(quem, {"tipo": "dinheiro", "id": "", "n": 10}, {"tipo": "mala", "id": "ervas", "n": 2})
	conferir("o que ofereço sai do bolso na hora", partida.dinheiro == 44)
	conferir("ela aceita a troca", await esperar(func() -> bool: return partida.mala.ervas == ervas + 2) and partida.dinheiro == 44)
	rede.tratos.propor(quem, {"tipo": "dinheiro", "id": "", "n": 1}, {"tipo": "mala", "id": "ervas", "n": 1})
	conferir("a que ela recusa volta para mim", await esperar(func() -> bool: return rede.tratos.na_mesa.is_empty()) and partida.dinheiro == 44 and partida.mala.ervas == ervas + 2)
	partida.suspeita = 40
	avisar("assuma")
	conferir("metade da culpa passa para ela", await esperar(func() -> bool: return partida.suspeita == 20))
	partida.suspeita = 0
	conferir("Zefa prefere a mim", await esperar(func() -> bool: return rede.tratos.preferido("Zefa") == 1))
	await historia(quem)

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
	conferir("e a honra que cai é a dela, não a minha", await esperar(aviso.bind("perdi honra")) and partida.honra == honra)

	await esperar(aviso.bind("longe de todos"))
	await esperar(func() -> bool: return rede.corpos[quem].global_position.distance_to(Vector3(2, 0, 6)) < 1.0)
	# O capanga que procura Ana não troca de alvo sozinho. Se Beto bate nele para ajudar, a briga passa a ser de Beto.
	vila.jogador.global_position = Vector3(-19, 0, 14)
	var capanga: CharacterBody3D = vila.perigo.chamar("capanga", rede.corpos[quem].global_position + Vector3(0, 0, -9), 0)
	capanga.quem = "Firmino"
	capanga.golpeou.connect(vila.perigo.sofrer)
	capanga.empunhar("cacete")
	vila.perigo.briga.preparar(capanga, "frio")
	capanga.estado = "passear"
	await create_timer(2.5).timeout
	conferir("o inimigo de um não troca de alvo sozinho", is_instance_valid(capanga) and not capanga.is_queued_for_deletion())
	avisar("ajude")
	conferir("mas vai atrás de quem bate nele", await esperar(aviso.bind("veio a mim")))
	conferir("e aqui anda só o vulto dele", await esperar(func() -> bool: return vila.get_node("Gente").get_children().any(func(alguem: Node) -> bool: return alguem.papel == "vulto" and alguem.era == "capanga" and alguem.arma == "cacete")))
	avisar("chega dele")
	await esperar(aviso.bind("foi-se"))

	partida.atendidos_hoje = partida.vagas
	await esperar(aviso.bind("deitei"))
	conferir("ela se deita e o dia espera por mim", await esperar(func() -> bool: return quem in rede.junta.querem_dormir) and partida.dia == 1)
	# A noite traz uma cena. Beto prefere seguir a própria vida: Ana a vive sozinha, e o dia vira para os dois.
	vila.cena.cena = rede.cenas.cena_de("cozinha")
	var cena: Node3D = vila.cena
	var mao := func() -> void:
		if is_instance_valid(cena) and cena.lendo and cena.falta > 0.0:
			cena.avancou.emit()
	process_frame.connect(mao)
	vila.dormir()
	conferir("a cena da noite começa só para mim", await esperar(func() -> bool: return cena.tocando) and rede.cenas.plano.gente == [1])
	await esperar(func() -> bool: return vila.painel.visible and vila.painel.get_node("%Opcoes").visible and not cena.lendo and vila.painel.get_node("%Opcoes").get_child_count() == 3, 60000)
	rede.cenas.votar.rpc_id(1, 1, 0)
	conferir("ela acaba e vale", await esperar(func() -> bool: return "cena_cozinha" in partida.marcas, 60000))
	process_frame.disconnect(mao)
	conferir("com os dois deitados, o dia vira", await esperar(func() -> bool: return partida.dia == 2 and rede.vila() != null and rede.vila() != vila))
	conferir("lá também", await esperar(aviso.bind("amanheceu")))
	vila = current_scene

	OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"),
		"--script", "res://testes/jogar_vila_junta.gd", "--", "terceiro", servidor])
	conferir("cabe mais um", await esperar(aviso.bind("somos tres"), 60000) and rede.outros.size() == 2)
	var tinha: int = partida.protegidos
	var bolso: int = partida.dinheiro
	avisar("terceiro paga")
	conferir("o que ele faz pela vila chega aqui", await esperar(func() -> bool: return partida.protegidos == tinha + 3))
	conferir("e o que ele ganha é só dele", partida.dinheiro == bolso)
	conferir("e em Beto, que não é dono de nada", await esperar(aviso.bind("beto viu")))

	avisar("saia")
	conferir("a visita também passou", await esperar(aviso.bind("fim")) and FileAccess.get_file_as_string(PASTA + "fim") == "0")
	conferir("a minha vila continua", partida.dia == 2 and not partida.e_visita() and partida.protegidos == tinha + 3)
	rede.sair()
	conferir("fechada a vila, o terceiro também volta para casa", await esperar(aviso.bind("fim do terceiro")) and FileAccess.get_file_as_string(PASTA + "fim do terceiro") == "0")
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


# A mesma cena nos dois aparelhos: o convite, as falas no mesmo passo e a resposta combinada.
# Ana chama. Beto vota uma coisa, ela outra, e ele muda de ideia.
func historia(outro: int) -> void:
	var cena: Node3D = vila.cena
	var honra: int = partida.honra
	if not visita:
		cena.cena = rede.cenas.cena_de("bode")
		cena.montar()
		cena.ir("rua")
	else:
		conferir("chega o convite para a cena", await esperar(func() -> bool: return rede.cenas.convite.get("na_tela", false)))
		rede.cenas.responder_ao_convite(true)
	conferir("a cena começa", await esperar(func() -> bool: return cena.tocando) and rede.cenas.plano.gente.size() == 2)
	conferir("com o outro ao meu lado", await esperar(func() -> bool: return rede.corpos[outro].visible and rede.corpos[outro].global_position.distance_to(vila.jogador.global_position) < 3.0))
	var passadas := [0]
	var mao := func() -> void:  # aperta a cada quadro em que há fala
		if cena.lendo and cena.falta > 0.0:
			passadas[0] += 1
			cena.avancou.emit()
	process_frame.connect(mao)
	conferir("os dois chegam à escolha", await esperar(func() -> bool: return "]" in textos_do_painel() or vila.painel.get_node("%Texto").text.begins_with(rede.textos.cenas.combinem), 60000))
	rede.cenas.votar.rpc_id(1, 2 if visita else 0, 50)
	conferir("vejo o voto do outro", await esperar(func() -> bool: return rede.cenas.votos.size() == 2) and rede.cenas.decisao.is_empty())
	if visita:
		rede.cenas.votar.rpc_id(1, 0, 50)
	conferir("com acordo, fica decidido", await esperar(func() -> bool: return rede.cenas.decisao.get("escolha") == 0) and rede.cenas.decisao.apoiaram.size() == 2)
	conferir("a cena acaba", await esperar(func() -> bool: return not cena.tocando, 60000) and rede.cenas.plano.is_empty())
	process_frame.disconnect(mao)
	conferir("passei as falas (%d)" % passadas[0], passadas[0] > 2)
	conferir("a vila guarda a escolha uma vez só", await esperar(func() -> bool: return partida.marcas.count("cena_bode") == 1) and partida.marcas.count(rede.cenas.cena_de("bode").escolhas[0].marca) == 1)
	var efeito: Dictionary = rede.cenas.cena_de("bode").escolhas[0].efeitos
	conferir("e a honra pesa em mim, pelo que apoiei", partida.honra == clampi(honra + int(efeito.get("honra", 0)), -100, 100))
	avisar("fim da cena de " + rede.nome)
	await esperar(aviso.bind("fim da cena de " + ("Ana" if visita else "Beto")))


func textos_do_painel() -> String:
	return "".join(vila.painel.get_node("%Opcoes").get_children().map(func(botao: Button) -> String: return botao.text))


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
	conferir("o dinheiro e as amizades são os meus", partida.dinheiro == 7 and not partida.intimidade.has("Zefa"))
	conferir("o corpo e o saber são os meus", partida.vida == 80 and partida.pontos.medicina == 30)
	conferir("ninguém passa na rua por conta própria", rede.vultos.meus(vila).is_empty())
	avisar("entrei")
	await esperar(aviso.bind("gaste"))
	partida.mala.ervas = 3
	rede.tratos.propor(1, {"tipo": "dinheiro", "id": "", "n": 4}, {})
	conferir("dou quatro moedas a Ana", partida.dinheiro == 3)
	conferir("a proposta dela chega", await esperar(func() -> bool: return rede.tratos.recebidas.has(1)))
	rede.tratos.decidir(1, true)
	conferir("dez moedas por duas ervas", await esperar(func() -> bool: return partida.dinheiro == 13) and partida.mala.ervas == 1)
	await esperar(func() -> bool: return rede.tratos.recebidas.has(1))
	rede.tratos.decidir(1, false)
	await esperar(aviso.bind("assuma"))
	await esperar(func() -> bool: return rede.outros[1].suspeita == 40)
	rede.tratos.assumir_a_culpa(1)
	conferir("assumo metade da culpa dela", await esperar(func() -> bool: return partida.suspeita == 20) and rede.tratos.ja_intercedi(1))
	partida.suspeita = 0
	vila.perigo.policiar()
	conferir("Zefa prefere Ana, e eu sei", await esperar(func() -> bool: return rede.tratos.preferido("Zefa") == 1))
	await historia(1)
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
	var antes := {}
	for alguem in gente.get_children():
		antes[alguem] = alguem.global_position
	await create_timer(3.0).timeout
	conferir("e eles andam", antes.keys().any(func(alguem: Variant) -> bool: return is_instance_valid(alguem) and alguem.global_position.distance_to(antes[alguem]) > 0.5))
	avisar("vi a rua")
	await esperar(aviso.bind("bata"))
	var alvo: Node3D = gente.get_children().filter(func(alguem: Node) -> bool: return alguem.papel == "vulto" and alguem.era == "passante" and alguem.visible)[0]
	vila.jogador.global_position = alvo.global_position + Vector3(1, 0, 0)
	await create_timer(0.3).timeout
	var honra: int = partida.honra
	alvo.apanhar(Vector3(1, 0, 0), 2)
	if await esperar(func() -> bool: return partida.honra < honra):
		avisar("perdi honra")
	conferir("quem eu acerto cai aqui também", await esperar(func() -> bool: return is_instance_valid(alvo) and alvo.estado == "caido"))
	vila.jogador.global_position = Vector3(2, 0, 6)
	partida.suspeita = 0  # a pancada chamou a polícia, e ela não faz parte deste teste
	vila.perigo.policiar()
	avisar("longe de todos")
	await esperar(aviso.bind("ajude"))
	var vulto: Node3D = gente.get_children().filter(func(alguem: Node) -> bool: return alguem.papel == "vulto" and alguem.era == "capanga")[0]
	vila.jogador.global_position = vulto.global_position + Vector3(1, 0, 0)
	await create_timer(0.3).timeout
	vulto.apanhar(Vector3(1, 0, 0), 1)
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
	conferir("sou chamado para a cena da noite", await esperar(func() -> bool: return rede.cenas.convite.get("na_tela", false)))
	rede.cenas.responder_ao_convite(false)
	var minha_honra: int = partida.honra
	conferir("o dia vira quando Ana se deita", await esperar(func() -> bool: return partida.dia == 2 and rede.vila() != null and rede.vila() != vila))
	vila = current_scene
	conferir("e a noite passou no meu corpo", partida.vida == 100 and not "tarde" in partida.feito_hoje)
	conferir("a minha vila espera na gaveta", partida.da_casa.dia == 1 and not partida.da_casa.has("dinheiro"))
	conferir("a história andou sem mim, e a minha honra não", "cena_cozinha" in partida.marcas and partida.honra == minha_honra)
	avisar("amanheceu")
	await esperar(aviso.bind("terceiro paga"), 60000)
	conferir("o terceiro também anda na minha rua", await esperar(func() -> bool: return rede.corpos.size() == 2))
	conferir("e o que ele faz pela vila chega a mim", await esperar(func() -> bool: return aviso("pagou") and partida.protegidos == int(FileAccess.get_file_as_string(PASTA + "pagou"))))
	avisar("beto viu")
	await esperar(aviso.bind("saia"))
	var tenho: int = partida.dinheiro
	rede.sair()
	conferir("de volta, a vila é a minha", await esperar(func() -> bool: return rede.vila() != null and rede.vila() != vila) and partida.dinheiro == tenho and partida.dia == 1 and not "cena_bode" in partida.marcas)
	conferir("e o que aprendi veio comigo", partida.pontos.medicina >= 30 and partida.visitas_ligadas == false and partida.quem_sou == "")
	conferir("o arquivo também é o meu", partida.carregar() and partida.dinheiro == tenho and partida.dia == 1)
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
	partida.protegidos += 3
	avisar("pagou", str(partida.protegidos))
	conferir("quando a vila fecha, eu volto para a minha", await esperar(func() -> bool: return rede.estado == rede.SOZINHO and rede.vila() != null and rede.vila() != vila) and partida.dinheiro == 4 and partida.dia == 1)
	avisar("fim do terceiro", str(falhas))
	quit(falhas)
