// Escrito por ferramentas/gd_para_cpp.py a partir de regras/caminhos.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Caminhos {
	static Var DOUTOR;
	static Var DEGRAUS;
	static Var POR_NIVEL;
	static Var POR_DEGRAU;
	static Var SAIR_CUSTA;
	static Var LISTA;
	static Var HONRA_DO_SANTO;
	static Var FAMA_DO_CORONEL;

	static void preparar();
	static Var novo_();
	static Int feitos(Var p, Tex qual);
	static Int degrau(Var p, Tex qual = ""_t);
	static Int falta(Var p, Tex qual = ""_t);
	static Var o_que_falta(Var p, Tex qual);
	static Bol ja_mudou_hoje(Var p);
	static Bol pode_escolher(Var p, Tex qual);
	static Bol escolher(Var p, Tex qual);
	static void comecar_em(Var p, Tex qual);
	static Var trabalho(Var p, Tex id);
	static Int chance(Var p, Tex id);
	static Flu media(Var p, Tex id);
	static Bol tem_tempo(Var p);
	static Bol pode_trabalhar(Var p, Tex id);
	static void pagar(Var p, Tex id);
	static void gastar_a_vez(Var p);
	static void fechar_o_consultorio(Var p);
	static Var trabalhar(Var p, Tex id);
	static Tex crime(Var p, Tex id);
	static Var acabar(Var p, Tex id, Bol deu);
	static void sofrer(Var p, Var efeito, Int vezes = 1, Tex de_que = "queixa"_t);
	static Int subir(Var p);
	static void amanhecer(Var p);
};

}  // namespace doutor
