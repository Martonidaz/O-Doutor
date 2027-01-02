// Escrito por ferramentas/gd_para_cpp.py a partir de vila/corpo.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Corpo {
	static Var ALTURA;
	static Var COURO;
	static Var BRANCO;
	static Var METAL;
	static Var PARTES;
	static Var SOBRAS;
	static Var DELE;
	static Var DELA;
	static Var MEIO;
	static Var proporcao;
	static Var prontas;
	static Var tinta_unica;

	static void preparar();
	static Var juntas(Var f);
	static void so_dele(Var f);
	static Var adoecer(Var f, Var pele);
	static Flu mal(Var f, Tex qual);
	static Var fazer(Var f);
	static Var lisa(Var cor);
	static Var anel(Var f, Flu y, Flu folga = 0.0);
	static Flu largura(Var f, Flu y);
	static Var na_frente(Var f, Flu x, Flu y, Flu folga = 0.006);
	static Var cascas(Var f, Flu de_y, Flu ate_y, Int passos, Flu folga = 0.0);
	static Var tronco(Var f);
	static void vestir(Var m, Var f, Tex item);
	static void cruz(Var m, Var f, Var cor);
	static void tira(Var m, Var f, Flu x_em_cima, Flu x_embaixo, Var cor, Flu raio);
	static void faixa(Var m, Var f, Flu lado, Var cor, Bol balas);
	static Var saia(Var f);
	static Var calca(Var f, Bol mordida = false);
	static Var manga(Var f);
	static Var antebraco(Var f, Bol direito);
	static void ferir(Var m, Var f, Flu grosso, Var pele);
	static void mao(Var m, Var f, Var pele, Flu grossa);
	static Var cranio(Var f);
	static Var cabeca(Var f);
	static void cabelo(Var m, Var f);
	static Var espiral(Int i, Int total);
	static void barba(Var m, Var f);
	static Var rosto(Var f);
	static Var chapeu(Var f);
	static void cupula(Var m, Flu alto, Var raios, Var cor, Flu base = 0.0);
	static void descer(Var m);
	static void aba(Var m, Var cor, Flu raio, Flu grossa, Flu cai);
};

}  // namespace doutor
