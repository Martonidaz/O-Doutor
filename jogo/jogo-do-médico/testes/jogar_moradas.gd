extends SceneTree
# Chama nas portas, entra, toma café, é flagrado, briga e leva um favor.
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar_moradas.gd
# Com "-- pasta" no fim, e sem --headless, guarda imagens nessa pasta.

const Convivio = preload("res://regras/convivio.gd")
const Som = preload("res://som/som.gd")

var falhas := 0
var partida: Node
var vila: Node3D
var moradas: Node3D
var pasta := ""


func _init() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		pasta = OS.get_cmdline_user_args()[0]
	jogar()


func conferir(nome: String, passou: bool) -> void:
	print("ok     " if passou else "FALHOU ", nome)
	if not passou:
		falhas += 1


func quadros(n: int) -> void:
	for i in n:
		await process_frame


func esperar(condicao: Callable, limite := 1200) -> bool:
	for i in limite:
		if condicao.call():
			return true
		await process_frame
	return false


func livre() -> bool:
	return vila.jogador.ativo and not vila.conversando


func foto(nome: String) -> void:
	if pasta == "":
		return
	await quadros(15)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(pasta.path_join(nome + ".png"))


# "atendidos" põe a hora: 0 é de manhã, 1 é de tarde, 2 é de noite. "serao" são as casas já visitadas à noite.
func abrir(atendidos := 0, serao := 0, dia := 2) -> void:
	partida.comecar()
	partida.historia_ligada = false
	partida.dia = dia
	partida.dado.seed = 7
	partida.atendidos_hoje = atendidos
	for i in serao:
		partida.feito_hoje.append("serao")
	change_scene_to_file("res://vila/vila.tscn")
	await scene_changed
	vila = current_scene
	moradas = vila.moradas
	await quadros(10)


func botoes() -> Array:
	return vila.painel.get_node("%Opcoes").get_children()


func apertar(trecho: String) -> void:
	await esperar(func() -> bool: return vila.painel.visible)
	for botao: Button in botoes():
		if trecho in botao.text and not botao.disabled:
			botao.pressed.emit()
			await quadros(2)
			return
	conferir("há um botão com \"%s\" entre %s" % [trecho, botoes().map(func(b: Button) -> String: return b.text)], false)


func texto() -> String:
	return vila.painel.get_node("%Texto").text


# Chega na frente da porta e aperta E, como o jogador faria.
func chamar(id: String) -> void:
	vila.jogador.global_position = moradas.casa_de(id).get_node("Frente").global_position
	await quadros(3)
	var alvo: Dictionary = vila.alvo_perto()
	conferir("a dica diz de quem é a casa (%s)" % alvo.get("dica", ""), moradas.fichas[id].apelido in alvo.get("dica", ""))
	alvo.get("acao", func() -> void: pass).call()
	conferir("alguém responde ou não, mas há o que escolher", await esperar(func() -> bool: return vila.painel.visible))


func usar(no: Node3D) -> void:
	vila.jogador.global_position = no.global_position
	await quadros(3)
	for alvo: Dictionary in vila.alvos():
		if alvo.no == no:
			alvo.acao.call()
			return
	conferir("dá para usar %s" % no.name, false)


# Um dia em que a pessoa está em casa e escuta a porta.
func dia_de_achar(id: String, periodo: String) -> int:
	for dia in range(2, 40):
		if dia % 3 != 1 and not Convivio.ocupado(id, dia, periodo):
			return dia
	return 2


