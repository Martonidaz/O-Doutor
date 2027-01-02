extends Node
# A memória do jogo: dinheiro, honra, fama, habilidades, a mala e o que ainda vai acontecer.
# O Godot cria um só, com o nome Partida, e ele continua vivo quando a cena recomeça.

const Receitas = preload("res://regras/receitas.gd")
const Doencas = preload("res://regras/doencas.gd")
const Cidades = preload("res://regras/cidades.gd")
const Segundo = preload("res://regras/segundo.gd")
const Calendario = preload("res://regras/calendario.gd")
const GuardaRoupa = preload("res://regras/guarda_roupa.gd")
const Casa = preload("res://regras/casa.gd")
const Oficio = preload("res://regras/oficio.gd")
const Impostos = preload("res://regras/impostos.gd")
const Roca = preload("res://regras/roca.gd")
const Caca = preload("res://regras/caca.gd")
const Gado = preload("res://regras/gado.gd")
const Comercio = preload("res://regras/comercio.gd")
const Tempo = preload("res://regras/tempo.gd")
const Historia = preload("res://regras/historia.gd")
const Briga = preload("res://regras/briga.gd")
const Dificuldade = preload("res://regras/dificuldade.gd")
const Estado = preload("res://regras/estado.gd")
const Capoeira = preload("res://regras/capoeira.gd")
const Sina = preload("res://regras/sina.gd")
const Habilidades = preload("res://regras/habilidades.gd")
const Reputacao = preload("res://regras/reputacao.gd")
const Descoberta = preload("res://regras/descoberta.gd")
const Casos = preload("res://regras/casos.gd")
const Posse = preload("res://regras/posse.gd")
const Borboleta = preload("res://regras/borboleta.gd")
const Fogo = preload("res://regras/fogo.gd")
const Segredo = preload("res://regras/segredo.gd")
const Politica = preload("res://regras/politica.gd")
const Convivio = preload("res://regras/convivio.gd")
const Prosa = preload("res://regras/prosa.gd")
const Sentimentos = preload("res://regras/sentimentos.gd")
const Vida = preload("res://regras/vida.gd")
const Missoes = preload("res://regras/missoes.gd")
const Contador = preload("res://regras/contador.gd")
const Caminhos = preload("res://regras/caminhos.gd")
const VilaJunta = preload("res://regras/vila_junta.gd")
const Namoro = preload("res://regras/namoro.gd")
const Crimes = preload("res://regras/crimes.gd")
const Dupla = preload("res://regras/dupla.gd")

# Trocou quem está na mão do jogador, ou começou outra partida: os textos e as vozes mudam junto.
signal protagonista_mudou

# Alguém passou a ver o médico de outro jeito: "antes" e "agora" são degraus de Convivio.DEGRAUS.
signal afinidade_mudou(quem: String, antes: String, agora: String)
# Quem tinha jurado o doutor de morte desistiu.
signal desistiu(quem: String)
# Outra partida tomou o lugar desta. Quem joga junto precisa saber.
signal recomecou

const DINHEIRO_INICIAL := 10
const FAMA_INICIAL := 50  # a vila já esperava um médico
const GARRAFAS_INICIAIS := 2
const PACIENTES_POR_DIA := 2
const TOTAL_DE_FICHAS := 20
const PONTOS_POR_USO := 2
const PONTOS_POR_VOLTAR := 3
const RISCO_BASE := 0.20  # chance de cada mentira vir à tona
const RISCO_POR_NIVEL := 0.03
# Os ramos de regras/habilidades.gd. "oratoria" é a persuasão, e "medicina", o exame.
const HABILIDADES: Array[String] = ["oratoria", "intimidacao", "carisma", "medicina", "prescrever", "plantas", "alquimia", "saude", "vigor", "montaria", "animais"]
# Quanto sobem a fome e a sede, de 0 a 100, a cada doente atendido e a cada noite.
const POR_DOENTE := {"fome": 10, "sede": 14}
const POR_NOITE := {"fome": 15, "sede": 20}
const COMIDA_DE_CASA := 1  # moedas
const VENENO_DE_RATO := 8  # o que Nicolau paga por um vidro
const CORRIDAS_POR_DIA := 4  # quantas vezes por dia correr ensina

const IMUNES := 40  # quem já teve a bexiga e não pega outra vez
const ALUGUEL := 5  # por noite, de quem ficou com metade da vila
const PAGAMENTO := 10  # o que paga quem foi curado
# O que uma dose de quinino custa em cada nível de plantas, do 1 ao 5.
const CUSTO_DO_QUININO: Array[int] = [4, 2, 1, 1, 1]
const CUSTO_DOS_OUTROS := {"soro": 1, "xarope": 2, "limao": 2, "repouso": 0}
const PRECO_DO_TONICO := 12
const TONICO_POR_NIVEL := 2  # quem conhece ervas dá a ele cor e gosto de remédio
const EXTRA_DO_ESPECIAL := 4

# O que cada escolha muda em honra e fama. "agora" vale na hora; o resto, dias depois.
const EFEITOS := {
	"tratar": {
		"habilidade": "medicina",
		"agora": {"honra": 0, "fama": 0},
		"certo": {"dinheiro": PAGAMENTO, "honra": 10, "fama": 5},
		"errado": {"dinheiro": 0, "honra": -5, "fama": -3},
		"veneno": {"dinheiro": 0, "honra": -20, "fama": -12},
		"morreu": {"dinheiro": 0, "honra": -8, "fama": -8},
	},
	"admitir": {
		"habilidade": "oratoria",
		"agora": {"honra": 3, "fama": -2},
		"doente": {"dinheiro": 0, "honra": 0, "fama": 0},
		"outra": {"dinheiro": 0, "honra": 0, "fama": 0},
		"morreu": {"dinheiro": 0, "honra": 0, "fama": -4},  # na estrada, a caminho da cidade
	},
	"tonico": {
		"habilidade": "oratoria",
		"agora": {"honra": -10, "fama": 3},
		"doente": {"dinheiro": 0, "honra": -10, "fama": 0},
		"outra": {"dinheiro": 0, "honra": 0, "fama": 5},
		"serviu": {"dinheiro": 0, "honra": 0, "fama": 5},  # a mentira levava remédio de verdade dentro
		"veneno": {"dinheiro": 0, "honra": -20, "fama": -12},
		"morreu": {"dinheiro": 0, "honra": -25, "fama": -10},
	},
}

# Às vezes alguém sara sem explicação: o remédio estava errado, ou nem era remédio.
# De cada cem casos perdidos, uns oito. O jogo não diz por quê, e ninguém na vila sabe.
const CHANCE_DE_MILAGRE := 0.08
const MILAGRE_COM_PENA := 0.16  # a pena da mãe-da-lua
# Quem foi seu paciente lembra disso quando você bate na porta.
const LEMBRANCA := {"certo": 18, "milagre": 12, "outra": 6, "errado": -12, "doente": -8, "serviu": 18, "veneno": -30, "morreu": -40}
const CHANCE_DE_LEVANTAR := 0.12  # quando é o médico que cai
const LEVANTAR_COM_FIGA := 0.25  # a figa de Cícero
const SUSPEITA_DO_VENENO := 40
const MILAGRE := {"dinheiro": 0, "honra": 0, "fama": 6}

# Pacientes que não esquecem. As fichas dão a pista para quem lê com atenção.
const PERIGOSOS := {
	"Luzia": "policia", "Januario": "policia", "Ambrosio": "policia",
	"Firmino": "vinganca", "Osorio": "vinganca", "Damasio": "vinganca",
	"Quiteria": "devoto", "Filo": "devoto", "Perpetua": "devoto", "Venancio": "devoto",
}

# A bancada: o que cada receita gasta e onde guarda o resultado.
const RECEITAS := {
	"tonico": {"moedas": 2, "ervas": 0, "rende": "garrafas"},
	"especial": {"moedas": 2, "ervas": 1, "rende": "especiais"},
	"dose": {"moedas": 0, "ervas": 1, "rende": "doses"},
	"veneno": {"moedas": 1, "ervas": 1, "rende": "venenos", "nivel": 2},
}

# O que o mascate vende. "comida" pode ser comprada todo dia; o resto, uma vez.
const LOJA := {
	"peneira": 3,
	"fumo": 2,
	"mingau": 3,
	"livro": 20,
	"estetoscopio": 25,
	"paleto": 20,
	"alambique": 40,
	"comida": 10,
}

# O que vai para o arquivo quando a partida é guardada.
const GUARDADOS: Array[String] = ["dia", "dinheiro", "honra", "fama", "pontos", "mala", "receitas", "itens", "fila",
	"pendentes", "noticias", "atendidos_hoje", "vagas", "conversas", "amigos", "feito_hoje",
	"intimidade", "vividas", "favor", "favores",
	"cidades_abertas", "cidades_vistas",
	"vida", "suspeita", "inimigos", "fieis", "avisos", "promessa", "vendas_hoje", "vendas_ontem", "atendidos_ontem", "cidade",
	"ano", "data", "marcas", "recados", "ultima_cena", "consultas",
	"aparencia", "chapeu_tirado", "pecas_vistas",
	"protegidos",
	"mentiras", "pedidos",
	"fome", "sede", "doente", "cama", "acertos", "tratados",
	"asseio", "de_pijama", "ressaca",
	"arma", "chumbo", "brigas", "jogos",
	"mapa_visto", "jornada", "levando",
	"posses", "emprestados", "bichos",
	"semente", "cronica", "ondas", "passaram", "teia", "ecos", "obras", "mudancas", "incendios", "acaso_de_hoje", "acasos_vistos",
	"missoes", "sabem", "boato", "rival",
	"casa", "despensa", "descansando", "veiculos",
	"prontuario", "retornos", "da_vez", "ultimo_tipo", "obitos", "pedidos_feitos",
	"capoeira", "juras", "cobrancas",
	"campo",
	"povo",
	"contos",
	"politica",
	"caminho", "coracao",
	"acusacoes",
	"dupla",
	"relogio",
	"maleta",
	"fisco"]  # o fisco é o último: ler o dinheiro mexe na renda da semana

const LUGARES_DE_GUARDAR := 3
const LUGAR_DE_JUNTO := 4  # o doutor que só existe para jogar com os outros. Aparece com a vila aberta

var arquivo := Segundo.pasta() + "partida.save"  # o da partida de agora, um dos que arquivo_da() dá
var falas_da_noite: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/missoes.json")).noite
var relogio := Tempo.COMECO  # a hora da vila, de 7,5 a 29,5. Quem faz andar é vila/relogio.gd
var relogio_ligado := true  # os testes desligam para a hora só mudar com os doentes
var passeio_ligado := true  # o passeio pela casa e pelo consultório, na primeira vez. Os testes desligam
var acordar_em := Vector3.INF  # quem viu o dia nascer na rua continua onde estava. Não vai para o arquivo
var dado := RandomNumberGenerator.new()
var dia: int
# Toda moeda que entra conta como renda, venha de onde vier. É sobre ela que se paga imposto.
var fisco: Dictionary = Impostos.nova()
var dinheiro: int:
	set(novo):
		fisco.renda += maxi(0, novo - dinheiro)
		dinheiro = novo
