extends SceneTree
# Monta a vila no Godot, como no jogo, e grava as formas para a versão do Unreal ler.
#   unreal/exportar.sh
# Saem dois arquivos em unreal/ODoutor/Content/Dados: mundo.bin, com os números das formas, e mundo.json,
# que diz o que é cada pedaço dele. As medidas ficam como no Godot: metros, com Y para cima.

const Aparencia = preload("res://vila/aparencia.gd")
const Pessoa = preload("res://vila/pessoa.tscn")
const Plantas = preload("res://vila/plantas.gd")
const Materiais = preload("res://vila/materiais.gd")
const Tempo = preload("res://regras/tempo.gd")
const Serras = preload("res://vila/serras.gd")
const Corpo = preload("res://vila/corpo.gd")
const Jeitos = preload("res://vila/jeitos.gd")
const Tracos = preload("res://vila/tracos.gd")
const PASSANTES := 9  # quem anda na rua, sorteado como no Godot. O nome do corpo é "passante 0", "passante 1"...
# As cabras e os bodes soltos na rua são só desta versão: no sertão elas andavam pela vila, e quem se cercava era a roça.
const CRIACAO: Array = [["cabra", "8a6a4a", Vector3(19.5, 0, 5.0), 2.4], ["cabra", "3a322c", Vector3(19.5, 0, 5.0), 2.4],
	["bode", "6a4a34", Vector3(-19.5, 0, -10.0), 2.4], ["cabra", "b09a7c", Vector3(-19.5, 0, -10.0), 2.4]]
const PASTA := "res://../../unreal/ODoutor/Content/Dados/"
const BYTES_POR_PONTO := 36  # posição (3 x 4), normal (3 x 4), cor (4 x 1) e lugar na textura (2 x 4)
# O que anda ou muda durante o jogo sai à parte, e não como cenário.
const NAO_E_CENARIO: Array[String] = ["Jogador", "Pacientes", "Moradores", "Gente", "Bichos", "Cavalo", "Encenacao", "Interface", "Gestos", "Ceu", "Chuva"]

var numeros := StreamPeerBuffer.new()
var malhas: Array[Dictionary] = []
var materiais: Array[Dictionary] = []
var das_malhas := {}  # o resumo de cada forma já gravada: duas iguais viram uma
var dos_materiais := {}
var texturas := {}
var triangulos := 0
var variam := {}  # o material e a sua cor na seca e depois da chuva
var copas: Array = []  # as que perdem a folha na seca
var acude: MeshInstance3D


const CACOETE := 14  # quantas poses guardam os 2,6 segundos do cacoete
# O doutor Bento: moreno, magro, trinta e poucos anos, paletó de viagem gasto e chapéu de feltro. Invenção desta versão.
const DOUTOR := {"altura": 1.76, "porte": 0.94, "ombros": 1.02, "corpo": "dele", "cor_pele": "a9744f", "cabelo": "curto",
	"cor_cabelo": "1b1411", "barba": "por_fazer", "olhos": "3a2618", "cor_roupa": "e6dcc6", "cor2": "4a4a52", "cor3": "5a2a22", "cor_calca": "3a3431",
	"usa_chapeu": true, "chapeu": "feltro", "cor_chapeu": "2a2320", "pe": "bota", "cor_pe": "2a1f18", "pecas": ["camisa", "colete", "gravata", "corrente"],
	"palpebra": 0.35, "cenho": 0.1, "andar": "firme"}

func _init() -> void:
	exportar()


