// Escrito por ferramentas/gd_para_cpp.py a partir de regras/dinheiro.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Dinheiro {
	static Var CONTO;

	static void preparar();
	static Tex escrever(Int n);
	static Tex com_sinal(Int n);
};

}  // namespace doutor
