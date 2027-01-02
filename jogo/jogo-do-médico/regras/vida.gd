extends RefCounted
# A vida dos moradores: o que o tempo faz com cada um enquanto o médico dorme.
# Só regras e números, para dar para testar sem abrir o jogo. Tudo fica guardado em Partida.povo.
# Quem é quem está em textos/vida.json. O que se vê na rua está em vila/vida.gd.
#
# Cada noite dormida vale uma quinzena de vida: com um dia por noite, ninguém veria uma gravidez até o fim.
# A idade segue a folhinha: quando a história pula anos, todo mundo envelhece junto.

const Calendario = preload("res://regras/calendario.gd")
const Sentimentos = preload("res://regras/sentimentos.gd")
const Missoes = preload("res://regras/missoes.gd")
const Afetos = preload("res://regras/afetos.gd")

const ARQUIVO := "res://textos/vida.json"
const DIAS_POR_QUINZENA := 15
const QUINZENAS_POR_ANO := 24.0

# --- Corpo
const GRAVIDEZ := 18  # quinzenas: nove meses
const CHANCE_DE_GRAVIDEZ := 0.05  # por quinzena, para quem é casada e tem idade
const IDADE_FERTIL := Vector2i(18, 39)
const VOLTA_DO_PESO := 0.08  # quanto o corpo anda, por quinzena, na direção do peso que a vida pede
const BALANCO_DO_PESO := 0.012  # o tanto que muda por acaso
const NOTA_SE_PESO := 0.12  # daqui em diante a vila repara

# --- Morte: a lei de Gompertz. O risco dobra a cada nove anos, mais ou menos.
const RISCO_AOS_30 := 0.004  # por ano
const SUBIDA_DO_RISCO := 0.075

# --- Laços, de -100 a 100
const PUXA := 0.10  # quanto o laço anda, por quinzena, na direção da afinidade de opinião
const ACASO_DO_LACO := 5.0
const TETO_DO_LACO := 60.0  # dois que pensam igual em tudo chegam aqui
const BRIGADOS := -35
const PAZ := 0  # uma rixa só acaba, e só pode virar notícia de novo, depois de voltar até aqui
const CHANCE_DE_BRIGA := 0.2  # por dia, se há quem não se suporte
const APAIXONADOS := 40
const CHANCE_DE_NAMORO := 0.035  # por par e por quinzena
const NOIVADO := 4  # noites entre a notícia do namoro e o casamento
const LUTO := 6  # quinzenas

# --- Quem vai e quem vem
const CHANCE_DE_PARTIR := {"seca": 0.07, "verde": 0.03}  # por quinzena, na vila inteira
const CASAS_DEMAIS := 4  # com tantas casas vazias sobra trabalho e roçado, e ninguém mais quer ir
const PROMESSA_DE_FICAR := 40  # quinzenas que o morador convencido espera antes de pensar nisso outra vez
const DESCANSO_DA_CASA := 2  # quinzenas vazia antes de aparecer alguém
const CHANCE_DE_CHEGAR := 0.6
const NOTICIAS_POR_MANHA := 2
const PAGINAS := 40  # quantas novidades o livro guarda

# A medicina leva estes para a capital em vez de enterrar, e a história precisa deles.
const NAO_SAEM: Array[String] = ["Tonho", "Luzia", "Januario", "Tiao", "Filo", "Iria", "Venancio", "Belmira", "Osorio"]

static var tudo := {}


static func ler() -> Dictionary:
	if tudo.is_empty():
		tudo = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO))
	return tudo


# O que não muda numa pessoa: nascimento, ofício, opiniões e a dor de cada um.
static func ficha(id: String) -> Dictionary:
	if ler().vindos.has(id):
		return tudo.vindos[id].vida
	return tudo.gente.get(id, {})


static func costume(id: String, lista: Array) -> Variant:
	return lista[Sentimentos.costume(id, lista.size())]


# --- Começar -----------------------------------------------------------------

