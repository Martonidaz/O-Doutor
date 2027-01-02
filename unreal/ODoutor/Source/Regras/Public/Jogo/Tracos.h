// Escrito por ferramentas/gd_para_cpp.py a partir de vila/tracos.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Tracos {
	static Var ARQUIVO;
	static Var ROSTO;
	static Var CORPO;
	static Var ANDAR;
	static Var MARCAS;
	static Var REPOUSOS;
	static Var CACOETES;
	static Var LUTAS;
	static Var fixos;
	static Var prontos;

	static void preparar();
	static Var ler();
	static Var de_nome(Tex nome, Var ficha);
	static Var sortear(Var semente, Var ficha, Var fixo = Var::dicio({}));
	static Var sortear_marcas(Var dado, Bol velho, Bol dela);
	static Tex escolher(Var dado, Var lista, Var menos);
};

}  // namespace doutor
