// Escrito por ferramentas/gd_para_cpp.py a partir de regras/dupla.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Dupla {
	static Var ELE;
	static Var ELA;
	static Var NOMES;
	static Var LETRAS_DO_NOME;
	static Var DO_CORPO;
	static Var MARCA;
	static Var DESCANSO;

	static void preparar();
	static Var nova(Var quem = ELE, Var nomes = NOMES);
	static Var corpo_novo(Int quem, Bol de_paleto);
	static Var asseio_novo(Int quem);
	static Tex limpar_nome(Tex nome, Int quem);
	static Tex nome_de(Int quem, Var dupla);
	static Tex nome_do_outro(Var dupla);
	static Tex proteger(Tex nome, Tex de_quem_joga);
	static void trocar(Var partida);
	static Var corpo_de_agora(Var partida);
	static void descansar(Var dupla);
	static Var conferir(Var lida);
};

}  // namespace doutor