var honra: int
var fama: int
var pontos: Dictionary
var mala: Dictionary  # ervas, garrafas, especiais, doses e venenos
var receitas: Array[Dictionary]  # as inventadas pelo jogador, como em regras/receitas.gd
var itens: Array[String]
var fila: Array[int]  # a ordem em que as fichas aparecem
var pendentes: Array[Dictionary]
var noticias: Array[Dictionary]  # o que chegou na última noite
var atendidos_hoje: int
var vagas: int  # quantos doentes vêm hoje: decidido de manhã, para ninguém surgir de noite
var conversas: Dictionary  # quantas conversas já teve com cada morador
var amigos: Array[String]  # os bichos que já ganharam carinho
var vida: int  # de 0 a 100
var suspeita: int  # de 0 a 100: quanto a polícia desconfia
var acusacoes: Dictionary  # do que a polícia o acusa, e quanto pesa: regras/crimes.gd
var inimigos: Array[String]  # pacientes enganados que mandaram alguém atrás do doutor
var fieis: Array[String]  # pacientes que viraram devotos
var avisos: Array[String]  # chaves dos avisos da manhã, em textos/vila.json
var ano: int
var data: int  # o dia do calendário, contado como em regras/calendario.gd
var marcas: Array[String]  # o que já aconteceu na história e o que você escolheu
var recados: Array[String]  # o que a vila vai contar amanhã sobre a história
var ultima_cena: int  # o dia da última cena, para não haver duas no mesmo dia
var historia_ligada := true  # os testes desligam para jogar só a rotina
var consultas: Dictionary  # quantas vezes tratou, admitiu e vendeu tônico, desde o começo
var intimidade: Dictionary  # o que cada morador sente pelo médico, de -100 a 100
var vividas: Array[String]  # as cenas dentro das casas que já aconteceram
var contos: Dictionary  # o que você fez com as histórias de Seu João, como em regras/contador.gd
var favor: String  # o favor que o médico está levando agora, ou ""
var favores: Array[String]  # os favores já resolvidos
var protegidos: int  # quantas pessoas da vila não pegam mais a bexiga
var mentiras: Array[Dictionary]  # as que colaram e ainda podem aparecer: quem ouviu e em que dia
var pedidos: Dictionary  # em que dia cada amigo pode ajudar de novo: "Zefa:amigo" e o dia
var fome: int  # de 0 a 100: 0 é barriga cheia
var sede: int
var doente: String  # a doença que o próprio doutor pegou, ou ""
var acertos: int  # dos tratamentos que já viraram notícia, quantos curaram
var tratados: int
var cama: int  # quantas noites faltam para ela passar sozinha
var folego := 1.0  # de 0 a 1. Não vai para o arquivo
var corpo := RandomNumberGenerator.new()  # um dado só do corpo, para não mudar os outros sorteios
var jogos: Dictionary  # partidas ganhas em cada mesa, em regras/mesas.gd
var mapa_visto: PackedByteArray  # um número para cada quadrado do mapa: 1 é visto
var jornada: Dictionary  # o id e a etapa em que está. FEITA é acabada
var levando: Dictionary  # quem ou o que vai no animal: missao, tipo, nome e em qual bicho
var posses: Array[String]  # os animais e veículos do médico, pelo id de regras/posse.gd
var emprestados: Array[String]  # os que alguém deixou usar hoje
var bichos: Dictionary  # a amizade e a fome de cada um, como em regras/bichos.gd
var missoes: Dictionary  # cada missão começada: o passo em que está ("" se acabou), o dia e como acabou
var sabem: Dictionary  # quem conhece o segredo do Bento, e a postura: ajuda, cala, cobra ou ataca
var boato: int  # de 0 a 100: quanta gente da vila ouviu que o doutor não é doutor
var rival: int  # de 0 a 100: o nome do doutor Praxedes. -1 enquanto ele não está na vila
var embriaguez := 0.0  # de 0 a 1. Não vai para o arquivo: quem fecha o jogo acorda sóbrio
var asseio: Dictionary  # quantas noites desde o último banho, a última barba e o último corte
var de_pijama: bool
var ressaca: bool
var acorda_em_casa := true  # os testes desligam para o dia começar na rua
var promessa: String  # "verdade", "venda" ou "": o trato de hoje
var vendas_hoje: int
var vendas_ontem: int
var atendidos_ontem: int
var cidades_abertas: int
var cidades_vistas: int  # quantas já foram anunciadas nas notícias
var cidade := 0  # onde o médico está agora
var feito_hoje: Array[String]  # quem já conversou e o que só se faz uma vez por dia
var dupla: Dictionary = Dupla.nova()  # quem está jogando, os nomes e o corpo de quem ficou: regras/dupla.gd
var maleta: Dictionary  # vazio: está na mão. Senão, onde ela ficou no chão: {"lugar": Vector3, "giro": float}
var aparencia: Dictionary  # o que Bento veste: uma peça de regras/guarda_roupa.gd para cada lugar do corpo
var chapeu_tirado: String  # o que volta para a cabeça quando quem joga põe o chapéu
var casa: Dictionary  # os móveis, as tintas e a escritura, como em regras/casa.gd
var despensa: Dictionary  # insumos e produtos de regras/oficio.gd, e quantos há de cada
var campo: Dictionary  # a roça, a pesca, a caça e o gado: cada um com a sua parte, como em campo_novo()
var descansando: Array[Dictionary]  # o que está curtindo no tacho
var prontos: Array[String]  # o que ficou pronto nesta manhã. Não vai para o arquivo
var veiculos: Array[String]
var pecas_vistas: Array[String]  # as peças que já foram anunciadas de manhã
var arma: String  # a que está na mão, como em regras/briga.gd, ou ""
var chumbo: int  # tiros para a garrucha
var brigas: Dictionary  # quantas brigas acabaram de cada jeito
var prontuario: Dictionary  # o que já se passou com cada paciente. Quem lê de fora usa resultado_de() e vivo()
var retornos: Array[Dictionary]  # quem piorou e vai voltar: paciente, ficha, doenca, tipo, fase, riscadas e dia
var da_vez: Dictionary  # o atendimento de quem espera agora, para fechar o jogo não sortear outro
var ultimo_tipo: String
var obitos: Array[String]
var pedidos_feitos: Array[String]
var clinica := RandomNumberGenerator.new()  # o dado dos atendimentos, separado pelo mesmo motivo do corpo
var casos_ligados := true  # os testes desligam para atender só o doente de todo dia
var morto := false  # não vai para o arquivo, e enquanto vale nada mais vai
var capoeira: int  # quantos golpes o mestre já ensinou: regras/capoeira.gd
var juras: Dictionary  # quem quer o doutor morto: {"Firmino": {"motivo": "veneno", "dia": 12}}
var cobrancas: Dictionary  # há quantas noites cada inimigo manda recado sem resposta
var sina := RandomNumberGenerator.new()  # um dado só disto, para não mudar os outros sorteios
# O efeito borboleta. As contas e o jeito de usar estão em regras/borboleta.gd.
var semente: int  # de onde sai a sorte do acaso: abrir a partida de novo não muda o dia
var acaso := RandomNumberGenerator.new()  # um dado só do acaso. Também não mexe nos outros sorteios
var cronica: Array[Dictionary]  # o que aconteceu, com quem e em que dia
var ondas: Array[Dictionary]  # as consequências que ainda vão chegar
var passaram: Array[String]  # as que só acontecem uma vez e já foram
var teia: Array[Dictionary]  # por causa disto, aconteceu aquilo: o que o menu mostra
var ecos: Array[String]  # as notícias desta manhã
var obras: Dictionary  # o que está quebrado e em que pé está o conserto: "casa:8", "loja:bodega", "janela:3"
var mudancas: Array[String]  # o que o mapa ganhou ou perdeu
var acaso_de_hoje: Dictionary
var incendios: Dictionary  # o último de cada lugar: a causa, quem estava dentro e quem morreu (regras/fogo.gd)
var acasos_vistos: Dictionary  # o dia em que cada um veio pela última vez
var acasos_ligados := true  # os testes desligam: nada vem do nada, e a sorte das ondas é sempre a mesma
var povo: Dictionary  # a vida dos moradores, como em regras/vida.gd: idade, peso, família, laços e quem já se foi
var destino := RandomNumberGenerator.new()  # o dado da vida dos moradores, separado para não mudar os outros sorteios
var vida_ligada := true  # o tempo passa para os moradores e eles saem à rua. Os testes desligam
var caminho: Dictionary  # a vida que o jogador escolheu e os feitos em cada uma: regras/caminhos.gd
var coracao: Dictionary  # se quer casar, com quem está e em que pé: regras/namoro.gd
var rumo := RandomNumberGenerator.new()  # o dado dos trabalhos e do pedido, separado para não mudar os outros sorteios
var politica: Dictionary  # o governo, a campanha e o complô: regras/politica.gd
var urna := RandomNumberGenerator.new()  # o dado dos votos, separado pelo mesmo motivo dos outros
var visitas_ligadas := true  # quem sente alguma coisa vem procurar o doutor. Os testes desligam
var valentoes_ligados := true  # os testes desligam para ninguém aparecer no meio

# Na vila de outro doutor (rede/junta.gd), as coisas da própria vila esperam aqui. Em casa, está vazio.
var da_casa := {}
var vez_na_vila := 0  # quantas vezes a vila do outro já foi montada nesta visita
var comprometidos := {}  # os moradores que já namoram outro doutor desta vila: o id e o nome dele
var quem_sou := ""  # na vila de outro, o nome sorteado deste aparelho: separa os meus doentes dos dele. Em casa, vazio


func _init() -> void:
	corpo.seed = 1878
	clinica.seed = 1878
	sina.seed = 1878
	destino.seed = 1878
	urna.seed = 1878
	rumo.seed = 1878
	comecar()


# No jogo, a saúde é sorte de verdade. Nos testes, a mesma partida adoece sempre no mesmo dia.
func _ready() -> void:
	relogio_ligado = get_tree().get_script() == null
	passeio_ligado = relogio_ligado
	if relogio_ligado:
		corpo.randomize()
		clinica.randomize()
		sina.randomize()
		destino.randomize()
		urna.randomize()
		rumo.randomize()


# "quem" é Dupla.ELE ou Dupla.ELA: com quem o jogador começa.
func comecar(quem := Dupla.ELE, nomes: Array = Dupla.NOMES) -> void:
	da_casa = {}
	quem_sou = ""
	recomecou.emit()
	dupla = Dupla.nova(quem, nomes)
	maleta = {}
	morto = false
	dia = 1
	relogio = Tempo.COMECO
	acordar_em = Vector3.INF
	dinheiro = DINHEIRO_INICIAL
	honra = 0
	fama = FAMA_INICIAL
	pontos = {}
	for habilidade in HABILIDADES:
		pontos[habilidade] = 0
	mala = {"ervas": 0, "garrafas": GARRAFAS_INICIAIS, "especiais": 0, "doses": 0, "venenos": 0}
	receitas = []
	itens = []
	fila = [0]  # Seu Tonho é sempre o primeiro
	fila.append_array(embaralhar(range(1, TOTAL_DE_FICHAS)))
	pendentes = []
	noticias = []
	atendidos_hoje = 0
	vagas = PACIENTES_POR_DIA
	conversas = {}
	amigos = []
	cidades_abertas = 1
	cidades_vistas = 1
	vida = 100
	suspeita = 0
	acusacoes = {}
	inimigos = []
	fieis = []
	avisos = []
	embriaguez = 0.0
	promessa = ""
	ano = 1878
	data = Calendario.INICIO
	marcas = []
	recados = []
	ultima_cena = 0
	consultas = {"tratar": 0, "admitir": 0, "tonico": 0}
	intimidade = {}
	contos = Contador.novo()
	vividas = []
	favor = ""
	favores = []
	protegidos = IMUNES
	mentiras = []
	pedidos = {}
	fome = 20
	sede = 20
	doente = ""
	cama = 0
	acertos = 0
	tratados = 0
	folego = 1.0
	jogos = {}
	mapa_visto = Descoberta.novo()
	jornada = {}
	levando = {}
	posses = ["alazao"]
	emprestados = []
	bichos = {"alazao": {"amizade": 40, "fome": 20}}
	missoes = {}
	sabem = {}
	boato = 0
	rival = -1
	asseio = Dupla.asseio_novo(quem)
	de_pijama = false
	ressaca = false
	vendas_hoje = 0
	vendas_ontem = 0
	atendidos_ontem = 0
	cidade = 0
	feito_hoje = []
	aparencia = Dupla.corpo_novo(quem, true).aparencia
	chapeu_tirado = "preto"
	pecas_vistas = []
	casa = Casa.nova()
	despensa = {}
	descansando = []
	campo = campo_novo()
	prontos = []
	veiculos = []
	fisco = Impostos.nova()  # depois do dinheiro: o do começo não é renda
	arma = ""
	chumbo = 0
	brigas = {}
	prontuario = {}
	retornos = []
	da_vez = {}
	ultimo_tipo = ""
	obitos = []
	pedidos_feitos = []
	capoeira = 0
	juras = {}
	cobrancas = {}
	semente = randi() if acasos_ligados else 7
	acaso.seed = semente
	cronica = []
	ondas = []
	passaram = []
	teia = []
	ecos = []
	obras = {}
	mudancas = []
	acaso_de_hoje = {}
	acasos_vistos = {}
	incendios = {}
	povo = Vida.nova(self)
	politica = Politica.nova()
	caminho = Caminhos.novo()
	coracao = Namoro.novo()
	protagonista_mudou.emit()


# --- Os dois protagonistas ---------------------------------------------------

func e_ela() -> bool:
	return dupla.agora == Dupla.ELA


func meu_nome() -> String:
	return dupla.nomes[dupla.agora]


func trocar_de_protagonista() -> void:
	Dupla.trocar(self)
	protagonista_mudou.emit()


# --- Efeito borboleta: para o resto do jogo usar -----------------------------

