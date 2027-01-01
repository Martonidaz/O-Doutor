// Escrito por ferramentas/gd_para_cpp.py a partir de regras/namoro.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Namoro {
	static Var ADULTO;
	static Var COMECA;
	static Var PARA_PEDIR;
	static Var AO_CASAR;
	static Var NOIVADO;
	static Var ESPERA;
	static Var SAUDADE;
	static Var DE_CASADO;
	static Var RECUSA;
	static Var PESA_A_IDEIA;
	static Var HONRA_QUE_AFASTA;
	static Var VERGONHA;
	static Var DOTE;
	static Var CUIDADO;
	static Var GESTOS;

	static void preparar();
	static Var novo_();
	static Bol decidir(Var p, Bol quer);
	static Bol e_o_par(Var p, Tex id);
	static Bol casado(Var p);
	static Bol livre(Var p, Tex id);
	static Bol pode_cortejar(Var p, Tex id);
	static Bol cortejar(Var p, Tex id);
	static Flu combina(Var p, Tex id);
	static Int quanto_vale(Var p, Tex gesto);
	static Bol pode_o_gesto(Var p, Tex gesto);
	static Bol fazer(Var p, Tex gesto);
	static void mudar(Var p, Int quanto);
	static Int chance_do_pedido(Var p);
	static Bol pode_pedir(Var p);
	static Bol pedir(Var p);
	static Bol e_o_dia(Var p);
	static void casar(Var p);
	static void terminar(Var p, Tex como);
	static void amanhecer(Var p);
};

}  // namespace doutor
