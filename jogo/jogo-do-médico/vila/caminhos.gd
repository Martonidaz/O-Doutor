extends Node3D
# Os caminhos de vida vistos da rua: a placa da encruzilhada, o mestre de cada caminho, os trabalhos,
# e o coração do doutor, do primeiro convite à capela.
# As contas estão em regras/caminhos.gd e regras/namoro.gd, e as falas, em textos/caminhos.json.

const Regras = preload("res://regras/caminhos.gd")
const Namoro = preload("res://regras/namoro.gd")
const Vida = preload("res://regras/vida.gd")
const Pessoa = preload("res://vila/pessoa.tscn")
const Morador = preload("res://vila/morador.gd")
const Aparencia = preload("res://vila/aparencia.gd")
const Materiais = preload("res://vila/materiais.gd")
const PLACA := Vector3(-3.8, 0, 18.7)
# Onde cada mestre espera, e para onde olha.
const MESTRES := {
	"comerciante": [Vector3(43.0, 0, 21.5), -1.2],
	"coronel": [Vector3(22.5, 0, -26.0), 0.4],
	"santo": [Vector3(-6.2, 0, -26.0), 0.9],
	"cangaceiro": [Vector3(-22.0, 0, 38.0), 2.6],
	"bandido": [Vector3(-23.0, 0, -17.5), 1.2],
	"veneneiro": [Vector3(-30.0, 0, 8.0), 1.4],
}
const ALTAR := Vector3(0, 0, -23.7)  # o mesmo de vila/vida.gd
const EM_CASA := Vector3(1.3, 0, 0.9)  # dentro da casa do doutor, perto do fogão
const ALIANCA := 12  # moedas
const ACORDA := 60.0  # metros: mais longe que isto, ninguém nem respira
const FINS := ["venceu", "conversou", "intimidou", "pagou", "fugiu", "perdeu"]  # como uma briga acaba

var vila: Node3D
var textos: Dictionary
var gente := {}  # o caminho e o boneco do mestre dele
var placa := Node3D.new()
var par: Node3D  # quem casou com o doutor, dentro de casa
var luta := {}  # o trabalho que virou briga: qual, como estavam as brigas antes, e com quem
var altar: Node3D  # existe só no dia do casamento
var montada := ""  # o pedaço do dia para o qual a capela foi arrumada
var espera := 0.0


func _init() -> void:
	textos = JSON.parse_string(FileAccess.get_file_as_string("res://textos/caminhos.json"))


func comecar(dona: Node3D) -> void:
	vila = dona
	montar_a_placa()
	for id: String in MESTRES:
		chegar_mestre(id)
	morar_junto()
	arrumar()


# --- O que fica na rua -------------------------------------------------------

func chegar_mestre(id: String) -> void:
	var t: Dictionary = textos.caminhos[id]
	var novo := Pessoa.instantiate()
	novo.set_script(Morador)
	novo.name = "Mestre_" + id
	Aparencia.vestir(novo, t.mestre)
	add_child(novo)
	novo.position = MESTRES[id][0]
	novo.rotation.y = MESTRES[id][1]
	novo.preparar(t.mestre, {"media": t.abre}, "media", vila.jogador)
	vila.get_node("Mapa").so_de_perto(novo)
	gente[id] = novo


# Um poste e sete tábuas, uma para cada lado.
func montar_a_placa() -> void:
	var mapa: Node3D = vila.get_node("Mapa")
	placa.name = "Encruzilhada"
	placa.position = PLACA
	placa.rotation.y = 0.6
	add_child(placa)
	var madeira := Materiais.madeira(Color("6b4a30"))
	mapa.bloco(Vector3(0.14, 3.1, 0.14), Vector3(0, 1.55, 0), madeira, false, placa)
	mapa.bloco(Vector3(0.5, 0.16, 0.5), Vector3(0, 0.08, 0), madeira, false, placa)
	mapa.parede(Vector3(0.3, 3.0, 0.3), Vector3(0, 1.5, 0), placa)
	var cores := ["d8c49a", "c9a96a", "b98f5a", "d6c08c", "a97f4a", "c2a878", "9f8a5c"]
	var i := 0
	for id: String in Regras.LISTA:
		var tabua := Node3D.new()
		tabua.position = Vector3(0, 2.85 - 0.3 * i, 0)
		tabua.rotation.y = [0.25, -0.3, 0.1, 0.4, -0.15, 0.3, -0.35][i]
		placa.add_child(tabua)
		var lado := 1.0 if i % 2 else -1.0
		mapa.bloco(Vector3(1.5, 0.25, 0.05), Vector3(0.35 * lado, 0, 0.09), Materiais.madeira(Color(cores[i])), false, tabua)
		for frente: float in [1.0, -1.0]:
			var letra := Label3D.new()
			letra.text = textos.caminhos[id].nome.to_upper()
			letra.position = Vector3(0.35 * lado, 0, 0.09 + 0.03 * frente)
			letra.rotation.y = 0.0 if frente > 0 else PI
			letra.pixel_size = 0.0036
			letra.font_size = 40 if letra.text.length() < 13 else 30
			letra.outline_size = 0
			letra.modulate = Color("2a1f17")
			letra.visibility_range_end = 25.0
			tabua.add_child(letra)
		i += 1
	mapa.so_de_perto(placa)


