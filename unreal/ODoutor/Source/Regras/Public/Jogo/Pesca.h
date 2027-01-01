// Escrito por ferramentas/gd_para_cpp.py a partir de regras/pesca.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Pesca {
	static Var PEIXES;
	static Var BOTA;
	static Var CHANCE_DA_BOTA;
	static Var POR_DIA;
	static Var NA_SECA;
	static Var PRECO_DA_VARA;
	static Var LONGE;
	static Var PUXADA;
	static Var NA_CORRIDA;
	static Var ALIVIO;
	static Var RECOLHE;
	static Var FOGE;
	static Var CORRE;
	static Var ESCAPA;

	static void preparar();
	static Int estoque(Tex lugar, Var partida);
	static Var pesos(Tex lugar, Bol isca);
	static Flu chance(Tex peixe, Tex lugar, Bol isca);
	static Var sortear(Tex lugar, Bol isca, Var dado);
	static Flu espera(Bol isca, Var dado);
	static Flu janela(Flu forca);
	static Tex brigar(Var linha, Flu forca, Bol corre, Bol puxou, Flu delta);
	static Int postas(Flu kg);
	static Var levar(Var pego, Tex lugar, Var partida);
};

}  // namespace doutor