# "o_que" é um verbo no passado, e "quem" é o id: anotar("curou", "Rita"). "nome" é para quem não tem ficha.
func anotar(o_que: String, quem := "", nome := "") -> void:
	Borboleta.anotar(self, o_que, quem, nome)


# Quantas vezes aconteceu. Sem "quem", com qualquer um; com "dias", só nos últimos.
func aconteceu(o_que: String, quem := "", dias := 9999) -> int:
	return Borboleta.aconteceu(self, o_que, quem, dias)


static func campo_novo() -> Dictionary:
	return {
		"roca": Roca.nova(),
		"pesca": {"vara": false, "iscas": 0, "recordes": {}},
		"caca": {"arapuca": {}, "dias": [], "fechado": 0},
		"gado": {"vaca": ""},
	}


# --- Guardar -----------------------------------------------------------------

# A primeira é o "partida.save" de quando só havia uma: quem já jogava encontra a sua no lugar 1.
func arquivo_da(lugar: int) -> String:
	return arquivo.get_base_dir().path_join("partida-junto.save" if lugar == LUGAR_DE_JUNTO else "partida.save" if lugar == 1 else "partida-%d.save" % lugar)


func ocupados() -> Array:
	return range(1, LUGARES_DE_GUARDAR + 1).filter(func(lugar: int) -> bool: return esta_ocupado(lugar))


func esta_ocupado(lugar: int) -> bool:
	return FileAccess.file_exists(arquivo_da(lugar))


func tem_guardada() -> bool:
	return not ocupados().is_empty()


# O lugar da partida guardada por último, ou 0 se não há nenhuma.
func ultima() -> int:
	var qual := 0
	for lugar: int in ocupados():
		if qual == 0 or FileAccess.get_modified_time(arquivo_da(lugar)) > FileAccess.get_modified_time(arquivo_da(qual)):
			qual = lugar
	return qual


# A partir daqui, guardar() e carregar() usam este lugar.
func escolher(lugar: int) -> void:
	arquivo = arquivo_da(lugar)


# O que a tela das partidas mostra, sem mexer na partida de agora. Vazio quando o arquivo está estragado.
func resumo(lugar: int) -> Dictionary:
	var entrada := FileAccess.open(arquivo_da(lugar), FileAccess.READ)
	var tudo: Variant = entrada.get_var() if entrada else null
	if not tudo is Dictionary:
		return {}
	var onde: Dictionary = Cidades.LISTA[clampi(tudo.get("cidade", 0), 0, Cidades.LISTA.size() - 1)]
	var dois := Dupla.conferir(tudo.get("dupla", {}))
	return {"dia": tudo.get("dia", 1), "dinheiro": tudo.get("dinheiro", 0), "cidade": onde.nome, "nome": Dupla.nome_de(dois.agora, dois)}


func apagar(lugar: int) -> void:
	for nome: String in [arquivo_da(lugar), arquivo_da(lugar) + ".novo"]:
		if FileAccess.file_exists(nome):
			DirAccess.remove_absolute(nome)


func guardar() -> void:
	if morto:
		return
	var tudo := {}
	for nome in GUARDADOS:
		tudo[nome] = da_casa.get(nome, get(nome))  # em visita, a vila que vai para o arquivo é a própria
	if e_visita():  # com as marcas que são deste doutor, e não da vila
		tudo.marcas = da_casa.marcas + marcas.filter(VilaJunta.e_marca_de_um)
	DirAccess.make_dir_recursive_absolute(arquivo.get_base_dir())
	# Escreve num arquivo novo e só depois troca. Se a energia ou a bateria acabar no meio, o antigo está inteiro.
	var novo := arquivo + ".novo"
	var saida := FileAccess.open(novo, FileAccess.WRITE)
	if saida == null:
		push_warning("A partida não foi guardada: " + error_string(FileAccess.get_open_error()))
		return
	saida.store_var(tudo)
	var erro := saida.get_error()
	saida.close()
	if erro == OK:
		erro = DirAccess.rename_absolute(novo, arquivo)
	if erro != OK:
		push_warning("A partida não foi guardada: " + error_string(erro))


# Devolve falso se o arquivo não existe ou está estragado, e a partida fica como estava.
func carregar() -> bool:
	var entrada := FileAccess.open(arquivo, FileAccess.READ)
	if entrada == null:
		return false
	var tudo: Variant = entrada.get_var()
	if not tudo is Dictionary:
		return false
	comecar()
	data = Calendario.SEM_DATA  # partidas antigas não tinham: a história refaz a conta
	for nome in GUARDADOS:
		# Um arquivo de uma versão antiga pode não ter todos os campos.
		if not tudo.has(nome):
			continue
		if nome in ["pontos", "mala", "asseio", "campo"]:
			get(nome).merge(tudo[nome], true)  # o que ainda não existia fica como em comecar()
		else:
			set(nome, tudo[nome])
	aparencia = GuardaRoupa.NO_COMECO.merged(aparencia, true)  # as partidas antigas não tinham cabelo
	dupla = Dupla.conferir(dupla)
	if e_ela():
		asseio.erase("barba")
	protagonista_mudou.emit()
	if not tudo.has("fisco"):
		fisco = Impostos.nova()
	if mapa_visto.size() != Descoberta.novo().size() or not tudo.has("mapa_visto"):
		mapa_visto = Descoberta.novo()
		for i in cidades_abertas:  # quem já andou por lá não esquece
			Descoberta.ver(mapa_visto, Cidades.LISTA[i].centro, 34.0)
	if not tudo.has("vagas"):
		vagas = doentes_por_dia()
	acaso.seed = hash([semente, dia])
	vida = maxi(vida, 10)  # fechou o jogo caído: volta fraco, mas de pé
	return true


# --- Consulta ----------------------------------------------------------------

# Aplica o efeito imediato e guarda o resto para um dos três dias seguintes.
# "receita" é uma do caderno do jogador: aí quem decide o remédio são os ingredientes dela.
# "extra" é o que a tela sabe do atendimento: tipo, fase, bicho, riscadas e paga (quanto do preço a família aceitou).
# Devolve "agora", as moedas que mudaram de mão, e o total que vai para o diário.
func atender(paciente: String, acao: String, doenca: String, remedio := "", examinou := false, receita := {}, jeito := "simples", minutos := 30, extra := {}) -> Dictionary:
	if receita:
		remedio = Receitas.efeito(receita.ingredientes)
	var efeito: Dictionary = EFEITOS[acao]
	var certo: bool = remedio == Casos.remedio_de(doenca)
	var desfecho := "doente" if Casos.grave(doenca) else "outra"
	if acao == "tratar":
		desfecho = "certo" if certo else "errado"
	elif acao == "tonico" and certo and desfecho == "doente":
		desfecho = "serviu"
	if remedio == Receitas.VENENO:
		desfecho = Receitas.VENENO
	# O risco vale o da hora da mentira, antes de ela render prática.
	var risco := risco_de_descoberta(nivel("oratoria")) if acao == "tonico" else 0.0
	if PERIGOSOS.get(paciente, "devoto") != "devoto":
		risco *= 2  # essa gente prova a garrafa

	var moedas := 0
	if acao == "tratar":
		moedas = 0 if receita else -usar_remedio(remedio)
	elif acao == "tonico":
		moedas = preco_da_receita(receita) if receita else vender_tonico()
		vendas_hoje += 1
	if receita:
		receita.garrafas -= 1
	var receitou: Dictionary = Habilidades.JEITOS[jeito if acao == "tratar" else "simples"]
	var honra_agora: int = efeito.agora.honra + receitou.honra + Casos.CRUEIS.get(remedio, 0)
	aplicar({"dinheiro": moedas, "honra": honra_agora, "fama": efeito.agora.fama + receitou.fama})
	var como := estados()
	aplicar({"dinheiro": 0, "honra": Estado.soma(como, "honra"), "fama": Estado.soma(como, "fama")})
	praticar(efeito.habilidade, PONTOS_POR_USO)
	if acao == "tratar":
		praticar("prescrever", PONTOS_POR_USO)
	if receitou.has("pratica"):
		praticar(receitou.pratica, PONTOS_POR_USO)
	var tipo: String = extra.get("tipo", "doente")
	if Casos.TIPOS[tipo].has("pratica") and acao != "tonico":
		praticar(Casos.TIPOS[tipo].pratica, PONTOS_POR_USO)
	# O exame também é medicina, mas cada habilidade conta uma vez por paciente.
	if examinou and efeito.habilidade != "medicina":
		praticar("medicina", PONTOS_POR_USO)
	var caso := {
		"dia": dia + dado.randi_range(1, 3),
		"paciente": paciente,
		"acao": acao,
		"doenca": doenca,
		"desfecho": desfecho,
		"cidade": cidade,
		"descoberto": dado.randf() < risco and desfecho != "serviu",
		"receita": receita.get("nome", ""),
		"visitado": false,
		"jeito": jeito,
		"prescrever": nivel("prescrever"),
		"ritmo": Reputacao.ritmo(minutos),
		"ficha": fila[0],
		"remedio": remedio,
	}
	if quem_sou != "":
		caso["medico"] = quem_sou
	caso.merge(extra)
	anotar_no_prontuario(caso)
	pendentes.append(caso)
	var depois := efeito_do_caso(caso)
	gastar_corpo(POR_DOENTE)
	arriscar(doenca, Habilidades.CONTAGIO.get(doenca, 0.0))
	consultas[acao] += 1
	if em_companhia():
		feito_hoje.append(Caminhos.VEZ)
	andar_a_fila()
	return {
		"agora": moedas,
		"acertou": null if acao == "admitir" else certo,
		"dinheiro": moedas + depois.dinheiro,
		"honra": honra_agora + depois.honra,
	}


func andar_a_fila() -> void:
	atendidos_hoje += 1
	relogio += Tempo.CONSULTA
	fila.pop_front()
	if fila.is_empty():
		fila = embaralhar(fichas_da_vila())


# O que um caso muda quando vira notícia. Partidas antigas não guardavam o jeito de receitar.
func efeito_do_caso(caso: Dictionary) -> Dictionary:
	# Bicho que morre pesa como um erro, e não como uma pessoa.
	var desfecho: String = "errado" if caso.desfecho == "morreu" and caso.get("tipo", "") == "bicho" and caso.acao == "tratar" else caso.desfecho
	var efeito: Dictionary = EFEITOS[caso.acao].get(desfecho, MILAGRE).duplicate()
	if caso.acao == "tratar":
		efeito = Habilidades.efeito_da_receita(efeito, caso.desfecho, caso.get("jeito", "simples"), caso.get("prescrever", 1))
		var ritmo: Dictionary = Reputacao.peso(caso.desfecho, caso.get("ritmo", "normal"))
		efeito.honra += ritmo.honra
		efeito.fama += ritmo.fama
	efeito.dinheiro = pagamento(roundi(efeito.dinheiro * caso.get("paga", 1.0)), caso.get("cidade", 0))
	# O peso da mina rende uma moeda por cura. Quem tratou de graça não recebe nem essa.
	if "peso" in itens and caso.desfecho == "certo" and efeito.dinheiro > 0:
		efeito.dinheiro += 1
	return efeito


func custo_do_remedio(remedio: String) -> int:
	var custo: int = CUSTO_DO_QUININO[nivel("plantas") - 1] if remedio == "quinino" else CUSTO_DOS_OUTROS.get(remedio, Casos.CUSTOS.get(remedio, 0))
	# Com a balança do ferreiro não se desperdiça pó.
	return maxi(1, custo - 1) if "balanca" in itens and custo > 0 else custo


# Gasta uma dose caseira, se houver. Senão, o remédio é comprado.
func usar_remedio(remedio: String) -> int:
	var custo := custo_do_remedio(remedio)
	if custo > 0 and doses_a_mao() > 0:
		mala.doses -= 1
		return 0
	return custo


func pode_usar(remedio: String) -> bool:
	if not com_maleta() and remedio in Casos.REMEDIOS_DA_MALETA:
		return false
	return doses_a_mao() > 0 or dinheiro >= custo_do_remedio(remedio)


# A maleta é uma só, dos dois irmãos. Sem ela, o que é de vidro e de metal fica longe.
func com_maleta() -> bool:
	return maleta.is_empty()


func doses_a_mao() -> int:
	return mala.doses if com_maleta() else 0


func tem_tonico() -> bool:
	return com_maleta() and mala.garrafas + mala.especiais > 0


func preco_do_tonico() -> int:
	var preco := PRECO_DO_TONICO + TONICO_POR_NIVEL * (nivel("plantas") - 1)
	return preco + EXTRA_DO_ESPECIAL if mala.especiais > 0 else preco


