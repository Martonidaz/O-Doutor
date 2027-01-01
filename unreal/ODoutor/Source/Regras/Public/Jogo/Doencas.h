// Escrito por ferramentas/gd_para_cpp.py a partir de regras/doencas.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Doencas {
	static Var DOENCAS;
	static Var SINAIS;
	static Var PERGUNTAS;

	static void preparar();
	static Var de_saida(Bol chove = false, Var doencas = DOENCAS);
	static Var sortear(Var dado, Bol chove = false, Var doencas = DOENCAS, Var tabela = SINAIS);
	static Var sinais_de(Tex doenca, Var dado, Var tabela = SINAIS);
	static Var chances(Var respostas, Bol chove = false, Var doencas = DOENCAS, Var tabela = SINAIS, Var riscadas = Var::lista({}));
	static Bol e_grave(Tex doenca);
};

}  // namespace doutor
