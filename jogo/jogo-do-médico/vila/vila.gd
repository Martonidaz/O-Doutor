extends Node3D
# A vila: descobre o que há perto do médico e o que a tecla E faz ali.

const GOLPES_NO_CONTROLE: Array[JoyButton] = [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_RIGHT]
const Convivio = preload("res://regras/convivio.gd")
const Pessoa = preload("res://vila/pessoa.tscn")
const TelaConsulta = preload("res://telas/consulta.tscn")
const ARQUIVO_DE_TEXTOS := "res://textos/vila.json"
const ARQUIVO_DA_CONSULTA := "res://textos/consulta.json"
const ARQUIVO_DAS_CONVERSAS := "res://textos/conversas.json"
const Doencas = preload("res://regras/doencas.gd")
const Casos = preload("res://regras/casos.gd")
const Quadro = preload("res://regras/quadro.gd")
const Cidades = preload("res://regras/cidades.gd")
const Vista = preload("res://regras/vista.gd")
const Historia = preload("res://regras/historia.gd")
const Plantas = preload("res://vila/plantas.gd")
const Fogueira = preload("res://vila/fogueira.gd")
const Tempo = preload("res://regras/tempo.gd")
const Aparencia = preload("res://vila/aparencia.gd")
const Letreiro = preload("res://vila/letreiro.gd")
const Guia = preload("res://regras/guia.gd")
const Bau = preload("res://vila/bau.gd")
const ALCANCE := 2.6  # metros: a que distância dá para conversar
const LONGE_DEMAIS := 7.0  # metros: quem se afasta mais que isto encerrou a conversa

var textos: Dictionary
var textos_da_consulta: Dictionary
var textos_dos_casos: Dictionary  # os outros tipos de atendimento
var conversas: Dictionary
var ficha: Dictionary  # o paciente de hoje
var conversando := false

var visitas: Array[Dictionary] = []  # cada uma: o caso, a ficha e a porta

@onready var jogador: CharacterBody3D = $Jogador
@onready var pacientes: Node3D = $Pacientes
@onready var tonho: Node3D = $Pacientes/Tonho
@onready var lugar_do_medico: Marker3D = $LugarDoMedico
@onready var camera_da_conversa: Camera3D = $CameraDaConversa
@onready var objetivo: Label = %Objetivo
@onready var noticias: Label = %Noticias
@onready var dica: Label = %Dica
@onready var controles: Label = %Controles
@onready var lugar_da_consulta: Control = %LugarDaConsulta
@onready var painel: Control = $Interface/Painel
@onready var casa: Node3D = $CasaDoBento
@onready var cortina: ColorRect = %Cortina
@onready var gestos: Node3D = $Gestos
@onready var perigo: Node3D = $Perigo
@onready var cavalo: Node3D = $Cavalo
@onready var ceu: Node3D = $Ceu
@onready var cena: Node3D = $Cena
@onready var forro: Node3D = $Forro
@onready var cultura: Node3D = $Cultura
@onready var tiroteio: Node3D = $Tiroteio
@onready var folclore: Node3D = $Folclore
@onready var moradas: Node3D = $Moradas
var sertao := preload("res://vila/sertao.gd").new()
var sustento := preload("res://vila/sustento.gd").new()
var asseio := preload("res://vila/asseio.gd").new()
var caderno := preload("res://vila/caderno.gd").new()
var comercio := preload("res://vila/comercio.gd").new()
var jogos := preload("res://vila/jogos.gd").new()
var festa := preload("res://vila/festa.gd").new()
var propriedade := preload("res://vila/propriedade.gd").new()  # casa, consultório, impostos, trocas e veículos
var campo := preload("res://vila/campo.gd").new()  # a roça, a pesca, a caça e o gado
var jornada := preload("res://vila/jornada.gd").new()
var montarias := preload("res://vila/montarias.gd").new()
var assombros := preload("res://vila/assombros.gd").new()
var trem := preload("res://vila/trem.gd").new()
var ritos := preload("res://vila/ritos.gd").new()
var borboleta := preload("res://vila/borboleta.gd").new()
var cantoria := preload("res://vila/cantoria.gd").new()  # quem toca e canta na rua, de vez em quando
var mapa_grande := preload("res://vila/mapa_grande.gd").new()
var ocio := preload("res://vila/ocio.gd").new()  # o que Bento faz quando fica parado
var missoes := preload("res://vila/missoes.gd").new()
var vida := preload("res://vila/vida.gd").new()
var prosa := preload("res://vila/prosa.gd").new()
var sentimentos := preload("res://vila/sentimentos.gd").new()
var joao := preload("res://vila/joao.gd").new()  # Seu João, o contador de histórias
var maleta := preload("res://vila/maleta.gd").new()  # soltar e pegar a maleta do doutor
var chapeu := preload("res://vila/chapeu.gd").new()  # tirar e pôr o chapéu
var dupla := preload("res://vila/dupla.gd").new()  # os dois protagonistas, e a troca de um para o outro
var relogio := preload("res://vila/relogio.gd").new()  # faz a hora andar e o dia virar
var passeio := preload("res://vila/passeio.gd").new()  # mostra a casa e o consultório
var politica := preload("res://vila/politica.gd").new()  # eleições, coronéis e o complô deles
var caminhos := preload("res://vila/caminhos.gd").new()  # bandido, santo, coronel e o resto, e com quem o doutor se casa
@onready var legenda: Label = %Legenda
var na_mao: RigidBody3D  # o objeto que o médico carrega
var ocupado := false  # no meio de um soco ou arremesso
var quer_bater := false
var lugares_do_atendimento := {}  # onde cada coisa fica na primeira vila
var interlocutor: Node3D  # com quem o médico está conversando
var frase_atual := 0  # muda a cada frase solta, para a anterior saber que acabou
var proseando: Node3D  # quem está falando com o médico no meio da rua
var bau := Bau.new()  # as roupas do Bento
var letra_do_doente: Node3D  # a inicial de quem espera no alpendre
var na_rua: Vector3  # onde o dia começa na cidade de hoje


