// Escrito por ferramentas/gd_para_cpp.py a partir de regras/montaria.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Montaria {
	static Var ANIMAIS;
	static Var PESO;
	static Var PESO_NO_JUMENTO;
	static Var POR_NIVEL;
	static Var COM_SELA;
	static Var COM_FITA;
	static Var METROS_POR_PONTO;

	static void preparar();
	static Int nivel(Var partida);
	static Flu fator(Tex tipo, Int nivel_dele, Tex leva, Var itens);
	static Bol aceita(Tex tipo, Tex leva);
};

}  // namespace doutor
