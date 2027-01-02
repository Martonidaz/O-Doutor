// Escrito por ferramentas/gd_para_cpp.py a partir de regras/bolsa.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Bolsa {
	static Var SEMESTRE;
	static Var POR_SEMANA;
	static Var JURO_DA_CAIXA;
	static Var RENDE_ATE;
	static Var SEM_AVISO;
	static Var JURO_DA_CONTA;
	static Var CORRIDA;
	static Var CHANCE_DE_QUEBRAR;
	static Var SOBRA;
	static Var COMISSAO;
	static Var LIMITE;

	static void preparar();
	static Var novo_();
	static void devolver(Var partida, Int era_dele, Int total);
	static Int cabe_na_caixa(Var partida);
	static Bol depositar(Int quanto, Var partida);
	static Tex retirar(Int quanto, Var partida);
	static Bol confiar(Int quanto, Var partida);
	static Bol cobrar(Int quanto, Var partida);
	static Int quantos(Tex qual, Var partida);
	static Int para_comprar(Tex qual, Int n, Tex casa, Var partida);
	static Int para_vender(Tex qual, Int n, Tex casa, Var partida);
	static Bol pode_comprar(Tex qual, Int n, Tex casa, Var partida);
	static Bol comprar(Tex qual, Int n, Tex casa, Var partida);
	static Int custo_de(Tex qual, Int n, Var partida);
	static Bol vender(Tex qual, Int n, Tex casa, Var partida);
	static Int guardado(Var partida);
	static void amanhecer(Var partida);
	static void correr_juros(Var cofre);
	static void pagar_juros(Var partida);
	static Bol quebrou(Var partida);
	static void recado(Tex chave, Int valor, Var partida);
};

}  // namespace doutor
