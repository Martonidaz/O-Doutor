extends Node3D
# As lendas da vila: quem conta, quem aparece, o encontro, o caderno e os tesouros.
# As condições estão em regras/folclore.gd, os corpos em vila/seres.gd e os textos em textos/folclore.json.

const Regras = preload("res://regras/folclore.gd")
const Seres = preload("res://vila/seres.gd")
const Tempo = preload("res://regras/tempo.gd")
const Cidades = preload("res://regras/cidades.gd")
const Materiais = preload("res://vila/materiais.gd")
const Bicho = preload("res://vila/bicho.gd")
const Lugares = preload("res://regras/lugares.gd")
const Pessoa = preload("res://vila/pessoa.tscn")
const Aparencia = preload("res://vila/aparencia.gd")
const PENTE := Seres.ACUDE + Vector3(4.7, 0, -1.8)
const ESTANTE := Vector3(-3.78, 1.35, 1.3)  # na parede esquerda da casa do Bento
const ANDAR_DE_CIMA := Vector3(0, 0.42, 0)
const POR_PRATELEIRA := 8
const PERTO_DO_CAVALO := 14.0  # metros: basta ter vindo com ele
const OUTRO_RUMO := 60.0  # daqui para o sul já não é a vila: o ser só existe com você por perto
const CHEGA := 110.0  # metros
const SOME := 140.0  # maior que CHEGA, para ninguém piscar na divisa
const CURIOSO := 5.0  # metros: perto assim, a botija não aparece

var vila: Node3D
var textos: Dictionary
var seres := {}  # o id e o nó de quem está na vila agora
var contadores := {}  # quem conta causo longe da vila
var viagem := Vector3.INF  # para onde a moça da estrada leva você, no escuro
var toco := Marker3D.new()
var pente := Node3D.new()
var caderno := Marker3D.new()
var espera := 0.0


func comecar(dona: Node3D) -> void:
	vila = dona
	textos = JSON.parse_string(FileAccess.get_file_as_string("res://textos/folclore.json"))
	montar_lugares()
	montar_contadores()
	montar_estante()
	usar_tesouros()
	espalhar_boatos()
	dar_sinais()


func centro() -> Vector3:
	return Cidades.LISTA[Partida.cidade].centro


# --- Lugares -----------------------------------------------------------------

func montar_lugares() -> void:
	var tronco := CylinderMesh.new()
	tronco.top_radius = 0.34
	tronco.bottom_radius = 0.42
	tronco.height = 0.6
	tronco.radial_segments = 10
	add_child(toco)
	toco.position = Seres.TOCO
	por(tronco, Materiais.madeira(Color("7a5638")), Vector3(0, 0.3, 0), toco)
	add_child(pente)
	pente.position = PENTE
	var osso := Materiais.cal(Color("efe6cf"))
	por(caixa(Vector3(0.3, 0.03, 0.05)), osso, Vector3(0, 0.07, 0), pente)
	for i in 7:
		por(caixa(Vector3(0.018, 0.02, 0.1)), osso, Vector3(-0.13 + 0.043 * i, 0.07, 0.07), pente)
	vila.get_node("Mapa").so_de_perto(self)


# O tropeiro, a rendeira, o vaqueiro e a mestra. Os outros três narradores de longe já moram em vila/sertao.gd.
func montar_contadores() -> void:
	for quem: String in Lugares.CONTADORES:
		var alguem := Pessoa.instantiate()
		Aparencia.vestir(alguem, textos.nomes[quem])
		alguem.position = Lugares.CONTADORES[quem]
		alguem.rotation.y = PI / 2 if alguem.position.x < 0 else -PI / 2  # de frente para a estrada
		add_child(alguem)
		alguem.ficar_na_rua()
		vila.get_node("Mapa").so_de_perto(alguem)
		contadores[quem] = alguem


