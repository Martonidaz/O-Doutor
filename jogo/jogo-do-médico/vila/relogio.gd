extends Node
# O relógio da vila. Um minuto de verdade é uma hora na vila, com ou sem doente atendido.
# Quando o período do dia muda, a vila se arruma. Quando o sol nasce, o dia vira, mesmo para quem não dormiu.
# As horas e a velocidade estão em regras/tempo.gd.

const Tempo = preload("res://regras/tempo.gd")
const PASSO := 1.0  # segundos entre uma pintura do céu e a próxima

var vila: Node3D
var textos: Dictionary
var falta := PASSO
var periodo := ""  # o último para o qual a vila foi arrumada
var avisou := false
var virando := false


func comecar(dona: Node3D) -> void:
	vila = dona
	textos = vila.textos.relogio
	periodo = vila.moradas.quando()
	avisou = vila.hora_de_agora() >= Tempo.TARDE_DEMAIS


# Numa conversa, numa cena ou com o menu aberto, a hora espera.
func anda() -> bool:
	return Partida.relogio_ligado and not virando and not vila.conversando and not vila.cena.tocando \
		and not vila.tiroteio.ligado and not vila.perigo.encerrado


# O dia não vira no meio de uma briga, de uma fuga, de uma escolha, de um incêndio, de uma pescaria, de uma corrida, dentro da gruta ou na casa dos outros.
func livre() -> bool:
	return vila.jogador.ativo and not vila.ocupado and vila.perigo.escolha.opcoes.is_empty() and vila.caminhos.luta.is_empty() \
		and vila.moradas.dentro == "" and vila.andancas.gruta == null and not vila.passatempos.corrida.correndo and vila.campo.pesca.estado == "" \
		and not vila.perigo.perseguido() and vila.perigo.briga.adversario() == null and not vila.perigo.roda.ligada \
		and vila.borboleta.socorro.queima <= 0 and vila.borboleta.socorro.dentro_de == null and vila.borboleta.socorro.correm.is_empty()


func _process(delta: float) -> void:
	if vila == null or not anda():
		return
	var manda := not Partida.e_visita()  # na vila de outro doutor, a hora e o dia vêm do aparelho dele: rede/junta.gd
	if manda:
		Partida.relogio = minf(vila.hora_de_agora() + delta * Tempo.HORAS_POR_SEGUNDO, Tempo.AMANHECE)
	falta -= delta
	if falta > 0:
		return
	falta = PASSO
	vila.ceu.acompanhar(Partida.relogio)
	vila.ritos.reunir()
	if not livre():
		return
	if manda and Partida.relogio >= Tempo.AMANHECE:
		amanhecer()
	elif manda and Partida.tem_paciente() and Partida.relogio >= Tempo.ANOITECE:
		anoitecer()
	elif vila.moradas.quando() != periodo:
		mudar_de_periodo()
	elif not avisou and Partida.relogio >= Tempo.TARDE_DEMAIS:
		avisou = true
		vila.noticias.text = textos.tarde_demais


# Quem esperava no alpendre vai para casa e volta amanhã.
func anoitecer() -> void:
	var quem: String = vila.ficha.nome
	var foram: int = Partida.fechar_o_consultorio()
	await mudar_de_periodo()
	vila.objetivo.text = vila.textos.depois
	vila.noticias.text = (textos.foi_embora if foram == 1 else textos.foram_embora).format({"nome": quem, "quantos": foram})


# Na rua, a tela pisca enquanto uns saem e outros chegam: ninguém some na frente do doutor.
func mudar_de_periodo() -> void:
	periodo = vila.moradas.quando()
	var na_rua: bool = vila.jogador.global_position.x < 60
	vila.conversando = true
	vila.jogador.ativo = false
	if na_rua:
		await vila.escurecer(1.0)
	vila.pacientes.visible = Partida.tem_paciente()
	vila.conversando = false  # a vida da vila não se refaz no meio de uma conversa
	vila.andar_o_dia(true)
	vila.jogador.ativo = true
	periodo = vila.moradas.quando()
	if na_rua:
		await vila.escurecer(0.0)


func amanhecer() -> void:
	virando = true
	var onde: Vector3 = vila.jogador.global_position
	vila.conversando = true
	vila.jogador.ativo = false
	await vila.escurecer(1.0)
	vila.conversando = false
	await vila.passar_a_noite(func() -> void:
		Partida.virar_a_noite()
		if onde.x < 60:  # em casa, o dia começa como sempre
			Partida.acordar_em = onde)
