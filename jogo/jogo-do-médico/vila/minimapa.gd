extends Control
# O mapa redondo do canto. O médico fica no meio e o que ele vê na frente fica em cima.

const RAIO := 78.0  # pontos na tela
const METROS := 46.0  # quantos metros cabem do meio até a borda
const Cidades = preload("res://regras/cidades.gd")
const Letreiro = preload("res://vila/letreiro.gd")
const Lugares = preload("res://regras/lugares.gd")
# Uma imagem só, com quatro quadrados de 64 pontos por linha. A ordem é da esquerda para a direita, linha a linha.
const FOLHA = preload("res://vila/icones.svg")
const ICONES: Array[String] = ["consultorio", "bento", "capela", "poco", "loja", "acude", "roca", "cemiterio",
	"feira", "curral", "cavalo", "paciente", "historia", "entrega", "porteira", "fogueira",
	"lajedo", "arraial", "mina"]
# A segunda folha, com o que veio depois. O mapa grande usa as duas.
const MAIS = preload("res://vila/icones_do_mapa.svg")
const MAIS_ICONES: Array[String] = ["fe", "missao", "farol", "jangada", "jumento", "junta", "abarracamento", "passeio",
	"trem", "carro", "camara", "casa_grande",
	"governo_Honorio", "governo_Teodorico", "governo_Hermengarda", "governo_Florencio", "governo_Barao", "complo",
	"governo_Bento", "encruzilhada", "mestre"]
# Cada animal ou veículo de montar tem o seu desenho. Quem não está aqui usa o do cavalo.
const DE_MONTAR := {"jumento": "jumento", "jangada": "jangada", "carro_de_boi": "carro", "carroca": "carro", "charrete": "carro", "velocipede": "carro"}
const DAS_ANDANCAS = preload("res://vila/icones_das_andancas.svg")
const LUGARES_DE_ANDAR: Array[String] = ["gruta", "casa_de_farinha", "engenho_velho", "mirante", "navio", "folha", "argola"]
const Trem = preload("res://regras/trem.gd")

var vila: Node3D
var espera := 0.0


func _ready() -> void:
	custom_minimum_size = Vector2.ONE * RAIO * 2


# Vinte desenhos por segundo bastam para um mapa, e poupam o celular.
func _process(delta: float) -> void:
	espera -= delta
	if espera <= 0.0:
		espera = 0.05
		queue_redraw()


# Do chão da vila para a tela: tira a posição do médico e gira junto com a câmera.
func na_tela(lugar: Vector3) -> Vector2:
	var reta: Vector3 = (lugar - vila.jogador.global_position).rotated(Vector3.UP, -vila.jogador.braco.rotation.y)
	return Vector2(reta.x, reta.z) * RAIO / METROS


func ponto(lugar: Vector3, cor: Color, raio: float, prende := false, perigo := false) -> void:
	var onde := na_tela(lugar)
	if onde.length() > RAIO - 5:
		if not prende:
			return
		onde = onde.normalized() * (RAIO - 5)  # o que importa fica preso na borda
	if perigo and Preferencias.valores.daltonico != "nao":  # quem não separa as cores separa as formas
		var canto := Vector2.ONE * (raio + 1.0)
		draw_rect(Rect2(Vector2.ONE * RAIO + onde - canto, canto * 2), Color.BLACK)
		draw_rect(Rect2(Vector2.ONE * RAIO + onde - canto + Vector2.ONE, canto * 2 - Vector2.ONE * 2), cor)
		return
	draw_circle(Vector2.ONE * RAIO + onde, raio, cor)


# "prende" segura na borda o que importa agora, para servir de bússola.
func icone(nome: String, lugar: Vector3, tamanho := 17.0, prende := false) -> void:
	var onde := na_tela(lugar)
	var borda := RAIO - tamanho / 2
	if onde.length() > borda:
		if not prende:
			return
		onde = onde.normalized() * borda
	var folha: Texture2D = FOLHA
	var i := ICONES.find(nome)
	if i < 0:
		folha = MAIS
		i = MAIS_ICONES.find(nome)
	if i < 0:
		folha = DAS_ANDANCAS
		i = LUGARES_DE_ANDAR.find(nome)
	draw_texture_rect_region(folha, Rect2(Vector2.ONE * (RAIO - tamanho / 2) + onde, Vector2.ONE * tamanho), Rect2(i % 4 * 64, i / 4 * 64, 64, 64))


