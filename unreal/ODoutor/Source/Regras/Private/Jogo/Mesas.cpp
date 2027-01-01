// Escrito por ferramentas/gd_para_cpp.py a partir de regras/mesas.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Mesas.h"


namespace doutor {

// As mesas de jogo: quem espera em cada uma, quanto sabe jogar e quanto dinheiro põe na mesa.
// As frases estão em textos/jogos.json, e as telas, em telas/.

// "descuido" é a chance de o rival jogar sem pensar, de 0 a 1. "fundo" é quantos lances ele vê no xadrez.
// "apostas" são as moedas que ele aceita pôr na mesa. "giro" é para onde ele olha, como nas lojas.
Var Mesas::LISTA;
Var Mesas::A_DINHEIRO;
// partidas valendo dinheiro em cada mesa, por dia
Var Mesas::APRENDE;
// quanto o rival fica mais atento a cada vitória sua
Var Mesas::APANHADO;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Mesas::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	LISTA = Var::dicio({
		{"praca", Var::dicio({
			{"jogo", "xadrez"_t},
			{"cidade", 0},
			{"onde", Var::vector3(6.5, 0, -23.5)},
			{"giro", -1.0},
			{"descuido", 0.3},
			{"fundo", 2},
			{"apostas", Var::lista({2, 5})}
		})},
		{"bodega", Var::dicio({
			{"jogo", "bisca"_t},
			{"cidade", 0},
			{"onde", Var::vector3(5.2, 0, 24)},
			{"giro", -1.0},
			{"descuido", 0.3},
			{"apostas", Var::lista({2, 5, 10})}
		})},
		{"feira", Var::dicio({
			{"jogo", "domino"_t},
			{"cidade", 0},
			{"onde", Var::vector3(42, 0, 31)},
			{"giro", 1.0},
			{"descuido", 0.3},
			{"apostas", Var::lista({2, 5})}
		})},
		{"pedra_branca", Var::dicio({
			{"jogo", "bisca"_t},
			{"cidade", 1},
			{"onde", Var::vector3(5.4, 0, 151)},
			{"giro", -1.0},
			{"descuido", 0.08},
			{"apostas", Var::lista({5, 10, 20})}
		})},
		{"serra_dourada", Var::dicio({
			{"jogo", "xadrez"_t},
			{"cidade", 2},
			{"onde", Var::vector3(5.4, 0, 286)},
			{"giro", -1.0},
			{"descuido", 0.05},
			{"fundo", 3},
			{"apostas", Var::lista({10, 20})}
		})}
	});
	A_DINHEIRO = 2;
	APRENDE = 0.03;
	APANHADO = 25;
}

// em cada 100 vezes que se usa o baralho marcado, alguém percebe
Bol Mesas::aposta_hoje(Tex mesa, Var partida) {
	return partida.at("feito_hoje").count("aposta_"_t + mesa) < A_DINHEIRO;
}

Var Mesas::historico(Tex mesa, Var partida) {
	return partida.at("jogos").get(mesa, Var::dicio({{"ganhas", 0}, {"perdidas", 0}}));
}

// Quem perde presta mais atenção na próxima. Nunca chega a zero: todo mundo se distrai.
Flu Mesas::descuido(Tex mesa, Var partida) {
	return maxf_(0.03, LISTA.at(mesa).at("descuido") - APRENDE * historico(mesa, partida).at("ganhas"));
}

// Fecha a conta da mesa. "resultado" é 1, 0 ou -1. Devolve o que aconteceu: "apanhado", "ganhou", "perdeu" ou "empatou".
Tex Mesas::fechar_a_conta(Tex mesa, Int resultado, Int aposta, Bol marcado, Var partida) {
	if (aposta > 0) {
		partida.at("feito_hoje").append("aposta_"_t + mesa);
	}
	if (marcado) {
		if (partida.at("dado").chama("randi_range", {1, 100}) <= APANHADO) {
			partida.chama("aplicar", {Var::dicio({{"dinheiro", -aposta}, {"honra", -6}, {"fama", -4}})});
			partida.chama("levantar_suspeita", {10});
			partida.at("itens").erase("baralho_marcado"_t);  // o rival rasga
			return "apanhado"_t;
		}
		partida.chama("aplicar", {Var::dicio({{"dinheiro", 0}, {"honra", -2}, {"fama", 0}})});
	}
	Fixo conta = historico(mesa, partida).duplicate();
	conta["ganhas"] += Int(resultado > 0);
	conta["perdidas"] += Int(resultado < 0);
	partida.at("jogos")[mesa] = conta;
	// A primeira vitória do dia em cada mesa corre a vila.
	Fixo chave = "venceu_"_t + mesa;
	Bol novidade = resultado > 0 && !partida.at("feito_hoje").contem(chave);
	if (novidade) {
		partida.at("feito_hoje").append(chave);
	}
	partida.chama("aplicar", {Var::dicio({{"dinheiro", aposta * resultado}, {"honra", 0}, {"fama", Int(novidade)}})});
	return Var::dicio({{1, "ganhou"_t}, {-1, "perdeu"_t}, {0, "empatou"_t}}).at(resultado);
}

Bol Mesas::livre(Var ponto) {
	return LISTA.values().all(funcao([=](Var mesa) -> Var { return ponto.distance_to(mesa.at("onde")) > 3.0; }));
}

static const Classe::Registro registro_Mesas("mesas", {
	{"aposta_hoje", [](const Args& a) -> Var { return Var(Mesas::aposta_hoje(a[0], a[1])); }},
	{"historico", [](const Args& a) -> Var { return Var(Mesas::historico(a[0], a[1])); }},
	{"descuido", [](const Args& a) -> Var { return Var(Mesas::descuido(a[0], a[1])); }},
	{"fechar_a_conta", [](const Args& a) -> Var { return Var(Mesas::fechar_a_conta(a[0], a[1], a[2], a[3], a[4])); }},
	{"livre", [](const Args& a) -> Var { return Var(Mesas::livre(a[0])); }},
}, &Mesas::preparar);

}  // namespace doutor
