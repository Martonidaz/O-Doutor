// Escrito por ferramentas/gd_para_cpp.py a partir de regras/guia.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Guia {

	static void preparar();
	static Tex passo(Bol historia, Bol paciente, Bol convite, Bol missao);
};

}  // namespace doutor
