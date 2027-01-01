// Escrito por ferramentas/gd_para_cpp.py a partir de regras/festa.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Festa {
	static Var TERREIRO;
	static Var CADA;
	static Var PRIMEIRA;
	static Var TOMBO;

	static void preparar();
	static Bol em_junho(Int data);
	static Bol e_noite(Int dia, Int data, Tex tempo, Bol peste);
	static Tex santo(Int data);
	static Int fila_do_beijo(Int fama);
	static Var roteiro(Var textos, Int dia);
	static Int chance_no_pau(Int quedas);
};

}  // namespace doutor
