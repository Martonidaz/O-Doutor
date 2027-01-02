extends Control
# O menu inicial: a capa de um cordel, com as escolhas penduradas no varal.

const VILA := "res://vila/vila.tscn"
const ABERTURA := "res://abertura/abertura.tscn"

const LETRA_DO_TITULO := 108
const LARGURA_DO_TITULO := 640.0

var lugar_novo := 1  # onde a partida nova vai ser guardada

@onready var opcoes: PanelContainer = %Opcoes
@onready var partidas: PanelContainer = %Partidas


func _ready() -> void:
	get_tree().paused = false
	caber_o_titulo()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Som.musica("menu")
	Som.fundo("ambiente_dia", -10.0)
	acertar_o_continuar()
	%Continuar.pressed.connect(abrir_partidas.bind(false))
	%Novo.pressed.connect(novo_jogo)
	partidas.continuou.connect(continuar)
	partidas.comecou.connect(perguntar_quem)
	%Quem.escolheu.connect(comecar)
	%Quem.fechou.connect(func() -> void:
		%Coluna.show()
		%Novo.grab_focus())
	partidas.fechou.connect(func() -> void:
		%Coluna.show()
		acertar_o_continuar()  # a última pode ter sido apagada ali
		(%Continuar if %Continuar.visible else %Novo).grab_focus())
	%AbrirOpcoes.pressed.connect(func() -> void:
		%Coluna.hide()
		opcoes.abrir())
	opcoes.fechou.connect(func() -> void:
		%Coluna.show()
		%AbrirOpcoes.grab_focus())
	%AbrirJunto.pressed.connect(func() -> void:
		%Coluna.hide()
		%Junto.abrir())
	%Junto.fechou.connect(func() -> void:
		%Coluna.show()
		acertar_o_continuar()
		%AbrirJunto.grab_focus())
	%Junto.vai_escolher.connect(func() -> void:
		%Junto.hide()
		abrir_partidas(false))
	%Sair.pressed.connect(get_tree().quit)
	%Sair.visible = OS.get_name() not in ["iOS", "Web"]  # no iPhone e no navegador, o jogo não se fecha sozinho
	%AbrirJunto.visible = OS.get_name() != "Web"  # o navegador não abre a ligação direta entre aparelhos
	%Barbante.draw.connect(desenhar_barbante)
	%Atualizar.pressed.connect(tocar_em_atualizar)
	Atualizador.mudou.connect(mostrar_atualizacao)
	mostrar_atualizacao()
	if Preferencias.valores.atualizar:
		Atualizador.procurar()
	(%Continuar if %Continuar.visible else %Novo).grab_focus()
	if Rede.ao_lado.entrar():  # o segundo jogador deste computador já abre na porta da sala
		%Coluna.hide()
		%Junto.abrir()


func acertar_o_continuar() -> void:
	%Continuar.visible = Partida.tem_guardada() or Rede.junto() and Partida.esta_ocupado(Partida.LUGAR_DE_JUNTO)


func _notification(aviso: int) -> void:
	if aviso == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		caber_o_titulo()


# "THE DOCTOR" é mais comprido que "O DOUTOR". A letra encolhe na mesma proporção, para não cobrir o sol.
func caber_o_titulo() -> void:
	var ocupa: float = %Titulo.get_theme_font("font").get_string_size(tr(%Titulo.text), HORIZONTAL_ALIGNMENT_LEFT, -1, LETRA_DO_TITULO).x
	%Titulo.add_theme_font_size_override("font_size", mini(LETRA_DO_TITULO, floori(LETRA_DO_TITULO * LARGURA_DO_TITULO / ocupa)))


func _unhandled_input(evento: InputEvent) -> void:
	if not evento.is_action_pressed("ui_cancel"):
		return
	for painel: PanelContainer in [opcoes, partidas, %Junto, %Quem]:
		if painel.visible:
			painel.fechar()
			get_viewport().set_input_as_handled()
			return


# O cordão que segura os folhetos cede no meio, em parábola.
func desenhar_barbante() -> void:
	var pontos := PackedVector2Array()
	var largura: float = %Botoes.get_combined_minimum_size().x  # só os folhetos à mostra
	for i in 25:
		var t := i / 12.0 - 1.0  # de -1 a 1
		pontos.append(Vector2(largura / 2 + t * (largura / 2 + 34), 2.0 - 12.0 * t * t))
	%Barbante.draw_polyline(pontos, Color("1d1512"), 3.0, true)


# Só anda sozinho enquanto baixa, para mostrar a porcentagem.
func _process(_tempo: float) -> void:
	if Atualizador.estado == Atualizador.BAIXANDO:
		%Atualizar.text = tr("Baixando: %d%%. Toque para parar") % roundi(Atualizador.andamento() * 100)


func mostrar_atualizacao() -> void:
	%Atualizar.visible = Atualizador.estado != Atualizador.NADA
	match Atualizador.estado:
		Atualizador.TEM:
			%Atualizar.text = "Baixar a versão %s (%d MB)" % [Atualizador.nova.versao, ceili(Atualizador.nova.tamanho / 1e6)]
		Atualizador.PRONTA:
			%Atualizar.text = "Versão %s pronta. Feche e abra o jogo" % Atualizador.nova.versao
		Atualizador.INSTALAR:
			%Atualizar.text = "Instalar a versão %s pelo site" % Atualizador.nova.versao
		Atualizador.FALHOU:
			%Atualizar.text = "Não deu para baixar. Tentar de novo"


func tocar_em_atualizar() -> void:
	match Atualizador.estado:
		Atualizador.TEM, Atualizador.FALHOU:
			Atualizador.baixar()
		Atualizador.BAIXANDO:
			Atualizador.parar()
		Atualizador.PRONTA:
			get_tree().quit()
		Atualizador.INSTALAR:
			OS.shell_open(Atualizador.PAGINA % Atualizador.nova.base)


func abrir_partidas(para_comecar: bool) -> void:
	%Coluna.hide()
	partidas.abrir(para_comecar)


func continuar(lugar: int) -> void:
	Partida.escolher(lugar)
	if Partida.carregar():
		get_tree().change_scene_to_file(VILA)


# Sem nenhuma partida guardada, não há lugar para escolher: falta só dizer quem é.
func novo_jogo() -> void:
	if Partida.tem_guardada() or Rede.junto():
		abrir_partidas(true)
	else:
		perguntar_quem(1)


func perguntar_quem(lugar: int) -> void:
	lugar_novo = lugar
	%Coluna.hide()
	partidas.hide()
	%Quem.abrir()


func comecar(quem: int, nomes: Array) -> void:
	Partida.escolher(lugar_novo)
	Partida.comecar(quem, nomes)
	get_tree().change_scene_to_file(ABERTURA)
