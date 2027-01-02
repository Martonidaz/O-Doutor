extends RefCounted
# Eleições da Câmara, o que cada governo muda e o complô dos coronéis.
# Só contas, para dar para testar sem abrir o jogo. Tudo o que muda mora em Partida.politica,
# e o que se lê está em textos/politica.json.

const CORONEIS: Array[String] = ["Honorio", "Teodorico", "Hermengarda", "Florencio"]
const BODE := "Barao"
const BENTO := "Bento"  # o próprio doutor, quando o caminho dele é o de coronel: regras/caminhos.gd
const Caminhos = preload("res://regras/caminhos.gd")

# As turmas de votantes. A chave é o dono da turma, e "mortos" são os nomes que estão também no cemitério.
# Em janeiro de 1881 a Lei Saraiva exigiu ler e provar a renda, e quase ninguém pôde mais votar: é a coluna "depois".
const BLOCOS := {
	"Juca": {"votos": 9, "depois": 0},
	"Zefa": {"votos": 8, "depois": 0},
	"Elias": {"votos": 8, "depois": 1},
	"Nicolau": {"votos": 5, "depois": 2},
	"Salustiano": {"votos": 5, "depois": 1},
	"mortos": {"votos": 6, "depois": 3},
}
const ANO_DA_LEI := 1881
# Com quantos pontos cada um começa em cada turma. Quem não está na lista começa com zero.
const COMECO := {
	"Juca": {"Honorio": 14, "Barao": 4},
	"Zefa": {"Teodorico": 8},
	"Elias": {"Hermengarda": 10},
	"Nicolau": {"Florencio": 10},
	"Salustiano": {"Florencio": 4, "Teodorico": 2, "Barao": 6},
	"mortos": {"Honorio": 16},
}
const DE_QUEM_GOVERNA := 6  # quem está na cadeira começa na frente em toda turma

const PRIMEIRA := 10  # o dia da primeira eleição
const CAMPANHA := 5  # dias de campanha
const PERIODO := 14  # dias entre uma eleição e outra
# A "temperatura" da conta dos votos: 10 pontos a mais valem 2,7 vezes a chance.
const TEMPERATURA := 10.0

const PRECO_DO_VOTO := 2  # moedas
const PESQUISA := 3
const REGISTRO := 6  # para o bode entrar na lista
const REGISTRO_DO_DOUTOR := 30
const DEGRAU_DO_CANDIDATO := 2  # do caminho de coronel
const FEITOS_DA_VITORIA := 8  # ganhar a Câmara vale por oito dias de mando
const NA_PESQUISA := 10  # pessoas ouvidas
const NA_URNA := 5  # papéis que entram juntos
const RISCO_DA_URNA := 35  # em cem
const RISCO_DA_COMPRA := 20

# O discurso: quantos pontos cada tema dá em cada turma, para uma palavra de peso 10.
const TEMAS := {
	"agua": {"Zefa": 8, "Juca": 5, "Nicolau": -3},
	"ordem": {"Nicolau": 7, "Elias": 4, "Juca": -4},
	"progresso": {"Salustiano": 8, "Nicolau": 4, "Elias": -5},
	"cabresto": {},  # não pede voto para ninguém: solta os que estão presos
}

# O que cada governo muda. Quem não tem a chave não muda nada.
# "preco" e "imposto" multiplicam. "doentes" e "esquece" somam, por noite. "ladrao" e "assalto" multiplicam a chance da rua.
const GOVERNOS := {
	"Bento": {"doentes": 1, "imposto": 0.5, "esquece": 5},
	"Honorio": {"preco": 1.1, "esquece": -4, "ladrao": 0},
	"Teodorico": {"doentes": 1, "esquece": 5, "assalto": 2},
	"Hermengarda": {"doentes": 1, "povo": 0.6},
	"Florencio": {"preco": 1.15, "imposto": 1.5, "jornal": true},
	"Barao": {"preco": 0.9, "imposto": 0.0},
}
# O presente de quem ganhou com a sua ajuda.
const PRESENTES := {"Honorio": "patente", "Teodorico": "berrante", "Hermengarda": "bengala_do_finado",
	"Florencio": "jornal_emoldurado", "Barao": "sineta"}

