// Escrito por ferramentas/gd_para_cpp.py a partir de regras/folclore.gd. Não edite aqui: mude lá e rode o programa de novo.
#pragma once

#include "Motor/Var.h"

namespace doutor {

struct REGRAS_API Folclore {
	static Var IDS;
	static Var TESOUROS;
	static Var ENCOMENDAS;
	static Var ERVAS_DEMAIS;
	static Var QUINTA;
	static Var SEXTA;
	static Var SOL_BAIXO;
	static Var MES_DA_LUA;
	static Var LUA_NOVA;
	static Var FOLGA_DA_LUA;

	static void preparar();
	static Flu idade_da_lua(Int data);
	static Bol lua_cheia(Int data);
	static Flu luz_da_lua(Int data);
	static Bol lua_clara(Int data);
	static Int dia_da_semana(Int data);
	static Bol noite_de_lobisomem(Int data);
	static Bol aparece(Tex id, Var agora);
	static Flu volume_do_assobio(Flu metros);
	static Var voo(Var de, Var para, Flu parte, Flu altura);
	static Bol viver(Var partida, Tex id, Var resposta);
	static Tex assunto(Tex id, Var marcas);
};

}  // namespace doutor