func exportar() -> void:
	if DisplayServer.get_name() == "headless":  # sem janela, o Godot esquece onde fica cada planta das multidões
		push_error("Rode com janela, sem --headless. Veja unreal/exportar.sh")
		quit(1)
		return
	RenderingServer.render_loop_enabled = false  # nada precisa aparecer
	await process_frame  # espera Partida e Som nascerem
	var partida := root.get_node("Partida")
	partida.vida_ligada = false
	# A arte desta versão é própria. As texturas e as plantas entram antes de a vila nascer, e as construções, depois.
	var arte: String = get_script().resource_path.get_base_dir() + "/arte/"
	Plantas.detalhe = 2
	Corpo.Rosto.detalhe = 2
	Serras.detalhe = 3
	Corpo.Malha.detalhe = 2
	Corpo.proporcao = 0.8  # a cabeça do tamanho que tem numa pessoa de verdade
	load(arte + "texturas.gd").preparar()
	change_scene_to_file("res://vila/vila.tscn")
	await scene_changed
	var vila := current_scene
	for i in 30:
		await process_frame
	var mundo := {
		"pecas": [], "multidoes": [], "corpos": [], "luzes": [], "letreiros": [],
		"materiais": materiais, "malhas": malhas, "pessoas": {},
	}
	load(arte + "construcoes.gd").vestir(vila)
	estacoes(vila)
	vila.casa.show()  # o interior da casa do Bento some para quem está na rua
	for filho in vila.get_children():
		if filho is Node3D and not String(filho.name) in NAO_E_CENARIO:
			cenario(filho, mundo)
	var onde := {}
	lugares(vila, onde)
	mundo.bichos = bichos(vila, onde, load(arte + "bichos.gd"))
	await pessoas(vila, mundo.pessoas)
	await gravar_texturas()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PASTA))
	var bin := FileAccess.open(PASTA + "mundo.bin", FileAccess.WRITE)
	bin.store_buffer(numeros.data_array)
	bin.close()
	gravar("mundo.json", mundo)
	gravar("lugares.json", onde)
	print("%d peças, %d multidões, %d formas, %d materiais, %d corpos, %d luzes, %d letreiros, %d pessoas, %d mil triângulos diferentes, %.1f MB" % [
		mundo.pecas.size(), mundo.multidoes.size(), malhas.size(), materiais.size(), mundo.corpos.size(), mundo.luzes.size(),
		mundo.letreiros.size(), mundo.pessoas.size(), triangulos / 1000, numeros.get_size() / 1048576.0])
	quit()


func gravar(nome: String, tudo: Dictionary) -> void:
	var json := FileAccess.open(PASTA + nome, FileAccess.WRITE)
	json.store_string(JSON.stringify(tudo, "", false))
	json.close()


func cenario(raiz: Node, mundo: Dictionary) -> void:
	var todos := [raiz]
	todos.append_array(raiz.find_children("*", "Node3D", true, false))
	for no: Node3D in todos:
		if no is CollisionShape3D:
			if not no.disabled and no.get_parent() is StaticBody3D and no.get_parent().collision_layer & 1:
				corpo(no, mundo.corpos)
		elif not no.is_visible_in_tree():
			continue
		elif no is MultiMeshInstance3D and no.multimesh and no.multimesh.mesh:
			multidao(no, mundo.multidoes)
		elif no is MeshInstance3D and no.mesh:
			mundo.pecas.append({"m": malha(no.mesh), "t": medidas(no.global_transform), "c": cobertura(no),
				"s": int(no.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF), "ate": snappedf(no.visibility_range_end, 0.1),
				"muda": "agua" if no == acude else ""})
		elif no is OmniLight3D:
			mundo.luzes.append({"t": medidas(no.global_transform), "cor": cor(no.light_color), "forca": no.light_energy, "alcance": no.omni_range})
		elif no is Label3D and no.text != "":
			mundo.letreiros.append({"t": medidas(no.global_transform), "texto": no.text, "cor": cor(no.modulate),
				"altura": no.font_size * no.pixel_size, "vira": no.billboard != BaseMaterial3D.BILLBOARD_DISABLED})


# --- Formas -----------------------------------------------------------------

# O número da forma. Cada superfície dela tem um material e um trecho do arquivo de números.
func malha(qual: Mesh) -> int:
	if das_malhas.has(qual):
		return das_malhas[qual]
	var superficies := []
	for i in qual.get_surface_count():
		var partes := qual.surface_get_arrays(i)
		if partes.is_empty() or partes[Mesh.ARRAY_VERTEX] == null:
			push_warning("forma vazia: %s" % qual)
			continue
		superficies.append(superficie(partes, material(qual.surface_get_material(i))))
	var resumo := hash(superficies)
	if das_malhas.has(resumo):
		das_malhas[qual] = das_malhas[resumo]
		return das_malhas[qual]
	das_malhas[qual] = malhas.size()
	das_malhas[resumo] = malhas.size()
	malhas.append({"s": superficies})
	return das_malhas[qual]


