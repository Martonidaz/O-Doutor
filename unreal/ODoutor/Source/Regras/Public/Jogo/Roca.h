// Escrito por ferramentas/gd_para_cpp.py a partir de regras/roca.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Roca {
	static Var CANTEIROS;
	static Var SEDE;
	static Var NO_SECO;
	static Var CABACA;
	static Var SEMENTES;
	static Var DE_VOLTA;
	static Var PRECO_DA_CERCA;
	static Var CHANCE_DO_GADO;
	static Var DIVIDA_DO_GADO;
	static Var CESTA;
	static Var CESTA_DADA;
	static Var PLANTAS;
	static Var NO_COMECO;
	static Var QUEM_TRAZ;

	static void preparar();
	static Var nova();
	static Var vazio();
	static Flu sorte(Int dia, Int sal);
	static Bol semear(Var roca, Int onde, Tex planta, Bol chove);
	static Flu tamanho(Var canteiro);
	static Bol madura(Var canteiro);
	static Bol quer_agua(Var canteiro);
	static Int faltam(Var canteiro);
	static Int rende(Tex planta, Int nivel);
	static Var colher(Var partida, Int onde);
	static Tex anoitecer(Var canteiro);
	static Var amanhecer(Var partida);
	static Bol comeram(Var partida);
	static void repor(Var roca);
	static Bol chegou(Tex planta, Var partida);
	static Var liberar(Var partida);
	static Bol cercar(Var partida);
	static Int comidas(Var partida);
	static Bol pode_dar_cesta(Var partida);
	static Bol dar_cesta(Var partida);
};

}  // namespace doutor
