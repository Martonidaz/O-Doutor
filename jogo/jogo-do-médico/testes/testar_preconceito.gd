extends SceneTree
# As contas do personagem criado, do preconceito e dos afetos, sem abrir a vila.
#   godot --headless --path . --fixed-fps 60 --script res://testes/testar_preconceito.gd

const Criacao = preload("res://regras/criacao.gd")
const Dupla = preload("res://regras/dupla.gd")

var falhas := 0
var p: Node
var Preconceito: GDScript
var Afetos: GDScript
var Vida: GDScript


func _init() -> void:
	testar.call_deferred()


func conferir(nome: String, passou: bool) -> void:
	print("ok     " if passou else "FALHOU ", nome)
	if not passou:
		falhas += 1


# Uma pessoa criada com aquele tom de pele, aquele peso e aquele sexo.
func criar(pele := 4, peso := 0.0, quem := Dupla.ELE, origem := "botica") -> void:
	p.comecar(quem, Dupla.NOMES, {"origem": origem, "corpo": Criacao.corpo_novo(quem).merged({"pele": pele, "peso": peso}, true), "cabelo": "cheio"})


func testar() -> void:
	p = root.get_node("Partida")
	p.arquivo = "user://teste_preconceito/partida.save"
	p.visitas_ligadas = false
	Preconceito = load("res://regras/preconceito.gd")
	Afetos = load("res://regras/afetos.gd")
	Vida = load("res://regras/vida.gd")
	testar_corpo()
	testar_grau()
	testar_mudar()
	testar_consultorio()
	testar_noites()
	testar_afetos()
	testar_textos()
	p.apagar(1)
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func testar_corpo() -> void:
	conferir("sem corpo continua sem corpo", Criacao.limpar({}) == {} and Criacao.limpar(null) == {} and Criacao.limpar([3]) == {})
	var torto := Criacao.limpar({"pele": 99, "altura": "x", "peso": NAN, "nariz": 50, "olhos": "nada", "cabelo": "6b4526"})
	conferir("um corpo estragado vira um corpo possível", torto.pele == 9 and torto.altura == 1.79 and torto.peso == 0.0 and torto.nariz == 1.25 and torto.olhos == Criacao.OLHOS[0] and torto.cabelo == "6b4526")
	p.comecar()
	conferir("sem ficha, a partida é a de sempre", p.relacoes.origem == "" and not p.aparencia.has("corpo") and p.intimidade.is_empty())
	criar(8, 1.0, Dupla.ELA, "enfermaria")
	conferir("quem foi criada tem o corpo escolhido", p.e_ela() and p.aparencia.corpo.pele == 8 and p.aparencia.cabelo == "cheio")
	conferir("o irmão tem a pele parecida, e a altura dele", p.dupla.outro.aparencia.corpo.pele == 7 and p.dupla.outro.aparencia.corpo.altura == 1.79)
	conferir("o passado ensina e traz gente", p.pontos.values().max() >= 8 and p.afinidade("Tonho") == 8)
	p.guardar()
	p.comecar()
	conferir("a partida guardada lembra do corpo e do passado", p.carregar() and p.aparencia.corpo.pele == 8 and p.relacoes.origem == "enfermaria")
	for origem: String in Criacao.ORIGENS:
		for quem: String in Criacao.ORIGENS[origem].gente:
			if not p.vivo(quem):
				conferir("%s existe, no passado %s" % [quem, origem], false)


func testar_grau() -> void:
	p.comecar()
	conferir("com Bento ninguém desconfia", ["Honorio", "Firmino", "Belmira", "Osorio"].all(func(quem: String) -> bool: return Preconceito.estado(p, quem) == ""))
	p.comecar(Dupla.ELA, Dupla.NOMES, {"origem": "teresa"})
	conferir("com Teresa, Firmino não aceita mulher na medicina", Preconceito.motivo(p, "Firmino") == "sexo" and Preconceito.estado(p, "Firmino") == "aberto")
	conferir("e Luzia e Zefa a recebem melhor", p.afinidade("Luzia") > 8 and p.afinidade("Zefa") > 12)
	conferir("quem não tem preconceito não muda", Preconceito.estado(p, "Rita") == "")
	var antes := -1
	for pele in Criacao.TONS:
		criar(pele)
		var agora: int = Preconceito.grau(p, "Honorio", "cor")
		if agora < antes or pele <= 3 and agora != 0:
			conferir("o preconceito de cor só sobe com o tom", false)
		antes = agora
	conferir("do tom mais escuro, o coronel desconfia o máximo dele", antes == 85)
	criar(4, 1.0)
	conferir("Osório repara em quem pesa mais", Preconceito.motivo(p, "Osorio") == "gordo")
	criar(4, -1.0)
	conferir("e Belmira em quem pesa menos", Preconceito.motivo(p, "Belmira") == "magro")
	criar(9)
	conferir("quem desconfia se deixa convencer menos", p.chance_do_jeito("convencer", "Belmira") < p.chance_do_jeito("convencer", "Neves"))
	p.trocar_de_protagonista()
	conferir("com o outro irmão na mão, vale o corpo dele", Preconceito.motivo(p, "Firmino") == "sexo")


