extends Node3D
# As coisas de 1878 na rua: o jornal com as notícias que já chegaram, o telégrafo e doze objetos para achar.
# As listas e as contas ficam em regras/epoca.gd. As frases, em textos/epoca.json.

const Regras = preload("res://regras/epoca.gd")
const Comercio = preload("res://regras/comercio.gd")
const Festejos = preload("res://regras/festejos.gd")
const Calendario = preload("res://regras/calendario.gd")
const Dinheiro = preload("res://regras/dinheiro.gd")
const Materiais = preload("res://vila/materiais.gd")
const ALCANCE := 1.8
const CEDE := 0.5  # quem está perto fala primeiro: a coisa conta como se estivesse meio metro mais longe
const POR_PAGINA := 6  # quantas folhas cabem de uma vez no painel
const TOQUE := 0.09  # segundos de um ponto. O traço dura três pontos, como no telégrafo de verdade

var vila: Node3D
var mapa: Node3D
var textos: Dictionary
var lugares := {}  # o id de cada coisa e o nó dela na rua


func comecar(dona: Node3D) -> void:
	vila = dona
	mapa = vila.get_node("Mapa")
	textos = JSON.parse_string(FileAccess.get_file_as_string("res://textos/epoca.json"))
	erguer("jornal", Regras.JORNAL, -PI / 2, "jornal")
	for id: String in Regras.ACHADOS:
		var ficha: Dictionary = Regras.ACHADOS[id]
		if ficha.has("loja"):
			if not Comercio.existe(ficha.loja):
				continue
			var loja: Dictionary = Comercio.LOJAS[ficha.loja]
			var giro: float = loja.giro * PI / 2
			erguer(id, loja.onde + Regras.NA_CALCADA.rotated(Vector3.UP, giro), giro, ficha.forma)
		else:
			# O lado da frente olha para o meio da rua.
			erguer(id, ficha.onde, -PI / 2 if ficha.onde.x > 0 else PI / 2, ficha.forma)


# --- As coisas na rua --------------------------------------------------------

func bloco(tamanho: Vector3, onde: Vector3, cor: String, pai: Node3D) -> MeshInstance3D:
	return mapa.bloco(tamanho, onde, Materiais.cal(Color(cor)), false, pai)


func cilindro(raio: float, altura: float, onde: Vector3, cor: String, pai: Node3D) -> MeshInstance3D:
	var novo := MeshInstance3D.new()
	var forma := CylinderMesh.new()
	forma.top_radius = raio
	forma.bottom_radius = raio
	forma.height = altura
	forma.radial_segments = 12
	novo.mesh = forma
	novo.material_override = Materiais.cal(Color(cor))
	novo.position = onde
	pai.add_child(novo)
	return novo