var das_superficies := {}


func superficie(partes: Array, tinta: int) -> Dictionary:
	var pontos: PackedVector3Array = partes[Mesh.ARRAY_VERTEX]
	var normais: PackedVector3Array = partes[Mesh.ARRAY_NORMAL]
	var cores: PackedColorArray = partes[Mesh.ARRAY_COLOR] if partes[Mesh.ARRAY_COLOR] else PackedColorArray()
	var uvs: PackedVector2Array = partes[Mesh.ARRAY_TEX_UV] if partes[Mesh.ARRAY_TEX_UV] else PackedVector2Array()
	var indices: PackedInt32Array = partes[Mesh.ARRAY_INDEX] if partes[Mesh.ARRAY_INDEX] else PackedInt32Array(range(pontos.size()))
	var resumo := "%d %d %d %d" % [hash(pontos.to_byte_array()), hash(normais.to_byte_array()), hash(cores.to_byte_array()), hash(indices.to_byte_array())]
	if not das_superficies.has(resumo):
		das_superficies[resumo] = {"p": numeros.get_position(), "n": pontos.size(), "i": numeros.get_position() + pontos.size() * BYTES_POR_PONTO, "k": indices.size()}
		for i in pontos.size():
			vetor(pontos[i])
			vetor(normais[i] if i < normais.size() else Vector3.UP)
			numeros.put_u32((cores[i] if i < cores.size() else Color.WHITE).to_abgr32())
			var uv := uvs[i] if i < uvs.size() else Vector2.ZERO
			numeros.put_float(uv.x)
			numeros.put_float(uv.y)
		for i in indices:
			numeros.put_u32(i)
		triangulos += indices.size() / 3
	return das_superficies[resumo].merged({"t": tinta})


func vetor(v: Vector3) -> void:
	numeros.put_float(v.x)
	numeros.put_float(v.y)
	numeros.put_float(v.z)


# Capim, pedras e estrelas: uma forma repetida muitas vezes. Cada cópia são 12 números.
func multidao(no: MultiMeshInstance3D, lista: Array) -> void:
	var qual := no.multimesh
	var quantas := qual.instance_count if qual.visible_instance_count < 0 else qual.visible_instance_count
	if quantas == 0:
		return
	var onde := numeros.get_position()
	for i in quantas:
		for n in medidas(no.global_transform * qual.get_instance_transform(i)):
			numeros.put_float(n)
	lista.append({"m": malha(qual.mesh), "c": cobertura(no), "muda": "copa" if no in copas else "", "p": onde, "n": quantas, "ate": snappedf(no.visibility_range_end, 0.1),
		"s": int(no.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)})


# --- Seca e verde --------------------------------------------------------------

# A vila sai como está no primeiro dia. Aqui se pergunta ao Godot de que cor cada tinta fica no pior da seca e no melhor da
# chuva. Vai a proporção, porque a arte desta versão escureceu algumas tintas, e isso continua valendo.
func estacoes(vila: Node3D) -> void:
	var caatinga: Node3D = vila.get_node("Mapa").caatinga
	var serras: Node3D = vila.get_node("Mapa").serras
	var tintas: Array = [caatinga.folha_que_cai, caatinga.folha_que_fica, caatinga.casca, serras.arbustos, serras.mata,
		Materiais.planta(Color("b59a55")), Materiais.areia()]
	var agora := tintas.map(func(tinta: BaseMaterial3D) -> Color: return tinta.albedo_color)
	var verde: float = Tempo.TEMPOS[vila.ceu.tempo].verde
	var nas_pontas := []
	for quanto: float in [verde, 0.0, 1.0]:
		caatinga.verdejar(quanto)
		serras.verdejar(quanto)
		nas_pontas.append(tintas.map(func(tinta: BaseMaterial3D) -> Color: return tinta.albedo_color))
	caatinga.verdejar(verde)
	serras.verdejar(verde)
	for i in tintas.size():
		tintas[i].albedo_color = agora[i]
		variam[tintas[i]] = [agora[i] * proporcao(nas_pontas[1][i], nas_pontas[0][i]), agora[i] * proporcao(nas_pontas[2][i], nas_pontas[0][i])]
	copas = caatinga.copas
	acude = vila.get_node("Mapa").arredores.agua