# Quem casou espera em casa. A casa do doutor fica fora do mapa, e só se vê de dentro.
func morar_junto() -> void:
	if par:
		par.queue_free()
		par = null
	if not Namoro.casado(Partida):
		return
	var id: String = Partida.coracao.com
	par = Pessoa.instantiate()
	par.set_script(Morador)
	par.name = "Par"
	Aparencia.vestir(par, Vida.nome(id))
	vila.casa.add_child(par)
	par.position = EM_CASA
	par.rotation.y = -0.6  # sem "preparar": dentro de casa ninguém se cumprimenta como na rua


# A vila chama a cada pedaço do dia, depois de vila/vida.gd pôr cada um no seu lugar.
func arrumar() -> void:
	if vila == null:
		return
	if not Namoro.e_o_dia(Partida):
		if altar:
			altar.queue_free()
			altar = null
		return
	var agora: String = vila.moradas.quando()
	if montada == agora and altar:
		return
	if altar == null and vila.vida.encontros.any(func(outro: Dictionary) -> bool: return outro.cena.tipo == "casamento" and not outro.cena.get("feito", false)):
		Partida.coracao.dia = Partida.dia + 1
		vila.noticias.text += "\n" + textos.avisos.adiou.format({"nome": nome_do_par()})
		return
	montada = agora
	if altar == null:
		altar = Node3D.new()
		altar.position = ALTAR + Vector3(0, 0, 1.2)
		add_child(altar)
	var id: String = Partida.coracao.com
	if vila.vida.na_lida.has(id):
		vila.vida.tirar(id)
	vila.vida.dublar(id)
	var roupa := {"cor_roupa": "f4efe2", "cor_calca": "f4efe2", "lenco": "faf7ee"} if Vida.ficha(id).ela else {"cor_roupa": "2f3440", "cor_calca": "2b2622"}
	vila.vida.por_na_rua(id, ALTAR + Vector3(0.55, 0, 0), PI, "rezar", roupa)
	vila.vida.padre(ALTAR + Vector3(0, 0, -0.85))
	vila.vida.convidar([Vector3(-1.9, 0, 2.6), Vector3(-0.9, 0, 3.1), Vector3(1.2, 0, 3.0), Vector3(2.2, 0, 2.5)], ALTAR, {})


func _process(delta: float) -> void:
	if vila == null:
		return
	if luta:
		ver_a_luta()
	espera -= delta
	if espera > 0:
		return
	espera = 0.5
	visible = not vila.cena.tocando and not vila.tiroteio.ligado
	for mestre: Node3D in gente.values():
		var perto: bool = mestre.global_position.distance_to(vila.jogador.global_position) < ACORDA
		mestre.process_mode = PROCESS_MODE_INHERIT if visible and perto else PROCESS_MODE_DISABLED


# --- Notícias, avisos e mapas ------------------------------------------------

func noticia() -> String:
	return "\n" + textos.placa.noticia if Partida.dia == 2 else ""


# Os recados que regras/caminhos.gd e regras/namoro.gd deixam de noite. Vazio é "não é meu".
func aviso(chave: String) -> String:
	if chave.begins_with("caiu_"):
		return textos.caminhos.get(chave.trim_prefix("caiu_"), {}).get("caiu", "")
	if chave.begins_with("doutor_subiu_"):
		return textos.caminhos.doutor.subiu[int(chave) - 1]
	if chave.begins_with("namoro_"):
		return textos.avisos[chave.get_slice(":", 0).trim_prefix("namoro_")].format({"nome": Vida.nome(chave.get_slice(":", 1)), "dia": Partida.coracao.dia})
	return ""


