// Escrito por ferramentas/gd_para_cpp.py a partir de regras/cidades.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Cidades {
	static Var LISTA;
	static Var PORTEIRAS;
	static Var FIM_DO_MATO;
	static Var FIM_DO_MUNDO;
	static Var LARGURA;

	static void preparar();
	static Int onde_estou(Flu z);
	static Int abertas_com(Int fama, Int antes, Var marcas = Var::lista({}));
};

}  // namespace doutor