# --- O complô ---
const ODEIA := 25  # daqui para cima, o coronel entra no complô
const SUSSURRO := 25
const BOICOTE := 50
const DENUNCIA := 75
const JURI := 100
const POR_NOITE := 15.0  # o complô não cresce mais do que isto
const ESFRIA := 12  # por noite, quando sobra menos de dois
const PROVAS := 2
const PRESENTE := 25  # moedas
const JURADOS: Array[String] = ["Juca", "Zefa", "Elias", "Nicolau", "Salustiano"]
const PRESSAO := 20.0  # o que os coronéis já disseram no ouvido de cada jurado


static func nova() -> Dictionary:
	return {
		"governo": "", "desde": 0, "proxima": PRIMEIRA,
		"pontos": {}, "apoio": "", "bode": false, "mortos": "", "livres": [],  # a campanha de agora
		"ultima": {}, "recados": [], "historia": [],
		"complo": {"forca": 0.0, "provas": 0, "discordia": 0, "fase": 0, "juri": 0},
	}


# --- O calendário ------------------------------------------------------------

# Do fim de 1878 ao epílogo a história anda aos saltos de anos. Enquanto isso a Câmara fica quieta.
static func calada(partida: Object) -> bool:
	return "cena_lembranca" in partida.marcas and not "cena_epilogo" in partida.marcas


static func dias_ate(partida: Object) -> int:
	return int(partida.politica.proxima) - partida.dia


# "juri", "calada", "votacao", "campanha", "governa" ou "fechada", nesta ordem de importância.
static func fase(partida: Object) -> String:
	var politica: Dictionary = partida.politica
	if politica.complo.juri == partida.dia:
		return "juri"
	if calada(partida):
		return "calada"
	if not politica.pontos.is_empty():
		return "votacao" if dias_ate(partida) <= 0 else "campanha"
	return "governa" if politica.governo else "fechada"


static func em_campanha(partida: Object) -> bool:
	return not calada(partida) and not partida.politica.pontos.is_empty()


static func votos_de(bloco: String, partida: Object) -> int:
	if bloco == "mortos" and partida.politica.mortos == "riscados":
		return 0
	return BLOCOS[bloco].depois if partida.ano >= ANO_DA_LEI else BLOCOS[bloco].votos


static func total_de_votos(partida: Object) -> int:
	var soma := 0
	for bloco: String in BLOCOS:
		soma += votos_de(bloco, partida)
	return soma


static func candidatos(partida: Object) -> Array[String]:
	var lista: Array[String] = CORONEIS.duplicate()
	if partida.politica.bode:
		lista.append(BODE)
	if partida.politica.get("bento", false):
		lista.append(BENTO)
	return lista


static func abrir_campanha(partida: Object) -> void:
	var politica: Dictionary = partida.politica
	politica.pontos = {}
	politica.apoio = ""
	politica.bode = politica.governo == BODE  # quem governa não precisa se registrar outra vez
	politica.mortos = ""
	politica.livres = []
	politica.bento = politica.governo == BENTO and (dono_da_campanha(partida) != partida.quem_sou or partida.caminho.qual == "coronel")
	if politica.bento:
		politica.apoio = BENTO  # quem está na cadeira pede voto para si
	for bloco: String in BLOCOS:
		politica.pontos[bloco] = {}
		for quem: String in CORONEIS + [BODE, BENTO]:
			politica.pontos[bloco][quem] = float(COMECO[bloco].get(quem, 0) + (DE_QUEM_GOVERNA if quem == politica.governo else 0))


# --- De pontos a votos -------------------------------------------------------

# A parte de cada candidato numa turma, de 0 a 1. A soma dá sempre 1.
# Cada um vale e^(pontos / 10), e a sua parte é esse valor dividido pela soma de todos.
static func partes(bloco: String, partida: Object) -> Dictionary:
	var pesos := {}
	var soma := 0.0
	for quem in candidatos(partida):
		pesos[quem] = exp(partida.politica.pontos[bloco][quem] / TEMPERATURA)
		soma += pesos[quem]
	for quem: String in pesos:
		pesos[quem] /= soma
	return pesos


