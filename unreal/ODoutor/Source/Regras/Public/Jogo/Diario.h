// Escrito por ferramentas/gd_para_cpp.py a partir de registro/diario.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Diario {
	static Var DIARIO_DO_JOGADOR;

	static void preparar();
	static Var criar_evento(Int dia, Tex paciente, Tex acao, Var resultado, Var doenca = Var(), Tex remedio = ""_t);
	static Var gravar(Var evento, Tex caminho);
	static Tex caminho_padrao();
	static Tex caminho_a_partir_de(Tex inicio);
};

}  // namespace doutor