static func nova(p: Object) -> Dictionary:
	var povo := {"ate": p.data, "gente": {}, "lacos": {}, "foram": {}, "vagas": {}, "novidades": [], "cenas": [],
		"noivos": [{"quem": "Filo", "com": "", "falta": 5}], "quinzenas": 0, "rixas": []}
	var moradores: Dictionary = ler().gente
	for id: String in moradores:
		povo.gente[id] = pessoa(moradores[id])
	# Quem pensa ao contrário já não se dava antes de o doutor chegar: isso não é notícia.
	for a: String in moradores:
		for b: String in moradores:
			if a < b and alvo_do_laco(p, a, b) <= BRIGADOS:
				povo.rixas.append(chave(a, b))
	return povo


static func pessoa(quem: Dictionary) -> Dictionary:
	return {"estado": quem.estado, "com": "", "peso": 0.0, "avisado": 0.0, "gravida": 0, "filhos": [], "luto": 0, "fica": 0, "mora": ""}


# Uma partida de antes deste sistema começa a contar daqui.
static func garantir(p: Object) -> Dictionary:
	if p.povo.is_empty():
		p.povo = nova(p)
	return p.povo


# --- Perguntas ---------------------------------------------------------------

# Está viva e mora aqui? Pergunta também à medicina, que tem a lista dela de quem morreu, e à história.
static func mora(p: Object, id: String) -> bool:
	if p.povo.get("foram", {}).has(id) or "obitos" in p and id in p.get("obitos") or id.to_lower() + "_morreu" in p.marcas:
		return false
	return not ler().vindos.has(id) or p.povo.get("gente", {}).has(id)


static func moradores(p: Object) -> Array:
	return p.povo.gente.keys().filter(func(id: String) -> bool: return mora(p, id))


static func idade(p: Object, id: String) -> int:
	return p.ano - int(ficha(id).nasceu)


# O laço entre dois é um número só, então a chave é a mesma nos dois sentidos.
static func chave(a: String, b: String) -> String:
	return a + "|" + b if a < b else b + "|" + a


# Para onde o laço anda sozinho: o que os dois pensam, mais o que um sente pelo outro (regras/afetos.gd).
static func alvo_do_laco(p: Object, a: String, b: String) -> float:
	return clampf(afinidade_de_ideias(a, b) + (Afetos.no_laco(p, a, b) if "relacoes" in p else 0), -90.0, 90.0)


static func laco(p: Object, a: String, b: String) -> int:
	return roundi(p.povo.lacos.get(chave(a, b), alvo_do_laco(p, a, b)))


static func mudar_laco(p: Object, a: String, b: String, quanto: float) -> void:
	p.povo.lacos[chave(a, b)] = clampf(p.povo.lacos.get(chave(a, b), alvo_do_laco(p, a, b)) + quanto, -100.0, 100.0)


# As opiniões de cada um são uma flecha com três medidas: igreja, coronel e ciência.
# O cosseno do ângulo entre duas flechas vale 1 se apontam para o mesmo lado e -1 se apontam ao contrário.
static func afinidade_de_ideias(a: String, b: String) -> float:
	var va: Array = ficha(a).opina
	var vb: Array = ficha(b).opina
	var u := Vector3(va[0], va[1], va[2])
	var v := Vector3(vb[0], vb[1], vb[2])
	if u.is_zero_approx() or v.is_zero_approx():
		return 0.0  # quem não tem opinião não concorda nem discorda
	return TETO_DO_LACO * u.dot(v) / (u.length() * v.length())


# De quem o jogo ainda precisa agora: caso pendente, notícia de hoje, vez na fila, favor, inimigo ou devoto do doutor.
static func ocupado(p: Object, id: String) -> bool:
	if p.favor != "" and not ler().vindos.has(id) or id in p.inimigos or id in p.fieis or p.juras.has(id):
		return true
	if Missoes.precisam_de(p, id):
		return true
	if posicao_na_fila(id) in p.fila.slice(0, p.vagas):
		return true
	return (p.pendentes + p.noticias).any(func(caso: Dictionary) -> bool: return caso.paciente == id)


static var pacientes: Array = []


# O número da ficha de cada paciente em textos/consulta.json, ou -1 para quem nunca adoece no consultório.
static func posicao_na_fila(id: String) -> int:
	if pacientes.is_empty():
		pacientes = JSON.parse_string(FileAccess.get_file_as_string("res://textos/consulta.json")).pacientes.map(
			func(ficha_: Dictionary) -> String: return ficha_.id)
	return pacientes.find(id)


