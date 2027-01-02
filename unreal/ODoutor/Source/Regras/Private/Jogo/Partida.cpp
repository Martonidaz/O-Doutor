// Escrito por ferramentas/gd_para_cpp.py a partir de regras/partida.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Partida.h"

#include "Jogo/Borboleta.h"
#include "Jogo/Briga.h"
#include "Jogo/Caca.h"
#include "Jogo/Calendario.h"
#include "Jogo/Caminhos.h"
#include "Jogo/Casa.h"
#include "Jogo/Casos.h"
#include "Jogo/Cidades.h"
#include "Jogo/Comercio.h"
#include "Jogo/Contador.h"
#include "Jogo/Convivio.h"
#include "Jogo/Crimes.h"
#include "Jogo/Descoberta.h"
#include "Jogo/Dificuldade.h"
#include "Jogo/Doencas.h"
#include "Jogo/Dupla.h"
#include "Jogo/Estado.h"
#include "Jogo/Fogo.h"
#include "Jogo/Gado.h"
#include "Jogo/GuardaRoupa.h"
#include "Jogo/Habilidades.h"
#include "Jogo/Historia.h"
#include "Jogo/Impostos.h"
#include "Jogo/Missoes.h"
#include "Jogo/Namoro.h"
#include "Jogo/Oficio.h"
#include "Jogo/Politica.h"
#include "Jogo/Posse.h"
#include "Jogo/Prosa.h"
#include "Jogo/Receitas.h"
#include "Jogo/Reputacao.h"
#include "Jogo/Roca.h"
#include "Jogo/Segredo.h"
#include "Jogo/Sentimentos.h"
#include "Jogo/Sina.h"
#include "Jogo/Tempo.h"
#include "Jogo/Vida.h"

namespace doutor {

// A memória do jogo: dinheiro, honra, fama, habilidades, a mala e o que ainda vai acontecer.
// O Godot cria um só, com o nome Partida, e ele continua vivo quando a cena recomeça.

// Trocou quem está na mão do jogador, ou começou outra partida: os textos e as vozes mudam junto.
// Alguém passou a ver o médico de outro jeito: "antes" e "agora" são degraus de Convivio.DEGRAUS.
// Quem tinha jurado o doutor de morte desistiu.
// Outra partida tomou o lugar desta. Quem joga junto precisa saber.
Var Partida::DINHEIRO_INICIAL;
Var Partida::FAMA_INICIAL;
// a vila já esperava um médico
Var Partida::GARRAFAS_INICIAIS;
Var Partida::PACIENTES_POR_DIA;
Var Partida::TOTAL_DE_FICHAS;
Var Partida::PONTOS_POR_USO;
Var Partida::PONTOS_POR_VOLTAR;
Var Partida::RISCO_BASE;
// chance de cada mentira vir à tona
Var Partida::RISCO_POR_NIVEL;
// Os ramos de regras/habilidades.gd. "oratoria" é a persuasão, e "medicina", o exame.
Var Partida::HABILIDADES;
// Quanto sobem a fome e a sede, de 0 a 100, a cada doente atendido e a cada noite.
Var Partida::POR_DOENTE;
Var Partida::POR_NOITE;
Var Partida::COMIDA_DE_CASA;
// moedas
Var Partida::VENENO_DE_RATO;
// o que Nicolau paga por um vidro
Var Partida::CORRIDAS_POR_DIA;
// quantas vezes por dia correr ensina
Var Partida::IMUNES;
// quem já teve a bexiga e não pega outra vez
Var Partida::ALUGUEL;
// por noite, de quem ficou com metade da vila
Var Partida::PAGAMENTO;
// o que paga quem foi curado
// O que uma dose de quinino custa em cada nível de plantas, do 1 ao 5.
Var Partida::CUSTO_DO_QUININO;
Var Partida::CUSTO_DOS_OUTROS;
Var Partida::PRECO_DO_TONICO;
Var Partida::TONICO_POR_NIVEL;
// quem conhece ervas dá a ele cor e gosto de remédio
Var Partida::EXTRA_DO_ESPECIAL;
// O que cada escolha muda em honra e fama. "agora" vale na hora; o resto, dias depois.
Var Partida::EFEITOS;
// na estrada, a caminho da cidade
// a mentira levava remédio de verdade dentro
// Às vezes alguém sara sem explicação: o remédio estava errado, ou nem era remédio.
// De cada cem casos perdidos, uns oito. O jogo não diz por quê, e ninguém na vila sabe.
Var Partida::CHANCE_DE_MILAGRE;
Var Partida::MILAGRE_COM_PENA;
// a pena da mãe-da-lua
// Quem foi seu paciente lembra disso quando você bate na porta.
Var Partida::LEMBRANCA;
Var Partida::CHANCE_DE_LEVANTAR;
// quando é o médico que cai
Var Partida::LEVANTAR_COM_FIGA;
// a figa de Cícero
Var Partida::SUSPEITA_DO_VENENO;
Var Partida::MILAGRE;
// Pacientes que não esquecem. As fichas dão a pista para quem lê com atenção.
Var Partida::PERIGOSOS;
// A bancada: o que cada receita gasta e onde guarda o resultado.
Var Partida::RECEITAS;
// O que o mascate vende. "comida" pode ser comprada todo dia; o resto, uma vez.
Var Partida::LOJA;
// O que vai para o arquivo quando a partida é guardada.
Var Partida::GUARDADOS;
// o fisco é o último: ler o dinheiro mexe na renda da semana
Var Partida::LUGARES_DE_GUARDAR;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Partida::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	DINHEIRO_INICIAL = 10;
	FAMA_INICIAL = 50;
	GARRAFAS_INICIAIS = 2;
	PACIENTES_POR_DIA = 2;
	TOTAL_DE_FICHAS = 20;
	PONTOS_POR_USO = 2;
	PONTOS_POR_VOLTAR = 3;
	RISCO_BASE = 0.20;
	RISCO_POR_NIVEL = 0.03;
	HABILIDADES = Var::lista({
		"oratoria"_t,
		"intimidacao"_t,
		"carisma"_t,
		"medicina"_t,
		"prescrever"_t,
		"plantas"_t,
		"alquimia"_t,
		"saude"_t,
		"vigor"_t,
		"montaria"_t,
		"animais"_t
	});
	POR_DOENTE = Var::dicio({{"fome", 10}, {"sede", 14}});
	POR_NOITE = Var::dicio({{"fome", 15}, {"sede", 20}});
	COMIDA_DE_CASA = 1;
	VENENO_DE_RATO = 8;
	CORRIDAS_POR_DIA = 4;
	IMUNES = 40;
	ALUGUEL = 5;
	PAGAMENTO = 10;
	CUSTO_DO_QUININO = Var::lista({4, 2, 1, 1, 1});
	CUSTO_DOS_OUTROS = Var::dicio({{"soro", 1}, {"xarope", 2}, {"limao", 2}, {"repouso", 0}});
	PRECO_DO_TONICO = 12;
	TONICO_POR_NIVEL = 2;
	EXTRA_DO_ESPECIAL = 4;
	EFEITOS = Var::dicio({
		{"tratar", Var::dicio({
			{"habilidade", "medicina"_t},
			{"agora", Var::dicio({{"honra", 0}, {"fama", 0}})},
			{"certo", Var::dicio({{"dinheiro", PAGAMENTO}, {"honra", 10}, {"fama", 5}})},
			{"errado", Var::dicio({{"dinheiro", 0}, {"honra", -5}, {"fama", -3}})},
			{"veneno", Var::dicio({{"dinheiro", 0}, {"honra", -20}, {"fama", -12}})},
			{"morreu", Var::dicio({{"dinheiro", 0}, {"honra", -8}, {"fama", -8}})}
		})},
		{"admitir", Var::dicio({
			{"habilidade", "oratoria"_t},
			{"agora", Var::dicio({{"honra", 3}, {"fama", -2}})},
			{"doente", Var::dicio({{"dinheiro", 0}, {"honra", 0}, {"fama", 0}})},
			{"outra", Var::dicio({{"dinheiro", 0}, {"honra", 0}, {"fama", 0}})},
			{"morreu", Var::dicio({{"dinheiro", 0}, {"honra", 0}, {"fama", -4}})}
		})},
		{"tonico", Var::dicio({
			{"habilidade", "oratoria"_t},
			{"agora", Var::dicio({{"honra", -10}, {"fama", 3}})},
			{"doente", Var::dicio({{"dinheiro", 0}, {"honra", -10}, {"fama", 0}})},
			{"outra", Var::dicio({{"dinheiro", 0}, {"honra", 0}, {"fama", 5}})},
			{"serviu", Var::dicio({{"dinheiro", 0}, {"honra", 0}, {"fama", 5}})},
			{"veneno", Var::dicio({{"dinheiro", 0}, {"honra", -20}, {"fama", -12}})},
			{"morreu", Var::dicio({{"dinheiro", 0}, {"honra", -25}, {"fama", -10}})}
		})}
	});
	CHANCE_DE_MILAGRE = 0.08;
	MILAGRE_COM_PENA = 0.16;
	LEMBRANCA = Var::dicio({
		{"certo", 18},
		{"milagre", 12},
		{"outra", 6},
		{"errado", -12},
		{"doente", -8},
		{"serviu", 18},
		{"veneno", -30},
		{"morreu", -40}
	});
	CHANCE_DE_LEVANTAR = 0.12;
	LEVANTAR_COM_FIGA = 0.25;
	SUSPEITA_DO_VENENO = 40;
	MILAGRE = Var::dicio({{"dinheiro", 0}, {"honra", 0}, {"fama", 6}});
	PERIGOSOS = Var::dicio({
		{"Luzia", "policia"_t},
		{"Januario", "policia"_t},
		{"Ambrosio", "policia"_t},
		{"Firmino", "vinganca"_t},
		{"Osorio", "vinganca"_t},
		{"Damasio", "vinganca"_t},
		{"Quiteria", "devoto"_t},
		{"Filo", "devoto"_t},
		{"Perpetua", "devoto"_t},
		{"Venancio", "devoto"_t}
	});
	RECEITAS = Var::dicio({
		{"tonico", Var::dicio({{"moedas", 2}, {"ervas", 0}, {"rende", "garrafas"_t}})},
		{"especial", Var::dicio({{"moedas", 2}, {"ervas", 1}, {"rende", "especiais"_t}})},
		{"dose", Var::dicio({{"moedas", 0}, {"ervas", 1}, {"rende", "doses"_t}})},
		{"veneno", Var::dicio({{"moedas", 1}, {"ervas", 1}, {"rende", "venenos"_t}, {"nivel", 2}})}
	});
	LOJA = Var::dicio({
		{"peneira", 3},
		{"fumo", 2},
		{"mingau", 3},
		{"livro", 20},
		{"estetoscopio", 25},
		{"paleto", 20},
		{"alambique", 40},
		{"comida", 10}
	});
	GUARDADOS = Var::lista({
		"dia"_t,
		"dinheiro"_t,
		"honra"_t,
		"fama"_t,
		"pontos"_t,
		"mala"_t,
		"receitas"_t,
		"itens"_t,
		"fila"_t,
		"pendentes"_t,
		"noticias"_t,
		"atendidos_hoje"_t,
		"vagas"_t,
		"conversas"_t,
		"amigos"_t,
		"feito_hoje"_t,
		"intimidade"_t,
		"vividas"_t,
		"favor"_t,
		"favores"_t,
		"cidades_abertas"_t,
		"cidades_vistas"_t,
		"vida"_t,
		"suspeita"_t,
		"inimigos"_t,
		"fieis"_t,
		"avisos"_t,
		"promessa"_t,
		"vendas_hoje"_t,
		"vendas_ontem"_t,
		"atendidos_ontem"_t,
		"cidade"_t,
		"ano"_t,
		"data"_t,
		"marcas"_t,
		"recados"_t,
		"ultima_cena"_t,
		"consultas"_t,
		"aparencia"_t,
		"chapeu_tirado"_t,
		"pecas_vistas"_t,
		"protegidos"_t,
		"mentiras"_t,
		"pedidos"_t,
		"fome"_t,
		"sede"_t,
		"doente"_t,
		"cama"_t,
		"acertos"_t,
		"tratados"_t,
		"asseio"_t,
		"de_pijama"_t,
		"ressaca"_t,
		"arma"_t,
		"chumbo"_t,
		"brigas"_t,
		"jogos"_t,
		"mapa_visto"_t,
		"jornada"_t,
		"levando"_t,
		"posses"_t,
		"emprestados"_t,
		"bichos"_t,
		"semente"_t,
		"cronica"_t,
		"ondas"_t,
		"passaram"_t,
		"teia"_t,
		"ecos"_t,
		"obras"_t,
		"mudancas"_t,
		"incendios"_t,
		"acaso_de_hoje"_t,
		"acasos_vistos"_t,
		"missoes"_t,
		"sabem"_t,
		"boato"_t,
		"rival"_t,
		"casa"_t,
		"despensa"_t,
		"descansando"_t,
		"veiculos"_t,
		"prontuario"_t,
		"retornos"_t,
		"da_vez"_t,
		"ultimo_tipo"_t,
		"obitos"_t,
		"pedidos_feitos"_t,
		"capoeira"_t,
		"juras"_t,
		"cobrancas"_t,
		"campo"_t,
		"povo"_t,
		"contos"_t,
		"politica"_t,
		"caminho"_t,
		"coracao"_t,
		"acusacoes"_t,
		"dupla"_t,
		"relogio"_t,
		"maleta"_t,
		"fisco"_t
	});
	LUGARES_DE_GUARDAR = 3;
}

// o da partida de agora, um dos três de arquivo_da()
// a hora da vila, de 7,5 a 29,5. Quem faz andar é vila/relogio.gd
// os testes desligam para a hora só mudar com os doentes
// o passeio pela casa e pelo consultório, na primeira vez. Os testes desligam
// quem viu o dia nascer na rua continua onde estava. Não vai para o arquivo
// Toda moeda que entra conta como renda, venha de onde vier. É sobre ela que se paga imposto.
// ervas, garrafas, especiais, doses e venenos
// as inventadas pelo jogador, como em regras/receitas.gd
// a ordem em que as fichas aparecem
// o que chegou na última noite
// quantos doentes vêm hoje: decidido de manhã, para ninguém surgir de noite
// quantas conversas já teve com cada morador
// os bichos que já ganharam carinho
// de 0 a 100
// de 0 a 100: quanto a polícia desconfia
// do que a polícia o acusa, e quanto pesa: regras/crimes.gd
// pacientes enganados que mandaram alguém atrás do doutor
// pacientes que viraram devotos
// chaves dos avisos da manhã, em textos/vila.json
// o dia do calendário, contado como em regras/calendario.gd
// o que já aconteceu na história e o que você escolheu
// o que a vila vai contar amanhã sobre a história
// o dia da última cena, para não haver duas no mesmo dia
// os testes desligam para jogar só a rotina
// quantas vezes tratou, admitiu e vendeu tônico, desde o começo
// o que cada morador sente pelo médico, de -100 a 100
// as cenas dentro das casas que já aconteceram
// o que você fez com as histórias de Seu João, como em regras/contador.gd
// o favor que o médico está levando agora, ou ""
// os favores já resolvidos
// quantas pessoas da vila não pegam mais a bexiga
// as que colaram e ainda podem aparecer: quem ouviu e em que dia
// em que dia cada amigo pode ajudar de novo: "Zefa:amigo" e o dia
// de 0 a 100: 0 é barriga cheia
// a doença que o próprio doutor pegou, ou ""
// dos tratamentos que já viraram notícia, quantos curaram
// quantas noites faltam para ela passar sozinha
// de 0 a 1. Não vai para o arquivo
// um dado só do corpo, para não mudar os outros sorteios
// partidas ganhas em cada mesa, em regras/mesas.gd
// um número para cada quadrado do mapa: 1 é visto
// o id e a etapa em que está. FEITA é acabada
// quem ou o que vai no animal: missao, tipo, nome e em qual bicho
// os animais e veículos do médico, pelo id de regras/posse.gd
// os que alguém deixou usar hoje
// a amizade e a fome de cada um, como em regras/bichos.gd
// cada missão começada: o passo em que está ("" se acabou), o dia e como acabou
// quem conhece o segredo do Bento, e a postura: ajuda, cala, cobra ou ataca
// de 0 a 100: quanta gente da vila ouviu que o doutor não é doutor
// de 0 a 100: o nome do doutor Praxedes. -1 enquanto ele não está na vila
// de 0 a 1. Não vai para o arquivo: quem fecha o jogo acorda sóbrio
// quantas noites desde o último banho, a última barba e o último corte
// os testes desligam para o dia começar na rua
// "verdade", "venda" ou "": o trato de hoje
// quantas já foram anunciadas nas notícias
// onde o médico está agora
// quem já conversou e o que só se faz uma vez por dia
// quem está jogando, os nomes e o corpo de quem ficou: regras/dupla.gd
// vazio: está na mão. Senão, onde ela ficou no chão: {"lugar": Vector3, "giro": float}
// o que Bento veste: uma peça de regras/guarda_roupa.gd para cada lugar do corpo
// o que volta para a cabeça quando quem joga põe o chapéu
// os móveis, as tintas e a escritura, como em regras/casa.gd
// insumos e produtos de regras/oficio.gd, e quantos há de cada
// a roça, a pesca, a caça e o gado: cada um com a sua parte, como em campo_novo()
// o que está curtindo no tacho
// o que ficou pronto nesta manhã. Não vai para o arquivo
// as peças que já foram anunciadas de manhã
// a que está na mão, como em regras/briga.gd, ou ""
// tiros para a garrucha
// quantas brigas acabaram de cada jeito
// o que já se passou com cada paciente. Quem lê de fora usa resultado_de() e vivo()
// quem piorou e vai voltar: paciente, ficha, doenca, tipo, fase, riscadas e dia
// o atendimento de quem espera agora, para fechar o jogo não sortear outro
// o dado dos atendimentos, separado pelo mesmo motivo do corpo
// os testes desligam para atender só o doente de todo dia
// não vai para o arquivo, e enquanto vale nada mais vai
// quantos golpes o mestre já ensinou: regras/capoeira.gd
// quem quer o doutor morto: {"Firmino": {"motivo": "veneno", "dia": 12}}
// há quantas noites cada inimigo manda recado sem resposta
// um dado só disto, para não mudar os outros sorteios
// O efeito borboleta. As contas e o jeito de usar estão em regras/borboleta.gd.
// de onde sai a sorte do acaso: abrir a partida de novo não muda o dia
// um dado só do acaso. Também não mexe nos outros sorteios
// o que aconteceu, com quem e em que dia
// as consequências que ainda vão chegar
// as que só acontecem uma vez e já foram
// por causa disto, aconteceu aquilo: o que o menu mostra
// as notícias desta manhã
// o que está quebrado e em que pé está o conserto: "casa:8", "loja:bodega", "janela:3"
// o que o mapa ganhou ou perdeu
// o último de cada lugar: a causa, quem estava dentro e quem morreu (regras/fogo.gd)
// o dia em que cada um veio pela última vez
// os testes desligam: nada vem do nada, e a sorte das ondas é sempre a mesma
// a vida dos moradores, como em regras/vida.gd: idade, peso, família, laços e quem já se foi
// o dado da vida dos moradores, separado para não mudar os outros sorteios
// o tempo passa para os moradores e eles saem à rua. Os testes desligam
// a vida que o jogador escolheu e os feitos em cada uma: regras/caminhos.gd
// se quer casar, com quem está e em que pé: regras/namoro.gd
// o dado dos trabalhos e do pedido, separado para não mudar os outros sorteios
// o governo, a campanha e o complô: regras/politica.gd
// o dado dos votos, separado pelo mesmo motivo dos outros
// quem sente alguma coisa vem procurar o doutor. Os testes desligam
// os testes desligam para ninguém aparecer no meio
// Na vila de outro doutor (rede/junta.gd), as coisas da própria vila esperam aqui. Em casa, está vazio.
// quantas vezes a vila do outro já foi montada nesta visita
void Partida::_init() {
	corpo["seed"] = 1878;
	clinica["seed"] = 1878;
	sina["seed"] = 1878;
	destino["seed"] = 1878;
	urna["seed"] = 1878;
	rumo["seed"] = 1878;
	comecar();
}

