// Escrito por ferramentas/gd_para_cpp.py a partir de regras/prosa.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Prosa {
	static Var JEITOS;
	static Var PESA;
	static Var SOLTA;
	static Var PERDAO;
	static Var DIAS_ENTRE_PEDIDOS;
	static Var MENTIRA_DESCOBERTA;

	static void preparar();
	static Int chance(Tex jeito, Int fala, Int medo, Int afinidade, Int resiste = 0);
	static Flu paciencia(Tex texto, Int afinidade);
};

}  // namespace doutor
