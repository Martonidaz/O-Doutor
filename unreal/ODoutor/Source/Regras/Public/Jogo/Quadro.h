// Escrito por ferramentas/gd_para_cpp.py a partir de regras/quadro.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Quadro {
	static Var QUADROS;
	static Var DOS_SINAIS;
	static Var PALAVRAS;
	static Var SARA;
	static Var LAVRA;

	static void preparar();
	static Var de(Tex doenca, Var sinais, Int fase, Tex quem, Flu quanto = 1.0);
	static Flu vezes(Tex quem, Tex campo);
	static Flu quanto_resta(Int dias, Bol sarou);
	static Var na_vila(Var casos, Var pendente, Var retorno, Int hoje, Tex quem);
	static Var aliviado(Var antes, Tex acao);
};

}  // namespace doutor