func proporcao(de: Color, para: Color) -> Color:
	return Color(de.r / para.r, de.g / para.g, de.b / para.b)


# --- Materiais ----------------------------------------------------------------

# O material que cobre a forma inteira, ou -1 se cada superfície usa o seu.
func cobertura(no: GeometryInstance3D) -> int:
	if no.material_override:
		return material(no.material_override)
	if no is MeshInstance3D and no.get_surface_override_material_count() > 0 and no.get_surface_override_material(0):
		return material(no.get_surface_override_material(0))
	return -1


func material(qual: Material) -> int:
	var chave: Variant = qual if qual else "nenhum"
	if dos_materiais.has(chave):
		return dos_materiais[chave]
	var ficha := {"cor": [1, 1, 1, 1], "aspereza": 1.0}
	if qual is BaseMaterial3D:
		ficha.cor = cor(qual.albedo_color)
		ficha.aspereza = snappedf(qual.roughness, 0.01)
		if variam.has(qual):
			ficha.seca = cor(variam[qual][0])
			ficha.verde = cor(variam[qual][1])
		if qual.metallic > 0:
			ficha.metal = snappedf(qual.metallic, 0.01)
		if qual.vertex_color_use_as_albedo:
			ficha.pintada = 1  # a cor está em cada ponto da forma
			if not qual.vertex_color_is_srgb:
				push_warning("tinta com a cor em outra conta: %s" % qual)
		if qual.emission_enabled:
			ficha.brilho = cor(qual.emission)
			ficha.forca = qual.emission_energy_multiplier
		if qual.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
			ficha.sem_luz = 1
		if qual.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			ficha.transparente = 1
		if qual.cull_mode == BaseMaterial3D.CULL_DISABLED:
			ficha.dois_lados = 1
		if qual.albedo_texture and qual.uv1_triplanar:
			ficha.textura = textura(qual.albedo_texture)
			ficha.escala = [qual.uv1_scale.x, qual.uv1_scale.y, qual.uv1_scale.z]
			ficha.no_mundo = int(qual.uv1_world_triplanar)
			if qual.normal_enabled and qual.normal_texture:
				ficha.relevo = textura(qual.normal_texture)
				ficha.altura = snappedf(qual.normal_scale, 0.01)
	elif qual:
		ficha.outro = qual.resource_path.get_file() if qual.resource_path else qual.get_class()
	var resumo := str(ficha)
	if not dos_materiais.has(resumo):
		dos_materiais[resumo] = materiais.size()
		materiais.append(ficha)
	dos_materiais[chave] = dos_materiais[resumo]
	return dos_materiais[chave]


func textura(qual: Texture2D) -> String:
	if not texturas.has(qual):
		texturas[qual] = "textura_%d" % texturas.size()
	return texturas[qual]


func gravar_texturas() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PASTA + "texturas"))
	for qual: Texture2D in texturas:
		var imagem := qual.get_image()
		while imagem == null:  # o ruído é calculado em outra linha de execução
			await process_frame
			imagem = qual.get_image()
		if imagem.has_mipmaps():
			imagem.clear_mipmaps()
		imagem.save_png(PASTA + "texturas/%s.png" % texturas[qual])


# --- Paredes, pessoas e lugares -------------------------------------------------

func corpo(no: CollisionShape3D, lista: Array) -> void:
	var forma := no.shape
	var ficha := {"t": medidas(no.global_transform)}
	if forma is BoxShape3D:
		ficha.caixa = [forma.size.x, forma.size.y, forma.size.z]
	elif forma is CylinderShape3D or forma is CapsuleShape3D:
		ficha.cilindro = [forma.radius, forma.height]
	elif forma is SphereShape3D:
		ficha.bola = forma.radius
	elif forma is WorldBoundaryShape3D:
		ficha.plano = 1
	else:
		push_warning("parede que não sei exportar: %s em %s" % [forma, no.get_path()])
		return
	lista.append(ficha)