func _ready() -> void:
	gestos.jogador = jogador
	$Mapa.montar(self)
	jogador.arredores = $Mapa.arredores
	add_child(sertao)
	add_child(caderno)
	add_child(sustento)
	add_child(missoes)
	add_child(asseio)
	caderno.comecar(self)
	sustento.comecar(self)
	sertao.comecar(self)
	add_child(campo)
	add_child(prosa)
	add_child(sentimentos)
	add_child(vida)
	vida.comecar(self)  # antes de vestir os moradores: a idade e o peso mudam o corpo
	prosa.comecar(self)
	Partida.afinidade_mudou.connect(avisar_afinidade)
	for no: Node3D in [pacientes, lugar_do_medico, camera_da_conversa]:
		lugares_do_atendimento[no] = no.position
	for bicho in $Bichos.get_children():
		bicho.medico = jogador
	# Quem dormiu em outra cidade acorda lá.
	var chegada: Vector3 = Cidades.LISTA[Partida.cidade].centro
	jogador.global_position += chegada
	na_rua = jogador.global_position
	cavalo.global_position += chegada
	%Minimapa.vila = self
	%Varal.vila = self
	jogador.atacou.connect(atacar)
	arrumar_prateleira()
	for erva: Node3D in $Ervas.get_children():
		erva.visible = not String(erva.name) in Partida.feito_hoje
		erva.mesh = Plantas.especie("erva", 0).corpo
		erva.material_override = $Mapa.caatinga.casca
		erva.position.y = 0.0
	textos = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO_DE_TEXTOS))
	textos_da_consulta = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO_DA_CONSULTA))
	textos_dos_casos = JSON.parse_string(FileAccess.get_file_as_string("res://textos/atendimentos.json"))
	textos.avisos.merge(campo.textos.avisos)
	controles.text = textos.controles
	conversas = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO_DAS_CONVERSAS))
	politica.mudar_as_vidas(textos)
	# Uns reagem ao que a vila acredita (fama), outros ao que você fez (honra).
	for morador in $Moradores.get_children():
		var pela_honra: bool = morador.name in ["Zefa", "Inacia", "Elias", "Celeste"]
		var humor := faixa(Partida.honra, -15, 15) if pela_honra else faixa(Partida.fama, 40, 60)
		Aparencia.vestir(morador, "Inácia, moça" if morador.name == "Inacia" and Partida.ano >= 1885 else String(morador.name), politica.veste_de(morador.name))
		morador.preparar(textos.nomes[morador.name], textos.moradores[morador.name], humor, jogador)
	noticias.text = "\n".join(Partida.noticias.map(contar))
	if Partida.cidades_abertas > Partida.cidades_vistas:
		Partida.cidades_vistas = Partida.cidades_abertas
		noticias.text += "\n" + textos.cidade_nova.format(Cidades.LISTA[Partida.cidades_abertas - 1])
	tonho.ficar_na_rua()
	$Pacientes/Filha.ficar_na_rua()
	moradas.comecar(self)
	adoecer_a_rua()
	sentimentos.comecar(self)
	add_child(joao)
	joao.comecar(self)
	preparar_visitas()
	cultura.comecar(self)
	for novo: Node3D in [comercio, jogos, festa, propriedade]:
		add_child(novo)
		novo.comecar(self)
	add_child(borboleta)
	borboleta.comecar(self)
	add_child(cantoria)
	cantoria.comecar(self)
	bau.comecar(self)
	forro.vila = self
	tiroteio.vila = self
	ceu.comecar(self)
	cena.comecar(self)  # antes do céu: a história pode mudar o ano
	andar_o_dia(true)
	pacientes.visible = Partida.tem_paciente()
	if not Partida.tem_paciente():
		objetivo.text = textos.depois
	if cena.espera_na_rua():
		noticias.text += "\n" + cena.cena.aviso
	mudar_de_cidade(Partida.cidade, false)
	noticias.text += festa.noticia()
	noticias.text += borboleta.noticia()
	noticias.text += propriedade.noticia()
	noticias.text += politica.noticia()
	noticias.text += caminhos.noticia()
	noticias.text += bau.noticia()  # depois da cena, que pode ter mudado o ano
	noticias.text += "".join(Partida.avisos.map(func(chave: String) -> String: return "\n" + aviso(chave)))
	campo.comecar(self)
	perigo.comecar(self)
	folclore.comecar(self)
	add_child(assombros)
	assombros.comecar(self)
	jornada.name = "Jornada"
	add_child(jornada)
	jornada.comecar(self)
	add_child(montarias)
	montarias.comecar(self)
	add_child(trem)
	trem.comecar(self)
	add_child(ritos)
	ritos.comecar(self)
	politica.name = "Politica"
	add_child(politica)
	politica.comecar(self)
	mapa_grande.vila = self
	mapa_grande.name = "MapaGrande"
	$Interface.add_child(mapa_grande)
	$Interface.move_child(mapa_grande, $Interface/Cortina.get_index())  # a cortina preta cobre até o mapa
	add_child(ocio)
	ocio.comecar(self)
	missoes.comecar(self)
	caminhos.name = "Caminhos"
	add_child(caminhos)
	caminhos.comecar(self)
	if Partida.atendidos_ontem > 0:
		# De manhã, quem discorda do que você fez ontem espera na sua porta.
		var insistente: Node3D = $Moradores/Celeste if Partida.vendas_ontem > 0 else $Moradores/Salustiano
		insistente.global_position = chegada + Vector3(1.6, 0, 10.2)
	dupla.name = "Dupla"
	add_child(dupla)
	dupla.comecar(self)
	maleta.name = "MaletaNoChao"
	add_child(maleta)
	maleta.comecar(self)
	chapeu.name = "ChapeuNaMao"
	add_child(chapeu)
	chapeu.comecar(self)
	asseio.comecar(self)  # por último: tudo o que nasce perto do médico nasce na rua
	if Partida.acordar_em != Vector3.INF:  # não dormiu: o dia nasceu com ele onde estava
		jogador.global_position = Partida.acordar_em
		Partida.acordar_em = Vector3.INF
	relogio.name = "Relogio"
	add_child(relogio)
	relogio.comecar(self)
	passeio.name = "Passeio"
	add_child(passeio)
	passeio.comecar(self)
	Som.tocar("sino", null, 1.0, -14.0)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if Partida.passeio_ligado and not passeio.MARCA in Partida.marcas and pode_passear():
		passeio.tocar()


# --- Como avançar ------------------------------------------------------------

# A frase do menu que diz o que fazer agora.
func proximo_passo() -> String:
	var frases: Dictionary = passeio.textos.passos
	var qual := Guia.passo(cena.espera_na_rua(), Partida.tem_paciente(), cena.convite != null, not missoes.diario().is_empty())
	var nome := ""
	match qual:
		"historia":
			nome = cena.quem_abre(cena.cena)
		"paciente":
			nome = ficha.nome
		"convite":
			nome = cena.quem_abre(cena.conversa)
	return frases[qual].format({"nome": nome, "letra": Letreiro.inicial(nome)})


# O passeio usa a câmera das conversas: não cabe no meio de uma briga, de uma fuga ou na casa dos outros.
func pode_passear() -> bool:
	return not conversando and jogador.cavalo == null and relogio.livre()


# Conta quando alguém passa a ver o médico de outro jeito. De noite ninguém lê: a vila recomeça.
func avisar_afinidade(quem: String, _antes: String, agora: String) -> void:
	if moradas.fichas.has(quem) or textos.nomes.has(quem):
		noticias.text = moradas.textos.mudou[agora].format({"nome": prosa.apelido(quem)})


# Um aviso é uma chave de textos/vila.json, uma mentira que apareceu ou o próprio texto.
func aviso(chave: String) -> String:
	if chave.begins_with("jurou:"):
		return sentimentos.textos.jurou.format({"nome": prosa.apelido(chave.get_slice(":", 1))})
	if chave.begins_with("jura:"):
		perigo.sina.vila = self  # as notícias saem antes de o perigo começar
		return perigo.sina.aviso(chave.get_slice(":", 1))
	if chave.begins_with("mentira:"):
		var quem := chave.get_slice(":", 1)
		var conhecido: bool = moradas.fichas.has(quem) or textos.nomes.has(quem)
		return textos.mentira_apareceu.format({"nome": prosa.apelido(quem) if conhecido else "Alguém"})
	var do_caminho: String = caminhos.aviso(chave)
	return do_caminho if do_caminho else textos.avisos.get(chave, chave)


