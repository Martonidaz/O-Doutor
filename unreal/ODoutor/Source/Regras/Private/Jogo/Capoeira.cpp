// Escrito por ferramentas/gd_para_cpp.py a partir de regras/capoeira.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Capoeira.h"


namespace doutor {

// A capoeira: os golpes, o que cada um faz e quando a aula valeu.
// Só números, para dar para testar sem abrir o jogo. Quem ensina é vila/roda.gd.

// Um golpe por lição, nesta ordem. Os campos são os mesmos de regras/briga.gd, e mais três:
// "descanso" são os segundos até poder repetir, "volta" acerta quem estiver em roda, e "tonteia" tira o outro da luta por um instante.
Var Capoeira::GOLPES;
Var Capoeira::PARA_APRENDER;
// respostas certas
Var Capoeira::PODE_ERRAR;
Var Capoeira::CASTIGO;
// com honra menor que esta, o mestre não ensina
Var Capoeira::CRIME;
// o Código Penal deste ano pôs a capoeira de rua na lei: artigo 402
Var Capoeira::SUSPEITA;
// o que a polícia pensa de quem joga na rua depois disso
Var Capoeira::ESQUIVA_MAIS_BARATA;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Capoeira::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	GOLPES = Var::lista({
		Var::dicio({
			{"id", "rasteira"_t},
			{"nome", "Rasteira"_t},
			{"gesto", "rasteira"_t},
			{"dano", 1},
			{"folego", 14},
			{"empurra", 1.5},
			{"alcance", 1.9},
			{"descanso", 4.0},
			{"preparo", 0.16},
			{"tonteia", 1.8}
		}),
		Var::dicio({
			{"id", "meia_lua"_t},
			{"nome", "Meia-lua"_t},
			{"gesto", "meia_lua"_t},
			{"dano", 2},
			{"folego", 20},
			{"empurra", 4.0},
			{"alcance", 2.3},
			{"descanso", 7.0},
			{"preparo", 0.2},
			{"volta", true}
		}),
		Var::dicio({
			{"id", "martelo"_t},
			{"nome", "Martelo"_t},
			{"gesto", "martelo"_t},
			{"dano", 3},
			{"folego", 24},
			{"empurra", 7.0},
			{"alcance", 1.8},
			{"descanso", 9.0},
			{"preparo", 0.24}
		})
	});
	PARA_APRENDER = 3;
	PODE_ERRAR = 3;
	CASTIGO = -20;
	CRIME = 1890;
	SUSPEITA = 8;
	ESQUIVA_MAIS_BARATA = 0.5;
}

// quem ginga gasta metade do fôlego para sair do caminho
// "seguir", "aprendeu" ou "amanha".
Tex Capoeira::aula(Int certos, Int erros) {
	if (certos >= PARA_APRENDER) {
		return "aprendeu"_t;
	}
	return (erros >= PODE_ERRAR ? Var("amanha"_t) : Var("seguir"_t));
}

// Por que o mestre não ensina agora, ou "" se ensina.
Tex Capoeira::recusa(Int grau, Int honra, Bol ja_treinou, Int vida) {
	if (honra < CASTIGO) {
		return "honra"_t;
	}
	if (ja_treinou) {
		return "amanha"_t;
	}
	if (vida < 20) {
		return "vida"_t;
	}
	return (grau >= GOLPES.size() ? Var("sabe_tudo"_t) : Var(""_t));
}

Int Capoeira::suspeita(Int ano) {
	return (ano >= CRIME ? Var(SUSPEITA) : Var(0));
}

// Quanto do descanso já passou, de 0 a 1: é o que a barrinha do golpe mostra.
Flu Capoeira::pronto(Int golpe, Flu falta) {
	return 1.0 - clampf_(falta / Flu(GOLPES.at(golpe).at("descanso")), 0.0, 1.0);
}

static const Classe::Registro registro_Capoeira("capoeira", {
	{"aula", [](const Args& a) -> Var { return Var(Capoeira::aula(a[0], a[1])); }},
	{"recusa", [](const Args& a) -> Var { return Var(Capoeira::recusa(a[0], a[1], a[2], a[3])); }},
	{"suspeita", [](const Args& a) -> Var { return Var(Capoeira::suspeita(a[0])); }},
	{"pronto", [](const Args& a) -> Var { return Var(Capoeira::pronto(a[0], a[1])); }},
}, &Capoeira::preparar);

}  // namespace doutor
