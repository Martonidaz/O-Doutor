// Escrito por ferramentas/gd_para_cpp.py a partir de regras/vida.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Vida {
	static Var ARQUIVO;
	static Var DIAS_POR_QUINZENA;
	static Var QUINZENAS_POR_ANO;
	static Var GRAVIDEZ;
	static Var CHANCE_DE_GRAVIDEZ;
	static Var IDADE_FERTIL;
	static Var VOLTA_DO_PESO;
	static Var BALANCO_DO_PESO;
	static Var NOTA_SE_PESO;
	static Var RISCO_AOS_30;
	static Var SUBIDA_DO_RISCO;
	static Var PUXA;
	static Var ACASO_DO_LACO;
	static Var TETO_DO_LACO;
	static Var BRIGADOS;
	static Var PAZ;
	static Var CHANCE_DE_BRIGA;
	static Var APAIXONADOS;
	static Var CHANCE_DE_NAMORO;
	static Var NOIVADO;
	static Var LUTO;
	static Var CHANCE_DE_PARTIR;
	static Var CASAS_DEMAIS;
	static Var PROMESSA_DE_FICAR;
	static Var DESCANSO_DA_CASA;
	static Var CHANCE_DE_CHEGAR;
	static Var NOTICIAS_POR_MANHA;
	static Var PAGINAS;
	static Var NAO_SAEM;
	static Var SO_SOLTEIROS;
	static Var tudo;
	static Var pacientes;
	static Var primeiras;
	static Var antigos_nomes;

	static void preparar();
	static Var ler();
	static Var ficha(Tex id);
	static Var costume(Tex id, Var lista);
	static Var nova(Var p);
	static Var pessoa(Var quem);
	static Var garantir(Var p);
	static Bol mora(Var p, Tex id);
	static Var moradores(Var p);
	static Int idade(Var p, Tex id);
	static Tex chave(Tex a, Tex b);
	static Int laco(Var p, Tex a, Tex b);
	static void mudar_laco(Var p, Tex a, Tex b, Flu quanto);
	static Flu afinidade_de_ideias(Tex a, Tex b);
	static Bol ocupado(Var p, Tex id);
	static Int posicao_na_fila(Tex id);
	static Var fichas_da_vila(Var p);
	static Bol favor_vale(Var p, Var favor);
	static Bol sao_solteiros(Var p, Tex pedido);
	static Bol livre(Var p, Tex id);
	static Bol em_cena(Var p, Tex id);
	static Bol e_do_doutor(Var p, Tex id);
	static Tex dor(Var p, Tex id);
	static Tex chegada(Var p, Var paciente);
	static Var conversa(Tex a, Tex b);
	static Tex opiniao(Tex id, Tex tema, Flu quanto);
	static Flu risco_por_ano(Int anos);
	static Flu risco_por_quinzena(Int anos);
	static Flu peso_pedido(Var p, Tex id);
	static void amanhecer(Var p);
	static void avisar(Var p, Var novas);
	static void fechar_cenas(Var p);
	static void passar_quinzena(Var p, Bol visivel);
	static void viver_quinzena(Var p, Tex id, Bol visivel);
	static Bol pode_engravidar(Var p, Tex id);
	static void nascer(Var p, Tex id);
	static void andar_lacos(Var p);
	static void brigar(Var p, Bol visivel);
	static Bol pode_ir_a_rua(Tex id);
	static void fazer_as_pazes(Var p, Tex a, Tex b);
	static Bol podem_casar(Var p, Tex a, Tex b);
	static void noivar(Var p, Bol visivel);
	static Bol podem_casar_sem_laco(Var p, Tex a, Tex b);
	static void comecar_namoro(Var p, Tex a, Tex b);
	static void casar(Var p, Tex a, Tex b);
	static Int casa_de(Var p, Tex id);
	static Var casas_do_comeco();
	static void esvaziar(Var p, Tex id);
	static void sair(Var p, Tex id, Tex como, Bol visivel = false);
	static void partir(Var p, Bol visivel);
	static void ficar(Var p, Tex id);
	static void tirar_cena(Var p, Tex id);
	static Var quem_falta_chegar(Var p);
	static void chegar(Var p, Bol visivel);
	static Tex nome(Tex id);
	static Var nomes_do_comeco();
	static void contar(Var p, Tex tipo, Tex id, Tex outro = ""_t, Var mais = Var::dicio({}));
	static Flu altura_de_crianca(Int anos);
	static Flu brancura(Int anos);
	static Var corpo(Var p, Tex id);
};

}  // namespace doutor