// No jogo, a saúde é sorte de verdade. Nos testes, a mesma partida adoece sempre no mesmo dia.
// "quem" é Dupla.ELE ou Dupla.ELA: com quem o jogador começa.
void Partida::comecar(Var quem, Var nomes) {
	da_casa = Var::dicio({});
	recomecou.emit({});
	dupla = Dupla::nova(quem, nomes);
	maleta = Var::dicio({});
	morto = false;
	dia = 1;
	relogio = Tempo::COMECO;
	acordar_em = Vector3::INF_;
	por_dinheiro(DINHEIRO_INICIAL);
	honra = 0;
	fama = FAMA_INICIAL;
	pontos = Var::dicio({});
	for (Var habilidade : cada(HABILIDADES)) {
		pontos[habilidade] = 0;
	}
	mala = Var::dicio({{"ervas", 0}, {"garrafas", GARRAFAS_INICIAIS}, {"especiais", 0}, {"doses", 0}, {"venenos", 0}});
	receitas = Var::lista({});
	itens = Var::lista({});
	fila = Var::lista({0});  // Seu Tonho é sempre o primeiro
	fila.append_array(embaralhar(range_(1, TOTAL_DE_FICHAS)));
	pendentes = Var::lista({});
	noticias = Var::lista({});
	atendidos_hoje = 0;
	vagas = PACIENTES_POR_DIA;
	conversas = Var::dicio({});
	amigos = Var::lista({});
	cidades_abertas = 1;
	cidades_vistas = 1;
	vida = 100;
	suspeita = 0;
	acusacoes = Var::dicio({});
	inimigos = Var::lista({});
	fieis = Var::lista({});
	avisos = Var::lista({});
	embriaguez = 0.0;
	promessa = ""_t;
	ano = 1878;
	data = Calendario::INICIO;
	marcas = Var::lista({});
	recados = Var::lista({});
	ultima_cena = 0;
	consultas = Var::dicio({{"tratar", 0}, {"admitir", 0}, {"tonico", 0}});
	intimidade = Var::dicio({});
	contos = Contador::novo_();
	vividas = Var::lista({});
	favor = ""_t;
	favores = Var::lista({});
	protegidos = IMUNES;
	mentiras = Var::lista({});
	pedidos = Var::dicio({});
	fome = 20;
	sede = 20;
	doente = ""_t;
	cama = 0;
	acertos = 0;
	tratados = 0;
	folego = 1.0;
	jogos = Var::dicio({});
	mapa_visto = Descoberta::novo_();
	jornada = Var::dicio({});
	levando = Var::dicio({});
	posses = Var::lista({"alazao"_t});
	emprestados = Var::lista({});
	bichos = Var::dicio({{"alazao", Var::dicio({{"amizade", 40}, {"fome", 20}})}});
	missoes = Var::dicio({});
	sabem = Var::dicio({});
	boato = 0;
	rival = -1;
	asseio = Dupla::asseio_novo(quem);
	de_pijama = false;
	ressaca = false;
	vendas_hoje = 0;
	vendas_ontem = 0;
	atendidos_ontem = 0;
	cidade = 0;
	feito_hoje = Var::lista({});
	aparencia = Dupla::corpo_novo(quem, true).at("aparencia");
	chapeu_tirado = "preto"_t;
	pecas_vistas = Var::lista({});
	casa = Casa::nova();
	despensa = Var::dicio({});
	descansando = Var::lista({});
	campo = campo_novo();
	prontos = Var::lista({});
	veiculos = Var::lista({});
	fisco = Impostos::nova();  // depois do dinheiro: o do começo não é renda
	arma = ""_t;
	chumbo = 0;
	brigas = Var::dicio({});
	prontuario = Var::dicio({});
	retornos = Var::lista({});
	da_vez = Var::dicio({});
	ultimo_tipo = ""_t;
	obitos = Var::lista({});
	pedidos_feitos = Var::lista({});
	capoeira = 0;
	juras = Var::dicio({});
	cobrancas = Var::dicio({});
	semente = (acasos_ligados ? Var(randi_()) : Var(7));
	acaso["seed"] = semente;
	cronica = Var::lista({});
	ondas = Var::lista({});
	passaram = Var::lista({});
	teia = Var::lista({});
	ecos = Var::lista({});
	obras = Var::dicio({});
	mudancas = Var::lista({});
	acaso_de_hoje = Var::dicio({});
	acasos_vistos = Var::dicio({});
	incendios = Var::dicio({});
	povo = Vida::nova(eu());
	politica = Politica::nova();
	caminho = Caminhos::novo_();
	coracao = Namoro::novo_();
	protagonista_mudou.emit({});
}

// --- Os dois protagonistas ---------------------------------------------------
Bol Partida::e_ela() {
	return dupla.at("agora") == Dupla::ELA;
}

Tex Partida::meu_nome() {
	return dupla.at("nomes").at(dupla.at("agora"));
}

void Partida::trocar_de_protagonista() {
	Dupla::trocar(eu());
	protagonista_mudou.emit({});
}

// --- Efeito borboleta: para o resto do jogo usar -----------------------------
// "o_que" é um verbo no passado, e "quem" é o id: anotar("curou", "Rita"). "nome" é para quem não tem ficha.
void Partida::anotar(Tex o_que, Tex quem, Tex nome) {
	Borboleta::anotar(eu(), o_que, quem, nome);
}

// Quantas vezes aconteceu. Sem "quem", com qualquer um; com "dias", só nos últimos.
Int Partida::aconteceu(Tex o_que, Tex quem, Int dias) {
	return Borboleta::aconteceu(eu(), o_que, quem, dias);
}

Var Partida::campo_novo() {
	return Var::dicio({{"roca", Roca::nova()}, {"pesca", Var::dicio({{"vara", false}, {"iscas", 0}, {"recordes", Var::dicio({})}})}, {"caca", Var::dicio({{"arapuca", Var::dicio({})}, {"dias", Var::lista({})}, {"fechado", 0}})}, {"gado", Var::dicio({{"vaca", ""_t}})}});
}

// --- Guardar -----------------------------------------------------------------
// A primeira é o "partida.save" de quando só havia uma: quem já jogava encontra a sua no lugar 1.
Tex Partida::arquivo_da(Int lugar) {
	return arquivo.get_base_dir().path_join((lugar == 1 ? Var("partida.save"_t) : Var("partida-%d.save"_t % lugar)));
}

Var Partida::ocupados() {
	return range_(1, LUGARES_DE_GUARDAR + 1).filter(funcao([=, this](Int lugar) -> Var { return FileAccess::file_exists(arquivo_da(lugar)); }));
}

Bol Partida::tem_guardada() {
	return !ocupados().is_empty();
}

// O lugar da partida guardada por último, ou 0 se não há nenhuma.
Int Partida::ultima() {
	Fixo qual = 0;
	for (Int lugar : cada(ocupados())) {
		if (qual == 0 || FileAccess::get_modified_time(arquivo_da(lugar)) > FileAccess::get_modified_time(arquivo_da(qual))) {
			qual = lugar;
		}
	}
	return qual;
}

// A partir daqui, guardar() e carregar() usam este lugar.
void Partida::escolher(Int lugar) {
	arquivo = arquivo_da(lugar);
}

// O que a tela das partidas mostra, sem mexer na partida de agora. Vazio quando o arquivo está estragado.
Var Partida::resumo(Int lugar) {
	Fixo entrada = FileAccess::open(arquivo_da(lugar), FileAccess::READ_);
	Var tudo = (entrada ? Var(entrada.chama("get_var", {})) : Var(Var()));
	if (!tudo.e_do_tipo("Dictionary")) {
		return Var::dicio({});
	}
	Var onde = Cidades::LISTA.at(clampi_(tudo.get("cidade"_t, 0), 0, Cidades::LISTA.size() - 1));
	Fixo dois = Dupla::conferir(tudo.get("dupla"_t, Var::dicio({})));
	return Var::dicio({{"dia", tudo.get("dia"_t, 1)}, {"dinheiro", tudo.get("dinheiro"_t, 0)}, {"cidade", onde.at("nome")}, {"nome", Dupla::nome_de(dois.at("agora"), dois)}});
}

void Partida::apagar(Int lugar) {
	for (Tex nome : cada(Var::lista({arquivo_da(lugar), arquivo_da(lugar) + ".novo"_t}))) {
		if (FileAccess::file_exists(nome)) {
			DirAccess::remove_absolute(nome);
		}
	}
}

void Partida::guardar() {
	if (morto) {
		return;
	}
	Fixo tudo = Var::dicio({});
	for (Var nome : cada(GUARDADOS)) {
		tudo[nome] = da_casa.get(nome, le(nome));  // em visita, a vila que vai para o arquivo é a própria
	}
	DirAccess::make_dir_recursive_absolute(arquivo.get_base_dir());
	// Escreve num arquivo novo e só depois troca. Se a energia ou a bateria acabar no meio, o antigo está inteiro.
	Fixo novo_ = arquivo + ".novo"_t;
	Fixo saida = FileAccess::open(novo_, FileAccess::WRITE_);
	if (saida == Var()) {
		push_warning_("A partida não foi guardada: "_t + error_string_(FileAccess::get_open_error()));
		return;
	}
	saida.chama("store_var", {tudo});
	Fixo erro = saida.chama("get_error", {});
	saida.chama("close", {});
	if (erro == 0) {
		erro = DirAccess::rename_absolute(novo_, arquivo);
	}
	if (erro != 0) {
		push_warning_("A partida não foi guardada: "_t + error_string_(erro));
	}
}

// Devolve falso se o arquivo não existe ou está estragado, e a partida fica como estava.
Bol Partida::carregar() {
	Fixo entrada = FileAccess::open(arquivo, FileAccess::READ_);
	if (entrada == Var()) {
		return false;
	}
	Var tudo = entrada.chama("get_var", {});
	if (!tudo.e_do_tipo("Dictionary")) {
		return false;
	}
	comecar();
	data = Calendario::SEM_DATA;  // partidas antigas não tinham: a história refaz a conta
	for (Var nome : cada(GUARDADOS)) {
		// Um arquivo de uma versão antiga pode não ter todos os campos.
		if (!tudo.has(nome)) {
			continue;
		}
		if (Var::lista({"pontos"_t, "mala"_t, "asseio"_t, "campo"_t}).contem(nome)) {
			le(nome).merge(tudo.at(nome), true);  // o que ainda não existia fica como em comecar()
		} else {
			por(nome, tudo.at(nome));
		}
	}
	aparencia = GuardaRoupa::NO_COMECO.merged(aparencia, true);  // as partidas antigas não tinham cabelo
	dupla = Dupla::conferir(dupla);
	if (e_ela()) {
		asseio.erase("barba"_t);
	}
	protagonista_mudou.emit({});
	if (!tudo.has("fisco"_t)) {
		fisco = Impostos::nova();
	}
	if (EmOrdem{[&](const Var& o1, const Var& o2) { return o1 != o2; }, mapa_visto.size(), Descoberta::novo_().size()}.valor() || !tudo.has("mapa_visto"_t)) {
		mapa_visto = Descoberta::novo_();
		for (Var i : cada(cidades_abertas)) {  // quem já andou por lá não esquece
			Descoberta::ver(mapa_visto, Cidades::LISTA.at(i).at("centro"), 34.0);
		}
	}
	if (!tudo.has("vagas"_t)) {
		vagas = doentes_por_dia();
	}
	acaso["seed"] = hash_(Var::lista({semente, dia}));
	vida = maxi_(vida, 10);  // fechou o jogo caído: volta fraco, mas de pé
	return true;
}

// --- Consulta ----------------------------------------------------------------
// Aplica o efeito imediato e guarda o resto para um dos três dias seguintes.
// "receita" é uma do caderno do jogador: aí quem decide o remédio são os ingredientes dela.
// "extra" é o que a tela sabe do atendimento: tipo, fase, bicho, riscadas e paga (quanto do preço a família aceitou).
// Devolve "agora", as moedas que mudaram de mão, e o total que vai para o diário.
Var Partida::atender(Tex paciente, Tex acao, Tex doenca, Tex remedio, Bol examinou, Var receita, Tex jeito, Int minutos, Var extra) {
	if (receita) {
		remedio = Receitas::efeito(receita.at("ingredientes"));
	}
	Var efeito = EFEITOS.at(acao);
	Bol certo = remedio == Casos::remedio_de(doenca);
	Fixo desfecho = (Casos::grave(doenca) ? Var("doente"_t) : Var("outra"_t));
	if (acao == "tratar"_t) {
		desfecho = (certo ? Var("certo"_t) : Var("errado"_t));
	} else if (acao == "tonico"_t && certo && desfecho == "doente"_t) {
		desfecho = "serviu"_t;
	}
	if (remedio == Receitas::VENENO) {
		desfecho = Receitas::VENENO;
	}
	// O risco vale o da hora da mentira, antes de ela render prática.
	Fixo risco = (acao == "tonico"_t ? Var(risco_de_descoberta(nivel("oratoria"_t))) : Var(0.0));
	if (PERIGOSOS.get(paciente, "devoto"_t) != "devoto"_t) {
		risco *= 2;  // essa gente prova a garrafa
	}
	Fixo moedas = 0;
	if (acao == "tratar"_t) {
		moedas = (receita ? Var(0) : Var(-usar_remedio(remedio)));
	} else if (acao == "tonico"_t) {
		moedas = (receita ? Var(preco_da_receita(receita)) : Var(vender_tonico()));
		vendas_hoje += 1;
	}
	if (receita) {
		receita["garrafas"] -= 1;
	}
	Var receitou = Habilidades::JEITOS.at((acao == "tratar"_t ? Var(jeito) : Var("simples"_t)));
	Int honra_agora = efeito.at("agora").at("honra") + receitou.at("honra") + Casos::CRUEIS.get(remedio, 0);
	aplicar(Var::dicio({{"dinheiro", moedas}, {"honra", honra_agora}, {"fama", efeito.at("agora").at("fama") + receitou.at("fama")}}));
	Fixo como = estados();
	aplicar(Var::dicio({{"dinheiro", 0}, {"honra", Estado::soma(como, "honra"_t)}, {"fama", Estado::soma(como, "fama"_t)}}));
	praticar(efeito.at("habilidade"), PONTOS_POR_USO);
	if (acao == "tratar"_t) {
		praticar("prescrever"_t, PONTOS_POR_USO);
	}
	if (receitou.has("pratica"_t)) {
		praticar(receitou.at("pratica"), PONTOS_POR_USO);
	}
	Tex tipo = extra.get("tipo"_t, "doente"_t);
	if (Casos::TIPOS.at(tipo).has("pratica"_t) && acao != "tonico"_t) {
		praticar(Casos::TIPOS.at(tipo).at("pratica"), PONTOS_POR_USO);
	}
	// O exame também é medicina, mas cada habilidade conta uma vez por paciente.
	if (examinou && efeito.at("habilidade") != "medicina"_t) {
		praticar("medicina"_t, PONTOS_POR_USO);
	}
	Fixo caso = Var::dicio({{"dia", EmOrdem{[&](const Var& o1, const Var& o2) { return o1 + o2; }, dia, dado.chama("randi_range", {1, 3})}.valor()}, {"paciente", paciente}, {"acao", acao}, {"doenca", doenca}, {"desfecho", desfecho}, {"cidade", cidade}, {"descoberto", dado.chama("randf", {}) < risco && desfecho != "serviu"_t}, {"receita", receita.get("nome"_t, ""_t)}, {"visitado", false}, {"jeito", jeito}, {"prescrever", nivel("prescrever"_t)}, {"ritmo", Reputacao::ritmo(minutos)}, {"ficha", fila.at(0)}, {"remedio", remedio}});
	caso.merge(extra);
	anotar_no_prontuario(caso);
	pendentes.append(caso);
	Fixo depois = efeito_do_caso(caso);
	gastar_corpo(POR_DOENTE);
	arriscar(doenca, Habilidades::CONTAGIO.get(doenca, 0.0));
	consultas[acao] += 1;
	andar_a_fila();
	return Var::dicio({{"agora", moedas}, {"acertou", (acao == "admitir"_t ? Var(Var()) : Var(certo))}, {"dinheiro", moedas + depois.at("dinheiro")}, {"honra", honra_agora + depois.at("honra")}});
}

void Partida::andar_a_fila() {
	atendidos_hoje += 1;
	relogio += Tempo::CONSULTA;
	fila.pop_front();
	if (fila.is_empty()) {
		fila = embaralhar(fichas_da_vila());
	}
}

// O que um caso muda quando vira notícia. Partidas antigas não guardavam o jeito de receitar.
Var Partida::efeito_do_caso(Var caso) {
	// Bicho que morre pesa como um erro, e não como uma pessoa.
	Tex desfecho = (caso.at("desfecho") == "morreu"_t && caso.get("tipo"_t, ""_t) == "bicho"_t && caso.at("acao") == "tratar"_t ? Var("errado"_t) : Var(caso.at("desfecho")));
	Var efeito = EFEITOS.at(caso.at("acao")).get(desfecho, MILAGRE).duplicate();
	if (caso.at("acao") == "tratar"_t) {
		efeito = Habilidades::efeito_da_receita(efeito, caso.at("desfecho"), caso.get("jeito"_t, "simples"_t), caso.get("prescrever"_t, 1));
		Var ritmo = Reputacao::peso(caso.at("desfecho"), caso.get("ritmo"_t, "normal"_t));
		efeito["honra"] += ritmo.at("honra");
		efeito["fama"] += ritmo.at("fama");
	}
	efeito["dinheiro"] = pagamento(roundi_(efeito.at("dinheiro") * caso.get("paga"_t, 1.0)), caso.get("cidade"_t, 0));
	// O peso da mina rende uma moeda por cura. Quem tratou de graça não recebe nem essa.
	if (itens.contem("peso"_t) && caso.at("desfecho") == "certo"_t && efeito.at("dinheiro") > 0) {
		efeito["dinheiro"] += 1;
	}
	return efeito;
}

Int Partida::custo_do_remedio(Tex remedio) {
	Int custo = (remedio == "quinino"_t ? Var(CUSTO_DO_QUININO.at(nivel("plantas"_t) - 1)) : Var(CUSTO_DOS_OUTROS.get(remedio, Casos::CUSTOS.get(remedio, 0))));
	// Com a balança do ferreiro não se desperdiça pó.
	return (itens.contem("balanca"_t) && custo > 0 ? Var(maxi_(1, custo - 1)) : Var(custo));
}

// Gasta uma dose caseira, se houver. Senão, o remédio é comprado.
Int Partida::usar_remedio(Tex remedio) {
	Fixo custo = custo_do_remedio(remedio);
	if (custo > 0 && doses_a_mao() > 0) {
		mala["doses"] -= 1;
		return 0;
	}
	return custo;
}

Bol Partida::pode_usar(Tex remedio) {
	if (!com_maleta() && Casos::REMEDIOS_DA_MALETA.contem(remedio)) {
		return false;
	}
	return doses_a_mao() > 0 || EmOrdem{[&](const Var& o1, const Var& o2) { return o1 >= o2; }, dinheiro, custo_do_remedio(remedio)}.valor();
}