# As linhas do menu e do mapa grande.
func andamento() -> Array[String]:
	var linhas: Array[String] = []
	if Partida.caminho.qual != Regras.DOUTOR:
		linhas.append(textos.caminhos[Partida.caminho.qual].nome + ": " + situacao())
	if Partida.coracao.com:
		linhas.append(como_vai_o_amor())
	return linhas


func como_vai_o_amor() -> String:
	return textos.namoro.com[Partida.coracao.fase].format({"nome": nome_do_par(), "n": Partida.coracao.amor, "dia": Partida.coracao.dia})


# O que os dois mapas desenham: [ícone, lugar, se fica preso na borda]. No redondo só cabe o mestre que interessa agora.
func no_mapa(todos := false) -> Array:
	var lista := [["encruzilhada", PLACA, false]]
	for id: String in MESTRES:
		var chama: bool = Partida.caminho.get("marcado", "") == id or Partida.caminho.qual == id and Regras.tem_tempo(Partida)
		if todos or chama:
			lista.append(["mestre", MESTRES[id][0], chama])
	if altar:
		lista.append(["capela", ALTAR, true])
	return lista


# --- O que E faz aqui --------------------------------------------------------

func alvos() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	if not visible:
		return lista
	lista.append({"no": placa, "dica": textos.placa.dica, "acao": abrir_a_placa, "cede": 0.4})
	for id: String in gente:
		lista.append({"no": gente[id], "dica": vila.textos.falar.format({"nome": textos.caminhos[id].mestre}), "acao": abrir_mestre.bind(id), "cede": -0.5})
	if altar:
		lista.append({"no": altar, "dica": textos.namoro.capela.format({"nome": nome_do_par()}), "acao": subir_ao_altar, "alcance": 3.0, "cede": -2.0})
	if par:
		lista.append({"no": par, "dica": textos.namoro.casa_dica.format({"nome": nome_do_par()}), "acao": falar_em_casa, "cede": -0.3})
	return lista


func opcao(texto: String, acao: Callable, ativa := true) -> Dictionary:
	return {"texto": texto, "acao": acao, "ativa": ativa}


func sair(texto: String) -> Dictionary:
	return {"texto": texto, "acao": vila.fechar_painel, "sai": true}


# --- A placa -----------------------------------------------------------------

func abrir_a_placa() -> void:
	vila.abrir_painel()
	vila.gestos.virar(vila.jogador.boneco, placa.global_position)
	vila.gestos.filmar(Transform3D(Basis.IDENTITY, placa.to_global(Vector3(0, 2.0, 3.6))).looking_at(placa.global_position + Vector3.UP * 1.9), 1.55)
	ler_a_placa()


func ler_a_placa() -> void:
	var t: Dictionary = textos.placa
	var opcoes: Array[Dictionary] = []
	for id: String in Regras.LISTA:
		var ficha: Dictionary = textos.caminhos[id]
		opcoes.append(opcao((t.atual if Partida.caminho.qual == id else t.linha).format(ficha), ler_a_tabua.bind(id)))
	opcoes.append(opcao(t.coracao, abrir_coracao))
	opcoes.append(sair(t.sair))
	var hoje: String = t.hoje.format({"nome": tr(textos.caminhos[Partida.caminho.qual].nome).to_lower(), "degrau": nome_do_degrau()})
	vila.painel.mostrar(t.titulo, t.texto.format({"hoje": hoje}), opcoes)


func ler_a_tabua(id: String) -> void:
	var t: Dictionary = textos.placa
	var opcoes: Array[Dictionary] = []
	if id != Regras.DOUTOR:
		opcoes.append(opcao(t.marcar, marcar.bind(id)))
	elif Partida.caminho.qual != id:
		opcoes.append(opcao_de_voltar())
	opcoes.append({"texto": t.voltar, "acao": ler_a_placa, "sai": true})
	vila.painel.mostrar(textos.caminhos[id].nome, sobre(id), opcoes)


func marcar(id: String) -> void:
	Partida.caminho.marcado = id
	vila.fechar_painel()
	vila.noticias.text = textos.placa.marcou.format(textos.caminhos[id])


