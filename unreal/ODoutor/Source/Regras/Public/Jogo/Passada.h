// Escrito por ferramentas/gd_para_cpp.py a partir de regras/passada.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Passada {
	static Var JEITOS;

	static void preparar();
	static Flu abertura(Var jeito, Flu velocidade);
	static Flu cadencia(Flu perna, Flu a);
	static Flu queda(Flu perna, Flu a);
	static Var pessoal(Var jeito, Var andar);
};

}  // namespace doutor
