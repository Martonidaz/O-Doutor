// Escrito por ferramentas/gd_para_cpp.py a partir de regras/passatempos.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Passatempos.h"


namespace doutor {

// Os passatempos de rua: a queda de braço, a malha, o badoque, o coco, as adivinhas e as argolinhas a cavalo.
// Aqui só há contas: quem espera em cada lugar, a física de cada jogo e quantos pontos o rival faz.
// O dinheiro é o das mesas (regras/mesas.gd), as frases estão em textos/passatempos.json e as telas, em telas/.

// "descuido" é a chance de o rival errar, de 0 a 1. "giro" é para onde ele olha, em quartos de volta.
Var Passatempos::LISTA;
Var Passatempos::G;
// metros por segundo ao quadrado: quanto a Terra apressa o que cai
// Quantas vezes o rival acerta em "tentativas", se erra uma parte delas igual a "descuido".
// É a distribuição binomial feita à mão: cada tentativa é uma moeda torta, e soma-se quantas deram cara.
// A média é tentativas x (1 - descuido).
// Quem fez mais ponto: 1 é o doutor, -1 o rival, 0 empate.
// --- Queda de braço ----------------------------------------------------------
// A mão vai de -1 (a sua na mesa) a 1 (a dele). O ponteiro balança de -1 a 1, e o meio é a hora boa.
Var Passatempos::EMPURRAO;
Var Passatempos::PESO_DO_RIVAL;
// quanto ele empurra por segundo
Var Passatempos::ARRANCO;
// no arranco, ele empurra estas vezes mais
Var Passatempos::ENTRE_ARRANCOS;
// segundos
Var Passatempos::DURA_O_ARRANCO;
// Apertar no meio vale o empurrão inteiro; a meio caminho da ponta não vale nada; na ponta, faz perder.
// --- Malha -------------------------------------------------------------------
// O disco de ferro corre no chão batido até o atrito gastar a velocidade.
// Energia do começo = trabalho do atrito: m v² / 2 = μ m g d. A massa some dos dois lados, e sobra d = v² / (2 μ g).
Var Passatempos::ATRITO;
Var Passatempos::PINO;
// metros do risco até o pino
Var Passatempos::FORCA_MAXIMA;
// metros por segundo
Var Passatempos::NO_PINO;
// metros: daqui para perto o disco derruba o pino
Var Passatempos::DISCOS;
// por jogador, em cada mão
Var Passatempos::ESPALHA;
// metros: o erro comum de um rival que se descuida sempre
// Onde o disco para, com o risco no zero: x é para o lado e y é para a frente.
// O rival mira o pino e erra para todo lado. randfn sorteia na curva do sino: erro pequeno é comum, erro grande é raro.
// Dois pontos por pino derrubado e um para o disco mais perto dele.
// --- Badoque -----------------------------------------------------------------
// O badoque é um arco que joga bolinha de barro. Ela sai reta e cai pelo caminho: quem mira no alvo acerta embaixo.
Var Passatempos::PELOTA;
// metros por segundo
Var Passatempos::PELOTAS;
// Cada cabaça: a quantos metros está, o raio dela, quanto vale, quanto balança e com que pressa.
Var Passatempos::CABACAS;
// Queda livre: g t² / 2.
// A mira é uma direção: quantos metros para o lado e para cima ela anda a cada metro para a frente.
// Devolve o número da cabaça acertada ou -1. A bolinha para na primeira em que encosta, e por isso as de perto vêm antes.
// --- Roda de coco ------------------------------------------------------------
Var Passatempos::BATIDA;
// segundos: 120 batidas por minuto
Var Passatempos::COMPASSOS;
Var Passatempos::NA_HORA;
// segundos de erro: batida cheia
Var Passatempos::QUASE;
// até aqui, meia batida
// O passo do coco: a pisada no tempo e a palma que entra no meio dele. Os números são meias batidas, de 0 a 7.
Var Passatempos::PASSOS;
// Uma lista de {"quando": segundos, "lado": "pisada" ou "palma"}, na ordem do tempo. Fica mais difícil no fim.
// --- Adivinhas ---------------------------------------------------------------
Var Passatempos::PERGUNTAS;
// Sorteia três que ainda não caíram. Quando acabam, começa de novo.
// --- Argolinhas --------------------------------------------------------------
// A corrida da cavalhada: as argolas pendem de um cordão por cima da estrada, e o cavaleiro passa por baixo a galope.
Var Passatempos::LARGADA;
// z do risco
Var Passatempos::ENTRE_ARGOLAS;
Var Passatempos::LADOS;
// o x de cada argola
Var Passatempos::TOLERA;
// metros para cada lado
Var Passatempos::TEMPO_DA_CORRIDA;
// segundos
Var Passatempos::GALOPE;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Passatempos::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	LISTA = Var::dicio({
		{"queda", Var::dicio({
			{"jogo", "queda"_t},
			{"cidade", 0},
			{"onde", Var::vector3(33, 0, 19.5)},
			{"giro", 1.0},
			{"descuido", 0.35},
			{"apostas", Var::lista({2, 5})}
		})},
		{"malha", Var::dicio({
			{"jogo", "malha"_t},
			{"cidade", 0},
			{"onde", Var::vector3(-32.5, 0, 31.5)},
			{"giro", 1.0},
			{"descuido", 0.4},
			{"apostas", Var::lista({2, 5})}
		})},
		{"badoque", Var::dicio({
			{"jogo", "badoque"_t},
			{"cidade", 0},
			{"onde", Var::vector3(33, 0, -24.5)},
			{"giro", -1.0},
			{"descuido", 0.45},
			{"apostas", Var::lista({1, 3})}
		})},
		{"adivinhas", Var::dicio({
			{"jogo", "adivinhas"_t},
			{"cidade", 0},
			{"onde", Var::vector3(-11, 0, -9)},
			{"giro", 1.0},
			{"descuido", 0.4},
			{"apostas", Var::lista({1, 3})}
		})},
		{"argolinhas", Var::dicio({
			{"jogo", "argolinhas"_t},
			{"cidade", 1},
			{"onde", Var::vector3(5.6, 0, 55.5)},
			{"giro", -1.0},
			{"descuido", 0.4},
			{"apostas", Var::lista({5, 10})}
		})},
		{"coco", Var::dicio({
			{"jogo", "coco"_t},
			{"cidade", 1},
			{"onde", Var::vector3(12, 0, 136)},
			{"giro", -1.0},
			{"descuido", 0.3},
			{"apostas", Var::lista({2, 5})}
		})},
		{"queda_da_mina", Var::dicio({
			{"jogo", "queda"_t},
			{"cidade", 2},
			{"onde", Var::vector3(12, 0, 271.5)},
			{"giro", -1.0},
			{"descuido", 0.12},
			{"apostas", Var::lista({10, 20})}
		})},
		{"coco_da_barra", Var::dicio({
			{"jogo", "coco"_t},
			{"cidade", 3},
			{"onde", Var::vector3(12, 0, 418.5)},
			{"giro", -1.0},
			{"descuido", 0.15},
			{"apostas", Var::lista({5, 10})}
		})}
	});
	G = 9.8;
	EMPURRAO = 0.26;
	PESO_DO_RIVAL = 0.085;
	ARRANCO = 2.6;
	ENTRE_ARRANCOS = 5.0;
	DURA_O_ARRANCO = 1.4;
	ATRITO = 0.45;
	PINO = 11.0;
	FORCA_MAXIMA = 12.5;
	NO_PINO = 0.22;
	DISCOS = 3;
	ESPALHA = 0.9;
	PELOTA = 26.0;
	PELOTAS = 10;
	CABACAS = Var::lista({
		Var::dicio({
			{"longe", 9.0},
			{"x", -2.2},
			{"y", 1.9},
			{"raio", 0.34},
			{"vale", 1},
			{"balanca", 0.5},
			{"pressa", 1.1}
		}),
		Var::dicio({
			{"longe", 9.0},
			{"x", 1.9},
			{"y", 1.5},
			{"raio", 0.3},
			{"vale", 1},
			{"balanca", 0.7},
			{"pressa", 0.9}
		}),
		Var::dicio({
			{"longe", 14.0},
			{"x", -0.6},
			{"y", 2.4},
			{"raio", 0.3},
			{"vale", 2},
			{"balanca", 1.3},
			{"pressa", 1.0}
		}),
		Var::dicio({
			{"longe", 14.0},
			{"x", 3.2},
			{"y", 2.8},
			{"raio", 0.28},
			{"vale", 2},
			{"balanca", 1.0},
			{"pressa", 1.3}
		}),
		Var::dicio({
			{"longe", 20.0},
			{"x", -3.0},
			{"y", 3.3},
			{"raio", 0.28},
			{"vale", 4},
			{"balanca", 1.8},
			{"pressa", 0.8}
		})
	});
	BATIDA = 0.5;
	COMPASSOS = 10;
	NA_HORA = 0.09;
	QUASE = 0.19;
	PASSOS = Var::dicio({
		{"marcado", Var::dicio({{"pisada", Var::lista({0, 4})}, {"palma", Var::lista({2, 6})}})},
		{"trupe", Var::dicio({{"pisada", Var::lista({0, 3, 4})}, {"palma", Var::lista({2, 6})}})},
		{"puxado", Var::dicio({{"pisada", Var::lista({0, 3, 6})}, {"palma", Var::lista({2, 5})}})}
	});
	PERGUNTAS = 3;
	LARGADA = 60.0;
	ENTRE_ARGOLAS = 8.0;
	LADOS = Var::lista({0.9, -0.9, -1.5, 0.3, 1.5, 0.6, -1.2});
	TOLERA = 0.6;
	TEMPO_DA_CORRIDA = 14.0;
	GALOPE = 6.5;
}