# O que é esta vida, o que ela pede e o que rende.
func sobre(id: String) -> String:
	var t: Dictionary = textos.painel
	var linhas: Array[String] = [textos.caminhos[id].resumo]
	if id == Regras.DOUTOR or Partida.caminho.qual == id:
		linhas.append(situacao(id))
	else:
		var pede := exigencias(Regras.LISTA[id].exige)
		linhas.append(t.pede.format({"lista": pede}) if pede else t.pede_nada)
		var falta := exigencias(Regras.o_que_falta(Partida, id))
		if falta:
			linhas.append(t.ainda.format({"lista": falta}))
	if Regras.LISTA[id].noite:
		linhas.append(t.noite.format({"efeito": em_palavras(Regras.LISTA[id].noite)}))
	return "\n\n".join(linhas)


func exigencias(lista: Dictionary) -> String:
	return ", ".join(lista.keys().map(func(chave: String) -> String: return textos.exige[chave].format({"n": lista[chave]})))


# {"dinheiro": 16, "honra": -4} vira "+16 moedas, -4 de honra".
func em_palavras(efeito: Dictionary) -> String:
	var partes: Array[String] = []
	for chave: String in textos.efeitos:
		if efeito.get(chave, 0) != 0:
			partes.append(textos.efeitos[chave].format({"n": "%+d" % efeito[chave]}))
	return ", ".join(partes)


func nome_do_degrau(id := "") -> String:
	return tr(textos.caminhos[id if id else Partida.caminho.qual].degraus[Regras.degrau(Partida, id)])  # no idioma e no gênero de quem joga


func situacao(id := "") -> String:
	var t: Dictionary = textos.painel
	var tem := Regras.feitos(Partida, id if id else Partida.caminho.qual)
	var onde := Regras.degrau(Partida, id)
	var falta := Regras.falta(Partida, id)
	var texto: String = t.situacao.format({"degrau": nome_do_degrau(id), "feitos": t.um_feito if tem == 1 else t.feitos.format({"n": tem})})
	texto = texto.left(1).to_upper() + texto.substr(1) + ". "
	if falta == 0:
		return texto + t.fim
	return texto + (t.falta_um if falta == 1 else t.falta).format({"n": falta, "degrau": tr(textos.caminhos[id if id else Partida.caminho.qual].degraus[onde + 1])})


func opcao_de_voltar() -> Dictionary:
	if Regras.ja_mudou_hoje(Partida):
		return opcao(textos.painel.so_amanha, vila.fechar_painel, false)
	return opcao(textos.painel.largar.format({"n": Regras.SAIR_CUSTA}), voltar_a_medicina)


func voltar_a_medicina() -> void:
	if not Regras.escolher(Partida, Regras.DOUTOR):
		return
	Som.falar("Narrador", textos.placa.voltou)
	vila.painel.mostrar(textos.caminhos.doutor.nome, textos.placa.voltou, [sair(textos.painel.seguir)] as Array[Dictionary])


# --- O mestre ----------------------------------------------------------------

func abrir_mestre(id: String) -> void:
	var pessoa: Node3D = gente[id]
	vila.abrir_painel()
	vila.interlocutor = pessoa
	pessoa.atento = true
	vila.gestos.aproximar(pessoa)
	if Partida.caminho.get("marcado", "") == id:
		Partida.caminho.marcado = ""  # já achou
	mestre(id, textos.caminhos[id].abre)


# "embaixo" se lê, mas ninguém diz.
func dizer(id: String, fala: String, embaixo: String, opcoes: Array[Dictionary]) -> void:
	var quem: String = textos.caminhos[id].mestre
	Som.falar(quem, fala)
	vila.gestos.falar(gente[id])
	vila.painel.mostrar(quem, fala + ("\n\n" + embaixo if embaixo else ""), opcoes)


func mestre(id: String, fala: String) -> void:
	if Partida.caminho.qual == id:
		trabalhos(id, fala)
		return
	var t: Dictionary = textos.painel
	var ficha: Dictionary = textos.caminhos[id]
	var falta := not Regras.o_que_falta(Partida, id).is_empty()
	var opcoes: Array[Dictionary] = []
	if Regras.ja_mudou_hoje(Partida):
		opcoes.append(opcao(t.so_amanha, vila.fechar_painel, false))
	else:
		opcoes.append(opcao(t.entrar if Partida.caminho.qual == Regras.DOUTOR else t.entrar_troca.format({"n": Regras.SAIR_CUSTA}), entrar.bind(id), not falta))
	opcoes.append_array(opcao_da_alianca(id))
	opcoes.append(sair(t.agora_nao))
	dizer(id, fala + " " + (ficha.falta if falta else ficha.convite), sobre(id), opcoes)


