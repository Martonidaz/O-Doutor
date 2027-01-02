// Escrito por ferramentas/gd_para_cpp.py a partir de regras/rixas.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Rixas {
	static Var ADULTO;
	static Var INACIA_CRESCE;
	static Var FAMA_DO_VALENTE;
	static Var LUGAR_DO_VALENTE;

	static void preparar();
	static Bol dela(Var boneco);
	static Int chance_de_cobrar(Int afinidade);
	static Int estrago(Int dano, Bol com_arma);
};

}  // namespace doutor