Int Passatempos::acertos(Int tentativas, Flu descuido, Var dado) {
	Fixo certos = 0;
	for (Var i : cada(tentativas)) {
		certos += Int(dado.chama("randf", {}) >= descuido);
	}
	return certos;
}

Int Passatempos::quem_ganhou(Flu meus, Flu dele) {
	return Int(meus > dele) - Int(meus < dele);
}

Flu Passatempos::empurrao(Flu ponteiro, Int vigor) {
	return EMPURRAO * (1.0 + 0.06 * (vigor - 1)) * (1.0 - 2.0 * absf_(ponteiro));
}

Bol Passatempos::no_arranco(Flu tempo) {
	return (tempo - floorf_(tempo / ENTRE_ARRANCOS) * ENTRE_ARRANCOS) > (ENTRE_ARRANCOS - DURA_O_ARRANCO);
}

Flu Passatempos::forca_do_rival(Flu tempo, Flu descuido) {
	return PESO_DO_RIVAL * (1.5 - descuido) * (no_arranco(tempo) ? Var(ARRANCO) : Var(1.0));
}

Flu Passatempos::corrida_do_disco(Flu velocidade) {
	return velocidade * velocidade / (2.0 * ATRITO * G);
}

Flu Passatempos::velocidade_para(Flu distancia) {
	return sqrt_(2.0 * ATRITO * G * distancia);
}

