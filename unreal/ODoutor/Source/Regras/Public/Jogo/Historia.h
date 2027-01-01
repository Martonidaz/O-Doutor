// Escrito por ferramentas/gd_para_cpp.py a partir de regras/historia.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Historia {
	static Var VILA;
	static Var PASSA_PARA;

	static void preparar();
	static Var proxima(Var cenas, Var partida);
	static Var primeira(Var cenas, Var marcas);
	static Var emenda(Var cenas, Var marcas, Tex acabou);
	static Var tarde(Var conversas, Var partida);
	static Var anotadas(Var conversas, Var marcas);
	static Int precisa_proteger();
	static Tex vila_depois(Int protegidos);
	static Tex humor(Int honra, Int fama);
	static Bol vale(Var parte, Var marcas);
	static Var filtrar(Var partes, Var marcas);
	static Tex heranca(Var conta, Flu sorte);
};

}  // namespace doutor
