// Escrito por ferramentas/gd_para_cpp.py a partir de regras/comercio.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Comercio {
	static Var LOJAS;
	static Var ITENS;
	static Var DESCONTO;
	static Var ERVA_VENDIDA;

	static void preparar();
	static Bol existe(Tex loja);
	static Var a_venda(Tex loja);
	static Tex pechincha(Tex loja, Var partida);
	static Int cheio(Tex item, Var partida);
	static Int preco(Tex item, Tex loja, Var partida);
	static Int com_desconto(Int moedas, Tex loja, Var partida);
	static Tex situacao(Tex item, Var partida);
	static Bol pode(Tex item, Tex loja, Var partida);
	static Bol comprar(Tex item, Tex loja, Var partida);
	static void entregar(Tex item, Var partida);
	static Bol pechinchar(Tex loja, Var partida);
	static Bol vender_erva(Var partida);
	static void sentir(Var efeito, Var partida);
	static Bol livre(Var ponto);
};

}  // namespace doutor