# Cada coisa fica em cima de um caixote, menos o quadro e a carta, que vão numa tábua em pé. Nenhuma tem colisão.
func erguer(id: String, onde: Vector3, giro: float, forma: String) -> void:
	var lugar := Node3D.new()
	lugar.name = id
	lugar.position = onde
	lugar.rotation.y = giro
	add_child(lugar)
	lugares[id] = lugar
	if forma in ["quadro", "carta"]:
		for lado: float in [-0.3, 0.3]:
			bloco(Vector3(0.06, 1.5, 0.06), Vector3(lado, 0.75, 0), "5a3f28", lugar)
		bloco(Vector3(0.74, 0.62, 0.04), Vector3(0, 1.3, 0.03), "7a5536", lugar)
	else:
		bloco(Vector3(0.7, 0.62, 0.5), Vector3(0, 0.31, 0), "7a5536", lugar)
		bloco(Vector3(0.76, 0.04, 0.56), Vector3(0, 0.64, 0), "9a7248", lugar)
	match forma:
		"jornal":
			for i in 3:
				var folha := bloco(Vector3(0.3, 0.02, 0.42), Vector3(-0.2 + 0.2 * i, 0.68 + 0.02 * i, 0), "e9e0c6", lugar)
				folha.rotation.y = 0.2 * (i - 1)
				bloco(Vector3(0.24, 0.004, 0.05), Vector3(0, 0.012, -0.14), "2a2522", folha)
				for linha in 4:
					bloco(Vector3(0.22, 0.004, 0.012), Vector3(0, 0.012, -0.06 + 0.06 * linha), "6a6258", folha)
		"moedas":
			cilindro(0.2, 0.03, Vector3(0, 0.67, 0), "8a5a34", lugar)
			for i in 9:
				var volta := i * 2.4
				cilindro(0.032 + 0.006 * (i % 3), 0.012, Vector3(0.022 * i * cos(volta) * 0.8, 0.69 + 0.004 * (i % 3), 0.022 * i * sin(volta) * 0.8), ["a8683a", "c8c4b4", "dcdce0"][i % 3], lugar)
		"quadro":
			bloco(Vector3(0.46, 0.54, 0.03), Vector3(0, 1.3, 0.06), "b08a3a", lugar)
			bloco(Vector3(0.38, 0.46, 0.02), Vector3(0, 1.3, 0.075), "3a3430", lugar)
			if id == "retrato":
				bloco(Vector3(0.2, 0.14, 0.01), Vector3(0, 1.16, 0.09), "1c1b20", lugar)  # a casaca
				bloco(Vector3(0.1, 0.14, 0.012), Vector3(0, 1.33, 0.09), "d8ab8a", lugar)
				bloco(Vector3(0.12, 0.09, 0.014), Vector3(0, 1.26, 0.092), "ece8e0", lugar)  # a barba
				bloco(Vector3(0.11, 0.03, 0.014), Vector3(0, 1.41, 0.09), "d8d4cc", lugar)
			else:
				bloco(Vector3(0.34, 0.42, 0.01), Vector3(0, 1.3, 0.088), "e9e0c6", lugar)
				bloco(Vector3(0.24, 0.12, 0.012), Vector3(0, 1.32, 0.09), "6a4a30", lugar)
				for i in 8:
					bloco(Vector3(0.022, 0.03, 0.014), Vector3(-0.1 + 0.029 * i, 1.23, 0.091), "2a2522", lugar)
		"carta":
			bloco(Vector3(0.3, 0.38, 0.01), Vector3(0, 1.32, 0.06), "efe6cf", lugar)
			for i in 5:
				bloco(Vector3(0.22, 0.01, 0.004), Vector3(0, 1.44 - 0.055 * i, 0.067), "6a6258", lugar)
			if id == "selos":
				bloco(Vector3(0.07, 0.08, 0.006), Vector3(0.09, 1.22, 0.067), "1c1b20", lugar)
		"pesos":
			for i in 4:
				var t := 0.05 + 0.02 * i
				cilindro(t, t * 1.6, Vector3(-0.24 + 0.16 * i, 0.66 + t * 0.8, 0), "3a3a40", lugar)
				cilindro(t * 0.4, t * 0.5, Vector3(-0.24 + 0.16 * i, 0.66 + t * 1.8, 0), "4a4a50", lugar)
		"costura":
			bloco(Vector3(0.5, 0.05, 0.2), Vector3(0, 0.69, 0), "2a2624", lugar)
			bloco(Vector3(0.08, 0.26, 0.1), Vector3(0.18, 0.83, 0), "1c1a1c", lugar)
			bloco(Vector3(0.4, 0.07, 0.08), Vector3(0.02, 0.95, 0), "1c1a1c", lugar)
			bloco(Vector3(0.05, 0.2, 0.06), Vector3(-0.17, 0.85, 0), "1c1a1c", lugar)
			cilindro(0.1, 0.03, Vector3(0.27, 0.93, 0), "b08a3a", lugar).rotation.z = PI / 2
		"livro":
			bloco(Vector3(0.3, 0.1, 0.4), Vector3(0, 0.71, 0), "6a2a2a", lugar).rotation.y = 0.25
			bloco(Vector3(0.27, 0.075, 0.41), Vector3(0.01, 0.71, 0.005), "e9e0c6", lugar).rotation.y = 0.25
		"pedra":
			var pedra := cilindro(0.15, 0.16, Vector3(0, 0.74, 0), "4a4038", lugar)
			pedra.mesh.radial_segments = 6
			pedra.mesh.top_radius = 0.09
			pedra.rotation = Vector3(0.2, 0.6, 0.15)
		"lampiao":
			cilindro(0.1, 0.1, Vector3(-0.12, 0.71, 0), "b08a3a", lugar)
			cilindro(0.055, 0.24, Vector3(-0.12, 0.88, 0), "f6e6b0", lugar)
			bloco(Vector3(0.2, 0.28, 0.2), Vector3(0.18, 0.8, 0), "7a8a94", lugar)
		"vidros":
			for i in 4:
				cilindro(0.045, 0.18, Vector3(-0.24 + 0.16 * i, 0.75, 0), ["6a3a2a", "3f6a5a", "6a3a2a", "d8e4e4"][i], lugar)
				cilindro(0.02, 0.06, Vector3(-0.24 + 0.16 * i, 0.87, 0), "c8b48a", lugar)
		"telegrafo":
			bloco(Vector3(0.44, 0.04, 0.24), Vector3(0, 0.68, 0), "4a2f1e", lugar)
			bloco(Vector3(0.26, 0.025, 0.035), Vector3(0.04, 0.75, 0.04), "c8a04a", lugar)
			cilindro(0.035, 0.03, Vector3(0.17, 0.77, 0.04), "1c1a1c", lugar)
			for lado: float in [-0.05, 0.05]:
				cilindro(0.035, 0.1, Vector3(-0.14, 0.75, lado), "8a3a2a", lugar)
			# O poste, com o fio que um dia vai sair daqui.
			cilindro(0.07, 4.4, Vector3(0.75, 2.2, -0.2), "6b4a30", lugar)
			bloco(Vector3(0.9, 0.08, 0.08), Vector3(0.75, 4.05, -0.2), "6b4a30", lugar)
			for lado: float in [-0.38, 0.38]:
				cilindro(0.04, 0.12, Vector3(0.75 + lado, 4.15, -0.2), "e8e4dc", lugar)
	mapa.so_de_perto(lugar)
	mapa.juntar(lugar)


