extends Node3D
# A caça miúda: pegadas que levam a um preá, um mocó ou uma cutia, e a arapuca que trabalha de noite.
# Ele come e levanta a cabeça. Quem anda na hora errada fica sem almoço. As contas estão em regras/caca.gd.

const Caca = preload("res://regras/caca.gd")
const Despojos = preload("res://regras/despojos.gd")
const Movimento = preload("res://regras/movimento.gd")
const Plantas = preload("res://vila/plantas.gd")
const Boi = preload("res://vila/boi.gd")

const COMENDO := Vector2(2.2, 4.2)  # segundos: o menor e o maior
const ATENTO := Vector2(1.1, 2.0)
const VE_O_AVISO := 13.0

var campo: Node3D
var vila: Node3D
var textos: Dictionary
var rastros: Array[Dictionary] = []  # cada um: o de regras/caca.gd e mais "marca", "corpo", "cabeca", "estado", "falta"
var arapuca: Node3D
var dado := RandomNumberGenerator.new()


func comecar(dono: Node3D) -> void:
	campo = dono
	vila = dono.vila
	textos = dono.textos.caca
	dado.seed = Partida.dia
	if not Caca.fechado(Partida):
		for rastro in Caca.rastros_de(Partida.dia):
			montar_rastro(rastro)
	if Partida.campo.caca.arapuca:
		montar_arapuca()


func montar_rastro(rastro: Dictionary) -> void:
	var rumo := Caca.direcao(rastro, Partida.dia)
	if rumo == Vector3.ZERO:
		return
	var marca := MeshInstance3D.new()
	marca.position = rastro.onde
	marca.mesh = pegadas(rumo)
	marca.material_override = Plantas.tinta(Color.WHITE, true)
	marca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marca.visibility_range_end = 45.0
	add_child(marca)
	var regra: Dictionary = Caca.BICHOS[rastro.bicho]
	var corpo := MeshInstance3D.new()
	corpo.mesh = tronco(Color(regra.cor))
	corpo.material_override = marca.material_override
	corpo.scale = Vector3.ONE * regra.tamanho
	corpo.position = rastro.onde + rumo * Caca.COMPRIMENTO
	corpo.rotation.y = dado.randf() * TAU
	corpo.visibility_range_end = 60.0
	add_child(corpo)
	var cabeca := MeshInstance3D.new()
	cabeca.mesh = focinho(Color(regra.cor))
	cabeca.material_override = marca.material_override
	cabeca.position = Vector3(0, 0.17, 0.17)
	cabeca.visibility_range_end = 60.0
	corpo.add_child(cabeca)
	rastro.merge({"marca": marca, "corpo": corpo, "cabeca": cabeca, "estado": "comendo", "falta": 3.0, "olhado": false})
	rastros.append(rastro)


# Quatro dedos na frente e três atrás: é o pé de todos os três, que são da mesma família.
func pegadas(rumo: Vector3) -> ArrayMesh:
	var malha := SurfaceTool.new()
	malha.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lado := rumo.cross(Vector3.UP)
	var escuro := Color("4a3220")
	for i in Caca.PEGADAS:
		var passo := rumo * (i * (Caca.COMPRIMENTO - 3.0) / Caca.PEGADAS) + lado * (0.22 if i % 2 else -0.22) + lado * sin(i * 1.7) * 0.4 + Vector3.UP * 0.03
		for dedo in 4 if i % 2 == 0 else 3:
			var fora := (rumo + lado * (dedo - 1.5) * 0.45).normalized()
			var de := passo + fora * 0.05
			Plantas.quadro(malha, [de - fora.cross(Vector3.UP) * 0.02, de + fora.cross(Vector3.UP) * 0.02, de + fora * 0.12, de + fora * 0.12], [escuro, escuro, escuro, escuro])
		Plantas.quadro(malha, [passo - lado * 0.05, passo - rumo * 0.06, passo + lado * 0.05, passo + rumo * 0.05], [escuro, escuro, escuro, escuro])
	malha.generate_normals()
	return malha.commit()


