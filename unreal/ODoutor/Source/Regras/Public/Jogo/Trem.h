// Escrito por ferramentas/gd_para_cpp.py a partir de regras/trem.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Trem {
	static Var TRILHO;
	static Var ESTACOES;
	static Var PRECO;
	static Var VELOCIDADE;
	static Var PARADA;

	static void preparar();
	static Bol funciona(Int i, Var partida);
	static Var destinos(Int de, Var partida);
	static Int preco(Int de, Int para);
	static Flu duracao(Int de, Int para);
	static Flu lugar(Flu de, Flu para, Flu t);
	static Bol livre(Var ponto);
};

}  // namespace doutor