# --- O que E faz aqui --------------------------------------------------------

func alvos() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for id: String in lugares:
		var dica: String = textos.dicas[id]
		if id == "jornal" and not novas().is_empty():
			dica = textos.dicas.jornal_novo
		lista.append({"no": lugares[id], "dica": dica, "acao": ler_jornais if id == "jornal" else ver.bind(id), "alcance": ALCANCE, "cede": CEDE})
	return lista


# Abre o painel se ele ainda não está aberto, e mostra uma página.
func pagina(titulo: String, texto: String, opcoes: Array[Dictionary], foco := 0) -> void:
	if not vila.painel.visible:
		vila.abrir_painel()
	vila.painel.mostrar(titulo, texto, opcoes, 1, foco)


func botao(texto: String, acao: Callable, sai := false) -> Dictionary:
	return {"texto": texto, "acao": acao, "sai": sai}


# --- O jornal ----------------------------------------------------------------

func chegaram() -> Array:
	return Regras.chegaram(textos.edicoes, Partida.data)


func novas() -> Array:
	return chegaram().filter(func(edicao: Dictionary) -> bool: return not leu(edicao.id))


func leu(id: String) -> bool:
	return "leu_" + id in Partida.marcas


func ler_jornais(de := 0) -> void:
	var t: Dictionary = textos.jornal
	var todas := chegaram()
	var opcoes: Array[Dictionary] = []
	for edicao: Dictionary in todas.slice(de, de + POR_PAGINA):
		opcoes.append(botao(edicao.titulo if leu(edicao.id) else t.novo.format({"titulo": tr(edicao.titulo)}), ler.bind(edicao, de)))
	if todas.size() > de + POR_PAGINA:
		opcoes.append(botao(t.velhos, ler_jornais.bind(de + POR_PAGINA)))
	if de > 0:
		opcoes.append(botao(t.recentes, ler_jornais.bind(de - POR_PAGINA)))
	else:
		opcoes.append(botao(t.classificados, anuncios))
		opcoes.append(botao(t.folhinha, folhinha))
		opcoes.append(botao(t.almanaque.format({"n": Regras.achados(Partida.marcas).size(), "total": Regras.ACHADOS.size()}), almanaque))
	opcoes.append(botao(textos.fechar, vila.fechar_painel, true))
	pagina(t.titulo, t.texto, opcoes)


