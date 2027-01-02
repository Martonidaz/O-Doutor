// Escrito por ferramentas/gd_para_cpp.py a partir de regras/feras.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Feras.h"


namespace doutor {

// Como briga cada bicho do mato: quanta vida tem, quanto demora para dar o bote e quando desiste.
// Só números, para dar para testar sem abrir o jogo. Quem corre e morde é vila/bicho.gd.

// "ronda": a quantos metros ele gira em volta do médico. "espera": segundos girando até resolver pular.
// "arma": segundos abaixado antes do pulo, que é o aviso. "bote": metros por segundo no pulo.
// "larga": com esta vida ele desiste e foge. "couro": quantas moedas paga o curtume.
Var Feras::LISTA;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Feras::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	LISTA = Var::dicio({
		{"cobra", Var::dicio({
			{"vida", 2},
			{"ronda", 1.8},
			{"espera", Var::vector2(1.2, 2.2)},
			{"arma", 0.6},
			{"bote", 6.0},
			{"larga", 0},
			{"couro", 3}
		})},
		{"teiu", Var::dicio({
			{"vida", 2},
			{"ronda", 1.8},
			{"espera", Var::vector2(1.0, 2.0)},
			{"arma", 0.45},
			{"bote", 6.0},
			{"larga", 1},
			{"couro", 2}
		})},
		{"caititu", Var::dicio({
			{"vida", 3},
			{"ronda", 3.0},
			{"espera", Var::vector2(1.0, 2.2)},
			{"arma", 0.55},
			{"bote", 8.0},
			{"larga", 1},
			{"couro", 5}
		})},
		{"jacare", Var::dicio({
			{"vida", 7},
			{"ronda", 2.4},
			{"espera", Var::vector2(1.6, 3.0)},
			{"arma", 0.7},
			{"bote", 7.0},
			{"larga", 2},
			{"couro", 12}
		})},
		{"onca", Var::dicio({
			{"vida", 6},
			{"ronda", 3.4},
			{"espera", Var::vector2(1.2, 2.6)},
			{"arma", 0.5},
			{"bote", 9.5},
			{"larga", 1},
			{"couro", 15}
		})},
		{"pintada", Var::dicio({
			{"vida", 9},
			{"ronda", 3.6},
			{"espera", Var::vector2(1.0, 2.2)},
			{"arma", 0.45},
			{"bote", 10.5},
			{"larga", 1},
			{"couro", 30}
		})}
	});
}

// Quem aparece no caminho. A onça-pintada só vem para quem já está na estrada há uma semana.
Tex Feras::quem_vem(Int dia, Bol no_mato, Bol na_agua, Flu sorte) {
	if (na_agua) {
		return "jacare"_t;
	}
	if (dia < 2) {
		return (sorte < 0.4 ? Var("teiu"_t) : Var("caititu"_t));
	}
	Fixo fila = (no_mato ? Var(Var::lista({"caititu"_t, "caititu"_t, "onca"_t, "cobra"_t, "teiu"_t})) : Var(Var::lista({"onca"_t, "onca"_t, "caititu"_t})));
	if (dia >= 7) {
		fila.append("pintada"_t);
	}
	return fila.at(mini_(floori_(sorte * fila.size()), fila.size() - 1));
}

static const Classe::Registro registro_Feras("feras", {
	{"quem_vem", [](const Args& a) -> Var { return Var(Feras::quem_vem(a[0], a[1], a[2], a[3])); }},
}, &Feras::preparar);

}  // namespace doutor
