// Escrito por ferramentas/gd_para_cpp.py a partir de regras/gado.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Gado {
	static Var CAMINHO;
	static Var PASSO;
	static Var FILA;
	static Var BOIS;
	static Var MANHA;
	static Var MEIO_DO_DIA;
	static Var TARDE;
	static Var NOITE;
	static Var LEITE;
	static Var PRECO_DO_BEZERRO;
	static Var PAGA_DO_TRATO;
	static Var PRECO_DO_TONICO;
	static Var ACASOS;
	static Var SUMIDOUROS;

	static void preparar();
	static Flu comprimento();
	static Var ponto(Flu metros);
	static Var rumo(Flu hora);
	static Tex acaso(Var partida);
	static Var sumidouro(Int dia);
	static void trazer_bezerro(Var partida);
	static Bol pode_tratar(Var partida);
	static Int chance_do_trato(Int animais);
	static void tratar_vaca(Tex como, Var partida);
	static Var amanhecer(Var partida, Flu sorte);
	static void acertar(Bol perdoa, Var partida);
};

}  // namespace doutor
