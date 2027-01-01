// Escrito por ferramentas/gd_para_cpp.py a partir de regras/estado.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Estado {
	static Var PESOS;
	static Var PRAZOS;
	static Var NOITE_NO_CHAO;
	static Var SEM_APERTO;
	static Var VEXAME;
	static Var VEXAME_DE_NOVO;
	static Var VEXAMES_POR_DIA;

	static void preparar();
	static Tex de_bebida(Flu embriaguez);
	static Var quais(Var partida);
	static Bol passou(Var asseio, Tex cuidado);
	static Int soma(Var estados, Tex campo);
	static Flu vezes(Var estados, Tex campo);
	static Tex comentario(Var estados);
};

}  // namespace doutor