// A maleta é uma só, dos dois irmãos. Sem ela, o que é de vidro e de metal fica longe.
Bol Partida::com_maleta() {
	return maleta.is_empty();
}

Int Partida::doses_a_mao() {
	return (com_maleta() ? Var(mala.at("doses")) : Var(0));
}

Bol Partida::tem_tonico() {
	return com_maleta() && Var(mala.at("garrafas") + mala.at("especiais")) > 0;
}

Int Partida::preco_do_tonico() {
	Fixo preco = PRECO_DO_TONICO + TONICO_POR_NIVEL * (nivel("plantas"_t) - 1);
	return (mala.at("especiais") > 0 ? Var(preco + EXTRA_DO_ESPECIAL) : Var(preco));
}

Int Partida::vender_tonico() {
	Fixo preco = preco_do_tonico();
	if (mala.at("especiais") > 0) {
		mala["especiais"] -= 1;
	} else {
		mala["garrafas"] -= 1;
	}
	return preco;
}

// Medicina ensina a perguntar melhor: 2 perguntas no nível 1, até as 4 no nível 3.
Int Partida::perguntas_por_consulta() {
	Fixo com_o_que = Int(itens.contem("caderneta"_t)) + Int(itens.contem("termometro"_t));
	Fixo perguntas = EmOrdem{[&](const Var& o1, const Var& o2) { return mini_(o1, o2); }, 1 + nivel("medicina"_t) + com_o_que, Doencas::PERGUNTAS.size()}.valor();
	return (Estado::soma(estados(), "pergunta"_t) > 0 ? Var(maxi_(1, perguntas - 1)) : Var(perguntas));
}

Var Partida::exames_disponiveis() {
	Var exames = Var::lista({});
	if (nivel("medicina"_t) >= 2) {
		exames.append("baco"_t);
	}
	if (itens.contem("estetoscopio"_t)) {
		exames.append("pulmao"_t);
	}
	return exames;
}

// As duas primeiras cidades abertas trazem mais um doente por dia cada, a partir da manhã seguinte.
// As outras não: quatro consultas já enchem o dia, e o resto dele é de estrada e de missão.
Int Partida::doentes_por_dia() {
	return maxi_(1, PACIENTES_POR_DIA + mini_(cidades_abertas - 1, 2) + Reputacao::doentes(fama) + Politica::doentes(eu()));
}

Bol Partida::chove() {
	return Tempo::tempo_do_dia(dia, ano) == "chuva"_t;
}

Bol Partida::tem_paciente() {
	return atendidos_hoje < vagas;
}

Int Partida::pagamento(Int moedas, Int onde) {
	return roundi_(moedas * Cidades::LISTA.at(onde).at("paga"));
}

// --- Passagem do tempo -------------------------------------------------------
// Passa a noite: o que venceu vira notícia, e o resto continua esperando.
// Quem dorme na própria cama acorda de pijama. Na cadeia ou no chão, com a roupa de ontem.
void Partida::dormir(Bol na_cama) {
	if (e_visita()) {
		dormir_fora(na_cama);
		return;
	}
	de_pijama = na_cama && acorda_em_casa;
	ressaca = embriaguez > 0.35;
	Fixo de_ontem = noticias.duplicate();
	embriaguez = 0.0;
	relogio = Tempo::COMECO;
	dia += 1;
	data += 1;
	ano = EmOrdem{[&](const Var& o1, const Var& o2) { return maxi_(o1, o2); }, ano, Calendario::partes(data).at("year")}.valor();
	feito_hoje = Var::lista({});
	noticias = pendentes.filter(funcao([=, this](Var caso) -> Var { return caso.at("dia") <= dia; }));
	pendentes = pendentes.filter(funcao([=, this](Var caso) -> Var { return caso.at("dia") > dia; }));
	for (Var caso : cada(noticias)) {
		if (Var::lista({"errado"_t, "doente"_t}).contem(caso.at("desfecho")) && EmOrdem{[&](const Var& o1, const Var& o2) { return o1 < o2; }, dado.chama("randf", {}), (itens.contem("pena"_t) ? Var(MILAGRE_COM_PENA) : Var(CHANCE_DE_MILAGRE))}.valor()) {
			caso["desfecho"] = "milagre"_t;
			caso["descoberto"] = false;
		}
		anotar_uso(caso);
		evoluir(caso);
		aplicar(efeito_do_caso(caso));
		if (caso.at("acao") == "tratar"_t) {
			tratados += 1;
			acertos += Int(caso.at("desfecho") == "certo"_t);
		}
		if (vivo(caso.at("paciente"))) {
			aproximar(caso.at("paciente"), (caso.at("descoberto") ? Var(-30) : Var(LEMBRANCA.at(caso.at("desfecho")) + (caso.at("acao") == "admitir"_t ? Var(3) : Var(0)))));
		}
		if (caso.at("descoberto")) {
			// Metade: quem subiu mais cai de mais alto.
			fama = (itens.contem("terra"_t) ? Var(floori_(Var(fama * 2) / 3.0)) : Var(floori_(fama / 2.0)));
		}
		if (caso.at("desfecho") == Receitas::VENENO) {
			levantar_suspeita(SUSPEITA_DO_VENENO, "charlatanismo"_t);
		}
		reagir(caso);
	}
	avisos = recados.duplicate();
	recados.clear();
	if (!com_maleta()) {
		if (maleta.at("lugar").at("x") < 60) {  // em casa, ela só espera ao lado da cama
			avisos.append("maleta_voltou"_t);
		}
		maleta = Var::dicio({});
	}
	cobrar_promessa();
	cobrar_mentiras();
	jurar_de_morte();
	contar_as_cobrancas();
	suspeita = maxi_(0, suspeita - (itens.contem("assobio"_t) ? Var(20) : Var(10)) - Politica::muda("esquece"_t, 0, eu()));
	caducar();
	vida = (itens.contem("concha"_t) ? Var(100) : Var(mini_(100, vida + (fraco() ? Var(25) : Var(50)) + (itens.contem("rede"_t) ? Var(25) : Var(0)))));
	passar_a_noite();
	Posse::passar_a_noite(eu());
	if (na_cama) {  // quem acorda na cadeia ou na sarjeta não aproveita os móveis
		vida = mini_(100, EmOrdem{[&](const Var& o1, const Var& o2) { return o1 + o2; }, vida, Casa::conforto(eu())}.valor());
	}
	// Quem tem consultório bonito, ou charrete, é assunto na feira.
	aplicar(Var::dicio({{"dinheiro", 0}, {"honra", 0}, {"fama", EmOrdem{[&](const Var& o1, const Var& o2) { return o1 + o2; }, EmOrdem{[&](const Var& o1, const Var& o2) { return o1 + o2; }, Casa::fama_por_dia(eu()), (veiculos.contem("charrete"_t) ? Var(1) : Var(0))}.valor(), (itens.contem("jornal_emoldurado"_t) ? Var(1) : Var(0))}.valor()}}));
	sujar((na_cama ? Var(1) : Var(1 + Estado::NOITE_NO_CHAO)));
	Dupla::descansar(dupla);
	// Cada devoto deixa uma moeda na porta e fala de você na feira.
	aplicar(Var::dicio({{"dinheiro", fieis.size()}, {"honra", 0}, {"fama", fieis.size()}}));
	if (ano >= 1885 && marcas.contem("terra_aceitou"_t)) {
		por_dinheiro(dinheiro + ALUGUEL);
	}
	vendas_ontem = vendas_hoje;
	atendidos_ontem = atendidos_hoje;
	vendas_hoje = 0;
	atendidos_hoje = 0;
	Politica::amanhecer(eu());  // antes das vagas: o governo e o boicote mexem na fila
	vagas = doentes_por_dia();
	chamar_quem_piorou();
	Segredo::noite(eu(), falas_da_noite);
	prontos = Oficio::amanhecer(eu());
	if (vida_ligada) {
		Vida::amanhecer(eu());
	}
	Caminhos::amanhecer(eu());
	Namoro::amanhecer(eu());  // depois da vida: quem partiu esta noite já partiu
	acaso["seed"] = hash_(Var::lista({semente, dia}));
	Borboleta::passar_a_noite(eu(), de_ontem);
	Fogo::esquecer_os_velhos(eu());
	avisos.append_array(EmOrdem{[&](const Var& o1, const Var& o2) { return o1 + o2; }, EmOrdem{[&](const Var& o1, const Var& o2) { return o1 + o2; }, Roca::amanhecer(eu()), Caca::amanhecer(eu())}.valor(), Gado::amanhecer(eu(), Roca::sorte(dia, 30))}.valor());
	Impostos::amanhecer(eu());  // por último: o que entrou esta noite já é da conta
}

// Está na vila de outro doutor, com o corpo e a mala desta partida?
Bol Partida::e_visita() {
	return !da_casa.is_empty();
}

// A noite de quem está em visita: só o corpo passa por ela. O dia da vila quem vira é o dono.
void Partida::dormir_fora(Bol na_cama) {
	de_pijama = na_cama && acorda_em_casa;
	ressaca = embriaguez > 0.35;
	embriaguez = 0.0;
	avisos.clear();
	suspeita = maxi_(0, suspeita - (itens.contem("assobio"_t) ? Var(20) : Var(10)));
	caducar();
	vida = (itens.contem("concha"_t) ? Var(100) : Var(mini_(100, vida + (fraco() ? Var(25) : Var(50)) + (itens.contem("rede"_t) ? Var(25) : Var(0)))));
	passar_a_noite();
	Dupla::descansar(dupla);
	if (na_cama) {
		vida = mini_(100, EmOrdem{[&](const Var& o1, const Var& o2) { return o1 + o2; }, vida, Casa::conforto(eu())}.valor());
	}
	sujar((na_cama ? Var(1) : Var(1 + Estado::NOITE_NO_CHAO)));
}

// Anoiteceu com gente no alpendre: ninguém atende no escuro. Quem esperou continua na frente da fila amanhã,
// e cada um conta em casa que o doutor não apareceu. Devolve quantos foram embora.
Int Partida::fechar_o_consultorio() {
	Fixo esperavam = maxi_(0, vagas - atendidos_hoje);
	vagas = atendidos_hoje;
	aplicar(Var::dicio({{"dinheiro", 0}, {"honra", 0}, {"fama", -esperavam}}));
	return esperavam;
}

// O sol nasceu e o doutor não dormiu. O dia vira do mesmo jeito, só que o corpo não descansa.
void Partida::virar_a_noite() {
	Fixo antes = vida;
	dormir(false);
	vida = mini_(vida, antes);
	avisos.append("noite_em_claro"_t);
}

// Quem morreu ou foi embora não volta ao consultório.
Var Partida::fichas_da_vila() {
	return Vida::fichas_da_vila(eu());
}

// Gente comum só comenta. Gente perigosa faz alguma coisa.
void Partida::reagir(Var caso) {
	Tex jeito = PERIGOSOS.get(caso.at("paciente"), ""_t);
	caso["reacao"] = ""_t;
	if (!vivo(caso.at("paciente"))) {
		levantar_suspeita((caso.at("descoberto") ? Var(45) : Var(0)), "charlatanismo"_t);
		return;
	}
	if (caso.at("desfecho") == Receitas::VENENO && jeito == "vinganca"_t && !inimigos.contem(caso.at("paciente"))) {
		inimigos.append(caso.at("paciente"));
		cobrancas[caso.at("paciente")] = Sina::COM_VENENO;
		marcas.append("veneno:"_t + caso.at("paciente"));
		caso["reacao"] = "vinganca"_t;
	}
	if (caso.at("descoberto")) {
		levantar_suspeita((jeito == "policia"_t ? Var(45) : Var(20)), "charlatanismo"_t);
		if (jeito == "policia"_t) {
			caso["reacao"] = "denuncia"_t;
		} else if (jeito == "vinganca"_t && !inimigos.contem(caso.at("paciente"))) {
			inimigos.append(caso.at("paciente"));
			caso["reacao"] = "vinganca"_t;
		}
	} else if (jeito == "devoto"_t && !fieis.contem(caso.at("paciente"))) {
		// Quem melhorou acredita, tenha sido o remédio ou a sorte.
		Bol melhorou = Var::lista({"certo"_t, "milagre"_t, "serviu"_t}).contem(caso.at("desfecho")) || (caso.at("acao") == "tonico"_t && caso.at("desfecho") == "outra"_t);
		if (melhorou && EmOrdem{[&](const Var& o1, const Var& o2) { return o1 < o2; }, dado.chama("randf", {}) * 100, fama}.valor()) {
			fieis.append(caso.at("paciente"));
			caso["reacao"] = "devocao"_t;
		}
	}
}

Flu Partida::chance_de_levantar() {
	return (itens.contem("figa"_t) ? Var(LEVANTAR_COM_FIGA) : Var(CHANCE_DE_LEVANTAR));
}

// Quem segurou o freio da mula apanha com mais firmeza.
void Partida::levar_golpe(Int dano) {
	dano = Habilidades::dano_sofrido(dano, nivel("vigor"_t));
	vida = maxi_(0, vida - (itens.contem("freio"_t) ? Var(roundi_(Var(dano * 2) / 3.0)) : Var(dano)));
}

// --- Polícia, vingança e devoção ---------------------------------------------
// "crime" é um de Crimes.TODOS: é o que o soldado vai dizer quando chegar.
void Partida::levantar_suspeita(Int quanto, Tex crime) {
	caducar();
	if (quanto > 0 && itens.contem("botao"_t)) {
		quanto = roundi_(quanto * 0.75);
	}
	if (quanto > 0 && itens.contem("bengala_do_finado"_t)) {
		quanto = roundi_(quanto * 0.8);  // ninguém gosta de desconfiar de quem anda com um morto
	}
	if (quanto > 0) {
		acusacoes[crime] = acusacoes.get(crime, 0) + quanto;
	}
	suspeita = clampi_(suspeita + quanto, 0, 100);
	caducar();
}

// Quando a polícia esquece o médico, esquece também o motivo.
void Partida::caducar() {
	if (suspeita == 0) {
		acusacoes = Var::dicio({});
	}
}

// O médico cometeu um dos crimes de regras/crimes.gd. "quem" é o id do prejudicado, se ele tem um.
void Partida::cometer(Tex crime, Tex quem, Bol visto) {
	anotar((crime == "briga"_t ? Var("bateu"_t) : Var("cometeu_"_t + crime)), quem);
	Fixo custo = Crimes::custo(crime, visto);
	aplicar(Var::dicio({{"dinheiro", 0}, {"honra", custo.at("honra")}, {"fama", custo.at("fama")}}));
	levantar_suspeita(custo.at("suspeita"), crime);
}

Int Partida::subornos_recentes() {
	return aconteceu("subornou"_t, ""_t, Crimes::LEMBRA);
}

Int Partida::preco_do_suborno() {
	return Crimes::preco_do_suborno(procurado(), subornos_recentes());
}

Int Partida::chance_de_suborno() {
	return EmOrdem{[&](const Var& o1, const Var& o2, const Var& o3) { return Crimes::chance_de_suborno(o1, o2, o3); }, procurado(), subornos_recentes(), nivel("carisma"_t)}.valor();
}

// Devolve "aceitou", "recusou" ou "" quando falta dinheiro. Quem recusa não fica com as moedas, e conta ao cabo.
Tex Partida::subornar() {
	Fixo preco = preco_do_suborno();
	if (dinheiro < preco) {
		return ""_t;
	}
	if (EmOrdem{[&](const Var& o1, const Var& o2) { return o1 >= o2; }, dado.chama("randf", {}) * 100, chance_de_suborno()}.valor()) {
		cometer("suborno"_t);
		return "recusou"_t;
	}
	por_dinheiro(dinheiro - preco);
	anotar("subornou"_t);
	aplicar(Var::dicio({{"dinheiro", 0}, {"honra", Crimes::LISTA.at("suborno").at("honra")}, {"fama", 0}}));
	suspeita = 0;
	caducar();
	return "aceitou"_t;
}

// De 0 a 3 estrelas.
Int Partida::procurado() {
	return clampi_(ceili_(Var(suspeita - 24) / 25.0), 0, 3);
}

void Partida::agredir() {
	cometer("briga"_t);
}

Bol Partida::convencer(Tex quem) {
	Fixo chance = chance_de_convencer(quem);  // a que o botão mostrou, antes de a prática mudar o nível
	praticar("oratoria"_t, PONTOS_POR_USO);
	return (dado.chama("randf", {}) * 100) < chance;
}

// --- Brigas e armas ----------------------------------------------------------
Var Partida::armas() {
	return Briga::ARMAS.keys().filter(funcao([=, this](Tex id) -> Var { return itens.contem(id); }));
}

// Mão vazia, a primeira arma, a segunda... e mão vazia outra vez.
void Partida::trocar_de_arma() {
	Var lista = Var::lista({""_t}) + armas();
	arma = lista.at((lista.find(arma) + 1) % lista.size());
}

Bol Partida::comprar_arma(Tex id) {
	Int custo = (id == "chumbo"_t ? Var(Briga::PRECO_DO_CHUMBO) : Var(Briga::ARMAS.at(id).at("preco")));
	if (dinheiro < custo || itens.contem(id) || (id == "chumbo"_t && !itens.contem("garrucha"_t))) {
		return false;
	}
	por_dinheiro(dinheiro - custo);
	if (id == "chumbo"_t) {
		chumbo += Briga::TIROS_POR_COMPRA;
	} else {
		ganhar_arma(id);
	}
	return true;
}

void Partida::ganhar_arma(Tex id) {
	if (!itens.contem(id)) {
		itens.append(id);
		chumbo += (id == "garrucha"_t ? Var(1) : Var(0));  // já vem carregada
	}
	arma = id;
}

// "ficha" é a dificuldade de quem está na frente, de regras/dificuldade.gd.
Int Partida::chance_na_briga(Tex jeito, Tex humor, Bol machucado, Var ficha) {
	Fixo base = chance_de_convencer();
	Fixo medo = 0;
	if (const Var caso_ = jeito; true) {
		if (caso_ == "intimidar"_t) {
			base = chance_de_intimidar();
			medo = (arma ? Var(Briga::ARMAS.at(arma).at("medo")) : Var(0));
		} else if (caso_ == "pagar"_t) {
			base = 60;
		}
	}
	return Briga::chance(jeito, humor, base, medo, brigas.get("venceu"_t, 0), machucado, Dificuldade::resiste(ficha, jeito));
}

// Tenta falar no meio da briga. Quem tenta aprende, mesmo quando não dá certo.
Bol Partida::falar_na_briga(Tex jeito, Tex humor, Bol machucado, Var ficha) {
	Fixo chance = chance_na_briga(jeito, humor, machucado, ficha);  // antes de a prática mudar o nível
	if (Var::lista({"intimidar"_t, "persuadir"_t}).contem(jeito)) {
		praticar((jeito == "intimidar"_t ? Var("intimidacao"_t) : Var("oratoria"_t)), PONTOS_POR_USO);
	}
	if ((dado.chama("randf", {}) * 100) < chance) {
		return true;
	}
	if (jeito == "intimidar"_t) {
		levantar_suspeita(5);
	}
	return false;
}

// Gasta o fôlego de um golpe. Devolve falso quando o golpe sai cansado.
Bol Partida::gastar_folego(Flu quanto) {
	Fixo parte = quanto / EmOrdem{[&](const Var& o1, const Var& o2) { return Briga::folego_total(o1, o2); }, nivel("vigor"_t), fraco()}.valor();
	Fixo tinha = folego >= parte;
	folego = maxf_(0.0, folego - parte);
	return tinha;
}

