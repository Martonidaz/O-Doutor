// Escrito por ferramentas/gd_para_cpp.py a partir de vila/caderno.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Tela.h"

namespace doutor {

struct REGRAS_API Caderno : No {
	Var vila;
	Var textos = Var::dicio({});
	Var escolhidos = Var::lista({});
	Fixo sugestao = 0;

	Caderno();
	Var le(const Var& nome) const override;
	void por(const Var& nome, const Var& valor) override;
	Var chama(const std::string& nome, const Args& a) override;
	bool tem(const std::string& nome) const override;
	bool tem_metodo(const std::string& nome) const override;

	static void preparar();
	void comecar(Var dona);
	Var opcoes_da_bancada();
	void criar(Int foco = 0);
	void dar_nome();
	void guardar();
	void preparar(Var receita);
	void abrir();
	void ver(Var receita, Bol certeza = false);
	void riscar(Var receita);
	Tex efeito_conhecido(Var receita);
	Bol desconhece(Tex id);
	Tex nome_do(Tex id);
	Tex dica_do(Tex id);
	Tex lista(Var ids);
	static Tex quantos(Int n, Tex coisa);
	static Tex gasto(Int moedas, Int ervas);
	static Tex com_nome(Tex frase, Var receita);
};

}  // namespace doutor
