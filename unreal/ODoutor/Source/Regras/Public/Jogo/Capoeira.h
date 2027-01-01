// Escrito por ferramentas/gd_para_cpp.py a partir de regras/capoeira.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Capoeira {
	static Var GOLPES;
	static Var PARA_APRENDER;
	static Var PODE_ERRAR;
	static Var CASTIGO;
	static Var CRIME;
	static Var SUSPEITA;
	static Var ESQUIVA_MAIS_BARATA;

	static void preparar();
	static Tex aula(Int certos, Int erros);
	static Tex recusa(Int grau, Int honra, Bol ja_treinou, Int vida);
	static Int suspeita(Int ano);
	static Flu pronto(Int golpe, Flu falta);
};

}  // namespace doutor