# Duas prateleiras, com o caderno na de baixo e um lugar para cada tesouro.
func montar_estante() -> void:
	var casa: Node3D = vila.casa
	por(caixa(Vector3(0.34, 0.05, 2.3)), Materiais.madeira(Color("5a3f2a")), ESTANTE, casa)
	por(caixa(Vector3(0.24, 0.05, 0.32)), Materiais.pano(Color("6b2f26")), ESTANTE + Vector3(0.02, 0.05, 0.9), casa)
	por(caixa(Vector3(0.34, 0.05, 2.3)), Materiais.madeira(Color("5a3f2a")), ESTANTE + ANDAR_DE_CIMA, casa)
	casa.add_child(caderno)
	caderno.position = ESTANTE * Vector3(1, 0, 1) + Vector3(0.9, 0, 0.6)
	var formas := {
		"assobio": [Bicho.capsula(0.025, 0.2), "c9a25a"], "cipo": [Bicho.capsula(0.045, 0.24), "5d7a3a"],
		"fita": [caixa(Vector3(0.05, 0.16, 0.12)), "c8281e"], "freio": [Bicho.bola(0.08), "8a8f94"],
		"figa": [Bicho.cone(0.05, 0.17), "3a2519"], "lamparina": [Bicho.capsula(0.055, 0.2), "5aa8ff"],
		"concha": [Bicho.bola(0.075), "f0d9cc"], "caco": [caixa(Vector3(0.04, 0.13, 0.15)), "a8603a"],
		"xale": [caixa(Vector3(0.18, 0.07, 0.2)), "f2efe6"], "saco": [Bicho.bola(0.09), "b39a6b"],
		"pena": [Bicho.cone(0.025, 0.22), "8d8680"], "chocalho": [Bicho.cone(0.07, 0.14), "b0793a"],
		"terra": [Bicho.cone(0.1, 0.08), "7a4a2e"], "peso": [caixa(Vector3(0.09, 0.09, 0.09)), "d9b23c"],
		"botao": [Bicho.bola(0.045), "e8c65a"]}
	for i in Regras.IDS.size():
		var tesouro: String = Regras.TESOUROS[Regras.IDS[i]]
		if tesouro in Partida.itens:
			var prateleira := ESTANTE + (ANDAR_DE_CIMA if i >= POR_PRATELEIRA else Vector3.ZERO)
			por(formas[tesouro][0], Materiais.pano(Color(formas[tesouro][1])), prateleira + Vector3(0.02, 0.12, -1.0 + 0.22 * (i % POR_PRATELEIRA)), casa)


func caixa(tamanho: Vector3) -> BoxMesh:
	var forma := BoxMesh.new()
	forma.size = tamanho
	return forma


func por(forma: Mesh, material: Material, lugar: Vector3, pai: Node3D) -> void:
	var nova := MeshInstance3D.new()
	nova.mesh = forma
	nova.material_override = material
	nova.position = lugar
	pai.add_child(nova)


# Os que se veem fora de casa. Os que mudam contas estão em regras/partida.gd.
func usar_tesouros() -> void:
	if "fita" in Partida.itens and not vila.cavalo.pescoco.has_node("Fita"):
		for i in 4:
			var laco := MeshInstance3D.new()
			laco.name = "Fita" if i == 0 else "Fita%d" % i
			laco.mesh = caixa(Vector3(0.17, 0.05, 0.05))
			laco.material_override = Materiais.pano(Color("c8281e"))
			laco.position = Vector3(0, 0.1 + 0.16 * i, -0.03 + 0.105 * i)
			vila.cavalo.pescoco.add_child(laco)
	if "lamparina" in Partida.itens and not vila.jogador.has_node("Lamparina"):
		var luz := OmniLight3D.new()
		luz.name = "Lamparina"
		luz.light_color = Color("8fc4ff")
		luz.light_energy = 1.1
		luz.omni_range = 7.0
		luz.position = Vector3(0.4, 1.3, 0.4)
		vila.jogador.add_child(luz)


# --- O que se diz por aí -----------------------------------------------------

# A lista de frases é uma só para todos os passantes: acrescentar nela basta.
func espalhar_boatos() -> void:
	for id: String in Regras.IDS:
		if "viu_" + id in Partida.marcas:
			vila.perigo.frases_da_rua.append(textos.seres[id].boato)
	if not textos.papa_figo in vila.textos.prosa["um menino"]:
		vila.textos.prosa["um menino"].append(textos.papa_figo)


# De manhã: o sonho da botija e, para quem já ouviu a lenda, a noite em que vale procurar.
func dar_sinais() -> void:
	if "ouviu_botija" in Partida.marcas and not "sonhou_botija" in Partida.marcas and not "ouvir_botija" in Partida.feito_hoje:
		Partida.marcas.append("sonhou_botija")
		vila.noticias.text += "\n" + textos.seres.botija.sonho
	var hoje := {"mula": Regras.dia_da_semana(Partida.data) == Regras.QUINTA,
		"lobisomem": Regras.noite_de_lobisomem(Partida.data), "mae_dagua": vila.tempo_de_hoje() in ["verde", "chuva"],
		"mae_da_lua": Regras.lua_clara(Partida.data), "mae_do_ouro": not Regras.lua_clara(Partida.data)}
	for id: String in hoje:
		if hoje[id] and "ouviu_" + id in Partida.marcas and not "viu_" + id in Partida.marcas:
			vila.noticias.text += "\n" + textos.seres[id].aviso


