// Escrito por ferramentas/gd_para_cpp.py a partir de regras/festejos.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Festejos {
	static Var FIXAS;
	static Var MOVEIS;
	static Var NACIONAIS;
	static Var ANO;

	static void preparar();
	static Int pascoa(Int ano);
	static Var no_dia(Int data);
	static Bol feriado(Int data);
	static Var proximas(Int data, Int quantas);
};

}  // namespace doutor