Var Partida::acabar_briga(Tex como, Bol comecou, Bol ele_tinha_arma) {
	brigas[como] = brigas.get(como, 0) + 1;
	if (comecou) {
		brigas["comecou"] = brigas.get("comecou"_t, 0) + 1;
	}
	Fixo efeito = Briga::fim(como, comecou, arma, ele_tinha_arma);
	aplicar(efeito);
	levantar_suspeita(efeito.at("suspeita"), "briga"_t);
	praticar("vigor"_t, PONTOS_POR_USO);
	return efeito;
}

void Partida::resolver_encontro(Var resultado, Tex quem) {
	aplicar(Var::dicio({{"dinheiro", Int(resultado.get("dinheiro"_t, 0))}, {"honra", Int(resultado.get("honra"_t, 0))}, {"fama", Int(resultado.get("fama"_t, 0))}}));
	levantar_suspeita(Int(resultado.get("suspeita"_t, 0)), resultado.get("crime"_t, "queixa"_t));
	if (resultado.get("perdoa"_t, false)) {
		perdoar(quem);
	}
	if (resultado.get("larga"_t, false)) {
		fieis.erase(quem);
	}
}

void Partida::foi_preso() {
	anotar("foi_preso"_t);
	por_dinheiro(floori_(dinheiro / 2.0));
	aplicar(Var::dicio({{"dinheiro", 0}, {"honra", 0}, {"fama", -10}}));
	suspeita = 0;
	acusacoes = Var::dicio({});
	dormir(false);
}

// Bebeu até cair.
void Partida::apagou() {
	anotar("bebeu_ate_cair"_t);
	por_dinheiro(maxi_(0, dinheiro - 5));
	aplicar(Var::dicio({{"dinheiro", 0}, {"honra", -2}, {"fama", -4}}));
	dormir(false);
}

// Quem bateu se dá por satisfeito.
void Partida::apanhou() {
	por_dinheiro(floori_(dinheiro / 2.0));
	mala["garrafas"] = 0;
	mala["especiais"] = 0;
	for (Var receita : cada(receitas)) {
		receita["garrafas"] = 0;
	}
	for (Var quem : cada(inimigos)) {
		fazer_as_pazes(quem);
	}
	inimigos = Var::lista({});
	dormir(false);
	vida = 100;
}

// --- História ----------------------------------------------------------------
Int Partida::chance_na_cena(Var tipo) {
	if (tipo.e_do_tipo("String") && tipo == "medicina"_t) {
		return mini_(20 + 15 * nivel("medicina"_t), 90);
	}
	return chance_de_convencer();
}

Bol Partida::tentar(Var tipo) {
	Fixo chance = chance_na_cena(tipo);
	praticar((tipo.e_do_tipo("String") ? Var("medicina"_t) : Var("oratoria"_t)), PONTOS_POR_USO);
	return (dado.chama("randf", {}) * 100) < chance;
}

// Guarda a escolha. "resultado" é a escolha ou, se a tentativa não deu certo, a falha dela.
void Partida::viver(Var cena, Var resultado) {
	Var efeitos = resultado.at("efeitos");
	aplicar(Var::dicio({{"dinheiro", Int(efeitos.get("dinheiro"_t, 0))}, {"honra", Int(efeitos.get("honra"_t, 0))}, {"fama", Int(efeitos.get("fama"_t, 0))}}));
	levantar_suspeita(Int(efeitos.get("suspeita"_t, 0)));
	// Uma cena machuca, mas não derruba: quem derruba é a rua.
	vida = clampi_(vida + Int(efeitos.get("vida"_t, 0)), 10, 100);
	if (efeitos.has("garrafas"_t)) {
		vender_tonico();
	}
	// Quem vendeu água por vacina não protege mais ninguém: a palavra é a mesma, o tubo não.
	if (efeitos.has("protege"_t) && !marcas.contem("peste_agua"_t)) {
		Bol fala_bem = efeitos.has("protege_bem"_t) && nivel("oratoria"_t) >= 3;
		protegidos += Int((fala_bem ? Var(efeitos.at("protege_bem")) : Var(efeitos.at("protege"))));
	}
	for (Tex chave : cada(Var::lista({"marca"_t, "marca2"_t}))) {
		if (resultado.has(chave)) {
			marcas.append(resultado.at(chave));
		}
	}
	if (resultado.has("inimigo"_t)) {
		inimigos.append(resultado.at("inimigo"));
	}
	if (resultado.get("recado"_t, ""_t) != ""_t) {
		recados.append(resultado.at("recado"));
	}
	if (cena.get("fecha_a_peste"_t, false)) {
		marcas.append(Historia::vila_depois(protegidos));
	}
	marcas.append("cena_"_t + Tex(cena.at("id")));
	ultima_cena = dia;
}

// --- Tratos do dia -----------------------------------------------------------
// "verdade" é com a Irmã Celeste: um dia inteiro sem vender tônico.
// "venda" é com Salustiano: pelo menos dois tônicos vendidos.
void Partida::cobrar_promessa() {
	if (promessa == "verdade"_t) {
		Fixo cumpriu = vendas_hoje == 0 && atendidos_hoje > 0;
		aplicar(Var::dicio({{"dinheiro", 0}, {"honra", (cumpriu ? Var(6) : Var(-6))}, {"fama", (cumpriu ? Var(1) : Var(0))}}));
		mala["ervas"] += (cumpriu ? Var(2) : Var(0));
		avisos.append((cumpriu ? Var("verdade_sim"_t) : Var("verdade_nao"_t)));
	} else if (promessa == "venda"_t) {
		Fixo cumpriu = vendas_hoje >= 2;
		aplicar(Var::dicio({{"dinheiro", (cumpriu ? Var(12) : Var(0))}, {"honra", (cumpriu ? Var(-4) : Var(0))}, {"fama", (cumpriu ? Var(0) : Var(-4))}}));
		avisos.append((cumpriu ? Var("venda_sim"_t) : Var("venda_nao"_t)));
	}
	promessa = ""_t;
}

// Voltar para ver o resultado ensina, seja para saber se curou ou se a mentira colou.
void Partida::visitar(Var caso) {
	if (caso.at("visitado")) {
		return;
	}
	caso["visitado"] = true;
	praticar(EFEITOS.at(caso.at("acao")).at("habilidade"), PONTOS_POR_VOLTAR);
}

// O nome da moita fica na lista do dia, para ela não crescer de novo antes de amanhã.
void Partida::colher(Tex moita) {
	mala["ervas"] += (itens.contem("cipo"_t) ? Var(2) : Var(1));
	feito_hoje.append(moita);
	praticar("plantas"_t, PONTOS_POR_USO);
}

// --- Os tipos de atendimento e o prontuário ----------------------------------
// O atendimento de quem está no alpendre agora. Sorteia uma vez só para cada vez da fila.
// Devolve tipo, doenca ("" se a consulta ainda vai sortear), fase, riscadas, pechincha e, se for o caso, bicho ou pedido.
Var Partida::atendimento() {
	Fixo vez = Var::lista({dia, atendidos_hoje, fila.at(0)});
	if (da_vez.get("vez"_t) != vez) {
		da_vez = sortear_atendimento();
		da_vez["vez"] = vez;
	}
	return da_vez;
}

Var Partida::sortear_atendimento() {
	Fixo novo_ = Var::dicio({{"tipo", "doente"_t}, {"doenca", ""_t}, {"fase", 1}, {"riscadas", Var::lista({})}, {"volta", false}});
	if (!casos_ligados) {
		return novo_;
	}
	// Cada aparelho sorteia sozinho, e precisa dar o mesmo doente. O nome Rede não pode aparecer aqui: alguns
	// testes leem este arquivo antes de ela existir, e fora da árvore não há rede.
	if (Var(false) && Var().chama("junto", {})) {
		clinica["seed"] = hash_(Var::lista({semente, dia, atendidos_hoje}));
	}
	for (Var retorno : cada(retornos)) {
		if (retorno.at("ficha") == fila.at(0)) {
			novo_.merge(retorno, true);
			novo_["volta"] = true;
			return novo_;
		}
	}
	if (dia == 1) {
		return novo_;
	}
	novo_["tipo"] = EmOrdem{[&](const Var& o1, const Var& o2) { return Casos::sortear_por_peso(o1, o2); }, Casos::pesos_dos_tipos(dia, ultimo_tipo), clinica.chama("randf", {})}.valor();
	ultimo_tipo = novo_.at("tipo");
	if (novo_.at("tipo") == "ferida"_t) {
		novo_["doenca"] = EmOrdem{[&](const Var& o1, const Var& o2) { return Casos::sortear_por_peso(o1, o2); }, Casos::pesos_das_feridas(nivel("medicina"_t)), clinica.chama("randf", {})}.valor();
		novo_["fase"] = Casos::ficha_da(novo_.at("doenca")).get("fase"_t, 1);
	} else if (novo_.at("tipo") == "bicho"_t) {
		novo_["bicho"] = Casos::BICHOS.at(EmOrdem{[&](const Var& o1, const Var& o2) { return o1 % o2; }, clinica.chama("randi", {}), Casos::BICHOS.size()}.valor());
	} else if (novo_.at("tipo") == "pedido"_t) {
		novo_["pedido"] = clinica.chama("randi", {});
	}
	return novo_;
}

// A pessoa quer pagar menos? Sorteia uma vez, na primeira pergunta, e guarda.
Bol Partida::vai_pechinchar(Tex paciente) {
	if (!casos_ligados || dia == 1) {
		return false;
	}
	if (!da_vez.has("pechincha"_t)) {
		da_vez["pechincha"] = EmOrdem{[&](const Var& o1, const Var& o2) { return o1 < o2; }, clinica.chama("randf", {}), Casos::chance_de_pechincha(lembranca_de(paciente), intimidade.get(paciente, 0))}.valor();
	}
	return da_vez.at("pechincha");
}

// Fecha o preço. "como" é "metade", "firme" ou "ervas". Devolve quanto do preço vai ser pago e como a conversa acabou.
Var Partida::pechinchar(Tex paciente, Tex como) {
	if (como == "ervas"_t) {
		mala["ervas"] += 2;
		aproximar(paciente, 4);
		return Var::dicio({{"paga", 0.0}, {"fim", "ervas"_t}});
	}
	if (como == "firme"_t) {
		if (convencer(paciente)) {
			return Var::dicio({{"paga", 1.0}, {"fim", "firme"_t}});
		}
		aproximar(paciente, -5);
		return Var::dicio({{"paga", 0.5}, {"fim", "nao_convenceu"_t}});
	}
	aplicar(Var::dicio({{"dinheiro", 0}, {"honra", 2}, {"fama", 0}}));
	aproximar(paciente, 5);
	return Var::dicio({{"paga", 0.5}, {"fim", "metade"_t}});
}

Int Partida::perguntas_para(Tex tipo) {
	Var tabela = Casos::TIPOS.at(tipo);
	Fixo quantas = perguntas_por_consulta();
	if (tabela.has("conta"_t)) {
		quantas = 1 + nivel(tabela.at("conta"));
	}
	if (tipo == "nervos"_t && tem_no_consultorio("biombo"_t)) {
		quantas += 1;  // atrás do biombo se fala mais
	}
	return mini_(quantas, tabela.at("perguntas").size());
}

// O que o doutor sabe examinar. Sem a maleta, parte disso ele só pode dizer que faria.
Var Partida::exames_para(Tex tipo) {
	if (tipo == "doente"_t) {
		return exames_disponiveis();
	}
	Var lista = Var::lista({});
	Var exames = Casos::TIPOS.at(tipo).get("exames"_t, Var::dicio({}));
	for (Tex exame : cada(exames)) {
		if (EmOrdem{[&](const Var& o1, const Var& o2) { return o1 >= o2; }, nivel("medicina"_t), exames.at(exame).get("nivel"_t, 99)}.valor() || itens.contem(exames.at(exame).get("item"_t, "-"_t))) {
			lista.append(exame);
		}
	}
	return lista;
}

// A maca e o biombo entram com a reforma do consultório, que guarda o que há em Partida.casa.consultorio.
Bol Partida::tem_no_consultorio(Tex movel) {
	Var casa = le("casa"_t);
	return casa.e_do_tipo("Dictionary") && casa.get("consultorio"_t, Var::dicio({})).get(movel, false);
}

Int Partida::chance_da_ferida(Tex ferida, Var passos, Int fase) {
	return EmOrdem{[&](const Var& o3, const Var& o4, const Var& o5) { return Casos::chance_da_ferida(ferida, passos, o3, o4, o5, fase); }, nivel("medicina"_t), itens, tem_no_consultorio("maca"_t)}.valor();
}

// Joga a sorte da ferida com a chance que estava na tela. Devolve o que entra em atender() como remédio.
Tex Partida::operar(Tex ferida, Var passos, Int fase) {
	return (EmOrdem{[&](const Var& o1, const Var& o2) { return o1 < o2; }, clinica.chama("randf", {}) * 100, chance_da_ferida(ferida, passos, fase)}.valor() ? Var("curativo"_t) : Var("malfeito"_t));
}

// Alguém que veio pedir, e não se tratar. "efeito" é a resposta escolhida ou a falha dela.
Var Partida::atender_pedido(Tex paciente, Tex pedido, Var efeito) {
	conviver(paciente, efeito);
	if (efeito.get("veneno"_t, false)) {
		mala["venenos"] -= 1;
	}
	if (efeito.get("dose"_t, false)) {
		mala["doses"] -= 1;
	}
	if (efeito.has("recado"_t)) {
		recados.append(efeito.at("recado"));
	}
	pedidos_feitos.append(pedido);
	Fixo ficha = abrir_prontuario(paciente);
	ficha.at("pedidos").append(Var::dicio({{"dia", dia}, {"pedido", pedido}, {"resposta", efeito.get("id"_t, ""_t)}}));
	gastar_corpo(POR_DOENTE);
	andar_a_fila();
	return Var::dicio({{"agora", Int(efeito.get("dinheiro"_t, 0))}, {"acertou", Var()}, {"dinheiro", Int(efeito.get("dinheiro"_t, 0))}, {"honra", Int(efeito.get("honra"_t, 0))}});
}

Var Partida::abrir_prontuario(Tex paciente) {
	if (!prontuario.has(paciente)) {
		prontuario[paciente] = Var::dicio({{"casos", Var::lista({})}, {"pedidos", Var::lista({})}});
	}
	return prontuario.at(paciente);
}

// Cada linha: dia, tipo, doenca, acao, remedio, fase, desfecho ("" enquanto a notícia não chega) e descoberto.
void Partida::anotar_no_prontuario(Var caso) {
	Var casos = abrir_prontuario(caso.at("paciente")).at("casos");
	caso["linha"] = casos.size();
	casos.append(Var::dicio({{"dia", dia}, {"tipo", caso.get("tipo"_t, "doente"_t)}, {"doenca", caso.at("doenca")}, {"acao", caso.at("acao")}, {"remedio", caso.at("remedio")}, {"fase", caso.get("fase"_t, 1)}, {"desfecho", ""_t}, {"descoberto", false}}));
	for (Var i : cada(range_(retornos.size() - 1, -1, -1))) {
		if (retornos.at(i).at("ficha") == caso.at("ficha")) {
			retornos.remove_at(i);
		}
	}
}

// O último atendimento cujo fim já se sabe, ou {} para quem nunca veio.
Var Partida::ultimo_caso(Tex paciente) {
	Var casos = prontuario.get(paciente, Var::dicio({})).get("casos"_t, Var::lista({}));
	for (Var i : cada(range_(casos.size() - 1, -1, -1))) {
		if (casos.at(i).at("desfecho") != ""_t) {
			return casos.at(i);
		}
	}
	return Var::dicio({});
}

// "certo", "errado", "milagre", "morreu"... ou "" para quem nunca se tratou ou ainda espera.
Tex Partida::resultado_de(Tex paciente) {
	return ultimo_caso(paciente).get("desfecho"_t, ""_t);
}

Tex Partida::lembranca_de(Tex paciente) {
	return Casos::lembranca(ultimo_caso(paciente));
}

// Está viva e ainda mora aqui. Quem foi embora também não atende a porta nem manda ninguém atrás do doutor.
Bol Partida::vivo(Tex paciente) {
	return Vida::mora(eu(), paciente);
}

// A noite decide se a doença parou, piorou ou levou o doente. Roda antes de a notícia mexer na honra.
void Partida::evoluir(Var caso) {
	caso["evoluiu"] = (casos_ligados && caso.has("ficha"_t) && vivo(caso.at("paciente")) ? Var(Casos::depois(caso, clinica.chama("randf", {}))) : Var(""_t));
	Bol gente = caso.get("tipo"_t, "doente"_t) != "bicho"_t;
	if (caso.at("evoluiu") == "morre"_t) {
		if (gente && Casos::NAO_MORREM.contem(caso.at("paciente"))) {
			caso["evoluiu"] = (Var::lista({"certo"_t, "serviu"_t}).contem(caso.at("desfecho")) ? Var(""_t) : Var("levado"_t));
		} else {
			if (caso.at("desfecho") == Receitas::VENENO) {
				levantar_suspeita(SUSPEITA_DO_VENENO, "charlatanismo"_t);
			}
			caso["desfecho"] = "morreu"_t;
			if (gente) {
				enterrar(caso);
			}
		}
	} else if (caso.at("evoluiu") == "piora"_t) {
		Var riscadas = caso.get("riscadas"_t, Var::lista({})).duplicate();
		riscadas.append_array(Casos::TIPOS.at(caso.get("tipo"_t, "doente"_t)).at("doencas").keys().filter(funcao([=](Tex outra) -> Var { return caso.at("acao") == "tratar"_t && outra != caso.at("doenca") && Casos::remedio_de(outra) == caso.at("remedio"); })));
		Fixo volta = Var::dicio({{"paciente", caso.at("paciente")}, {"ficha", caso.at("ficha")}, {"tipo", caso.get("tipo"_t, "doente"_t)}, {"doenca", caso.at("doenca")}, {"fase", mini_(caso.get("fase"_t, 1) + (caso.at("desfecho") == Receitas::VENENO ? Var(2) : Var(1)), Casos::FASE_FINAL)}, {"riscadas", riscadas}});
		if (caso.has("bicho"_t)) {
			volta["bicho"] = caso.at("bicho");
		}
		retornos = retornos.filter(funcao([=](Var outro) -> Var { return outro.at("ficha") != caso.at("ficha"); }));
		retornos.append(volta);
	}
	if (caso.has("linha"_t)) {
		prontuario.at(caso.at("paciente")).at("casos").at(caso.at("linha")).merge(Var::dicio({{"desfecho", caso.at("desfecho")}, {"descoberto", caso.at("descoberto")}}), true);
	}
}

void Partida::enterrar(Var caso) {
	Tex quem = caso.at("paciente");
	Vida::sair(eu(), quem, "morreu"_t, true);  // a casa, a família e o velório
	obitos.append(quem);
}

// Morreu ou foi embora: ninguém mais espera nada desta pessoa, nem ela do doutor.
void Partida::esquecer(Tex quem) {
	inimigos.erase(quem);
	juras.erase(quem);
	cobrancas.erase(quem);
	fieis.erase(quem);
	intimidade.erase(quem);
	mentiras = mentiras.filter(funcao([=](Var mentira) -> Var { return mentira.at("quem") != quem; }));
	sabem.erase(quem);
	Missoes::perder(eu(), quem);
	fila.erase(Vida::posicao_na_fila(quem));
	retornos = retornos.filter(funcao([=](Var outro) -> Var { return outro.at("paciente") != quem; }));
	if (fila.is_empty()) {
		fila = embaralhar(fichas_da_vila());
	}
}

// Quem piorou passa na frente da fila.
void Partida::chamar_quem_piorou() {
	for (Var retorno : cada(retornos)) {
		fila.erase(retorno.at("ficha"));
	}
	for (Var i : cada(range_(retornos.size() - 1, -1, -1))) {
		fila.push_front(retornos.at(i).at("ficha"));
	}
}

