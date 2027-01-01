// Escrito por ferramentas/gd_para_cpp.py a partir de regras/festa.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Festa.h"

#include "Jogo/Calendario.h"

namespace doutor {

// Quando há festa junina e o que ela rende. As frases estão em textos/festa.json.

Var Festa::TERREIRO;
// o descampado ao sul da primeira vila
Var Festa::CADA;
// fora de junho, uma festa a cada seis dias, começando no quarto
Var Festa::PRIMEIRA;
// De Santo Antônio (véspera, 12 de junho) a São Pedro (29 de junho), toda noite é noite de festa.
// Fora de junho, a vila paga adiantado a promessa que fez aos santos. Com chuva não há fogueira,
// e nos dias da bexiga ninguém tem o que festejar.
// O santo de cada noite, para o aviso da manhã.
// O que a barraca do beijo rende quando é você quem fica nela: a fama enche a fila.
// As cenas do casamento desta noite, sempre as mesmas para o mesmo dia.
Var Festa::TOMBO;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Festa::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	TERREIRO = Var::vector3(13, 0, 30);
	CADA = 6;
	PRIMEIRA = 4;
	TOMBO = 4;
}

Bol Festa::em_junho(Int data) {
	Fixo hoje = Calendario::partes(data);
	return hoje.at("month") == 6 && hoje.at("day") >= 12 && hoje.at("day") <= 29;
}

Bol Festa::e_noite(Int dia, Int data, Tex tempo, Bol peste) {
	if (tempo == "chuva"_t || peste) {
		return false;
	}
	return em_junho(data) || (dia % CADA) == PRIMEIRA;
}

Tex Festa::santo(Int data) {
	Fixo hoje = Calendario::partes(data);
	if (hoje.at("month") != 6) {
		return "promessa"_t;
	}
	if (Var::lista({12, 13}).contem(hoje.at("day"))) {
		return "antonio"_t;
	}
	if (Var::lista({23, 24}).contem(hoje.at("day"))) {
		return "joao"_t;
	}
	return (Var::lista({28, 29}).contem(hoje.at("day")) ? Var("pedro"_t) : Var("junho"_t));
}

Int Festa::fila_do_beijo(Int fama) {
	return 1 + fama / 12;
}

Var Festa::roteiro(Var textos, Int dia) {
	return textos.at("casamentos").at(dia / CADA % textos.at("casamentos").size());
}

// de vida, a cada queda do pau de sebo
// A chance de chegar ao alto, em 100. Cada queda leva embora um pouco do sebo.
Int Festa::chance_no_pau(Int quedas) {
	return mini_(75, 12 + 9 * quedas);
}

static const Classe::Registro registro_Festa("festa", {
	{"em_junho", [](const Args& a) -> Var { return Var(Festa::em_junho(a[0])); }},
	{"e_noite", [](const Args& a) -> Var { return Var(Festa::e_noite(a[0], a[1], a[2], a[3])); }},
	{"santo", [](const Args& a) -> Var { return Var(Festa::santo(a[0])); }},
	{"fila_do_beijo", [](const Args& a) -> Var { return Var(Festa::fila_do_beijo(a[0])); }},
	{"roteiro", [](const Args& a) -> Var { return Var(Festa::roteiro(a[0], a[1])); }},
	{"chance_no_pau", [](const Args& a) -> Var { return Var(Festa::chance_no_pau(a[0])); }},
}, &Festa::preparar);

}  // namespace doutor