# Quem lê o jornal tem assunto: cada folha nova ensina um pouco a conversar.
func ler(edicao: Dictionary, de: int) -> void:
	if not leu(edicao.id):
		Partida.marcas.append("leu_" + edicao.id)
		Partida.praticar("oratoria", 1)
	Som.tocar("folhas")
	pagina(edicao.titulo, "%s\n\n%s" % [tr(edicao.folha), tr(edicao.texto)], [botao(textos.voltar, ler_jornais.bind(de), true)])


func anuncios() -> void:
	var hoje := Regras.chegaram(textos.anuncios, Partida.data)
	var linhas: Array = hoje.slice(0, 4).map(func(anuncio: Dictionary) -> String:
		return tr(anuncio.texto) + (" " + tr(textos.de_livro) if anuncio.get("livro", false) else ""))
	Som.tocar("folhas")
	pagina(textos.jornal.classificados, "\n\n".join(linhas), [botao(textos.voltar, ler_jornais, true)])


# As próximas festas, com o dia de cada uma.
func folhinha() -> void:
	var t: Dictionary = textos.folhinha
	var linhas: Array = Festejos.proximas(Partida.data, 6).map(func(festa: Dictionary) -> String:
		return tr(t.linha).format({"dia": Calendario.escrever(festa.data), "festa": tr(t.nomes[festa.id])}))
	Som.tocar("folhas")
	pagina(textos.jornal.folhinha, tr(t.texto).format({"festas": "\n".join(linhas)}), [botao(textos.voltar, ler_jornais, true)])


# --- O almanaque -------------------------------------------------------------

func almanaque() -> void:
	var t: Dictionary = textos.almanaque
	var tem := Regras.achados(Partida.marcas)
	var falta: Array = lugares.keys().filter(func(id: String) -> bool: return id != "jornal" and not id in tem)
	var opcoes: Array[Dictionary] = []
	for id in tem:
		opcoes.append(botao(textos.achados[id].titulo, reler.bind(id)))
	opcoes.append(botao(textos.voltar, ler_jornais, true))
	var onde := ", ".join(falta.map(func(id: String) -> String: return tr(t.onde[id])))
	pagina(t.titulo, t.completo if falta.is_empty() else tr(t.texto).format({"falta": onde}), opcoes)


func reler(id: String) -> void:
	pagina(textos.achados[id].titulo, texto_de(id), [botao(textos.voltar, almanaque, true)])


# Os anos passam, e há coisa que muda com eles.
func texto_de(id: String) -> String:
	var ficha: Dictionary = textos.achados[id]
	return ficha.depois.texto if ficha.has("depois") and Calendario.partes(Partida.data).year >= int(ficha.depois.ano) else ficha.texto


