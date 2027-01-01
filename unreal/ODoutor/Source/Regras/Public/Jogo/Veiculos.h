// Escrito por ferramentas/gd_para_cpp.py a partir de regras/veiculos.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Veiculos {
	static Var LISTA;
	static Var BEIRA;

	static void preparar();
	static Flu fator(Tex tipo, Flu x);
	static Bol comprar(Tex tipo, Int preco, Var partida);
};

}  // namespace doutor