static func quem_lidera(bloco: String, partida: Object) -> String:
	var melhor := ""
	var pontos: Dictionary = partida.politica.pontos[bloco]
	for quem in candidatos(partida):
		if melhor == "" or pontos[quem] > pontos[melhor]:
			melhor = quem
	return melhor


# Para escrever no painel: "firme" (mais de 60%), "pende" (mais de 35%) ou "dividido".
static func como_esta(bloco: String, partida: Object) -> String:
	var parte: float = partes(bloco, partida)[quem_lidera(bloco, partida)]
	return "firme" if parte > 0.6 else "pende" if parte > 0.35 else "dividido"


static func mudar(bloco: String, quem: String, quanto: float, partida: Object) -> void:
	partida.politica.pontos[bloco][quem] += quanto


# Uma roleta: anda pelas fatias até a sorte acabar.
static func sortear(fatias: Dictionary, sorte: float) -> String:
	var ultimo := ""
	for quem: String in fatias:
		ultimo = quem
		sorte -= fatias[quem]
		if sorte < 0:
			break
	return ultimo


# --- O que o doutor faz ------------------------------------------------------

# Quanto a palavra dele pesa. No começo do jogo dá uns 10.
static func palavra(partida: Object) -> float:
	return 5.0 + partida.fama / 20.0 + 2.0 * partida.nivel("oratoria")


static func apoiar(quem: String, partida: Object) -> bool:
	var politica: Dictionary = partida.politica
	if not em_campanha(partida) or politica.apoio != "" or not quem in candidatos(partida):
		return false
	politica.apoio = quem
	for bloco in JURADOS:
		# Quem gosta de você ouve mais. Quem não gosta quase não ouve.
		mudar(bloco, quem, 0.6 * palavra(partida) * (100 + partida.afinidade(bloco)) / 100.0, partida)
	for outro in CORONEIS:
		partida.aproximar(outro, 10 if outro == quem else -6)
	return true


static func registrar_bode(partida: Object) -> bool:
	if not em_campanha(partida) or partida.politica.bode or partida.dinheiro < REGISTRO:
		return false
	partida.dinheiro -= REGISTRO
	partida.politica.bode = true
	partida.aplicar({"dinheiro": 0, "honra": 0, "fama": 2})
	return true


# O doutor em pessoa. Precisa mandar em alguma coisa antes, e não pode ter dado a palavra a outro.
static func pode_se_candidatar(partida: Object) -> bool:
	return em_campanha(partida) and partida.politica.apoio == "" and partida.dinheiro >= REGISTRO_DO_DOUTOR \
		and partida.caminho.qual == "coronel" and Caminhos.degrau(partida) >= DEGRAU_DO_CANDIDATO


static func candidatar(partida: Object) -> bool:
	if not pode_se_candidatar(partida):
		return false
	partida.dinheiro -= REGISTRO_DO_DOUTOR
	partida.politica.bento = true
	partida.politica.de = partida.quem_sou
	partida.politica.apoio = BENTO
	for bloco: String in BLOCOS:  # uma campanha começada antes desta versão não tinha o nome dele
		partida.politica.pontos[bloco].get_or_add(BENTO, 0.0)
	for bloco in JURADOS:
		mudar(bloco, BENTO, 0.4 * palavra(partida) * (100 + partida.afinidade(bloco)) / 100.0, partida)
	for outro in CORONEIS:
		partida.aproximar(outro, -8)  # agora é concorrência
	return true


static func preco_da_turma(bloco: String, partida: Object) -> int:
	return votos_de(bloco, partida) * PRECO_DO_VOTO


# Uma vez por dia com cada turma.
static func pode_pedir(bloco: String, partida: Object) -> bool:
	return em_campanha(partida) and votos_de(bloco, partida) > 0 and not "voto:" + bloco in partida.feito_hoje


