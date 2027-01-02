// Escrito por ferramentas/gd_para_cpp.py a partir de regras/bichos.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Bichos {
	static Var JEITO;
	static Var GENIO;
	static Var GUARDA;
	static Var AMIGO;
	static Var FOME_INICIAL;
	static Var COM_FOME;
	static Var FRACO;
	static Var MAGOA;
	static Var PRESSA_COM_FOME;
	static Var MANSOS;
	static Var APANHOU;
	static Var NO_MAPA;

	static void preparar();
	static Var jeito(Tex nome, Tex tipo);
	static Var ficha(Var partida, Tex nome);
	static Int amizade(Var partida, Tex nome);
	static Int fome(Var partida, Tex nome);
	static void agradar(Var partida, Tex nome, Tex tipo, Tex como);
	static Tex fazer_carinho(Var partida, Tex nome, Tex tipo);
	static Bol manso(Tex tipo);
	static void maltratar(Var partida, Tex nome, Bol visto);
	static Bol avanca(Var partida, Tex nome, Tex tipo);
	static Bol pode_dar_comida(Var partida, Tex nome, Tex tipo);
	static Bol dar_comida(Var partida, Tex nome, Tex tipo);
	static void passar_a_noite(Var partida, Tex nome, Tex tipo);
	static Flu pressa(Var partida, Tex nome);
	static Tex estado_da_fome(Int quanta);
	static Tex estado_da_amizade(Int quanta);
};

}  // namespace doutor
