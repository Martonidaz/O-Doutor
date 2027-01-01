// Escrito por ferramentas/gd_para_cpp.py a partir de regras/assombros.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Assombros {
	static Var IDS;
	static Var LUGARES;
	static Var BASE;
	static Var COM_CACHACA;
	static Var COM_FRAQUEZA;
	static Var POR_ESCOLHA;
	static Var VIVEU;
	static Var EXPLICOU;

	static void preparar();
	static Int chance(Var marcas, Bol bebado, Bol fraco);
	static Int quantos(Var marcas, Tex como);
	static Tex marca(Tex id, Tex como);
	static Bol resolvido(Tex id, Var marcas);
	static Int sorte(Tex id, Int data);
	static Var da_noite(Int data, Var marcas, Int cem);
	static Flu eco(Flu metros);
	static Flu vaivem(Flu comprimento);
	static Tex fecho(Var marcas);
};

}  // namespace doutor