func tronco(cor: Color) -> ArrayMesh:
	var malha := SurfaceTool.new()
	malha.begin(Mesh.PRIMITIVE_TRIANGLES)
	Boi.fuso(malha, [Vector3(0, 0.13, -0.2), Vector3(0, 0.15, -0.14), Vector3(0, 0.15, 0.0), Vector3(0, 0.14, 0.12), Vector3(0, 0.15, 0.19)],
		[Vector2(0.03, 0.03), Vector2(0.095, 0.1), Vector2(0.105, 0.115), Vector2(0.08, 0.09), Vector2(0.03, 0.03)], cor)
	for x: float in [-0.055, 0.055]:
		for z: float in [-0.12, 0.11]:
			Boi.fuso(malha, [Vector3(x, 0.1, z), Vector3(x, 0.03, z), Vector3(x, 0.0, z + 0.03)], [Vector2(0.03, 0.035), Vector2(0.014, 0.014), Vector2(0.014, 0.03)], cor.darkened(0.35))
	malha.generate_normals()
	return malha.commit()


func focinho(cor: Color) -> ArrayMesh:
	var malha := SurfaceTool.new()
	malha.begin(Mesh.PRIMITIVE_TRIANGLES)
	Boi.fuso(malha, [Vector3(0, 0, -0.04), Vector3(0, 0.02, 0.03), Vector3(0, 0.01, 0.1), Vector3(0, -0.01, 0.15)],
		[Vector2(0.05, 0.055), Vector2(0.06, 0.062), Vector2(0.042, 0.045), Vector2(0.014, 0.014)], cor.lightened(0.06))
	for x: float in [-0.042, 0.042]:
		Boi.fuso(malha, [Vector3(x, 0.06, 0.0), Vector3(x * 1.3, 0.095, -0.005)], [Vector2(0.02, 0.012), Vector2(0.012, 0.006)], cor.darkened(0.3))
		Boi.fuso(malha, [Vector3(x * 1.12, 0.03, 0.065), Vector3(x * 1.3, 0.03, 0.068)], [Vector2(0.01, 0.01), Vector2(0.002, 0.002)], Color.BLACK)
	malha.generate_normals()
	return malha.commit()


# Varas cruzadas em pirâmide, com uma beirada levantada por um graveto.
func montar_arapuca() -> void:
	var guardada: Dictionary = Partida.campo.caca.arapuca
	arapuca = MeshInstance3D.new()
	var malha := SurfaceTool.new()
	malha.begin(Mesh.PRIMITIVE_TRIANGLES)
	for andar in 7:
		var meio := 0.34 - 0.045 * andar
		var alto := 0.03 + 0.045 * andar
		for lado: float in [-1.0, 1.0]:
			Plantas.tubo(malha, [Vector3(-meio - 0.05, alto, meio * lado), Vector3(meio + 0.05, alto, meio * lado)], [0.014, 0.014], Color("9a7a4e"))
			Plantas.tubo(malha, [Vector3(meio * lado, alto + 0.02, -meio - 0.05), Vector3(meio * lado, alto + 0.02, meio + 0.05)], [0.014, 0.014], Color("84643e"))
	malha.generate_normals()
	arapuca.mesh = malha.commit()
	arapuca.material_override = Plantas.tinta(Color.WHITE, true)
	arapuca.position = guardada.onde + Vector3(0.9, 0, 0.6)
	arapuca.rotation.x = -0.35 if guardada.dia == Partida.dia else 0.0
	arapuca.position.y = 0.12 if guardada.dia == Partida.dia else 0.0
	arapuca.visibility_range_end = 60.0
	add_child(arapuca)


# --- O bicho -----------------------------------------------------------------