// --- Bancada e loja ----------------------------------------------------------
Int Partida::rendimento() {
	return EmOrdem{[&](const Var& o1, const Var& o2) { return o1 + o2; }, nivel("alquimia"_t), (itens.contem("alambique"_t) ? Var(1) : Var(0))}.valor();
}

Bol Partida::sabe_preparar(Tex receita) {
	return EmOrdem{[&](const Var& o1, const Var& o2) { return o1 >= o2; }, nivel("alquimia"_t), RECEITAS.at(receita).get("nivel"_t, 1)}.valor();
}

Bol Partida::pode_preparar(Tex receita) {
	return sabe_preparar(receita) && dinheiro >= RECEITAS.at(receita).at("moedas") && mala.at("ervas") >= RECEITAS.at(receita).at("ervas");
}

void Partida::preparar(Tex receita) {
	if (!pode_preparar(receita)) {
		return;
	}
	por_dinheiro(dinheiro - RECEITAS.at(receita).at("moedas"));
	mala["ervas"] -= RECEITAS.at(receita).at("ervas");
	Fixo a_mais = (receita == "dose"_t ? Var(Int(itens.contem("almofariz"_t)) + Int(itens.contem("saco"_t))) : Var(0));
	mala[RECEITAS.at(receita).at("rende")] += rendimento() + a_mais;
	praticar("alquimia"_t, PONTOS_POR_USO);
}

// --- Receitas do jogador -----------------------------------------------------
// As plantas do sertão só entram na bancada depois que o jogador encontrou cada uma.
Var Partida::ingredientes_a_mao() {
	return Receitas::INGREDIENTES.keys().filter(funcao([=, this](Tex id) -> Var { return !Receitas::INGREDIENTES.at(id).get("planta"_t, false) || conversas.has(id); }));
}

Bol Partida::pode_misturar(Var ingredientes) {
	Fixo custo = Receitas::custo(ingredientes);
	return Receitas::vale(ingredientes) && dinheiro >= custo.at("moedas") && mala.at("ervas") >= custo.at("ervas");
}

// Escreve no caderno. Devolve a receita, ou vazio se não couber ou faltar o nome.
Var Partida::criar_receita(Tex nome, Var ingredientes) {
	Fixo limpo = Receitas::acertar_nome(nome, receitas.map(funcao([=](Var outra) -> Var { return outra.at("nome"); })));
	if (limpo == ""_t || !Receitas::vale(ingredientes) || receitas.size() >= Receitas::NO_CADERNO) {
		return Var::dicio({});
	}
	receitas.append(Receitas::nova(limpo, ingredientes));
	return receitas.at(-1);
}

void Partida::preparar_receita(Var receita) {
	if (!pode_misturar(receita.at("ingredientes"))) {
		return;
	}
	Fixo custo = Receitas::custo(receita.at("ingredientes"));
	por_dinheiro(dinheiro - custo.at("moedas"));
	mala["ervas"] -= custo.at("ervas");
	receita["garrafas"] += rendimento();
	praticar("alquimia"_t, PONTOS_POR_USO);
}

// As receitas com garrafa cheia: as que dá para usar numa consulta.
Var Partida::receitas_prontas() {
	return receitas.filter(funcao([=](Var receita) -> Var { return receita.at("garrafas") > 0; }));
}

Int Partida::preco_da_receita(Var receita) {
	return EmOrdem{[&](const Var& o1, const Var& o2) { return o1 + o2; }, Receitas::preco(receita.at("ingredientes")), TONICO_POR_NIVEL * (nivel("plantas"_t) - 1)}.valor();
}

// Bento sabe o que a garrafa faz quando já estudou alquimia ou quando um doente mostrou.
Bol Partida::conhece(Var receita) {
	return receita.at("sabida") || nivel("alquimia"_t) >= 2;
}

// O caderno conta quem tomou e melhorou. Melhorar depois de tomar não prova que foi por causa.
void Partida::anotar_uso(Var caso) {
	for (Var receita : cada(receitas)) {
		if (receita.at("nome") == caso.get("receita"_t, ""_t)) {
			receita["usos"] += 1;
			if (Var::lista({"certo"_t, "serviu"_t, "outra"_t, "milagre"_t}).contem(caso.at("desfecho"))) {
				receita["melhoras"] += 1;
			}
			if (Var::lista({"certo"_t, "serviu"_t, Receitas::VENENO}).contem(caso.at("desfecho"))) {
				receita["sabida"] = true;
			}
		}
	}
}

Bol Partida::pode_comprar(Tex item) {
	return dinheiro >= LOJA.at(item) && !itens.contem(item) && !feito_hoje.contem(item);
}

void Partida::comprar(Tex item) {
	if (!pode_comprar(item)) {
		return;
	}
	por_dinheiro(dinheiro - LOJA.at(item));
	if (item == "comida"_t) {
		feito_hoje.append(item);
		anotar("deu_comida"_t);
		aplicar(Var::dicio({{"dinheiro", 0}, {"honra", 4}, {"fama", 1}}));
		return;
	}
	itens.append(item);
	if (item == "livro"_t) {
		praticar("medicina"_t, 10);
	}
}

// --- Conversas ---------------------------------------------------------------
// A conversa de hoje com alguém, ou um dicionário vazio. Elas vêm em ordem, uma por dia.
// A que tem "depois_de" espera uma cena da história, e as seguintes esperam por ela.
Var Partida::proxima_conversa(Tex quem, Var lista) {
	Int i = conversas.get(quem, 0);
	if (feito_hoje.contem(quem) || i >= lista.size()) {
		return Var::dicio({});
	}
	if (quem == Contador::QUEM && Contador::calado(contos, dia)) {
		return Var::dicio({});  // quem foi desmascarado não conta nada por uns dias
	}
	if (lista.at(i).has("amizade"_t) && !tem_afinidade(quem, lista.at(i).at("amizade"))) {
		return Var::dicio({});
	}
	return (!lista.at(i).has("depois_de"_t) || marcas.contem(lista.at(i).at("depois_de")) ? Var(lista.at(i)) : Var(Var::dicio({})));
}

// Aplica a resposta escolhida. Se ela depende de convencer, sorteia antes.
// Devolve o que aconteceu: a própria resposta ou a "falha" dela.
Var Partida::responder(Tex quem, Var resposta) {
	// Uma conversa com várias rodadas conta uma vez só, na primeira resposta.
	Fixo primeira = !feito_hoje.contem(quem);
	if (primeira) {
		feito_hoje.append(quem);
		conversas[quem] = conversas.get(quem, 0) + 1;
	}
	Fixo efeito = resposta;
	if (resposta.has("jeito"_t)) {
		if (!tentar_jeito(resposta.at("jeito"), quem)) {
			efeito = resposta.at("falha");
		}
	} else if (resposta.has("falha"_t)) {
		if (!(resposta.get("intimidar"_t, false) ? Var(intimidar(quem)) : Var(convencer(quem)))) {
			efeito = resposta.at("falha");
		}
	}
	Fixo pesa = Int(efeito.get("honra"_t, 0));
	aplicar(Var::dicio({{"dinheiro", Int(efeito.get("dinheiro"_t, 0))}, {"honra", pesa}, {"fama", Int(efeito.get("fama"_t, 0))}}));
	for (Tex item : cada(Var::lista({"ervas"_t, "doses"_t, "especiais"_t}))) {
		mala[item] += Int(efeito.get(item, 0));
	}
	levantar_suspeita(Int(efeito.get("suspeita"_t, 0)));
	vida = clampi_(vida + Int(efeito.get("vida"_t, 0)), 0, 100);
	praticar("plantas"_t, Int(efeito.get("plantas"_t, 0)));
	if (efeito.has("conto"_t)) {
		ouvir_conto(efeito.at("conto"));  // acreditar ou desmascarar pesa mais do que a resposta de sempre
	} else if (!resposta.has("jeito"_t) && (primeira || pesa < 0)) {  // o jeito já mudou a afinidade
		aproximar(quem, (pesa >= 0 ? Var(6) : Var(-6)));
	}
	if (efeito.has("marca"_t) && !marcas.contem(efeito.at("marca"))) {
		marcas.append(efeito.at("marca"));
	}
	return efeito;
}

// --- Seu João ----------------------------------------------------------------
// O que você fez com a história: "acreditou", "aumentou", "desmascarou", "desculpou" ou "perguntou".
void Partida::ouvir_conto(Tex como) {
	Contador::anotar(contos, como, dia);
	aproximar(Contador::QUEM, Contador::PESA.at(como));
	for (Tex marca : cada(Var::lista({"joao_aprendiz"_t, "joao_mudo"_t}))) {
		marcas.erase(marca);
	}
	marcas.append_array(Contador::marcas(contos));
}

// --- Convivência: o que acontece dentro das casas ----------------------------
void Partida::aproximar(Tex quem, Int quanto) {
	Fixo antes = nivel_de_afinidade(quem);
	intimidade[quem] = clampi_(EmOrdem{[&](const Var& o1, const Var& o2) { return o1 + o2; }, afinidade(quem), Habilidades::simpatia(quanto, nivel("carisma"_t))}.valor(), -100, 100);
	Fixo agora = nivel_de_afinidade(quem);
	if (agora != antes) {
		afinidade_mudou.emit({quem, antes, agora});
	}
	if (juras.has(quem) && afinidade(quem) >= Sentimentos::PAZES) {
		perdoar(quem);  // quem deixou de odiar manda o homem embora
	}
}

// --- Afinidade: para o resto do jogo consultar -------------------------------
// "quem" é o id: "Juca", "Zefa", "Ze"... Um id novo, de um estranho, começa em 0 sozinho.
// Para mudar, use aproximar(quem, +10) ou aproximar(quem, -10).
// De -100 a 100.
Int Partida::afinidade(Tex quem) {
	return intimidade.get(quem, 0);
}

// "inimigo", "estranho", "conhecido", "amigo" ou "compadre".
Tex Partida::nivel_de_afinidade(Tex quem) {
	return Convivio::nivel(afinidade(quem));
}

// tem_afinidade("Ze", "amigo") é verdade para amigo e para compadre.
Bol Partida::tem_afinidade(Tex quem, Tex degrau) {
	return Convivio::alcanca(afinidade(quem), degrau);
}

// Quem chegou a esse degrau ou passou dele, do mais próximo ao menos.
Var Partida::gente_com(Tex degrau) {
	Var lista = Var::lista({});
	lista.assign(intimidade.keys().filter(funcao([=, this](Tex quem) -> Var { return tem_afinidade(quem, degrau) && vivo(quem); })));
	lista.sort_custom(funcao([=, this](Tex a, Tex b) -> Var { return intimidade.at(a) > intimidade.at(b); }));
	return lista;
}

// Quem compraria a sua briga, e quem compraria uma briga com você.
Var Partida::aliados() {
	return gente_com("amigo"_t);
}

Var Partida::desafetos() {
	Var lista = Var::lista({});
	lista.assign(intimidade.keys().filter(funcao([=, this](Tex quem) -> Var { return nivel_de_afinidade(quem) == "inimigo"_t; })));
	return lista;
}

// --- Sentimentos: o que cada um sente pelo doutor e o que faz por isso --------
// "gosta", "admira", "ignora", "inveja", "raiva", "odeia" ou "quer_matar".
Tex Partida::sentimento(Tex quem) {
	return Sentimentos::sentimento(quem, afinidade(quem), honra, fama, dinheiro);
}

// Quem ainda pode vir hoje, do sentimento mais forte ao mais fraco. Quem quer matar não vem: manda alguém.
Var Partida::quem_quer_vir() {
	Var lista = Var::lista({});
	if (feito_hoje.filter(funcao([=](Tex feito) -> Var { return feito.begins_with("veio:"_t); })).size() >= Sentimentos::VISITAS_POR_DIA) {
		return lista;
	}
	for (Tex quem : cada(intimidade.keys() + Sentimentos::INVEJOSOS.filter(funcao([=, this](Tex id) -> Var {
		// Um invejoso pode nunca ter falado com o doutor.
		return !intimidade.has(id);
	})))) {
		if (vivo(quem) && !feito_hoje.contem("veio:"_t + quem) && !fieis.contem(quem) && !inimigos.contem(quem) && !Var::lista({"ignora"_t, "quer_matar"_t}).contem(sentimento(quem))) {
			lista.append(quem);
		}
	}
	lista.sort_custom(funcao([=, this](Tex a, Tex b) -> Var { return absi_(afinidade(a)) > absi_(afinidade(b)); }));
	return lista;
}

// Uma vez por dia cada um. Devolve as moedas da gorjeta, para o aviso.
Int Partida::demonstrar(Tex quem, Var ato) {
	feito_hoje.append("veio:"_t + quem);
	Fixo efeito = ato.duplicate();
	if (ato.get("gorjeta"_t, false)) {
		efeito["dinheiro"] = Sentimentos::gorjeta(honra);
	}
	conviver(quem, efeito);
	return Int(efeito.get("dinheiro"_t, 0));
}

// De noite, no máximo um: o capanga dele chega pela manhã, como o dos pacientes enganados.
void Partida::jurar_de_morte() {
	for (Tex quem : cada(intimidade)) {
		if (sentimento(quem) == "quer_matar"_t && vivo(quem) && !inimigos.contem(quem) && !juras.has(quem)) {
			inimigos.append(quem);
			avisos.append("jurou:"_t + quem);
			return;
		}
	}
}

// Quem manda recado três noites e não é ouvido para de mandar recado.
void Partida::contar_as_cobrancas() {
	for (Tex quem : cada(cobrancas.keys())) {
		if (!inimigos.contem(quem)) {
			cobrancas.erase(quem);
		}
	}
	for (Tex quem : cada(inimigos.duplicate())) {
		cobrancas[quem] = cobrancas.get(quem, 0) + 1;
		if (cobrancas.at(quem) >= Sina::COBRANCAS) {
			jurar(quem);
		}
	}
	if (juras.has("povo"_t) && honra > Sina::PERDAO_DO_POVO) {
		perdoar("povo"_t);
	} else if (honra <= Sina::HONRA_DO_POVO && juras.is_empty() && EmOrdem{[&](const Var& o1, const Var& o2) { return o1 < o2; }, sina.chama("randf", {}), Sina::CHANCE_DO_POVO}.valor()) {
		jurar("povo"_t);
	}
}

// O aviso sai de manhã, e o matador só vem no dia seguinte: há um dia para consertar.
// "motivo" vazio é o da conta de sempre: veneno, ódio ou engano.
void Partida::jurar(Tex quem, Tex motivo) {
	if (juras.has(quem)) {
		return;
	}
	Fixo envenenou = marcas.contem("veneno:"_t + quem);
	juras[quem] = Var::dicio({{"motivo", (motivo != ""_t ? Var(motivo) : Var(Sina::motivo(quem, envenenou, afinidade(quem) <= Sentimentos::MORTE)))}, {"dia", dia + Sina::PREVINE}});
	inimigos.erase(quem);  // agora é outro homem que vem
	cobrancas.erase(quem);
	if (quem != "povo"_t) {
		intimidade[quem] = mini_(afinidade(quem), Sina::ODIO);
	}
	avisos.append("jura:"_t + quem);
}

// "" ou o nome de quem mandou o matador de hoje.
Tex Partida::quem_manda_matar() {
	return Sina::quem_vem(juras, dia);
}

// Fugir compra um dia. A jura continua de pé.
void Partida::adiar_a_jura(Tex quem) {
	if (juras.has(quem)) {
		juras.at(quem)["dia"] = dia + 1;
	}
}

void Partida::perdoar(Tex quem) {
	Fixo tinha = juras.has(quem);
	juras.erase(quem);
	cobrancas.erase(quem);
	inimigos.erase(quem);
	if (quem != "povo"_t) {
		fazer_as_pazes(quem);
	}
	if (tinha) {
		desistiu.emit({quem});
	}
}

void Partida::fazer_as_pazes(Tex quem) {
	if (afinidade(quem) < Sentimentos::PAZES) {
		intimidade[quem] = Sentimentos::PAZES;
	}
}

// --- Os jeitos de falar: convencer, mentir, intimidar e ignorar ---------------
// Quanto vai escrito no botão. Muda com a oratória, a fama e o que a pessoa sente por você.
Int Partida::chance_do_jeito(Tex jeito, Tex quem) {
	return EmOrdem{[&](const Var& o2, const Var& o3, const Var& o4, const Var& o5) { return Prosa::chance(jeito, o2, o3, o4, o5); }, chance_de_convencer(), chance_de_intimidar(), afinidade(quem), Dificuldade::resiste(Dificuldade::de(quem), jeito)}.valor();
}

// Sorteia, ensina e muda a afinidade. Uma mentira que cola fica guardada e pode aparecer depois.
Bol Partida::tentar_jeito(Tex jeito, Tex quem) {
	Bol deu = EmOrdem{[&](const Var& o1, const Var& o2) { return o1 < o2; }, dado.chama("randf", {}) * 100, chance_do_jeito(jeito, quem)}.valor();
	if (jeito != "ignorar"_t) {
		praticar((jeito == "intimidar"_t ? Var("intimidacao"_t) : Var("oratoria"_t)), PONTOS_POR_USO);
	}
	if (jeito == "mentir"_t && deu) {
		mentiras.append(Var::dicio({{"quem", quem}, {"dia", EmOrdem{[&](const Var& o1, const Var& o2) { return o1 + o2; }, dia, dado.chama("randi_range", {2, 5})}.valor()}}));
	}
	if (jeito == "intimidar"_t && !deu) {
		levantar_suspeita(5);  // quem não teve medo vai contar
	}
	aproximar(quem, Prosa::PESA.at(jeito).at((deu ? Var("sim"_t) : Var("nao"_t))));
	return deu;
}

// Calar gasta o assunto de hoje, como qualquer resposta.
void Partida::ignorar(Tex quem) {
	feito_hoje.append(quem);
	conversas[quem] = conversas.get(quem, 0) + 1;
	tentar_jeito("ignorar"_t, quem);
}

// Numa conversa solta, uma tentativa por dia com cada um.
Bol Partida::falar_solto(Tex jeito, Tex quem) {
	feito_hoje.append("jeito:"_t + quem);
	Fixo deu = tentar_jeito(jeito, quem);
	Var muda = Prosa::SOLTA.at(jeito).at((deu ? Var("sim"_t) : Var("nao"_t)));
	aplicar(Var::dicio({{"dinheiro", muda.get("dinheiro"_t, 0)}, {"honra", muda.get("honra"_t, 0)}, {"fama", muda.get("fama"_t, 0)}}));
	return deu;
}

Bol Partida::pedir_perdao(Tex quem) {
	feito_hoje.append("perdao:"_t + quem);
	Bol deu = EmOrdem{[&](const Var& o1, const Var& o2) { return o1 < o2; }, dado.chama("randf", {}) * 100, chance_do_jeito("convencer"_t, quem)}.valor();
	praticar("oratoria"_t, PONTOS_POR_USO);
	if (deu) {
		aproximar(quem, Prosa::PERDAO);
	}
	return deu;
}

// --- O que só se pede a um amigo ---------------------------------------------
// Zero é "pode pedir agora".
Int Partida::dias_para_pedir(Tex quem, Tex degrau) {
	return maxi_(0, pedidos.get(quem + ":"_t + degrau, 0) - dia);
}