# A inicial de quem tem uma missão. Disco cheio é a que espera por você, e fica presa na borda.
func letra(qual: String, lugar: Vector3, cor: Color, prende: bool) -> void:
	var onde := na_tela(lugar)
	if onde.length() > RAIO - 9:
		if not prende:
			return
		onde = onde.normalized() * (RAIO - 9)
	onde += Vector2.ONE * RAIO
	Letreiro.desenhar(self, qual, onde, 10.0, cor, prende)


func _draw() -> void:
	if vila == null or vila.jogador.global_position.x > 60:
		return
	var meio := Vector2.ONE * RAIO
	draw_circle(meio, RAIO, Color(0.55, 0.42, 0.28, 0.75))
	for casa: Node3D in vila.get_node("Casas").get_children():
		var onde := na_tela(casa.global_position)
		if onde.length() < RAIO - 9:
			var canto: float = 2.3 * RAIO / METROS
			draw_set_transform(meio + onde, vila.jogador.braco.rotation.y - casa.global_rotation.y)
			draw_rect(Rect2(-canto, -canto * 0.8, canto * 2, canto * 1.6), Color(0.32, 0.2, 0.14, 0.9))
			draw_set_transform(Vector2.ZERO)
	for erva: Node3D in vila.get_node("Ervas").get_children():
		if erva.visible:
			ponto(erva.global_position, Color("7fc05a"), 2.5)
	for planta: Node3D in vila.sertao.plantas:
		ponto(planta.global_position, Color("ffd76a"), 3.0)
	# Primeiro o que não sai do lugar, depois o que importa agora, para ficar por cima.
	for cidade: Dictionary in Cidades.LISTA:
		icone("consultorio", cidade.centro + vila.get_node("Consultorio").position)
		icone("poco", cidade.centro + vila.get_node("Poco").position, 13.0)
	for z: float in Cidades.PORTEIRAS:
		icone("porteira", Vector3(0, 0, z))
	for id: String in Lugares.LISTA:
		icone(id, Lugares.LISTA[id].centro, 19.0)
	for onde: Vector3 in Lugares.SAGRADOS.values():
		icone("fe", onde, 17.0)
	for id: String in Lugares.CAPITAL:
		icone(id, Lugares.CAPITAL[id].centro, 19.0)
	for alguem: Node3D in vila.jornada.gente.values():
		if alguem.has_node("Sinal") and alguem.get_node("Sinal").visible:
			letra(alguem.get_node("Sinal").get_meta("letra"), alguem.global_position, Letreiro.JORNADA, false)
	for i in Trem.ESTACOES.size():
		if Trem.funciona(i, Partida):
			icone("trem", Vector3(Trem.TRILHO, 0, Trem.ESTACOES[i].z), 19.0)
	icone("roca", vila.campo.roca.canteiros[1].global_position + Vector3(1.5, 0, 1.4), 15.0)
	for boi: Node3D in vila.campo.gado.bois:
		ponto(boi.global_position, Color("6b3f22"), 2.5)
	for item: Array in vila.politica.no_mapa() + vila.caminhos.no_mapa():
		icone(item[0], item[1], 21.0 if item[2] else 18.0, item[2])
	icone("capela", vila.get_node("Capela").global_position, 19.0)
	icone("loja", vila.get_node("Moradores/Nicolau").global_position, 15.0)
	for dono: Node3D in vila.comercio.donos.values():
		icone("loja", dono.global_position, 15.0)
	for rival: Node3D in vila.jogos.rivais.values():
		ponto(rival.global_position, Color("e3b23c"), 3.0)
	for rival: Node3D in vila.passatempos.rivais.values():
		icone("argola", rival.global_position, 14.0)
	for item: Array in vila.andancas.no_mapa():
		icone(item[0], item[1], 19.0)
	icone("bento", vila.get_node("PortaDoBento").global_position, 22.0, true)
	if vila.forro.ligado:
		icone("fogueira", vila.forro.salao.global_position, 19.0, true)
	for animal: Node3D in vila.montarias.todos():
		if animal != vila.jogador.cavalo:
			# Só o seu cavalo fica preso na borda. Os outros aparecem quando estão perto.
			icone(DE_MONTAR.get(animal.tipo, "cavalo"), animal.global_position, 15.0, animal == vila.cavalo)
	if vila.perigo.roda.mestre and vila.perigo.roda.mestre.visible:
		ponto(vila.perigo.roda.LUGAR, Color("e8963c"), 4.0)
	if Partida.tem_paciente():
		letra(Letreiro.inicial(vila.ficha.nome), vila.tonho.global_position, Letreiro.DOENTE, true)
	if vila.cultura.entrega:
		icone("entrega", vila.cultura.destino.global_position, 20.0, true)
	if vila.moradas.destino():
		icone("entrega", vila.moradas.destino().global_position, 20.0, true)
	# Quem já ouviu a lenda reconhece o ser de longe.
	for id: String in vila.folclore.seres:
		if "ouviu_" + id in Partida.marcas and vila.folclore.seres[id].pronto:
			ponto(vila.folclore.seres[id].global_position, Color("9fe8ff"), 4.0)
	for quem: String in vila.folclore.contadores:
		if vila.folclore.contadores[quem].visible and vila.folclore.tem_assunto(quem):
			ponto(vila.folclore.contadores[quem].global_position, Color("9fe8ff"), 2.5)
	for visita: Dictionary in vila.visitas:
		if not visita.caso.visitado:
			ponto(visita.porta.global_position, Color("ffe08a"), 3.5, true)
	if vila.cena.espera_na_rua():
		letra(vila.cena.letra(), vila.cena.palco.global_position, Letreiro.HISTORIA, true)
	elif vila.cena.convite:
		letra(vila.cena.convite.get_node("Sinal").get_meta("letra"), vila.cena.convite.global_position, Letreiro.HISTORIA, true)
	for item: Array in vila.borboleta.no_mapa():
		ponto(item[0], item[1], 4.5, true)
	for marca: Dictionary in vila.missoes.no_mapa():
		letra(marca.letra, marca.lugar, marca.cor, marca.prende)
	for alguem in vila.get_node("Gente").get_children():
		match alguem.papel:
			"soldado":
				ponto(alguem.global_position, Color("ff5040"), 4.0, true, true)
			"capanga", "valentao", "ladrao":
				ponto(alguem.global_position, Color("b03cff"), 4.0, true, true)
			"morador":
				if alguem.brigando or alguem.cobrando:
					ponto(alguem.global_position, Color("b03cff"), 4.0, true, true)
			"visita":  # quem vem dizer o que sente: vermelho é encrenca
				ponto(alguem.global_position, Color("ff8a70") if Partida.afinidade(alguem.quem) < 0 else Color("a8e67a"), 4.0, true, Partida.afinidade(alguem.quem) < 0)
			"devoto":
				ponto(alguem.global_position, Color.WHITE, 2.5)
	for bicho in vila.get_node("Bichos").get_children():
		if bicho.brigando:
			ponto(bicho.global_position, Color("ff9a2e"), 4.5, true, true)
	draw_arc(meio, RAIO, 0, TAU, 48, Color(0.15, 0.1, 0.07, 0.9), 3.0, true)
	var seta := PackedVector2Array([meio + Vector2(0, -8), meio + Vector2(5.5, 6), meio + Vector2(0, 3), meio + Vector2(-5.5, 6)])
	var giro: float = vila.jogador.braco.rotation.y - vila.jogador.boneco.rotation.y + PI
	for i in seta.size():
		seta[i] = (seta[i] - meio).rotated(giro) + meio
	draw_colored_polygon(seta, Color.WHITE)
