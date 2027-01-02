extends Node
# O risco de o doutor ser morto pelo que fez: quem jurou, onde acertar as contas, o matador e o fim.
# As contas estão em regras/sina.gd e em Partida.jurar. As frases, em textos/sina.json.

const Regras = preload("res://regras/sina.gd")
const PERTO := 4.0
const PAGOU := 30  # moedas: o dobro do que o matador recebeu

var vila: Node3D
var briga: Node3D
var textos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/sina.json"))
var espera := INF  # segundos de rua até ele aparecer


func comecar(dona: Node3D, das_brigas: Node3D) -> void:
	vila = dona
	briga = das_brigas
	Partida.desistiu.connect(desistiu)
	if (Partida.valentoes_ligados or Partida.e_visita()) and Partida.quem_manda_matar():
		espera = randf_range(Regras.ESPERA.x, Regras.ESPERA.y)


func nome_de(quem: String) -> String:
	if quem == "povo":
		return textos.nome_povo
	return vila.prosa.apelido(quem) if vila.moradas.fichas.has(quem) else vila.ficha_de(quem).get("nome", quem)


func aviso(quem: String) -> String:
	return textos.avisos[Partida.juras[quem].motivo].format({"nome": nome_de(quem)}) if Partida.juras.has(quem) else ""


func desistiu(quem: String) -> void:
	espera = INF if Partida.quem_manda_matar() == "" else espera
	vila.noticias.text = (textos.desistiu_povo if quem == "povo" else textos.desistiu).format({"nome": nome_de(quem)})


# --- Acertar as contas -------------------------------------------------------

# A própria pessoa, se está na rua, ou a porta dela. Pelo povo, quem ouve é o padre.
func onde(quem: String) -> Node3D:
	if quem == "povo":
		var padre: Node3D = vila.get_node("Moradores/Elias")
		return padre if padre.is_visible_in_tree() else vila.get_node("Capela")
	var pessoa: Node3D = vila.moradas.na_rua(quem)
	if pessoa and pessoa.is_visible_in_tree():
		return pessoa
	return vila.moradas.casa_de(quem).get_node("Frente") if vila.moradas.portas.has(quem) else null


func alvos() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	if Partida.cidade != 0 or not vila.perigo.escolha.opcoes.is_empty():
		return lista
	for quem: String in Partida.juras:
		var lugar := onde(quem)
		if lugar:
			lista.append({"no": lugar, "dica": textos.dica_povo if quem == "povo" else textos.dica.format({"nome": nome_de(quem)}),
				"acao": acertar.bind(quem), "alcance": 6.0 if lugar.name == "Capela" else 2.6, "cede": -1.5})
	return lista


func acertar(quem: String) -> void:
	var lugar := onde(quem)
	var fala: String = textos.falas[Partida.juras[quem].motivo]
	Som.falar("Narrador", fala)
	vila.perigo.escolha.mostrar(nome_de(quem), fala, do_povo() if quem == "povo" else da_pessoa(quem), INF, Callable(),
		func() -> bool: return is_instance_valid(lugar) and vila.distancia(lugar) < PERTO + (3.0 if quem == "povo" else 0.0))


func da_pessoa(quem: String) -> Array[Dictionary]:
	var pediu := "perdao:" + quem
	var livre: bool = not pediu in Partida.feito_hoje  # um pedido por dia, com jeito ou com medo
	return [
		{"texto": textos.opcoes.devolver.format({"n": Regras.DEVOLVER}), "ativa": Partida.dinheiro >= Regras.DEVOLVER, "acao": func() -> void:
			Partida.aplicar({"dinheiro": -Regras.DEVOLVER, "honra": 6, "fama": -2})
			Som.tocar("moeda")
			Partida.perdoar(quem)
			contar(textos.fins.devolver)},
		{"texto": textos.opcoes.perdao.format({"chance": Partida.chance_de_convencer(quem)}), "ativa": livre, "acao": func() -> void:
			Partida.feito_hoje.append(pediu)
			var deu: bool = Partida.convencer(quem)
			Partida.aplicar({"dinheiro": 0, "honra": 4, "fama": 0})
			if deu:
				Partida.perdoar(quem)
			contar(textos.fins.perdao if deu else textos.fins.perdao_nao)},
		{"texto": textos.opcoes.ameacar.format({"chance": Partida.chance_de_intimidar(quem)}), "ativa": livre, "acao": func() -> void:
			Partida.feito_hoje.append(pediu)
			if Partida.intimidar(quem):
				Partida.perdoar(quem)
				contar(textos.fins.ameacar)
			else:
				Partida.juras[quem].dia = Partida.dia
				espera = Regras.ESPERA.x
				contar(textos.fins.ameacar_nao)},
		{"texto": textos.opcoes.embora, "acao": func() -> void: pass}]


