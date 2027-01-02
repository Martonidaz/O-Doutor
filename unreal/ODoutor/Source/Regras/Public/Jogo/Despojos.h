// Escrito por ferramentas/gd_para_cpp.py a partir de regras/despojos.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Despojos {
	static Var DEIXA;
	static Var FOLEGO;
	static Var PORTE;
	static Var COM_ESCAMA;

	static void preparar();
	static Var de(Tex bicho, Tex porte = "comum"_t);
	static void levar(Tex bicho, Var partida, Tex porte = "comum"_t);
	static Int escamas(Tex peixe, Int postas);
};

}  // namespace doutor
