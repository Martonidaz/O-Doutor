// Escrito por ferramentas/gd_para_cpp.py a partir de regras/descoberta.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Descoberta {
	static Var LADO;
	static Var NORTE;
	static Var COLUNAS;
	static Var LINHAS;
	static Var VISTA;

	static void preparar();
	static Var novo_();
	static Int posicao(Int coluna, Int linha);
	static Var meio(Int coluna, Int linha);
	static Bol ver(Var grade, Var ponto, Var raio = VISTA);
	static Bol visto(Var grade, Var ponto);
	static Int por_cento(Var grade);
};

}  // namespace doutor
