// Escrito por ferramentas/gd_para_cpp.py a partir de regras/escambo.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Escambo {
	static Var NA_VENDA;
	static Var NA_TROCA;
	static Var DA_MALA;
	static Var POSSE;
	static Var posse;

	static void preparar();
	static Var animais();
	static Bol se_vende(Tex item);
	static Var bens(Var partida);
	static Var aceitos(Tex loja, Var partida);
	static Int na_venda(Var bem);
	static Int na_troca(Var bem);
	static void tirar(Var bem, Var partida);
	static void vender(Var bem, Var partida);
	static Int soma(Var oferta);
	static Int falta(Tex item, Var oferta, Var partida);
	static Bol trocar(Tex item, Var oferta, Var partida);
};

}  // namespace doutor