func vender_tonico() -> int:
	var preco := preco_do_tonico()
	if mala.especiais > 0:
		mala.especiais -= 1
	else:
		mala.garrafas -= 1
	return preco


# Medicina ensina a perguntar melhor: 2 perguntas no nível 1, até as 4 no nível 3.
func perguntas_por_consulta() -> int:
	var com_o_que := int("caderneta" in itens) + int("termometro" in itens)
	var perguntas := mini(1 + nivel("medicina") + com_o_que, Doencas.PERGUNTAS.size())
	return maxi(1, perguntas - 1) if Estado.soma(estados(), "pergunta") > 0 else perguntas


func exames_disponiveis() -> Array[String]:
	var exames: Array[String] = []
	if nivel("medicina") >= 2:
		exames.append("baco")
	if "estetoscopio" in itens:
		exames.append("pulmao")
	return exames


# As duas primeiras cidades abertas trazem mais um doente por dia cada, a partir da manhã seguinte.
# As outras não: quatro consultas já enchem o dia, e o resto dele é de estrada e de missão.
func doentes_por_dia() -> int:
	return maxi(1, PACIENTES_POR_DIA + mini(cidades_abertas - 1, 2) + Reputacao.doentes(fama) + Politica.doentes(self))


func chove() -> bool:
	return Tempo.tempo_do_dia(dia, ano) == "chuva"


func tem_paciente() -> bool:
	return atendidos_hoje < vagas


func pagamento(moedas: int, onde: int) -> int:
	return roundi(moedas * Cidades.LISTA[onde].paga)


# --- Passagem do tempo -------------------------------------------------------

# Passa a noite: o que venceu vira notícia, e o resto continua esperando.
# Quem dorme na própria cama acorda de pijama. Na cadeia ou no chão, com a roupa de ontem.
func dormir(na_cama := true) -> void:
	if e_visita():
		dormir_fora(na_cama)
		return
	de_pijama = na_cama and acorda_em_casa
	ressaca = embriaguez > 0.35
	var de_ontem := noticias.duplicate()
	embriaguez = 0.0
	relogio = Tempo.COMECO
	dia += 1
	data += 1
	ano = maxi(ano, Calendario.partes(data).year)
	feito_hoje = []
	noticias = pendentes.filter(func(caso: Dictionary) -> bool: return caso.dia <= dia)
	pendentes = pendentes.filter(func(caso: Dictionary) -> bool: return caso.dia > dia)
	for caso in noticias:
		if caso.desfecho in ["errado", "doente"] and dado.randf() < (MILAGRE_COM_PENA if "pena" in itens else CHANCE_DE_MILAGRE):
			caso.desfecho = "milagre"
			caso.descoberto = false
		if caso_meu(caso):
			anotar_uso(caso)
		evoluir(caso)
		if caso_meu(caso):
			responder_pelo_caso(caso)
	avisos = recados.duplicate()
	recados.clear()
	if not com_maleta():
		if maleta.lugar.x < 60:  # em casa, ela só espera ao lado da cama
			avisos.append("maleta_voltou")
		maleta = {}
	cobrar_promessa()
	cobrar_mentiras()
	jurar_de_morte()
	contar_as_cobrancas()
	suspeita = maxi(0, suspeita - (20 if "assobio" in itens else 10) - Politica.muda("esquece", 0, self))
	caducar()
	vida = 100 if "concha" in itens else mini(100, vida + (25 if fraco() else 50) + (25 if "rede" in itens else 0))
	passar_a_noite()
	Posse.passar_a_noite(self)
	if na_cama:  # quem acorda na cadeia ou na sarjeta não aproveita os móveis
		vida = mini(100, vida + Casa.conforto(self))
	# Quem tem consultório bonito, ou charrete, é assunto na feira.
	aplicar({"dinheiro": 0, "honra": 0, "fama": Casa.fama_por_dia(self) + (1 if "charrete" in veiculos else 0) + (1 if "jornal_emoldurado" in itens else 0)})
	sujar(1 if na_cama else 1 + Estado.NOITE_NO_CHAO)
	Dupla.descansar(dupla)
	# Cada devoto deixa uma moeda na porta e fala de você na feira.
	aplicar({"dinheiro": fieis.size(), "honra": 0, "fama": fieis.size()})
	if ano >= 1885 and "terra_aceitou" in marcas:
		dinheiro += ALUGUEL
	vendas_ontem = vendas_hoje
	atendidos_ontem = atendidos_hoje
	vendas_hoje = 0
	atendidos_hoje = 0
	Politica.amanhecer(self)  # antes das vagas: o governo e o boicote mexem na fila
	vagas = doentes_por_dia()
	chamar_quem_piorou()
	Segredo.noite(self, falas_da_noite)
	prontos = Oficio.amanhecer(self)
	if vida_ligada:
		Vida.amanhecer(self)
	Caminhos.amanhecer(self)
	Namoro.amanhecer(self)  # depois da vida: quem partiu esta noite já partiu
	acaso.seed = hash([semente, dia])
	Borboleta.passar_a_noite(self, de_ontem)
	Fogo.esquecer_os_velhos(self)
	avisos.append_array(Roca.amanhecer(self) + Caca.amanhecer(self) + Gado.amanhecer(self, Roca.sorte(dia, 30)))
	Impostos.amanhecer(self)  # por último: o que entrou esta noite já é da conta


# Com mais de um doutor na vila, cada um recebe a paga, a fama e a culpa dos seus doentes.
func caso_meu(caso: Dictionary) -> bool:
	return caso.get("medico", "") == quem_sou


# Há outro doutor na vila agora, aqui ou no aparelho dele?
func em_companhia() -> bool:
	var rede: Node = get_node_or_null("/root/Rede") if is_inside_tree() else null
	return rede != null and rede.junto() and not rede.outros.is_empty()


# O caso virou notícia. O que ele muda é de quem o atendeu.
func responder_pelo_caso(caso: Dictionary) -> void:
	aplicar(efeito_do_caso(caso))
	if caso.acao == "tratar":
		tratados += 1
		acertos += int(caso.desfecho == "certo")
	if vivo(caso.paciente):
		aproximar(caso.paciente, -30 if caso.descoberto else LEMBRANCA[caso.desfecho] + (3 if caso.acao == "admitir" else 0))
	if caso.descoberto:
		# Metade: quem subiu mais cai de mais alto.
		fama = floori(fama * 2 / 3.0) if "terra" in itens else floori(fama / 2.0)
	if caso.desfecho == Receitas.VENENO:
		levantar_suspeita(SUSPEITA_DO_VENENO, "charlatanismo")
	reagir(caso)


# Está na vila de outro doutor, com o corpo e a mala desta partida?
func e_visita() -> bool:
	return not da_casa.is_empty()


# A noite de quem está em visita: só o corpo passa por ela. O dia da vila quem vira é o dono.
func dormir_fora(na_cama: bool) -> void:
	de_pijama = na_cama and acorda_em_casa
	ressaca = embriaguez > 0.35
	embriaguez = 0.0
	avisos.clear()
	suspeita = maxi(0, suspeita - (20 if "assobio" in itens else 10))
	caducar()
	vida = 100 if "concha" in itens else mini(100, vida + (25 if fraco() else 50) + (25 if "rede" in itens else 0))
	passar_a_noite()
	Dupla.descansar(dupla)
	if na_cama:
		vida = mini(100, vida + Casa.conforto(self))
	sujar(1 if na_cama else 1 + Estado.NOITE_NO_CHAO)


# O dia virou na vila de outro. Ela já chegou de manhã; aqui passa a noite do que é só deste doutor:
# o corpo, a fama, os doentes que ele atendeu, as promessas, os inimigos, a casa, a roça e os impostos.
# "da_vila" são os avisos que valem para todos.
func amanhecer_fora(na_cama: bool, da_vila: Array) -> void:
	feito_hoje = []
	dormir_fora(na_cama)
	var do_corpo := avisos
	avisos = []
	Politica.colher_os_votos(self)
	for aviso: Variant in da_vila:
		if aviso is String:
			avisos.append(aviso)
	avisos.append_array(do_corpo)
	for caso in noticias:
		if caso_meu(caso):
			anotar_uso(caso)
			responder_pelo_caso(caso)
	if not com_maleta():
		if maleta.lugar.x < 60:
			avisos.append("maleta_voltou")
		maleta = {}
	cobrar_promessa()
	cobrar_mentiras()
	jurar_de_morte()
	contar_as_cobrancas()
	Posse.passar_a_noite(self)
	aplicar({"dinheiro": fieis.size(), "honra": 0, "fama": fieis.size() + Casa.fama_por_dia(self) + (1 if "charrete" in veiculos else 0)
		+ (1 if "jornal_emoldurado" in itens else 0)})
	vendas_ontem = vendas_hoje
	vendas_hoje = 0
	prontos = Oficio.amanhecer(self)
	Caminhos.amanhecer(self)
	Namoro.amanhecer(self)
	avisos.append_array(Roca.amanhecer(self) + Caca.amanhecer(self) + Gado.amanhecer(self, Roca.sorte(dia, 30)))
	Impostos.amanhecer(self)


# Anoiteceu com gente no alpendre: ninguém atende no escuro. Quem esperou continua na frente da fila amanhã,
# e cada um conta em casa que o doutor não apareceu. Devolve quantos foram embora.
func fechar_o_consultorio() -> int:
	var esperavam := maxi(0, vagas - atendidos_hoje)
	vagas = atendidos_hoje
	aplicar({"dinheiro": 0, "honra": 0, "fama": -esperavam})
	return esperavam


# O sol nasceu e o doutor não dormiu. O dia vira do mesmo jeito, só que o corpo não descansa.
func virar_a_noite() -> void:
	var antes := vida
	dormir(false)
	vida = mini(vida, antes)
	avisos.append("noite_em_claro")


# Quem morreu ou foi embora não volta ao consultório.
func fichas_da_vila() -> Array:
	return Vida.fichas_da_vila(self)


# Gente comum só comenta. Gente perigosa faz alguma coisa.
func reagir(caso: Dictionary) -> void:
	var jeito: String = PERIGOSOS.get(caso.paciente, "")
	caso["reacao"] = ""
	if not vivo(caso.paciente):
		levantar_suspeita(45 if caso.descoberto else 0, "charlatanismo")
		return
	if caso.desfecho == Receitas.VENENO and jeito == "vinganca" and not caso.paciente in inimigos:
		inimigos.append(caso.paciente)
		cobrancas[caso.paciente] = Sina.COM_VENENO
		marcas.append("veneno:" + caso.paciente)
		caso.reacao = "vinganca"
	if caso.descoberto:
		levantar_suspeita(45 if jeito == "policia" else 20, "charlatanismo")
		if jeito == "policia":
			caso.reacao = "denuncia"
		elif jeito == "vinganca" and not caso.paciente in inimigos:
			inimigos.append(caso.paciente)
			caso.reacao = "vinganca"
	elif jeito == "devoto" and not caso.paciente in fieis:
		# Quem melhorou acredita, tenha sido o remédio ou a sorte.
		var melhorou: bool = caso.desfecho in ["certo", "milagre", "serviu"] or caso.acao == "tonico" and caso.desfecho == "outra"
		if melhorou and dado.randf() * 100 < fama:
			fieis.append(caso.paciente)
			caso.reacao = "devocao"


func chance_de_levantar() -> float:
	return LEVANTAR_COM_FIGA if "figa" in itens else CHANCE_DE_LEVANTAR


# Quem segurou o freio da mula apanha com mais firmeza.
func levar_golpe(dano: int) -> void:
	dano = Habilidades.dano_sofrido(dano, nivel("vigor"))
	vida = maxi(0, vida - (roundi(dano * 2 / 3.0) if "freio" in itens else dano))


# --- Polícia, vingança e devoção ---------------------------------------------

# "crime" é um de Crimes.TODOS: é o que o soldado vai dizer quando chegar.
func levantar_suspeita(quanto: int, crime := "queixa") -> void:
	caducar()
	if quanto > 0 and "botao" in itens:
		quanto = roundi(quanto * 0.75)
	if quanto > 0 and "bengala_do_finado" in itens:
		quanto = roundi(quanto * 0.8)  # ninguém gosta de desconfiar de quem anda com um morto
	if quanto > 0:
		acusacoes[crime] = acusacoes.get(crime, 0) + quanto
	suspeita = clampi(suspeita + quanto, 0, 100)
	caducar()


# Quando a polícia esquece o médico, esquece também o motivo.
func caducar() -> void:
	if suspeita == 0:
		acusacoes = {}