void Partida::pedir_a(Tex quem, Tex degrau, Var pedido) {
	pedidos[quem + ":"_t + degrau] = dia + Prosa::DIAS_ENTRE_PEDIDOS;
	aplicar(Var::dicio({{"dinheiro", Int(pedido.get("dinheiro"_t, 0))}, {"honra", Int(pedido.get("honra"_t, 0))}, {"fama", Int(pedido.get("fama"_t, 0))}}));
	levantar_suspeita(Int(pedido.get("suspeita"_t, 0)));
	vida = clampi_(vida + Int(pedido.get("vida"_t, 0)), mini_(vida, 10), 100);
	for (Tex item : cada(Var::lista({"ervas"_t, "garrafas"_t, "especiais"_t, "doses"_t}))) {
		mala[item] += Int(pedido.get(item, 0));
	}
	if (pedido.has("pratica"_t)) {
		praticar(pedido.at("pratica"), Int(pedido.at("pontos")));
	}
}

// De noite, cada mentira que venceu aparece ou é esquecida. O risco é o mesmo do tônico.
void Partida::cobrar_mentiras() {
	Fixo vencidas = mentiras.filter(funcao([=, this](Var mentira) -> Var { return mentira.at("dia") <= dia; }));
	mentiras = mentiras.filter(funcao([=, this](Var mentira) -> Var { return mentira.at("dia") > dia; }));
	for (Var mentira : cada(vencidas)) {
		if (EmOrdem{[&](const Var& o1, const Var& o2) { return o1 < o2; }, dado.chama("randf", {}), risco_de_descoberta(nivel("oratoria"_t))}.valor()) {
			aproximar(mentira.at("quem"), Prosa::MENTIRA_DESCOBERTA);
			aplicar(Var::dicio({{"dinheiro", 0}, {"honra", 0}, {"fama", -2}}));
			avisos.append("mentira:"_t + Tex(mentira.at("quem")));
		}
	}
}

// Só dá para escolher o que se pode pagar, com moeda, erva ou garrafa.
Bol Partida::pode_viver(Var resposta) {
	Fixo custo = maxi_(Int(resposta.get("custo"_t, 0)), maxi_(-Int(resposta.get("dinheiro"_t, 0)), -Int(resposta.get("falha"_t, Var::dicio({})).get("dinheiro"_t, 0))));
	return dinheiro >= custo && mala.at("ervas") >= -Int(resposta.get("ervas"_t, 0)) && (tem_tonico() || !resposta.has("garrafas"_t));
}

// Tudo o que uma escolha dentro de uma casa pode mudar.
void Partida::conviver(Tex quem, Var efeito) {
	aplicar(Var::dicio({{"dinheiro", Int(efeito.get("dinheiro"_t, 0))}, {"honra", Int(efeito.get("honra"_t, 0))}, {"fama", Int(efeito.get("fama"_t, 0))}}));
	levantar_suspeita(Int(efeito.get("suspeita"_t, 0)), efeito.get("crime"_t, "queixa"_t));
	aproximar(quem, Int(efeito.get("intimidade"_t, 0)));
	if (Int(efeito.get("intimidade"_t, 0)) > 0) {
		praticar("carisma"_t, 1);
	}
	alimentar(Int(efeito.get("fome"_t, 0)), Int(efeito.get("sede"_t, 0)));
	mala["ervas"] += Int(efeito.get("ervas"_t, 0));
	if (efeito.has("vida"_t)) {
		// Uma visita cansa ou machuca, mas não derruba.
		vida = clampi_(vida + Int(efeito.at("vida")), mini_(vida, 10), 100);
	}
	if (efeito.has("garrafas"_t)) {
		vender_tonico();
		vendas_hoje += 1;  // Irmã Celeste conta esta também
	}
	if (efeito.has("pratica"_t)) {
		praticar(efeito.at("pratica"), PONTOS_POR_USO);
	}
	if (efeito.has("marca"_t)) {
		marcas.append(efeito.at("marca"));
	}
}

// Com "quem", entra na conta o quanto esta pessoa é difícil de convencer. Sem, é a conversa com todo mundo.
Int Partida::chance_de_convencer(Tex quem) {
	Fixo chance = EmOrdem{[&](const Var& o1, const Var& o2) { return o1 + o2; }, EmOrdem{[&](const Var& o1, const Var& o2) { return o1 + o2; }, EmOrdem{[&](const Var& o1, const Var& o2) { return o1 + o2; }, 35 + 10 * (nivel("oratoria"_t) - 1), 3 * (nivel("carisma"_t) - 1)}.valor(), roundi_(0.2 * fama)}.valor(), Reputacao::palavra(honra)}.valor();
	chance += Estado::soma(estados(), "palavra"_t);
	if (itens.contem("caco"_t)) {
		chance += 5;
	}
	if (itens.contem("relogio"_t)) {
		chance += 5;  // homem que sabe as horas parece que sabe o resto
	}
	if (itens.contem("paleto"_t)) {
		chance += 10;
	}
	return maxi_(5, chance - Dificuldade::resiste(Dificuldade::de(quem), "convencer"_t));
}

// O que vai escrito no botão de uma resposta que pode falhar: "(convencer: 45%)" ou "(intimidar: 25%)".
Tex Partida::chance_escrita(Var resposta, Tex quem) {
	if (resposta.get("intimidar"_t, false)) {
		return "     (intimidar: %d%%)"_t % chance_de_intimidar(quem);
	}
	return "     (convencer: %d%%)"_t % chance_de_convencer(quem);
}

Int Partida::chance_de_intimidar(Tex quem) {
	Fixo chance = mini_(EmOrdem{[&](const Var& o1, const Var& o2) { return o1 + o2; }, EmOrdem{[&](const Var& o1, const Var& o2, const Var& o3) { return Habilidades::chance_de_intimidar(o1, o2, o3); }, nivel("intimidacao"_t), nivel("vigor"_t), honra}.valor(), (itens.contem("patente"_t) ? Var(10) : Var(0))}.valor(), 95);
	return clampi_(chance - Dificuldade::resiste(Dificuldade::de(quem), "intimidar"_t), 5, 95);
}

// Meter medo custa honra mesmo quando funciona. Quando não funciona, a pessoa vai contar.
Bol Partida::intimidar(Tex quem) {
	Fixo chance = chance_de_intimidar(quem);
	praticar("intimidacao"_t, PONTOS_POR_USO);
	aplicar(Var::dicio({{"dinheiro", 0}, {"honra", -3}, {"fama", 0}}));
	if ((dado.chama("randf", {}) * 100) < chance) {
		return true;
	}
	levantar_suspeita(5);
	return false;
}

// --- Bichos: as contas estão em Habilidades. A amizade de cada bicho é de quem chama.
Int Partida::chance_de_carinho(Int amizade, Int arisco) {
	return mini_(EmOrdem{[&](const Var& o1, const Var& o2) { return o1 + o2; }, Habilidades::chance_de_carinho(nivel("animais"_t), amizade, arisco), (itens.contem("berrante"_t) ? Var(15) : Var(0))}.valor(), 100);
}

Int Partida::chance_de_ataque(Int amizade, Int bravo) {
	return Habilidades::chance_de_ataque(nivel("animais"_t), amizade, bravo);
}

Bol Partida::aceita_sela(Int exige) {
	return EmOrdem{[&](const Var& o1, const Var& o2) { return Habilidades::aceita_sela(o1, o2, exige); }, nivel("montaria"_t), nivel("animais"_t)}.valor();
}

// Cada bicho ensina uma vez por dia. Repetir o carinho no mesmo não ensina mais nada.
void Partida::aprender_com_bicho(Tex nome) {
	if (!feito_hoje.contem("bicho:"_t + nome)) {
		feito_hoje.append("bicho:"_t + nome);
		praticar("animais"_t, PONTOS_POR_USO);
	}
}

// O preço de uma coisa para este doutor: o carisma dá desconto, e o nome dele pesa para os dois lados.
Int Partida::preco_para(Int moedas) {
	return Politica::preco(EmOrdem{[&](const Var& o1, const Var& o2) { return Habilidades::preco_para(o1, o2); }, Reputacao::preco(moedas, honra, fama), nivel("carisma"_t)}.valor(), eu());
}

// O guarda da porteira pode ceder antes da hora. Cada ponto de fama que falta tira 2 da chance.
Int Partida::chance_na_porteira(Int qual, Bol no_grito) {
	Fixo falta = maxi_(0, Int(Cidades::LISTA.at(qual).at("fama")) - fama);
	return clampi_((no_grito ? Var(chance_de_intimidar()) : Var(chance_de_convencer())) - 2 * falta, 0, 95);
}

// Uma tentativa por dia. Só a próxima cidade pode abrir, e conversa nenhuma vale pela carta da capital.
Bol Partida::tentar_porteira(Int qual, Bol no_grito) {
	if (qual != cidades_abertas || feito_hoje.contem("porteira"_t) || Cidades::LISTA.at(qual).has("marca"_t)) {
		return false;
	}
	Fixo chance = chance_na_porteira(qual, no_grito);
	feito_hoje.append("porteira"_t);
	praticar((no_grito ? Var("intimidacao"_t) : Var("oratoria"_t)), PONTOS_POR_USO);
	if (no_grito) {
		aplicar(Var::dicio({{"dinheiro", 0}, {"honra", -3}, {"fama", 0}}));
	}
	if ((dado.chama("randf", {}) * 100) >= chance) {
		return false;
	}
	cidades_abertas += 1;
	return true;
}

// --- O corpo do doutor: fome, sede, fôlego e doença ---------------------------
// Mata a fome e a sede em tantos pontos, de 0 a 100. Número negativo dá fome ou sede.
void Partida::alimentar(Int da_fome, Int da_sede) {
	fome = clampi_(fome - da_fome, 0, 100);
	sede = clampi_(sede - da_sede, 0, 100);
	if (da_sede >= 60) {
		ressaca = false;  // água cura ressaca
	}
}

void Partida::gastar_corpo(Var quanto) {
	alimentar(-quanto.at("fome"), -quanto.at("sede"));
}

// Com fome, com sede ou doente: menos fôlego, menos vida de noite e mais risco de adoecer.
Bol Partida::fraco() {
	return fome >= Habilidades::APERTA || sede >= Habilidades::APERTA || doente != ""_t;
}

Bol Partida::arriscar(Tex doenca, Flu base) {
	if (doente != ""_t || EmOrdem{[&](const Var& o1, const Var& o2) { return o1 >= o2; }, corpo.chama("randf", {}), EmOrdem{[&](const Var& o1, const Var& o2) { return o1 * o2; }, EmOrdem{[&](const Var& o2, const Var& o3) { return Habilidades::chance_de_adoecer(base, o2, o3); }, nivel("saude"_t), fraco()}.valor(), Estado::vezes(estados(), "risco"_t)}.valor()}.valor()) {
		return false;
	}
	doente = doenca;
	cama = Habilidades::dias_de_cama(nivel("saude"_t));
	return true;
}

// Roda dentro de dormir(), depois que a vida subiu.
void Partida::passar_a_noite() {
	folego = 1.0;
	if (doente != ""_t) {
		cama -= 1;
		if (cama <= 0) {
			sarar();
			avisos.append("sarou"_t);
		} else {
			vida = mini_(vida, 60);
			avisos.append("doente_"_t + doente);
		}
	} else if (chove() && arriscar("maleita"_t, Habilidades::MALEITA_NA_CHUVA)) {
		avisos.append("doente_"_t + doente);
	}
	if (fome < Habilidades::APERTA && sede < Habilidades::APERTA) {
		praticar("saude"_t, 1);
	}
	gastar_corpo(POR_NOITE);
	if (fome >= 100 || sede >= 100) {
		// Dormir de estômago vazio enfraquece, mas não mata.
		vida = clampi_(vida - 30, mini_(vida, 10), 100);
	}
	if (ressaca) {
		alimentar(0, -25);
		avisos.append("ressaca"_t);
	}
	if (fome >= Habilidades::APERTA) {
		avisos.append("fome"_t);
	}
	if (sede >= Habilidades::APERTA) {
		avisos.append("sede"_t);
	}
}

// --- O asseio e o estado do doutor: as contas estão em regras/estado.gd ---------
Var Partida::estados() {
	return Estado::quais(eu());
}

// Avisa só no dia em que o prazo vence.
void Partida::sujar(Int noites) {
	for (Tex cuidado : cada(asseio)) {
		Fixo antes = Estado::passou(asseio, cuidado);
		asseio[cuidado] += (cuidado == "banho"_t ? Var(noites) : Var(1));
		if (!antes && Estado::passou(asseio, cuidado)) {
			avisos.append("falta_"_t + cuidado);
		}
	}
}

void Partida::cuidar_de_si(Tex cuidado) {
	asseio[cuidado] = 0;
}

// Alguém viu o doutor de pijama na rua. Devolve falso quando a vila já cansou do assunto.
Bol Partida::visto_de_pijama() {
	Fixo vezes = feito_hoje.count("pijama"_t);
	if (vezes >= Estado::VEXAMES_POR_DIA) {
		return false;
	}
	feito_hoje.append("pijama"_t);
	Var custo = (vezes == 0 ? Var(Estado::VEXAME) : Var(Estado::VEXAME_DE_NOVO));
	aplicar(Var::dicio({{"dinheiro", 0}, {"honra", 0}, {"fama", custo.at("fama")}}));
	levantar_suspeita(custo.at("suspeita"), "pijama"_t);
	return true;
}

void Partida::sarar() {
	doente = ""_t;
	cama = 0;
	praticar("saude"_t, 5);
}

// O doutor toma o próprio remédio: uma dose caseira ou o preço dele. Resfriado só passa com repouso.
Bol Partida::pode_se_tratar() {
	return doente != ""_t && Doencas::e_grave(doente) && pode_usar(Doencas::DOENCAS.at(doente).at("remedio"));
}

void Partida::tratar_de_si() {
	if (pode_se_tratar()) {
		por_dinheiro(dinheiro - usar_remedio(Doencas::DOENCAS.at(doente).at("remedio")));
		sarar();
	}
}

Bol Partida::pode_comer_em_casa() {
	return dinheiro >= COMIDA_DE_CASA && fome > 0;
}

void Partida::comer_em_casa() {
	if (pode_comer_em_casa()) {
		por_dinheiro(dinheiro - COMIDA_DE_CASA);
		alimentar(60, 0);
	}
}

// Correr gasta fôlego, e parar devolve. Devolve falso quando não dá mais para correr.
Bol Partida::correr(Flu delta) {
	if (folego <= 0.0) {
		return false;
	}
	folego = maxf_(0.0, EmOrdem{[&](const Var& o1, const Var& o2) { return o1 - o2; }, folego, delta / (EmOrdem{[&](const Var& o1, const Var& o2) { return o1 * o2; }, EmOrdem{[&](const Var& o1, const Var& o2) { return Habilidades::folego_total(o1, o2); }, nivel("vigor"_t), fraco()}.valor(), Estado::vezes(estados(), "folego"_t)}.valor())}.valor());
	if (folego == 0.0) {
		// Só ensina quem corre até o fim.
		alimentar(0, -4);
		if (feito_hoje.count("correu"_t) < CORRIDAS_POR_DIA) {
			feito_hoje.append("correu"_t);
			praticar("vigor"_t, 1);
		}
	}
	return folego > 0.0;
}

void Partida::descansar(Flu delta) {
	folego = minf_(1.0, folego + delta / 6.0);
}

// --- Veneno ------------------------------------------------------------------
// Nicolau compra para os ratos. O que o freguês dele faz com o vidro, ninguém garante.
void Partida::vender_veneno() {
	if (mala.at("venenos") <= 0 || !com_maleta()) {
		return;
	}
	mala["venenos"] -= 1;
	por_dinheiro(dinheiro + VENENO_DE_RATO);
	if (corpo.chama("randf", {}) < 0.25) {
		levantar_suspeita(SUSPEITA_DO_VENENO, "charlatanismo"_t);
		recados.append("veneno_rato"_t);
	}
}

// --- Contas de apoio ---------------------------------------------------------
void Partida::aplicar(Var mudanca) {
	por_dinheiro(dinheiro + mudanca.at("dinheiro"));
	honra = clampi_(honra + mudanca.at("honra"), -100, 100);
	fama = clampi_(fama + mudanca.at("fama"), 0, 100);
	cidades_abertas = Cidades::abertas_com(fama, cidades_abertas, marcas);
}

// O efeito de comer, beber ou usar alguma coisa, com as mesmas regras das lojas.
void Partida::sentir_compra(Var efeito) {
	Comercio::sentir(efeito, eu());
}

// Vale o nome do ramo ou um dos outros nomes dele: "persuasao" e "oratoria" são o mesmo.
void Partida::praticar(Tex habilidade, Int quanto) {
	Fixo ramo = Habilidades::chave(habilidade);
	pontos[ramo] += quanto + Int(ramo == Habilidades::chave("oratoria"_t) && itens.contem("chocalho"_t));
}

Int Partida::nivel(Tex habilidade) {
	return nivel_para(pontos.at(Habilidades::chave(habilidade)));
}

// Embaralha com o dado da partida, trocando cada posição com uma sorteada antes dela.
Var Partida::embaralhar(Var numeros) {
	Var lista = Var::lista({});
	lista.assign(numeros);
	for (Var i : cada(range_(lista.size() - 1, 0, -1))) {
		Fixo j = dado.chama("randi_range", {0, i});
		Fixo guardado = lista.at(i);
		lista[i] = lista.at(j);
		lista[j] = guardado;
	}
	return lista;
}

// Total de pontos para chegar a um nível: 0, 10, 30, 60, 100.
Int Partida::total_para(Int n) {
	return 5 * n * (n - 1);
}

Int Partida::nivel_para(Int total) {
	Fixo n = 1;
	while (n < 5 && total >= total_para(n + 1)) {
		n += 1;
	}
	return n;
}

Flu Partida::risco_de_descoberta(Int oratoria) {
	return RISCO_BASE - RISCO_POR_NIVEL * (oratoria - 1);
}

void Partida::por_dinheiro(Int novo_) {
	fisco["renda"] += maxi_(0, novo_ - dinheiro);
	dinheiro = novo_;
}

static const Classe::Registro registro_Partida("partida", {
	{"campo_novo", [](const Args& a) -> Var { return Var(Partida::campo_novo()); }},
	{"total_para", [](const Args& a) -> Var { return Var(Partida::total_para(a[0])); }},
	{"nivel_para", [](const Args& a) -> Var { return Var(Partida::nivel_para(a[0])); }},
	{"risco_de_descoberta", [](const Args& a) -> Var { return Var(Partida::risco_de_descoberta(a[0])); }},
	{"new", [](const Args&) -> Var { return novo<Partida>(); }},
}, &Partida::preparar);

Partida::Partida() {
	preparar();
	_init();
}