Var Passatempos::onde_para(Flu angulo, Flu velocidade) {
	return Var::vector2(sin_(angulo), cos_(angulo)) * corrida_do_disco(velocidade);
}

Var Passatempos::disco_do_rival(Flu descuido, Var dado) {
	Fixo erro = 0.25 + ESPALHA * descuido;
	return EmOrdem{[&](const Var& o1, const Var& o2) { return Var::vector2(o1, o2); }, dado.chama("randfn", {0.0, erro}), PINO + dado.chama("randfn", {0.0, erro})}.valor();
}

Var Passatempos::pontos_da_malha(Var meus, Var dele) {
	Var conta = Var::lista({0, 0});
	Fixo perto = Var::lista({INF_, INF_});
	Fixo lados = Var::lista({meus, dele});
	for (Var i : cada(2)) {
		for (Var disco : cada(lados.at(i))) {
			Fixo metros = disco.distance_to(Var::vector2(0, PINO));
			perto[i] = minf_(perto.at(i), metros);
			conta[i] += 2 * Int(metros <= NO_PINO);
		}
	}
	if (perto.at(0) != perto.at(1)) {
		conta[(perto.at(0) < perto.at(1) ? Var(0) : Var(1))] += 1;
	}
	return conta;
}

Flu Passatempos::tempo_de_voo(Flu metros) {
	return metros / PELOTA;
}

