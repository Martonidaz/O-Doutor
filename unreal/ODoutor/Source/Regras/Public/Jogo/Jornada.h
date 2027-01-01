// Escrito por ferramentas/gd_para_cpp.py a partir de regras/jornada.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Jornada {
	static Var FEITA;

	static void preparar();
	static Int etapa(Var partida, Var missao);
	static Bol aberta(Var partida, Var missao);
	static Bol vale(Var partida, Var resposta);
	static Tex falta(Var partida, Var resposta);
	static void viver(Var partida, Var missao, Var resultado);
	static Int casas_de_fe(Var partida, Var todas);
};

}  // namespace doutor