# Quem está na cena que espera na rua não pode estar também no alpendre, nem o parente que o acompanha:
# a vez passa para o próximo da fila, e ele vem depois.
func passar_a_vez() -> void:
	if not cena.espera_na_rua():
		return
	var na_cena: Array = cena.atores.values().map(func(ator: Node3D) -> String: return ator.get_meta("pessoa", ""))
	var fora_da_cena := func(qual: int) -> bool:
		var nome: String = textos_da_consulta.pacientes[qual].nome
		return not Aparencia.chave(nome) in na_cena and not Aparencia.chave("parente de " + nome) in na_cena
	var i: int = Partida.fila.find_custom(fora_da_cena)
	if i < 0:  # a fila estava no fim: começa outra volta
		Partida.fila.append_array(Partida.embaralhar(Partida.fichas_da_vila()).filter(func(qual: int) -> bool: return not qual in Partida.fila))
		i = Partida.fila.find_custom(fora_da_cena)
	if i > 0:
		Partida.fila.push_front(Partida.fila.pop_at(i))


func receber_paciente() -> void:
	passar_a_vez()
	ficha = textos_da_consulta.pacientes[Partida.fila[0]]
	Aparencia.vestir(tonho, ficha.nome)
	if letra_do_doente:
		letra_do_doente.queue_free()
	letra_do_doente = Letreiro.criar(ficha.nome, Letreiro.DOENTE, true)
	letra_do_doente.name = "LetraDoDoente"
	pacientes.add_child(letra_do_doente)
	letra_do_doente.position = tonho.position + Vector3.UP * 2.25
	Aparencia.vestir($Pacientes/Filha, "parente de " + ficha.nome, roupa_de(ficha.veste_parente))
	objetivo.text = textos.objetivo.format({"nome": ficha.nome, "cidade": Cidades.LISTA[Partida.cidade].nome})
	var vez: Dictionary = Partida.atendimento()
	vez.quadro = quadro_da_vez(vez)
	$Encenacao.preparar(vez, tonho)
	Som.doentes = {ficha.nome: vez.quadro.get("voz", {})}
	var t: Dictionary = textos_dos_casos
	var qual: String = "volta" if vez.volta else vez.tipo
	if t.objetivo.has(qual):
		objetivo.text = Cidades.LISTA[Partida.cidade].nome + ". " + t.objetivo[qual].format({"nome": ficha.nome,
			"bicho": t.bichos.get(vez.get("bicho", ""), ""), "ferida": Casos.nome_de(vez.doenca) if vez.tipo == "ferida" else ""})


# O corpo adoece antes de a consulta começar: a doença é sorteada aqui, e a tela da consulta usa a mesma.
func quadro_da_vez(vez: Dictionary) -> Dictionary:
	if vez.tipo in ["bicho", "pedido"]:
		return {}
	var tabela: Dictionary = Casos.TIPOS[vez.tipo]
	if not vez.has("sorteado"):
		var dado := RandomNumberGenerator.new()
		dado.seed = hash([Partida.semente, Partida.dia, Partida.atendidos_hoje, ficha.id, "doença"])
		vez.sorteado = {"doenca": vez.doenca, "sinais": Doencas.sinais_de(vez.doenca, dado, tabela.sinais)} if vez.doenca != "" \
			else Doencas.sortear(dado, Partida.chove(), tabela.doencas, tabela.sinais)
	return Quadro.de(vez.sorteado.doenca, vez.sorteado.sinais, vez.fase, ficha.id)


# De manhã, cada um acorda como a doença o deixou.
func adoecer_a_rua() -> void:
	for id: String in Partida.prontuario:
		var boneco: Node3D = moradas.na_rua(id)
		if boneco:
			adoecer(boneco, id)


# Quem se tratou com o doutor anda pela vila melhorando, ou piorando, à vista de todos.
func adoecer(boneco: Node3D, id: String) -> void:
	var pendente := {}
	for caso in Partida.pendentes:
		if caso.paciente == id:
			pendente = caso
	var retorno := {}
	for volta in Partida.retornos:
		if volta.paciente == id:
			retorno = volta
	var quadro := Quadro.na_vila(Partida.prontuario.get(id, {}).get("casos", []), pendente, retorno, Partida.dia, id)
	if not quadro.is_empty() or boneco.feicoes.has("quadro"):
		boneco.adoecer(quadro)
	Som.doentes[ficha_de(id).get("nome", id)] = quadro.get("voz", {})


# A roupa escrita em consulta.json, com os nomes que o boneco usa.
static func roupa_de(veste: Dictionary) -> Dictionary:
	var roupa := {"cor_roupa": veste.roupa, "usa_saia": veste.saia}
	if veste.saia:
		roupa.cor_calca = veste.roupa
	return roupa


func ficha_de(id: String) -> Dictionary:
	for candidato: Dictionary in textos_da_consulta.pacientes:
		if candidato.id == id:
			return candidato
	return {}


# Cada notícia da manhã abre uma porta: dá para ir ver a pessoa.
func preparar_visitas() -> void:
	var portas := $Portas.get_children()
	for i in mini(Partida.noticias.size(), portas.size()):
		var quem := ficha_de(Partida.noticias[i].paciente)
		var casa_dele: Node3D = moradas.casa_de(quem.id)
		portas[i].global_position = casa_dele.to_global(Vector3(0, 2.6, 3.3))
		portas[i].text = (textos.casa if Partida.vivo(quem.id) else textos_dos_casos.luto.porta).format(quem)
		portas[i].show()
		visitas.append({"caso": Partida.noticias[i], "ficha": quem, "porta": portas[i], "casa": casa_dele})