# --- Quem aparece ------------------------------------------------------------

func agora() -> Dictionary:
	var hora: float = vila.ceu.hora_certa
	return {"hora": hora, "noite": Tempo.de_noite(hora), "tempo": vila.ceu.tempo, "dia": Partida.dia, "data": Partida.data,
		"ervas": Partida.feito_hoje.filter(func(feito: String) -> bool: return feito.begins_with("Erva")).size(),
		"cavalo": vila.jogador.cavalo != null or vila.distancia(vila.cavalo) < PERTO_DO_CAVALO,
		"festa": vila.forro.ligado, "marcas": Partida.marcas}


func _process(delta: float) -> void:
	if vila == null:
		return
	var entre_paredes: bool = vila.casa.visible or vila.moradas.dentro != ""
	visible = not vila.cena.tocando and not vila.tiroteio.ligado and not entre_paredes
	for ser: Node3D in seres.values():
		ser.process_mode = PROCESS_MODE_INHERIT if visible else PROCESS_MODE_DISABLED
	pente.visible = tem_pente()
	if vila.jogador.has_node("Lamparina"):
		vila.jogador.get_node("Lamparina").visible = Tempo.de_noite(vila.ceu.hora) and visible
	for alguem: Node3D in contadores.values():
		# De noite vão dormir. Invisível, o corpo também deixa de barrar o caminho (veja dar_corpo, em pessoa.gd).
		alguem.visible = not Tempo.de_noite(vila.ceu.hora_certa)
		alguem.process_mode = PROCESS_MODE_INHERIT if visible and alguem.visible else PROCESS_MODE_DISABLED
	espera -= delta
	if espera > 0 or vila.conversando or not visible:
		return
	espera = 0.5  # duas vezes por segundo basta, e poupa o celular
	var como_esta := agora()
	for id: String in Regras.IDS:
		var deve: bool = Regras.aparece(id, como_esta) and not "ser_" + id in Partida.feito_hoje and no_alcance(id)
		if deve and not seres.has(id):
			chegar(id)
		elif seres.has(id) and not deve:
			sumir(id)


# As lendas de longe só ganham corpo quando você está na região delas.
func no_alcance(id: String) -> bool:
	var lugar: Vector3 = Seres.LUGARES[id]
	return lugar.z < OUTRO_RUMO or vila.jogador.global_position.distance_to(lugar) < (SOME if seres.has(id) else CHEGA)


func chegar(id: String) -> void:
	var novo := Seres.new()
	novo.id = id
	novo.folclore = self
	novo.medico = vila.jogador
	seres[id] = novo
	add_child(novo)
	vila.get_node("Mapa").so_de_perto(novo)


func sumir(id: String) -> void:
	seres[id].queue_free()
	seres.erase(id)


# O pente só está à vista na seca, quando a água recua. Depois, só devolvendo.
func tem_pente() -> bool:
	return vila.ceu.tempo in ["seca", "estio"] and not "pente" in Partida.itens and not "achou_pente" in Partida.marcas


# --- O que E faz aqui --------------------------------------------------------

func alvos() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for id: String in seres:
		var ser: Node3D = seres[id]
		var ficha: Dictionary = textos.seres[id]
		if not ser.pronto:
			continue
		if id == "saci" and not "peneira" in Partida.itens:
			# Ele corre a rua inteira. Sem peneira só dá para olhar, então qualquer outro alvo vem antes:
			# 4 é mais que 2,6 de alcance somados a 1,2, o quanto um bicho cede.
			lista.append({"no": ser, "dica": ficha.sem, "cede": 4.0, "acao": anotar.bind(ficha.olhar)})
		elif id == "botija":
			lista.append({"no": ser, "dica": ficha.dica, "alcance": 1.8, "cede": -3.0, "acao": cavar})
		else:
			lista.append({"no": ser, "dica": ficha.dica, "acao": encontrar.bind(id)})
	if not seres.has("caipora"):
		lista.append({"no": toco, "dica": textos.seres.caipora.sem, "alcance": 1.8, "acao": anotar.bind(textos.seres.caipora.olhar)})
	for quem: String in textos.nomes:
		var alguem := pessoa(quem)
		if tem_assunto(quem) and (contadores.has(quem) or quem in Partida.feito_hoje):
			# -0,5: o causo vem antes do "por hoje chega" de vila/sertao.gd.
			lista.append({"no": alguem, "dica": dica(quem), "cede": -0.5, "acao": prosear.bind(quem)})
		elif contadores.has(quem):
			lista.append({"no": alguem, "dica": vila.textos.falar.format({"nome": nome_de(quem)}),
				"acao": vila.prosear.bind(alguem, nome_de(quem), textos.contadores[quem])})
	if tem_pente():
		lista.append({"no": pente, "dica": textos.seres.mae_dagua.achar, "alcance": 1.8, "acao": pegar_pente})
	lista.append({"no": caderno, "dica": textos.caderno.dica, "alcance": 1.4, "acao": abrir_caderno})
	return lista


