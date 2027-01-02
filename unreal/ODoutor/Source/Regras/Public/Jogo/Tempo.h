// Escrito por ferramentas/gd_para_cpp.py a partir de regras/tempo.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Tempo {
	static Var HORAS;
	static Var TEMPOS;
	static Var HORAS_POR_SEGUNDO;
	static Var COMECO;
	static Var ANOITECE;
	static Var TARDE_DEMAIS;
	static Var AMANHECE;
	static Var CONSULTA;

	static void preparar();
	static Var ceu(Flu hora);
	static Flu hora_do_dia(Int atendidos, Int total);
	static Tex tempo_do_dia(Int dia, Int ano);
	static Bol de_noite(Flu hora);
	static Tex saudar(Tex frase, Flu hora);
};

}  // namespace doutor
