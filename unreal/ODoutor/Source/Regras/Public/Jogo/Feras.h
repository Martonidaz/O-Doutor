// Escrito por ferramentas/gd_para_cpp.py a partir de regras/feras.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Feras {
	static Var LISTA;

	static void preparar();
	static Tex quem_vem(Int dia, Bol no_mato, Bol na_agua, Flu sorte);
};

}  // namespace doutor
