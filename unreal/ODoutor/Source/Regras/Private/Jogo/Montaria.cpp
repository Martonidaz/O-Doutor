// Escrito por ferramentas/gd_para_cpp.py a partir de regras/montaria.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Montaria.h"

#include "Jogo/Veiculos.h"

namespace doutor {

// Quanto cada animal corre e o que cada um aceita levar. Só contas: quem desenha é vila/cavalo.gd.

// "rapidez" multiplica o passo do médico, que é 3 m/s andando e 6 correndo.
Var Montaria::ANIMAIS;
Var Montaria::PESO;
// a parte da rapidez que se perde
Var Montaria::PESO_NO_JUMENTO;
// ele nasceu para isso
Var Montaria::POR_NIVEL;
Var Montaria::COM_SELA;
Var Montaria::COM_FITA;
// a fita da Comadre Fulozinha
Var Montaria::METROS_POR_PONTO;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Montaria::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	ANIMAIS = Var::dicio({
		{"cavalo", Var::dicio({{"rapidez", 2.1}, {"leva", Var::lista({"pessoa"_t, "carga"_t})}, {"nivel", 1}})},
		{"jumento", Var::dicio({{"rapidez", 1.5}, {"leva", Var::lista({"carga"_t})}, {"nivel", 1}})},
		{"mula", Var::dicio({{"rapidez", 2.9}, {"leva", Var::lista({"pessoa"_t})}, {"nivel", 3}})},
		{"carro_de_boi", Var::dicio({{"rapidez", 1.05}, {"leva", Var::lista({"pessoa"_t, "carga"_t})}, {"nivel", 1}, {"rodas", true}})},
		{"jangada", Var::dicio({{"rapidez", 1.8}, {"leva", Var::lista({"pessoa"_t, "carga"_t})}, {"nivel", 1}, {"rodas", true}})}
	});
	PESO = Var::dicio({{"", 0.0}, {"pessoa", 0.2}, {"carga", 0.35}});
	PESO_NO_JUMENTO = 0.1;
	POR_NIVEL = 0.05;
	COM_SELA = 1.1;
	COM_FITA = 1.2;
	METROS_POR_PONTO = 60.0;
}

// quanto se cavalga para aprender um ponto
// Quem ainda não tem a habilidade na partida monta como quem começa.
Int Montaria::nivel(Var partida) {
	return (partida.at("pontos").has("montaria"_t) ? Var(partida.chama("nivel", {"montaria"_t})) : Var(1));
}

// Quantas vezes o animal é mais rápido que o médico a pé.
Flu Montaria::fator(Tex tipo, Int nivel_dele, Tex leva, Var itens) {
	Flu quanto = ANIMAIS.at(tipo).at("rapidez") * (1.0 + POR_NIVEL * (nivel_dele - 1));
	if (ANIMAIS.at(tipo).get("rodas"_t, false)) {
		return quanto;  // quem carrega o peso é a madeira, não o lombo
	}
	if (itens.contem("fita"_t)) {
		quanto *= COM_FITA;
	}
	if (itens.contem("sela"_t) && tipo == "cavalo"_t) {
		quanto *= COM_SELA;
	}
	Flu peso = (tipo == "jumento"_t && leva == "carga"_t ? Var(PESO_NO_JUMENTO) : Var(PESO.at(leva)));
	if (leva == "carga"_t && itens.contem("alforje"_t)) {
		peso = 0.0;
	}
	// Cada nível tira um quinto do atraso: no nível 5 sobra só um quinto dele.
	return quanto * (1.0 - peso * (1.0 - 0.2 * (nivel_dele - 1)));
}

Bol Montaria::aceita(Tex tipo, Tex leva) {
	return ANIMAIS.get(tipo, Veiculos::LISTA.get(tipo, Var::dicio({{"leva", Var::lista({})}}))).at("leva").contem(leva);
}

static const Classe::Registro registro_Montaria("montaria", {
	{"nivel", [](const Args& a) -> Var { return Var(Montaria::nivel(a[0])); }},
	{"fator", [](const Args& a) -> Var { return Var(Montaria::fator(a[0], a[1], a[2], a[3])); }},
	{"aceita", [](const Args& a) -> Var { return Var(Montaria::aceita(a[0], a[1])); }},
}, &Montaria::preparar);

}  // namespace doutor
