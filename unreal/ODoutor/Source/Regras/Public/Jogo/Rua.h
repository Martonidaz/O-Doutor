// Escrito por ferramentas/gd_para_cpp.py a partir de aldeia/rua.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Tela.h"

namespace doutor {

struct REGRAS_API Rua : No {
	static Var LONGE;
	static Var PASSEIAM;
	static Var DE_NOITE;
	Var bichos = Var::lista({});
	Var gente = Var::lista({});
	Fixo dado = novo<Dado>();
	Fixo antes = Vector3::INF_;
	Fixo calado = 6.0;

	Rua();
	Var le(const Var& nome) const override;
	void por(const Var& nome, const Var& valor) override;
	Var chama(const std::string& nome, const Args& a) override;
	bool tem(const std::string& nome) const override;
	bool tem_metodo(const std::string& nome) const override;

	static void preparar();
	void comecar(Var lugares);
	void passar(Flu segundos, Var doutor, Flu hora);
	Var na_rua(Flu hora);
	Var quem_comenta(Flu segundos, Var doutor, Flu hora);
	Var mais_perto(Var doutor);
	void ficou_em(Tex nome, Var ponto, Var parede);
};

}  // namespace doutor
