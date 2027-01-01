// Escrito por ferramentas/gd_para_cpp.py a partir de regras/borboleta.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Borboleta {
	static Var ARQUIVO;
	static Var LEMBRA;
	static Var NA_TEIA;
	static Var CHANCE_DE_ACASO;
	static Var DESCANSO;
	static Var SO_CHAMUSCOU;
	static Var PERDEU_TUDO;
	static Var ADIA;
	static Var CASAS;
	static Var CASA_DO_BENTO;
	static Var DIAS;
	static Var POR_AJUDA;
	static Var POR_MOEDAS;
	static Var DOACAO;
	static Var DESFECHOS;
	static Var CUSTO_DA_PEDRA;
	static Var tudo;
	static Var nomes;
	static Var casas;

	static void preparar();
	static Var textos();
	static void anotar(Var p, Tex o_que, Tex quem = ""_t, Tex nome = ""_t);
	static Int aconteceu(Var p, Tex o_que, Tex quem = ""_t, Int dias = 9999);
	static Bol serve(Var p, Var onda, Tex quem);
	static Tex chave_da_onda(Var onda, Tex quem);
	static Var onda_de(Tex id);
	static void passar_a_noite(Var p, Var de_ontem = Var::lista({}));
	static void quebrar_onda(Var p, Var chegou);
	static Bol perdeu_a_vez(Var p, Var onda, Tex quem);
	static Bol mexer_no_casamento(Var p, Var onda, Var chegou);
	static void ligar(Var p, Int de, Tex causa, Tex efeito);
	static void aplicar(Var p, Var efeito, Tex quem = ""_t);
	static Var ler(Tex arquivo);
	static void conhecer();
	static Tex nome_de(Tex id);
	static Tex lugar_de(Tex id, Var p = Var());
	static Tex dono_da(Var p, Int qual);
	static Tex tipo_de(Tex lugar);
	static Var nova_obra(Var p, Tex lugar, Tex causa, Tex quem, Flu dano);
	static Bol danificar(Var p, Tex lugar, Tex causa, Flu dano, Tex quem = ""_t);
	static Flu chance_de_recomecar(Var p, Tex quem);
	static Flu ritmo(Var p, Var obra);
	static Int dias_que_faltam(Var p, Var obra);
	static void trabalhar(Var p);
	static void recomecar(Var p, Tex lugar);
	static Tex nome_da_obra(Tex lugar, Var obra);
	static void ajudar(Var p, Tex lugar, Bol com_moedas);
	static Tex resposta_da_casa(Var quem, Tex periodo, Flu sorte);
	static void pagar_pela_pedra(Var p, Tex id, Tex resposta, Bol quebrou_janela);
	static Var possiveis(Var p);
	static void sortear(Var p);
	static void comecar_acaso(Var p, Tex id);
	static Var acaso(Tex id);
	static Int casa_ao_acaso(Var p);
	static void responder(Var p, Var resposta);
};

}  // namespace doutor
