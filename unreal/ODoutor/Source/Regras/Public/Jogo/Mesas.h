// Escrito por ferramentas/gd_para_cpp.py a partir de regras/mesas.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Mesas {
	static Var LISTA;
	static Var A_DINHEIRO;
	static Var APRENDE;
	static Var APANHADO;

	static void preparar();
	static Bol aposta_hoje(Tex mesa, Var partida);
	static Var historico(Tex mesa, Var partida);
	static Flu descuido(Tex mesa, Var partida);
	static Tex fechar_a_conta(Tex mesa, Int resultado, Int aposta, Bol marcado, Var partida);
	static Bol livre(Var ponto);
};

}  // namespace doutor