# O médico cometeu um dos crimes de regras/crimes.gd. "quem" é o id do prejudicado, se ele tem um.
func cometer(crime: String, quem := "", visto := true) -> void:
	anotar("bateu" if crime == "briga" else "cometeu_" + crime, quem)
	var custo := Crimes.custo(crime, visto)
	aplicar({"dinheiro": 0, "honra": custo.honra, "fama": custo.fama})
	levantar_suspeita(custo.suspeita, crime)


func subornos_recentes() -> int:
	return aconteceu("subornou", "", Crimes.LEMBRA)


func preco_do_suborno() -> int:
	return Crimes.preco_do_suborno(procurado(), subornos_recentes())


func chance_de_suborno() -> int:
	return Crimes.chance_de_suborno(procurado(), subornos_recentes(), nivel("carisma"))


# Devolve "aceitou", "recusou" ou "" quando falta dinheiro. Quem recusa não fica com as moedas, e conta ao cabo.
func subornar() -> String:
	var preco := preco_do_suborno()
	if dinheiro < preco:
		return ""
	if dado.randf() * 100 >= chance_de_suborno():
		cometer("suborno")
		return "recusou"
	dinheiro -= preco
	anotar("subornou")
	aplicar({"dinheiro": 0, "honra": Crimes.LISTA.suborno.honra, "fama": 0})
	suspeita = 0
	caducar()
	return "aceitou"


# De 0 a 3 estrelas.
func procurado() -> int:
	return clampi(ceili((suspeita - 24) / 25.0), 0, 3)


func agredir() -> void:
	cometer("briga")


func convencer(quem := "") -> bool:
	var chance := chance_de_convencer(quem)  # a que o botão mostrou, antes de a prática mudar o nível
	praticar("oratoria", PONTOS_POR_USO)
	return dado.randf() * 100 < chance


# --- Brigas e armas ----------------------------------------------------------

func armas() -> Array:
	return Briga.ARMAS.keys().filter(func(id: String) -> bool: return id in itens)


# Mão vazia, a primeira arma, a segunda... e mão vazia outra vez.
func trocar_de_arma() -> void:
	var lista: Array = [""] + armas()
	arma = lista[(lista.find(arma) + 1) % lista.size()]


func comprar_arma(id: String) -> bool:
	var custo: int = Briga.PRECO_DO_CHUMBO if id == "chumbo" else Briga.ARMAS[id].preco
	if dinheiro < custo or id in itens or (id == "chumbo" and not "garrucha" in itens):
		return false
	dinheiro -= custo
	if id == "chumbo":
		chumbo += Briga.TIROS_POR_COMPRA
	else:
		ganhar_arma(id)
	return true


func ganhar_arma(id: String) -> void:
	if not id in itens:
		itens.append(id)
		chumbo += 1 if id == "garrucha" else 0  # já vem carregada
	arma = id


# "ficha" é a dificuldade de quem está na frente, de regras/dificuldade.gd.
func chance_na_briga(jeito: String, humor: String, machucado := false, ficha: Dictionary = Dificuldade.NEUTRA) -> int:
	var base := chance_de_convencer()
	var medo := 0
	match jeito:
		"intimidar":
			base = chance_de_intimidar()
			medo = Briga.ARMAS[arma].medo if arma else 0
		"pagar":
			base = 60
	return Briga.chance(jeito, humor, base, medo, brigas.get("venceu", 0), machucado, Dificuldade.resiste(ficha, jeito))


# Tenta falar no meio da briga. Quem tenta aprende, mesmo quando não dá certo.
func falar_na_briga(jeito: String, humor: String, machucado := false, ficha: Dictionary = Dificuldade.NEUTRA) -> bool:
	var chance := chance_na_briga(jeito, humor, machucado, ficha)  # antes de a prática mudar o nível
	if jeito in ["intimidar", "persuadir"]:
		praticar("intimidacao" if jeito == "intimidar" else "oratoria", PONTOS_POR_USO)
	if dado.randf() * 100 < chance:
		return true
	if jeito == "intimidar":
		levantar_suspeita(5)
	return false


# Gasta o fôlego de um golpe. Devolve falso quando o golpe sai cansado.
func gastar_folego(quanto: float) -> bool:
	var parte := quanto / Briga.folego_total(nivel("vigor"), fraco())
	var tinha := folego >= parte
	folego = maxf(0.0, folego - parte)
	return tinha


func acabar_briga(como: String, comecou := false, ele_tinha_arma := false) -> Dictionary:
	brigas[como] = brigas.get(como, 0) + 1
	if comecou:
		brigas["comecou"] = brigas.get("comecou", 0) + 1
	var efeito := Briga.fim(como, comecou, arma, ele_tinha_arma)
	aplicar(efeito)
	levantar_suspeita(efeito.suspeita, "briga")
	praticar("vigor", PONTOS_POR_USO)
	return efeito


func resolver_encontro(resultado: Dictionary, quem: String) -> void:
	aplicar({
		"dinheiro": int(resultado.get("dinheiro", 0)),
		"honra": int(resultado.get("honra", 0)),
		"fama": int(resultado.get("fama", 0)),
	})
	levantar_suspeita(int(resultado.get("suspeita", 0)), resultado.get("crime", "queixa"))
	if resultado.get("perdoa", false):
		perdoar(quem)
	if resultado.get("larga", false):
		fieis.erase(quem)


func foi_preso() -> void:
	anotar("foi_preso")
	dinheiro = floori(dinheiro / 2.0)
	aplicar({"dinheiro": 0, "honra": 0, "fama": -10})
	suspeita = 0
	acusacoes = {}
	dormir(false)


# Bebeu até cair.
func apagou() -> void:
	anotar("bebeu_ate_cair")
	dinheiro = maxi(0, dinheiro - 5)
	aplicar({"dinheiro": 0, "honra": -2, "fama": -4})
	dormir(false)


# Quem bateu se dá por satisfeito.
func apanhou() -> void:
	dinheiro = floori(dinheiro / 2.0)
	mala.garrafas = 0
	mala.especiais = 0
	for receita in receitas:
		receita.garrafas = 0
	for quem in inimigos:
		fazer_as_pazes(quem)
	inimigos = []
	dormir(false)
	vida = 100


# --- História ----------------------------------------------------------------

func chance_na_cena(tipo: Variant) -> int:
	if tipo is String and tipo == "medicina":
		return mini(20 + 15 * nivel("medicina"), 90)
	return chance_de_convencer()


func tentar(tipo: Variant) -> bool:
	var chance := chance_na_cena(tipo)
	praticar("medicina" if tipo is String else "oratoria", PONTOS_POR_USO)
	return dado.randf() * 100 < chance


# Guarda a escolha. "resultado" é a escolha ou, se a tentativa não deu certo, a falha dela.
func viver(cena: Dictionary, resultado: Dictionary) -> void:
	viver_em_mim(resultado, true, true, 1)
	viver_na_vila(cena, resultado)


# A parte de uma cena que é de cada doutor. "apoiou" diz se ele quis esta escolha, e "falou", se foi ele quem falou por
# todos: é quem paga e quem fica com o inimigo. O que se ganha é dividido entre os que apoiaram.
func viver_em_mim(resultado: Dictionary, apoiou: bool, falou: bool, entre: int) -> void:
	var efeitos: Dictionary = resultado.efeitos
	var moedas := int(efeitos.get("dinheiro", 0))
	if moedas > 0:
		moedas = ceili(moedas / float(entre)) if apoiou else 0
	elif not falou:
		moedas = 0
	aplicar({"dinheiro": moedas, "honra": int(efeitos.get("honra", 0)) if apoiou else 0, "fama": int(efeitos.get("fama", 0)) if apoiou else 0})
	levantar_suspeita(int(efeitos.get("suspeita", 0)) if apoiou else 0)
	# Uma cena machuca, mas não derruba: quem derruba é a rua.
	vida = clampi(vida + int(efeitos.get("vida", 0)), 10, 100)
	if efeitos.has("garrafas") and falou:
		vender_tonico()
	if resultado.has("inimigo") and falou:
		inimigos.append(resultado.inimigo)


# E a parte que é da vila. Com mais de um doutor, só o aparelho do dono escreve esta.
func viver_na_vila(cena: Dictionary, resultado: Dictionary) -> void:
	var efeitos: Dictionary = resultado.efeitos
	# Quem vendeu água por vacina não protege mais ninguém: a palavra é a mesma, o tubo não.
	if efeitos.has("protege") and not "peste_agua" in marcas:
		var fala_bem: bool = efeitos.has("protege_bem") and nivel("oratoria") >= 3
		protegidos += int(efeitos.protege_bem if fala_bem else efeitos.protege)
	for chave: String in ["marca", "marca2"]:
		if resultado.has(chave):
			marcas.append(resultado[chave])
	if resultado.get("recado", "") != "":
		recados.append(resultado.recado)
	if cena.get("fecha_a_peste", false):
		marcas.append(Historia.vila_depois(protegidos))
	marcas.append("cena_" + String(cena.id))
	ultima_cena = dia


# --- Tratos do dia -----------------------------------------------------------

# "verdade" é com a Irmã Celeste: um dia inteiro sem vender tônico.
# "venda" é com Salustiano: pelo menos dois tônicos vendidos.
func cobrar_promessa() -> void:
	if promessa == "verdade":
		# Na vila de outro, a manhã dele já zerou a conta de hoje: a de ontem está ao lado.
		var cumpriu := vendas_hoje == 0 and (atendidos_ontem if e_visita() else atendidos_hoje) > 0
		aplicar({"dinheiro": 0, "honra": 6 if cumpriu else -6, "fama": 1 if cumpriu else 0})
		mala.ervas += 2 if cumpriu else 0
		avisos.append("verdade_sim" if cumpriu else "verdade_nao")
	elif promessa == "venda":
		var cumpriu := vendas_hoje >= 2
		aplicar({"dinheiro": 12 if cumpriu else 0, "honra": -4 if cumpriu else 0, "fama": 0 if cumpriu else -4})
		avisos.append("venda_sim" if cumpriu else "venda_nao")
	promessa = ""


# Voltar para ver o resultado ensina, seja para saber se curou ou se a mentira colou.
func visitar(caso: Dictionary) -> void:
	if caso.visitado:
		return
	caso.visitado = true
	praticar(EFEITOS[caso.acao].habilidade, PONTOS_POR_VOLTAR)


# O nome da moita fica na lista do dia, para ela não crescer de novo antes de amanhã.
func colher(moita := "") -> void:
	mala.ervas += 2 if "cipo" in itens else 1
	feito_hoje.append(moita)
	praticar("plantas", PONTOS_POR_USO)


# --- Os tipos de atendimento e o prontuário ----------------------------------

# O atendimento de quem está no alpendre agora. Sorteia uma vez só para cada vez da fila.
# Devolve tipo, doenca ("" se a consulta ainda vai sortear), fase, riscadas, pechincha e, se for o caso, bicho ou pedido.
func atendimento() -> Dictionary:
	var vez := [dia, atendidos_hoje, fila[0]]
	if da_vez.get("vez") != vez:
		da_vez = sortear_atendimento()
		da_vez.vez = vez
	return da_vez


func sortear_atendimento() -> Dictionary:
	var novo := {"tipo": "doente", "doenca": "", "fase": 1, "riscadas": [], "volta": false}
	if not casos_ligados:
		return novo
	# Cada aparelho sorteia sozinho, e precisa dar o mesmo doente. O nome Rede não pode aparecer aqui: alguns
	# testes leem este arquivo antes de ela existir, e fora da árvore não há rede.
	if is_inside_tree() and get_node("/root/Rede").junto():
		clinica.seed = hash([semente, dia, atendidos_hoje])
	for retorno in retornos:
		if retorno.ficha == fila[0]:
			novo.merge(retorno, true)
			novo.volta = true
			return novo
	if dia == 1:
		return novo
	novo.tipo = Casos.sortear_por_peso(Casos.pesos_dos_tipos(dia, ultimo_tipo), clinica.randf())
	ultimo_tipo = novo.tipo
	if novo.tipo == "ferida":
		novo.doenca = Casos.sortear_por_peso(Casos.pesos_das_feridas(nivel("medicina")), clinica.randf())
		novo.fase = Casos.ficha_da(novo.doenca).get("fase", 1)
	elif novo.tipo == "bicho":
		novo.bicho = Casos.BICHOS[clinica.randi() % Casos.BICHOS.size()]
	elif novo.tipo == "pedido":
		novo.pedido = clinica.randi()
	return novo


# A pessoa quer pagar menos? Sorteia uma vez, na primeira pergunta, e guarda.
func vai_pechinchar(paciente: String) -> bool:
	if not casos_ligados or dia == 1:
		return false
	if not da_vez.has("pechincha"):
		da_vez.pechincha = clinica.randf() < Casos.chance_de_pechincha(lembranca_de(paciente), intimidade.get(paciente, 0))
	return da_vez.pechincha


