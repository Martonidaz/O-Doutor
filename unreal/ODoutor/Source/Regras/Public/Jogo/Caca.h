// Escrito por ferramentas/gd_para_cpp.py a partir de regras/caca.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Caca {
	static Var BICHOS;
	static Var RASTROS;
	static Var POR_DIA;
	static Var PEGADAS;
	static Var COMPRIMENTO;
	static Var MAO;
	static Var TIRO;
	static Var QUIETO;
	static Var CORRENDO;
	static Var COM_CRIA;
	static Var NA_SEMANA;
	static Var FECHADO;
	static Var DA_ARAPUCA;

	static void preparar();
	static Var rastros_de(Int dia);
	static Bol passa(Var ponto);
	static Var direcao(Var rastro, Int dia);
	static Bol fechado(Var partida);
	static Bol assusta(Flu metros, Flu rapidez, Bol atento, Tex bicho, Int animais);
	static Int na_semana(Var partida);
	static Bol levar(Tex bicho, Var partida);
	static Bol contar(Var partida);
	static void soltar(Bol cria, Var partida);
	static Int chance_da_arapuca(Int animais);
	static Bol armar(Var rastro, Var partida);
	static Var amanhecer(Var partida);
};

}  // namespace doutor