func jogar() -> void:
	await process_frame
	partida = root.get_node("Partida")
	partida.vida_ligada = false
	partida.valentoes_ligados = false
	partida.casos_ligados = false
	partida.acasos_ligados = false
	partida.visitas_ligadas = false
	partida.arquivo = "user://teste_moradas/partida.save"
	await toda_casa_tem_dono()
	toda_fala_tem_gravacao()
	await cafe_com_belmira()
	await hora_errada()
	await casa_vazia()
	await cena_e_volta_para_a_rua()
	await briga()
	await favor()
	if pasta == "":
		await todas_as_portas()
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func toda_casa_tem_dono() -> void:
	await abrir()
	conferir("toda casa, menos a do Bento, tem quem abra (%d)" % moradas.portas.size(), moradas.portas.size() == vila.get_node("Casas").get_child_count() - 1)
	conferir("de manhã Juca está na rua", vila.get_node("Moradores/Juca").visible and not moradas.em_casa("Juca"))
	conferir("quem espera no consultório não está em casa", not moradas.em_casa("Tonho") or partida.fila[0] != 0)
	await abrir(2)
	conferir("de noite Juca está em casa, e não na rua", not vila.get_node("Moradores/Juca").visible and moradas.em_casa("Juca"))
	conferir("e Zé continua no boteco", vila.cultura.ze.visible)
	await abrir(2, 4)
	conferir("de madrugada até Zé foi para casa", not vila.cultura.ze.visible and moradas.em_casa("Ze"))


func fins(respostas: Array) -> Array:
	var lista: Array = []
	for resposta: Dictionary in respostas:
		lista.append(resposta.fim)
		if resposta.has("falha"):
			lista.append(resposta.falha.fim)
	return lista


# Monta cada fala com as fichas que o jogo usa e procura o arquivo dela.
func toda_fala_tem_gravacao() -> void:
	var t: Dictionary = moradas.textos
	var ditas: Array = [["Narrador", t.recado]]
	var de_todos: Array = [t.vassoura, t.briga.venceu, t.flagra.amigo, t.flagra.outro] + fins(t.briga.respostas) + fins(t.flagra.respostas)
	for cena: Dictionary in moradas.tudo.cenas + moradas.tudo.objetos:
		if cena.has("quem"):
			ditas.append(["Narrador", cena.fala])
			for fim: String in fins(cena.respostas):
				ditas.append([moradas.fichas[cena.quem].voz, fim])
		else:
			de_todos += [cena.fala] + fins(cena.respostas)
	for ficha: Dictionary in moradas.fichas.values():
		for modelo: String in de_todos:
			for parte: String in Som.pedacos(modelo, ficha.apelido):
				ditas.append(["Narrador", parte])
		for fala: String in ficha.falas.values() + ficha.cafe + t.favor.nada + t.pediu.values() + t.errou.values() \
				+ [t.bebado, t.desculpou, t.favor.ocupado.get_slice(".", 0) + "."] + t.saude.map(func(s: String) -> String: return "\"%s\"" % s):
			ditas.append([ficha.voz, fala])
	for favor: Dictionary in moradas.tudo.favores:
		var dono: String = moradas.fichas[favor.quem].voz
		var quem_ouve: String = moradas.fichas[favor.leva_a].voz if favor.leva_a else dono
		ditas += [[dono, favor.pede], [dono, favor.recusar.fim]]
		if favor.leva_a:
			ditas += [[quem_ouve, favor.chega], [dono, favor.aceitar.fim + "\n\n" + t.favor.leva.format({"nome": moradas.fichas[favor.leva_a].apelido})]]
		for fim: String in fins(favor.respostas):
			ditas.append([quem_ouve, fim])
	var mudas := ditas.filter(func(dita: Array) -> bool: return not ResourceLoader.exists(Som.arquivo_da_fala(dita[0], dita[1])))
	conferir("as %d falas das casas têm gravação %s" % [ditas.size(), mudas.slice(0, 5)], mudas.is_empty())


