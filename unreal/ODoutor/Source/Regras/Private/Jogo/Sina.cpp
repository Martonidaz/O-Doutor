// Escrito por ferramentas/gd_para_cpp.py a partir de regras/sina.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Sina.h"


namespace doutor {

// Quem jura o doutor de morte, por quê, e quando vem cobrar.
// A regra mais importante: ninguém morre sem aviso. Entre a jura e o matador há sempre um dia inteiro.

Var Sina::COBRANCAS;
// noites com o mesmo inimigo na rua até ele desistir de mandar recado
Var Sina::COM_VENENO;
// quem perdeu alguém para o seu remédio já começa daqui
Var Sina::HONRA_DO_POVO;
// daqui para baixo a vila inteira se junta
Var Sina::PERDAO_DO_POVO;
// e daqui para cima ela desiste
Var Sina::CHANCE_DO_POVO;
// por noite
Var Sina::ODIO;
// a afinidade de quem jurou
Var Sina::PREVINE;
// dias entre a jura e o primeiro matador
Var Sina::DEVOLVER;
// moedas
Var Sina::PROMESSA;
// o que o padre pede para falar pelo doutor
Var Sina::ESPERA;
// segundos de rua até o matador aparecer
Var Sina::ACOMPANHA;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Sina::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	COBRANCAS = 3;
	COM_VENENO = 1;
	HONRA_DO_POVO = -60;
	PERDAO_DO_POVO = -40;
	CHANCE_DO_POVO = 0.3;
	ODIO = -60;
	PREVINE = 1;
	DEVOLVER = 15;
	PROMESSA = 20;
	ESPERA = Var::vector2(20.0, 60.0);
	ACOMPANHA = 45;
}

// de afinidade: quem gosta tanto assim vai ao enterro
// "veneno", "odio", "engano" ou "povo": por que esta pessoa quer o doutor morto.
Tex Sina::motivo(Tex quem, Bol envenenou, Bol odeia) {
	if (quem == "povo"_t) {
		return "povo"_t;
	}
	if (envenenou) {
		return "veneno"_t;
	}
	return (odeia ? Var("odio"_t) : Var("engano"_t));
}

// De todas as juras, a que vence primeiro. "" se ninguém vem hoje.
Tex Sina::quem_vem(Var juras, Int dia) {
	Fixo primeiro = ""_t;
	for (Tex quem : cada(juras)) {
		if (juras.at(quem).at("dia") <= dia && (primeiro == ""_t || juras.at(quem).at("dia") < juras.at(primeiro).at("dia"))) {
			primeiro = quem;
		}
	}
	return primeiro;
}

// O que está escrito na cruz: quem chorou, em ordem de quem gostava mais.
Var Sina::quem_chora(Var intimidade) {
	Var amigos = intimidade.keys().filter(funcao([=](Tex id) -> Var { return intimidade.at(id) >= ACOMPANHA; }));
	amigos.sort_custom(funcao([=](Tex a, Tex b) -> Var { return intimidade.at(a) > intimidade.at(b); }));
	return amigos;
}

static const Classe::Registro registro_Sina("sina", {
	{"motivo", [](const Args& a) -> Var { return Var(Sina::motivo(a[0], a[1], a[2])); }},
	{"quem_vem", [](const Args& a) -> Var { return Var(Sina::quem_vem(a[0], a[1])); }},
	{"quem_chora", [](const Args& a) -> Var { return Var(Sina::quem_chora(a[0])); }},
}, &Sina::preparar);

}  // namespace doutor