func entrar(id: String) -> void:
	if not Regras.escolher(Partida, id):
		return
	Som.tocar("sino", null, 1.0, -8.0)
	vila.perigo.policiar()
	trabalhos(id, textos.caminhos[id].entrou)


func trabalhos(id: String, fala: String, a_mais := "") -> void:
	var t: Dictionary = textos.painel
	var opcoes: Array[Dictionary] = []
	for qual: String in Regras.LISTA[id].trabalhos:
		opcoes.append(opcao_do_trabalho(id, qual))
	if id == "coronel":
		opcoes.append_array(opcao_de_candidato())
	opcoes.append_array(opcao_da_alianca(id))
	if Partida.tem_paciente() and not Partida.em_companhia():  # o consultório também é do colega
		opcoes.append(opcao(t.fechar, fechar_o_consultorio.bind(id)))
	opcoes.append(opcao_de_voltar())
	opcoes.append(sair(t.sair))
	var sobram := Regras.vezes_que_sobram(Partida)
	var tempo: String = t.serao if sobram <= 0 else t.vez_um if sobram == 1 else t.vez.format({"n": sobram})
	if Partida.em_companhia():
		tempo = t.vez_junto.format({"n": sobram})
	if not Regras.tem_tempo(Partida):
		tempo = t.sem_tempo
	dizer(id, fala, (a_mais + "\n\n" if a_mais else "") + situacao() + " " + tempo, opcoes)


# O botão mostra a conta inteira: o que custa, a chance e quanto rende em média.
func opcao_do_trabalho(id: String, qual: String) -> Dictionary:
	var t: Dictionary = textos.painel
	var ficha: Dictionary = Regras.LISTA[id].trabalhos[qual]
	var texto: String = textos.caminhos[id].trabalhos[qual].texto
	var pede: int = ficha.get("degrau", 0)
	if Regras.degrau(Partida) < pede:
		return opcao(t.so_no.format({"texto": texto, "degrau": tr(textos.caminhos[id].degraus[pede])}), vila.fechar_painel, false)
	var conta: Array[String] = []
	if ficha.get("custo", 0) > 0:
		conta.append(t.custa.format({"n": ficha.custo}))
	if ficha.get("venenos", 0) > 0:
		conta.append(t.custa_veneno)
	if ficha.has("luta"):
		conta.append(t.luta)
		return opcao(t.conta.format({"texto": texto, "conta": " · ".join(conta)}), lutar.bind(id, qual), Regras.pode_trabalhar(Partida, qual) and luta.is_empty() and vila.perigo.briga.adversario() == null)
	conta.append("%d%%" % Regras.chance(Partida, qual))
	if ficha.sim.has("dinheiro") or ficha.nao.has("dinheiro"):
		conta.append(t.media.format({"n": ("%+.1f" % Regras.media(Partida, qual)).replace(".", ",")}))
	return opcao(t.conta.format({"texto": texto, "conta": " · ".join(conta)}), trabalhar.bind(id, qual), Regras.pode_trabalhar(Partida, qual))


# A tela escurece enquanto as horas passam, e o resultado espera do outro lado.
func trabalhar(id: String, qual: String) -> void:
	if not vila.painel.visible or not Regras.pode_trabalhar(Partida, qual):
		return
	vila.painel.hide()
	Som.calar()
	await vila.escurecer(1.0)
	var antes := retrato()
	var fim := Regras.trabalhar(Partida, qual)
	passou_o_tempo()
	if Partida.dinheiro != antes.dinheiro:
		Som.tocar("moeda")
	await vila.escurecer(0.0)
	var linhas: String = textos.caminhos[id].trabalhos[qual]["sim" if fim.deu else "nao"]
	Som.falar("Narrador", linhas)
	mostrar_o_fim(id, linhas, antes, fim)


func mostrar_o_fim(id: String, texto: String, antes: Dictionary, fim: Dictionary) -> void:
	var t: Dictionary = textos.painel
	texto += "\n\n" + em_palavras(mudou(antes))
	if fim.subiu > 0:
		Som.tocar("sino", null, 1.2, -6.0)
		texto += "\n\n" + t.subiu.format({"degrau": nome_do_degrau()}) + "\n" + textos.caminhos[id].subiu[fim.subiu - 1]
	var opcoes: Array[Dictionary] = [opcao(t.outro, func() -> void: trabalhos(id, textos.caminhos[id].abre)), sair(t.sair)]
	vila.painel.mostrar(textos.caminhos[id].nome, texto, opcoes)