func cafe_com_belmira() -> void:
	await abrir(1, 0, dia_de_achar("Belmira", "tarde"))
	partida.vividas.assign(moradas.tudo.cenas.map(func(cena: Dictionary) -> String: return cena.id))
	partida.vida = 50
	await chamar("Belmira")
	await foto("porta")
	conferir("Belmira convida", "ponto" in texto())
	await apertar("Entrar")
	conferir("entra na casa dela", await esperar(func() -> bool: return moradas.dentro == "Belmira" and livre()))
	await quadros(30)
	conferir("o chão segura", absf(vila.jogador.global_position.y) < 0.1)
	conferir("a casa do Bento não aparece junto", not vila.casa.visible)
	await foto("sala")
	vila.jogador.braco.rotation.y = 0.0
	vila.jogador.global_position = moradas.sala.saida.global_position
	await quadros(10)
	await foto("na_parede")
	conferir("de costas para a parede, ele não tapa a câmera (%.2f m)" % vila.jogador.braco.get_hit_length(), not vila.jogador.boneco.visible)
	vila.jogador.global_position.z -= 2.0
	await quadros(10)
	conferir("longe dela, ele volta a aparecer (%.2f m)" % vila.jogador.braco.get_hit_length(), vila.jogador.boneco.visible)
	vila.dormir()
	conferir("não dá para dormir na casa dos outros", partida.atendidos_hoje == 1 and vila.noticias.text == moradas.textos.dormir_nao)
	await usar(moradas.sala.mesa)
	await esperar(func() -> bool: return vila.painel.visible)
	await foto("cafe")
	conferir("o café aproxima e descansa", partida.intimidade.Belmira == 9 and partida.vida == 60)
	await apertar("Voltar")
	conferir("depois do café vem um favor", "Nazinha" in texto())
	await apertar("Levar o doce")
	await apertar("Voltar")
	conferir("o favor fica na mão", partida.favor == "doce_da_belmira" and moradas.destino() == moradas.casa_de("Nazinha").get_node("Frente"))
	await usar(moradas.sala.saida)
	conferir("sai na frente da casa", await esperar(func() -> bool: return moradas.dentro == "" and livre())
		and vila.distancia(moradas.casa_de("Belmira").get_node("Frente")) < 0.6)
	partida.guardar()
	partida.carregar()
	conferir("a amizade e o favor ficam guardados", partida.intimidade.Belmira == 9 and partida.favor == "doce_da_belmira")


func hora_errada() -> void:
	await abrir(2, 4, dia_de_achar("Firmino", "madrugada"))
	await chamar("Firmino")
	conferir("de madrugada, ele fala da hora", "forja fria" in texto())
	conferir("e a rua fica sabendo", partida.fama == 49 and partida.intimidade.Firmino == -4)
	await apertar("Ir embora")
	conferir("a porta fecha", await esperar(livre) and await esperar(func() -> bool: return not moradas.casa_de("Firmino").get_node("%Porta").esta_aberta()))


func casa_vazia() -> void:
	await abrir()
	partida.vividas.assign(moradas.tudo.cenas.map(func(cena: Dictionary) -> String: return cena.id))
	await chamar("Juca")
	await apertar("Entrar mesmo assim")
	await esperar(func() -> bool: return moradas.dentro == "Juca" and livre())
	conferir("ele está na rua, a casa está vazia", moradas.dono == null and vila.get_node("Moradores/Juca").visible)
	await foto("casa_vazia")
	var honra: int = partida.honra
	await usar(moradas.sala.objeto)
	await esperar(func() -> bool: return vila.painel.visible)
	await foto("objeto")
	botoes()[2].pressed.emit()
	await quadros(2)
	conferir("mexer no que é dos outros pesa na honra", partida.honra < honra)
	await apertar("Voltar")
	await quadros(5)
	if livre():
		moradas.flagrar()
	await esperar(func() -> bool: return vila.painel.visible)
	await foto("flagra")
	conferir("o dono volta e encontra o médico", "lenha" in texto() and moradas.dono == vila.get_node("Moradores/Juca"))
	await apertar("Dizer a verdade")
	await apertar("Voltar")
	conferir("e o médico sai", await esperar(func() -> bool: return moradas.dentro == "" and livre()))
	conferir("Juca volta para o lugar dele na rua", vila.get_node("Moradores/Juca").global_position.x > -4 and vila.get_node("Moradores/Juca").visible)


func cena_e_volta_para_a_rua() -> void:
	await abrir(2)
	moradas.entrar("Honorio", "invadiu")
	conferir("a cena do coronel começa", await esperar(func() -> bool: return vila.painel.visible and "vassoura" in texto()))
	await foto("coronel")
	await apertar("Pedir licença")
	conferir("a escolha muda a amizade e avisa", partida.intimidade.Honorio == 24 and "Coronel" in vila.noticias.text)
	await apertar("Voltar")
	conferir("depois da cena, dá para ficar", await esperar(livre) and moradas.dentro == "Honorio" and moradas.bem_vindo)
	await usar(moradas.dono)
	await apertar("assunto sério")
	conferir("em casa ele conversa o mesmo que na rua", await esperar(func() -> bool: return vila.painel.visible and "Escreva um papel" in texto()))
	await apertar("Ir embora")
	await usar(moradas.sala.saida)
	await esperar(func() -> bool: return moradas.dentro == "" and livre())
	conferir("a cena não se repete", "coronel_vassoura" in partida.vividas and Convivio.cenas_para(moradas.tudo.cenas, "Honorio", "invadiu", "noite", [], partida.vividas).all(func(c: Dictionary) -> bool: return not c.has("quem")))