# Tudo com que dá para mexer agora: onde está, o que a dica diz e o que E faz.
func alvos() -> Array[Dictionary]:
	if tiroteio.ligado:
		return tiroteio.alvos()
	if moradas.dentro:
		return moradas.alvos_de_dentro()
	if campo.pesca.estado != "":
		return campo.pesca.alvos()
	var lista: Array[Dictionary] = []
	if jogador.cavalo:
		return montarias.alvos()
	lista.append_array(montarias.alvos())
	lista.append_array(jornada.alvos())
	lista.append_array(trem.alvos())
	lista.append_array(ritos.alvos())
	lista.append_array(politica.alvos())
	lista.append_array(caminhos.alvos())
	lista.append_array(perigo.alvos_do_bolso())
	lista.append_array(dupla.alvos())
	lista.append_array(maleta.alvos())
	for alguem in $Gente.get_children():
		if not alguem.papel in ["passante", "visita"] and alguem.estado != "caido":
			if alguem.papel != "brigao" and alguem.estado != "rendido" and perigo.dica(alguem):  # dentro de casa quem responde é moradas.gd
				lista.append({"no": alguem, "dica": perigo.dica(alguem), "acao": perigo.abordar.bind(alguem),
					"alcance": 2.0 if alguem.papel == "bebado" else ALCANCE, "cede": 0.8 if alguem.papel == "bebado" and not alguem.brigando else 0.0})
		elif alguem.estado == "passear":
			var voz: String = alguem.minha_voz()
			lista.append({"no": alguem, "dica": textos.puxar_conversa, "alcance": 2.0, "cede": 0.8,
				"acao": conversar.bind(voz, alguem) if tem_conversa(voz) else prosear.bind(alguem, voz, alguem.frases)})
	for alguem: Node3D in get_tree().get_nodes_in_group("prosa"):
		if alguem.is_visible_in_tree():
			lista.append({"no": alguem, "dica": textos.falar.format({"nome": alguem.prosa}), "alcance": 2.0, "cede": 0.3,
				"acao": conversar.bind(alguem.prosa, alguem) if tem_conversa(alguem.prosa) else prosear.bind(alguem, alguem.prosa, textos.prosa[alguem.prosa])})
	lista.append_array(Rede.alvos())
	lista.append_array(cultura.alvos())
	lista.append_array(perigo.roda.alvos())
	lista.append_array(cantoria.alvos())
	lista.append_array(perigo.sina.alvos())
	lista.append_array(perigo.rixa.alvos())
	lista.append_array(folclore.alvos())
	lista.append_array(assombros.alvos())
	lista.append_array(missoes.alvos())
	lista.append_array(sertao.alvos())
	lista.append_array(sustento.alvos())
	lista.append_array(comercio.alvos())
	lista.append_array(jogos.alvos())
	lista.append_array(festa.alvos())
	lista.append_array(borboleta.alvos())
	lista.append_array(propriedade.alvos())
	lista.append_array(asseio.alvos())
	lista.append_array(campo.alvos())
	lista.append_array(vida.alvos())
	lista.append_array(joao.alvos())
	if cena.espera_na_rua():
		lista.append({"no": cena.palco, "dica": cena.cena.chamado, "acao": cena.tocar, "alcance": 3.4})
	if cena.convite:
		lista.append({"no": cena.convite, "dica": cena.conversa.dica, "acao": cena.conversar, "cede": -1.0})
	if forro.ligado and not "danca" in Partida.feito_hoje:
		lista.append({"no": forro.salao, "dica": textos.dancar, "acao": dancar, "alcance": 3.6, "cede": -6.0})  # dentro da roda se dança; fora dela se conversa
	for par: Node3D in forro.convidados:
		lista.append({"no": par, "dica": textos.chamar_para_dancar[par.prosa].dica, "acao": chamar_para_dancar.bind(par)})
	if na_mao == null:
		for solto in $Soltos.get_children():
			if solto is RigidBody3D and solto.has_method("leve") and solto.leve():
				lista.append({"no": solto, "dica": textos.pegar[solto.tipo], "acao": pegar.bind(solto), "alcance": 1.6, "cede": 0.6})
	if Partida.tem_paciente():
		lista.append({"no": tonho, "dica": textos.falar.format(ficha), "acao": abrir_consulta})
	for visita in visitas:
		if not visita.caso.visitado:
			lista.append({"no": visita.porta, "dica": textos.visitar.format(visita.ficha), "acao": visitar.bind(visita)})
	lista.append_array(moradas.alvos_da_rua())
	for bicho in $Bichos.get_children():
		if bicho.quer_carinho():
			lista.append(montarias.alvo_do_bicho(bicho))
	for erva: Node3D in $Ervas.get_children():
		if erva.visible:
			lista.append({"no": erva, "dica": textos.colher, "acao": colher.bind(erva)})
	for morador in $Moradores.get_children():
		var quem := String(morador.name)
		if quem == "Nicolau" and morador.visible:
			lista.append({"no": morador, "dica": textos.comprar, "acao": abrir_loja})
		elif quem in textos.tratos and Partida.promessa == "" and Partida.tem_paciente() and morador.visible:
			lista.append({"no": morador, "dica": textos.conversar.format({"nome": textos.nomes[quem]}), "acao": propor.bind(quem)})
		elif morador.visible and tem_conversa(quem):
			lista.append({"no": morador, "dica": textos.conversar.format({"nome": textos.nomes[quem]}), "acao": conversar.bind(quem)})
		elif morador.visible and folclore.tem_assunto(quem):
			lista.append({"no": morador, "dica": folclore.dica(quem), "acao": folclore.prosear.bind(quem)})
		elif morador.visible:  # o assunto de hoje acabou, mas ninguém fica mudo
			var frases: Array = joao.frases() if quem == "Joao" else textos.prosa[quem]
			lista.append({"no": morador, "dica": textos.falar.format({"nome": textos.nomes[quem]}),
				"acao": prosa.solta.bind(quem, frases.pick_random()) if prosa.tem_caminho(quem)
					else prosear.bind(morador, textos.nomes[quem], frases)})
	for i in $Mapa.cancelas.size():
		if Partida.cidades_abertas <= i + 1:
			lista.append({"no": $Mapa.cancelas[i], "dica": textos.porteira, "alcance": 4.5,
				"acao": pedir_passagem.bind(i + 1)})
	for lugar in $Mapa.arredores.get_children():
		var texto: Dictionary = textos.lugares[lugar.name]
		lista.append({"no": lugar, "dica": texto.dica, "alcance": 8.0, "cede": 6.0,
			"acao": func() -> void: noticias.text = texto["verde" if Partida.ano >= 1880 else "seca"]})
	lista.append({"no": $PortaDoBento, "dica": textos.entrar, "acao": entrar})
	lista.append({"no": casa.get_node("Saida"), "dica": textos.sair, "acao": sair})
	lista.append({"no": casa.get_node("Bancada"), "dica": textos.bancada, "acao": abrir_bancada})
	lista.append({"no": casa.get_node("CamaLugar"), "dica": textos.deitar, "acao": dormir})
	lista.append({"no": casa.get_node("Bau"), "dica": asseio.textos.vestir if Partida.de_pijama else bau.textos.abrir,
		"acao": asseio.vestir if Partida.de_pijama else bau.abrir})
	return lista


# O alvo mais próximo dentro do alcance, ou um dicionário vazio.
func alvo_perto() -> Dictionary:
	var melhor := {}
	var menor := INF
	for alvo in alvos():
		var metros := distancia(alvo.no)
		if metros > alvo.get("alcance", ALCANCE):
			continue
		# Um gato no caminho não rouba a conversa: bichos e objetos contam como se estivessem mais longe.
		metros += alvo.get("cede", 0.0)
		if metros < menor:
			menor = metros
			melhor = alvo
	return melhor


# Mede só no chão, porque a placa da porta fica no alto.
func distancia(alvo: Node3D) -> float:
	var ate_ele := alvo.global_position - jogador.global_position
	return Vector2(ate_ele.x, ate_ele.z).length()


# Trava o controle enquanto um gesto acontece e devolve no fim.
func agir(gesto: Callable) -> void:
	conversando = true
	jogador.ativo = false
	await gesto.call()
	jogador.ativo = true
	conversando = false


func pegar(solto: RigidBody3D) -> void:
	await agir(gestos.pegar.bind(solto))
	if not is_instance_valid(solto):
		return  # quebrou antes de chegar à mão
	na_mao = solto
	noticias.text = textos.na_mao


# O botão de atacar: arremessa o que está na mão ou, de mão vazia, dá um soco.
func atacar() -> void:
	if ocupado and not conversando:
		quer_bater = true  # o clique no meio de um golpe já pede o próximo: a sequência sai sem buraco
		return
	if conversando or jogador.nadando:
		return
	ocupado = true
	quer_bater = false
	var frente: Vector3 = jogador.boneco.global_basis.z.normalized()
	if na_mao:
		var solto := na_mao
		na_mao = null
		frente = -jogador.braco.global_basis.z
		frente.y = 0
		frente = frente.normalized()
		jogador.boneco.rotation.y = atan2(frente.x, frente.z)
		solto.acertou.connect(func(quem: Node) -> void: quem.apanhar(frente * 3.0), CONNECT_ONE_SHOT)
		await gestos.arremessar(solto, $Soltos, frente)
	else:
		await perigo.briga.golpear()
	ocupado = false
	if quer_bater and jogador.ativo:
		quer_bater = false
		atacar()