# Cada pessoa é uma árvore: a mão presa ao braço, o braço preso ao tronco. Quem anima gira as juntas.
func pessoas(vila: Node3D, lista: Dictionary) -> void:
	var nomes: Array = Aparencia.ler().pessoas.keys()
	for nome: String in nomes:
		var boneco: Node3D = Pessoa.instantiate()
		vila.add_child(boneco)
		Aparencia.vestir(boneco, nome)
		await process_frame
		await process_frame
		lista[nome] = gente(boneco)
		boneco.free()
	for i in PASSANTES:
		var boneco: Node3D = Pessoa.instantiate()
		vila.add_child(boneco)
		Aparencia.por(boneco, Aparencia.sortear(i, 1))
		await process_frame
		await process_frame
		lista["passante %d" % i] = gente(boneco)
		boneco.free()
	# O doutor desta versão também é gente: no Godot ele é o boneco simples, que o guarda-roupa veste.
	var doutor: Node3D = Pessoa.instantiate()
	vila.add_child(doutor)
	var ficha := DOUTOR.duplicate()
	ficha.tracos = Tracos.de_nome("Doutor", ficha)
	Aparencia.por(doutor, ficha)
	doutor.tem_maleta = true
	await process_frame
	await process_frame
	lista["Doutor"] = gente(doutor)
	doutor.free()


# O corpo e o que ele faz sozinho: os números do andar, onde as mãos descansam e o cacoete, este gravado em poses.
# Uma pose são 14 giros: ombro (3) e cotovelo de cada lado, pescoço (3) e tronco (3). A primeira é a de descanso.
func gente(boneco: Node3D) -> Dictionary:
	var ficha := arvore(boneco)
	var t: Dictionary = boneco.feicoes.tracos
	ficha.passo = boneco.jeito
	ficha.ocupado = int(ocupado(boneco))
	ficha.de_quanto = t.de_quanto
	ficha.torto = t.torto
	ficha.postura = boneco.postura
	ficha.ficha = var_to_bytes(Corpo.ficha(boneco)).hex_encode()  # para o Unreal esculpir esta pessoa de novo, quando ela adoecer
	ficha.poses = [pose(boneco, {}, 0.0)]
	for i in CACOETE:
		var vez := 2.6 * i / (CACOETE - 1)
		ficha.poses.append(pose(boneco, Jeitos.cacoete(boneco, t.cacoete, vez, 1.0), 1.0))
	return ficha


# A mão direita com maleta ou bengala não descansa nem coça a cabeça.
func ocupado(boneco: Node3D) -> bool:
	return boneco.tem_maleta or boneco.feicoes.get("bengala", false)


func pose(boneco: Node3D, gesto: Dictionary, quanto: float) -> Array:
	var numeros := []
	for i in 2:
		var espelho := 1.0 if i == 0 else -1.0
		var ombro := Vector3(0, 0, float(boneco.jeito.get("abertos", 0.105)))
		var dobra := -0.12
		if i == 1 and ocupado(boneco):
			dobra = 0.0
		elif gesto.has(i) and gesto[i]:
			ombro = gesto[i][0]
			dobra = gesto[i][1]
		elif boneco.descanso[i]:
			ombro = boneco.descanso[i][0]
			dobra = boneco.descanso[i][1]
		numeros.append_array([ombro.x, ombro.y * espelho, ombro.z * espelho, dobra])
	for parte: String in ["cabeca", "tronco"]:
		var giro: Vector3 = gesto.get(parte, Vector3.ZERO) * quanto
		numeros.append_array([giro.x, giro.y, giro.z])
	return numeros


func arvore(boneco: Node3D) -> Dictionary:
	var juntas := []
	var numero := {boneco: -1}
	for no: Node3D in boneco.find_children("*", "Node3D", true, false):
		if not numero.has(no.get_parent()) or no is CollisionObject3D or no is Camera3D or no is SpringArm3D or not no.visible:
			continue
		numero[no] = juntas.size()
		var junta := {"nome": String(no.name), "pai": numero[no.get_parent()], "t": medidas(no.transform)}
		if no is MeshInstance3D and no.mesh:
			junta.m = malha(no.mesh)
			junta.c = cobertura(no)
		juntas.append(junta)
	return {"juntas": juntas, "tamanho": [boneco.scale.x, boneco.scale.y, boneco.scale.z]}


