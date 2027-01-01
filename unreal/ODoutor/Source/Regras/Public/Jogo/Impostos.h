// Escrito por ferramentas/gd_para_cpp.py a partir de regras/impostos.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Impostos {
	static Var PERIODO;
	static Var PRAZO;
	static Var ALIQUOTA;
	static Var MINIMO;
	static Var DECIMA;
	static Var MULTA;
	static Var JUROS;
	static Var NA_PORTA;
	static Var PENHORA;
	static Var CHANCE_DA_MALHA;
	static Var CASTIGO;
	static Var MAIS_PRAZO;

	static void preparar();
	static Var nova();
	static Int valor_da_conta(Int renda, Bol tem_casa);
	static Int atraso(Var conta, Int dia);
	static Int hoje(Var conta, Int dia);
	static Bol pagar(Int qual, Var partida);
	static Int metade(Var conta);
	static Bol pode_esconder(Int qual, Var partida);
	static Bol esconder(Int qual, Var partida);
	static Bol pode_pedir(Var conta);
	static Bol pedir_prazo(Int qual, Var partida);
	static void amanhecer(Var partida);
	static void recado(Tex chave, Var dados, Var partida);
	static void conferir_livros(Var partida);
	static void penhorar(Var conta, Var partida);
	static Int dias_ate_a_conta(Int dia);
};

}  // namespace doutor