func _process(delta: float) -> void:
	if vila == null or vila.conversando:
		return
	var jogador: CharacterBody3D = vila.jogador
	for rastro in rastros:
		var corpo: Node3D = rastro.corpo
		var reta: Vector3 = corpo.global_position - jogador.global_position
		reta.y = 0
		if rastro.estado == "ido" or reta.length() > 60.0:
			continue
		if rastro.estado == "fugindo":
			fugir(rastro, delta)
			continue
		var atento: bool = rastro.estado == "atento"
		rastro.cabeca.rotation.x = lerp_angle(rastro.cabeca.rotation.x, -0.45 if atento else 0.75, Movimento.suavizar(9.0, delta))
		rastro.falta -= delta
		if rastro.falta <= 0:
			rastro.estado = "comendo" if atento else "atento"
			var pausa := COMENDO if atento else ATENTO
			rastro.falta = dado.randf_range(pausa.x, pausa.y)
			if reta.length() < VE_O_AVISO:
				campo.avisar(textos.comendo if atento else textos.atento)
			continue
		# Os primeiros três décimos são de graça: ninguém para no mesmo instante em que ele olha.
		var ja_viu: bool = atento and rastro.falta < ATENTO.x - 0.3
		if Caca.assusta(reta.length(), jogador.velocity.length() * (2.0 if jogador.cavalo else 1.0), ja_viu, rastro.bicho, Partida.nivel("animais")):
			assustar(rastro, reta.normalized())


func assustar(rastro: Dictionary, rumo: Vector3) -> void:
	rastro.estado = "fugindo"
	rastro.falta = 2.5
	rastro.rumo = rumo if rumo != Vector3.ZERO else Vector3.RIGHT
	Som.tocar("folhas", rastro.corpo, 1.5)
	campo.avisar(textos.fugiu.format(textos.bichos[rastro.bicho]))
	Partida.feito_hoje.append(rastro.id)


func fugir(rastro: Dictionary, delta: float) -> void:
	var corpo: Node3D = rastro.corpo
	rastro.falta -= delta
	corpo.position += rastro.rumo * Caca.BICHOS[rastro.bicho].correr * delta
	corpo.position.y = 0.12 * absf(sin(rastro.falta * 14.0))
	corpo.rotation.y = lerp_angle(corpo.rotation.y, Movimento.giro_para(rastro.rumo), Movimento.suavizar(14.0, delta))
	if rastro.falta <= 0:
		sumir(rastro)


func sumir(rastro: Dictionary) -> void:
	rastro.estado = "ido"
	rastro.corpo.hide()
	rastro.marca.hide()


# --- O que dá para fazer -----------------------------------------------------

func alvos() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	if arapuca:
		lista.append({"no": arapuca, "dica": textos.arapuca, "acao": olhar_arapuca, "alcance": 1.8})
	for rastro in rastros:
		if rastro.estado in ["ido", "fugindo"]:
			continue
		var nomes: Dictionary = textos.bichos[rastro.bicho]
		if not rastro.olhado:
			lista.append({"no": rastro.marca, "dica": textos.rastro, "acao": examinar.bind(rastro), "alcance": 2.2, "cede": 0.4})
		lista.append({"no": rastro.corpo, "dica": textos.agarrar.format(nomes), "acao": agarrar.bind(rastro), "alcance": Caca.MAO})
		if Partida.arma == "garrucha" and Partida.chumbo > 0:
			lista.append({"no": rastro.corpo, "dica": textos.atirar.format(nomes), "acao": atirar.bind(rastro), "alcance": Caca.TIRO, "cede": 3.0})
	return lista


func examinar(rastro: Dictionary) -> void:
	vila.abrir_painel()
	var sabe: bool = Partida.nivel("animais") >= 2 or Partida.campo.caca.dias.size() > 0
	var opcoes: Array[Dictionary] = [{"texto": textos.seguir, "sai": true, "acao": func() -> void:
		rastro.olhado = true
		vila.fechar_painel()}]
	if Partida.campo.caca.arapuca:
		opcoes.append({"texto": textos.ja_armou, "ativa": false, "acao": vila.fechar_painel})
	else:
		opcoes.append({"texto": textos.armar.format({"n": Caca.chance_da_arapuca(Partida.nivel("animais"))}), "acao": armar.bind(rastro)})
	vila.painel.mostrar(textos.titulo, (textos.texto if sabe else textos.sem_saber).format(textos.bichos[rastro.bicho]), opcoes)


