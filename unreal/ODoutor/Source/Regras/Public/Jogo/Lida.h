// Escrito por ferramentas/gd_para_cpp.py a partir de aldeia/lida.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Tela.h"

namespace doutor {

struct REGRAS_API Lida : No {
	Var vila;
	Var textos = Var::dicio({});
	Fixo na_lida = Var::dicio({});

	Lida();
	Var le(const Var& nome) const override;
	void por(const Var& nome, const Var& valor) override;
	Var chama(const std::string& nome, const Args& a) override;
	bool tem(const std::string& nome) const override;
	bool tem_metodo(const std::string& nome) const override;

	static void preparar();
	void comecar(Var dona);
	void perguntar_da_dor(Tex id);
	Var opcoes_da_prosa(Tex id);
	Tex apelido(Tex id);
};

}  // namespace doutor
