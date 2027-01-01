// Escrito por ferramentas/gd_para_cpp.py a partir de regras/movimento.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Movimento {
	static Var RUA_DE;
	static Var RUA_ATE;
	static Var POCO;
	static Var RAIO_DO_POCO;

	static void preparar();
	static Var direcao_no_chao(Var entrada, Flu giro);
	static Flu giro_para(Var direcao);
	static Flu suavizar(Flu rapidez, Flu delta);
	static Var dentro_da_rua(Var ponto);
};

}  // namespace doutor