func anotar(texto: String) -> void:
	vila.noticias.text = texto


func pegar_pente() -> void:
	Partida.itens.append("pente")
	Partida.marcas.append("achou_pente")
	Som.tocar("folhas")
	anotar(textos.seres.mae_dagua.achou)


func cavar() -> void:
	for alguem: Node3D in vila.get_node("Gente").get_children():
		if alguem.global_position.distance_to(Seres.JUAZEIRO) < CURIOSO:
			anotar(textos.sozinho)
			return
	encontrar("botija")


# --- Causos ------------------------------------------------------------------

func nome_de(quem: String) -> String:
	return textos.nomes.get(quem, vila.textos.nomes.get(quem, quem))


# Quem conta pode estar na vila, na beira da estrada ou entre os achados do sertão.
func pessoa(quem: String) -> Node3D:
	if contadores.has(quem):
		return contadores[quem]
	return vila.sertao.get_node(quem) if textos.nomes.has(quem) else vila.get_node("Moradores").get_node(quem)


# A lenda que este morador conta.
func lenda_de(quem: String) -> String:
	for id: String in Regras.IDS:
		if textos.seres[id].conta == quem:
			return id
	return ""


func tem_assunto(quem: String) -> bool:
	return lenda_de(quem) != "" and Regras.assunto(lenda_de(quem), Partida.marcas) != ""


func dica(quem: String) -> String:
	var frase: String = textos.contar if Regras.assunto(lenda_de(quem), Partida.marcas) == "conto" else textos.ouvir
	return frase.format({"nome": nome_de(quem)})


# Nicolau só mostra a peneira a quem já sabe para que serve.
func a_venda(item: String) -> bool:
	return not Regras.ENCOMENDAS.has(item) or ("ouviu_" + Regras.ENCOMENDAS[item] in Partida.marcas
		and not "viu_" + Regras.ENCOMENDAS[item] in Partida.marcas)


func convite_da_loja() -> String:
	return textos.loja_contar if Regras.assunto(lenda_de("Nicolau"), Partida.marcas) == "conto" else textos.loja_ouvir


func prosear(quem: String) -> void:
	var id := lenda_de(quem)
	var ficha: Dictionary = textos.seres[id]
	vila.abrir_painel()
	vila.painel.hide()  # a loja pode estar aberta por baixo
	var alguem := pessoa(quem)
	if "atento" in alguem:  # só os moradores da vila param o que estão fazendo
		vila.interlocutor = alguem
		alguem.atento = true
	vila.gestos.aproximar(alguem)  # a conversa abre na hora, e a câmera chega depois
	vila.gestos.falar(alguem)
	if Regras.assunto(id, Partida.marcas) == "conto":
		var marca: String = ficha.conto.keys().filter(func(nome: String) -> bool: return nome in Partida.marcas).front()
		Partida.marcas.append("contou_" + id)
		Partida.aplicar({"dinheiro": 0, "honra": 1, "fama": 1})
		responder(quem, ficha.conto[marca])
		return
	Partida.marcas.append("ouviu_" + id)
	Partida.feito_hoje.append("ouvir_" + id)
	var opcoes: Array[Dictionary] = []
	for resposta: Dictionary in ficha.causo.respostas:
		opcoes.append({"texto": resposta.texto, "acao": responder.bind(quem, resposta.fim)})
	vila.painel.mostrar(nome_de(quem), ficha.causo.fala, opcoes)
	Som.falar(nome_de(quem), ficha.causo.fala)


func responder(quem: String, fim: String) -> void:
	var opcoes: Array[Dictionary] = [{"texto": textos.ir_embora, "acao": vila.fechar_painel}]
	vila.painel.mostrar(nome_de(quem), fim, opcoes)
	Som.falar(nome_de(quem), fim)


# --- Encontros ---------------------------------------------------------------

