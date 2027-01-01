// Escrito por ferramentas/gd_para_cpp.py a partir de regras/politica.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Politica {
	static Var CORONEIS;
	static Var BODE;
	static Var BENTO;
	static Var BLOCOS;
	static Var ANO_DA_LEI;
	static Var COMECO;
	static Var DE_QUEM_GOVERNA;
	static Var PRIMEIRA;
	static Var CAMPANHA;
	static Var PERIODO;
	static Var TEMPERATURA;
	static Var PRECO_DO_VOTO;
	static Var PESQUISA;
	static Var REGISTRO;
	static Var REGISTRO_DO_DOUTOR;
	static Var DEGRAU_DO_CANDIDATO;
	static Var FEITOS_DA_VITORIA;
	static Var NA_PESQUISA;
	static Var NA_URNA;
	static Var RISCO_DA_URNA;
	static Var RISCO_DA_COMPRA;
	static Var TEMAS;
	static Var GOVERNOS;
	static Var PRESENTES;
	static Var ODEIA;
	static Var SUSSURRO;
	static Var BOICOTE;
	static Var DENUNCIA;
	static Var JURI;
	static Var POR_NOITE;
	static Var ESFRIA;
	static Var PROVAS;
	static Var PRESENTE;
	static Var JURADOS;
	static Var PRESSAO;

	static void preparar();
	static Var nova();
	static Bol calada(Var partida);
	static Int dias_ate(Var partida);
	static Tex fase(Var partida);
	static Bol em_campanha(Var partida);
	static Int votos_de(Tex bloco, Var partida);
	static Int total_de_votos(Var partida);
	static Var candidatos(Var partida);
	static void abrir_campanha(Var partida);
	static Var partes(Tex bloco, Var partida);
	static Tex quem_lidera(Tex bloco, Var partida);
	static Tex como_esta(Tex bloco, Var partida);
	static void mudar(Tex bloco, Tex quem, Flu quanto, Var partida);
	static Tex sortear(Var fatias, Flu sorte);
	static Flu palavra(Var partida);
	static Bol apoiar(Tex quem, Var partida);
	static Bol registrar_bode(Var partida);
	static Bol pode_se_candidatar(Var partida);
	static Bol candidatar(Var partida);
	static Int preco_da_turma(Tex bloco, Var partida);
	static Bol pode_pedir(Tex bloco, Var partida);
	static Bol pedir(Tex bloco, Tex como, Var partida);
	static Bol discursar(Tex tema, Var partida);
	static void riscar_mortos(Var partida);
	static void falar_pelos_mortos(Var partida);
	static Var pesquisar(Var partida);
	static Var apurar(Var partida, Tex voto = ""_t, Bol gravida = false, Bol presente = true);
	static void empossar(Tex quem, Var partida);
	static Var muda(Tex chave, Var senao, Var partida);
	static Int preco(Int moedas, Var partida);
	static Int doentes(Var partida);
	static Int imposto(Int valor, Var partida);
	static Int odio(Tex quem, Var partida);
	static Var membros(Var partida);
	static Flu passo(Var partida);
	static Bol reunidos(Var partida);
	static Int chance_de_escutar(Var partida);
	static Bol escutar(Var partida);
	static void denunciar(Var partida);
	static void acabar(Var partida, Tex marca);
	static Bol pedir_paz(Tex quem, Var partida);
	static Bol dar_presente(Tex quem, Var partida);
	static Bol intrigar(Tex quem, Var partida);
	static Int argumento(Tex qual, Bol deu, Var partida);
	static Int argumentar(Tex qual, Var partida);
	static Flu chance_do_jurado(Tex quem, Int argumentos, Var partida);
	static Var julgar(Int argumentos, Var partida);
	static void perder(Var partida);
	static void amanhecer(Var partida);
	static void seguir_a_historia(Var partida);
	static void viver_o_governo(Var partida);
	static void andar_a_eleicao(Var partida);
	static void pedir_dos_outros(Var partida);
	static void andar_o_complo(Var partida);
	static void recado(Tex chave, Var dados, Var partida);
};

}  // namespace doutor
