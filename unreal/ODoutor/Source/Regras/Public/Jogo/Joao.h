// Escrito por ferramentas/gd_para_cpp.py a partir de aldeia/joao.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Tela.h"

namespace doutor {

struct REGRAS_API Joao : No {
	static Var ID;
	Var vila;
	Var textos = Var::dicio({});

	Joao();
	Var le(const Var& nome) const override;
	void por(const Var& nome, const Var& valor) override;
	Var chama(const std::string& nome, const Args& a) override;
	bool tem(const std::string& nome) const override;
	bool tem_metodo(const std::string& nome) const override;

	static void preparar();
	void comecar(Var dona);
	Var frases();
	Bol espera_pergunta();
};

}  // namespace doutor