# As fichas de quem ainda mora aqui. É com elas que se embaralha a fila do consultório.
static func fichas_da_vila(p: Object) -> Array:
	posicao_na_fila("")
	return range(pacientes.size()).filter(func(i: int) -> bool: return mora(p, pacientes[i]))


# Pedidos que só fazem sentido enquanto a pessoa é solteira.
const SO_SOLTEIROS := {"vestido_da_filo": ["Filo"], "bilhete_do_juca": ["Juca", "Rita"], "carta_de_amor": ["Bastiao", "Rita"]}


# O favor ainda vale? Precisa haver quem pede e quem recebe.
static func favor_vale(p: Object, favor: Dictionary) -> bool:
	if not mora(p, favor.quem) or favor.leva_a != null and not mora(p, favor.leva_a):
		return false
	return sao_solteiros(p, favor.id)


static func sao_solteiros(p: Object, pedido: String) -> bool:
	return SO_SOLTEIROS.get(pedido, []).all(func(id: String) -> bool:
		return p.povo.is_empty() or p.povo.gente[id].estado == "solteiro")


# Os da história não morrem de velhos nem vão embora.
static func livre(p: Object, id: String) -> bool:
	return not ficha(id).get("fica", false) and not id in NAO_SAEM and not ficha(id).has("parte") and not ocupado(p, id)


static func em_cena(p: Object, id: String) -> bool:
	if e_do_doutor(p, id):
		return true  # quem namora o doutor não noiva com outro, não parte e não morre de velho
	return p.povo.cenas.any(func(cena: Dictionary) -> bool: return cena.quem == id or cena.get("com", "") == id) \
		or p.povo.noivos.any(func(par: Dictionary) -> bool: return par.quem == id or par.com == id)


# Quem namora ou casou com um dos dois irmãos: as contas são de regras/namoro.gd.
static func e_do_doutor(p: Object, id: String) -> bool:
	return "coracao" in p and p.get("coracao").com == id or "dupla" in p and p.get("dupla").outro.coracao.com == id


# O que a pessoa responde quando perguntam o que dói: o que ela vive agora vale mais que a dor antiga.
static func dor(p: Object, id: String) -> String:
	var dela: Dictionary = p.povo.gente[id]
	var estados: Dictionary = ler().estados
	if p.povo.cenas.any(func(cena: Dictionary) -> bool: return cena.tipo == "partida" and cena.quem == id):
		return costume(id, estados.partida)
	if dela.luto > 0:
		return costume(id, estados.luto)
	if dela.gravida > 0:
		return costume(id, estados.gravida)
	if dela.estado == "casado" and (dela.com != "" or id == "Filo"):
		return costume(id, estados.casado)
	if p.povo.lacos.keys().any(func(par: String) -> bool: return id in par.split("|") and p.povo.lacos[par] <= BRIGADOS):
		return costume(id, estados.brigado)
	return ficha(id).dor


# Como o paciente chega ao consultório. Filó não pode querer casar no sábado depois de casada.
static func chegada(p: Object, paciente: Dictionary) -> String:
	if paciente.has("chegada_casada") and p.povo.gente[paciente.id].estado == "casado":
		return paciente.chegada_casada
	return paciente.chegada


# --- A conversa de dois moradores --------------------------------------------

# O assunto em que os dois têm opinião mais forte. Devolve as falas na ordem, começando por "a".
static func conversa(a: String, b: String) -> Array:
	for dupla: Dictionary in ler().duplas:
		if dupla.quem == [a, b]:
			return dupla.falas
	var temas: Array = ler().opinioes.keys()
	var forca := func(i: int) -> float: return absf(ficha(a).opina[i]) * 2 + absf(ficha(b).opina[i])
	var melhor := 0
	for i in temas.size():
		if ficha(a).opina[i] != 0 and (ficha(a).opina[melhor] == 0 or forca.call(i) > forca.call(melhor)):
			melhor = i
	var de_a: float = ficha(a).opina[melhor]
	var de_b: float = ficha(b).opina[melhor]
	if de_a == 0:
		return []
	var combina := de_a * de_b >= 0
	var replicas: Dictionary = ler().replicas
	var falas := [opiniao(a, temas[melhor], de_a), costume(b, replicas.concorda if combina else replicas.discorda)]
	if de_b != 0:
		falas = [falas[0], opiniao(b, temas[melhor], de_b), costume(a, replicas.concorda if combina else replicas.discorda)]
	falas.append(costume(a if falas.size() % 2 == 0 else b, replicas.fecha_bem if combina else replicas.fecha_mal))
	return falas


