// Escrito por ferramentas/gd_para_cpp.py a partir de vila/rosto.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Rosto {
	static Var MEIO;
	static Var ALTURAS;
	static Var PERFIL;
	static Var NADA;
	static Var VOLTAS;
	static Var LINHA;
	static Var LENCO;
	static Var VEU;
	static Var detalhe;

	static void preparar();
	static Flu sino(Flu d, Flu largo);
	static Flu traco(Var f, Tex nome);
	static Flu medida(Var f, Flu y);
	static Flu mal(Var f, Tex qual);
	static Flu no_rosto(Var f, Flu y);
	static Var perfil(Var f, Flu y);
	static Var olho(Var f, Flu lado);
	static Flu boca(Var f);
	static Flu ponta_do_nariz(Var f);
	static Flu relevo(Var f, Flu x, Flu y);
	static Flu canto(Var f, Flu x, Flu larga);
	static Var frente(Var f, Flu x, Flu y, Flu folga = 0.0);
	static Var cor(Var f, Flu x, Flu y, Flu z);
	static Var manchar(Var f, Var marca, Var c, Flu x, Flu h, Flu z);
	static void esculpir(Var m, Var f);
	static Flu linha_do_cabelo(Var f, Flu angulo, Bol calvo, Var linha = LINHA);
	static void touca(Var m, Var f, Var tinta, Flu grosso, Bol calvo = false, Var linha = LINHA, Bol crespo = false);
	static void casca(Var m, Var centro, Flu raio, Var de, Var ate, Var tinta, Int lados, Int aneis = 2);
	static void moeda(Var m, Var centro, Flu raio, Flu abertura, Var olhar, Var dentro, Var fora, Int lados);
	static void olhos(Var m, Var f);
	static void sobrancelhas(Var m, Var f);
	static void marcas(Var m, Var f);
	static void sintomas(Var m, Var f);
	static Var no_ponto(Var f, Var onde, Flu folga);
	static void risco(Var m, Var f, Var de, Var ate, Var tinta, Flu grosso, Flu curva);
};

}  // namespace doutor
