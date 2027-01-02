// Escrito por ferramentas/gd_para_cpp.py a partir de regras/oficio.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Oficio {
	static Var INSUMOS;
	static Var PRODUTOS;
	static Var COLHEITAS;
	static Var DESPOJOS;
	static Var OBRAS;
	static Var QUEDA;
	static Var COM_CARROCA;
	static Var SABAO_DADO;

	static void preparar();
	static Var tudo();
	static Var de_bicho();
	static Var regra(Tex coisa);
	static Bol serve_de_insumo(Tex coisa);
	static Int quanto_tem(Tex coisa, Var partida);
	static void por(Tex coisa, Int quanto, Var partida);
	static Bol ja_tem(Tex produto, Var partida);
	static Bol pode_fazer(Tex produto, Var partida);
	static Bol fazer(Tex produto, Var partida);
	static void entregar(Tex produto, Var partida);
	static Var amanhecer(Var partida);
	static Bol usar(Tex produto, Var partida);
	static Int cheio(Tex produto, Var partida);
	static Int preco(Tex produto, Var partida);
	static Bol vender(Tex produto, Var partida);
	static Bol pode_dar_sabao(Var partida);
	static Bol dar_sabao(Var partida);
};

}  // namespace doutor
