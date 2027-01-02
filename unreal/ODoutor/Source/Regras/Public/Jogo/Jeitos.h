// Escrito por ferramentas/gd_para_cpp.py a partir de vila/jeitos.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Jeitos {
	static Var BRACO;
	static Var ANTEBRACO;
	static Var PARTES;
	static Var FALAS;
	static Var PARADO;
	static Var DOENTE;
	static Var SONS;

	static void preparar();
	static Var alcancar(Var alvo, Var polo);
	static Var medidas(Var f);
	static Var lugar(Tex qual, Var c);
	static Var giros(Tex qual, Var c, Var desvio = Vector3::ZERO_);
	static Var doer(Var c, Tex qual, Flu vez);
	static Var da_fala(Var t);
};

}  // namespace doutor