# Uma frase curta, sem painel. A pessoa para e fala; o médico ouve parado ou andando, como quiser.
# "preso" segura o médico: é para quando a frase é a resposta a um convite e algo vem depois dela.
func prosear(alguem: Node3D, quem: String, frases: Array, preso := false) -> void:
	if proseando == alguem:
		return  # ainda está falando
	largar_prosa()
	frase_atual += 1
	var minha := frase_atual
	proseando = alguem
	var anda := alguem is CharacterBody3D
	var pessoa: Node3D = alguem.boneco if anda else alguem
	if anda:
		alguem.estado = "conversa"
		alguem.calado = 20.0
		alguem.fala.hide()
	elif "atento" in alguem:
		alguem.atento = true
	var frase: String = Tempo.saudar(frases.pick_random(), ceu.hora)
	# A legenda dura o tempo da fala. Quem passa na rua não diz o nome.
	legenda.text = "\"%s\"" % frase if anda else textos.disse.format({"nome": quem.left(1).to_upper() + quem.substr(1), "frase": frase})
	var segundos := maxf(Som.falar(quem, frase), 1.6)
	if jogador.velocity.length() < 0.5:
		gestos.virar(jogador.boneco, alguem.global_position)
	# Quem dança ou toca responde sem parar o que está fazendo.
	if not pessoa.posando:
		gestos.virar(pessoa, jogador.global_position)
		gestos.falar(pessoa)
	if preso:
		await agir(gestos.esperar.bind(segundos))
	else:
		# Quem se afasta encerra a conversa: a voz não segue ninguém rua abaixo.
		while minha == frase_atual and segundos > 0 and is_instance_valid(alguem) and distancia(alguem) < LONGE_DEMAIS:
			await get_tree().process_frame
			if not is_inside_tree():
				return
			segundos -= get_process_delta_time()
	if minha == frase_atual:
		if is_instance_valid(alguem) and distancia(alguem) >= LONGE_DEMAIS:
			Som.calar()
		legenda.text = ""
		largar_prosa()


# Devolve a pessoa ao que ela fazia.
func largar_prosa() -> void:
	if is_instance_valid(proseando):
		var anda := proseando is CharacterBody3D
		gestos.calar(proseando.boneco if anda else proseando)
		if anda and proseando.estado == "conversa":
			proseando.estado = "passear"
		elif "atento" in proseando and proseando != interlocutor:
			proseando.atento = false
	proseando = null


func dancar() -> void:
	festejar()
	noticias.text = textos.dancou
	await agir(gestos.dancar.bind(forro.salao.global_position))


# Dançar só rende honra e fama uma vez por noite. Depois é só pela dança.
func festejar() -> void:
	if not "danca" in Partida.feito_hoje:
		Partida.feito_hoje.append("danca")
		Partida.aplicar({"dinheiro": 0, "honra": 1, "fama": 1})
		Partida.praticar("carisma", 2)


# Cada um aceita com a sua chance. Muito bêbado, ninguém aceita.
func chamar_para_dancar(par: Node3D) -> void:
	var convite: Dictionary = textos.chamar_para_dancar[par.prosa]
	if Partida.embriaguez > 0.5:
		await prosear(par, par.prosa, convite.bebado, true)
	elif Partida.dado.randf() >= float(convite.chance):
		await prosear(par, par.prosa, convite.recusa, true)
	else:
		await prosear(par, par.prosa, convite.aceita, true)
		festejar()
		jogador.collision_mask = 1  # na dança os dois ficam mais perto do que os corpos deixam
		await agir(gestos.dancar.bind(par.global_position, par))
		jogador.collision_mask = 5


# Arruma a vila para a hora de agora. Quando acaba o último doente, começa a noite.
func andar_o_dia(de_uma_vez := false) -> void:
	ceu.marcar(hora_de_agora(), tempo_de_hoje(), de_uma_vez)
	# Na seca a asa-branca vai embora. O povo sabe que choveu longe quando ela volta.
	for ave: Node3D in get_tree().get_nodes_in_group("asa_branca"):
		ave.visible = tempo_de_hoje() != "seca"
	cena.convidar()
	# Em noite de festa junina, o forró é no terreiro. Nas outras, de três em três dias, é na praça.
	if festa.e_agora():
		festa.armar()
	elif not Partida.tem_paciente() and Partida.dia % 3 == 1 and tempo_de_hoje() != "chuva":
		forro.comecar(Cidades.LISTA[Partida.cidade].centro + Vector3(0, 0, 3.5))
	if ritos.vila:
		ritos.reunir()
	vida.povoar()
	caminhos.arrumar()
	moradas.recolher()
	joao.arrumar()
	comercio.recolher()
	jogos.recolher()
	borboleta.recolher()


# O relógio anda sozinho (vila/relogio.gd). Um doente atendido ou uma casa visitada o adianta, e nunca o atrasa.
func hora_de_agora() -> float:
	if Partida.tem_paciente():
		return maxf(Partida.relogio, Tempo.hora_do_dia(Partida.atendidos_hoje, Partida.vagas))
	return maxf(Partida.relogio, Convivio.hora_do_serao(Partida.feito_hoje.count("serao")))


func tempo_de_hoje() -> String:
	if cena.espera_na_rua() and cena.cena.has("tempo"):
		return cena.cena.tempo
	return Tempo.tempo_do_dia(Partida.dia, Partida.ano)


# Uma fogueira: lenha, chama, brasas que sobem e uma luz que treme.
func fogueira(onde: Node3D, lugar: Vector3) -> void:
	var fogo := Fogueira.new()
	fogo.position = lugar
	onde.add_child(fogo)


# O cartão preto com o capítulo e o título.
func cartao(em_cima: String, embaixo: String, pequeno: String, segundos: float) -> void:
	%Aviso.text = em_cima
	%Explicacao.text = embaixo if pequeno == "" else embaixo + "\n\n" + pequeno
	%Encerramento.modulate.a = 0.0
	%Encerramento.show()
	var entra := create_tween()
	entra.tween_property(%Encerramento, "modulate:a", 1.0, 0.4)
	entra.tween_interval(segundos)
	entra.tween_property(%Encerramento, "modulate:a", 0.0, 0.4)
	await entra.finished
	%Encerramento.hide()


func tem_visita(casa_da_rua: Node3D) -> bool:
	return visitas.any(func(visita: Dictionary) -> bool:
		return visita.casa == casa_da_rua and not visita.caso.visitado)


func visitar(visita: Dictionary) -> void:
	Partida.visitar(visita.caso)
	visita.porta.hide()
	var folha: Node3D = visita.casa.get_node("%Porta")
	var pessoa := Pessoa.instantiate()
	await agir(func() -> void:
		await gestos.mexer_na_porta(folha, visita.casa.get_node("Frente").global_position, true)
		visita.casa.add_child(pessoa)
		pessoa.position = Vector3(0, 0, 2.3)
		if Partida.vivo(visita.ficha.id):
			Aparencia.vestir(pessoa, visita.ficha.nome)
			noticias.text = textos.visita.format(visita.ficha)
		else:
			Aparencia.vestir(pessoa, "parente de " + visita.ficha.nome, roupa_de(visita.ficha.veste_parente.merged({"roupa": "1c1a1c"}, true)))
			noticias.text = textos_dos_casos.luto.visita.format(visita.ficha)
		gestos.falar(pessoa)
		await gestos.esperar(2.5)
		gestos.calar(pessoa)
		pessoa.queue_free()
		await gestos.mexer_na_porta(folha, visita.casa.get_node("Frente").global_position, false))
	if visita.caso.desfecho == "milagre":
		explicar_milagre(visita.ficha)


