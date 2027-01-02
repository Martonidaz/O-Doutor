// Escrito por ferramentas/gd_para_cpp.py a partir de regras/andancas.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Andancas {
	static Var LUGARES;
	static Var GRUTA;
	static Var QUADRADO;
	static Var LADOS;
	static Var CANTO;
	static Var ACHADOS;
	static Var FOLHAS;
	static Var BICHOS;
	static Var ALCANCE_DO_LAPIS;
	static Var TRACO;
	static Var COLECOES;

	static void preparar();
	static Var casa_da_gruta(Tex letra);
	static Var na_gruta(Var casa);
	static Bol e_pedra(Var casa);
	static Int passos_ate(Tex letra);
	static Var onde(Tex achado);
	static Var achados_de(Tex lugar);
	static Var nova();
	static Int total(Tex colecao);
	static Int quantos(Var partida, Tex colecao);
	static Var achar(Var partida, Tex colecao, Var o_que);
	static Bol tem(Var partida, Var pede);
	static Bol num_lugar(Var ponto);
	static Bol ocupa(Var ponto);
};

}  // namespace doutor