func ver(id: String) -> void:
	if not Regras.marca(id) in Partida.marcas:
		Partida.marcas.append(Regras.marca(id))
		var n := Regras.achados(Partida.marcas).size()
		var total := Regras.ACHADOS.size()
		vila.noticias.text = textos.almanaque.novo.format({"n": n, "total": total})
		if n == total:
			Partida.aplicar({"dinheiro": 0, "honra": 0, "fama": Regras.FAMA_DO_ALMANAQUE})
			vila.noticias.text = textos.almanaque.fama
	var opcoes: Array[Dictionary] = []
	if id == "telegrafo":
		opcoes.append(botao(textos.telegrafo.treinar, treinar))
		if Regras.ha_fio(Partida.data):
			var mandar := botao(textos.telegrafo.mandar.format({"preco": Dinheiro.escrever(Regras.PRECO_DO_TELEGRAMA)}), mandar_noticias)
			mandar.ativa = Partida.dinheiro >= Regras.PRECO_DO_TELEGRAMA and not "telegrama" in Partida.feito_hoje
			opcoes.append(mandar)
	opcoes.append(botao(textos.fechar, vila.fechar_painel, true))
	var texto := tr(texto_de(id))
	if id == "telegrafo":
		texto += "\n\n" + tr(textos.telegrafo.com_fio if Regras.ha_fio(Partida.data) else textos.telegrafo.sem_fio)
	pagina(textos.achados[id].titulo, texto, opcoes)


# --- O telégrafo -------------------------------------------------------------

# "-..." vira "—   ·   ·   ·", que se lê melhor no botão.
static func desenhar(toques: String) -> String:
	return "   ".join(Array(toques.split("")).map(func(toque: String) -> String: return "·" if toque == "." else "—"))


func treinar() -> void:
	var t: Dictionary = textos.telegrafo
	var tabela: Array[String] = []
	for letra: String in Regras.PALAVRA:
		tabela.append("%s     %s" % [letra, desenhar(Regras.MORSE[letra])])
	pagina(textos.achados.telegrafo.titulo, tr(t.tabela).format({"tabela": "\n".join(tabela)}), [
		botao(t.comecar, pedir_letra.bind(0)), botao(textos.voltar, ver.bind("telegrafo"), true)])


func pedir_letra(vez: int, errou := "") -> void:
	var t: Dictionary = textos.telegrafo
	var letra: String = Regras.PALAVRA[vez]
	var opcoes: Array[Dictionary] = []
	for toques in Regras.toques(letra, vez):
		opcoes.append(botao(desenhar(toques), mandar_letra.bind(vez, toques)))
	opcoes.append(botao(textos.voltar, ver.bind("telegrafo"), true))
	var feito: String = Regras.PALAVRA.left(vez) if vez > 0 else "..."
	var texto := tr(t.letra).format({"feito": feito, "letra": letra})
	pagina(textos.achados.telegrafo.titulo, (tr(t.errou).format({"certo": desenhar(errou)}) + "\n\n" if errou else "") + texto, opcoes)


func mandar_letra(vez: int, toques: String) -> void:
	bater(toques)
	var certo: String = Regras.MORSE[Regras.PALAVRA[vez]]
	if toques != certo:
		pedir_letra(vez, certo)
	elif vez + 1 < Regras.PALAVRA.length():
		pedir_letra(vez + 1)
	else:
		if not "telegrafista" in Partida.marcas:
			Partida.marcas.append("telegrafista")
			Partida.praticar("oratoria", 3)
		pagina(textos.achados.telegrafo.titulo, textos.telegrafo.acabou, [botao(textos.fechar, vila.fechar_painel, true)])


# O som dos toques, no tempo certo: entre um e outro passa um ponto de silêncio.
func bater(toques: String) -> void:
	for toque in toques:
		Som.tocar("madeira", null, 2.4 if toque == "." else 1.5, -6.0)
		await get_tree().create_timer(TOQUE * (2 if toque == "." else 4)).timeout


func mandar_noticias() -> void:
	Partida.feito_hoje.append("telegrama")
	Partida.aplicar({"dinheiro": -Regras.PRECO_DO_TELEGRAMA, "honra": 0, "fama": Regras.FAMA_DO_TELEGRAMA})
	bater(Regras.MORSE.S)
	pagina(textos.achados.telegrafo.titulo, textos.telegrafo.mandou, [botao(textos.fechar, vila.fechar_painel, true)])
