// Escrito por ferramentas/gd_para_cpp.py a partir de aldeia/calado.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Tela.h"

namespace doutor {

struct REGRAS_API Calado : No {
	Var vila;
	Var rixa;

	Calado();
	Var le(const Var& nome) const override;
	void por(const Var& nome, const Var& valor) override;
	Var chama(const std::string& nome, const Args& a) override;
	bool tem(const std::string& nome) const override;
	bool tem_metodo(const std::string& nome) const override;

	static void preparar();
	void comecar(Var dona);
	Var opcao(Var _quem);
	void aproximar(Var _quem);
	void falar(Var _quem);
	void calar(Var _quem);
	void policiar();
	Var caminhos(Tex _id);
	Var opcoes_da_prosa(Tex _id);
	Var opcoes_da_bancada();
	Bol tem_assunto(Tex _quem);
	Bol a_venda(Tex item);
};

}  // namespace doutor
