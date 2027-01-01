// Escrito por ferramentas/gd_para_cpp.py a partir de regras/sina.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Sina {
	static Var COBRANCAS;
	static Var COM_VENENO;
	static Var HONRA_DO_POVO;
	static Var PERDAO_DO_POVO;
	static Var CHANCE_DO_POVO;
	static Var ODIO;
	static Var PREVINE;
	static Var DEVOLVER;
	static Var PROMESSA;
	static Var ESPERA;
	static Var ACOMPANHA;

	static void preparar();
	static Tex motivo(Tex quem, Bol envenenou, Bol odeia);
	static Tex quem_vem(Var juras, Int dia);
	static Var quem_chora(Var intimidade);
};

}  // namespace doutor