func armar(rastro: Dictionary) -> void:
	vila.fechar_painel()
	if Caca.armar(rastro, Partida):
		rastro.olhado = true
		montar_arapuca()
		Som.tocar("folhas", arapuca)
		campo.avisar(textos.armou)


func agarrar(rastro: Dictionary) -> void:
	rastro.estado = "pego"
	Partida.feito_hoje.append(rastro.id)
	await vila.agir(func() -> void:
		await vila.gestos.virar(vila.jogador.boneco, rastro.corpo.global_position, 0.1)
		vila.jogador.boneco.posando = true
		vila.gestos.braco(vila.jogador.boneco, "E", "estender", 0.15)
		vila.gestos.braco(vila.jogador.boneco, "D", "estender", 0.15)
		await vila.gestos.abaixar(1.0, 0.2)
		Som.tocar("folhas", rastro.corpo)
		vila.gestos.braco(vila.jogador.boneco, "E", "solto", 0.3)
		vila.gestos.braco(vila.jogador.boneco, "D", "solto", 0.3)
		await vila.gestos.abaixar(0.0, 0.3)
		vila.jogador.boneco.posando = false)
	sumir(rastro)
	decidir(rastro)


# A 4 metros é quase certo. Cada metro a mais tira 7 pontos.
static func chance_do_tiro(metros: float) -> int:
	return clampi(95 - roundi(maxf(0.0, metros - 4.0) * 7.0), 20, 95)


func atirar(rastro: Dictionary) -> void:
	Partida.chumbo -= 1
	Som.tocar("tiro")
	vila.gestos.virar(vila.jogador.boneco, rastro.corpo.global_position, 0.1)
	if Partida.corpo.randf() * 100 >= chance_do_tiro(vila.distancia(rastro.corpo)):
		assustar(rastro, (rastro.corpo.global_position - vila.jogador.global_position).normalized())
		campo.avisar(textos.errou)
		return
	Partida.feito_hoje.append(rastro.id)
	sumir(rastro)
	guardar(rastro.bicho, false)


# Está na mão. A fêmea com cria faz a escolha pesar.
func decidir(caca: Dictionary) -> void:
	vila.abrir_painel()
	var nomes: Dictionary = textos.bichos[caca.bicho]
	var texto: String = textos.pegou.format(nomes) + ("\n\n" + textos.cria.format(nomes) if caca.cria else "")
	var opcoes: Array[Dictionary] = [
		{"texto": textos.levar.format({"n": Despojos.DEIXA[caca.bicho].caca}), "acao": func() -> void:
			vila.fechar_painel()
			guardar(caca.bicho, caca.cria)},
		{"texto": textos.soltar, "sai": true, "acao": func() -> void:
			vila.fechar_painel()
			Caca.soltar(caca.cria, Partida)
			campo.avisar(textos.soltou_cria if caca.cria else textos.soltou)}]
	vila.painel.mostrar(nomes.um.left(1).to_upper() + nomes.um.substr(1), texto, opcoes)


func guardar(bicho: String, cria: bool) -> void:
	var demais := Caca.levar(bicho, Partida)
	if cria:
		Partida.aplicar({"dinheiro": 0, "honra": -3, "fama": 0})
	campo.avisar((textos.levou_cria if cria else textos.levou) + (textos.demais if demais else ""))
	campo.anotar(Partida, "cacou")
	if demais:
		fechar()


# O Caipora assobia, e os rastros de hoje somem.
func fechar() -> void:
	Som.tocar("assobio")
	for rastro in rastros:
		sumir(rastro)


func olhar_arapuca() -> void:
	var guardada: Dictionary = Partida.campo.caca.arapuca
	if guardada.dia == Partida.dia:
		campo.avisar(textos.espera)
		return
	Partida.campo.caca.arapuca = {}
	arapuca.queue_free()
	arapuca = null
	if guardada.pegou:
		decidir(guardada)
	else:
		campo.avisar(textos.vazia)
