// Escrito por ferramentas/gd_para_cpp.py a partir de regras/feras.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Feras {
	static Var LISTA;
	static Var PORTES;
	static Var SORTE_DO_PORTE;
	static Var CONVERSA;
	static Var ISCA;
	static Var POR_NIVEL;
	static Var FERIDO;

	static void preparar();
	static Tex porte_de(Tex nome);
	static Var ficha(Tex tipo, Tex porte);
	static Int dano(Int quanto, Tex porte);
	static Bol entende(Tex tipo, Tex jeito);
	static Int chance(Tex jeito, Tex tipo, Tex porte, Int nivel, Int medo = 0, Bol ferido = false);
	static Tex quem_vem(Int dia, Bol no_mato, Bol na_agua, Flu sorte);
};

}  // namespace doutor