static func opiniao(id: String, tema: String, quanto: float) -> String:
	return costume(id, ler().opinioes[tema]["a" if quanto > 0 else "contra"])


# --- As contas do tempo ------------------------------------------------------

# O risco de morrer num ano, aos tantos anos. exp cresce sempre na mesma proporção.
static func risco_por_ano(anos: int) -> float:
	return minf(RISCO_AOS_30 * exp(SUBIDA_DO_RISCO * (anos - 30)), 0.9)


# Escapar do ano é escapar das 24 quinzenas dele, uma atrás da outra. Por isso a raiz, e não a divisão.
static func risco_por_quinzena(anos: int) -> float:
	return 1.0 - pow(1.0 - risco_por_ano(anos), 1.0 / QUINZENAS_POR_ANO)


# O peso que a vida pede: 0 é o do começo do jogo, 0,1 é um décimo a mais de largura.
static func peso_pedido(p: Object, id: String) -> float:
	var dela: Dictionary = p.povo.gente[id]
	var pede := -0.12 if p.ano < 1880 else 0.08  # na seca falta comida
	pede += 0.08 if dela.estado == "casado" else 0.0
	pede -= 0.12 if dela.luto > 0 else 0.0
	# Cada corpo é um: a mesma pessoa tende sempre para o mesmo lado.
	return pede + 0.05 * (Sentimentos.costume(id, 7) - 3)


# --- A noite -----------------------------------------------------------------

static func amanhecer(p: Object) -> void:
	var povo := garantir(p)
	var quinzenas := maxi(1, floori((p.data - int(povo.ate)) / float(DIAS_POR_QUINZENA)))
	povo.ate = p.data
	var contadas: int = povo.novidades.size()
	fechar_cenas(p)
	for i in quinzenas:
		passar_quinzena(p, i == quinzenas - 1)
	avisar(p, povo.novidades.slice(mini(contadas, povo.novidades.size())))
	if povo.novidades.size() > PAGINAS:
		povo.novidades = povo.novidades.slice(-PAGINAS)
	var daqui := fichas_da_vila(p)
	p.fila.assign(p.fila.filter(func(i: int) -> bool: return i in daqui))
	if p.fila.is_empty():
		p.fila = p.embaralhar(daqui)


# As mais importantes primeiro, e só duas: o resto está no livro da vila.
static func avisar(p: Object, novas: Array) -> void:
	var ordem := ["casa_hoje", "morreu", "quer_partir", "chega", "nasceu", "familia_partiu", "casou", "partiu"]
	novas.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return posmod(ordem.find(a.tipo), 99) < posmod(ordem.find(b.tipo), 99))
	for nova_: Dictionary in novas.slice(0, NOTICIAS_POR_MANHA):
		p.avisos.append(nova_.texto)


# O que ficou de ontem se resolve sozinho, com ou sem o doutor.
static func fechar_cenas(p: Object) -> void:
	for cena: Dictionary in p.povo.cenas.duplicate():
		match cena.tipo:
			"partida":
				if not ocupado(p, cena.quem):  # o doutor pode ter lhe dado o que esperar
					sair(p, cena.quem, "partiu")
			"casamento":
				casar(p, cena.quem, cena.com)
	# Quem morreu esta noite nas mãos do doutor ainda vai ser velado hoje.
	p.povo.cenas = p.povo.cenas.filter(func(cena: Dictionary) -> bool: return cena.get("data", 0) == p.data)


# "visivel" é a última quinzena: só ela põe gente na rua esperando o doutor. As outras acontecem longe dos olhos.
static func passar_quinzena(p: Object, visivel: bool) -> void:
	p.povo.quinzenas += 1
	for id: String in moradores(p):
		viver_quinzena(p, id, visivel)
	andar_lacos(p)
	noivar(p, visivel)
	brigar(p, visivel)
	partir(p, visivel)
	chegar(p, visivel)


