// Escrito por ferramentas/gd_para_cpp.py a partir de regras/segredo.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Segredo.h"

#include "Jogo/Missoes.h"

namespace doutor {

// O segredo do Bento: quem sabe, o que cada um faz com ele, como um boato corre e quanto o rival cresce.
// Roda uma vez por noite, no fim de Partida.dormir().

// O que a pessoa já é, antes de conhecer o doutor. Entra na soma da postura.
Var Segredo::INDOLE;
// Quem descobre sozinho, e a marca da história em que isso acontece.
Var Segredo::DESCOBRE;
Var Segredo::CONTAGIO;
// cada cem pessoas que ouviram contam a mais quarenta e cinco por dia, se houver a quem contar
Var Segredo::ESFRIA;
// pontos que todo boato perde por noite, porque sempre aparece outro assunto
Var Segredo::BOATO_QUE_PESA;
Var Segredo::CHANCE_DE_AGIR;
// de cada cem noites, em quantas alguém que sabe faz alguma coisa
Var Segredo::CRESCE_ATE;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Segredo::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	INDOLE = Var::dicio({
		{"Zefa", 25},
		{"Damiao", 0},
		{"Honorio", -40},
		{"Salustiano", -5},
		{"Praxedes", -15},
		{"Luzia", 10},
		{"Memoria", 60}
	});
	DESCOBRE = Var::dicio({{"cena_mapa", "Honorio"_t}, {"damiao_vive", "Damiao"_t}, {"damiao_calou", "Damiao"_t}});
	CONTAGIO = 0.45;
	ESFRIA = 4;
	BOATO_QUE_PESA = 20;
	CHANCE_DE_AGIR = 40;
	CRESCE_ATE = 90;
}

// Uma soma, como a da porta em regras/convivio.gd. A intimidade pesa inteira e a honra, um quinto.
Tex Segredo::postura(Int intimidade, Int honra, Int indole) {
	Fixo soma = intimidade + roundi_(honra / 5.0) + indole;
	if (soma >= 30) {
		return "ajuda"_t;
	}
	if (soma >= 0) {
		return "cala"_t;
	}
	return (soma >= -35 ? Var("cobra"_t) : Var("ataca"_t));
}

// O boato cresce depressa no meio e devagar nas pontas: no começo pouca gente conta,
// e no fim falta a quem contar. É a curva logística, a mesma de uma doença que se espalha.
Int Segredo::boato_amanha(Int boato, Int defensores) {
	if (boato <= 0) {
		return 0;
	}
	Fixo parte = boato / 100.0;
	Fixo novos = Var(CONTAGIO * parte * (1.0 - parte)) * 100.0;
	return clampi_(roundi_(boato + novos / (1 + defensores)) - ESFRIA, 0, 100);
}

// O doutor de fora toma os doentes de quem tem fama baixa e perde para quem tem fama alta.
Int Segredo::rival_amanha(Int rival, Int fama) {
	if (rival < 0) {
		return rival;
	}
	return clampi_(rival + clampi_(roundi_(Var(60 - fama) / 6.0), -4, 6), 5, CRESCE_ATE);
}

// Se ele tem mais nome que você, um dos seus doentes bate na porta dele. Um sempre fica.
Int Segredo::doentes_que_sobram(Int vagas, Int rival, Int fama) {
	return (rival > fama ? Var(maxi_(1, vagas - 1)) : Var(vagas));
}

// A noite inteira. "falas" são as frases da manhã, de textos/missoes.json.
void Segredo::noite(Var partida, Var falas) {
	for (Tex marca : cada(DESCOBRE)) {
		if (partida.at("marcas").contem(marca) && !partida.at("sabem").has(DESCOBRE.at(marca)) && !partida.at("marcas").contem("confessou"_t)) {
			partida.at("sabem")[DESCOBRE.at(marca)] = "cala"_t;
		}
	}
	Fixo defensores = 0;
	Fixo agiu = false;
	for (Tex quem : cada(partida.at("sabem"))) {
		Fixo agora = postura(partida.at("intimidade").get(quem, 0), partida.at("honra"), INDOLE.get(quem, 0));
		partida.at("sabem")[quem] = agora;
		if (agora == "ajuda"_t) {
			defensores += 1;
		} else if (agora == "ataca"_t && !agiu && Missoes::sorte(quem + " sabe"_t, partida.at("dia")) < CHANCE_DE_AGIR && !partida.at("marcas").contem("confessou"_t)) {
			agiu = true;  // uma maldade por noite basta
			partida["boato"] = mini_(100, partida.at("boato") + 15);
			partida.at("avisos").append(falas.at("semeou"));
		}
	}
	partida["boato"] = boato_amanha(partida.at("boato"), defensores);
	if (partida.at("boato") >= BOATO_QUE_PESA) {
		partida.chama("aplicar", {Var::dicio({{"dinheiro", 0}, {"honra", 0}, {"fama", -roundi_(partida.at("boato") / 20.0)}})});
		partida.at("avisos").append(falas.at("boato").format(Var::dicio({{"boato", partida.at("boato")}})));
	}
	if (partida.at("rival") >= 0) {
		partida["rival"] = rival_amanha(partida.at("rival"), partida.at("fama"));
		Fixo sobram = doentes_que_sobram(partida.at("vagas"), partida.at("rival"), partida.at("fama"));
		if (sobram < partida.at("vagas")) {
			partida["vagas"] = sobram;
			partida.at("avisos").append(falas.at("rival"));
		}
	}
}

static const Classe::Registro registro_Segredo("segredo", {
	{"postura", [](const Args& a) -> Var { return Var(Segredo::postura(a[0], a[1], a[2])); }},
	{"boato_amanha", [](const Args& a) -> Var { return Var(Segredo::boato_amanha(a[0], a[1])); }},
	{"rival_amanha", [](const Args& a) -> Var { return Var(Segredo::rival_amanha(a[0], a[1])); }},
	{"doentes_que_sobram", [](const Args& a) -> Var { return Var(Segredo::doentes_que_sobram(a[0], a[1], a[2])); }},
	{"noite", [](const Args& a) -> Var { return (Segredo::noite(a[0], a[1]), Var()); }},
}, &Segredo::preparar);

}  // namespace doutor
