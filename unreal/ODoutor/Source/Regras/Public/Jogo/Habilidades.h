// Escrito por ferramentas/gd_para_cpp.py a partir de regras/habilidades.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Habilidades {
	static Var ARVORE;
	static Var TAMBEM;
	static Var JEITOS;
	static Var CONTAGIO;
	static Var MALEITA_NA_CHUVA;
	static Var AGUA_DO_ACUDE;
	static Var APERTA;
	static Var ENFRAQUECE;

	static void preparar();
	static Var todas();
	static Tex chave(Tex nome);
	static Int chance_de_intimidar(Int intimidacao, Int vigor, Int honra);
	static Int preco_para(Int moedas, Int carisma);
	static Int simpatia(Int quanto, Int carisma);
	static Int sinais_de_vista(Int medicina);
	static Var jeitos_para(Int prescrever);
	static Var efeito_da_receita(Var efeito, Tex desfecho, Tex jeito, Int prescrever);
	static Flu chance_de_adoecer(Flu base, Int saude, Bol fraco);
	static Int dias_de_cama(Int saude);
	static Flu folego_total(Int vigor, Bol fraco);
	static Int dano_sofrido(Int dano, Int vigor);
	static Flu pressa(Int vigor);
	static Int chance_de_carinho(Int animais, Int amizade, Int arisco);
	static Int chance_de_ataque(Int animais, Int amizade, Int bravo);
	static Bol aceita_sela(Int montaria, Int animais, Int exige);
	static Flu distancia_do_medo(Flu metros, Int animais);
};

}  // namespace doutor