static func viver_quinzena(p: Object, id: String, visivel: bool) -> void:
	var dado: RandomNumberGenerator = p.destino
	var dela: Dictionary = p.povo.gente[id]
	dela.luto = maxi(0, dela.luto - 1)
	dela.fica = maxi(0, dela.fica - 1)
	# Um passo na direção do peso pedido e um tropeço ao acaso.
	dela.peso = clampf(dela.peso + VOLTA_DO_PESO * (peso_pedido(p, id) - dela.peso) + dado.randfn(0.0, BALANCO_DO_PESO), -0.25, 0.3)
	if absf(dela.peso - dela.avisado) >= NOTA_SE_PESO:
		contar(p, "emagreceu" if dela.peso < dela.avisado else "engordou_ela" if ficha(id).ela else "engordou", id)
		dela.avisado = dela.peso
	if dela.gravida > 0:
		dela.gravida -= 1
		if dela.gravida == 0:
			nascer(p, id)
	elif pode_engravidar(p, id) and dado.randf() < CHANCE_DE_GRAVIDEZ:
		dela.gravida = GRAVIDEZ
		contar(p, "engravidou", id)
	if livre(p, id) and not em_cena(p, id) and dela.gravida == 0 and dado.randf() < risco_por_quinzena(idade(p, id)):
		sair(p, id, "morreu", visivel)


static func pode_engravidar(p: Object, id: String) -> bool:
	var dela: Dictionary = p.povo.gente[id]
	var anos := idade(p, id)
	return ficha(id).ela and ficha(id).get("filhos", true) and dela.estado == "casado" and dela.filhos.size() < 4 and not e_do_doutor(p, id) \
		and anos >= IDADE_FERTIL.x and anos <= IDADE_FERTIL.y


static func nascer(p: Object, id: String) -> void:
	var dado: RandomNumberGenerator = p.destino
	var textos: Dictionary = ler().textos.criancas
	var menina := dado.randf() < 0.49  # nascem 105 meninos para cada 100 meninas
	var nome: String = textos["ela" if menina else "ele"][dado.randi() % 6]
	var filho := {"nome": nome, "nasceu": p.data, "ela": menina}
	p.povo.gente[id].filhos.append(filho)
	var outro: String = p.povo.gente[id].com
	if outro != "":
		p.povo.gente[outro].filhos.append(filho)
	contar(p, "nasceu", id, "", {"crianca": textos["fala_dela" if menina else "fala_de"].format({"nome": nome})})


# --- Entre eles --------------------------------------------------------------

# Cada laço anda um pedaço do caminho até a afinidade de ideias e balança um pouco por acaso.
# São muitos pares, então só os que já saíram do lugar ficam guardados.
static func andar_lacos(p: Object) -> void:
	var gente := moradores(p)
	for k in gente.size():  # tantos encontros por quinzena quantos são os moradores
		var a: String = gente[k]
		var b: String = gente[p.destino.randi() % gente.size()]
		if a == b:
			continue
		var par := chave(a, b)
		mudar_laco(p, a, b, PUXA * (alvo_do_laco(p, a, b) - laco(p, a, b)) + p.destino.randfn(0.0, ACASO_DO_LACO))
		# Dois limites em vez de um: com um só, um laço que treme em volta dele viraria notícia toda noite.
		if laco(p, a, b) <= BRIGADOS and not par in p.povo.rixas:
			p.povo.rixas.append(par)
			contar(p, "brigou", a, b)
		elif laco(p, a, b) >= PAZ:
			p.povo.rixas.erase(par)


# Dois que não se suportam acabam se encontrando. Na rua, uma briga por dia basta.
static func brigar(p: Object, visivel: bool) -> void:
	if not visivel or p.destino.randf() >= CHANCE_DE_BRIGA:
		return
	var pares: Array = p.povo.lacos.keys().filter(func(par: String) -> bool:
		return p.povo.lacos[par] <= BRIGADOS and Array(par.split("|")).all(func(id: String) -> bool:
			return mora(p, id) and pode_ir_a_rua(id) and not em_cena(p, id) and not ocupado(p, id)))
	if pares.is_empty():
		return
	var par: PackedStringArray = pares[p.destino.randi() % pares.size()].split("|")
	p.povo.cenas.append({"tipo": "briga", "quem": par[0], "com": par[1]})


