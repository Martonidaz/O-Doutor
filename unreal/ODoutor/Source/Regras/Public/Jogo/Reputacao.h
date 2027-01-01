// Escrito por ferramentas/gd_para_cpp.py a partir de regras/reputacao.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Reputacao {
	static Var QUERIDO;
	static Var FALADO;
	static Var POR_PERGUNTA;
	static Var POR_EXAME;
	static Var DEPRESSA;
	static Var DEMORADO;
	static Var CASOS_PARA_JULGAR;

	static void preparar();
	static Tex nome(Int honra, Int fama);
	static Int preco(Int moedas, Int honra, Int fama);
	static Int doentes(Int fama);
	static Int palavra(Int honra);
	static Int minutos(Int perguntas, Int exames);
	static Tex ritmo(Int quantos);
	static Var peso(Tex desfecho, Tex como);
	static Tex mao(Int acertos, Int tratados);
};

}  // namespace doutor
