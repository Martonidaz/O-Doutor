extends Node
# A mesma vila: o tempo, os doentes, os moradores e a história da partida de quem abriu valem para todos.
# O dinheiro, a fama, a casa, as amizades e a carreira são de cada um.
# O aparelho que abriu é o dono: ele guarda a conta certa. Os outros mudam a própria cópia na hora, para ninguém
# esperar a rede, contam ao dono o que mudou e acertam a cópia quando ele responde.
# As contas estão em regras/vila_junta.gd. Este nó vive dentro de Rede, com o nome Junta.

const Regras = preload("res://regras/vila_junta.gd")
const INTERVALO := 0.2  # segundos entre uma conta e a próxima
const CHAVES: Array[String] = ["visitas_ligadas", "valentoes_ligados", "acasos_ligados"]

var rede: Node
var desde := 0.0
var sombra := {}  # a parte de todos, como estava na última conta
var a_arrumar := {}  # o que mudou de longe e a vila ainda não mostrou
var meu_uso := ""  # com quem ou com o que este doutor está ocupado
var querem_dormir: Array[int] = []
var depois := ""  # o que dizer quando a vila terminar de se montar

# Só no aparelho do dono.
var servidos := {}  # quem já recebeu a vila inteira: o número da última mudança que chegou dele
var respondidos := {}  # e o número da última que já foi confirmada
var dia_visto := 0

# Só na visita.
var chegou_a_vila := {}  # a vila inteira do dono, à espera de um bom momento para entrar
var de_manha := false  # ela veio porque o dia virou
var base := {}  # a parte de todos como o dono a confirmou
var enviadas: Array[Dictionary] = []  # as mudanças que ele ainda não confirmou
var contagem := 0
var chaves := {}  # como estavam as chaves da história antes da visita


func _ready() -> void:
	rede = get_parent()
	Partida.recomecou.connect(outra_partida)


func visitando() -> bool:
	return rede.estado == rede.VISITA and Partida.e_visita()


# --- A cada quadro -----------------------------------------------------------

func _process(delta: float) -> void:
	var aqui: Node3D = rede.vila()
	if aqui == null:
		return
	if depois != "":
		aqui.noticias.text = depois
		depois = ""
	if not rede.junto():
		return
	if rede.estado == rede.VISITA and not chegou_a_vila.is_empty() and (de_manha and not aqui.cena.tocando or livre(aqui)):
		entrar_na_vila(aqui)
		return
	if meu_uso != "" and not ocupado(aqui):
		meu_uso = ""
	desde += delta
	if desde >= INTERVALO:
		desde = 0.0
		if rede.estado == rede.DONO:
			contar_a_todos()
		elif not base.is_empty():
			contar_ao_dono()
	if not a_arrumar.is_empty() and livre(aqui):
		arrumar(aqui)
	if rede.estado == rede.DONO and 1 in querem_dormir and faltam_dormir().is_empty() and livre(aqui):
		querem_dormir.erase(1)  # se ainda não puder, ele precisa se deitar de novo
		aqui.dormir()


func ocupado(aqui: Node3D) -> bool:
	return aqui.conversando or aqui.lugar_da_consulta.get_child_count() > 0


func livre(aqui: Node3D) -> bool:
	return not ocupado(aqui) and not aqui.ocupado and not aqui.perigo.encerrado and not aqui.cena.tocando and not aqui.tiroteio.ligado


# --- O dono ------------------------------------------------------------------

func contar_a_todos() -> void:
	if sombra.is_empty() or Partida.dia != dia_visto:
		var virou := not sombra.is_empty()
		sombra = Regras.fotografar(Partida)
		dia_visto = Partida.dia
		querem_dormir.clear()
		for quem: int in servidos:
			mandar_a_vila(quem, virou)
	else:
		var mudou := Regras.o_que_mudou(sombra, Partida)
		var pacote := Regras.fechar(mudou)
		for quem: int in servidos:
			if not mudou.is_empty() or servidos[quem] != respondidos.get(quem, 0):
				respondidos[quem] = servidos[quem]
				receber_do_dono.rpc_id(quem, pacote, servidos[quem])
	for quem: int in rede.outros:
		if not servidos.has(quem):
			servidos[quem] = 0
			mandar_a_vila(quem, false)


func mandar_a_vila(quem: int, virou: bool) -> void:
	var avisos := Partida.avisos.filter(func(aviso: String) -> bool: return not Regras.e_de_um(aviso))
	respondidos[quem] = servidos[quem]
	receber_a_vila.rpc_id(quem, Regras.fechar({"vila": sombra, "avisos": avisos}), virou)


@rpc("any_peer", "call_remote", "reliable")
func receber_da_visita(numero: int, pacote: PackedByteArray) -> void:
	var quem := multiplayer.get_remote_sender_id()
	if rede.estado != rede.DONO or not servidos.has(quem) or numero <= servidos[quem]:
		return
	servidos[quem] = numero
	var mudou := Regras.abrir(pacote)
	for nome in Regras.SO_DO_DONO:
		mudou.erase(nome)
	Regras.juntar_na_partida(Partida, mudou)
	anotar_para_arrumar(mudou)


