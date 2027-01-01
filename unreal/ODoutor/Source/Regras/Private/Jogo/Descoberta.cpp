// Escrito por ferramentas/gd_para_cpp.py a partir de regras/descoberta.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Descoberta.h"


namespace doutor {

// O que o jogador já viu do mundo. O mapa é uma grade de quadrados de 10 metros,
// e cada quadrado guarda um número: 0 é escuro, 1 é visto.

Var Descoberta::LADO;
// metros de cada quadrado
Var Descoberta::NORTE;
Var Descoberta::COLUNAS;
// 116 metros de largura, arredondados para cima
Var Descoberta::LINHAS;
// 684 metros de comprimento
Var Descoberta::VISTA;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Descoberta::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	LADO = 10.0;
	NORTE = -44.0;
	COLUNAS = 12;
	LINHAS = 69;
	VISTA = 24.0;
}

// metros: até onde ele enxerga bem o bastante para desenhar
Var Descoberta::novo_() {
	Fixo grade = Var::bytes();
	grade.resize(COLUNAS * LINHAS);  // resize enche de zeros
	return grade;
}

// A tabela é guardada numa lista só, linha depois de linha: o quadrado (coluna, linha)
// fica na posição linha x 12 + coluna.
Int Descoberta::posicao(Int coluna, Int linha) {
	return linha * COLUNAS + coluna;
}

Var Descoberta::meio(Int coluna, Int linha) {
	return Var::vector3((coluna + 0.5 - COLUNAS / 2.0) * LADO, 0, NORTE + (linha + 0.5) * LADO);
}

// Clareia os quadrados cujo meio está dentro do raio. Devolve verdadeiro se algum era escuro.
Bol Descoberta::ver(Var grade, Var ponto, Var raio) {
	Fixo mudou = false;
	Fixo de = maxi_(0, floori_((ponto.at("z") - raio - NORTE) / LADO));
	Fixo ate = mini_(LINHAS - 1, floori_((ponto.at("z") + raio - NORTE) / LADO));
	for (Var linha : cada(range_(de, ate + 1))) {
		for (Var coluna : cada(COLUNAS)) {
			Fixo i = posicao(coluna, linha);
			if (grade.at(i) == 0 && Var::vector2(meio(coluna, linha).at("x") - ponto.at("x"), meio(coluna, linha).at("z") - ponto.at("z")).length() <= raio) {
				grade[i] = 1;
				mudou = true;
			}
		}
	}
	return mudou;
}

Bol Descoberta::visto(Var grade, Var ponto) {
	Fixo coluna = floori_(ponto.at("x") / LADO + COLUNAS / 2.0);
	Fixo linha = floori_((ponto.at("z") - NORTE) / LADO);
	if (coluna < 0 || coluna >= COLUNAS || linha < 0 || linha >= LINHAS) {
		return false;
	}
	return grade.at(posicao(coluna, linha)) == 1;
}

// Quantos de cada cem quadrados já foram vistos.
Int Descoberta::por_cento(Var grade) {
	return roundi_(100.0 * grade.count(1) / grade.size());
}

static const Classe::Registro registro_Descoberta("descoberta", {
	{"novo", [](const Args& a) -> Var { return Var(Descoberta::novo_()); }},
	{"posicao", [](const Args& a) -> Var { return Var(Descoberta::posicao(a[0], a[1])); }},
	{"meio", [](const Args& a) -> Var { return Var(Descoberta::meio(a[0], a[1])); }},
	{"ver", [](const Args& a) -> Var { return a.size() <= 2 ? Var(Descoberta::ver(a[0], a[1])) : Var(Descoberta::ver(a[0], a[1], a[2])); }},
	{"visto", [](const Args& a) -> Var { return Var(Descoberta::visto(a[0], a[1])); }},
	{"por_cento", [](const Args& a) -> Var { return Var(Descoberta::por_cento(a[0])); }},
}, &Descoberta::preparar);

}  // namespace doutor
