// Escrito por ferramentas/gd_para_cpp.py a partir de regras/fogo.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Fogo {
	static Var ARQUIVO;
	static Var PERCEBE;
	static Var COM_CACHACA;
	static Var PASSAGEM;
	static Var ROUPA_PEGA;
	static Var VIZINHO_ENTRA;
	static Var MORRE;
	static Var RESPIRA;
	static Var FUMACA_TIRA;
	static Var CHAMA_TIRA;
	static Var ENCOSTA;
	static Var ESQUENTA;
	static Var ESFRIA;
	static Var ROLAR;
	static Var PESO;
	static Var TELHADO;
	static Var LEMBRAM;
	static Var QUEM_VE;
	static Var tudo;

	static void preparar();
	static Var ler();
	static Flu demora(Tex periodo, Flu sorte, Bol bebe = false);
	static Flu media(Tex periodo, Bol bebe = false);
	static Flu chance_de_ficar(Tex periodo, Flu segundos, Bol bebe = false);
	static Bol da_historia(Var p, Tex id);
	static Var pesos(Var enfeites, Bol bebe, Tex periodo, Tex tempo);
	static Tex causa(Var chances, Flu sorte);
	static Var anotar(Var p, Tex lugar, Tex porque, Var gente);
	static Var de_quem(Var p, Tex id);
	static void esquecer_os_velhos(Var p);
	static void fechar(Var p, Tex lugar, Flu dano);
	static Tex nome_do_lugar(Var p, Tex lugar, Var ele);
	static void matar(Var p, Tex lugar, Tex id);
	static Var loja(Tex id);
	static Bol herdou(Var p, Tex id);
	static Tex nome_de(Var p, Tex id);
	static Tex jeito(Tex id);
	static Tex costume(Tex id, Var lista);
	static Tex fase(Var p, Tex id, Var ele);
	static Var depoimento(Var p, Tex id);
	static Flu respirar(Flu ar, Flu forca, Flu delta);
	static Flu distancia_da_parede(Var ponto, Var tamanho);
	static void acusar(Var p, Tex lugar);
	static void confessar(Var p, Tex id);
	static void consolar(Var p, Tex id);
	static void salvou(Var p, Tex lugar, Tex id);
};

}  // namespace doutor
