// Escrito por ferramentas/gd_para_cpp.py a partir de regras/trem.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Trem.h"


namespace doutor {

// A estrada de ferro. A de verdade, de Fortaleza a Baturité, começou a rodar no começo da década de 1870 e chegou a Baturité em 1882.
// Aqui ela liga Fortaleza a Barra das Almas desde o começo, e chega a Serra Dourada em 1882.

Var Trem::TRILHO;
// o x dos trilhos, em metros
Var Trem::ESTACOES;
Var Trem::PRECO;
// moedas por trecho
Var Trem::VELOCIDADE;
// metros por segundo, no meio do caminho
Var Trem::PARADA;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Trem::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	TRILHO = 53.5;
	ESTACOES = Var::lista({
		Var::dicio({{"cidade", 2}, {"z", 246.0}, {"desde", 1882}}),
		Var::dicio({{"cidade", 3}, {"z", 398.0}, {"desde", 0}}),
		Var::dicio({{"cidade", 4}, {"z", 521.0}, {"desde", 0}})
	});
	PRECO = 2;
	VELOCIDADE = 14.0;
	PARADA = 18.0;
}

// segundos em cada estação
Bol Trem::funciona(Int i, Var partida) {
	return partida.at("ano") >= ESTACOES.at(i).at("desde");
}

// Para onde dá para ir: a estação existe e a porteira daquela cidade já abriu.
Var Trem::destinos(Int de, Var partida) {
	Var lista = Var::lista({});
	for (Var i : cada(ESTACOES.size())) {
		if (i != de && funciona(i, partida) && ESTACOES.at(i).at("cidade") < partida.at("cidades_abertas")) {
			lista.append(i);
		}
	}
	return lista;
}

Int Trem::preco(Int de, Int para) {
	return PRECO * absi_(de - para);
}

Flu Trem::duracao(Int de, Int para) {
	// O trem arranca e freia devagar: em média, anda a dois terços da velocidade do meio.
	return absf_(ESTACOES.at(de).at("z") - ESTACOES.at(para).at("z")) / (Var(VELOCIDADE * 2.0) / 3.0);
}

// Onde o trem está depois de uma parte "t" da viagem, de 0 a 1. A curva é 3t² - 2t³:
// sai parado, é mais rápida no meio (1,5 vez a média) e chega parada.
Flu Trem::lugar(Flu de, Flu para, Flu t) {
	t = clampf_(t, 0.0, 1.0);
	return lerpf_(de, para, t * t * (3.0 - 2.0 * t));
}

Bol Trem::livre(Var ponto) {
	return absf_(ponto.at("x") - TRILHO) > 3.6 || ponto.at("z") < 238.0 || ponto.at("z") > 532.0;
}

static const Classe::Registro registro_Trem("trem", {
	{"funciona", [](const Args& a) -> Var { return Var(Trem::funciona(a[0], a[1])); }},
	{"destinos", [](const Args& a) -> Var { return Var(Trem::destinos(a[0], a[1])); }},
	{"preco", [](const Args& a) -> Var { return Var(Trem::preco(a[0], a[1])); }},
	{"duracao", [](const Args& a) -> Var { return Var(Trem::duracao(a[0], a[1])); }},
	{"lugar", [](const Args& a) -> Var { return Var(Trem::lugar(a[0], a[1], a[2])); }},
	{"livre", [](const Args& a) -> Var { return Var(Trem::livre(a[0])); }},
}, &Trem::preparar);

}  // namespace doutor