# "como" é "convencer", "comprar", "medo" ou "livrar". Devolve se deu certo.
static func pedir(bloco: String, como: String, partida: Object) -> bool:
	var politica: Dictionary = partida.politica
	if not pode_pedir(bloco, partida) or (politica.apoio == "" and como != "livrar"):
		return false
	if como == "comprar" and partida.dinheiro < preco_da_turma(bloco, partida):
		return false
	partida.feito_hoje.append("voto:" + bloco)
	match como:
		"convencer":
			if not partida.convencer(bloco):
				return false
			mudar(bloco, politica.apoio, 0.7 * palavra(partida), partida)
			partida.aproximar(bloco, 2)
		"comprar":
			partida.dinheiro -= preco_da_turma(bloco, partida)
			mudar(bloco, politica.apoio, 15, partida)
			partida.aplicar({"dinheiro": 0, "honra": -6, "fama": 0})
			partida.levantar_suspeita(8, "suborno")
			if partida.urna.randf() * 100 < RISCO_DA_COMPRA:
				partida.aplicar({"dinheiro": 0, "honra": 0, "fama": -5})
		"medo":
			partida.aproximar(bloco, -8)
			if not partida.intimidar(bloco):
				return false
			mudar(bloco, politica.apoio, 13, partida)
		"livrar":
			var dono := quem_lidera(bloco, partida)
			for quem: String in politica.pontos[bloco]:
				politica.pontos[bloco][quem] *= 0.4  # todos mais perto de zero é todos mais perto do empate
			partida.aproximar(dono, -6)
			if not bloco in politica.livres:  # soltar duas vezes a mesma turma não é honra em dobro
				politica.livres.append(bloco)
				partida.aplicar({"dinheiro": 0, "honra": 3, "fama": 0})
				partida.aproximar(bloco, 5)
	return true


# Devolve se o povo gostou. Quem fala mal só colhe a parte ruim do tema.
static func discursar(tema: String, partida: Object) -> bool:
	var politica: Dictionary = partida.politica
	partida.feito_hoje.append("discurso")
	var gostou: bool = partida.convencer()
	if tema == "cabresto":
		for quem in CORONEIS:
			partida.aproximar(quem, -4)
			if gostou:
				politica.pontos.Juca[quem] *= 0.5
				politica.pontos.mortos[quem] *= 0.5
		partida.aplicar({"dinheiro": 0, "honra": 3 if gostou else 1, "fama": 2 if gostou else 0})
		return gostou
	for bloco: String in TEMAS[tema]:
		var quanto: float = TEMAS[tema][bloco] * palavra(partida) / 10.0
		if gostou or quanto < 0:
			mudar(bloco, politica.apoio, quanto, partida)
	partida.aplicar({"dinheiro": 0, "honra": 0, "fama": 2 if gostou else -1})
	return gostou


static func riscar_mortos(partida: Object) -> void:
	var dono := quem_lidera("mortos", partida)
	partida.politica.mortos = "riscados"
	partida.aplicar({"dinheiro": 0, "honra": 6, "fama": 0})
	partida.aproximar(dono, -15)


static func falar_pelos_mortos(partida: Object) -> void:
	partida.politica.mortos = "alistados"
	mudar("mortos", partida.politica.apoio, 30, partida)
	partida.aplicar({"dinheiro": 0, "honra": -8, "fama": 0})
	partida.levantar_suspeita(10)


# Pergunta a dez vivos, um de cada vez. É uma amostra: erra por sorte,
# e erra também por costume, porque os mortos votam e não respondem.
static func pesquisar(partida: Object) -> Dictionary:
	partida.dinheiro -= PESQUISA
	partida.feito_hoje.append("pesquisa")
	var turmas := {}
	var vivos := 0.0
	for bloco in JURADOS:
		vivos += votos_de(bloco, partida)
	for bloco in JURADOS:
		turmas[bloco] = votos_de(bloco, partida) / vivos
	var respostas := {}
	for quem in candidatos(partida):
		respostas[quem] = 0
	for i in NA_PESQUISA:
		respostas[sortear(partes(sortear(turmas, partida.urna.randf()), partida), partida.urna.randf())] += 1
	return respostas


