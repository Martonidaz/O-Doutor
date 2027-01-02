// Escrito por ferramentas/gd_para_cpp.py a partir de regras/guarda_roupa.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API GuardaRoupa {
	static Var NO_COMECO;
	static Var PECAS;
	static Var SO_DELA;
	static Var SO_DELE;
	static Var CENAS_DO_PALETO;

	static void preparar();
	static Bol ganhou(Var regra, Var partida);
	static Var lugares(Var partida);
	static Var pecas_de(Tex lugar, Var partida);
	static Var no_bau(Tex lugar, Var partida);
	static void usar(Tex lugar, Tex peca, Var partida);
	static void mudar_chapeu(Var partida);
	static Var novas(Var partida);
	static Var no_corpo(Var partida);
	static Var no_corpo_do_outro(Var partida);
	static Var de_rua(Var partida);
	static Var vestido(Var de_quem, Bol ela, Tex nome);
	static Var para_a_cena(Var aparencia, Tex cena);
};

}  // namespace doutor