# Um retrato antes e outro depois: a diferença é o que o trabalho rendeu de verdade.
func retrato() -> Dictionary:
	return {"dinheiro": Partida.dinheiro, "honra": Partida.honra, "fama": Partida.fama, "suspeita": Partida.suspeita,
		"vida": Partida.vida, "venenos": Partida.mala.venenos}


func mudou(antes: Dictionary) -> Dictionary:
	var agora := retrato()
	for chave: String in agora:
		agora[chave] -= antes[chave]
	return agora


# O relógio anda como depois de uma consulta, e o próximo doente toma o lugar no alpendre.
func passou_o_tempo() -> void:
	if Partida.tem_paciente():
		vila.receber_paciente()
	else:
		vila.pacientes.hide()
		vila.objetivo.text = vila.textos.depois
	vila.andar_o_dia()
	vila.perigo.policiar()


func fechar_o_consultorio(id: String) -> void:
	Regras.fechar_o_consultorio(Partida)
	passou_o_tempo()
	trabalhos(id, textos.caminhos[id].abre, textos.painel.fechou)


# --- O trabalho que é briga --------------------------------------------------

# O homem vem pela rua, e quem decide é a luta de verdade, de vila/briga.gd.
func lutar(id: String, qual: String) -> void:
	if luta or not Regras.pode_trabalhar(Partida, qual):
		return
	Regras.pagar(Partida, qual)
	passou_o_tempo()
	vila.fechar_painel()
	var quem: CharacterBody3D = vila.perigo.briga.mandar(Regras.trabalho(Partida, qual).luta, 0, 12.0)
	if qual == "volante":
		quem.vestir(Aparencia.uniforme("soldado", 60 + Partida.dia))
	luta = {"id": id, "qual": qual, "quem": quem, "brigas": Partida.brigas.duplicate()}
	vila.noticias.text = textos.caminhos[id].trabalhos[qual].vem


func ver_a_luta() -> void:
	var como := ""
	for fim: String in FINS:
		if Partida.brigas.get(fim, 0) > luta.brigas.get(fim, 0):
			como = fim
	if como == "" and not is_instance_valid(luta.quem):
		como = "fugiu"
	if como == "" or Partida.caminho.qual != luta.id:
		if Partida.caminho.qual != luta.id:
			luta = {}
		return
	var ficha: Dictionary = textos.caminhos[luta.id]
	var qual: String = luta.qual
	luta = {}
	var antes := retrato()
	var fim := Regras.acabar(Partida, qual, como == "venceu")
	vila.perigo.policiar()
	vila.noticias.text += "\n" + ficha.trabalhos[qual]["sim" if fim.deu else "nao"] + "\n" + em_palavras(mudou(antes))
	if fim.subiu > 0:
		Som.tocar("sino", null, 1.2, -6.0)
		vila.noticias.text += "\n" + textos.painel.subiu.format({"degrau": nome_do_degrau()})


# --- O doutor na lista da Câmara ---------------------------------------------

# Aparece aqui, com o Major, e também na porta da Câmara.
func opcao_de_candidato() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var politica: GDScript = Partida.Politica
	if Partida.caminho.qual == "coronel" and politica.em_campanha(Partida) and Partida.politica.apoio == "":
		var texto: String = textos.eleicao.lancar.format({"n": politica.REGISTRO_DO_DOUTOR})
		if Regras.degrau(Partida) < politica.DEGRAU_DO_CANDIDATO:
			texto = textos.painel.so_no.format({"texto": textos.eleicao.lancar.get_slice("     ", 0), "degrau": tr(textos.caminhos.coronel.degraus[politica.DEGRAU_DO_CANDIDATO])})
		lista.append(opcao(texto, candidatar, politica.pode_se_candidatar(Partida)))
	return lista


func candidatar() -> void:
	if not Partida.Politica.candidatar(Partida):
		return
	Som.tocar("moeda")
	vila.politica.poder.mudou_a_campanha()
	vila.politica.seguir(vila.politica.textos.camara.titulo, textos.eleicao.lancou, vila.fechar_painel)


# --- O coração ---------------------------------------------------------------

func nome_do_par() -> String:
	return Vida.nome(Partida.coracao.com) if Partida.coracao.com else ""


# Serve para a placa e para o menu: em que pé está, e os dois botões da escolha.
func sobre_o_coracao() -> String:
	return como_vai_o_amor() if Partida.coracao.com else textos.namoro.estado[Partida.coracao.quer]