# --- A votação ---------------------------------------------------------------

# "voto" é o candidato do doutor, ou "" para quem não votou. Muda o governo e devolve o que a apuração vai mostrar:
# votos por candidato, os papéis na ordem em que saem da caixa, total, vencedor, empate e anulada.
static func apurar(partida: Object, voto := "", gravida := false, presente := true) -> Dictionary:
	var politica: Dictionary = partida.politica
	var papeis: Array[String] = []
	for bloco: String in BLOCOS:
		var fatias := partes(bloco, partida)
		for i in votos_de(bloco, partida):
			papeis.append(sortear(fatias, partida.urna.randf()))
	if voto:
		papeis.append(voto)
		if not "cena_epilogo" in partida.marcas:
			partida.aplicar({"dinheiro": 0, "honra": -1, "fama": 0})  # votou com o nome de um morto
	var anulada := false
	if gravida:
		partida.aplicar({"dinheiro": 0, "honra": -12, "fama": 0})
		anulada = partida.urna.randf() * 100 < RISCO_DA_URNA
		if anulada:
			partida.levantar_suspeita(35)
			partida.aplicar({"dinheiro": 0, "honra": 0, "fama": -6})
		else:
			for i in NA_URNA:
				papeis.append(politica.apoio)
	var votos := {}
	for quem in candidatos(partida):
		votos[quem] = papeis.count(quem)
	var maior: int = votos.values().max()
	var na_frente: Array = votos.keys().filter(func(quem: String) -> bool: return votos[quem] == maior)
	var vencedor: String = na_frente[0]
	if politica.governo in na_frente:
		vencedor = politica.governo  # quem preside a mesa desempata
	for i in range(papeis.size() - 1, 0, -1):  # embaralha: a caixa não guarda ordem
		var j: int = partida.urna.randi_range(0, i)
		var troca := papeis[i]
		papeis[i] = papeis[j]
		papeis[j] = troca
	var conta := {"votos": votos, "papeis": papeis, "total": papeis.size(), "vencedor": vencedor,
		"empate": na_frente.size() > 1, "anulada": anulada, "apoio": politica.apoio, "presente": presente, "dia": partida.dia}
	politica.ultima = conta
	if politica.apoio == BENTO:
		colher_os_votos(partida)
	elif politica.apoio == vencedor:
		partida.aproximar(vencedor, 20)
		partida.aplicar({"dinheiro": 0, "honra": 0, "fama": 5})
		if not PRESENTES[vencedor] in partida.itens:
			partida.itens.append(PRESENTES[vencedor])
	elif politica.apoio:
		partida.aproximar(vencedor, -10)
		partida.aproximar(politica.apoio, 10)  # perder junto também aproxima
	empossar(vencedor, partida)
	politica.pontos = {}
	politica.bento = false
	politica.proxima = partida.dia + PERIODO
	return conta


# Com mais de um doutor na vila, o candidato pode ser o outro. "" é o dono da partida.
static func dono_da_campanha(partida: Object) -> String:
	return partida.politica.get("de", "")


# Ganhar ou perder pesa em quem se candidatou, e não em quem contou os votos. Vale uma vez só.
static func colher_os_votos(partida: Object) -> void:
	var conta: Dictionary = partida.politica.ultima
	if conta.get("apoio", "") != BENTO or conta.get("colhida", false) or dono_da_campanha(partida) != partida.quem_sou:
		return
	conta.colhida = true
	if conta.vencedor != BENTO:
		partida.aplicar({"dinheiro": 0, "honra": 0, "fama": -4})
		return
	partida.aplicar({"dinheiro": 0, "honra": 0, "fama": 10})
	partida.caminho.feitos.coronel = Caminhos.feitos(partida, "coronel") + FEITOS_DA_VITORIA
	conta.subiu = Caminhos.subir(partida)


static func empossar(quem: String, partida: Object) -> void:
	partida.marcas = partida.marcas.filter(func(marca: String) -> bool: return not marca.begins_with("governo_"))
	partida.marcas.append("governo_" + quem)
	if partida.politica.governo != quem:
		partida.politica.desde = partida.dia
	partida.politica.governo = quem
	partida.anotar("governo_" + quem)


