// Escrito por ferramentas/gd_para_cpp.py a partir de regras/passatempos.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Passatempos {
	static Var LISTA;
	static Var G;
	static Var EMPURRAO;
	static Var PESO_DO_RIVAL;
	static Var ARRANCO;
	static Var ENTRE_ARRANCOS;
	static Var DURA_O_ARRANCO;
	static Var ATRITO;
	static Var PINO;
	static Var FORCA_MAXIMA;
	static Var NO_PINO;
	static Var DISCOS;
	static Var ESPALHA;
	static Var PELOTA;
	static Var PELOTAS;
	static Var CABACAS;
	static Var BATIDA;
	static Var COMPASSOS;
	static Var NA_HORA;
	static Var QUASE;
	static Var PASSOS;
	static Var PERGUNTAS;
	static Var LARGADA;
	static Var ENTRE_ARGOLAS;
	static Var LADOS;
	static Var TOLERA;
	static Var TEMPO_DA_CORRIDA;
	static Var GALOPE;

	static void preparar();
	static Int acertos(Int tentativas, Flu descuido, Var dado);
	static Int quem_ganhou(Flu meus, Flu dele);
	static Flu empurrao(Flu ponteiro, Int vigor);
	static Bol no_arranco(Flu tempo);
	static Flu forca_do_rival(Flu tempo, Flu descuido);
	static Flu corrida_do_disco(Flu velocidade);
	static Flu velocidade_para(Flu distancia);
	static Var onde_para(Flu angulo, Flu velocidade);
	static Var disco_do_rival(Flu descuido, Var dado);
	static Var pontos_da_malha(Var meus, Var dele);
	static Flu tempo_de_voo(Flu metros);
	static Flu queda(Flu metros);
	static Var cabaca(Int i, Flu tempo);
	static Int acertou(Var mira, Flu tempo, Var quebradas, Flu altura = 1.5);
	static Var toada(Var dado, Bol dificil = false);
	static Flu valor_da_batida(Flu erro);
	static Var sortear(Int quantas, Var ja_foram, Var dado);
	static Var argola(Int i);
	static Flu fim_da_pista();
	static Bol pegou_argola(Int i, Var antes, Var agora, Flu metros_por_segundo);
	static Bol ocupa(Var ponto);
};

}  // namespace doutor