# A família quer saber quem agradecer. A resposta certa é "não sei", e é a que ninguém quer.
func explicar_milagre(quem: Dictionary) -> void:
	abrir_painel()
	var frases: Dictionary = textos.milagre
	var opcoes: Array[Dictionary] = []
	for resposta: Dictionary in frases.respostas:
		opcoes.append({"texto": resposta.texto, "acao": func() -> void:
			Partida.aplicar({"dinheiro": int(resposta.dinheiro), "honra": int(resposta.honra), "fama": int(resposta.fama)})
			var fim: Array[Dictionary] = [{"texto": textos.painel_conversa.fechar, "acao": fechar_painel}]
			painel.mostrar(frases.titulo, resposta.fim, fim)})
	painel.mostrar(frases.titulo, frases.texto.format(quem), opcoes)


func colher(erva: Node3D) -> void:
	await agir(gestos.colher.bind(erva))  # amanhã ela está de volta, porque a cena recomeça
	Partida.colher(erva.name)
	noticias.text = textos.colheu


# Transforma um caso guardado pela Partida na frase que a vila conta.
func contar(caso: Dictionary) -> String:
	var quem := ficha_de(caso.paciente)
	var frases: Dictionary = textos_da_consulta.noticias
	var chave: String = "milagre" if caso.desfecho == "milagre" else caso.acao + "_" + caso.desfecho
	var bicho: String = textos_dos_casos.bichos.get(caso.get("bicho", ""), "").get_slice(" ", 1).capitalize()
	var modelo: String = textos_dos_casos.noticias.get(caso.get("tipo", ""), {}).get(chave, frases[chave])
	modelo = textos_dos_casos.noticias_da_doenca.get(caso.doenca, {}).get(chave, modelo)
	var frase: String = modelo.format(quem).format({"doenca": Casos.nome_de(caso.doenca), "Bicho": bicho})
	for a_mais: String in [textos_dos_casos.evoluiu.get(caso.get("evoluiu", ""), ""), textos_dos_casos.crueis.get(caso.get("remedio", ""), "")]:
		if a_mais != "":
			frase += " " + a_mais.format(quem)
	if caso.descoberto:
		var garrafa: String = caso.get("receita", "")
		frase += " " + (frases.descoberto_receita.replace("{receita}", garrafa) if garrafa else frases.descoberto)
	if caso.get("reacao", "") != "":
		frase += " " + textos.reacoes[caso.reacao].format(quem)
	return frase


# Troca um número por uma de três faixas, que é o que as pessoas percebem.
static func faixa(valor: int, limite_baixo: int, limite_alto: int) -> String:
	if valor <= limite_baixo:
		return "baixa"
	return "alta" if valor >= limite_alto else "media"


# O doente espera no consultório da cidade onde o médico está.
func mudar_de_cidade(nova: int, anunciar := true) -> void:
	Partida.cidade = nova
	var centro: Vector3 = Cidades.LISTA[nova].centro
	for no: Node3D in lugares_do_atendimento:
		no.position = lugares_do_atendimento[no] + centro
	$Encenacao.position = centro
	joao.arrumar()
	if Partida.tem_paciente():
		receber_paciente()
	if anunciar:
		noticias.text = textos.chegou_na_cidade % Cidades.LISTA[nova].nome
		perigo.policiar()


func _process(_delta: float) -> void:
	# O interior da casa só existe para quem está dentro: da rua, seria uma caixa atrás da cerca.
	var entre_paredes := jogador.global_position.x > 60
	casa.visible = (entre_paredes or passeio.mostra_a_casa()) and not moradas.dentro
	# A placa da casa aparece até por trás das paredes, para servir de rumo. Numa cena, atrapalharia.
	$PortaDoBento.visible = not entre_paredes and not conversando or passeio.mostra_a_placa()
	# A casa do Bento fica fora do mapa, longe para o lado. Lá dentro a cidade não muda.
	if not conversando and jogador.global_position.x < 60:
		var aqui := Cidades.onde_estou(jogador.global_position.z)
		if aqui != Partida.cidade:
			mudar_de_cidade(aqui)
	if letra_do_doente:
		letra_do_doente.visible = not conversando or passeio.mostra_a_letra()  # na consulta, taparia a cena
	var alvo := {} if conversando else alvo_perto()
	dica.visible = not alvo.is_empty() and not perigo.escolha.visible  # uma pergunta de cada vez
	if alvo:
		dica.text = alvo.dica


func _unhandled_input(evento: InputEvent) -> void:
	if conversando:
		return
	if evento.is_action_pressed("falar"):
		var alvo := alvo_perto()
		if alvo and not Rede.junta.barrado(alvo):
			alvo.acao.call()
	elif evento.is_action_pressed("arma"):
		perigo.briga.trocar_de_arma()
	elif evento.is_action_pressed("mapa") and not tiroteio.ligado:
		mapa_grande.abrir()
	elif evento is InputEventKey and evento.pressed and not evento.echo and evento.physical_keycode in [KEY_1, KEY_2, KEY_3]:
		perigo.briga.jogar_capoeira(evento.physical_keycode - KEY_1)  # com uma pergunta na tela, quem ouve é escolha.gd
	elif evento is InputEventJoypadButton and evento.pressed and evento.button_index in GOLPES_NO_CONTROLE:
		perigo.briga.jogar_capoeira(GOLPES_NO_CONTROLE.find(evento.button_index))
	elif evento.is_action_pressed("novo_dia"):
		dormir()


# Fechar a janela pelo X também guarda a partida.
func _notification(aviso: int) -> void:
	# No celular ninguém fecha a janela: o jogo vai para o fundo, e o Android pode encerrá-lo ali.
	if aviso in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED]:
		Partida.guardar()


func dormir() -> void:
	if tiroteio.ligado or perigo.encerrado:
		return
	if moradas.dentro:
		noticias.text = moradas.textos.dormir_nao
		return
	if Partida.tem_paciente():
		noticias.text = textos.ainda_nao
		return
	if Rede.junta.espera_os_outros():
		return
	await passar_a_noite(Partida.dormir)


# As cenas da noite vêm primeiro, e depois o dia vira: "virar" é dormir ou ver o sol nascer acordado.
func passar_a_noite(virar: Callable) -> void:
	if jogador.cavalo:
		jogador.apear()
	while cena.espera_a_noite():  # uma cena pode emendar na outra
		await cena.tocar()
		if perigo.encerrado:
			return  # caiu no meio do tiroteio: o perigo já cuida do resto
	borboleta.fim_do_dia()
	virar.call()
	adoecer_a_rua()
	Partida.guardar()
	get_tree().reload_current_scene()


# --- Casa, bancada, loja e conversas -----------------------------------------

func entrar() -> void:
	var folha: Node3D = $Casas/Casa7.get_node("%Porta")
	var de_dentro: Node3D = casa.get_node("PortaDeCasa")
	await agir(gestos.mexer_na_porta.bind(folha, $Casas/Casa7/Frente.global_position, true))
	jogador.caminhar_ate(folha.global_position)
	de_dentro.abertura = de_dentro.ABERTA
	await levar_para(casa.get_node("Entrada").global_position, 0.0)
	folha.abertura = 0.0
	de_dentro.mover(0.0)


func sair(de_pijama := false) -> void:
	if Partida.de_pijama and not de_pijama:
		asseio.perguntar_na_porta()
		return
	var folha: Node3D = $Casas/Casa7.get_node("%Porta")
	await agir(gestos.mexer_na_porta.bind(casa.get_node("PortaDeCasa"), casa.get_node("Entrada").global_position, true))
	folha.abertura = folha.ABERTA
	# PI / 2 é um quarto de volta: a câmera sai olhando para a rua. Noutra cidade, a porta é a do quarto de pouso.
	if Partida.cidade == 0:
		await levar_para(Vector3(3.6, 0, -16.5), PI / 2)
	else:
		await levar_para(na_rua, 0.0)
	casa.get_node("PortaDeCasa").abertura = 0.0
	folha.mover(0.0)


