// Escrito por ferramentas/gd_para_cpp.py a partir de regras/mercado.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Mercado {
	static Var LISTA;
	static Var MEMORIA;
	static Var JANELA;
	static Var PISO;
	static Var TETO;
	static Var ANOS;
	static Var NOTICIAS;
	static Var BLOCO;
	static Var ATRASO;
	static Var CHANCE;
	static Var SOBE_EM;
	static Var ACABA_EM;
	static Var PESA;
	static Var CARO;
	static Var BARATO;

	static void preparar();
	static Flu sorte(Var partida, Int dia, Int sal);
	static Flu oscilacao(Tex qual, Var partida, Int dia);
	static Flu ano_de(Int data);
	static Flu tendencia(Tex qual, Flu ano);
	static Flu fator(Tex qual, Var partida, Int dia);
	static Int preco(Tex qual, Var partida, Int dia);
	static Int media(Tex qual, Var partida);
	static Var noticia_do_bloco(Int bloco, Var partida);
	static Var noticias(Var partida, Int dia);
	static Flu forca(Int ha);
	static Flu abalo(Tex qual, Var partida, Int dia);
	static Tex noticia(Var partida);
	static Flu na_loja(Tex coisa, Flu moedas, Var partida);
	static Var comentario(Var coisas, Var partida);
};

}  // namespace doutor