func testar_mudar() -> void:
	criar(9)
	p.recados.clear()
	conferir("melhorar um pouco não é notícia", Preconceito.mudar(p, "Belmira", "cor", -5) == "")
	conferir("passar do meio traz uma desculpa", Preconceito.mudar(p, "Belmira", "cor", -10) == "desculpa" and Preconceito.quem_deve(p) == {"quem": "Belmira", "motivo": "cor"})
	conferir("e daí em diante ela não provoca", not Preconceito.vai_provocar(p, "Belmira"))
	var fama: int = p.fama
	var efeito: Dictionary = Preconceito.responder(p, "Belmira", "cor", Preconceito.DESCULPA, "aceitar")
	conferir("aceitar aproxima", efeito.deu and p.afinidade("Belmira") > 0)
	Preconceito.anunciar(p, "Belmira", "cor", Preconceito.mudar(p, "Belmira", "cor", -60))
	conferir("quem aprende fala bem de você", p.fama > fama and "preconceito:aprendeu:Belmira:cor" in p.recados and Preconceito.estado(p, "Belmira") == "")
	conferir("e não deve mais nada", Preconceito.quem_deve(p).is_empty())
	conferir("o coronel só se cala", Preconceito.mudar(p, "Honorio", "cor", -100) == "calou" and Preconceito.grau(p, "Honorio", "cor") == 40)
	conferir("e não pede desculpa nunca", Preconceito.quem_deve(p).is_empty())
	conferir("o excesso não fica guardado", Preconceito.mudar(p, "Honorio", "cor", 5) == "" and Preconceito.grau(p, "Honorio", "cor") == 45)
	Preconceito.provocou(p, "Perpetua")
	conferir("uma piada por vez", not Preconceito.vai_provocar(p, "Perpetua"))
	p.intimidade.Rita = 30
	conferir("quem gosta de você compra a briga", Preconceito.defensor(p, "cor") == "Rita")


func testar_consultorio() -> void:
	criar(9)
	p.casos_ligados = true
	var vez := {"tipo": "doente", "doenca": "", "fase": 1, "riscadas": [], "volta": false}
	conferir("Belmira recusa antes da consulta", Preconceito.na_consulta(p, "Belmira", vez) == "cor")
	conferir("a criança não tem culpa de nada", Preconceito.na_consulta(p, "Chico", vez) == "")
	conferir("nem quem veio só pedir um favor", Preconceito.na_consulta(p, "Belmira", vez.merged({"tipo": "pedido"}, true)) == "")
	var ficha: int = Vida.posicao_na_fila("Belmira")
	p.fila.erase(ficha)
	p.fila.push_front(ficha)
	var quantos: int = p.atendidos_hoje
	Preconceito.mandar_embora(p, "Belmira", "cor", "maleita", vez)
	conferir("quem vai embora gasta a vez", p.atendidos_hoje == quantos + 1 and p.fila[0] != ficha)
	p.dormir()
	conferir("e amanhã é a primeira da fila", p.fila[0] == ficha and p.atendimento().get("humilde", "") == "cor" and p.atendimento().doenca == "maleita")
	var antes: int = Preconceito.grau(p, "Belmira", "cor")
	Preconceito.voltou(p, "Belmira", "cor")
	conferir("voltar custa o orgulho dela", Preconceito.grau(p, "Belmira", "cor") == antes - 22)
	# Cada resposta, muitas vezes: as que dependem da sorte mostram os dois lados.
	for como: String in Preconceito.NO_CONSULTORIO:
		var vistos := {}
		for vezes in 200:
			p.relacoes.mudou = {}
			vistos[Preconceito.responder(p, "Belmira", "cor", Preconceito.NO_CONSULTORIO, como).deu] = true
		conferir("%s tem %d fins" % [como, vistos.size()], vistos.size() == (2 if Preconceito.NO_CONSULTORIO[como].has("nao") else 1))
	p.casos_ligados = false