func do_povo() -> Array[Dictionary]:
	return [
		{"texto": textos.opcoes.doar.format({"n": Regras.PROMESSA}), "ativa": Partida.dinheiro >= Regras.PROMESSA, "acao": func() -> void:
			Partida.aplicar({"dinheiro": -Regras.PROMESSA, "honra": 12, "fama": 2})
			Som.tocar("moeda")
			Partida.perdoar("povo")
			contar(textos.fins.doar)},
		{"texto": textos.opcoes.sermao, "acao": func() -> void:
			Partida.aplicar({"dinheiro": 0, "honra": 15, "fama": -15})
			Partida.perdoar("povo")
			contar(textos.fins.sermao)},
		{"texto": textos.opcoes.embora, "acao": func() -> void: pass}]


func contar(frase: String) -> void:
	vila.legendar(null, "Narrador", frase)


# --- O matador ---------------------------------------------------------------

func _process(delta: float) -> void:
	if vila == null or espera == INF or not vila.perigo.acasos.na_rua():
		return
	espera -= delta
	if espera <= 0:
		espera = INF
		var quem: String = Partida.quem_manda_matar()
		if quem:
			mandar_matador(quem)


func mandar_matador(quem: String) -> CharacterBody3D:
	var ele: CharacterBody3D = briga.mandar("frio", 0, 24.0)
	ele.quem = quem
	ele.vida = 6
	ele.set_meta("mata", quem)
	ele.set_meta("nome", textos.matador.nome)
	ele.set_meta("fala", textos.matador[Partida.juras[quem].motivo])
	vila.noticias.text = textos.chegou
	Som.tocar("sino", null, 0.6, -8.0)
	return ele


# O preço dele. O das outras brigas é troco.
func opcao_de_pagar(ele: CharacterBody3D) -> Dictionary:
	return {"texto": textos.matador.pagar.format({"n": PAGOU}), "ativa": Partida.dinheiro >= PAGOU, "acao": func() -> void:
		Partida.dinheiro -= PAGOU
		Som.tocar("moeda")
		briga.acabar("pagou")
		briga.despedir(ele)}


# A briga com ele acabou. Devolve a frase para o canto da tela, ou "".
func acabou(ele: Variant, como: String) -> String:
	if not is_instance_valid(ele) or not ele.has_meta("mata") or como == "perdeu":
		return ""
	var quem: String = ele.get_meta("mata")
	if como == "fugiu":
		Partida.adiar_a_jura(quem)
		return "\n" + textos.acabou.fugiu
	Partida.juras.erase(quem)
	if quem != "povo":
		Partida.fazer_as_pazes(quem)  # com raiva ainda, mas sem dinheiro para outro
	return "\n" + textos.acabou["ganhou" if como == "venceu" else "falou"]


# --- O fim -------------------------------------------------------------------

# "de" é a causa, quando não foi ninguém que matou: "queimado" ou "fumaca".
func morrer(quem: String, de := "") -> void:
	var motivo: String = de if de != "" else Partida.juras.get(quem, {}).get("motivo", "odio")
	Partida.morto = true  # daqui em diante nada vai para o arquivo: ele fica no último dia vivo
	vila.perigo.encerrar("morto")
	vila.perigo.aviso.text = textos.morto.titulo
	var explica: Label = vila.get_node("%Explicacao")
	explica.text = textos.morto[motivo].format({"nome": nome_de(quem) if quem != "" else ""})
	await get_tree().create_timer(2.0).timeout
	var coluna := VBoxContainer.new()
	coluna.name = "Lapide"
	coluna.custom_minimum_size.x = 560
	coluna.add_theme_constant_override("separation", 12)
	var lapide := Label.new()
	lapide.text = epitafio()
	lapide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lapide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lapide.add_theme_font_size_override("font_size", 20)
	lapide.add_theme_color_override("font_color", Color("ffd257"))
	coluna.add_child(lapide)
	for opcao: Array in [[textos.voltar, voltar], [textos.outra, outra_vida]]:
		var botao := Button.new()
		botao.text = opcao[0]
		botao.custom_minimum_size.y = 46
		botao.pressed.connect(opcao[1])
		coluna.add_child(botao)
	vila.get_node("%Encerramento").add_child(coluna)
	coluna.global_position = Vector2(vila.get_viewport().get_visible_rect().size.x / 2 - 280, explica.global_position.y + 60)
	coluna.get_child(1).grab_focus()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func epitafio() -> String:
	var nomes: Array = Regras.quem_chora(Partida.intimidade).filter(Partida.vivo).slice(0, 4).map(nome_de)
	var juntos: String = nomes[0] if nomes.size() == 1 else "" if nomes.is_empty() else ", ".join(nomes.slice(0, -1)) + " e " + nomes[-1]
	return textos.lapide.format({"ano": Partida.ano,
		"curou": textos.curou[mini(Partida.acertos, 2)].format({"n": Partida.acertos}),
		"chora": textos.chora[mini(nomes.size(), 2)].format({"nomes": juntos})})


# O último dia guardado, com a jura ainda de pé: dá para fazer diferente.
func voltar() -> void:
	if not Partida.tem_guardada() or not Partida.carregar():
		Partida.comecar(Partida.dupla.agora, Partida.dupla.nomes)
	get_tree().reload_current_scene()


func outra_vida() -> void:
	Partida.comecar(Partida.dupla.agora, Partida.dupla.nomes)
	get_tree().change_scene_to_file("res://abertura/abertura.tscn")
