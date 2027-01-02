// Escrito por ferramentas/gd_para_cpp.py a partir de regras/cativeiro.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Cativeiro {
	static Var GENTE;
	static Var CAMINHOS;
	static Var PROVAS;
	static Var PEDE_A_MAIS;
	static Var PARADOS;
	static Var PETICAO;
	static Var DIAS_DO_JUIZ;
	static Var DIAS_DA_ACAO;
	static Var DIAS_ENTRE_PEDIDOS;
	static Var PRIMEIRO_CASTIGO;
	static Var DIAS_ENTRE_CASTIGOS;
	static Var BASTA;
	static Var SUSPENSO;
	static Var SUSPEITA_DA_FUGA;
	static Var ABOLICAO;
	static Var GREVE;
	static Var PRAIA;
	static Var PAGA;
	static Var LEMBRANCAS;

	static void preparar();
	static Var novo_();
	static Bol cativo(Var p, Tex id);
	static Tex conta_de(Tex id);
	static Var junto_de(Tex id);
	static Bol aceita(Tex id, Tex caminho);
	static Int peculio(Var p, Tex id);
	static Int preco(Var p, Tex id);
	static Int falta(Var p, Tex id);
	static Var laudos(Int valor, Flu sorte);
	static Int mediana(Var numeros);
	static Bol pode_completar(Var p, Tex id);
	static Bol completar(Var p, Tex id);
	static Int dias_do_papel(Var p, Tex id);
	static Bol pode_ir_ao_juiz(Var p, Tex id);
	static Bol ir_ao_juiz(Var p, Tex id);
	static Int chance_da_conversa(Var p, Tex id);
	static Int dias_para_pedir(Var p, Tex id);
	static Bol conversar(Var p, Tex id);
	static Bol pode_fugir(Var p, Tex id);
	static void fugir(Var p, Tex id);
	static Int chance_da_acao(Int provas);
	static Int chance_com_recurso(Int provas);
	static Bol pode_abrir_acao(Var p);
	static Bol abrir_acao(Var p);
	static Bol falta_prova(Var p, Tex qual);
	static void provar(Var p, Tex qual);
	static void libertar(Var p, Tex id, Tex como);
	static Bol pode_ser_castigado(Var p, Tex id);
	static void marcar_castigo(Var p);
	static Int chance_do_povo(Var p);
	static Int chance_de_tomar(Var p);
	static Int chance_de_impedir(Var p, Tex jeito);
	static Bol impedir(Var p, Tex jeito);
	static void parar(Var p);
	static void aconteceu(Var p, Bol virou = false);
	static void tratar(Var p, Tex id);
	static void queixar(Var p);
	static Int vividas(Var p, Tex qual);
	static Tex proxima_lembranca(Var p, Tex qual);
	static Int revoltas(Var p);
	static Bol tempo_da_greve(Var p);
	static Bol praia_pronta(Var p);
	static void amanhecer(Var p);
	static void aconteceu_ontem(Var p);
	static void julgar(Var p);
	static void chegar_a_lei(Var p);
};

}  // namespace doutor