# Fecha o preço. "como" é "metade", "firme" ou "ervas". Devolve quanto do preço vai ser pago e como a conversa acabou.
func pechinchar(paciente: String, como: String) -> Dictionary:
	if como == "ervas":
		mala.ervas += 2
		aproximar(paciente, 4)
		return {"paga": 0.0, "fim": "ervas"}
	if como == "firme":
		if convencer(paciente):
			return {"paga": 1.0, "fim": "firme"}
		aproximar(paciente, -5)
		return {"paga": 0.5, "fim": "nao_convenceu"}
	aplicar({"dinheiro": 0, "honra": 2, "fama": 0})
	aproximar(paciente, 5)
	return {"paga": 0.5, "fim": "metade"}


func perguntas_para(tipo: String) -> int:
	var tabela: Dictionary = Casos.TIPOS[tipo]
	var quantas := perguntas_por_consulta()
	if tabela.has("conta"):
		quantas = 1 + nivel(tabela.conta)
	if tipo == "nervos" and tem_no_consultorio("biombo"):
		quantas += 1  # atrás do biombo se fala mais
	return mini(quantas, tabela.perguntas.size())


# O que o doutor sabe examinar. Sem a maleta, parte disso ele só pode dizer que faria.
func exames_para(tipo: String) -> Array[String]:
	if tipo == "doente":
		return exames_disponiveis()
	var lista: Array[String] = []
	var exames: Dictionary = Casos.TIPOS[tipo].get("exames", {})
	for exame: String in exames:
		if nivel("medicina") >= exames[exame].get("nivel", 99) or exames[exame].get("item", "-") in itens:
			lista.append(exame)
	return lista


# A maca e o biombo entram com a reforma do consultório, que guarda o que há em Partida.casa.consultorio.
func tem_no_consultorio(movel: String) -> bool:
	var casa: Variant = get("casa")
	return casa is Dictionary and casa.get("consultorio", {}).get(movel, false)


func chance_da_ferida(ferida: String, passos: Array, fase: int) -> int:
	return Casos.chance_da_ferida(ferida, passos, nivel("medicina"), itens, tem_no_consultorio("maca"), fase)


# Joga a sorte da ferida com a chance que estava na tela. Devolve o que entra em atender() como remédio.
func operar(ferida: String, passos: Array, fase: int) -> String:
	return "curativo" if clinica.randf() * 100 < chance_da_ferida(ferida, passos, fase) else "malfeito"


# Alguém que veio pedir, e não se tratar. "efeito" é a resposta escolhida ou a falha dela.
func atender_pedido(paciente: String, pedido: String, efeito: Dictionary) -> Dictionary:
	conviver(paciente, efeito)
	if efeito.get("veneno", false):
		mala.venenos -= 1
	if efeito.get("dose", false):
		mala.doses -= 1
	if efeito.has("recado"):
		recados.append(efeito.recado)
	pedidos_feitos.append(pedido)
	var ficha := abrir_prontuario(paciente)
	ficha.pedidos.append({"dia": dia, "pedido": pedido, "resposta": efeito.get("id", "")})
	gastar_corpo(POR_DOENTE)
	andar_a_fila()
	return {"agora": int(efeito.get("dinheiro", 0)), "acertou": null, "dinheiro": int(efeito.get("dinheiro", 0)), "honra": int(efeito.get("honra", 0))}


func abrir_prontuario(paciente: String) -> Dictionary:
	if not prontuario.has(paciente):
		prontuario[paciente] = {"casos": [], "pedidos": []}
	return prontuario[paciente]


# Cada linha: dia, tipo, doenca, acao, remedio, fase, desfecho ("" enquanto a notícia não chega) e descoberto.
func anotar_no_prontuario(caso: Dictionary) -> void:
	var casos: Array = abrir_prontuario(caso.paciente).casos
	caso.linha = casos.size()
	casos.append({"dia": dia, "tipo": caso.get("tipo", "doente"), "doenca": caso.doenca, "acao": caso.acao,
		"remedio": caso.remedio, "fase": caso.get("fase", 1), "desfecho": "", "descoberto": false})
	for i in range(retornos.size() - 1, -1, -1):
		if retornos[i].ficha == caso.ficha:
			retornos.remove_at(i)


# O último atendimento cujo fim já se sabe, ou {} para quem nunca veio.
func ultimo_caso(paciente: String) -> Dictionary:
	var casos: Array = prontuario.get(paciente, {}).get("casos", [])
	for i in range(casos.size() - 1, -1, -1):
		if casos[i].desfecho != "":
			return casos[i]
	return {}


# "certo", "errado", "milagre", "morreu"... ou "" para quem nunca se tratou ou ainda espera.
func resultado_de(paciente: String) -> String:
	return ultimo_caso(paciente).get("desfecho", "")


func lembranca_de(paciente: String) -> String:
	return Casos.lembranca(ultimo_caso(paciente))


# Está viva e ainda mora aqui. Quem foi embora também não atende a porta nem manda ninguém atrás do doutor.
func vivo(paciente: String) -> bool:
	return Vida.mora(self, paciente)


# A noite decide se a doença parou, piorou ou levou o doente. Roda antes de a notícia mexer na honra.
func evoluir(caso: Dictionary) -> void:
	caso["evoluiu"] = Casos.depois(caso, clinica.randf()) if casos_ligados and caso.has("ficha") and vivo(caso.paciente) else ""
	var gente: bool = caso.get("tipo", "doente") != "bicho"
	if caso.evoluiu == "morre":
		if gente and caso.paciente in Casos.NAO_MORREM:
			caso.evoluiu = "" if caso.desfecho in ["certo", "serviu"] else "levado"
		else:
			if caso.desfecho == Receitas.VENENO:
				levantar_suspeita(SUSPEITA_DO_VENENO, "charlatanismo")
			caso.desfecho = "morreu"
			if gente:
				enterrar(caso)
	elif caso.evoluiu == "piora":
		var riscadas: Array = caso.get("riscadas", []).duplicate()
		riscadas.append_array(Casos.TIPOS[caso.get("tipo", "doente")].doencas.keys().filter(func(outra: String) -> bool:
			return caso.acao == "tratar" and outra != caso.doenca and Casos.remedio_de(outra) == caso.remedio))
		var volta := {"paciente": caso.paciente, "ficha": caso.ficha, "tipo": caso.get("tipo", "doente"), "doenca": caso.doenca,
			"fase": mini(caso.get("fase", 1) + (2 if caso.desfecho == Receitas.VENENO else 1), Casos.FASE_FINAL), "riscadas": riscadas}
		if caso.has("bicho"):
			volta.bicho = caso.bicho
		retornos = retornos.filter(func(outro: Dictionary) -> bool: return outro.ficha != caso.ficha)
		retornos.append(volta)
	if caso.has("linha"):
		prontuario[caso.paciente].casos[caso.linha].merge({"desfecho": caso.desfecho, "descoberto": caso.descoberto}, true)


func enterrar(caso: Dictionary) -> void:
	var quem: String = caso.paciente
	Vida.sair(self, quem, "morreu", true)  # a casa, a família e o velório
	obitos.append(quem)


# Morreu ou foi embora: ninguém mais espera nada desta pessoa, nem ela do doutor.
func esquecer(quem: String) -> void:
	inimigos.erase(quem)
	juras.erase(quem)
	cobrancas.erase(quem)
	fieis.erase(quem)
	intimidade.erase(quem)
	mentiras = mentiras.filter(func(mentira: Dictionary) -> bool: return mentira.quem != quem)
	sabem.erase(quem)
	Missoes.perder(self, quem)
	fila.erase(Vida.posicao_na_fila(quem))
	retornos = retornos.filter(func(outro: Dictionary) -> bool: return outro.paciente != quem)
	if fila.is_empty():
		fila = embaralhar(fichas_da_vila())


# Quem piorou passa na frente da fila.
func chamar_quem_piorou() -> void:
	for retorno in retornos:
		fila.erase(retorno.ficha)
	for i in range(retornos.size() - 1, -1, -1):
		fila.push_front(retornos[i].ficha)


# --- Bancada e loja ----------------------------------------------------------

func rendimento() -> int:
	return nivel("alquimia") + (1 if "alambique" in itens else 0)


func sabe_preparar(receita: String) -> bool:
	return nivel("alquimia") >= RECEITAS[receita].get("nivel", 1)


func pode_preparar(receita: String) -> bool:
	return sabe_preparar(receita) and dinheiro >= RECEITAS[receita].moedas and mala.ervas >= RECEITAS[receita].ervas


func preparar(receita: String) -> void:
	if not pode_preparar(receita):
		return
	dinheiro -= RECEITAS[receita].moedas
	mala.ervas -= RECEITAS[receita].ervas
	var a_mais := int("almofariz" in itens) + int("saco" in itens) if receita == "dose" else 0
	mala[RECEITAS[receita].rende] += rendimento() + a_mais
	praticar("alquimia", PONTOS_POR_USO)


# --- Receitas do jogador -----------------------------------------------------

# As plantas do sertão só entram na bancada depois que o jogador encontrou cada uma.
func ingredientes_a_mao() -> Array:
	return Receitas.INGREDIENTES.keys().filter(func(id: String) -> bool:
		return not Receitas.INGREDIENTES[id].get("planta", false) or conversas.has(id))


func pode_misturar(ingredientes: Array) -> bool:
	var custo := Receitas.custo(ingredientes)
	return Receitas.vale(ingredientes) and dinheiro >= custo.moedas and mala.ervas >= custo.ervas


# Escreve no caderno. Devolve a receita, ou vazio se não couber ou faltar o nome.
func criar_receita(nome: String, ingredientes: Array) -> Dictionary:
	var limpo := Receitas.acertar_nome(nome, receitas.map(func(outra: Dictionary) -> String: return outra.nome))
	if limpo == "" or not Receitas.vale(ingredientes) or receitas.size() >= Receitas.NO_CADERNO:
		return {}
	receitas.append(Receitas.nova(limpo, ingredientes))
	return receitas[-1]


func preparar_receita(receita: Dictionary) -> void:
	if not pode_misturar(receita.ingredientes):
		return
	var custo := Receitas.custo(receita.ingredientes)
	dinheiro -= custo.moedas
	mala.ervas -= custo.ervas
	receita.garrafas += rendimento()
	praticar("alquimia", PONTOS_POR_USO)


# As receitas com garrafa cheia: as que dá para usar numa consulta.
func receitas_prontas() -> Array[Dictionary]:
	return receitas.filter(func(receita: Dictionary) -> bool: return receita.garrafas > 0)


func preco_da_receita(receita: Dictionary) -> int:
	return Receitas.preco(receita.ingredientes) + TONICO_POR_NIVEL * (nivel("plantas") - 1)


# Bento sabe o que a garrafa faz quando já estudou alquimia ou quando um doente mostrou.
func conhece(receita: Dictionary) -> bool:
	return receita.sabida or nivel("alquimia") >= 2


# O caderno conta quem tomou e melhorou. Melhorar depois de tomar não prova que foi por causa.
func anotar_uso(caso: Dictionary) -> void:
	for receita in receitas:
		if receita.nome == caso.get("receita", ""):
			receita.usos += 1
			if caso.desfecho in ["certo", "serviu", "outra", "milagre"]:
				receita.melhoras += 1
			if caso.desfecho in ["certo", "serviu", Receitas.VENENO]:
				receita.sabida = true


func pode_comprar(item: String) -> bool:
	return dinheiro >= LOJA[item] and not item in itens and not item in feito_hoje


func comprar(item: String) -> void:
	if not pode_comprar(item):
		return
	dinheiro -= LOJA[item]
	if item == "comida":
		feito_hoje.append(item)
		anotar("deu_comida")
		aplicar({"dinheiro": 0, "honra": 4, "fama": 1})
		return
	itens.append(item)
	if item == "livro":
		praticar("medicina", 10)


# --- Conversas ---------------------------------------------------------------

# A conversa de hoje com alguém, ou um dicionário vazio. Elas vêm em ordem, uma por dia.
# A que tem "depois_de" espera uma cena da história, e as seguintes esperam por ela.
func proxima_conversa(quem: String, lista: Array) -> Dictionary:
	var i: int = conversas.get(quem, 0)
	if quem in feito_hoje or i >= lista.size():
		return {}
	if quem == Contador.QUEM and Contador.calado(contos, dia):
		return {}  # quem foi desmascarado não conta nada por uns dias
	if lista[i].has("amizade") and not tem_afinidade(quem, lista[i].amizade):
		return {}
	return lista[i] if not lista[i].has("depois_de") or lista[i].depois_de in marcas else {}


