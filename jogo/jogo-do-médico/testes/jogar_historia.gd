extends SceneTree
# Joga a história inteira pelos dois caminhos: quem salva o menino e quem salva o ricaço.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar_historia.gd

const LIMITE := 4000
# Que botão apertar em cada cena, contando do zero.
const CAMINHOS := {
	"menino": {"defunto": 0, "bode": 0, "pipa": 0, "meninos": 0, "cadeia": 0, "iria": 0, "eleicao": 1, "retirantes": 0, "bexiga": 0, "bando": 1, "dose": 0, "chuva": 0, "sao_joao": 1, "sete_anos": 0, "fim_leoncio": 0, "porta": 0, "cozinha": 0, "damiao": 0, "mapa": 0, "manha": 2, "chuva_potes": 1, "danca": 0, "irma": 0, "capela": 0, "telhado": 0, "casa_grande": 0,
		"peste_portas": 0, "peste_doses": 0, "peste_braco": 0, "peste_terra": 0},
	"ricaço": {"defunto": 1, "bode": 1, "pipa": 2, "meninos": 1, "cadeia": 1, "iria": 2, "eleicao": 0, "retirantes": 2, "bexiga": 2, "bando": 2, "dose": 1, "chuva": 1, "sao_joao": 0, "sete_anos": 1, "fim": 1, "porta": 2, "cozinha": 1, "damiao": 2, "mapa": 1, "manha": 1, "irma": 2, "capela": 1,
		"peste_portas": 2, "peste_doses": 2, "peste_braco": 1, "peste_terra": 1},
}

var falhas := 0
var partida: Node


func _init() -> void:
	jogar()


func conferir(nome: String, passou: bool) -> void:
	print("ok     " if passou else "FALHOU ", nome)
	if not passou:
		falhas += 1


func esperar(condicao: Callable) -> bool:
	for i in LIMITE:
		if condicao.call():
			return true
		await process_frame
	return false


func jogar() -> void:
	await process_frame
	partida = root.get_node("Partida")
	partida.vida_ligada = false
	partida.valentoes_ligados = false
	partida.casos_ligados = false
	partida.acasos_ligados = false
	partida.visitas_ligadas = false
	partida.arquivo = "user://teste_historia/partida.save"
	# Um nome depois de "--" joga só aquele caminho.
	var pedidos := OS.get_cmdline_user_args()
	for caminho: String in CAMINHOS:
		if not pedidos.is_empty() and not caminho in pedidos:
			continue
		await percorrer(caminho)
		# Um erro de script interrompe o caminho sem contar falha.
		conferir("%s foi até a última cena" % caminho, "cena_epilogo" in partida.marcas)
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func percorrer(caminho: String) -> void:
	partida.comecar()
	partida.dinheiro = 60
	partida.suspeita = 0
	partida.mala.garrafas = 8
	if caminho == "ricaço":
		partida.marcas.append("joana_entregue")  # contou ao coronel onde ela estava
	var ultima := ""
	for dia in range(1, 30):
		partida.dia = dia
		partida.atendidos_hoje = 9
		partida.feito_hoje.clear()
		partida.vida = 100
		partida.suspeita = 0  # aqui ninguém dorme, e sem as noites a polícia prenderia Bento no meio da cena
		change_scene_to_file("res://vila/vila.tscn")
		await scene_changed
		var vila := current_scene
		var cena: Node3D = vila.cena
		await conversar_a_tarde(vila, caminho)
		while cena.cena:  # a última emenda na penúltima
			ultima = cena.cena.id
			cena.tocar()
			await assistir(vila, CAMINHOS[caminho].get(ultima, 0))
			if vila.tiroteio.ligado:
				await no_tiroteio(vila)
			var acabou := await esperar(func() -> bool: return not cena.tocando)
			conferir("%s: %s" % [caminho, ultima], acabou and "cena_" + ultima in partida.marcas)
		await conversar_a_tarde(vila, caminho)  # nos dias de cena na rua, a conversa vem depois
	conferir("%s chega ao fim, em %d" % [caminho, partida.ano], ultima == "epilogo" and partida.ano == 1885)
	var tardes: Array = partida.marcas.filter(func(marca: String) -> bool: return marca.begins_with("cena_tarde_"))
	conferir("%s teve as doze conversas de fim de tarde: %s" % [caminho, tardes], tardes.size() == 12)
	conferir("%s: a vila que sobrou, com %d protegidos" % [caminho, partida.protegidos], ("peste_ferida" if caminho == "menino" else "peste_morta") in partida.marcas)
	conferir("e a folhinha acompanha", Time.get_date_dict_from_unix_time(partida.data * 86400).year == 1885)
	conferir("%s lembra quem foi salvo" % caminho, ("salvou_menino" in partida.marcas) == (caminho == "menino") and ("salvou_rico" in partida.marcas) == (caminho != "menino"))


# Vai até quem está chamando, aperta E, e confere que a cena da noite continua esperando.
func conversar_a_tarde(vila: Node3D, caminho: String) -> void:
	var cena: Node3D = vila.cena
	if cena.convite == null:
		return
	var qual: String = cena.conversa.id
	var da_noite: String = cena.cena.get("id", "")
	vila.jogador.global_position = cena.convite.global_position + Vector3(1.0, 0, 0.5)
	var alvo: Dictionary = vila.alvo_perto()
	conferir("%s: quem chama para %s atende no E" % [caminho, qual], alvo.get("no") == cena.convite)
	conferir("%s: e está mesmo lá" % qual, cena.quem_chama == "" or vila.get_node("Moradores").get_node(cena.quem_chama).is_visible_in_tree())
	cena.conversar()
	await assistir(vila, 1)
	await esperar(func() -> bool: return not cena.tocando)
	conferir("%s: %s" % [caminho, qual], "cena_" + qual in partida.marcas and cena.cena.get("id", "") == da_noite and cena.convite == null)


# Aperta Seguir até aparecer a escolha, escolhe, e segue até a cena soltar o jogador.
func assistir(vila: Node3D, escolha: int) -> void:
	for i in LIMITE:
		await process_frame
		if not vila.cena.tocando or vila.tiroteio.ligado:
			return
		if not vila.painel.visible or i % 8 != 0:
			continue
		var botoes: Array[Node] = vila.painel.get_node("%Opcoes").get_children()
		if botoes.size() == 1:
			botoes[0].pressed.emit()
		elif botoes.size() > escolha:
			conferir("a opção %d está livre" % escolha, not botoes[escolha].disabled)
			botoes[escolha].pressed.emit()


func no_tiroteio(vila: Node3D) -> void:
	for alguem: Dictionary in vila.tiroteio.feridos:
		partida.vida = 100
		vila.jogador.global_position = alguem.no.global_position + Vector3(0.9, 0, 0)
		for i in 4:
			await physics_frame
		conferir("dá para socorrer: %s" % alguem.nome, vila.alvo_perto().get("no") == alguem.no)
		await vila.tiroteio.socorrer(alguem)
	conferir("os três feridos vivem", vila.tiroteio.salvos == 3)
