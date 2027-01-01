// Escrito por ferramentas/gd_para_cpp.py a partir de vila/aparencia.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Aparencia {
	static Var ARQUIVO;
	static Var CORES;
	static Var INTERRUPTORES;
	static Var PELES;
	static Var BARALHO;
	static Var PRETOS;
	static Var CASTANHOS;
	static Var CLAROS;
	static Var GRISALHOS;
	static Var PANOS;
	static Var CALCAS;
	static Var CHAPEUS;
	static Var fichas;
	static Var mudancas;

	static void preparar();
	static Var ler();
	static Tex chave(Tex nome);
	static Bol tem(Tex nome);
	static Var envelhecer(Var ficha, Var mudou);
	static Var uniforme(Tex papel, Int semente, Var por_cima = Var::dicio({}));
	static Var parente(Tex de_quem);
	static Tex na_cena(Tex cena, Tex nome);
	static Var sortear(Int semente, Int dia = 0, Var fixo = Var::dicio({}));
	static Var tom_de_pele(Flu tom);
	static Tex peso(Var dado, Var chances);
	static Var de(Var dado, Var lista);
	static void pelos(Var dado, Var f, Flu tom, Tex idade, Bol dela);
	static Tex andar_de(Var dado, Tex idade, Bol dela, Flu porte);
	static void roupas(Var dado, Var f, Tex idade, Bol dela);
};

}  // namespace doutor
