extends Node3D
# A pesca de vara: lançar, esperar a boia afundar, fisgar e puxar sem arrebentar a linha.
# Uma tecla só, em toques curtos, para dar igual no teclado e no celular.
# Que peixe vem e quanto a linha aguenta está em regras/pesca.gd.

const Pesca = preload("res://regras/pesca.gd")
const Plantas = preload("res://vila/plantas.gd")
const Aparencia = preload("res://vila/aparencia.gd")
const Pessoa = preload("res://vila/pessoa.tscn")
const Bicho = preload("res://vila/bicho.gd")
const Materiais = preload("res://vila/materiais.gd")

const BEIRA := Vector3(-39.2, 0, 1.4)  # onde Seu Libório passa o dia
const RASO := 0.35  # metros de água: com menos que isto a boia encalha
const FUNDO := 0.8  # com mais que isto o médico está dentro d'água, e não na beira
const SOLTA := 0.7  # metros por segundo: quem anda mais que isto largou a pesca

var campo: Node3D
var vila: Node3D
var textos: Dictionary
var pescador: Node3D
var estado := ""  # "", "esperando", "mordeu" ou "brigando"
var lugar := ""  # "acude", "rio" ou "mar"
var pego: Dictionary  # o que está no anzol
var linha: Dictionary
var falta := 0.0  # segundos até mudar de estado
var corre := false
var puxou := false
var tempo := 0.0
var dado := RandomNumberGenerator.new()
var vara := MeshInstance3D.new()
var fio := MeshInstance3D.new()
var boia := MeshInstance3D.new()
var barra := Control.new()


func comecar(dono: Node3D) -> void:
	campo = dono
	vila = dono.vila
	textos = dono.textos.pesca
	if get_tree().get_script() == null:
		dado.randomize()
	else:
		dado.seed = 1878  # nos testes, o mesmo peixe morde sempre
	pescador = Pessoa.instantiate()
	Aparencia.vestir(pescador, "Seu Libório")
	add_child(pescador)
	pescador.global_position = BEIRA
	pescador.rotation.y = -PI / 2  # olha para a água, a oeste
	pescador.ficar_na_rua("Seu Libório")
	montar_vara()
	var outra: MeshInstance3D = vara.duplicate()
	pescador.add_child(outra)
	outra.position = Vector3(0.45, 0.0, 0.3)
	outra.rotation = Vector3(0.12, 0, 0)
	outra.show()
	vila.get_node("Mapa").so_de_perto(pescador)
	barra.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	barra.draw.connect(desenhar_barra)
	barra.hide()
	vila.get_node("Interface").add_child(barra)
	vila.get_node("Interface").move_child(barra, 0)  # atrás dos painéis
	vila.jogador.atacou.connect(recolher.bind(""))


func montar_vara() -> void:
	var malha := SurfaceTool.new()
	malha.begin(Mesh.PRIMITIVE_TRIANGLES)
	Plantas.tubo(malha, [Vector3.ZERO, Vector3(0, 1.3, 0), Vector3(0, 2.4, 0.12)], [0.018, 0.012, 0.005], Color("a98a4a"))
	malha.generate_normals()
	vara.mesh = malha.commit()
	vara.material_override = Plantas.tinta(Color.WHITE, true)
	vara.hide()
	add_child(vara)
	var corda := BoxMesh.new()
	corda.size = Vector3(0.008, 0.008, 1.0)
	fio.mesh = corda
	fio.material_override = Materiais.pano(Color("e8e2d0"))
	fio.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fio.hide()
	add_child(fio)
	boia.mesh = Bicho.bola(0.07)
	boia.material_override = Materiais.pano(Color("c8402e"))
	boia.hide()
	add_child(boia)


# --- Onde há água ------------------------------------------------------------

static func qual_agua(z: float) -> String:
	return "acude" if z < 100.0 else "rio" if z < 480.0 else "mar"


# Um ponto de água funda o bastante na direção em que o médico olha, ou INF.
func agua_na_frente() -> Vector3:
	var jogador: CharacterBody3D = vila.jogador
	var arredores: Node3D = jogador.arredores
	if arredores.fundura(jogador.global_position) > FUNDO or jogador.nadando or jogador.cavalo:
		return Vector3.INF
	var frente: Vector3 = jogador.boneco.global_basis.z.normalized()
	for metros: float in [6.0, 5.0, 4.0, 3.0]:
		var ponto: Vector3 = jogador.global_position + frente * metros
		if arredores.fundura(ponto) > RASO:
			return Vector3(ponto.x, 0, ponto.z)
	return Vector3.INF


