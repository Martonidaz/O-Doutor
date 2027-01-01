// Escrito por ferramentas/gd_para_cpp.py a partir de regras/segredo.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Segredo {
	static Var INDOLE;
	static Var DESCOBRE;
	static Var CONTAGIO;
	static Var ESFRIA;
	static Var BOATO_QUE_PESA;
	static Var CHANCE_DE_AGIR;
	static Var CRESCE_ATE;

	static void preparar();
	static Tex postura(Int intimidade, Int honra, Int indole);
	static Int boato_amanha(Int boato, Int defensores);
	static Int rival_amanha(Int rival, Int fama);
	static Int doentes_que_sobram(Int vagas, Int rival, Int fama);
	static void noite(Var partida, Var falas);
};

}  // namespace doutor