# --- O que o governo muda ----------------------------------------------------

static func muda(chave: String, senao: Variant, partida: Object) -> Variant:
	return GOVERNOS.get(partida.politica.governo, {}).get(chave, senao)


static func preco(moedas: int, partida: Object) -> int:
	var vezes: float = muda("preco", 1.0, partida) - (0.05 if "sineta" in partida.itens else 0.0)
	return maxi(mini(moedas, 1), roundi(moedas * vezes))


static func doentes(partida: Object) -> int:
	return muda("doentes", 0, partida) - (1 if partida.politica.complo.fase >= BOICOTE else 0)


static func imposto(valor: int, partida: Object) -> int:
	return ceili(valor * muda("imposto", 1.0, partida))


# --- O complô ----------------------------------------------------------------

# De 0 a 100. É a afinidade ao contrário, mais o que o doutor fez contra o bolso de cada um.
static func odio(quem: String, partida: Object) -> int:
	var quanto: int = -partida.afinidade(quem)
	if quem == "Honorio":
		quanto += 20 if "politica_denunciou" in partida.marcas else 0
		quanto += 10 if "mapa_publico" in partida.marcas else 0
	if partida.fama >= 70 and partida.afinidade(quem) < 15:
		quanto += 10  # quem não é amigo se incomoda com quem é querido
	return clampi(quanto, 0, 100)


static func membros(partida: Object) -> Array[String]:
	return CORONEIS.filter(func(quem: String) -> bool: return odio(quem, partida) >= ODEIA)


# Quanto o complô anda nesta noite: a soma dos ódios dividida por 8, e pela briga entre eles.
static func passo(partida: Object) -> float:
	var lista := membros(partida)
	if lista.size() < 2:  # um homem sozinho com raiva é só um homem com raiva
		return -ESFRIA
	var soma := 0
	for quem in lista:
		soma += odio(quem, partida)
	return minf(soma / 8.0 / (1 + partida.politica.complo.discordia), POR_NOITE)


static func reunidos(partida: Object) -> bool:
	return partida.politica.complo.forca >= SUSSURRO and membros(partida).size() >= 2


static func chance_de_escutar(partida: Object) -> int:
	return mini(40 + 10 * partida.nivel("animais"), 95)


static func escutar(partida: Object) -> bool:
	var chance := chance_de_escutar(partida)
	partida.feito_hoje.append("janela")
	partida.praticar("animais", partida.PONTOS_POR_USO)
	if partida.urna.randf() * 100 < chance:
		partida.politica.complo.provas = mini(partida.politica.complo.provas + 1, PROVAS)
		return true
	partida.levantar_suspeita(10)
	partida.politica.complo.forca += 5
	return false


static func denunciar(partida: Object) -> void:
	var inimigos := membros(partida)
	partida.aplicar({"dinheiro": 0, "honra": 6, "fama": 8})
	for quem in inimigos:
		partida.aproximar(quem, -10)
	partida.levantar_suspeita(-20)
	acabar(partida, "complo_desfeito")
	partida.politica.complo.discordia = 3  # quem ouviu o que o outro dizia não janta com ele tão cedo


static func acabar(partida: Object, marca: String) -> void:
	for outra: String in ["complo_desfeito", "complo_venceu"]:
		partida.marcas.erase(outra)
	partida.marcas.append(marca)
	partida.politica.complo.forca = 0.0 if marca == "complo_desfeito" else 40.0
	partida.politica.complo.fase = 0 if marca == "complo_desfeito" else SUSSURRO
	partida.politica.complo.provas = 0
	partida.politica.complo.juri = 0


# Uma tentativa de paz por dia com cada um.
static func pedir_paz(quem: String, partida: Object) -> bool:
	partida.feito_hoje.append("paz:" + quem)
	if partida.urna.randf() * 100 >= partida.chance_do_jeito("convencer", quem):
		partida.praticar("oratoria", partida.PONTOS_POR_USO)
		return false
	partida.praticar("oratoria", partida.PONTOS_POR_USO)
	partida.aproximar(quem, 20)
	return true