func briga() -> void:
	for ganha: bool in [true, false]:
		await abrir(0)
		moradas.entrar("Firmino", "forcou")
		conferir("entrar à força dá briga", await esperar(func() -> bool: return moradas.brigao != null and livre()))
		await quadros(30)
		if ganha:
			await foto("briga")
			conferir("o ferreiro aguenta mais que um dono de casa comum", moradas.brigao.vida > moradas.brigao.PAPEIS.brigao.vida)
			while moradas.brigao.vida > 0:
				moradas.brigao.apanhar(Vector3.ZERO, 1, true)
			await apertar("cuidar do nariz")
			conferir("cuidar de quem apanhou rende honra", partida.honra == 6)
			await apertar("Voltar")
		else:
			var antes: int = partida.vida
			vila.jogador.global_position = moradas.brigao.global_position + Vector3(0, 0, 1)
			conferir("o golpe dele tira vida", await esperar(func() -> bool: return partida.vida < antes))
			partida.vida = 40
			conferir("quem perde vai para a rua, e não para o chão", await esperar(func() -> bool: return moradas.dentro == "" and livre()) and partida.vida == 40 - 25 and partida.dia == 2)  # 14 do dono de casa × 1,35 do touro × 1,3 da força
		conferir("a briga acaba", await esperar(func() -> bool: return moradas.dentro == "" and livre()) and moradas.brigao == null)
		await quadros(3)
		conferir("e não sobra ninguém na rua", vila.get_node("Gente").get_children().all(func(g: Node) -> bool: return g.papel != "brigao"))
	await abrir(0)
	moradas.entrar("Nazinha", "forcou")
	await apertar("Voltar")
	conferir("quem não briga usa a vassoura", partida.vida == 92 and await esperar(func() -> bool: return moradas.dentro == "" and livre()))


func favor() -> void:
	await abrir(1, 0, 3)
	partida.favor = "vinho_da_missa"
	var padre: Node3D = vila.get_node("Moradores/Elias")
	conferir("o destino é a pessoa, se ela está na rua", moradas.destino() == padre)
	await usar(padre)
	await apertar("Contar o que")
	conferir("quem recebe e quem pediu lembram", partida.intimidade.Elias == 14)
	await apertar("Voltar")
	conferir("o favor acaba", await esperar(livre) and partida.favor == "" and "vinho_da_missa" in partida.favores and partida.intimidade.Ambrosio == -2)
	partida.favor = "doce_da_belmira"
	await usar(moradas.casa_de("Nazinha").get_node("Frente"))
	await foto("entrega")
	await apertar("Admitir")
	await apertar("Voltar")
	conferir("na porta também dá para entregar", await esperar(livre) and partida.intimidade.Nazinha == 14 and partida.intimidade.Belmira == 14)


# Entra em cada casa, de noite, e sai. Nenhuma pode prender o médico.
func todas_as_portas() -> void:
	await abrir(2)
	partida.vividas.assign(moradas.tudo.cenas.map(func(cena: Dictionary) -> String: return cena.id))
	var ruins: Array[String] = []
	for id: String in moradas.portas:
		await moradas.entrar(id, "vazia" if not moradas.em_casa(id) else "convidado")
		if moradas.dentro != id or not livre():
			ruins.append(id)
		var nos: int = moradas.sala.find_children("*", "MeshInstance3D", true, false).size()
		if nos > 170:
			ruins.append("%s tem %d peças" % [id, nos])
		await moradas.sair()
		if moradas.dentro != "" or moradas.get_child_count() > 1:
			ruins.append(id + " não saiu")
	conferir("dá para entrar e sair das %d casas %s" % [moradas.portas.size(), ruins], ruins.is_empty())
