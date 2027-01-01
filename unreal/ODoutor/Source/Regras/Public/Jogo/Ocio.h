// Escrito por ferramentas/gd_para_cpp.py a partir de regras/ocio.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Ocio {
	static Var PRIMEIRO;
	static Var ENTRE;
	static Var CHANCE_DE_PENSAR;
	static Var APERTA;
	static Var POUCA_VIDA;

	static void preparar();
	static Var situacoes(Var agora);
	static Var pensar(Var pensamentos, Var agora, Var ditas);
};

}  // namespace doutor
