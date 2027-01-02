// Escrito por ferramentas/gd_para_cpp.py a partir de regras/briga.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Briga {
	static Var ARMAS;
	static Var PRECO_DO_CHUMBO;
	static Var TIROS_POR_COMPRA;
	static Var SEQUENCIA;
	static Var ESPERA;
	static Var ALCANCE_DA_MAO;
	static Var HUMORES;
	static Var FINS;
	static Var VIDA_DO_MEDO;
	static Var FOLEGO;
	static Var FOLEGO_POR_VIGOR;
	static Var APARAR;
	static Var NA_GUARDA;
	static Var DELA;

	static void preparar();
	static Flu folego_total(Int vigor, Bol fraco = false);
	static Int dano_que_passa(Int dano, Flu guarda_ha);
	static Bol fechado(Tex humor, Tex jeito, Bol machucado = false);
	static Int chance(Tex jeito, Tex humor, Int base, Int medo = 0, Int vitorias = 0, Bol machucado = false, Int resiste = 0);
	static Var fim(Tex como, Bol comecou = false, Tex arma = ""_t, Bol ele_tinha_arma = false);
	static Bol vem_alguem(Int dia, Bol ja_brigou, Int honra, Flu sorte);
};

}  // namespace doutor