# A visita trocou de partida no menu e precisa receber tudo de novo.
@rpc("any_peer", "call_remote", "reliable")
func quero_a_vila() -> void:
	servidos.erase(multiplayer.get_remote_sender_id())


# --- A visita ----------------------------------------------------------------

@rpc("authority", "call_remote", "reliable")
func receber_a_vila(pacote: PackedByteArray, virou: bool) -> void:
	var tudo := Regras.abrir(pacote)
	if rede.estado != rede.VISITA or not tudo.get("vila") is Dictionary or not tudo.get("avisos") is Array:
		return
	chegou_a_vila = tudo
	de_manha = virou and Partida.e_visita()


@rpc("authority", "call_remote", "reliable")
func receber_do_dono(pacote: PackedByteArray, recebidas: int) -> void:
	var mudou := Regras.abrir(pacote)
	if not chegou_a_vila.is_empty():  # ainda na soleira: a vila que espera por ele também anda
		for nome: String in mudou:
			if chegou_a_vila.vila.has(nome):
				chegou_a_vila.vila[nome] = Regras.juntar(chegou_a_vila.vila[nome], mudou[nome])
		return
	if base.is_empty():
		return
	contar_ao_dono()
	# O certo é o que o dono confirmou, mais o que ele ainda não viu. O que for diferente disso muda aqui.
	var mexeu := mudou.duplicate()
	while not enviadas.is_empty() and enviadas[0].numero <= recebidas:
		mexeu.merge(enviadas.pop_front().mudou)
	for enviada in enviadas:
		mexeu.merge(enviada.mudou)
	var acertos := {}
	for nome: String in mexeu:
		if not base.has(nome):
			continue
		if mudou.has(nome):
			base[nome] = Regras.juntar(base[nome], mudou[nome])
		var certo: Variant = Regras.copia(base[nome])
		for enviada in enviadas:
			if enviada.mudou.has(nome):
				certo = Regras.juntar(certo, enviada.mudou[nome])
		var falta: Variant = Regras.diferenca(Regras.valor(Partida, nome), certo)
		if falta != null:
			acertos[nome] = falta
	Regras.juntar_na_partida(Partida, acertos)
	for nome: String in acertos:
		sombra[nome] = Regras.copia(Regras.valor(Partida, nome))
	anotar_para_arrumar(acertos)


func contar_ao_dono() -> void:
	var mudou := Regras.o_que_mudou(sombra, Partida, Regras.SO_DO_DONO)
	if mudou.is_empty():
		return
	contagem += 1
	enviadas.append({"numero": contagem, "mudou": mudou})
	receber_da_visita.rpc_id(1, contagem, Regras.fechar(mudou))


# Guarda a própria vila numa gaveta e monta a do dono no lugar. O corpo, a mala e o que se sabe vêm junto.
func entrar_na_vila(aqui: Node3D) -> void:
	if not Partida.e_visita():
		Partida.guardar()
		Partida.da_casa = Regras.fotografar(Partida)
		Partida.quem_sou = rede.identidade
		for chave in CHAVES:  # quem faz os acasos é o aparelho do dono
			chaves[chave] = Partida.get(chave)
			Partida.set(chave, false)
	for nome: String in chegou_a_vila.vila:
		if nome in Regras.DE_TODOS and nome in Partida:
			Regras.por(Partida, nome, chegou_a_vila.vila[nome])
	# Antes da noite deste doutor: o que ela mudar na vila precisa chegar ao dono como novidade.
	base = Regras.fotografar(Partida)
	sombra = Regras.fotografar(Partida)
	enviadas.clear()
	if de_manha:
		Partida.amanhecer_fora(1 in querem_dormir, chegou_a_vila.avisos)
	else:
		for aviso: Variant in chegou_a_vila.avisos:
			if aviso is String and not aviso in Partida.avisos:
				Partida.avisos.append(aviso)
	chegou_a_vila = {}
	de_manha = false
	querem_dormir.clear()
	if Partida.cidade >= Partida.cidades_abertas:
		Partida.cidade = 0
	depois = rede.textos.entrou.format(rede.outros.get(1, {"nome": rede.Regras.NOME_COMUM})) if Partida.vez_na_vila == 0 else ""
	Partida.vez_na_vila += 1
	recomecar_a_vila(aqui)


# Monta a vila outra vez, com o que ela tem de novo. Quem estava na rua continua onde estava.
func recomecar_a_vila(aqui: Node3D) -> void:
	a_arrumar.clear()
	meu_uso = ""
	if "acordar_em" in Partida and aqui.jogador.global_position.x < 60 and aqui.moradas.dentro == "":
		Partida.acordar_em = aqui.jogador.global_position
	Partida.guardar()
	get_tree().reload_current_scene()


# --- Ir embora ---------------------------------------------------------------

