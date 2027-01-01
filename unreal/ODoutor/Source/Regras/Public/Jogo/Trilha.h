// Escrito por ferramentas/gd_para_cpp.py a partir de regras/trilha.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Trilha {

	static void preparar();
	static Tex do_momento(Var agora);
	static Int verso(Var musica, Flu segundos);
	static Var sortear(Var lista, Var anterior);
};

}  // namespace doutor
