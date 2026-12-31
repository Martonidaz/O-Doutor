extends SceneTree
# O relógio, as letras das missões, o passeio pela casa e a página "Como avançar".
#   godot --headless --path . --fixed-fps 60 --script res://testes/jogar_tempo.gd
# Com "-- pasta" no fim, e sem --headless, guarda imagens nessa pasta.

const Tempo = preload("res://regras/tempo.gd")
const Letreiro = preload("res://vila/letreiro.gd")
const Guia = preload("res://regras/guia.gd")

var falhas := 0
var partida: Node
var vila: Node3D
var pasta := ""


func _init() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		pasta = OS.get_cmdline_user_args()[0]
		RenderingServer.render_loop_enabled = false  # só desenha na hora da foto. Precisa de --fixed-fps 60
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


func foto(nome: String) -> void:
	if pasta == "":
		return
	await quadros(15)
	RenderingServer.render_loop_enabled = true
	await quadros(4)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
	RenderingServer.render_loop_enabled = false


func livre() -> bool:
	return current_scene == vila and vila.jogador.ativo and not vila.conversando


func tocar(acao: String) -> void:
	for apertada: bool in [true, false]:
		var evento := InputEventAction.new()
		evento.action = acao
		evento.pressed = apertada
		Input.parse_input_event(evento)
		await quadros(2)


# Dormir recomeça a cena: por um instante não há nenhuma.
func virou() -> bool:
	return current_scene != null and current_scene != vila and current_scene.is_node_ready()


func abrir(preparar := Callable()) -> void:
	partida.comecar()
	partida.dado.seed = 7
	partida.historia_ligada = false
	if preparar:
		preparar.call()
	change_scene_to_file("res://vila/vila.tscn")
	await scene_changed
	await pegar_a_vila()


func pegar_a_vila() -> void:
	vila = current_scene
	await quadros(10)


func jogar() -> void:
	await process_frame
	partida = root.get_node("Partida")
	conferir("nos testes o relógio começa parado", not partida.relogio_ligado and not partida.passeio_ligado)
	partida.arquivo = "user://teste_tempo/partida.save"
	partida.acorda_em_casa = false
	partida.valentoes_ligados = false
	partida.acasos_ligados = false
	partida.visitas_ligadas = false
	partida.casos_ligados = false
	contas()
	await dia_sem_atender()
	await noite_sem_dormir()
	await o_que_espera()
	await letras()
	await passeio()
	await pagina()
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func contas() -> void:
	conferir("a inicial pula o tratamento", ["Dona Zefa", "Seu Juca", "O vigia do curral", "Doutor Praxedes", "Nicolau", "Doutor", ""].map(Letreiro.inicial) == ["Z", "J", "V", "P", "N", "D", "?"])
	conferir("a cena da história passa na frente do doente", Guia.passo(true, true, true, true) == "historia" and Guia.passo(false, true, true, true) == "paciente")
	conferir("sem nada para fazer, é hora de dormir", Guia.passo(false, false, false, false) == "dormir")
	partida.comecar()
	partida.relogio = 12.0
	partida.guardar()
	partida.comecar()
	conferir("a hora fica guardada", partida.relogio == Tempo.COMECO and partida.carregar() and partida.relogio == 12.0)


# O defeito que o Marton achou: sem atender ninguém, o sol não saía do lugar.
func dia_sem_atender() -> void:
	await abrir()
	partida.relogio_ligado = true
	var fila: Array = partida.fila.duplicate()
	var fama: int = partida.fama
	await quadros(600)
	conferir("em 10 segundos passam 10 minutos na vila (passaram %.1f)" % ((partida.relogio - Tempo.COMECO) * 60), absf(partida.relogio - Tempo.COMECO - 1.0 / 6.0) < 0.01)
	conferir("o céu acompanha", absf(vila.ceu.hora - partida.relogio) < 0.05)
	vila.conversando = true
	var antes: float = partida.relogio
	await quadros(120)
	conferir("numa conversa a hora espera", partida.relogio == antes)
	vila.conversando = false
	partida.relogio = 18.19
	await foto("tarde")
	conferir("ao anoitecer o consultório fecha", await esperar(func() -> bool: return not partida.tem_paciente()) and await esperar(livre))
	await quadros(60)
	conferir("e ninguém fica no alpendre", not vila.pacientes.visible and vila.moradas.quando() == "noite")
	conferir("quem ficou sem consulta é o primeiro de amanhã", partida.fila == fila and partida.fama == fama - 2)
	conferir("a vila avisa", vila.noticias.text.begins_with("Anoiteceu."))
	await foto("noite")
	await tocar("novo_dia")
	conferir("dá para dormir sem ter atendido ninguém", await esperar(func() -> bool: return partida.dia == 2 and virou()))
	await pegar_a_vila()
	conferir("e o outro dia começa de manhã, com doente", partida.tem_paciente() and vila.ceu.hora < 8.0)


