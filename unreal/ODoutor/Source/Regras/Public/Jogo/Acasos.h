// Escrito por ferramentas/gd_para_cpp.py a partir de regras/acasos.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Acasos {
	static Var POR_DIA;
	static Var PRIMEIRO;
	static Var SEGUINTES;
	static Var PENDE_DE_VERDADE;

	static void preparar();
	static Var pesos(Int dia, Bol noite, Int dinheiro, Int honra, Int mal_queridos, Int ladrao = 1, Int assalto = 1, Bol no_mato = false);
	static Tex sortear(Var quanto, Flu sorte);
	static Int quanto_rouba(Int dinheiro, Flu sorte);
	static Int quanto_exige(Int dinheiro);
	static Int pende(Int afinidade, Int fama, Int honra);
	static Tex lado(Int quanto, Flu sorte);
	static Int chance_de_apartar(Int convence, Int afinidade_media);
};

}  // namespace doutor
