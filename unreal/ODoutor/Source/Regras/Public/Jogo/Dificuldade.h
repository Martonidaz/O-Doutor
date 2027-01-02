// Escrito por ferramentas/gd_para_cpp.py a partir de regras/dificuldade.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Dificuldade {
	static Var ESTILOS;
	static Var POR_FORCA;
	static Var JEITOS;
	static Var NEUTRA;
	static Var ESTRANHO;
	static Var ESTILOS_DO_HUMOR;
	static Var BOLSOS;
	static Var GENTE;

	static void preparar();
	static Var de(Tex quem);
	static Var de_estranho(Int semente, Tex humor = ""_t);
	static Int sorteio(Int semente, Int qual);
	static Var briga(Var ficha, Flu fraqueza = 0.0);
	static Int vida(Int base, Var ficha, Flu fraqueza = 0.0);
	static Int resiste(Var ficha, Tex jeito);
	static Bol tem_no_bolso(Tex quem, Var partida);
	static Var esvaziar(Var ficha, Var partida);
};

}  // namespace doutor