func alvos() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	if estado != "":
		var dica: String = {"esperando": textos.esperar, "mordeu": textos.fisgar, "brigando": textos.puxar}[estado]
		lista.append({"no": vila.jogador, "dica": dica, "acao": apertar, "cede": -10.0})
		return lista
	if pescador.visible and not Partida.campo.pesca.vara and not "recusou_vara" in Partida.feito_hoje:
		lista.append({"no": pescador, "dica": textos.vara, "acao": oferecer})
	if Partida.campo.pesca.vara and agua_na_frente() != Vector3.INF:
		lista.append({"no": vila.jogador, "dica": textos.lancar_isca if Partida.campo.pesca.iscas > 0 else textos.lancar, "acao": lancar, "cede": 1.8})
	return lista


# --- Lançar, fisgar e puxar --------------------------------------------------

func lancar() -> void:
	var ponto := agua_na_frente()
	if ponto == Vector3.INF:
		return
	lugar = qual_agua(ponto.z)
	if Pesca.estoque(lugar, Partida) <= 0:
		campo.avisar(textos.acabou[lugar])
		return
	var isca: bool = Partida.campo.pesca.iscas > 0
	Partida.campo.pesca.iscas -= int(isca)
	pego = Pesca.sortear(lugar, isca, dado)
	falta = Pesca.espera(isca, dado)
	estado = "esperando"
	var boneco: Node3D = vila.jogador.boneco
	boneco.posando = true
	for perna: String in ["PernaE", "PernaD"]:
		boneco.get_node("%" + perna).rotation.x = 0.0
	vara.reparent(boneco.get_node("%CotoveloE"), false)
	vara.position = Vector3(0, -0.3, 0.05)
	vara.rotation_degrees = Vector3(62, 0, 0)
	vara.show()
	vila.gestos.braco(boneco, "E", "estender", 0.35)
	boia.global_position = ponto + Vector3.UP * 0.05
	boia.show()
	fio.show()
	Som.tocar("liquido", boia, 1.5, -6.0)
	campo.avisar(textos.lancou)


# A mesma tecla faz a coisa certa de cada hora.
func apertar() -> void:
	match estado:
		"esperando":
			recolher(textos.cedo)
		"mordeu":
			estado = "brigando"
			linha = {"tensao": 0.0, "metros": Pesca.LONGE}
			falta = 1.2
			corre = false
			barra.show()
			Som.tocar("liquido", boia, 1.2)
			campo.avisar(textos.fisgou)
		"brigando":
			puxou = true


func recolher(texto: String) -> void:
	if estado == "":
		return
	estado = ""
	barra.hide()
	boia.hide()
	fio.hide()
	vara.hide()
	vara.reparent(self, false)
	var boneco: Node3D = vila.jogador.boneco
	if not vila.jogador.nadando:
		boneco.posando = false
		vila.gestos.braco(boneco, "E", "solto", 0.25)
	if texto:
		campo.avisar(texto)


func _process(delta: float) -> void:
	if vila == null:
		return
	pescador.visible = vila.moradas.quando() in ["manha", "tarde"]
	if estado == "":
		return
	var jogador: CharacterBody3D = vila.jogador
	if jogador.velocity.length() > SOLTA or jogador.nadando or jogador.cavalo or vila.conversando:
		recolher(textos.largou)
		return
	tempo += delta
	falta -= delta
	match estado:
		"esperando":
			boia.position.y = 0.05 + 0.02 * sin(tempo * 2.5)
			if falta <= 0:
				estado = "mordeu"
				falta = Pesca.janela(pego.forca)
				Som.tocar("liquido", null, 1.7)
				if Toque.get_node("Controles").ligado:
					Input.vibrate_handheld(120)
		"mordeu":
			boia.position.y = -0.06 + 0.05 * sin(tempo * 30.0)
			if falta <= 0:
				recolher(textos.tarde)
		"brigando":
			brigar(delta)
	esticar()


func brigar(delta: float) -> void:
	# Peixe forte corre mais vezes. Entre duas corridas, ele cansa.
	if falta <= 0:
		corre = not corre
		falta = dado.randf_range(0.8, 1.5) if corre else dado.randf_range(1.4, 2.6) / pego.forca
		if corre:
			Som.tocar("liquido", boia, 0.9, -4.0)
	var fim := Pesca.brigar(linha, pego.forca, corre, puxou, delta)
	puxou = false
	# A boia vem para perto junto com a linha, e balança para os lados durante a corrida.
	var jogador: CharacterBody3D = vila.jogador
	var frente: Vector3 = jogador.boneco.global_basis.z.normalized()
	var lado := frente.cross(Vector3.UP) * sin(tempo * (5.0 if corre else 1.5)) * (0.6 if corre else 0.2)
	boia.global_position = jogador.global_position + frente * clampf(linha.metros * 0.8, 1.2, 8.0) + lado
	barra.queue_redraw()
	match fim:
		"quebrou":
			Som.tocar("vidro", null, 1.8, -8.0)
			recolher(textos.quebrou)
		"escapou":
			recolher(textos.escapou)
		"pegou":
			pegar()