static func dar_presente(quem: String, partida: Object) -> bool:
	if partida.dinheiro < PRESENTE or "presente:" + quem in partida.feito_hoje:
		return false
	partida.dinheiro -= PRESENTE
	partida.feito_hoje.append("presente:" + quem)
	partida.aproximar(quem, 25)
	return true


static func intrigar(quem: String, partida: Object) -> bool:
	partida.feito_hoje.append("intriga")
	if partida.urna.randf() * 100 < partida.chance_do_jeito("mentir", quem):
		partida.politica.complo.discordia += 1
		partida.praticar("oratoria", partida.PONTOS_POR_USO)
		return true
	partida.aproximar(quem, -10)
	partida.politica.complo.forca += 8
	return false


# --- O júri ------------------------------------------------------------------

# O que cada argumento soma na cabeça de cada jurado. "deu" só importa para o riso e o medo.
static func argumento(qual: String, deu: bool, partida: Object) -> int:
	match qual:
		"caderno":
			return roundi(40.0 * partida.acertos / partida.tratados - 10) if partida.tratados >= 5 else 0
		"cartas":
			return 18 * partida.politica.complo.provas
		"povo":
			return mini(partida.fieis.size() * 6 + partida.aliados().size() * 4, 30)
		"riso":
			return 25 if deu else -15
	return 25 if deu else -20


# Tenta o argumento e devolve os pontos dele.
static func argumentar(qual: String, partida: Object) -> int:
	var deu := true
	if qual == "riso":
		deu = partida.convencer()
	elif qual == "medo":
		deu = partida.intimidar()  # custa honra mesmo quando funciona
	return argumento(qual, deu, partida)


# A chance, de 0 a 1, de este jurado dizer "inocente": a curva em S, 1 / (1 + e^(-x / 25)).
static func chance_do_jurado(quem: String, argumentos: int, partida: Object) -> float:
	var x: float = partida.afinidade(quem) + partida.honra / 3.0 + argumentos - PRESSAO
	return 1.0 / (1.0 + exp(-x / 25.0))


# Devolve o voto de cada um: {"Juca": true, ...}. São precisos três.
static func julgar(argumentos: int, partida: Object) -> Dictionary:
	var votos := {}
	for quem in JURADOS:
		votos[quem] = partida.urna.randf() < chance_do_jurado(quem, argumentos, partida)
	if votos.values().count(true) >= 3:
		var inimigos := membros(partida)
		acabar(partida, "complo_desfeito")
		partida.aplicar({"dinheiro": 0, "honra": 5, "fama": 10})
		for quem in inimigos:
			if partida.afinidade(quem) < -20:
				partida.aproximar(quem, -20 - partida.afinidade(quem))  # perderam, e fingem que esqueceram
	else:
		perder(partida)
	return votos


static func perder(partida: Object) -> void:
	acabar(partida, "complo_venceu")
	partida.aplicar({"dinheiro": 0, "honra": 0, "fama": -15})


# --- A noite -----------------------------------------------------------------

static func amanhecer(partida: Object) -> void:
	var politica: Dictionary = partida.politica
	politica.recados = []
	seguir_a_historia(partida)
	if politica.governo:
		viver_o_governo(partida)
	if calada(partida):
		politica.pontos = {}
		politica.complo.juri = 0
		return
	andar_a_eleicao(partida)
	andar_o_complo(partida)


# A história conta duas trocas de governo: 1880, em que Honório volta, e 1885, em que ele perde por três votos.
static func seguir_a_historia(partida: Object) -> void:
	var politica: Dictionary = partida.politica
	if "cena_eleicao" in partida.marcas and not "1880" in politica.historia:
		politica.historia.append("1880")
		if not "cena_capela" in partida.marcas and politica.governo != "Honorio":
			empossar("Honorio", partida)
			recado("honorio_80", {}, partida)
	if "cena_capela" in partida.marcas and not "1885" in politica.historia:
		politica.historia.append("1885")
		if "politica_denunciou" in partida.marcas:
			var melhor := "Teodorico"
			for quem: String in ["Hermengarda", "Florencio"]:
				if partida.afinidade(quem) > partida.afinidade(melhor):
					melhor = quem
			empossar(melhor, partida)
			recado("mudou", {"quem": melhor}, partida)