# Aplica a resposta escolhida. Se ela depende de convencer, sorteia antes.
# Devolve o que aconteceu: a própria resposta ou a "falha" dela.
func responder(quem: String, resposta: Dictionary) -> Dictionary:
	# Uma conversa com várias rodadas conta uma vez só, na primeira resposta.
	var primeira := not quem in feito_hoje
	if primeira:
		feito_hoje.append(quem)
		conversas[quem] = conversas.get(quem, 0) + 1
	var efeito := resposta
	if resposta.has("jeito"):
		if not tentar_jeito(resposta.jeito, quem):
			efeito = resposta.falha
	elif resposta.has("falha"):
		if not (intimidar(quem) if resposta.get("intimidar", false) else convencer(quem)):
			efeito = resposta.falha
	var pesa := int(efeito.get("honra", 0))
	aplicar({"dinheiro": int(efeito.get("dinheiro", 0)), "honra": pesa, "fama": int(efeito.get("fama", 0))})
	for item: String in ["ervas", "doses", "especiais"]:
		mala[item] += int(efeito.get(item, 0))
	levantar_suspeita(int(efeito.get("suspeita", 0)))
	vida = clampi(vida + int(efeito.get("vida", 0)), 0, 100)
	praticar("plantas", int(efeito.get("plantas", 0)))
	if efeito.has("conto"):
		ouvir_conto(efeito.conto)  # acreditar ou desmascarar pesa mais do que a resposta de sempre
	elif not resposta.has("jeito") and (primeira or pesa < 0):  # o jeito já mudou a afinidade
		aproximar(quem, 6 if pesa >= 0 else -6)
	if efeito.has("marca") and not efeito.marca in marcas:
		marcas.append(efeito.marca)
	return efeito


# --- Seu João ----------------------------------------------------------------

# O que você fez com a história: "acreditou", "aumentou", "desmascarou", "desculpou" ou "perguntou".
func ouvir_conto(como: String) -> void:
	Contador.anotar(contos, como, dia)
	aproximar(Contador.QUEM, Contador.PESA[como])
	for marca: String in ["joao_aprendiz", "joao_mudo"]:
		marcas.erase(marca)
	marcas.append_array(Contador.marcas(contos))


# --- Convivência: o que acontece dentro das casas ----------------------------

func aproximar(quem: String, quanto: int) -> void:
	var antes := nivel_de_afinidade(quem)
	intimidade[quem] = clampi(afinidade(quem) + Habilidades.simpatia(quanto, nivel("carisma")), -100, 100)
	var agora := nivel_de_afinidade(quem)
	if agora != antes:
		afinidade_mudou.emit(quem, antes, agora)
	if juras.has(quem) and afinidade(quem) >= Sentimentos.PAZES:
		perdoar(quem)  # quem deixou de odiar manda o homem embora


# --- Afinidade: para o resto do jogo consultar -------------------------------
# "quem" é o id: "Juca", "Zefa", "Ze"... Um id novo, de um estranho, começa em 0 sozinho.
# Para mudar, use aproximar(quem, +10) ou aproximar(quem, -10).

# De -100 a 100.
func afinidade(quem: String) -> int:
	return intimidade.get(quem, 0)


# "inimigo", "estranho", "conhecido", "amigo" ou "compadre".
func nivel_de_afinidade(quem: String) -> String:
	return Convivio.nivel(afinidade(quem))


# tem_afinidade("Ze", "amigo") é verdade para amigo e para compadre.
func tem_afinidade(quem: String, degrau: String) -> bool:
	return Convivio.alcanca(afinidade(quem), degrau)


# Quem chegou a esse degrau ou passou dele, do mais próximo ao menos.
func gente_com(degrau: String) -> Array[String]:
	var lista: Array[String] = []
	lista.assign(intimidade.keys().filter(func(quem: String) -> bool: return tem_afinidade(quem, degrau) and vivo(quem)))
	lista.sort_custom(func(a: String, b: String) -> bool: return intimidade[a] > intimidade[b])
	return lista


# Quem compraria a sua briga, e quem compraria uma briga com você.
func aliados() -> Array[String]:
	return gente_com("amigo")


func desafetos() -> Array[String]:
	var lista: Array[String] = []
	lista.assign(intimidade.keys().filter(func(quem: String) -> bool: return nivel_de_afinidade(quem) == "inimigo"))
	return lista


# --- Sentimentos: o que cada um sente pelo doutor e o que faz por isso --------

# "gosta", "admira", "ignora", "inveja", "raiva", "odeia" ou "quer_matar".
func sentimento(quem: String) -> String:
	return Sentimentos.sentimento(quem, afinidade(quem), honra, fama, dinheiro)


# Quem ainda pode vir hoje, do sentimento mais forte ao mais fraco. Quem quer matar não vem: manda alguém.
func quem_quer_vir() -> Array[String]:
	var lista: Array[String] = []
	if feito_hoje.filter(func(feito: String) -> bool: return feito.begins_with("veio:")).size() >= Sentimentos.VISITAS_POR_DIA:
		return lista
	# Um invejoso pode nunca ter falado com o doutor.
	for quem: String in intimidade.keys() + Sentimentos.INVEJOSOS.filter(func(id: String) -> bool: return not intimidade.has(id)):
		if vivo(quem) and not "veio:" + quem in feito_hoje and not quem in fieis and not quem in inimigos \
				and not sentimento(quem) in ["ignora", "quer_matar"]:
			lista.append(quem)
	lista.sort_custom(func(a: String, b: String) -> bool: return absi(afinidade(a)) > absi(afinidade(b)))
	return lista


# Uma vez por dia cada um. Devolve as moedas da gorjeta, para o aviso.
func demonstrar(quem: String, ato: Dictionary) -> int:
	feito_hoje.append("veio:" + quem)
	var efeito := ato.duplicate()
	if ato.get("gorjeta", false):
		efeito.dinheiro = Sentimentos.gorjeta(honra)
	conviver(quem, efeito)
	return int(efeito.get("dinheiro", 0))


# De noite, no máximo um: o capanga dele chega pela manhã, como o dos pacientes enganados.
func jurar_de_morte() -> void:
	for quem: String in intimidade:
		if sentimento(quem) == "quer_matar" and vivo(quem) and not quem in inimigos and not juras.has(quem):
			inimigos.append(quem)
			avisos.append("jurou:" + quem)
			return


# Quem manda recado três noites e não é ouvido para de mandar recado.
func contar_as_cobrancas() -> void:
	for quem: String in cobrancas.keys():
		if not quem in inimigos:
			cobrancas.erase(quem)
	for quem: String in inimigos.duplicate():
		cobrancas[quem] = cobrancas.get(quem, 0) + 1
		if cobrancas[quem] >= Sina.COBRANCAS:
			jurar(quem)
	if juras.has("povo") and honra > Sina.PERDAO_DO_POVO:
		perdoar("povo")
	elif honra <= Sina.HONRA_DO_POVO and juras.is_empty() and sina.randf() < Sina.CHANCE_DO_POVO:
		jurar("povo")


# O aviso sai de manhã, e o matador só vem no dia seguinte: há um dia para consertar.
# "motivo" vazio é o da conta de sempre: veneno, ódio ou engano.
func jurar(quem: String, motivo := "") -> void:
	if juras.has(quem):
		return
	var envenenou := "veneno:" + quem in marcas
	juras[quem] = {"motivo": motivo if motivo != "" else Sina.motivo(quem, envenenou, afinidade(quem) <= Sentimentos.MORTE), "dia": dia + Sina.PREVINE}
	inimigos.erase(quem)  # agora é outro homem que vem
	cobrancas.erase(quem)
	if quem != "povo":
		intimidade[quem] = mini(afinidade(quem), Sina.ODIO)
	avisos.append("jura:" + quem)


# "" ou o nome de quem mandou o matador de hoje.
func quem_manda_matar() -> String:
	return Sina.quem_vem(juras, dia)


# Fugir compra um dia. A jura continua de pé.
func adiar_a_jura(quem: String) -> void:
	if juras.has(quem):
		juras[quem].dia = dia + 1


func perdoar(quem: String) -> void:
	var tinha := juras.has(quem)
	juras.erase(quem)
	cobrancas.erase(quem)
	inimigos.erase(quem)
	if quem != "povo":
		fazer_as_pazes(quem)
	if tinha:
		desistiu.emit(quem)


func fazer_as_pazes(quem: String) -> void:
	if afinidade(quem) < Sentimentos.PAZES:
		intimidade[quem] = Sentimentos.PAZES


# --- Os jeitos de falar: convencer, mentir, intimidar e ignorar ---------------

# Quanto vai escrito no botão. Muda com a oratória, a fama e o que a pessoa sente por você.
func chance_do_jeito(jeito: String, quem: String) -> int:
	return Prosa.chance(jeito, chance_de_convencer(), chance_de_intimidar(), afinidade(quem), Dificuldade.resiste(Dificuldade.de(quem), jeito))


# Sorteia, ensina e muda a afinidade. Uma mentira que cola fica guardada e pode aparecer depois.
func tentar_jeito(jeito: String, quem: String) -> bool:
	var deu: bool = dado.randf() * 100 < chance_do_jeito(jeito, quem)
	if jeito != "ignorar":
		praticar("intimidacao" if jeito == "intimidar" else "oratoria", PONTOS_POR_USO)
	if jeito == "mentir" and deu:
		mentiras.append({"quem": quem, "dia": dia + dado.randi_range(2, 5)})
	if jeito == "intimidar" and not deu:
		levantar_suspeita(5)  # quem não teve medo vai contar
	aproximar(quem, Prosa.PESA[jeito]["sim" if deu else "nao"])
	return deu


# Calar gasta o assunto de hoje, como qualquer resposta.
func ignorar(quem: String) -> void:
	feito_hoje.append(quem)
	conversas[quem] = conversas.get(quem, 0) + 1
	tentar_jeito("ignorar", quem)


# Numa conversa solta, uma tentativa por dia com cada um.
func falar_solto(jeito: String, quem: String) -> bool:
	feito_hoje.append("jeito:" + quem)
	var deu := tentar_jeito(jeito, quem)
	var muda: Dictionary = Prosa.SOLTA[jeito]["sim" if deu else "nao"]
	aplicar({"dinheiro": muda.get("dinheiro", 0), "honra": muda.get("honra", 0), "fama": muda.get("fama", 0)})
	return deu


func pedir_perdao(quem: String) -> bool:
	feito_hoje.append("perdao:" + quem)
	var deu: bool = dado.randf() * 100 < chance_do_jeito("convencer", quem)
	praticar("oratoria", PONTOS_POR_USO)
	if deu:
		aproximar(quem, Prosa.PERDAO)
	return deu


# --- O que só se pede a um amigo ---------------------------------------------

# Zero é "pode pedir agora".
func dias_para_pedir(quem: String, degrau: String) -> int:
	return maxi(0, pedidos.get(quem + ":" + degrau, 0) - dia)


func pedir_a(quem: String, degrau: String, pedido: Dictionary) -> void:
	pedidos[quem + ":" + degrau] = dia + Prosa.DIAS_ENTRE_PEDIDOS
	aplicar({"dinheiro": int(pedido.get("dinheiro", 0)), "honra": int(pedido.get("honra", 0)), "fama": int(pedido.get("fama", 0))})
	levantar_suspeita(int(pedido.get("suspeita", 0)))
	vida = clampi(vida + int(pedido.get("vida", 0)), mini(vida, 10), 100)
	for item: String in ["ervas", "garrafas", "especiais", "doses"]:
		mala[item] += int(pedido.get(item, 0))
	if pedido.has("pratica"):
		praticar(pedido.pratica, int(pedido.pontos))


# De noite, cada mentira que venceu aparece ou é esquecida. O risco é o mesmo do tônico.
func cobrar_mentiras() -> void:
	var vencidas := mentiras.filter(func(mentira: Dictionary) -> bool: return mentira.dia <= dia)
	mentiras = mentiras.filter(func(mentira: Dictionary) -> bool: return mentira.dia > dia)
	for mentira in vencidas:
		if dado.randf() < risco_de_descoberta(nivel("oratoria")):
			aproximar(mentira.quem, Prosa.MENTIRA_DESCOBERTA)
			aplicar({"dinheiro": 0, "honra": 0, "fama": -2})
			avisos.append("mentira:" + String(mentira.quem))


