// Escrito por ferramentas/gd_para_cpp.py a partir de regras/xadrez.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Xadrez : Objeto {
	static Var PEAO;
	static Var CAVALO;
	static Var BISPO;
	static Var TORRE;
	static Var DAMA;
	static Var REI;
	static Var FUNDO;
	static Var VALOR;
	static Var MATE;
	static Var RETAS;
	static Var DIAGONAIS;
	static Var EM_L;
	static Var CALMA_DEMAIS;
	Fixo casas = Var::lista_de(0);
	Fixo vez = 1;
	Fixo roques = 15;
	Fixo passagem = -1;
	Fixo calma = 0;
	Fixo vistas = Var::dicio({});
	Fixo limite = 0;

	Xadrez();
	Var le(const Var& nome) const override;
	void por(const Var& nome, const Var& valor) override;
	Var chama(const std::string& nome, const Args& a) override;
	bool tem(const std::string& nome) const override;
	bool tem_metodo(const std::string& nome) const override;

	static void preparar();
	static Var nova();
	static Var de_texto(Tex fen);
	Var copia();
	Int assinatura();
	Var lances();
	Var lances_de(Int casa);
	Var movimentos(Bol so_capturas = false);
	void andar(Int casa, Var direcoes, Int alcance, Var lista, Bol so_capturas);
	void do_peao(Int casa, Var lista, Bol so_capturas);
	void avancar(Int de, Int para, Var lista);
	void rocar(Int casa, Var lista);
	Bol atacada(Int casa, Int quem);
	Int em(Int x, Int y);
	Int onde_esta_o_rei(Int cor);
	Bol em_xeque();
	void mover(Var lance);
	void jogar(Var lance);
	Tex fim();
	Bol faltam_pecas();
	Int avaliar();
	Var pensar(Int fundo, Flu descuido, Var dado, Int prazo = 2500);
	Int procurar(Int fundo, Int alfa, Int beta);
	Int acalmar(Int alfa, Int beta, Int fundo);
	void ordenar(Var lista);
	static Tex nome_da_casa(Int casa);
};

}  // namespace doutor