static const Campos<Partida>& campos_Partida() {
	static const Campos<Partida> tabela = {
		{"arquivo", campo<&Partida::arquivo>()},
		{"falas_da_noite", campo<&Partida::falas_da_noite>()},
		{"relogio", campo<&Partida::relogio>()},
		{"relogio_ligado", campo<&Partida::relogio_ligado>()},
		{"passeio_ligado", campo<&Partida::passeio_ligado>()},
		{"acordar_em", campo<&Partida::acordar_em>()},
		{"dado", campo<&Partida::dado>()},
		{"dia", campo<&Partida::dia>()},
		{"fisco", campo<&Partida::fisco>()},
		{"dinheiro", {[](const Partida& e) -> Var { return e.dinheiro; }, [](Partida& e, const Var& v) { e.por_dinheiro(v); }}},
		{"honra", campo<&Partida::honra>()},
		{"fama", campo<&Partida::fama>()},
		{"pontos", campo<&Partida::pontos>()},
		{"mala", campo<&Partida::mala>()},
		{"receitas", campo<&Partida::receitas>()},
		{"itens", campo<&Partida::itens>()},
		{"fila", campo<&Partida::fila>()},
		{"pendentes", campo<&Partida::pendentes>()},
		{"noticias", campo<&Partida::noticias>()},
		{"atendidos_hoje", campo<&Partida::atendidos_hoje>()},
		{"vagas", campo<&Partida::vagas>()},
		{"conversas", campo<&Partida::conversas>()},
		{"amigos", campo<&Partida::amigos>()},
		{"vida", campo<&Partida::vida>()},
		{"suspeita", campo<&Partida::suspeita>()},
		{"acusacoes", campo<&Partida::acusacoes>()},
		{"inimigos", campo<&Partida::inimigos>()},
		{"fieis", campo<&Partida::fieis>()},
		{"avisos", campo<&Partida::avisos>()},
		{"ano", campo<&Partida::ano>()},
		{"data", campo<&Partida::data>()},
		{"marcas", campo<&Partida::marcas>()},
		{"recados", campo<&Partida::recados>()},
		{"ultima_cena", campo<&Partida::ultima_cena>()},
		{"historia_ligada", campo<&Partida::historia_ligada>()},
		{"consultas", campo<&Partida::consultas>()},
		{"intimidade", campo<&Partida::intimidade>()},
		{"vividas", campo<&Partida::vividas>()},
		{"contos", campo<&Partida::contos>()},
		{"favor", campo<&Partida::favor>()},
		{"favores", campo<&Partida::favores>()},
		{"protegidos", campo<&Partida::protegidos>()},
		{"mentiras", campo<&Partida::mentiras>()},
		{"pedidos", campo<&Partida::pedidos>()},
		{"fome", campo<&Partida::fome>()},
		{"sede", campo<&Partida::sede>()},
		{"doente", campo<&Partida::doente>()},
		{"acertos", campo<&Partida::acertos>()},
		{"tratados", campo<&Partida::tratados>()},
		{"cama", campo<&Partida::cama>()},
		{"folego", campo<&Partida::folego>()},
		{"corpo", campo<&Partida::corpo>()},
		{"jogos", campo<&Partida::jogos>()},
		{"mapa_visto", campo<&Partida::mapa_visto>()},
		{"jornada", campo<&Partida::jornada>()},
		{"levando", campo<&Partida::levando>()},
		{"posses", campo<&Partida::posses>()},
		{"emprestados", campo<&Partida::emprestados>()},
		{"bichos", campo<&Partida::bichos>()},
		{"missoes", campo<&Partida::missoes>()},
		{"sabem", campo<&Partida::sabem>()},
		{"boato", campo<&Partida::boato>()},
		{"rival", campo<&Partida::rival>()},
		{"embriaguez", campo<&Partida::embriaguez>()},
		{"asseio", campo<&Partida::asseio>()},
		{"de_pijama", campo<&Partida::de_pijama>()},
		{"ressaca", campo<&Partida::ressaca>()},
		{"acorda_em_casa", campo<&Partida::acorda_em_casa>()},
		{"promessa", campo<&Partida::promessa>()},
		{"vendas_hoje", campo<&Partida::vendas_hoje>()},
		{"vendas_ontem", campo<&Partida::vendas_ontem>()},
		{"atendidos_ontem", campo<&Partida::atendidos_ontem>()},
		{"cidades_abertas", campo<&Partida::cidades_abertas>()},
		{"cidades_vistas", campo<&Partida::cidades_vistas>()},
		{"cidade", campo<&Partida::cidade>()},
		{"feito_hoje", campo<&Partida::feito_hoje>()},
		{"dupla", campo<&Partida::dupla>()},
		{"maleta", campo<&Partida::maleta>()},
		{"aparencia", campo<&Partida::aparencia>()},
		{"chapeu_tirado", campo<&Partida::chapeu_tirado>()},
		{"casa", campo<&Partida::casa>()},
		{"despensa", campo<&Partida::despensa>()},
		{"campo", campo<&Partida::campo>()},
		{"descansando", campo<&Partida::descansando>()},
		{"prontos", campo<&Partida::prontos>()},
		{"veiculos", campo<&Partida::veiculos>()},
		{"pecas_vistas", campo<&Partida::pecas_vistas>()},
		{"arma", campo<&Partida::arma>()},
		{"chumbo", campo<&Partida::chumbo>()},
		{"brigas", campo<&Partida::brigas>()},
		{"prontuario", campo<&Partida::prontuario>()},
		{"retornos", campo<&Partida::retornos>()},
		{"da_vez", campo<&Partida::da_vez>()},
		{"ultimo_tipo", campo<&Partida::ultimo_tipo>()},
		{"obitos", campo<&Partida::obitos>()},
		{"pedidos_feitos", campo<&Partida::pedidos_feitos>()},
		{"clinica", campo<&Partida::clinica>()},
		{"casos_ligados", campo<&Partida::casos_ligados>()},
		{"morto", campo<&Partida::morto>()},
		{"capoeira", campo<&Partida::capoeira>()},
		{"juras", campo<&Partida::juras>()},
		{"cobrancas", campo<&Partida::cobrancas>()},
		{"sina", campo<&Partida::sina>()},
		{"semente", campo<&Partida::semente>()},
		{"acaso", campo<&Partida::acaso>()},
		{"cronica", campo<&Partida::cronica>()},
		{"ondas", campo<&Partida::ondas>()},
		{"passaram", campo<&Partida::passaram>()},
		{"teia", campo<&Partida::teia>()},
		{"ecos", campo<&Partida::ecos>()},
		{"obras", campo<&Partida::obras>()},
		{"mudancas", campo<&Partida::mudancas>()},
		{"acaso_de_hoje", campo<&Partida::acaso_de_hoje>()},
		{"incendios", campo<&Partida::incendios>()},
		{"acasos_vistos", campo<&Partida::acasos_vistos>()},
		{"acasos_ligados", campo<&Partida::acasos_ligados>()},
		{"povo", campo<&Partida::povo>()},
		{"destino", campo<&Partida::destino>()},
		{"vida_ligada", campo<&Partida::vida_ligada>()},
		{"caminho", campo<&Partida::caminho>()},
		{"coracao", campo<&Partida::coracao>()},
		{"rumo", campo<&Partida::rumo>()},
		{"politica", campo<&Partida::politica>()},
		{"urna", campo<&Partida::urna>()},
		{"visitas_ligadas", campo<&Partida::visitas_ligadas>()},
		{"valentoes_ligados", campo<&Partida::valentoes_ligados>()},
		{"da_casa", campo<&Partida::da_casa>()},
		{"vez_na_vila", campo<&Partida::vez_na_vila>()},
		{"protagonista_mudou", {[](const Partida& e) -> Var { return const_cast<Partida&>(e).protagonista_mudou.valor(); }, nullptr}},
		{"afinidade_mudou", {[](const Partida& e) -> Var { return const_cast<Partida&>(e).afinidade_mudou.valor(); }, nullptr}},
		{"desistiu", {[](const Partida& e) -> Var { return const_cast<Partida&>(e).desistiu.valor(); }, nullptr}},
		{"recomecou", {[](const Partida& e) -> Var { return const_cast<Partida&>(e).recomecou.valor(); }, nullptr}},
		{"DINHEIRO_INICIAL", {[](const Partida&) -> Var { return Partida::DINHEIRO_INICIAL; }, nullptr}},
		{"FAMA_INICIAL", {[](const Partida&) -> Var { return Partida::FAMA_INICIAL; }, nullptr}},
		{"GARRAFAS_INICIAIS", {[](const Partida&) -> Var { return Partida::GARRAFAS_INICIAIS; }, nullptr}},
		{"PACIENTES_POR_DIA", {[](const Partida&) -> Var { return Partida::PACIENTES_POR_DIA; }, nullptr}},
		{"TOTAL_DE_FICHAS", {[](const Partida&) -> Var { return Partida::TOTAL_DE_FICHAS; }, nullptr}},
		{"PONTOS_POR_USO", {[](const Partida&) -> Var { return Partida::PONTOS_POR_USO; }, nullptr}},
		{"PONTOS_POR_VOLTAR", {[](const Partida&) -> Var { return Partida::PONTOS_POR_VOLTAR; }, nullptr}},
		{"RISCO_BASE", {[](const Partida&) -> Var { return Partida::RISCO_BASE; }, nullptr}},
		{"RISCO_POR_NIVEL", {[](const Partida&) -> Var { return Partida::RISCO_POR_NIVEL; }, nullptr}},
		{"HABILIDADES", {[](const Partida&) -> Var { return Partida::HABILIDADES; }, nullptr}},
		{"POR_DOENTE", {[](const Partida&) -> Var { return Partida::POR_DOENTE; }, nullptr}},
		{"POR_NOITE", {[](const Partida&) -> Var { return Partida::POR_NOITE; }, nullptr}},
		{"COMIDA_DE_CASA", {[](const Partida&) -> Var { return Partida::COMIDA_DE_CASA; }, nullptr}},
		{"VENENO_DE_RATO", {[](const Partida&) -> Var { return Partida::VENENO_DE_RATO; }, nullptr}},
		{"CORRIDAS_POR_DIA", {[](const Partida&) -> Var { return Partida::CORRIDAS_POR_DIA; }, nullptr}},
		{"IMUNES", {[](const Partida&) -> Var { return Partida::IMUNES; }, nullptr}},
		{"ALUGUEL", {[](const Partida&) -> Var { return Partida::ALUGUEL; }, nullptr}},
		{"PAGAMENTO", {[](const Partida&) -> Var { return Partida::PAGAMENTO; }, nullptr}},
		{"CUSTO_DO_QUININO", {[](const Partida&) -> Var { return Partida::CUSTO_DO_QUININO; }, nullptr}},
		{"CUSTO_DOS_OUTROS", {[](const Partida&) -> Var { return Partida::CUSTO_DOS_OUTROS; }, nullptr}},
		{"PRECO_DO_TONICO", {[](const Partida&) -> Var { return Partida::PRECO_DO_TONICO; }, nullptr}},
		{"TONICO_POR_NIVEL", {[](const Partida&) -> Var { return Partida::TONICO_POR_NIVEL; }, nullptr}},
		{"EXTRA_DO_ESPECIAL", {[](const Partida&) -> Var { return Partida::EXTRA_DO_ESPECIAL; }, nullptr}},
		{"EFEITOS", {[](const Partida&) -> Var { return Partida::EFEITOS; }, nullptr}},
		{"CHANCE_DE_MILAGRE", {[](const Partida&) -> Var { return Partida::CHANCE_DE_MILAGRE; }, nullptr}},
		{"MILAGRE_COM_PENA", {[](const Partida&) -> Var { return Partida::MILAGRE_COM_PENA; }, nullptr}},
		{"LEMBRANCA", {[](const Partida&) -> Var { return Partida::LEMBRANCA; }, nullptr}},
		{"CHANCE_DE_LEVANTAR", {[](const Partida&) -> Var { return Partida::CHANCE_DE_LEVANTAR; }, nullptr}},
		{"LEVANTAR_COM_FIGA", {[](const Partida&) -> Var { return Partida::LEVANTAR_COM_FIGA; }, nullptr}},
		{"SUSPEITA_DO_VENENO", {[](const Partida&) -> Var { return Partida::SUSPEITA_DO_VENENO; }, nullptr}},
		{"MILAGRE", {[](const Partida&) -> Var { return Partida::MILAGRE; }, nullptr}},
		{"PERIGOSOS", {[](const Partida&) -> Var { return Partida::PERIGOSOS; }, nullptr}},
		{"RECEITAS", {[](const Partida&) -> Var { return Partida::RECEITAS; }, nullptr}},
		{"LOJA", {[](const Partida&) -> Var { return Partida::LOJA; }, nullptr}},
		{"GUARDADOS", {[](const Partida&) -> Var { return Partida::GUARDADOS; }, nullptr}},
		{"LUGARES_DE_GUARDAR", {[](const Partida&) -> Var { return Partida::LUGARES_DE_GUARDAR; }, nullptr}},
		{"Receitas", {[](const Partida&) -> Var { return Classe::de("receitas"); }, nullptr}},
		{"Doencas", {[](const Partida&) -> Var { return Classe::de("doencas"); }, nullptr}},
		{"Cidades", {[](const Partida&) -> Var { return Classe::de("cidades"); }, nullptr}},
		{"Calendario", {[](const Partida&) -> Var { return Classe::de("calendario"); }, nullptr}},
		{"GuardaRoupa", {[](const Partida&) -> Var { return Classe::de("guarda_roupa"); }, nullptr}},
		{"Casa", {[](const Partida&) -> Var { return Classe::de("casa"); }, nullptr}},
		{"Oficio", {[](const Partida&) -> Var { return Classe::de("oficio"); }, nullptr}},
		{"Impostos", {[](const Partida&) -> Var { return Classe::de("impostos"); }, nullptr}},
		{"Roca", {[](const Partida&) -> Var { return Classe::de("roca"); }, nullptr}},
		{"Caca", {[](const Partida&) -> Var { return Classe::de("caca"); }, nullptr}},
		{"Gado", {[](const Partida&) -> Var { return Classe::de("gado"); }, nullptr}},
		{"Comercio", {[](const Partida&) -> Var { return Classe::de("comercio"); }, nullptr}},
		{"Tempo", {[](const Partida&) -> Var { return Classe::de("tempo"); }, nullptr}},
		{"Historia", {[](const Partida&) -> Var { return Classe::de("historia"); }, nullptr}},
		{"Briga", {[](const Partida&) -> Var { return Classe::de("briga"); }, nullptr}},
		{"Dificuldade", {[](const Partida&) -> Var { return Classe::de("dificuldade"); }, nullptr}},
		{"Estado", {[](const Partida&) -> Var { return Classe::de("estado"); }, nullptr}},
		{"Capoeira", {[](const Partida&) -> Var { return Classe::de("capoeira"); }, nullptr}},
		{"Sina", {[](const Partida&) -> Var { return Classe::de("sina"); }, nullptr}},
		{"Habilidades", {[](const Partida&) -> Var { return Classe::de("habilidades"); }, nullptr}},
		{"Reputacao", {[](const Partida&) -> Var { return Classe::de("reputacao"); }, nullptr}},
		{"Descoberta", {[](const Partida&) -> Var { return Classe::de("descoberta"); }, nullptr}},
		{"Casos", {[](const Partida&) -> Var { return Classe::de("casos"); }, nullptr}},
		{"Posse", {[](const Partida&) -> Var { return Classe::de("posse"); }, nullptr}},
		{"Borboleta", {[](const Partida&) -> Var { return Classe::de("borboleta"); }, nullptr}},
		{"Fogo", {[](const Partida&) -> Var { return Classe::de("fogo"); }, nullptr}},
		{"Segredo", {[](const Partida&) -> Var { return Classe::de("segredo"); }, nullptr}},
		{"Politica", {[](const Partida&) -> Var { return Classe::de("politica"); }, nullptr}},
		{"Convivio", {[](const Partida&) -> Var { return Classe::de("convivio"); }, nullptr}},
		{"Prosa", {[](const Partida&) -> Var { return Classe::de("prosa"); }, nullptr}},
		{"Sentimentos", {[](const Partida&) -> Var { return Classe::de("sentimentos"); }, nullptr}},
		{"Vida", {[](const Partida&) -> Var { return Classe::de("vida"); }, nullptr}},
		{"Missoes", {[](const Partida&) -> Var { return Classe::de("missoes"); }, nullptr}},
		{"Contador", {[](const Partida&) -> Var { return Classe::de("contador"); }, nullptr}},
		{"Caminhos", {[](const Partida&) -> Var { return Classe::de("caminhos"); }, nullptr}},
		{"Namoro", {[](const Partida&) -> Var { return Classe::de("namoro"); }, nullptr}},
		{"Crimes", {[](const Partida&) -> Var { return Classe::de("crimes"); }, nullptr}},
		{"Dupla", {[](const Partida&) -> Var { return Classe::de("dupla"); }, nullptr}},
	};
	return tabela;
}

