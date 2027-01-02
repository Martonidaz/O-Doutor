// Escrito por ferramentas/gd_para_cpp.py a partir de regras/cantoria.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Cantoria {
	static Var ESPERA;
	static Var PRIMEIRA;

	static void preparar();
	static Bol serve(Var musica, Bol mulher, Tex lida, Tex periodo);
	static Var repertorio(Var musicas, Bol mulher, Tex lida, Tex periodo, Tex ultima = ""_t);
	static Flu abertura(Flu batida);
};

}  // namespace doutor