# Quem não tem boneco próprio na rua: só para estes a vila arma encontros.
static func pode_ir_a_rua(id: String) -> bool:
	return not id in ["Juca", "Zefa", "Honorio", "Nicolau", "Celeste", "Elias", "Salustiano", "Ze", "vizinho_30"]


# Fizeram as pazes, de verdade ou por enquanto.
static func fazer_as_pazes(p: Object, a: String, b: String) -> void:
	mudar_laco(p, a, b, 45)
	contar(p, "pazes", a, b)


static func podem_casar(p: Object, a: String, b: String) -> bool:
	for id: String in [a, b]:
		var dele: Dictionary = p.povo.gente[id]
		if not ficha(id).get("casa_se", false) or not dele.estado in ["solteiro", "viuvo"] or dele.luto > 0 or em_cena(p, id) or idade(p, id) < 18:
			return false
	var diferenca := absi(idade(p, a) - idade(p, b))
	return ficha(a).ela != ficha(b).ela and diferenca <= 16 and laco(p, a, b) >= APAIXONADOS \
		and not (ficha(a).get("fica", false) and ficha(b).get("fica", false))


static func noivar(p: Object, visivel: bool) -> void:
	for par: Dictionary in p.povo.noivos.duplicate():
		if par.quem in SO_SOLTEIROS.get(p.favor, []):
			continue  # o doutor ainda está com o vestido debaixo do braço
		par.falta -= 1
		if not mora(p, par.quem) or par.com != "" and not mora(p, par.com):
			p.povo.noivos.erase(par)
		elif par.falta <= 0:
			p.povo.noivos.erase(par)
			if visivel:
				contar(p, "casa_hoje", par.quem, par.com)
				p.povo.cenas.append({"tipo": "casamento", "quem": par.quem, "com": par.com})
			else:
				casar(p, par.quem, par.com)
	if not p.povo.noivos.is_empty():
		return  # um namoro de cada vez, para a vila dar conta dos comentários
	# O bilhete que o doutor levou de Juca a Rita vale mais que a sorte.
	if "juca_e_rita" in p.marcas and podem_casar_sem_laco(p, "Juca", "Rita"):
		mudar_laco(p, "Juca", "Rita", 60)
		comecar_namoro(p, "Juca", "Rita")
		return
	var solteiros := moradores(p).filter(func(id: String) -> bool: return ficha(id).get("casa_se", false))
	for i in solteiros.size():
		for j in range(i + 1, solteiros.size()):
			if podem_casar(p, solteiros[i], solteiros[j]) and p.destino.randf() < CHANCE_DE_NAMORO:
				comecar_namoro(p, solteiros[i], solteiros[j])
				return


static func podem_casar_sem_laco(p: Object, a: String, b: String) -> bool:
	return [a, b].all(func(id: String) -> bool:
		return mora(p, id) and p.povo.gente[id].estado in ["solteiro", "viuvo"] and not em_cena(p, id))


static func comecar_namoro(p: Object, a: String, b: String) -> void:
	p.povo.noivos.append({"quem": a, "com": b, "falta": NOIVADO})
	contar(p, "namoro", a, b)


# Quem não é da história muda para a casa do outro. Se os dois são livres, ela muda para a dele.
static func casar(p: Object, a: String, b: String) -> void:
	if not mora(p, a) or b != "" and not mora(p, b):
		return
	p.povo.gente[a].estado = "casado"
	p.povo.gente[a].com = b
	contar(p, "casou", a, b)
	if a == "Filo" and not "filo_casou" in p.marcas:
		p.marcas.append("filo_casou")  # o fim da história pergunta
	if b == "":
		return  # o noivo é de fora da vila, e não tem ficha
	p.povo.gente[b].estado = "casado"
	p.povo.gente[b].com = a
	mudar_laco(p, a, b, 30)
	var muda := a if ficha(b).get("fica", false) or not ficha(a).get("fica", false) and ficha(a).ela else b
	esvaziar(p, muda)
	p.povo.gente[muda].mora = b if muda == a else a


# --- Ir embora e chegar ------------------------------------------------------

# O número da casa de quem tem casa própria, ou -1 para quem mora com alguém.
static func casa_de(p: Object, id: String) -> int:
	if p.povo.get("gente", {}).get(id, {}).get("mora", "") != "":
		return -1
	if p.povo.get("casas", {}).has(id):
		return p.povo.casas[id]
	return int(id.get_slice("_", 1)) if id.begins_with("vizinho_") else int(casas_do_comeco().get(id, -1))