func testar_noites() -> void:
	criar(9)
	var caso := {"paciente": "Belmira", "acao": "tratar", "desfecho": "certo", "descoberto": false}
	var antes: int = Preconceito.grau(p, "Belmira", "cor")
	Preconceito.noticia(p, caso)
	conferir("curar diminui a desconfiança", Preconceito.grau(p, "Belmira", "cor") < antes)
	Preconceito.noticia(p, caso.merged({"desfecho": "veneno"}, true))
	conferir("envenenar aumenta", Preconceito.grau(p, "Belmira", "cor") > antes - 18)
	p.fama = 90
	p.honra = 60
	for noite in 60:
		Preconceito.amanhecer(p)
	conferir("com nome bom na praça, os que podem mudar mudam sozinhos, devagar", Preconceito.estado(p, "Belmira") == "" and Preconceito.grau(p, "Honorio", "cor") == 40)


func testar_afetos() -> void:
	p.comecar()
	conferir("Juca suspira por Rita", Afetos.de(p, "Juca").any(func(afeto: Dictionary) -> bool: return afeto.por == "Rita" and afeto.tipo == "ama"))
	p.intimidade = {}
	p.aproximar("Honorio", 20)
	conferir("agradar o coronel agrada quem o bajula", p.afinidade("Ambrosio") > 0 and p.afinidade("Januario") > 0)
	conferir("o eco não dá a volta na vila", p.afinidade("Zulmira") == 0)
	p.intimidade = {}
	p.aproximar("Juca", 20)
	conferir("e quem tem despeito não gosta", p.afinidade("Bastiao") < 0)
	var amor: Dictionary = Afetos.de(p, "Tiao").filter(func(afeto: Dictionary) -> bool: return afeto.tipo == "ama")[0]
	conferir("não se leva recado de amor que ninguém contou", not Afetos.pode_levar(p, amor))
	p.relacoes.sabe.append(Afetos.chave(amor))
	conferir("depois de ouvir, dá", Afetos.pode_levar(p, amor))
	var antes: int = Vida.laco(p, "Tiao", "Socorro")
	p.pontos["oratoria"] = 9999
	p.fama = 100
	p.honra = 100
	var deu: bool = Afetos.levar(p, amor)
	conferir("o recado mexe com os dois", Vida.laco(p, "Tiao", "Socorro") == antes + (24 if deu else -4))
	conferir("e não se leva outro no mesmo dia", not Afetos.pode_levar(p, amor))
	p.povo.gente.Socorro.estado = "casado"
	conferir("amor calado acaba quando um dos dois casa", not Afetos.vale(p, amor))
	p.comecar()
	p.fama = 95
	for noite in 40:
		Afetos.amanhecer(p)
	conferir("a fama traz os puxa-sacos", p.relacoes.puxa.size() >= 3 and "afeto:chegou:" + p.relacoes.puxa[0] in p.avisos)
	conferir("que vivem elogiando", p.sentimento(p.relacoes.puxa[0]) == "bajula")
	p.fama = 20
	Afetos.amanhecer(p)
	conferir("e leva embora quando acaba", p.relacoes.puxa.is_empty())


# Todo mundo que as regras citam existe, e toda fala que elas pedem está escrita.
func testar_textos() -> void:
	p.comecar()
	var t: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/preconceito.json"))
	var faltam := []
	for motivo: String in Preconceito.GENTE:
		for quem: String in Preconceito.GENTE[motivo].keys() + Preconceito.DEFENSORES[motivo]:
			if not p.vivo(quem) or not (Vida.ler().gente.has(quem) or p.intimidade.has(quem)):
				faltam.append(quem)
		for quem: String in Preconceito.DEFENSORES[motivo]:
			if not t.rua.fins.defensor.has(quem):
				faltam.append("defensor " + quem)
		for como: String in Preconceito.NO_CONSULTORIO:
			if not t.consulta.respostas[motivo].has(como):
				faltam.append(motivo + " " + como)
		for lugar: Dictionary in [t.consulta.chega, t.rua.fala, t.desculpa.fala]:
			if not lugar[motivo].has("qualquer"):
				faltam.append("qualquer " + motivo)
		if not (t.consulta.volta.has(motivo) and t.avisos.aprendeu.has(motivo) and t.rua.fins.firme.has(motivo)):
			faltam.append(motivo)
	for afeto: Dictionary in Afetos.ler().afetos:
		if not Afetos.TIPOS.has(afeto.tipo) or not Afetos.ler().livro.has(afeto.tipo) or not Vida.ler().gente.has(afeto.quem) and not Vida.ler().vindos.has(afeto.quem) or not Vida.ler().gente.has(afeto.por) and not Vida.ler().vindos.has(afeto.por):
			faltam.append(afeto.quem + ">" + afeto.por)
	conferir("nenhuma fala nem pessoa falta %s" % [faltam], faltam.is_empty())
