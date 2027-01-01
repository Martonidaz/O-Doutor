// Escrito por ferramentas/gd_para_cpp.py a partir de regras/convivio.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Convivio {
	static Var PESO_DA_HORA;
	static Var COMECO_DO_SERAO;
	static Var HORA_POR_VISITA;
	static Var FIM_DO_SERAO;
	static Var DEGRAUS;

	static void preparar();
	static Tex periodo(Flu hora);
	static Flu hora_do_serao(Int visitas);
	static Tex nivel(Int intimidade);
	static Bol alcanca(Int intimidade, Tex degrau);
	static Int acolhida(Int intimidade, Int jeito, Int fama, Int honra, Tex quando);
	static Tex reacao(Int soma);
	static Bol ocupado(Tex id, Int dia, Tex quando);
	static Var cenas_para(Var cenas, Tex id, Tex como, Tex quando, Var marcas, Var vividas);
	static Var favor_de(Var favores, Tex id, Int intimidade, Var marcas, Var feitos);
};

}  // namespace doutor
