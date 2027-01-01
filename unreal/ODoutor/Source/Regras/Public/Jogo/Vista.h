// Escrito por ferramentas/gd_para_cpp.py a partir de regras/vista.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Vista {

	static void preparar();
	static Bol no_cone(Var ate_o_alvo, Var frente, Flu alcance, Flu abertura);
};

}  // namespace doutor