# Só dá para escolher o que se pode pagar, com moeda, erva ou garrafa.
func pode_viver(resposta: Dictionary) -> bool:
	var custo := maxi(int(resposta.get("custo", 0)), maxi(-int(resposta.get("dinheiro", 0)), -int(resposta.get("falha", {}).get("dinheiro", 0))))
	return dinheiro >= custo and mala.ervas >= -int(resposta.get("ervas", 0)) and (tem_tonico() or not resposta.has("garrafas"))


# Tudo o que uma escolha dentro de uma casa pode mudar.
func conviver(quem: String, efeito: Dictionary) -> void:
	aplicar({"dinheiro": int(efeito.get("dinheiro", 0)), "honra": int(efeito.get("honra", 0)), "fama": int(efeito.get("fama", 0))})
	levantar_suspeita(int(efeito.get("suspeita", 0)), efeito.get("crime", "queixa"))
	aproximar(quem, int(efeito.get("intimidade", 0)))
	if int(efeito.get("intimidade", 0)) > 0:
		praticar("carisma", 1)
	alimentar(int(efeito.get("fome", 0)), int(efeito.get("sede", 0)))
	mala.ervas += int(efeito.get("ervas", 0))
	if efeito.has("vida"):
		# Uma visita cansa ou machuca, mas não derruba.
		vida = clampi(vida + int(efeito.vida), mini(vida, 10), 100)
	if efeito.has("garrafas"):
		vender_tonico()
		vendas_hoje += 1  # Irmã Celeste conta esta também
	if efeito.has("pratica"):
		praticar(efeito.pratica, PONTOS_POR_USO)
	if efeito.has("marca"):
		marcas.append(efeito.marca)


# Com "quem", entra na conta o quanto esta pessoa é difícil de convencer. Sem, é a conversa com todo mundo.
func chance_de_convencer(quem := "") -> int:
	var chance := 35 + 10 * (nivel("oratoria") - 1) + 3 * (nivel("carisma") - 1) + roundi(0.2 * fama) + Reputacao.palavra(honra)
	chance += Estado.soma(estados(), "palavra")
	if "caco" in itens:
		chance += 5
	if "relogio" in itens:
		chance += 5  # homem que sabe as horas parece que sabe o resto
	if "paleto" in itens:
		chance += 10
	return maxi(5, chance - Dificuldade.resiste(Dificuldade.de(quem), "convencer"))


# O que vai escrito no botão de uma resposta que pode falhar: "(convencer: 45%)" ou "(intimidar: 25%)".
func chance_escrita(resposta: Dictionary, quem := "") -> String:
	if resposta.get("intimidar", false):
		return "     (intimidar: %d%%)" % chance_de_intimidar(quem)
	return "     (convencer: %d%%)" % chance_de_convencer(quem)


func chance_de_intimidar(quem := "") -> int:
	var chance := mini(Habilidades.chance_de_intimidar(nivel("intimidacao"), nivel("vigor"), honra) + (10 if "patente" in itens else 0), 95)
	return clampi(chance - Dificuldade.resiste(Dificuldade.de(quem), "intimidar"), 5, 95)


# Meter medo custa honra mesmo quando funciona. Quando não funciona, a pessoa vai contar.
func intimidar(quem := "") -> bool:
	var chance := chance_de_intimidar(quem)
	praticar("intimidacao", PONTOS_POR_USO)
	aplicar({"dinheiro": 0, "honra": -3, "fama": 0})
	if dado.randf() * 100 < chance:
		return true
	levantar_suspeita(5)
	return false


# --- Bichos: as contas estão em Habilidades. A amizade de cada bicho é de quem chama.

func chance_de_carinho(amizade: int, arisco: int) -> int:
	return mini(Habilidades.chance_de_carinho(nivel("animais"), amizade, arisco) + (15 if "berrante" in itens else 0), 100)


func chance_de_ataque(amizade: int, bravo: int) -> int:
	return Habilidades.chance_de_ataque(nivel("animais"), amizade, bravo)


func aceita_sela(exige: int) -> bool:
	return Habilidades.aceita_sela(nivel("montaria"), nivel("animais"), exige)


# Cada bicho ensina uma vez por dia. Repetir o carinho no mesmo não ensina mais nada.
func aprender_com_bicho(nome: String) -> void:
	if not "bicho:" + nome in feito_hoje:
		feito_hoje.append("bicho:" + nome)
		praticar("animais", PONTOS_POR_USO)


# O preço de uma coisa para este doutor: o carisma dá desconto, e o nome dele pesa para os dois lados.
func preco_para(moedas: int) -> int:
	return Politica.preco(Habilidades.preco_para(Reputacao.preco(moedas, honra, fama), nivel("carisma")), self)


# O guarda da porteira pode ceder antes da hora. Cada ponto de fama que falta tira 2 da chance.
func chance_na_porteira(qual: int, no_grito: bool) -> int:
	var falta := maxi(0, int(Cidades.LISTA[qual].fama) - fama)
	return clampi((chance_de_intimidar() if no_grito else chance_de_convencer()) - 2 * falta, 0, 95)


# Uma tentativa por dia. Só a próxima cidade pode abrir, e conversa nenhuma vale pela carta da capital.
func tentar_porteira(qual: int, no_grito: bool) -> bool:
	if qual != cidades_abertas or "porteira" in feito_hoje or Cidades.LISTA[qual].has("marca"):
		return false
	var chance := chance_na_porteira(qual, no_grito)
	feito_hoje.append("porteira")
	praticar("intimidacao" if no_grito else "oratoria", PONTOS_POR_USO)
	if no_grito:
		aplicar({"dinheiro": 0, "honra": -3, "fama": 0})
	if dado.randf() * 100 >= chance:
		return false
	cidades_abertas += 1
	return true


# --- O corpo do doutor: fome, sede, fôlego e doença ---------------------------

# Mata a fome e a sede em tantos pontos, de 0 a 100. Número negativo dá fome ou sede.
func alimentar(da_fome: int, da_sede: int) -> void:
	fome = clampi(fome - da_fome, 0, 100)
	sede = clampi(sede - da_sede, 0, 100)
	if da_sede >= 60:
		ressaca = false  # água cura ressaca


func gastar_corpo(quanto: Dictionary) -> void:
	alimentar(-quanto.fome, -quanto.sede)


# Com fome, com sede ou doente: menos fôlego, menos vida de noite e mais risco de adoecer.
func fraco() -> bool:
	return fome >= Habilidades.APERTA or sede >= Habilidades.APERTA or doente != ""


func arriscar(doenca: String, base: float) -> bool:
	if doente != "" or corpo.randf() >= Habilidades.chance_de_adoecer(base, nivel("saude"), fraco()) * Estado.vezes(estados(), "risco"):
		return false
	doente = doenca
	cama = Habilidades.dias_de_cama(nivel("saude"))
	return true


# Roda dentro de dormir(), depois que a vida subiu.
func passar_a_noite() -> void:
	folego = 1.0
	if doente != "":
		cama -= 1
		if cama <= 0:
			sarar()
			avisos.append("sarou")
		else:
			vida = mini(vida, 60)
			avisos.append("doente_" + doente)
	elif chove() and arriscar("maleita", Habilidades.MALEITA_NA_CHUVA):
		avisos.append("doente_" + doente)
	if fome < Habilidades.APERTA and sede < Habilidades.APERTA:
		praticar("saude", 1)
	gastar_corpo(POR_NOITE)
	if fome >= 100 or sede >= 100:
		# Dormir de estômago vazio enfraquece, mas não mata.
		vida = clampi(vida - 30, mini(vida, 10), 100)
	if ressaca:
		alimentar(0, -25)
		avisos.append("ressaca")
	if fome >= Habilidades.APERTA:
		avisos.append("fome")
	if sede >= Habilidades.APERTA:
		avisos.append("sede")


# --- O asseio e o estado do doutor: as contas estão em regras/estado.gd ---------

func estados() -> Array[String]:
	return Estado.quais(self)


# Avisa só no dia em que o prazo vence.
func sujar(noites: int) -> void:
	for cuidado: String in asseio:
		var antes := Estado.passou(asseio, cuidado)
		asseio[cuidado] += noites if cuidado == "banho" else 1
		if not antes and Estado.passou(asseio, cuidado):
			avisos.append("falta_" + cuidado)


func cuidar_de_si(cuidado: String) -> void:
	asseio[cuidado] = 0


# Alguém viu o doutor de pijama na rua. Devolve falso quando a vila já cansou do assunto.
func visto_de_pijama() -> bool:
	var vezes := feito_hoje.count("pijama")
	if vezes >= Estado.VEXAMES_POR_DIA:
		return false
	feito_hoje.append("pijama")
	var custo: Dictionary = Estado.VEXAME if vezes == 0 else Estado.VEXAME_DE_NOVO
	aplicar({"dinheiro": 0, "honra": 0, "fama": custo.fama})
	levantar_suspeita(custo.suspeita, "pijama")
	return true


func sarar() -> void:
	doente = ""
	cama = 0
	praticar("saude", 5)


# O doutor toma o próprio remédio: uma dose caseira ou o preço dele. Resfriado só passa com repouso.
func pode_se_tratar() -> bool:
	return doente != "" and Doencas.e_grave(doente) and pode_usar(Doencas.DOENCAS[doente].remedio)


func tratar_de_si() -> void:
	if pode_se_tratar():
		dinheiro -= usar_remedio(Doencas.DOENCAS[doente].remedio)
		sarar()


func pode_comer_em_casa() -> bool:
	return dinheiro >= COMIDA_DE_CASA and fome > 0


func comer_em_casa() -> void:
	if pode_comer_em_casa():
		dinheiro -= COMIDA_DE_CASA
		alimentar(60, 0)


# Correr gasta fôlego, e parar devolve. Devolve falso quando não dá mais para correr.
func correr(delta: float) -> bool:
	if folego <= 0.0:
		return false
	folego = maxf(0.0, folego - delta / (Habilidades.folego_total(nivel("vigor"), fraco()) * Estado.vezes(estados(), "folego")))
	if folego == 0.0:
		# Só ensina quem corre até o fim.
		alimentar(0, -4)
		if feito_hoje.count("correu") < CORRIDAS_POR_DIA:
			feito_hoje.append("correu")
			praticar("vigor", 1)
	return folego > 0.0


func descansar(delta: float) -> void:
	folego = minf(1.0, folego + delta / 6.0)


# --- Veneno ------------------------------------------------------------------

# Nicolau compra para os ratos. O que o freguês dele faz com o vidro, ninguém garante.
func vender_veneno() -> void:
	if mala.venenos <= 0 or not com_maleta():
		return
	mala.venenos -= 1
	dinheiro += VENENO_DE_RATO
	if corpo.randf() < 0.25:
		levantar_suspeita(SUSPEITA_DO_VENENO, "charlatanismo")
		recados.append("veneno_rato")


# --- Contas de apoio ---------------------------------------------------------

func aplicar(mudanca: Dictionary) -> void:
	dinheiro += mudanca.dinheiro
	honra = clampi(honra + mudanca.honra, -100, 100)
	fama = clampi(fama + mudanca.fama, 0, 100)
	cidades_abertas = Cidades.abertas_com(fama, cidades_abertas, marcas)


# O efeito de comer, beber ou usar alguma coisa, com as mesmas regras das lojas.
func sentir_compra(efeito: Dictionary) -> void:
	Comercio.sentir(efeito, self)


# Vale o nome do ramo ou um dos outros nomes dele: "persuasao" e "oratoria" são o mesmo.
func praticar(habilidade: String, quanto: int) -> void:
	var ramo := Habilidades.chave(habilidade)
	pontos[ramo] += quanto + int(ramo == Habilidades.chave("oratoria") and "chocalho" in itens)


func nivel(habilidade: String) -> int:
	return nivel_para(pontos[Habilidades.chave(habilidade)])


# Embaralha com o dado da partida, trocando cada posição com uma sorteada antes dela.
func embaralhar(numeros: Array) -> Array[int]:
	var lista: Array[int] = []
	lista.assign(numeros)
	for i in range(lista.size() - 1, 0, -1):
		var j := dado.randi_range(0, i)
		var guardado := lista[i]
		lista[i] = lista[j]
		lista[j] = guardado
	return lista


# Total de pontos para chegar a um nível: 0, 10, 30, 60, 100.
static func total_para(n: int) -> int:
	return 5 * n * (n - 1)


static func nivel_para(total: int) -> int:
	var n := 1
	while n < 5 and total >= total_para(n + 1):
		n += 1
	return n


static func risco_de_descoberta(oratoria: int) -> float:
	return RISCO_BASE - RISCO_POR_NIVEL * (oratoria - 1)