Flu Passatempos::queda(Flu metros) {
	return Var(G * pow_(tempo_de_voo(metros), 2)) / 2.0;
}

Var Passatempos::cabaca(Int i, Flu tempo) {
	Var c = CABACAS.at(i);
	return Var::vector2(c.at("x") + c.at("balanca") * sin_(tempo * c.at("pressa") + i), c.at("y"));
}

Int Passatempos::acertou(Var mira, Flu tempo, Var quebradas, Flu altura) {
	for (Var i : cada(CABACAS.size())) {
		if (quebradas.contem(i)) {
			continue;
		}
		Flu metros = CABACAS.at(i).at("longe");
		Fixo chega = Var::vector2(0, altura) + mira * metros - Var::vector2(0, queda(metros));
		if (chega.distance_to(cabaca(i, tempo + tempo_de_voo(metros))) <= CABACAS.at(i).at("raio")) {
			return i;
		}
	}
	return -1;
}

Var Passatempos::toada(Var dado, Bol dificil) {
	Var notas = Var::lista({});
	for (Var compasso : cada(COMPASSOS)) {
		Var pode = Var::lista({"marcado"_t});
		if (compasso >= 3 || dificil) {
			pode = Var::lista({"marcado"_t, "trupe"_t});
		}
		if (compasso >= 7 || (dificil && compasso >= 4)) {
			pode = Var::lista({"trupe"_t, "puxado"_t});
		}
		Var passo = PASSOS.at(pode.at(EmOrdem{[&](const Var& o1, const Var& o2) { return o1 % o2; }, dado.chama("randi", {}), pode.size()}.valor()));
		for (Var meia : cada(8)) {
			for (Tex lado : cada(Var::lista({"pisada"_t, "palma"_t}))) {
				if (passo.at(lado).contem(meia)) {
					notas.append(Var::dicio({{"quando", 2.0 + Var((compasso * 8 + meia) * BATIDA) / 2.0}, {"lado", lado}}));
				}
			}
		}
	}
	return notas;
}

Flu Passatempos::valor_da_batida(Flu erro) {
	return (absf_(erro) <= NA_HORA ? Var(1.0) : Var((absf_(erro) <= QUASE ? Var(0.5) : Var(0.0))));
}

Var Passatempos::sortear(Int quantas, Var ja_foram, Var dado) {
	Var novas = range_(quantas).filter(funcao([=](Int i) -> Var { return !ja_foram.contem(i); }));
	if (novas.size() < PERGUNTAS) {
		novas = range_(quantas);
	}
	Var saem = Var::lista({});
	for (Var i : cada(PERGUNTAS)) {
		saem.append(novas.chama("pop_at", {EmOrdem{[&](const Var& o1, const Var& o2) { return o1 % o2; }, dado.chama("randi", {}), novas.size()}.valor()}));
	}
	return saem;
}

// metros por segundo: a passo, qualquer um pega argola
Var Passatempos::argola(Int i) {
	return Var::vector3(LADOS.at(i), 2.75, LARGADA + ENTRE_ARGOLAS * (i + 1));
}

Flu Passatempos::fim_da_pista() {
	return argola(LADOS.size() - 1).at("z") + 4.0;
}

