// Escrito por ferramentas/gd_para_cpp.py a partir de regras/ritos.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Ritos {
	static Var LISTA;
	static Var PRACA;
	static Var FESTAS;
	static Var BEBADO;
	static Var VEXAME;
	static Var SUSPEITA;

	static void preparar();
	static Var ids();
	static Var ficha(Tex id);
	static Bol e_hoje(Tex id, Int data);
	static Bol e_agora(Tex id, Int data, Flu hora);
	static Tex como_foi(Tex id, Flu embriaguez, Flu sorteio);
	static void viver(Var partida, Tex id, Tex como);
};

}  // namespace doutor