# Cada bicho da rua: quem é e por onde anda vai para lugares.json, e o corpo, para mundo.json.
func bichos(vila: Node3D, onde: Dictionary, arte: GDScript) -> Dictionary:
	var corpos := {}
	onde.bichos = []
	var lista: Array = vila.get_node("Bichos").get_children().map(func(b: Node3D) -> Array:
		return [String(b.name), b.tipo, b.cor, b.centro, b.cercado, b.global_position])
	for i in CRIACAO.size():
		var c: Array = CRIACAO[i]
		lista.append(["criacao_%d" % i, c[0], Color(c[1]), c[2], c[3], c[2] + Vector3(1.0 * (i % 2), 0, 1.0 - i % 3)])
	for b: Array in lista:
		var corpo: Node3D = arte.fazer(b[1], b[2])
		vila.add_child(corpo)
		if corpo.get_child_count() == 0:
			corpo.free()  # as feras vêm com a etapa das lutas
			continue
		corpos[b[0]] = arvore(corpo).juntas
		onde.bichos.append({"nome": b[0], "tipo": b[1], "centro": [b[3].x, b[3].y, b[3].z], "cercado": b[4], "onde": [b[5].x, 0.0, b[5].z]})
		corpo.free()
	# Os pontos por onde se passeia, e quem passeia.
	onde.caminhos = vila.perigo.caminhos(0).map(func(p: Vector3) -> Array: return [p.x, p.y, p.z])
	onde.passantes = range(PASSANTES).map(func(i: int) -> Dictionary:
		return {"nome": "passante %d" % i, "voz": "passante %s %d" % ["mulher" if Aparencia.sortear(i, 1).get("usa_saia", false) else "homem", i % 3 + 1]})
	return corpos


func lugares(vila: Node3D, onde: Dictionary) -> void:
	onde.doutor = medidas(vila.jogador.global_transform)
	onde.doente = medidas(vila.tonho.global_transform)
	onde.parente = medidas(vila.get_node("Pacientes/Filha").global_transform)
	onde.medico = medidas(vila.lugar_do_medico.global_transform)
	onde.camera = medidas(vila.camera_da_conversa.global_transform)
	onde.casa_do_bento = medidas(vila.casa.global_transform)
	onde.porta_do_bento = medidas(vila.get_node("PortaDoBento").global_transform)
	onde.poco = medidas(vila.get_node("Poco").global_transform)
	onde.moradores = {}
	for morador: Node3D in vila.get_node("Moradores").get_children():
		onde.moradores[String(morador.name)] = medidas(morador.global_transform)
	# As casas vão na ordem do jogo: o número de cada uma é a posição nesta lista.
	onde.casas = vila.get_node("Casas").get_children().map(func(casa: Node3D) -> Array: return medidas(casa.get_node("Frente").global_transform))
	for par: Array in [["entrada", "Entrada"], ["saida", "Saida"], ["bancada", "Bancada"], ["cama", "CamaLugar"]]:
		onde[par[0]] = medidas(vila.casa.get_node(par[1]).global_transform)
	onde.na_rua = medidas(Transform3D(Basis.IDENTITY, Vector3(3.6, 0, -16.5)))  # onde se sai da casa do Bento
	onde.ervas = vila.get_node("Ervas").get_children().map(func(erva: Node3D) -> Array: return medidas(erva.global_transform))


func medidas(t: Transform3D) -> Array:
	var lista := []
	for v: Vector3 in [t.basis.x, t.basis.y, t.basis.z, t.origin]:
		for n in [v.x, v.y, v.z]:
			lista.append(snappedf(n, 0.0001))
	return lista


func cor(c: Color) -> Array:
	return [snappedf(c.r, 0.001), snappedf(c.g, 0.001), snappedf(c.b, 0.001), snappedf(c.a, 0.001)]