func pegar() -> void:
	recolher("")
	var veio := Pesca.levar(pego, lugar, Partida)
	Som.tocar("liquido", null, 0.7)
	if pego.peixe == Pesca.BOTA:
		campo.avisar(textos.bota)
		return
	campo.avisar(textos.pegou.format({"nome": textos.peixes[pego.peixe], "peso": por_extenso(pego.kg), "n": veio.postas})
		+ (textos.escamas.format({"n": veio.escamas}) if veio.escamas > 0 else "") + (textos.recorde if veio.recorde else ""))
	campo.anotar(Partida, "pescou")


static func por_extenso(kg: float) -> String:
	return "%d gramas" % roundi(kg * 1000) if kg < 1.0 else ("%.1f quilos" % kg).replace(".", ",")


# A linha é uma caixa fina de um metro: vai para o meio do caminho, vira e estica até caber.
func esticar() -> void:
	var ponta: Vector3 = vara.to_global(Vector3(0, 2.4, 0.12))
	var reta := boia.global_position - ponta
	fio.global_transform = Transform3D(Basis.looking_at(reta.normalized()).scaled_local(Vector3(1, 1, reta.length())), ponta + reta / 2)


# De cima para baixo: quanta linha falta e quanta força ela aguenta. Vermelho é pare.
func desenhar_barra() -> void:
	if estado != "brigando":
		return
	var todo := Rect2(-120, -150, 240, 14)
	barra.draw_rect(todo.grow(4), Color(0.1, 0.07, 0.05, 0.7))
	var cheio := todo
	cheio.size.x *= clampf(linha.tensao, 0.0, 1.0)
	barra.draw_rect(cheio, Color("7fc05a").lerp(Color("e0402f"), clampf(linha.tensao * 1.3, 0.0, 1.0)))
	var onde: float = todo.position.x + todo.size.x * clampf(1.0 - linha.metros / Pesca.ESCAPA, 0.0, 1.0)
	barra.draw_line(Vector2(todo.position.x, -166), Vector2(todo.end.x, -166), Color(1, 1, 1, 0.35), 2.0)
	barra.draw_circle(Vector2(onde, -166), 6.0, Color("e0593f") if corre else Color("8fd0e8"))
	if corre:
		var letra := ThemeDB.fallback_font
		barra.draw_string_outline(letra, Vector2(-170, -182), tr(textos.corre), HORIZONTAL_ALIGNMENT_CENTER, 340, 20, 6, Color(0.1, 0.07, 0.05))
		barra.draw_string(letra, Vector2(-170, -182), tr(textos.corre), HORIZONTAL_ALIGNMENT_CENTER, 340, 20, Color("ffd9a0"))


# --- Seu Libório -------------------------------------------------------------

func oferecer() -> void:
	vila.abrir_painel()
	vila.gestos.aproximar(pescador)
	vila.gestos.falar(pescador)
	Som.falar("Seu Libório", textos.vara_fala)
	var opcoes: Array[Dictionary] = [
		{"texto": textos.vara_moedas, "ativa": Partida.dinheiro >= Pesca.PRECO_DA_VARA, "acao": ganhar.bind(false)},
		{"texto": textos.vara_erva, "ativa": Partida.mala.ervas > 0, "acao": ganhar.bind(true)},
		{"texto": textos.vara_nao, "sai": true, "acao": func() -> void:
			Partida.feito_hoje.append("recusou_vara")  # hoje ele fala de outra coisa
			vila.fechar_painel()}]
	vila.painel.mostrar(textos.vara_titulo, textos.vara_fala, opcoes)


func ganhar(com_erva: bool) -> void:
	if com_erva:
		Partida.mala.ervas -= 1
		Partida.aplicar({"dinheiro": 0, "honra": 2, "fama": 1})
		Partida.aproximar("Seu Libório", 12)
	else:
		Partida.dinheiro -= Pesca.PRECO_DA_VARA
		Som.tocar("moeda")
	Partida.campo.pesca.vara = true
	Partida.campo.pesca.iscas += 3
	var texto: String = textos.vara_tratou if com_erva else textos.vara_paga
	Som.falar("Seu Libório", texto)
	campo.fim(textos.vara_titulo, texto, textos.fechar)
