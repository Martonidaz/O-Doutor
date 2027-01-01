// Escrito por ferramentas/gd_para_cpp.py a partir de regras/missoes.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Missoes {
	static Var COMECO;
	static Var ESTRANHOS_POR_DIA;
	static Var PEDIDOS_POR_DIA;
	static Var CORRENDO;
	static Var RACHA;
	static Var DESCONFIA;
	static Var ESQUECE;
	static Var LONGE_DEMAIS;
	static Var gente;

	static void preparar();
	static Bol pode(Var quando, Var agora);
	static Var retrato(Var partida, Tex periodo, Tex tempo);
	static Bol acabou(Var missoes, Tex id);
	static Bol andando(Var missoes, Tex id);
	static Var gente_de(Tex id);
	static Bol ha_gente(Var partida, Tex id);
	static Bol precisam_de(Var partida, Tex quem);
	static void perder(Var partida, Tex quem);
	static Var ofertas(Var lista, Var agora);
	static Int sorte(Tex nome, Int dia);
	static Int chance_de_mentir(Int convencer, Int intimidade, Int boato);
	static Int chance_de_intimidar(Int honra, Int suspeita);
	static Int chance(Tex jeito, Var partida, Tex quem);
	static Bol pode_escolher(Var partida, Var resposta);
	static void aplicar(Var partida, Var resposta);
	static void ir_para(Var partida, Tex id, Tex passo, Tex como = ""_t);
	static Bol esperou(Var passo, Var estado, Int dia);
	static Var resultado(Var resultados, Int pontos);
	static Flu rachar(Flu rachadura, Flu velocidade, Flu delta);
	static Flu desconfiar(Flu quanto, Bol viu, Flu delta);
};

}  // namespace doutor