# A conexão acabou. A visita tira a própria vila da gaveta. O que ela aprendeu, vestiu e pôs na mala continua com ela.
func largar(porque := "") -> void:
	servidos.clear()
	respondidos.clear()
	querem_dormir.clear()
	sombra = {}
	base = {}
	enviadas.clear()
	chegou_a_vila = {}
	a_arrumar.clear()
	meu_uso = ""
	if not Partida.e_visita():
		return
	for nome: String in Partida.da_casa:
		Regras.por(Partida, nome, Partida.da_casa[nome])
	Partida.da_casa = {}
	Partida.quem_sou = ""
	Partida.cidade = mini(Partida.cidade, Partida.cidades_abertas - 1)
	religar()
	var aqui: Node3D = rede.vila()
	if aqui:
		depois = porque if porque != "" else rede.textos.em_casa
		recomecar_a_vila.call_deferred(aqui)


func religar() -> void:
	Partida.vez_na_vila = 0
	for chave: String in chaves:
		Partida.set(chave, chaves[chave])
	chaves = {}


func partiu(quem: int) -> void:
	servidos.erase(quem)
	respondidos.erase(quem)
	querem_dormir.erase(quem)


# Alguém escolheu "Continuar" ou "Novo jogo" no menu, com a conexão aberta.
func outra_partida() -> void:
	religar()
	sombra = {}
	a_arrumar.clear()
	if rede.estado == rede.DONO:
		servidos.clear()  # a vila agora é outra: cada um recebe a nova inteira
	elif rede.estado == rede.VISITA and not base.is_empty():
		quero_a_vila.rpc_id(1)
	base = {}
	enviadas.clear()


# --- Um de cada vez ----------------------------------------------------------

# O nome de um alvo que é o mesmo em todos os aparelhos, ou "" se não precisa de vez.
func chave_de(aqui: Node3D, no: Node) -> String:
	if no == aqui.tonho:
		return "consulta"
	if no == aqui.moradas.dono:
		return "quem:" + aqui.moradas.dentro
	for id: String in aqui.vida.na_lida:
		if aqui.vida.na_lida[id].boneco == no:
			return "quem:" + id
	return "quem:" + String(no.name) if no.get_parent() == aqui.get_node("Moradores") else ""


# A vila pergunta antes de fazer o que a tecla E pede. Verdadeiro quando outro doutor já está com aquela pessoa.
func barrado(alvo: Dictionary) -> bool:
	if not rede.junto():
		return false
	var chave := chave_de(rede.vila(), alvo.no)
	if chave == "":
		return false
	for outro: Dictionary in rede.outros.values():
		if outro.usa == chave:
			rede.anunciar((rede.textos.na_consulta if chave == "consulta" else rede.textos.na_conversa).format(outro))
			return true
	meu_uso = chave
	rede.contar_quem_sou()
	return false


# --- A noite -----------------------------------------------------------------

func faltam_dormir() -> Array:
	return servidos.keys().filter(func(quem: int) -> bool: return not quem in querem_dormir)


# A vila pergunta antes de virar o dia. Com mais de um doutor, ele só vira quando todos se deitam.
func espera_os_outros() -> bool:
	if not rede.junto() or servidos.is_empty() and rede.estado == rede.DONO:
		return false
	if rede.estado == rede.DONO and faltam_dormir().is_empty():
		if Partida.tem_paciente():  # todos combinaram de dormir: quem ficou no alpendre volta amanhã, sem culpa de ninguém
			Partida.Caminhos.fechar_o_consultorio(Partida)
		return false
	if not 1 in querem_dormir:
		querem_dormir.append(1)  # em cada aparelho, o 1 é "este aqui já se deitou"
		vou_dormir.rpc()
	rede.anunciar(rede.textos.esperando_dormir)
	return true


@rpc("any_peer", "call_remote", "reliable")
func vou_dormir() -> void:
	var quem := multiplayer.get_remote_sender_id()
	if not rede.outros.has(quem):
		return
	if rede.estado == rede.DONO and not quem in querem_dormir:
		querem_dormir.append(quem)
	if not (rede.estado == rede.DONO and 1 in querem_dormir):
		rede.anunciar(rede.textos.quer_dormir.format(rede.outros[quem]))


# --- Mostrar na vila ---------------------------------------------------------

func anotar_para_arrumar(mudou: Dictionary) -> void:
	for nome: String in mudou:
		a_arrumar[nome] = true


# O que mudou de longe aparece aqui sem recomeçar a vila.
func arrumar(aqui: Node3D) -> void:
	var novo := a_arrumar
	a_arrumar = {}
	if novo.has("cidades_abertas"):
		aqui.get_node("Mapa").atualizar_porteiras()
	if novo.has("politica"):
		Partida.Politica.colher_os_votos(Partida)
	if novo.has("marcas"):
		aqui.cena.conferir_se_passou()
	if novo.has("fila") or novo.has("vagas") or novo.has("atendidos_hoje") or novo.has("da_vez"):
		aqui.pacientes.visible = Partida.tem_paciente()
		if Partida.tem_paciente():
			aqui.receber_paciente()
		else:
			aqui.objetivo.text = aqui.textos.depois
		aqui.andar_o_dia()
