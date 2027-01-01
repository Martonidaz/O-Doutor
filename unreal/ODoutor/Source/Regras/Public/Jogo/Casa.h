// Escrito por ferramentas/gd_para_cpp.py a partir de regras/casa.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Casa {
	static Var ESCRITURA;
	static Var CONFORTO_DO_DONO;
	static Var TINTA;
	static Var POR_FAMA;
	static Var MOVEIS;
	static Var CANTOS;
	static Var PARTES;
	static Var CORES;

	static void preparar();
	static Var nova();
	static Bol e_dono(Var partida);
	static Bol comprar_escritura(Var partida);
	static Bol tem(Tex movel, Var partida);
	static Bol comprar(Tex movel, Int preco, Var partida);
	static void receber(Tex movel, Var partida);
	static void perder(Tex movel, Var partida);
	static Var cantos_livres(Var partida);
	static void mudar_de_canto(Tex movel, Var partida);
	static Bol pode_pintar(Tex parte, Var partida);
	static Bol pintar(Tex parte, Tex cor, Var partida);
	static Int conforto(Var partida);
	static Int capricho(Var partida);
	static Int fama_por_dia(Var partida);
};

}  // namespace doutor
