// Escrito por ferramentas/gd_para_cpp.py a partir de regras/domino.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Domino : Objeto {
	static Var NA_MAO;
	Var monte = Var::lista({});
	Var maos = Var::lista({Var::lista({}), Var::lista({})});
	Var mesa = Var::lista({});
	Fixo vez = 0;
	Fixo passes = 0;

	Domino();
	Var le(const Var& nome) const override;
	void por(const Var& nome, const Var& valor) override;
	Var chama(const std::string& nome, const Args& a) override;
	bool tem(const std::string& nome) const override;
	bool tem_metodo(const std::string& nome) const override;

	static void preparar();
	static Var todas();
	static Var nova(Var dado);
	Var pontas();
	Var lados(Var pedra);
	Bol pode_jogar(Int quem);
	void jogar(Var pedra, Int lado);
	void comprar();
	void passar();
	Int soma(Int quem);
	Bol acabou();
	Int resultado();
	Var escolher(Flu descuido, Var dado);
};

}  // namespace doutor
