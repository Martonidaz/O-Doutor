// Escrito por ferramentas/gd_para_cpp.py a partir de regras/lugares.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Lugares {
	static Var LISTA;
	static Var ACHADOS;
	static Var CLAREIRAS;
	static Var CONTADORES;
	static Var SAGRADOS;
	static Var CAPITAL;
	static Var RESERVADOS;
	static Var LAVOURA;
	static Var CURRAL;
	static Var PODER;
	static Var CASAS_GRANDES;
	static Var RIO;
	static Var MARGEM;
	static Var TRILHA;
	static Var TRAVESSAS;

	static void preparar();
	static Bol na_lavoura(Var ponto);
	static Bol sem_mato(Var ponto);
	static Bol livre(Var ponto);
};

}  // namespace doutor