func abrir_coracao(disse := "") -> void:
	var t: Dictionary = textos.namoro
	var opcoes: Array[Dictionary] = []
	if Partida.coracao.quer != "sim":
		opcoes.append(opcao(t.sim, func() -> void:
			Namoro.decidir(Partida, true)
			abrir_coracao(t.disse_sim)))
	if Partida.coracao.quer != "nao":
		var livre: bool = Partida.coracao.com == ""
		opcoes.append(opcao(t.nao if livre else t.nao_pode.format({"nome": nome_do_par()}), func() -> void:
			Namoro.decidir(Partida, false)
			abrir_coracao(t.disse_nao), livre))
	opcoes.append({"texto": textos.placa.voltar, "acao": ler_a_placa, "sai": true})
	vila.painel.mostrar(textos.placa.coracao, t.pergunta + "\n\n" + (disse if disse else sobre_o_coracao()), opcoes)


# Entra na lista de vila/prosa.gd. Quem disse não, ou ainda não disse nada, só ouve falar disso com Zefa.
func opcoes_da_prosa(id: String) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var t: Dictionary = textos.namoro
	if id == "Zefa" and Partida.coracao.quer == "":
		lista.append(opcao(t.zefa, zefa_pergunta))
	elif Namoro.pode_cortejar(Partida, id):
		lista.append(opcao(t.convidar, convidar.bind(id)))
	elif Namoro.e_o_par(Partida, id):
		lista.append(opcao(t.a_dois, a_dois.bind(id, t.a_dois_fala)))
	return lista


# O que só interessa aos dois fica numa página à parte, para a lista da conversa não ficar comprida.
func a_dois(id: String, fala: String) -> void:
	var lista: Array[Dictionary] = []
	var t: Dictionary = textos.namoro
	if Partida.coracao.com == id:
		for gesto: String in Namoro.GESTOS:
			if not "gesto:" + gesto in Partida.feito_hoje:
				lista.append(opcao_do_gesto(id, gesto))
		if Partida.coracao.fase == "namoro":
			lista.append(opcao_do_pedido(id))
		elif Namoro.e_o_dia(Partida):
			lista.append(opcao(t.dia_da_capela, vila.fechar_painel, false))
		lista.append(opcao(t.terminar, pensar_em_terminar.bind(id)))
	lista.append(opcao(t.outra_coisa, func() -> void: vila.prosa.seguir(id, vila.moradas.fichas[id].cafe[Partida.dia % 2])))
	lista.append(sair(vila.prosa.textos.embora))
	vila.prosa.mostrar(id, fala, lista, vila.fechar_painel)


func opcao_do_gesto(id: String, gesto: String) -> Dictionary:
	var t: Dictionary = textos.namoro
	var conta: Array[String] = []
	if Namoro.GESTOS[gesto].has("custo"):
		conta.append(textos.painel.custa.format({"n": Namoro.GESTOS[gesto].custo}))
	if Namoro.GESTOS[gesto].has("erra"):
		conta.append("%d%%" % Partida.chance_de_convencer(id))
	conta.append(t.mais_amor.format({"n": Namoro.quanto_vale(Partida, gesto)}))
	return opcao(t.valor.format({"texto": t.gestos[gesto], "conta": " · ".join(conta)}), gesticular.bind(id, gesto), Namoro.pode_o_gesto(Partida, gesto))


func opcao_do_pedido(id: String) -> Dictionary:
	var t: Dictionary = textos.namoro
	if Partida.coracao.amor < Namoro.PARA_PEDIR:
		return opcao(t.pouco_amor.format({"n": Namoro.PARA_PEDIR}), vila.fechar_painel, false)
	if not "alianca" in Partida.itens:
		return opcao(t.sem_alianca, vila.fechar_painel, false)
	return opcao(t.pedir.format({"n": Namoro.chance_do_pedido(Partida)}), pedir.bind(id), Namoro.pode_pedir(Partida))


func zefa_pergunta() -> void:
	var t: Dictionary = textos.namoro
	var responder := func(quer: bool) -> void:
		Namoro.decidir(Partida, quer)
		vila.prosa.seguir("Zefa", t.zefa_sim if quer else t.zefa_nao)
	var opcoes: Array[Dictionary] = [opcao(t.sim, responder.bind(true)), opcao(t.nao, responder.bind(false)), sair(vila.prosa.textos.embora)]
	vila.prosa.mostrar("Zefa", t.zefa_fala, opcoes, vila.fechar_painel)


