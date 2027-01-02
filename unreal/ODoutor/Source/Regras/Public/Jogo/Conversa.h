// Escrito por ferramentas/gd_para_cpp.py a partir de vila/prosa.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Tela.h"

namespace doutor {

struct REGRAS_API Conversa : No {
	static Var CABEM;
	static Var NA_LISTA;
	Var vila;
	Var textos = Var::dicio({});
	Var gente = Var::dicio({});
	Fixo com = ""_t;
	Var figurante;

	Conversa();
	Var le(const Var& nome) const override;
	void por(const Var& nome, const Var& valor) override;
	Var chama(const std::string& nome, const Args& a) override;
	bool tem(const std::string& nome) const override;
	bool tem_metodo(const std::string& nome) const override;

	static void preparar();
	void comecar(Var dona);
	Var frases(Tex id);
	Tex nome(Tex id);
	Tex apelido(Tex id);
	Tex voz(Tex id);
	Bol e_morador(Tex id);
	Tex como_vai(Tex id);
	Tex quem_gosta();
	Var boneco(Tex id);
	void chegar(Tex id, Var alguem = Var());
	void assunto(Tex id, Var alguem = Var());
	void rodada(Tex id, Tex fala, Var respostas, Bol primeira);
	Tex com_a_chance(Tex id, Var resposta);
	Tex escrever_chance(Tex id, Tex texto, Tex jeito);
	void mostrar(Tex id, Tex fala, Var opcoes, Var calou);
	void responder(Tex id, Var resposta);
	void ignorar(Tex id);
	void deixar(Tex id);
	void seguir(Tex id, Tex fala);
	void tinir(Int antes);
	void solta(Tex id, Tex fala, Var alguem = Var());
	Bol tem_caminho(Tex id);
	Var caminhos(Tex id);
	void perguntar_o_resto();
	void pedir(Tex id, Tex degrau, Var pedido);
	void tentar(Tex id, Tex jeito);
	void de_mal(Tex id);
	void desculpar(Tex id);
};

}  // namespace doutor
