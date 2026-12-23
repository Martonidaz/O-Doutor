extends SceneTree
# Joga a história inteira pelos dois caminhos: quem salva o menino e quem salva o ricaço.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar_historia.gd

const LIMITE := 4000
# Que botão apertar em cada cena, contando do zero.
const CAMINHOS := {
	"menino": {"defunto": 0, "bode": 0, "pipa": 0, "meninos": 0, "cadeia": 0, "iria": 0, "eleicao": 1, "retirantes": 0, "bexiga": 0, "bando": 1, "dose": 0, "chuva": 0, "sao_joao": 1, "sete_anos": 0, "fim_leoncio": 0, "porta": 0, "cozinha": 0, "damiao": 0, "mapa": 0, "manha": 2, "chuva_potes": 1, "danca": 0, "irma": 0, "capela": 0, "telhado": 0, "casa_grande": 0},
	"ricaço": {"defunto": 1, "bode": 1, "pipa": 2, "meninos": 1, "cadeia": 1, "iria": 2, "eleicao": 0, "retirantes": 2, "bexiga": 2, "bando": 2, "dose": 1, "chuva": 1, "sao_joao": 0, "sete_anos": 1, "fim": 1, "porta": 2, "cozinha": 1, "damiao": 2, "mapa": 1, "manha": 1, "irma": 2, "capela": 1},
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
	partida.arquivo = "user://teste_historia/partida.save"
	# Um nome depois de "--" joga só aquele caminho.
	var pedidos := OS.get_cmdline_user_args()
	for caminho: String in CAMINHOS:
		if not pedidos.is_empty() and not caminho in pedidos:
			continue
		await percorrer(caminho)
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func percorrer(caminho: String) -> void:
	partida.comecar()
	partida.dinheiro = 60
	partida.suspeita = 0
	partida.mala.garrafas = 8
	var ultima := ""
	for dia in range(1, 26):
		partida.dia = dia
		partida.atendidos_hoje = 9
		partida.vida = 100
		change_scene_to_file("res://vila/vila.tscn")
		await scene_changed
		var vila := current_scene
		var cena: Node3D = vila.cena
		while cena.cena:  # a última emenda na penúltima
			ultima = cena.cena.id
			cena.tocar()
			await assistir(vila, CAMINHOS[caminho].get(ultima, 0))
			if vila.tiroteio.ligado:
				await no_tiroteio(vila)
			var acabou := await esperar(func() -> bool: return not cena.tocando)
			conferir("%s: %s" % [caminho, ultima], acabou and "cena_" + ultima in partida.marcas)
	conferir("%s chega ao fim, em %d" % [caminho, partida.ano], ultima == "epilogo" and partida.ano == 1885)
	conferir("e a folhinha acompanha", Time.get_date_dict_from_unix_time(partida.data * 86400).year == 1885)
	conferir("%s lembra quem foi salvo" % caminho, ("salvou_menino" in partida.marcas) == (caminho == "menino") and ("salvou_rico" in partida.marcas) == (caminho != "menino"))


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