// Passou pela argola entre um quadro e o outro? Procura em que ponto do caminho ele cruzou o z dela e mede o x ali.
Bol Passatempos::pegou_argola(Int i, Var antes, Var agora, Flu metros_por_segundo) {
	Fixo z = argola(i).at("z");
	if (antes.at("z") >= z || agora.at("z") < z || metros_por_segundo < GALOPE) {
		return false;
	}
	Fixo fracao = (z - antes.at("z")) / (agora.at("z") - antes.at("z"));
	return absf_(lerpf_(antes.at("x"), agora.at("x"), fracao) - LADOS.at(i)) <= TOLERA;
}

// Terreno onde não nasce mato: cada passatempo pede três metros. A malha pede a cancha inteira.
Bol Passatempos::ocupa(Var ponto) {
	for (Tex id : cada(LISTA)) {
		if (ponto.distance_to(LISTA.at(id).at("onde")) < (LISTA.at(id).at("jogo") == "malha"_t ? Var(7.0) : Var(3.6))) {
			return true;
		}
	}
	return false;
}

static const Classe::Registro registro_Passatempos("passatempos", {
	{"acertos", [](const Args& a) -> Var { return Var(Passatempos::acertos(a[0], a[1], a[2])); }},
	{"quem_ganhou", [](const Args& a) -> Var { return Var(Passatempos::quem_ganhou(a[0], a[1])); }},
	{"empurrao", [](const Args& a) -> Var { return Var(Passatempos::empurrao(a[0], a[1])); }},
	{"no_arranco", [](const Args& a) -> Var { return Var(Passatempos::no_arranco(a[0])); }},
	{"forca_do_rival", [](const Args& a) -> Var { return Var(Passatempos::forca_do_rival(a[0], a[1])); }},
	{"corrida_do_disco", [](const Args& a) -> Var { return Var(Passatempos::corrida_do_disco(a[0])); }},
	{"velocidade_para", [](const Args& a) -> Var { return Var(Passatempos::velocidade_para(a[0])); }},
	{"onde_para", [](const Args& a) -> Var { return Var(Passatempos::onde_para(a[0], a[1])); }},
	{"disco_do_rival", [](const Args& a) -> Var { return Var(Passatempos::disco_do_rival(a[0], a[1])); }},
	{"pontos_da_malha", [](const Args& a) -> Var { return Var(Passatempos::pontos_da_malha(a[0], a[1])); }},
	{"tempo_de_voo", [](const Args& a) -> Var { return Var(Passatempos::tempo_de_voo(a[0])); }},
	{"queda", [](const Args& a) -> Var { return Var(Passatempos::queda(a[0])); }},
	{"cabaca", [](const Args& a) -> Var { return Var(Passatempos::cabaca(a[0], a[1])); }},
	{"acertou", [](const Args& a) -> Var { return a.size() <= 3 ? Var(Passatempos::acertou(a[0], a[1], a[2])) : Var(Passatempos::acertou(a[0], a[1], a[2], a[3])); }},
	{"toada", [](const Args& a) -> Var { return a.size() <= 1 ? Var(Passatempos::toada(a[0])) : Var(Passatempos::toada(a[0], a[1])); }},
	{"valor_da_batida", [](const Args& a) -> Var { return Var(Passatempos::valor_da_batida(a[0])); }},
	{"sortear", [](const Args& a) -> Var { return Var(Passatempos::sortear(a[0], a[1], a[2])); }},
	{"argola", [](const Args& a) -> Var { return Var(Passatempos::argola(a[0])); }},
	{"fim_da_pista", [](const Args& a) -> Var { return Var(Passatempos::fim_da_pista()); }},
	{"pegou_argola", [](const Args& a) -> Var { return Var(Passatempos::pegou_argola(a[0], a[1], a[2], a[3])); }},
	{"ocupa", [](const Args& a) -> Var { return Var(Passatempos::ocupa(a[0])); }},
}, &Passatempos::preparar);

}  // namespace doutor
