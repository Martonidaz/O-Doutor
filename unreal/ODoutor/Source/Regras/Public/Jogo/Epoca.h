// Escrito por ferramentas/gd_para_cpp.py a partir de regras/epoca.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Epoca {
	static Var ACHADOS;
	static Var NA_CALCADA;
	static Var JORNAL;
	static Var FAMA_DO_ALMANAQUE;
	static Var MORSE;
	static Var PALAVRA;
	static Var DESDE_O_FIO;
	static Var PRECO_DO_TELEGRAMA;
	static Var FAMA_DO_TELEGRAMA;

	static void preparar();
	static Var chegaram(Var edicoes, Int data);
	static Tex em_texto(Int data);
	static Tex marca(Tex id);
	static Var achados(Var marcas);
	static Bol ha_fio(Int data);
	static Var toques(Tex letra, Int vez);
};

}  // namespace doutor
