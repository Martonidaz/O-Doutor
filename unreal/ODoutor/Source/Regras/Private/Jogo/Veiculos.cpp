// Escrito por ferramentas/gd_para_cpp.py a partir de regras/veiculos.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Veiculos.h"


namespace doutor {

// Os veículos que o seleiro vende. Quem desenha é vila/veiculo.gd.

// "rapidez" multiplica o passo do médico na estrada, e "no_mato" fora dela.
// A carroça vende melhor o que você faz (regras/oficio.gd). A charrete dá um ponto de fama por manhã.
Var Veiculos::LISTA;
Var Veiculos::BEIRA;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Veiculos::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	LISTA = Var::dicio({
		{"carroca", Var::dicio({{"preco", 40}, {"rapidez", 1.5}, {"no_mato", 1.2}, {"leva", Var::lista({"carga"_t, "pessoa"_t})}})},
		{"velocipede", Var::dicio({{"preco", 55}, {"rapidez", 2.0}, {"no_mato", 1.0}, {"leva", Var::lista({})}})},
		{"charrete", Var::dicio({{"preco", 90}, {"rapidez", 2.3}, {"no_mato", 1.4}, {"leva", Var::lista({"pessoa"_t})}})}
	});
	BEIRA = 3.0;
}

// metros do meio da rua até acabar a estrada batida
Flu Veiculos::fator(Tex tipo, Flu x) {
	return (absf_(x) <= BEIRA ? Var(LISTA.at(tipo).at("rapidez")) : Var(LISTA.at(tipo).at("no_mato")));
}

Bol Veiculos::comprar(Tex tipo, Int preco, Var partida) {
	if (partida.at("veiculos").contem(tipo) || partida.at("dinheiro") < preco) {
		return false;
	}
	partida["dinheiro"] -= preco;
	partida.at("veiculos").append(tipo);
	return true;
}

static const Classe::Registro registro_Veiculos("veiculos", {
	{"fator", [](const Args& a) -> Var { return Var(Veiculos::fator(a[0], a[1])); }},
	{"comprar", [](const Args& a) -> Var { return Var(Veiculos::comprar(a[0], a[1], a[2])); }},
}, &Veiculos::preparar);

}  // namespace doutor
