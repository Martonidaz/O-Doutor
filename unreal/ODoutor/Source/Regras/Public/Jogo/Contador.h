// Escrito por ferramentas/gd_para_cpp.py a partir de regras/contador.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Contador {
	static Var QUEM;
	static Var PESA;
	static Var MAIOR_SILENCIO;
	static Var APRENDE_COM;
	static Var DESISTE_COM;

	static void preparar();
	static Var novo_();
	static Int silencio(Int vezes);
	static void anotar(Var contos, Tex como, Int dia);
	static Bol calado(Var contos, Int dia);
	static Var marcas(Var contos);
};

}  // namespace doutor
