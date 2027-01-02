// Escrito por ferramentas/gd_para_cpp.py a partir de regras/casos.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Casos {
	static Var TIPOS;
	static Var CUSTOS;
	static Var REMEDIOS_DA_MALETA;
	static Var EXAMES_DA_MALETA;
	static Var PASSOS_DA_MALETA;
	static Var CRUEIS;
	static Var PASSOS_POSSIVEIS;
	static Var COSTURA_SUJA;
	static Var FASE_FINAL;
	static Var BICHOS;
	static Var NAO_MORREM;

	static void preparar();
	static Var ficha_da(Tex doenca);
	static Tex remedio_de(Tex doenca);
	static Tex nome_de(Tex doenca);
	static Bol grave(Tex doenca);
	static Tex sortear_por_peso(Var pesos, Flu sorte);
	static Var pesos_dos_tipos(Int dia, Tex anterior = ""_t);
	static Var pesos_das_feridas(Int medicina);
	static Int chance_da_ferida(Tex ferida, Var passos, Int medicina, Var itens, Bol maca, Int fase = 0);
	static Int chance_de_salvar(Int fase, Int prescrever);
	static Int chance_da_estrada(Int fase);
	static Tex depois(Var caso, Flu sorte);
	static Tex lembranca(Var ultimo);
	static Flu paga(Tex lembra);
	static Flu chance_de_pechincha(Tex lembra, Int amizade);
};

}  // namespace doutor
