// Escrito por ferramentas/gd_para_cpp.py a partir de regras/sentimentos.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Sentimentos {
	static Var VINGATIVOS;
	static Var INVEJOSOS;
	static Var GOSTA;
	static Var AMIGO;
	static Var RAIVA;
	static Var ODIO;
	static Var MORTE;
	static Var PAZES;
	static Var HONRA_QUE_ADMIRA;
	static Var FAMA_QUE_INCOMODA;
	static Var DINHEIRO_QUE_INCOMODA;
	static Var VISITAS_POR_DIA;

	static void preparar();
	static Tex sentimento(Tex id, Int afinidade, Int honra, Int fama, Int dinheiro);
	static Int gorjeta(Int honra);
	static Int costume(Tex id, Int quantos);
};

}  // namespace doutor