static var primeiras := {}


static func casas_do_comeco() -> Dictionary:
	if primeiras.is_empty():
		var antigos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/moradas.json")).moradores
		for id: String in antigos:
			primeiras[id] = int(antigos[id].casa)
	return primeiras


static func esvaziar(p: Object, id: String) -> void:
	var casa := casa_de(p, id)
	if casa >= 0:
		p.povo.vagas[str(casa)] = 0


static func sair(p: Object, id: String, como: String, visivel := false) -> void:
	var dela: Dictionary = garantir(p).gente.get_or_add(id, pessoa(ficha(id)))
	var outro: String = dela.com
	if como == "partiu" and outro != "" and mora(p, outro) and livre(p, outro):
		dela.com = ""
		p.povo.gente[outro].com = ""
		sair(p, outro, como)  # casal vai junto
		outro = ""
	# Quem mora na casa de quem saiu passa a ser o dono dela.
	var herdeiro := ""
	for id_: String in moradores(p):
		if p.povo.gente[id_].mora == id:
			herdeiro = id_
	var casa := casa_de(p, id)
	if herdeiro != "" and mora(p, herdeiro):
		p.povo.gente[herdeiro].mora = ""
		p.povo.get_or_add("casas", {})[herdeiro] = casa
	else:
		esvaziar(p, id)
	p.povo.foram[id] = {"como": como, "data": p.data, "idade": idade(p, id)}
	contar(p, "morreu" if como == "morreu" and visivel else "morreu_longe" if como == "morreu" else "partiu", id)
	if como == "morreu" and visivel:
		p.povo.cenas.append({"tipo": "velorio", "quem": id, "data": p.data})
	if outro != "" and mora(p, outro):
		p.povo.gente[outro].merge({"estado": "viuvo", "com": "", "luto": LUTO}, true)
	# Os amigos também ficam de luto, por menos tempo.
	for amigo: String in moradores(p):
		if como == "morreu" and laco(p, id, amigo) >= 45 and p.povo.gente[amigo].luto == 0:
			p.povo.gente[amigo].luto = 2
	p.esquecer(id)


static func partir(p: Object, visivel: bool) -> void:
	# A primeira casa a ficar vazia é a da família da rua de trás: a vila nova começa cedo para todos.
	if mora(p, "vizinho_30") and p.povo.gente.has("vizinho_30") and p.povo.quinzenas >= int(ficha("vizinho_30").parte):
		p.povo.foram["vizinho_30"] = {"como": "partiu", "data": p.data, "idade": idade(p, "vizinho_30")}
		p.povo.vagas["30"] = 0
		contar(p, "familia_partiu", "vizinho_30")
	if p.povo.vagas.size() >= CASAS_DEMAIS or p.destino.randf() >= CHANCE_DE_PARTIR["seca" if p.ano < 1880 else "verde"]:
		return
	var podem := moradores(p).filter(func(id: String) -> bool:
		return livre(p, id) and not em_cena(p, id) and p.povo.gente[id].fica == 0 and p.povo.gente[id].gravida == 0 \
			and (p.povo.gente[id].com == "" or livre(p, p.povo.gente[id].com)) and not p.tem_afinidade(id, "compadre"))
	if podem.is_empty():
		return
	var quem: String = podem[p.destino.randi() % podem.size()]
	if visivel:
		contar(p, "quer_partir", quem)
		p.povo.cenas.append({"tipo": "partida", "quem": quem})
	else:
		sair(p, quem, "partiu")


# Convencido pelo doutor, desfaz a trouxa.
static func ficar(p: Object, id: String) -> void:
	p.povo.gente[id].fica = PROMESSA_DE_FICAR
	tirar_cena(p, id)
	contar(p, "ficou", id)


static func tirar_cena(p: Object, id: String) -> void:
	p.povo.cenas = p.povo.cenas.filter(func(cena: Dictionary) -> bool: return cena.quem != id)


static func quem_falta_chegar(p: Object) -> Array:
	return ler().vindos.keys().filter(func(id: String) -> bool: return not p.povo.gente.has(id))


