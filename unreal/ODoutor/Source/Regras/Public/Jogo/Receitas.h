// Escrito por ferramentas/gd_para_cpp.py a partir de regras/receitas.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Receitas {
	static Var NO_CADERNO;
	static Var ALEM_DA_BASE;
	static Var TAMANHO_DO_NOME;
	static Var FORCA;
	static Var PRECO_BASE;
	static Var VENENO;
	static Var INGREDIENTES;

	static void preparar();
	static Var nova(Tex nome, Var ingredientes);
	static Bol vale(Var ingredientes);
	static Bol e_base(Tex id);
	static Var mexer(Var ingredientes, Tex id);
	static Var custo(Var ingredientes);
	static Tex efeito(Var ingredientes);
	static Int preco(Var ingredientes);
	static Tex acertar_nome(Tex nome, Var usados);
};

}  // namespace doutor
