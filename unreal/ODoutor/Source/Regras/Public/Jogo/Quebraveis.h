// Escrito por ferramentas/gd_para_cpp.py a partir de regras/quebraveis.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Quebraveis {
	static Var TIPOS;
	static Var NA_VILA;
	static Var NAS_OUTRAS;
	static Var NA_CAPITAL;
	static Var CHANCE_DE_MOEDA;

	static void preparar();
	static Var da_cidade(Int i, Int ultima);
	static Int achado(Flu sorte);
};

}  // namespace doutor