# "chegando" roda ainda no escuro, já com o médico no lugar novo: é a hora de montar ou apagar o que mudou.
func levar_para(lugar: Vector3, giro: float, chegando := Callable()) -> void:
	conversando = true
	jogador.ativo = false
	await escurecer(1.0)
	jogador.destino = Vector3.INF
	jogador.global_position = lugar
	jogador.velocity = Vector3.ZERO
	jogador.braco.rotation.y = giro
	jogador.boneco.rotation.y = giro + PI
	jogador.ativo = true
	conversando = false
	if chegando:
		chegando.call()
	await escurecer(0.0)


func abrir_painel() -> void:
	if proseando or legenda.text != "" and not legenda.text.begins_with("♪"):
		frase_atual += 1  # a frase que vinha pela rua dá lugar à conversa nova
		legenda.text = ""
		largar_prosa()
		Som.calar()
	conversando = true
	jogador.ativo = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func fechar_painel(cala := true) -> void:
	painel.hide()
	if cala:
		Som.calar()
	jogador.destino = Vector3.INF  # se ele ainda andava até a pessoa, para aqui
	gestos.soltar_camera()
	if interlocutor and "atento" in interlocutor:
		interlocutor.atento = false
	elif interlocutor is CharacterBody3D and interlocutor.estado == "conversa":
		interlocutor.estado = "passear"
	interlocutor = null
	conversando = false
	jogador.ativo = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func tem_conversa(quem: String) -> bool:
	return conversas.has(quem) and not Partida.proxima_conversa(quem, conversas[quem]).is_empty()


# "quem" é o nome em conversas.json. Os moradores a vila acha sozinha; quem passa ou trabalha na rua vem em "alguem".
func conversar(quem: String, alguem: Node3D = null) -> void:
	prosa.assunto(quem, alguem)


# A conversa acabou e você já pode andar. A última frase vem atrás, com voz e legenda.
func despedir_falando(pessoa: Node3D, quem: String, texto: String) -> void:
	painel.hide()  # a barra da paciência para aqui
	fechar_painel(false)
	legendar(pessoa, quem, texto)


func legendar(pessoa: Node3D, quem: String, texto: String) -> void:
	frase_atual += 1
	var minha := frase_atual
	legenda.text = texto
	var segundos := maxf(Som.falar(quem, texto), 1.5 + texto.length() / 16.0)
	if pessoa:
		gestos.falar(pessoa)
	await gestos.esperar(segundos)
	if is_instance_valid(pessoa) and minha == frase_atual:
		gestos.calar(pessoa)
	if minha == frase_atual:
		legenda.text = ""


# Quem anda sozinho leva o boneco dentro de um corpo que esbarra. Os outros são o próprio boneco.
func corpo_de(alguem: Node3D) -> Node3D:
	return alguem.boneco if alguem is CharacterBody3D else alguem


# Quem passa na rua não diz o nome.
func chamado(quem: String) -> String:
	if quem.begins_with("passante"):
		return textos.painel_conversa.mulher if "mulher" in quem else textos.painel_conversa.homem
	var nome: String = textos.nomes.get(quem, quem)
	return nome.left(1).to_upper() + nome.substr(1)


# Celeste pede um dia de verdade. Salustiano pede um dia de vendas.
# O argumento de cada um depende do que você fez ontem.
func propor(quem: String) -> void:
	abrir_painel()
	interlocutor = $Moradores.get_node(quem)
	interlocutor.atento = true
	gestos.aproximar(interlocutor)
	gestos.falar(interlocutor)
	var trato: Dictionary = textos.tratos[quem]
	var fala: String = argumento(quem)
	var opcoes: Array[Dictionary] = [
		{"texto": trato.aceitar, "acao": aceitar.bind(quem)},
		{"texto": prosa.textos.outra_coisa, "acao": prosa.solta.bind(quem, textos.prosa[quem][0])},
		{"texto": trato.recusar, "acao": fechar_painel, "sai": true}]
	for a_mais: Dictionary in perigo.rixa.opcao(interlocutor):
		opcoes.insert(opcoes.size() - 1, a_mais)
	painel.mostrar(textos.nomes[quem], fala + "\n\n" + trato.pedido, opcoes)
	dizer(quem, fala)


func argumento(quem: String) -> String:
	var falas: Dictionary = textos.tratos[quem].falas
	if Partida.atendidos_ontem == 0:
		return falas.primeiro
	var vendeu := Partida.vendas_ontem > 0
	return falas.vendeu if vendeu else falas.nao_vendeu


# A fama abre a porteira sozinha. Quem não quer esperar por ela pode tentar o guarda, uma vez por dia.
func pedir_passagem(qual: int) -> void:
	if Cidades.LISTA[qual].has("marca"):  # na capital só a carta passa
		noticias.text = jornada.textos.carta_falta
		return
	var frases: Dictionary = textos.painel_porteira
	var fechar: Array[Dictionary] = [{"texto": textos.painel_conversa.fechar, "acao": fechar_painel}]
	var pode: bool = qual == Partida.cidades_abertas and not "porteira" in Partida.feito_hoje
	var opcoes: Array[Dictionary] = []
	for no_grito: bool in [false, true]:
		opcoes.append({"ativa": pode, "texto": (frases.grito if no_grito else frases.conversa).format({"chance": Partida.chance_na_porteira(qual, no_grito)}),
			"acao": func() -> void:
				var abriu: bool = Partida.tentar_porteira(qual, no_grito)
				if abriu:
					$Mapa.atualizar_porteiras()
				painel.mostrar(frases.titulo, (frases.sim if abriu else frases.nao).format(Cidades.LISTA[qual]), fechar)})
	opcoes.append(fechar[0])
	abrir_painel()
	var fala: String = textos.porteira_fechada.format(Cidades.LISTA[qual])
	painel.mostrar(frases.titulo, fala + ("" if pode else "\n\n" + frases.amanha), opcoes)


func aceitar(quem: String) -> void:
	Partida.promessa = textos.tratos[quem].promessa
	despedir_falando(interlocutor, textos.nomes[quem], textos.tratos[quem].selado)


func dizer(quem: String, texto: String) -> void:
	Som.falar(textos.nomes.get(quem, quem), texto)


func abrir_bancada() -> void:
	abrir_painel()
	var frases: Dictionary = textos.painel_bancada
	var opcoes: Array[Dictionary] = []
	for receita: String in Partida.RECEITAS:
		if receita != "veneno":
			opcoes.append({"texto": frases[receita], "ativa": Partida.pode_preparar(receita), "acao": preparar.bind(receita)})
	var sabe := Partida.sabe_preparar("veneno")
	opcoes.append({"texto": frases.venenos if sabe else frases.falta_saber, "ativa": sabe, "acao": abrir_venenos})
	opcoes.append_array(caderno.opcoes_da_bancada())
	opcoes.append_array(propriedade.opcoes_da_bancada())
	if Partida.doente != "":
		opcoes.append({"texto": frases.tratar_de_si if Doencas.e_grave(Partida.doente) else frases.so_repouso,
			"ativa": Partida.pode_se_tratar(), "acao": func() -> void:
				Partida.tratar_de_si()
				Som.tocar("liquido")
				abrir_bancada()})
	opcoes.append({"texto": frases.fechar, "acao": fechar_painel, "sai": true})
	var texto: String = frases.texto.format(Partida.mala).format(
		{"dinheiro": Partida.dinheiro, "rende": Partida.rendimento()})
	painel.mostrar(frases.titulo, texto, opcoes)