static func chegar(p: Object, visivel: bool) -> void:
	for casa: String in p.povo.vagas:
		p.povo.vagas[casa] += 1
	var faltam := quem_falta_chegar(p)
	var prontas: Array = p.povo.vagas.keys().filter(func(casa: String) -> bool:
		# Numa casa queimada ou em obra ninguém se muda: quem cuida disso é a Partida.
		return p.povo.vagas[casa] > DESCANSO_DA_CASA and not ("obras" in p and p.get("obras").has("casa:" + casa)))
	if faltam.is_empty() or prontas.is_empty() or p.destino.randf() >= CHANCE_DE_CHEGAR:
		return
	var id: String = faltam[p.destino.randi() % faltam.size()]
	var casa: String = prontas[0]
	p.povo.vagas.erase(casa)
	p.povo.gente[id] = pessoa(ficha(id))
	p.povo.get_or_add("casas", {})[id] = int(casa)
	contar(p, "chega" if visivel else "chegou", id)
	if visivel:
		p.povo.cenas.append({"tipo": "chegada", "quem": id})


# --- O livro da vila ---------------------------------------------------------

static func nome(id: String) -> String:
	if ler().vindos.has(id):
		return tudo.vindos[id].nome
	return nomes_do_comeco().get(id, id)


static var antigos_nomes := {}


static func nomes_do_comeco() -> Dictionary:
	if antigos_nomes.is_empty():
		var da_vila: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/vila.json")).nomes
		var antigos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/moradas.json"))
		for ficha_: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://textos/consulta.json")).pacientes:
			antigos_nomes[ficha_.id] = ficha_.nome
		for id: String in antigos.moradores:
			antigos_nomes[id] = antigos.moradores[id].get("nome", da_vila.get(id, antigos_nomes.get(id, id))).get_slice(",", 0)
		antigos_nomes["vizinho_30"] = "Dona Mundica"  # o primeiro nome da lista de vizinhos
	return antigos_nomes


static func contar(p: Object, tipo: String, id: String, outro := "", mais := {}) -> void:
	var dela: Dictionary = p.povo.gente[id]
	var campos := {"nome": nome(id), "Mae": nome(id), "outro": nome(outro) if outro else "", "e_outro": " e " + nome(outro) if outro else "",
		"idade": idade(p, id), "de": ler().vindos.get(id, {}).get("de", "")}
	var molde: String = ler().textos.novidade[tipo]
	if tipo == "casou" and outro == "":
		molde = ler().textos.novidade.casou_so
	campos.merge(mais, true)
	p.povo.novidades.append({"data": p.data, "tipo": tipo, "texto": molde.format(campos), "quem": id, "peso": dela.peso})


# --- O corpo que muda --------------------------------------------------------

# De 85 centímetros aos dois anos até 1,55 m aos catorze, em linha reta.
static func altura_de_crianca(anos: int) -> float:
	return lerpf(0.85, 1.55, clampf((anos - 2) / 12.0, 0.0, 1.0))


# O quanto o cabelo já embranqueceu: nada aos 35, tudo aos 75.
static func brancura(anos: int) -> float:
	return clampf((anos - 35) / 40.0, 0.0, 1.0)


# O que mudou na aparência desde 1878, para somar à ficha de textos/aparencias.json.
static func corpo(p: Object, id: String) -> Dictionary:
	var dela: Dictionary = p.povo.gente[id]
	var agora := idade(p, id)
	var antes := 1878 - int(ficha(id).nasceu)
	var mudou := {"porte": dela.peso, "barriga": maxf(0.0, dela.peso) * 0.35, "altura": -0.0025 * maxi(0, agora - maxi(antes, 50)),
		"postura": 0.012 * maxi(0, agora - maxi(antes, 55)), "rugas": agora >= 55, "luto": dela.luto > 0}
	# A ficha já mostra o cabelo de 1878. Falta só o branco que veio depois.
	mudou.branco = (brancura(agora) - brancura(antes)) / maxf(0.01, 1.0 - brancura(antes))
	if dela.gravida > 0:
		# Só aparece depois do terceiro mês, e cresce até o fim.
		mudou.barriga += 0.2 * smoothstep(0.3, 1.0, 1.0 - dela.gravida / float(GRAVIDEZ))
	return mudou
