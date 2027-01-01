// Escrito por ferramentas/gd_para_cpp.py a partir de regras/bisca.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Bisca : Objeto {
	static Var NAIPES;
	static Var FIGURAS;
	static Var PONTOS;
	static Var NA_MAO;
	static Var TOTAL;
	Var monte = Var::lista({});
	Var maos = Var::lista({Var::lista({}), Var::lista({})});
	Int trunfo;
	Var mesa = Var::lista({});
	Fixo vez = 0;
	Var pontos = Var::lista({0, 0});

	Bisca();
	Var le(const Var& nome) const override;
	void por(const Var& nome, const Var& valor) override;
	Var chama(const std::string& nome, const Args& a) override;
	bool tem(const std::string& nome) const override;
	bool tem_metodo(const std::string& nome) const override;

	static void preparar();
	static Var nova(Var dado, Int comeca = 0);
	static Int naipe(Int carta);
	static Int forca(Int carta);
	static Int vale(Int carta);
	static Bol ganha(Int segunda, Int primeira, Int do_trunfo);
	void jogar(Int carta);
	Bol mesa_cheia();
	Int recolher();
	Bol acabou();
	Int resultado();
	Int escolher(Flu descuido, Var dado);
	static Tex nome(Int carta);
};

}  // namespace doutor