func encontrar(id: String) -> void:
	var ser: Node3D = seres[id]
	var ficha: Dictionary = textos.seres[id]
	vila.abrir_painel()
	if id == "saci":
		Partida.itens.erase("peneira")
	var com_quem: Node3D = ser.revelar()
	await vila.gestos.aproximar(com_quem)
	var opcoes: Array[Dictionary] = []
	for resposta: Dictionary in ficha.respostas:
		var texto: String = resposta.texto
		var pode: bool = not resposta.has("precisa") or resposta.precisa in Partida.itens
		if resposta.has("convencer"):
			texto += "     (%s: %d%%)" % ["medicina" if resposta.convencer is String else "convencer", Partida.chance_na_cena(resposta.convencer)]
		if not pode:
			texto += "     (%s)" % textos.falta.format({"item": textos.itens[resposta.precisa]})
		opcoes.append({"texto": texto, "ativa": pode, "acao": escolher.bind(id, resposta)})
	vila.painel.mostrar(ficha.titulo, ficha.encontro, opcoes)
	Som.falar(ficha.voz, ficha.encontro)


func escolher(id: String, resposta: Dictionary) -> void:
	var ficha: Dictionary = textos.seres[id]
	if resposta.has("convencer") and not Partida.tentar(resposta.convencer):
		resposta = resposta.falha
	var acabou := Regras.viver(Partida, id, resposta)
	if resposta.has("leva"):
		viagem = Vector3(resposta.leva[0], 0.05, resposta.leva[1])
	if int(resposta.get("dinheiro", 0)) > 0:
		Som.tocar("moeda")
	if int(resposta.get("vida", 0)) < 0:
		Som.tocar("golpe")
	var texto: String = resposta.fim
	if resposta.has("tesouro"):
		texto += "\n\n" + ficha.tesouro
	var opcoes: Array[Dictionary] = [{"texto": textos.seguir, "acao": despedir.bind(id, acabou or resposta.get("volta", "") == "amanha")}]
	vila.painel.mostrar(ficha.titulo, texto, opcoes)
	Som.falar(ficha.voz, resposta.fim)


func despedir(id: String, vai_embora: bool) -> void:
	if not vila.painel.visible:
		return  # segundo toque no mesmo botão, com a tela já escurecendo
	vila.painel.hide()
	if vai_embora:
		await vila.escurecer(1.0)  # some no escuro: ninguém vê como
		sumir(id)
		usar_tesouros()
		if viagem != Vector3.INF:
			vila.jogador.global_position = viagem
			vila.cavalo.global_position = viagem + Vector3(2.2, 0, 0)
			viagem = Vector3.INF
	else:
		seres[id].esperar_a_volta()
	vila.fechar_painel()
	if vai_embora:
		await vila.escurecer(0.0)


# --- Caderno -----------------------------------------------------------------

# Uma página para cada lenda que você ouviu ou viveu.
func paginas() -> Array[String]:
	var folhas: Array[String] = []
	var vistos := 0
	for id: String in Regras.IDS:
		var ficha: Dictionary = textos.seres[id]
		var viu: bool = "viu_" + id in Partida.marcas
		if viu:
			vistos += 1
			var folha: String = ficha.titulo + "\n\n" + vila.cultura.textos.cordel.estrofes["viu_" + id]
			if Regras.TESOUROS[id] in Partida.itens:
				folha += "\n\n" + ficha.tesouro
			folhas.append(folha)
		elif "ouviu_" + id in Partida.marcas:
			folhas.append("%s\n\n%s\n\n%s" % [ficha.titulo, textos.caderno.ouviu, ficha.pista])
	var faltam := Regras.IDS.size() - folhas.size()
	folhas.append_array(vila.assombros.paginas())
	if faltam > 0 and not folhas.is_empty():
		folhas.append(textos.caderno.faltam.format({"n": faltam}))
	if vistos == Regras.IDS.size():
		folhas.append(textos.caderno.fim)
	if folhas.is_empty():
		folhas.append(textos.caderno.vazio)
	return folhas


func abrir_caderno(pagina := 0) -> void:
	var folhas := paginas()
	if pagina == 0:
		vila.abrir_painel()
	var ultima := pagina == folhas.size() - 1
	var opcoes: Array[Dictionary] = [{"texto": textos.caderno.fechar if ultima else textos.caderno.virar,
		"acao": vila.fechar_painel if ultima else abrir_caderno.bind(pagina + 1)}]
	if not ultima:
		opcoes.append({"texto": textos.caderno.fechar, "acao": vila.fechar_painel})
	Som.tocar("folhas")
	vila.painel.mostrar("%s     (%d de %d)" % [textos.caderno.titulo, pagina + 1, folhas.size()], folhas[pagina], opcoes)