static const Metodos<Partida>& metodos_Partida() {
	static const Metodos<Partida> tabela = {
		{"_init", [](Partida& e, const Args& a) -> Var { return (e._init(), Var()); }},
		{"comecar", [](Partida& e, const Args& a) -> Var { return a.size() <= 0 ? (e.comecar(), Var()) : a.size() <= 1 ? (e.comecar(a[0]), Var()) : (e.comecar(a[0], a[1]), Var()); }},
		{"e_ela", [](Partida& e, const Args& a) -> Var { return Var(e.e_ela()); }},
		{"meu_nome", [](Partida& e, const Args& a) -> Var { return Var(e.meu_nome()); }},
		{"trocar_de_protagonista", [](Partida& e, const Args& a) -> Var { return (e.trocar_de_protagonista(), Var()); }},
		{"anotar", [](Partida& e, const Args& a) -> Var { return a.size() <= 1 ? (e.anotar(a[0]), Var()) : a.size() <= 2 ? (e.anotar(a[0], a[1]), Var()) : (e.anotar(a[0], a[1], a[2]), Var()); }},
		{"aconteceu", [](Partida& e, const Args& a) -> Var { return a.size() <= 1 ? Var(e.aconteceu(a[0])) : a.size() <= 2 ? Var(e.aconteceu(a[0], a[1])) : Var(e.aconteceu(a[0], a[1], a[2])); }},
		{"campo_novo", [](Partida& e, const Args& a) -> Var { return Var(e.campo_novo()); }},
		{"arquivo_da", [](Partida& e, const Args& a) -> Var { return Var(e.arquivo_da(a[0])); }},
		{"ocupados", [](Partida& e, const Args& a) -> Var { return Var(e.ocupados()); }},
		{"tem_guardada", [](Partida& e, const Args& a) -> Var { return Var(e.tem_guardada()); }},
		{"ultima", [](Partida& e, const Args& a) -> Var { return Var(e.ultima()); }},
		{"escolher", [](Partida& e, const Args& a) -> Var { return (e.escolher(a[0]), Var()); }},
		{"resumo", [](Partida& e, const Args& a) -> Var { return Var(e.resumo(a[0])); }},
		{"apagar", [](Partida& e, const Args& a) -> Var { return (e.apagar(a[0]), Var()); }},
		{"guardar", [](Partida& e, const Args& a) -> Var { return (e.guardar(), Var()); }},
		{"carregar", [](Partida& e, const Args& a) -> Var { return Var(e.carregar()); }},
		{"atender", [](Partida& e, const Args& a) -> Var { return a.size() <= 3 ? Var(e.atender(a[0], a[1], a[2])) : a.size() <= 4 ? Var(e.atender(a[0], a[1], a[2], a[3])) : a.size() <= 5 ? Var(e.atender(a[0], a[1], a[2], a[3], a[4])) : a.size() <= 6 ? Var(e.atender(a[0], a[1], a[2], a[3], a[4], a[5])) : a.size() <= 7 ? Var(e.atender(a[0], a[1], a[2], a[3], a[4], a[5], a[6])) : a.size() <= 8 ? Var(e.atender(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7])) : Var(e.atender(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8])); }},
		{"andar_a_fila", [](Partida& e, const Args& a) -> Var { return (e.andar_a_fila(), Var()); }},
		{"efeito_do_caso", [](Partida& e, const Args& a) -> Var { return Var(e.efeito_do_caso(a[0])); }},
		{"custo_do_remedio", [](Partida& e, const Args& a) -> Var { return Var(e.custo_do_remedio(a[0])); }},
		{"usar_remedio", [](Partida& e, const Args& a) -> Var { return Var(e.usar_remedio(a[0])); }},
		{"pode_usar", [](Partida& e, const Args& a) -> Var { return Var(e.pode_usar(a[0])); }},
		{"com_maleta", [](Partida& e, const Args& a) -> Var { return Var(e.com_maleta()); }},
		{"doses_a_mao", [](Partida& e, const Args& a) -> Var { return Var(e.doses_a_mao()); }},
		{"tem_tonico", [](Partida& e, const Args& a) -> Var { return Var(e.tem_tonico()); }},
		{"preco_do_tonico", [](Partida& e, const Args& a) -> Var { return Var(e.preco_do_tonico()); }},
		{"vender_tonico", [](Partida& e, const Args& a) -> Var { return Var(e.vender_tonico()); }},
		{"perguntas_por_consulta", [](Partida& e, const Args& a) -> Var { return Var(e.perguntas_por_consulta()); }},
		{"exames_disponiveis", [](Partida& e, const Args& a) -> Var { return Var(e.exames_disponiveis()); }},
		{"doentes_por_dia", [](Partida& e, const Args& a) -> Var { return Var(e.doentes_por_dia()); }},
		{"chove", [](Partida& e, const Args& a) -> Var { return Var(e.chove()); }},
		{"tem_paciente", [](Partida& e, const Args& a) -> Var { return Var(e.tem_paciente()); }},
		{"pagamento", [](Partida& e, const Args& a) -> Var { return Var(e.pagamento(a[0], a[1])); }},
		{"dormir", [](Partida& e, const Args& a) -> Var { return a.size() <= 0 ? (e.dormir(), Var()) : (e.dormir(a[0]), Var()); }},
		{"e_visita", [](Partida& e, const Args& a) -> Var { return Var(e.e_visita()); }},
		{"dormir_fora", [](Partida& e, const Args& a) -> Var { return (e.dormir_fora(a[0]), Var()); }},
		{"fechar_o_consultorio", [](Partida& e, const Args& a) -> Var { return Var(e.fechar_o_consultorio()); }},
		{"virar_a_noite", [](Partida& e, const Args& a) -> Var { return (e.virar_a_noite(), Var()); }},
		{"fichas_da_vila", [](Partida& e, const Args& a) -> Var { return Var(e.fichas_da_vila()); }},
		{"reagir", [](Partida& e, const Args& a) -> Var { return (e.reagir(a[0]), Var()); }},
		{"chance_de_levantar", [](Partida& e, const Args& a) -> Var { return Var(e.chance_de_levantar()); }},
		{"levar_golpe", [](Partida& e, const Args& a) -> Var { return (e.levar_golpe(a[0]), Var()); }},
		{"levantar_suspeita", [](Partida& e, const Args& a) -> Var { return a.size() <= 1 ? (e.levantar_suspeita(a[0]), Var()) : (e.levantar_suspeita(a[0], a[1]), Var()); }},
		{"caducar", [](Partida& e, const Args& a) -> Var { return (e.caducar(), Var()); }},
		{"cometer", [](Partida& e, const Args& a) -> Var { return a.size() <= 1 ? (e.cometer(a[0]), Var()) : a.size() <= 2 ? (e.cometer(a[0], a[1]), Var()) : (e.cometer(a[0], a[1], a[2]), Var()); }},
		{"subornos_recentes", [](Partida& e, const Args& a) -> Var { return Var(e.subornos_recentes()); }},
		{"preco_do_suborno", [](Partida& e, const Args& a) -> Var { return Var(e.preco_do_suborno()); }},
		{"chance_de_suborno", [](Partida& e, const Args& a) -> Var { return Var(e.chance_de_suborno()); }},
		{"subornar", [](Partida& e, const Args& a) -> Var { return Var(e.subornar()); }},
		{"procurado", [](Partida& e, const Args& a) -> Var { return Var(e.procurado()); }},
		{"agredir", [](Partida& e, const Args& a) -> Var { return (e.agredir(), Var()); }},
		{"convencer", [](Partida& e, const Args& a) -> Var { return a.size() <= 0 ? Var(e.convencer()) : Var(e.convencer(a[0])); }},
		{"armas", [](Partida& e, const Args& a) -> Var { return Var(e.armas()); }},
		{"trocar_de_arma", [](Partida& e, const Args& a) -> Var { return (e.trocar_de_arma(), Var()); }},
		{"comprar_arma", [](Partida& e, const Args& a) -> Var { return Var(e.comprar_arma(a[0])); }},
		{"ganhar_arma", [](Partida& e, const Args& a) -> Var { return (e.ganhar_arma(a[0]), Var()); }},
		{"chance_na_briga", [](Partida& e, const Args& a) -> Var { return a.size() <= 2 ? Var(e.chance_na_briga(a[0], a[1])) : a.size() <= 3 ? Var(e.chance_na_briga(a[0], a[1], a[2])) : Var(e.chance_na_briga(a[0], a[1], a[2], a[3])); }},
		{"falar_na_briga", [](Partida& e, const Args& a) -> Var { return a.size() <= 2 ? Var(e.falar_na_briga(a[0], a[1])) : a.size() <= 3 ? Var(e.falar_na_briga(a[0], a[1], a[2])) : Var(e.falar_na_briga(a[0], a[1], a[2], a[3])); }},
		{"gastar_folego", [](Partida& e, const Args& a) -> Var { return Var(e.gastar_folego(a[0])); }},
		{"acabar_briga", [](Partida& e, const Args& a) -> Var { return a.size() <= 1 ? Var(e.acabar_briga(a[0])) : a.size() <= 2 ? Var(e.acabar_briga(a[0], a[1])) : Var(e.acabar_briga(a[0], a[1], a[2])); }},
		{"resolver_encontro", [](Partida& e, const Args& a) -> Var { return (e.resolver_encontro(a[0], a[1]), Var()); }},
		{"foi_preso", [](Partida& e, const Args& a) -> Var { return (e.foi_preso(), Var()); }},
		{"apagou", [](Partida& e, const Args& a) -> Var { return (e.apagou(), Var()); }},
		{"apanhou", [](Partida& e, const Args& a) -> Var { return (e.apanhou(), Var()); }},
		{"chance_na_cena", [](Partida& e, const Args& a) -> Var { return Var(e.chance_na_cena(a[0])); }},
		{"tentar", [](Partida& e, const Args& a) -> Var { return Var(e.tentar(a[0])); }},
		{"viver", [](Partida& e, const Args& a) -> Var { return (e.viver(a[0], a[1]), Var()); }},
		{"cobrar_promessa", [](Partida& e, const Args& a) -> Var { return (e.cobrar_promessa(), Var()); }},
		{"visitar", [](Partida& e, const Args& a) -> Var { return (e.visitar(a[0]), Var()); }},
		{"colher", [](Partida& e, const Args& a) -> Var { return a.size() <= 0 ? (e.colher(), Var()) : (e.colher(a[0]), Var()); }},
		{"atendimento", [](Partida& e, const Args& a) -> Var { return Var(e.atendimento()); }},
		{"sortear_atendimento", [](Partida& e, const Args& a) -> Var { return Var(e.sortear_atendimento()); }},
		{"vai_pechinchar", [](Partida& e, const Args& a) -> Var { return Var(e.vai_pechinchar(a[0])); }},
		{"pechinchar", [](Partida& e, const Args& a) -> Var { return Var(e.pechinchar(a[0], a[1])); }},
		{"perguntas_para", [](Partida& e, const Args& a) -> Var { return Var(e.perguntas_para(a[0])); }},
		{"exames_para", [](Partida& e, const Args& a) -> Var { return Var(e.exames_para(a[0])); }},
		{"tem_no_consultorio", [](Partida& e, const Args& a) -> Var { return Var(e.tem_no_consultorio(a[0])); }},
		{"chance_da_ferida", [](Partida& e, const Args& a) -> Var { return Var(e.chance_da_ferida(a[0], a[1], a[2])); }},
		{"operar", [](Partida& e, const Args& a) -> Var { return Var(e.operar(a[0], a[1], a[2])); }},
		{"atender_pedido", [](Partida& e, const Args& a) -> Var { return Var(e.atender_pedido(a[0], a[1], a[2])); }},
		{"abrir_prontuario", [](Partida& e, const Args& a) -> Var { return Var(e.abrir_prontuario(a[0])); }},
		{"anotar_no_prontuario", [](Partida& e, const Args& a) -> Var { return (e.anotar_no_prontuario(a[0]), Var()); }},
		{"ultimo_caso", [](Partida& e, const Args& a) -> Var { return Var(e.ultimo_caso(a[0])); }},
		{"resultado_de", [](Partida& e, const Args& a) -> Var { return Var(e.resultado_de(a[0])); }},
		{"lembranca_de", [](Partida& e, const Args& a) -> Var { return Var(e.lembranca_de(a[0])); }},
		{"vivo", [](Partida& e, const Args& a) -> Var { return Var(e.vivo(a[0])); }},
		{"evoluir", [](Partida& e, const Args& a) -> Var { return (e.evoluir(a[0]), Var()); }},
		{"enterrar", [](Partida& e, const Args& a) -> Var { return (e.enterrar(a[0]), Var()); }},
		{"esquecer", [](Partida& e, const Args& a) -> Var { return (e.esquecer(a[0]), Var()); }},
		{"chamar_quem_piorou", [](Partida& e, const Args& a) -> Var { return (e.chamar_quem_piorou(), Var()); }},
		{"rendimento", [](Partida& e, const Args& a) -> Var { return Var(e.rendimento()); }},
		{"sabe_preparar", [](Partida& e, const Args& a) -> Var { return Var(e.sabe_preparar(a[0])); }},
		{"pode_preparar", [](Partida& e, const Args& a) -> Var { return Var(e.pode_preparar(a[0])); }},
		{"preparar", [](Partida& e, const Args& a) -> Var { return (e.preparar(a[0]), Var()); }},
		{"ingredientes_a_mao", [](Partida& e, const Args& a) -> Var { return Var(e.ingredientes_a_mao()); }},
		{"pode_misturar", [](Partida& e, const Args& a) -> Var { return Var(e.pode_misturar(a[0])); }},
		{"criar_receita", [](Partida& e, const Args& a) -> Var { return Var(e.criar_receita(a[0], a[1])); }},
		{"preparar_receita", [](Partida& e, const Args& a) -> Var { return (e.preparar_receita(a[0]), Var()); }},
		{"receitas_prontas", [](Partida& e, const Args& a) -> Var { return Var(e.receitas_prontas()); }},
		{"preco_da_receita", [](Partida& e, const Args& a) -> Var { return Var(e.preco_da_receita(a[0])); }},
		{"conhece", [](Partida& e, const Args& a) -> Var { return Var(e.conhece(a[0])); }},
		{"anotar_uso", [](Partida& e, const Args& a) -> Var { return (e.anotar_uso(a[0]), Var()); }},
		{"pode_comprar", [](Partida& e, const Args& a) -> Var { return Var(e.pode_comprar(a[0])); }},
		{"comprar", [](Partida& e, const Args& a) -> Var { return (e.comprar(a[0]), Var()); }},
		{"proxima_conversa", [](Partida& e, const Args& a) -> Var { return Var(e.proxima_conversa(a[0], a[1])); }},
		{"responder", [](Partida& e, const Args& a) -> Var { return Var(e.responder(a[0], a[1])); }},
		{"ouvir_conto", [](Partida& e, const Args& a) -> Var { return (e.ouvir_conto(a[0]), Var()); }},
		{"aproximar", [](Partida& e, const Args& a) -> Var { return (e.aproximar(a[0], a[1]), Var()); }},
		{"afinidade", [](Partida& e, const Args& a) -> Var { return Var(e.afinidade(a[0])); }},
		{"nivel_de_afinidade", [](Partida& e, const Args& a) -> Var { return Var(e.nivel_de_afinidade(a[0])); }},
		{"tem_afinidade", [](Partida& e, const Args& a) -> Var { return Var(e.tem_afinidade(a[0], a[1])); }},
		{"gente_com", [](Partida& e, const Args& a) -> Var { return Var(e.gente_com(a[0])); }},
		{"aliados", [](Partida& e, const Args& a) -> Var { return Var(e.aliados()); }},
		{"desafetos", [](Partida& e, const Args& a) -> Var { return Var(e.desafetos()); }},
		{"sentimento", [](Partida& e, const Args& a) -> Var { return Var(e.sentimento(a[0])); }},
		{"quem_quer_vir", [](Partida& e, const Args& a) -> Var { return Var(e.quem_quer_vir()); }},
		{"demonstrar", [](Partida& e, const Args& a) -> Var { return Var(e.demonstrar(a[0], a[1])); }},
		{"jurar_de_morte", [](Partida& e, const Args& a) -> Var { return (e.jurar_de_morte(), Var()); }},
		{"contar_as_cobrancas", [](Partida& e, const Args& a) -> Var { return (e.contar_as_cobrancas(), Var()); }},
		{"jurar", [](Partida& e, const Args& a) -> Var { return a.size() <= 1 ? (e.jurar(a[0]), Var()) : (e.jurar(a[0], a[1]), Var()); }},
		{"quem_manda_matar", [](Partida& e, const Args& a) -> Var { return Var(e.quem_manda_matar()); }},
		{"adiar_a_jura", [](Partida& e, const Args& a) -> Var { return (e.adiar_a_jura(a[0]), Var()); }},
		{"perdoar", [](Partida& e, const Args& a) -> Var { return (e.perdoar(a[0]), Var()); }},
		{"fazer_as_pazes", [](Partida& e, const Args& a) -> Var { return (e.fazer_as_pazes(a[0]), Var()); }},
		{"chance_do_jeito", [](Partida& e, const Args& a) -> Var { return Var(e.chance_do_jeito(a[0], a[1])); }},
		{"tentar_jeito", [](Partida& e, const Args& a) -> Var { return Var(e.tentar_jeito(a[0], a[1])); }},
		{"ignorar", [](Partida& e, const Args& a) -> Var { return (e.ignorar(a[0]), Var()); }},
		{"falar_solto", [](Partida& e, const Args& a) -> Var { return Var(e.falar_solto(a[0], a[1])); }},
		{"pedir_perdao", [](Partida& e, const Args& a) -> Var { return Var(e.pedir_perdao(a[0])); }},
		{"dias_para_pedir", [](Partida& e, const Args& a) -> Var { return Var(e.dias_para_pedir(a[0], a[1])); }},
		{"pedir_a", [](Partida& e, const Args& a) -> Var { return (e.pedir_a(a[0], a[1], a[2]), Var()); }},
		{"cobrar_mentiras", [](Partida& e, const Args& a) -> Var { return (e.cobrar_mentiras(), Var()); }},
		{"pode_viver", [](Partida& e, const Args& a) -> Var { return Var(e.pode_viver(a[0])); }},
		{"conviver", [](Partida& e, const Args& a) -> Var { return (e.conviver(a[0], a[1]), Var()); }},
		{"chance_de_convencer", [](Partida& e, const Args& a) -> Var { return a.size() <= 0 ? Var(e.chance_de_convencer()) : Var(e.chance_de_convencer(a[0])); }},
		{"chance_escrita", [](Partida& e, const Args& a) -> Var { return a.size() <= 1 ? Var(e.chance_escrita(a[0])) : Var(e.chance_escrita(a[0], a[1])); }},
		{"chance_de_intimidar", [](Partida& e, const Args& a) -> Var { return a.size() <= 0 ? Var(e.chance_de_intimidar()) : Var(e.chance_de_intimidar(a[0])); }},
		{"intimidar", [](Partida& e, const Args& a) -> Var { return a.size() <= 0 ? Var(e.intimidar()) : Var(e.intimidar(a[0])); }},
		{"chance_de_carinho", [](Partida& e, const Args& a) -> Var { return Var(e.chance_de_carinho(a[0], a[1])); }},
		{"chance_de_ataque", [](Partida& e, const Args& a) -> Var { return Var(e.chance_de_ataque(a[0], a[1])); }},
		{"aceita_sela", [](Partida& e, const Args& a) -> Var { return Var(e.aceita_sela(a[0])); }},
		{"aprender_com_bicho", [](Partida& e, const Args& a) -> Var { return (e.aprender_com_bicho(a[0]), Var()); }},
		{"preco_para", [](Partida& e, const Args& a) -> Var { return Var(e.preco_para(a[0])); }},
		{"chance_na_porteira", [](Partida& e, const Args& a) -> Var { return Var(e.chance_na_porteira(a[0], a[1])); }},
		{"tentar_porteira", [](Partida& e, const Args& a) -> Var { return Var(e.tentar_porteira(a[0], a[1])); }},
		{"alimentar", [](Partida& e, const Args& a) -> Var { return (e.alimentar(a[0], a[1]), Var()); }},
		{"gastar_corpo", [](Partida& e, const Args& a) -> Var { return (e.gastar_corpo(a[0]), Var()); }},
		{"fraco", [](Partida& e, const Args& a) -> Var { return Var(e.fraco()); }},
		{"arriscar", [](Partida& e, const Args& a) -> Var { return Var(e.arriscar(a[0], a[1])); }},
		{"passar_a_noite", [](Partida& e, const Args& a) -> Var { return (e.passar_a_noite(), Var()); }},
		{"estados", [](Partida& e, const Args& a) -> Var { return Var(e.estados()); }},
		{"sujar", [](Partida& e, const Args& a) -> Var { return (e.sujar(a[0]), Var()); }},
		{"cuidar_de_si", [](Partida& e, const Args& a) -> Var { return (e.cuidar_de_si(a[0]), Var()); }},
		{"visto_de_pijama", [](Partida& e, const Args& a) -> Var { return Var(e.visto_de_pijama()); }},
		{"sarar", [](Partida& e, const Args& a) -> Var { return (e.sarar(), Var()); }},
		{"pode_se_tratar", [](Partida& e, const Args& a) -> Var { return Var(e.pode_se_tratar()); }},
		{"tratar_de_si", [](Partida& e, const Args& a) -> Var { return (e.tratar_de_si(), Var()); }},
		{"pode_comer_em_casa", [](Partida& e, const Args& a) -> Var { return Var(e.pode_comer_em_casa()); }},
		{"comer_em_casa", [](Partida& e, const Args& a) -> Var { return (e.comer_em_casa(), Var()); }},
		{"correr", [](Partida& e, const Args& a) -> Var { return Var(e.correr(a[0])); }},
		{"descansar", [](Partida& e, const Args& a) -> Var { return (e.descansar(a[0]), Var()); }},
		{"vender_veneno", [](Partida& e, const Args& a) -> Var { return (e.vender_veneno(), Var()); }},
		{"aplicar", [](Partida& e, const Args& a) -> Var { return (e.aplicar(a[0]), Var()); }},
		{"sentir_compra", [](Partida& e, const Args& a) -> Var { return (e.sentir_compra(a[0]), Var()); }},
		{"praticar", [](Partida& e, const Args& a) -> Var { return (e.praticar(a[0], a[1]), Var()); }},
		{"nivel", [](Partida& e, const Args& a) -> Var { return Var(e.nivel(a[0])); }},
		{"embaralhar", [](Partida& e, const Args& a) -> Var { return Var(e.embaralhar(a[0])); }},
		{"total_para", [](Partida& e, const Args& a) -> Var { return Var(e.total_para(a[0])); }},
		{"nivel_para", [](Partida& e, const Args& a) -> Var { return Var(e.nivel_para(a[0])); }},
		{"risco_de_descoberta", [](Partida& e, const Args& a) -> Var { return Var(e.risco_de_descoberta(a[0])); }},
	};
	return tabela;
}

Var Partida::le(const Var& nome) const { return ler_campo(campos_Partida(), *this, nome); }
void Partida::por(const Var& nome, const Var& valor) { por_campo(campos_Partida(), *this, nome, valor); }
Var Partida::chama(const std::string& nome, const Args& a) { return chamar_metodo(metodos_Partida(), *this, nome, a); }
bool Partida::tem(const std::string& nome) const { return campos_Partida().count(nome) > 0; }
bool Partida::tem_metodo(const std::string& nome) const { return metodos_Partida().count(nome) > 0; }

}  // namespace doutor