static func viver_o_governo(partida: Object) -> void:
	if muda("jornal", false, partida):
		var bem: bool = partida.afinidade("Florencio") >= 0
		partida.aplicar({"dinheiro": 0, "honra": 0, "fama": 1 if bem else -2})
		if (partida.dia - int(partida.politica.desde)) % 4 == 1:  # a notícia não se repete todo dia
			recado("jornal_bem" if bem else "jornal_mal", {}, partida)


static func andar_a_eleicao(partida: Object) -> void:
	var politica: Dictionary = partida.politica
	if politica.pontos.is_empty():
		if dias_ate(partida) < 0:  # uma partida antiga, ou a volta depois da história
			politica.proxima = partida.dia + CAMPANHA
		if dias_ate(partida) <= CAMPANHA:
			abrir_campanha(partida)
			recado("abriu", {"dias": dias_ate(partida)}, partida)
		return
	if dias_ate(partida) < 0:  # passou o dia e o doutor não foi
		var conta := apurar(partida, "", false, false)
		recado("sem_voce", {"quem": conta.vencedor, "votos": conta.votos[conta.vencedor], "total": conta.total}, partida)
		return
	pedir_dos_outros(partida)
	if dias_ate(partida) <= 1:
		recado("hoje" if dias_ate(partida) == 0 else "amanha", {}, partida)


# De noite, um dos outros candidatos também trabalha. Se o seu está na frente em alguma turma, é lá que ele bate.
static func pedir_dos_outros(partida: Object) -> void:
	var apoio: String = partida.politica.apoio
	var outros := CORONEIS.filter(func(quem: String) -> bool: return quem != apoio)
	var quem: String = outros[partida.urna.randi() % outros.size()]
	var turmas := BLOCOS.keys().filter(func(bloco: String) -> bool: return votos_de(bloco, partida) > 0)
	var suas := turmas.filter(func(bloco: String) -> bool: return apoio != "" and quem_lidera(bloco, partida) == apoio)
	if not suas.is_empty():
		turmas = suas
	var bloco: String = turmas[partida.urna.randi() % turmas.size()]
	mudar(bloco, quem, partida.urna.randi_range(6, 14) if apoio else partida.urna.randi_range(3, 8), partida)
	recado("campanha_mortos" if bloco == "mortos" else "campanha", {"quem": quem, "bloco": bloco}, partida)


static func andar_o_complo(partida: Object) -> void:
	var complo: Dictionary = partida.politica.complo
	if complo.juri > 0 and complo.juri < partida.dia:  # foi chamado e não apareceu
		perder(partida)
		partida.levantar_suspeita(100)
		recado("revelia", {}, partida)
		return
	if complo.discordia > 0 and partida.dia % 4 == 0:
		complo.discordia -= 1
	var antes: int = complo.fase
	complo.forca = clampf(complo.forca + passo(partida), 0.0, 100.0)
	complo.fase = 0
	for degrau: int in [SUSSURRO, BOICOTE, DENUNCIA, JURI]:
		if complo.forca >= degrau:
			complo.fase = degrau
	if complo.fase >= BOICOTE:
		partida.aplicar({"dinheiro": 0, "honra": 0, "fama": -1})
	if complo.fase > antes:
		match int(complo.fase):
			SUSSURRO:
				recado("sussurro", {}, partida)
			BOICOTE:
				recado("boicote", {}, partida)
			DENUNCIA:
				partida.levantar_suspeita(30)
				recado("denuncia", {}, partida)
			JURI:
				complo.juri = partida.dia
				recado("juri", {}, partida)
	elif complo.fase == 0 and antes > 0:
		recado("desfez" if complo.discordia > 0 else "esfriou", {}, partida)


static func recado(chave: String, dados: Dictionary, partida: Object) -> void:
	partida.politica.recados.append({"chave": chave, "dados": dados})
