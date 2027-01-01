// Escrito por ferramentas/gd_para_cpp.py a partir de regras/cidades.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Cidades.h"


namespace doutor {

// As cidades do mapa. A fama abre a porteira da próxima, e o mapa cresce para o sul, até o mar.

// "centro" é a distância da primeira vila, em metros. "fama" é quanta fama abre a porteira.
// "paga" multiplica o que o paciente paga: quem mora longe paga melhor.
// "marca" é o que precisa ter acontecido além da fama: na capital só entra quem leva uma carta.
Var Cidades::LISTA;
// Onde ficam as porteiras: uma antes de cada cidade, menos da primeira.
Var Cidades::PORTEIRAS;
Var Cidades::FIM_DO_MATO;
// daqui para o sul é praia
Var Cidades::FIM_DO_MUNDO;
// já dentro do mar
Var Cidades::LARGURA;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Cidades::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	LISTA = Var::lista({
		Var::dicio({
			{"id", "olho_dagua"_t},
			{"nome", "Olho d'Água"_t},
			{"centro", Var::vector3(0, 0, 0)},
			{"fama", 0},
			{"paga", 1.0}
		}),
		Var::dicio({
			{"id", "pedra_branca"_t},
			{"nome", "Pedra Branca"_t},
			{"centro", Var::vector3(0, 0, 130)},
			{"fama", 65},
			{"paga", 1.5}
		}),
		Var::dicio({
			{"id", "serra_dourada"_t},
			{"nome", "Serra Dourada"_t},
			{"centro", Var::vector3(0, 0, 265)},
			{"fama", 85},
			{"paga", 2.0}
		}),
		Var::dicio({
			{"id", "barra_das_almas"_t},
			{"nome", "Barra das Almas"_t},
			{"centro", Var::vector3(0, 0, 395)},
			{"fama", 90},
			{"paga", 2.0}
		}),
		Var::dicio({
			{"id", "fortaleza"_t},
			{"nome", "Fortaleza"_t},
			{"centro", Var::vector3(0, 0, 540)},
			{"fama", 0},
			{"marca", "carta_da_capital"_t},
			{"paga", 2.5}
		})
	});
	PORTEIRAS = Var::lista({42.0, 175.0, 312.0, 440.0});
	FIM_DO_MATO = 592.0;
	FIM_DO_MUNDO = 640.0;
	LARGURA = 58.0;
}

// do meio da rua até a cerca
// A cidade mais perto de quem está nesta altura da estrada.
Int Cidades::onde_estou(Flu z) {
	Fixo melhor = 0;
	for (Var i : cada(LISTA.size())) {
		if (absf_(z - LISTA.at(i).at("centro").at("z")) < absf_(z - LISTA.at(melhor).at("centro").at("z"))) {
			melhor = i;
		}
	}
	return melhor;
}

// Quantas cidades a fama já abriu. Uma cidade aberta nunca mais fecha.
Int Cidades::abertas_com(Int fama, Int antes, Var marcas) {
	Fixo abertas = antes;
	while (abertas < LISTA.size() && fama >= LISTA.at(abertas).at("fama") && (!LISTA.at(abertas).has("marca"_t) || marcas.contem(LISTA.at(abertas).at("marca")))) {
		abertas += 1;
	}
	return abertas;
}

static const Classe::Registro registro_Cidades("cidades", {
	{"onde_estou", [](const Args& a) -> Var { return Var(Cidades::onde_estou(a[0])); }},
	{"abertas_com", [](const Args& a) -> Var { return a.size() <= 2 ? Var(Cidades::abertas_com(a[0], a[1])) : Var(Cidades::abertas_com(a[0], a[1], a[2])); }},
}, &Cidades::preparar);

}  // namespace doutor