func convidar(id: String) -> void:
	if Namoro.cortejar(Partida, id):
		a_dois(id, textos.namoro.aceitou)


# Quem aprova a vida que o doutor escolheu diz isso, e quem não aprova também.
func gesticular(id: String, gesto: String) -> void:
	var t: Dictionary = textos.namoro
	var antes: int = Partida.dinheiro
	var fala: String = t.gostou[gesto] if Namoro.fazer(Partida, gesto) else t.nao_gostou
	vila.prosa.tinir(antes)
	var falas: Array[String] = [fala]
	var combina := Namoro.combina(Partida, id)
	if absf(combina) > 0.5:
		falas.append(t.aprova if combina > 0 else t.desaprova)
	a_dois(id, " ".join(falas))
	Som.falar_em_fila(vila.prosa.voz(id), falas)  # são duas gravações, uma depois da outra
	vila.noticias.text = t.medidor.format({"n": Partida.coracao.amor})


func pedir(id: String) -> void:
	var sim := Namoro.pedir(Partida)
	if sim:
		Som.tocar("sino", null, 1.2, -6.0)
	a_dois(id, textos.namoro.pedido_sim.format({"n": Namoro.NOIVADO}) if sim else textos.namoro.pedido_nao)
	vila.noticias.text = como_vai_o_amor()


func pensar_em_terminar(id: String) -> void:
	var t: Dictionary = textos.namoro
	var opcoes: Array[Dictionary] = [opcao(t.terminar_certo.format({"nome": nome_do_par()}), terminar.bind(id)),
		{"texto": t.terminar_nao, "acao": vila.fechar_painel, "sai": true}]
	vila.prosa.mostrar(id, t.terminar_fala, opcoes, vila.fechar_painel)


func terminar(id: String) -> void:
	Namoro.terminar(Partida, "terminou")
	vila.despedir_falando(vila.prosa.boneco(id), vila.prosa.voz(id), textos.namoro.terminou)
	morar_junto()
	arrumar()


# Gaudêncio vende a aliança a quem está de namoro. Longe dali, só o ourives de Serra Dourada.
func opcao_da_alianca(id: String) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	if id == "comerciante" and Partida.coracao.fase == "namoro" and not "alianca" in Partida.itens:
		lista.append(opcao(textos.painel.alianca.format({"n": ALIANCA}), func() -> void:
			if Partida.dinheiro < ALIANCA or "alianca" in Partida.itens:
				return
			Partida.dinheiro -= ALIANCA
			Partida.itens.append("alianca")
			Som.tocar("moeda")
			mestre(id, textos.painel.alianca_sim), Partida.dinheiro >= ALIANCA))
	return lista


func falar_em_casa() -> void:
	var falas: Array = textos.namoro.em_casa
	vila.prosa.solta(Partida.coracao.com, falas[Partida.dia % falas.size()], par)


# --- A capela ----------------------------------------------------------------

func subir_ao_altar() -> void:
	if altar == null or vila.conversando:
		return
	var t: Dictionary = textos.namoro
	vila.abrir_painel()
	await vila.escurecer(1.0)
	var jogador: CharacterBody3D = vila.jogador
	jogador.global_position = ALTAR + Vector3(-0.55, 0.05, 0)
	jogador.velocity = Vector3.ZERO
	jogador.boneco.rotation.y = PI
	vila.gestos.filmar(Transform3D(Basis.IDENTITY, ALTAR + Vector3(3.0, 1.9, -0.7)).looking_at(ALTAR + Vector3.UP * 1.1), 1.4, 0.0)
	await vila.escurecer(0.0)
	var fala: String = t.padre.format({"nome": nome_do_par()})
	Som.falar("Padre Elias", fala)
	var opcoes: Array[Dictionary] = [opcao(t.aceito, casar), {"texto": t.esperar, "acao": vila.fechar_painel, "sai": true}]
	vila.painel.mostrar(t.altar_titulo, t.altar + "\n\n\"" + fala + "\"", opcoes)


func casar() -> void:
	if not Namoro.e_o_dia(Partida):
		return
	var t: Dictionary = textos.namoro
	Namoro.casar(Partida)
	Partida.guardar()
	Som.tocar("sino", null, 1.0, -4.0)
	vila.painel.hide()
	await vila.cartao(t.cartao, t.cartao_embaixo.format({"nome": nome_do_par()}), "", 4.0)
	if not is_inside_tree():
		return
	vila.noticias.text = t.casou
	morar_junto()
	arrumar()
	vila.fechar_painel()
