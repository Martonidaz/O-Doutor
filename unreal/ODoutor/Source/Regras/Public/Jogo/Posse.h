// Escrito por ferramentas/gd_para_cpp.py a partir de regras/posse.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Posse {
	static Var LISTA;
	static Var VEICULOS;

	static void preparar();
	static Tex especie(Tex id);
	static Tex come(Tex id);
	static Bol e_seu(Tex id, Var partida);
	static Bol pode_usar(Tex id, Var partida);
	static Bol levando(Tex id, Var partida);
	static Var a_venda(Var partida);
	static Var meus(Var partida);
	static Bol comprar(Tex id, Var partida);
	static Bol vender(Tex id, Var partida);
	static Bol missao_espera(Var partida, Var leva);
	static Bol pedir(Tex id, Var partida);
	static Bol alugar(Tex id, Var partida);
	static void passar_a_noite(Var partida);
};

}  // namespace doutor