func noite_sem_dormir() -> void:
	await abrir()
	partida.relogio_ligado = true
	partida.fechar_o_consultorio()
	vila.jogador.global_position = Vector3(1.0, 0, 9.0)
	partida.vida = 60
	partida.relogio = 25.99
	conferir("às duas da madrugada vem o aviso", await esperar(func() -> bool: return "duas da madrugada" in vila.noticias.text))
	conferir("depois da meia-noite o folheto mostra 02:00", vila.get_node("%Varal").ler().hora.begins_with("02:"))
	partida.relogio = 29.49
	conferir("o sol nasce e o dia vira sozinho", await esperar(func() -> bool: return partida.dia == 2 and virou()))
	await pegar_a_vila()
	conferir("ele continua onde estava", vila.jogador.global_position.distance_to(Vector3(1.0, 0, 9.0)) < 1.0)
	conferir("o corpo não descansou (vida %d)" % partida.vida, partida.vida <= 60)
	conferir("a manhã conta por quê", "você não dormiu" in vila.noticias.text)
	conferir("e o relógio recomeça", partida.relogio < 8.0)


func o_que_espera() -> void:
	await abrir()
	partida.relogio_ligado = true
	vila.ocupado = true
	partida.relogio = 29.49
	await quadros(300)
	conferir("no meio de um golpe o dia não vira", partida.dia == 1 and partida.relogio == Tempo.AMANHECE)
	vila.ocupado = false
	conferir("acabou o golpe, vira", await esperar(func() -> bool: return partida.dia == 2 and virou()))
	await pegar_a_vila()
	partida.relogio_ligado = false


func letras() -> void:
	await abrir(func() -> void:
		partida.dia = 3
		partida.missoes = {"parto_na_roca": {"passo": "buscar", "dia": 3}})
	var missoes: Node3D = vila.missoes
	await quadros(60)
	conferir("a missão mostra a inicial de Dona Zefa", missoes.cenas.has("parto_na_roca") and missoes.cenas.parto_na_roca.letra.get_meta("letra") == "Z")
	var marcas: Array = missoes.no_mapa()
	conferir("e a mesma letra no mapa", marcas.any(func(m: Dictionary) -> bool: return m.letra == "Z" and m.prende))
	conferir("ninguém mais aparece como interrogação", marcas.all(func(m: Dictionary) -> bool: return m.letra != "?"))
	conferir("o doente também tem letra", vila.letra_do_doente.visible and vila.letra_do_doente.get_meta("letra") == Letreiro.inicial(vila.ficha.nome))
	var alvo: Node3D = missoes.cenas.parto_na_roca.alvo
	vila.jogador.global_position = alvo.global_position * Vector3(1, 0, 1) + Vector3(-signf(alvo.global_position.x) * 4.0, 0.1, 0)
	vila.jogador.braco.rotation.y = -PI / 2 * signf(alvo.global_position.x)
	await foto("letra-da-missao")
	vila.jogador.global_position = Vector3(1.0, 0, -8.6)
	vila.jogador.braco.rotation.y = -PI / 2
	await foto("letra-do-doente")
	vila.mapa_grande.abrir()
	await foto("mapa")
	vila.mapa_grande.fechar()
	await abrir(func() -> void:
		partida.historia_ligada = true
		partida.dia = 2)
	conferir("a cena da história chama pela letra de Zé", vila.cena.espera_na_rua() and vila.cena.letra() == "Z")
	vila.jogador.global_position = Vector3(0, 0, 13)
	await foto("letra-da-historia")


func passeio() -> void:
	partida.passeio_ligado = true
	await abrir()
	var visto: Node3D = vila.passeio
	conferir("na primeira vez o passeio toca sozinho", visto.tocando)
	for i in visto.PLANOS.size():
		await esperar(func() -> bool: return visto.dura > 1.0 and visto.plano == visto.PLANOS[i])
		conferir("plano %d: a sala do Bento %s" % [i + 1, "aparece" if visto.plano.has("casa") else "não aparece"], await esperar(func() -> bool: return vila.casa.visible == visto.plano.has("casa"), 3))
		await quadros(60)
		await foto("passeio-%d" % (i + 1))
		await tocar("falar")
	conferir("no fim o controle volta", await esperar(livre) and not visto.tocando and root.get_camera_3d().name == "Camera")
	conferir("e as coisas da tela também", vila.objetivo.visible and vila.get_node("%Minimapa").visible)
	await abrir(func() -> void: partida.marcas.append("viu_o_passeio"))
	conferir("na segunda vez não toca", not vila.passeio.tocando)
	vila.passeio.tocar()
	await quadros(60)
	await tocar("ui_cancel")
	conferir("Esc pula o passeio inteiro", await esperar(livre, 120) and not paused)
	vila.passeio.tocar()
	conferir("sem mexer em nada, ele acaba sozinho", await esperar(livre, 6000))
	partida.passeio_ligado = false


func pagina() -> void:
	await abrir()
	var menu: Control = vila.get_node("Interface/Menu")
	menu.alternar()
	await foto("menu")
	menu.get_node("%AbrirGuia").pressed.emit()
	await quadros(3)
	var guia: Control = menu.get_node("%Guia")
	conferir("a página diz o próximo passo", guia.visible and vila.ficha.nome in guia.agora.text and "verde" in guia.agora.text)
	await foto("como-avancar")
	guia.ver.pressed.emit()
	await quadros(30)
	conferir("o botão mostra a casa outra vez", vila.passeio.tocando and not paused and not menu.visible)
	await tocar("ui_cancel")
	conferir("e devolve o controle", await esperar(livre, 200))
