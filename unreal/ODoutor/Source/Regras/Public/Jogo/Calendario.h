// Escrito por ferramentas/gd_para_cpp.py a partir de regras/calendario.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Calendario {
	static Var SEGUNDOS_POR_DIA;
	static Var INICIO;
	static Var SEM_DATA;

	static void preparar();
	static Int ler(Tex texto);
	static Var partes(Int data);
	static Tex escrever(Int data);
	static Tex escrever_hora(Flu hora);
	static Int recontar(Var cenas, Var marcas, Int dia);
};

}  // namespace doutor
