// Escrito por ferramentas/gd_para_cpp.py a partir de regras/crimes.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Crimes {
	static Var LISTA;
	static Var TODOS;
	static Var DEIXAM_FALTA;
	static Var TESTEMUNHA;
	static Var PRECO;
	static Var ACEITA;
	static Var LEMBRA;
	static Var MAIS_CARO;
	static Var DESCONFIA;
	static Var POR_CARISMA;
	static Var PISTA;
	static Var RENDE_DA_CASA;
	static Var RENDE_DO_BOLSO;
	static Var DIAS_ENTRE_ROUBOS;

	static void preparar();
	static Var custo(Tex crime, Bol visto);
	static Var nomes(Var acusacoes);
	static Tex principal(Var acusacoes);
	static Int preco_do_suborno(Int estrelas, Int recentes);
	static Int chance_de_suborno(Int estrelas, Int recentes, Int carisma);
};

}  // namespace doutor