# Numa tela à parte: com ele, a bancada não caberia no celular.
func abrir_venenos() -> void:
	var frases: Dictionary = textos.painel_bancada
	painel.mostrar(frases.titulo_veneno, frases.texto_veneno.format(Partida.mala).format({"dinheiro": Partida.dinheiro, "rende": Partida.rendimento()}), [
		{"texto": frases.veneno, "ativa": Partida.pode_preparar("veneno"), "acao": preparar.bind("veneno")},
		{"texto": frases.vender_veneno.format({"preco": Partida.VENENO_DE_RATO}), "ativa": Partida.com_maleta() and Partida.mala.venenos > 0, "acao": func() -> void:
			Partida.vender_veneno()
			Som.tocar("moeda")
			abrir_venenos()},
		{"texto": frases.voltar, "acao": abrir_bancada}] as Array[Dictionary])


# Primeiro a mistura na mão, depois o resultado na mala.
func preparar(receita: String) -> void:
	await misturar_na_mesa(Partida.RECEITAS[receita].ervas > 0)
	Partida.preparar(receita)
	arrumar_prateleira()
	abrir_bancada()


func misturar_na_mesa(com_erva: bool) -> void:
	painel.hide()
	jogador.global_position = casa.get_node("Bancada").global_position
	jogador.boneco.global_rotation.y = PI
	var na_mesa: Vector3 = casa.get_node("Tacho").global_position
	gestos.filmar(Transform3D(Basis.IDENTITY, na_mesa + Vector3(1.5, 0.75, 1.9)).looking_at(na_mesa + Vector3(-0.1, 0.25, 0.4)), 0.0)
	var garrafa: Node3D = $Encenacao/Tonico.duplicate()
	var folha := MeshInstance3D.new()
	folha.mesh = Plantas.especie("erva", 0).corpo  # e não $Ervas/Erva1, que sai de lá quando é colhida
	folha.material_override = $Mapa.caatinga.casca
	folha.scale = Vector3.ONE * 0.3
	gestos.add_child(garrafa)
	gestos.add_child(folha)
	await gestos.misturar(garrafa, folha, com_erva)
	garrafa.queue_free()
	folha.queue_free()


# A prateleira mostra o que há na mala: uma garrafa de vidro para cada preparo, até sete.
func arrumar_prateleira() -> void:
	var cheias: int = Partida.mala.garrafas + Partida.mala.especiais + Partida.mala.doses
	for receita in Partida.receitas:
		cheias += receita.garrafas
	for i in 7:
		casa.get_node("Vidro%d" % i).visible = i < cheias


func abrir_loja() -> void:
	abrir_painel()
	var frases: Dictionary = textos.painel_loja
	var opcoes: Array[Dictionary] = []
	for item: String in Partida.LOJA:
		if not folclore.a_venda(item):
			continue
		var preco := "%d moedas" % Partida.LOJA[item]
		if item in Partida.itens:
			preco = frases.comprado
		elif item in Partida.feito_hoje:
			preco = frases.hoje
		opcoes.append({"texto": "%s     (%s)" % [frases[item], preco], "ativa": Partida.pode_comprar(item),
			"acao": func() -> void:
				Partida.comprar(item)
				if item == "paleto":
					bau.usar("roupa", "linho")  # sai da banca vestido
				Som.tocar("moeda")
				abrir_loja()})
	var escondidas: Dictionary = perigo.briga.textos.arsenal_de_nicolau
	opcoes.append({"texto": escondidas.opcao, "acao": perigo.abrir_arsenal.bind(escondidas.titulo, escondidas.fala, abrir_loja)})
	if folclore.tem_assunto("Nicolau"):
		opcoes.append({"texto": folclore.convite_da_loja(), "acao": folclore.prosear.bind("Nicolau")})
	if tem_conversa("Nicolau"):
		opcoes.append({"texto": moradas.textos.opcoes.assunto, "acao": conversar.bind("Nicolau")})
	elif prosa.tem_caminho("Nicolau"):
		opcoes.append({"texto": prosa.textos.conversar.format({"nome": "Nicolau"}), "acao": prosa.solta.bind("Nicolau", textos.prosa.get("Nicolau", moradas.fichas.Nicolau.cafe).pick_random())})
	opcoes.append_array(perigo.rixa.opcao(moradas.dono if moradas.dentro else $Moradores/Nicolau))
	opcoes.append({"texto": frases.fechar, "acao": fechar_painel, "sai": true})
	painel.mostrar(frases.titulo, frases.texto.format({"dinheiro": Partida.dinheiro}), opcoes)


# --- Consulta ----------------------------------------------------------------

func pode_falar() -> bool:
	if conversando or not Partida.tem_paciente():
		return false
	return distancia(tonho) <= ALCANCE


func abrir_consulta() -> void:
	conversando = true
	jogador.ativo = false
	await escurecer(1.0)
	maleta.trazer_para(tonho)
	# Com a tela preta, põe cada um no seu lugar e troca de câmera.
	jogador.global_position = lugar_do_medico.global_position
	jogador.velocity = Vector3.ZERO
	jogador.boneco.rotation.y = lugar_do_medico.global_rotation.y
	camera_da_conversa.make_current()
	objetivo.hide()
	noticias.hide()
	controles.hide()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var tela := TelaConsulta.instantiate()
	tela.na_vila = true
	tela.encenar = encenar
	tela.gesto = $Encenacao.gesto.bind(jogador.boneco, tonho)
	tela.terminou.connect(fechar_consulta.bind(tela))
	lugar_da_consulta.add_child(tela)
	await escurecer(0.0)


# Quem é o paciente vem da tela, que sabe também o que o doutor vai dizer.
func encenar(acao: String, quem: Dictionary) -> void:
	var elenco: Array[Node3D] = [jogador.boneco, tonho, $Pacientes/Filha]
	await $Encenacao.encenar(acao, elenco, camera_da_conversa, quem)
	aliviar(acao)


# Depois do remédio: o curativo fica, a dor cede um pouco, e a cor ainda demora a voltar.
func aliviar(acao: String) -> void:
	var quadro: Dictionary = tonho.feicoes.get("quadro", {}).duplicate()
	if quadro.is_empty() or acao == "admitir":
		return
	quadro.curativo = acao == "operar"
	for campo: String in ["suor", "dor", "tremor", "lagrima"]:
		if quadro.has(campo):
			quadro[campo] *= 0.45
	if acao == "ouvir":  # quem foi ouvido se endireita
		quadro.curva = 0.0
		quadro.erase("mao")
	tonho.adoecer(quadro)


func fechar_consulta(tela: Control) -> void:
	await escurecer(1.0)
	tela.queue_free()
	if Partida.tem_paciente():
		receber_paciente()  # com a tela preta, o próximo toma o lugar no alpendre
	else:
		pacientes.hide()
		objetivo.text = textos.depois
	andar_o_dia()
	conversando = false
	jogador.get_node("BracoDaCamera/Camera").make_current()
	objetivo.show()
	noticias.show()
	controles.show()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	jogador.ativo = true
	await escurecer(0.0)


# Leva a cortina preta até a opacidade pedida: 1 cobre tudo, 0 some.
func escurecer(opacidade: float) -> void:
	var animacao := create_tween()
	animacao.tween_property(cortina, "modulate:a", opacidade, 0.3)
	await animacao.finished
