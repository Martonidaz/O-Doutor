// Escrito por ferramentas/gd_para_cpp.py a partir de regras/briga.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Briga.h"


namespace doutor {

// As contas de uma briga: armas, humores, chances e o que a vila diz depois.
// Só números e listas, para dar para testar sem abrir o jogo.

// "dano" é quantos pontos de resistência o golpe tira. Quem ataca na rua tem de 3 a 5.
// "medo" soma na chance de intimidar. "suspeita" é o que a polícia pensa de quem usa a arma.
Var Briga::ARMAS;
Var Briga::PRECO_DO_CHUMBO;
Var Briga::TIROS_POR_COMPRA;
// De mão vazia, três golpes em sequência. Quem demora mais que ESPERA recomeça do primeiro.
Var Briga::SEQUENCIA;
Var Briga::ESPERA;
// segundos
Var Briga::ALCANCE_DA_MAO;
// Como a pessoa está muda o que dá para fazer com ela. "fecha" são os jeitos que nem adianta tentar.
// Os números somam na chance de cada jeito, em pontos de cem.
Var Briga::HUMORES;
// O que cada fim de briga muda. "comecou" é somado quando foi o doutor quem deu o primeiro golpe.
Var Briga::FINS;
Var Briga::VIDA_DO_MEDO;
// quem já apanhou ouve melhor
Var Briga::FOLEGO;
// o de quem tem vigor 1. Cada golpe gasta uma parte
Var Briga::FOLEGO_POR_VIGOR;
Var Briga::APARAR;
// segundos: guarda levantada em cima da hora devolve o golpe
Var Briga::NA_GUARDA;
// a parte do golpe que passa pela guarda
// Quanto dói no médico: inteiro, um quarto com a guarda levantada, nada se aparou em cima da hora.
// Depois de apanhar bastante, até o bravo escuta.
// "base" é a chance que a habilidade dá, de 0 a 100. "medo" é o da arma na mão. "vitorias" é a sua história na rua.
// "resiste" é o quanto esta pessoa é difícil para este jeito: vem de regras/dificuldade.gd.
// Soma o fim da briga com o preço de ter começado e o de ter usado arma contra quem não tinha.
// De quantos em quantos dias aparece alguém procurando briga. O primeiro vem sempre, a partir do segundo dia.
// As frases foram escritas para "ele". Quando quem briga é ela, troca só as palavras inteiras.
Var Briga::DELA;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Briga::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	ARMAS = Var::dicio({
		{"cacete", Var::dicio({
			{"nome", "Cacete de jucá"_t},
			{"preco", 8},
			{"dano", 2},
			{"alcance", 1.9},
			{"folego", 16},
			{"medo", 8},
			{"suspeita", 5}
		})},
		{"relho", Var::dicio({
			{"nome", "Relho de couro cru"_t},
			{"preco", 12},
			{"dano", 1},
			{"alcance", 2.7},
			{"folego", 14},
			{"medo", 10},
			{"suspeita", 5},
			{"desarma", true}
		})},
		{"facao", Var::dicio({
			{"nome", "Facão de mato"_t},
			{"preco", 22},
			{"dano", 3},
			{"alcance", 1.8},
			{"folego", 18},
			{"medo", 20},
			{"suspeita", 15}
		})},
		{"garrucha", Var::dicio({
			{"nome", "Garrucha de um tiro"_t},
			{"preco", 45},
			{"dano", 4},
			{"alcance", 14.0},
			{"folego", 10},
			{"medo", 30},
			{"suspeita", 30},
			{"tiro", true}
		})}
	});
	PRECO_DO_CHUMBO = 4;
	TIROS_POR_COMPRA = 3;
	SEQUENCIA = Var::lista({
		Var::dicio({{"gesto", "soco"_t}, {"dano", 1}, {"folego", 8}, {"empurra", 2.5}}),
		Var::dicio({{"gesto", "maletada"_t}, {"dano", 1}, {"folego", 10}, {"empurra", 3.0}}),
		Var::dicio({{"gesto", "chute"_t}, {"dano", 2}, {"folego", 16}, {"empurra", 5.0}})
	});
	ESPERA = 1.3;
	ALCANCE_DA_MAO = 1.5;
	HUMORES = Var::dicio({
		{"bebado", Var::dicio({
			{"fecha", Var::lista({"persuadir"_t})},
			{"intimidar", 0},
			{"desculpar", 25},
			{"pagar", 20},
			{"guarda", 0.08},
			{"vida", 4},
			{"rende", 1}
		})},
		{"bravo", Var::dicio({
			{"fecha", Var::lista({"pagar"_t})},
			{"persuadir", -15},
			{"intimidar", 5},
			{"desculpar", 0},
			{"guarda", 0.2},
			{"vida", 4},
			{"rende", 0}
		})},
		{"medroso", Var::dicio({
			{"fecha", Var::lista({})},
			{"persuadir", 15},
			{"intimidar", 30},
			{"desculpar", 20},
			{"pagar", 20},
			{"guarda", 0.3},
			{"vida", 3},
			{"rende", 2}
		})},
		{"frio", Var::dicio({
			{"fecha", Var::lista({"intimidar"_t, "desculpar"_t})},
			{"persuadir", -10},
			{"pagar", 20},
			{"guarda", 0.35},
			{"vida", 5},
			{"rende", 0}
		})}
	});
	FINS = Var::dicio({
		{"venceu", Var::dicio({{"honra", 0}, {"fama", 4}})},
		{"conversou", Var::dicio({{"honra", 3}, {"fama", 2}})},
		{"intimidou", Var::dicio({{"honra", -3}, {"fama", 3}})},
		{"pagou", Var::dicio({{"honra", 0}, {"fama", -1}})},
		{"fugiu", Var::dicio({{"honra", 0}, {"fama", -2}})},
		{"perdeu", Var::dicio({{"honra", 0}, {"fama", -3}})},
		{"comecou", Var::dicio({{"honra", -5}, {"fama", -4}})}
	});
	VIDA_DO_MEDO = 25;
	FOLEGO = 60.0;
	FOLEGO_POR_VIGOR = 15.0;
	APARAR = 0.28;
	NA_GUARDA = 0.25;
	DELA = Var::dicio({
		{"ele", "ela"_t},
		{"Ele", "Ela"_t},
		{"dele", "dela"_t},
		{"nele", "nela"_t},
		{"parado", "parada"_t},
		{"atacado", "atacada"_t}
	});
}

Flu Briga::folego_total(Int vigor, Bol fraco) {
	return (FOLEGO + FOLEGO_POR_VIGOR * (vigor - 1)) * (fraco ? Var(0.6) : Var(1.0));
}

Int Briga::dano_que_passa(Int dano, Flu guarda_ha) {
	if (guarda_ha < 0.0) {
		return dano;
	}
	return (guarda_ha <= APARAR ? Var(0) : Var(ceili_(dano * NA_GUARDA)));
}

Bol Briga::fechado(Tex humor, Tex jeito, Bol machucado) {
	return HUMORES.at(humor).at("fecha").contem(jeito) && !(machucado && humor == "bravo"_t);
}

Int Briga::chance(Tex jeito, Tex humor, Int base, Int medo, Int vitorias, Bol machucado, Int resiste) {
	Int soma = base + Int(HUMORES.at(humor).get(jeito, 0));
	if (jeito == "intimidar"_t) {
		soma += medo + 2 * mini_(vitorias, 5);
	}
	if (machucado) {
		soma += VIDA_DO_MEDO;
	}
	return clampi_(soma - resiste, 5, 95);
}

Var Briga::fim(Tex como, Bol comecou, Tex arma, Bol ele_tinha_arma) {
	Var soma = Var::dicio({{"dinheiro", 0}, {"honra", FINS.at(como).at("honra")}, {"fama", FINS.at(como).at("fama")}, {"suspeita", 0}});
	if (comecou) {
		soma["honra"] += FINS.at("comecou").at("honra");
		soma["fama"] += FINS.at("comecou").at("fama");
		soma["suspeita"] += 20;
	}
	if (como == "venceu"_t && arma != ""_t) {
		soma["suspeita"] += (!ele_tinha_arma ? Var(ARMAS.at(arma).at("suspeita")) : Var(0));
		soma["honra"] -= (ele_tinha_arma ? Var(0) : Var(3));
	}
	return soma;
}

Bol Briga::vem_alguem(Int dia, Bol ja_brigou, Int honra, Flu sorte) {
	if (dia < 2) {
		return false;
	}
	return !ja_brigou || sorte < (honra <= -20 ? Var(0.65) : Var(0.45));
}

static const Classe::Registro registro_Briga("briga", {
	{"folego_total", [](const Args& a) -> Var { return a.size() <= 1 ? Var(Briga::folego_total(a[0])) : Var(Briga::folego_total(a[0], a[1])); }},
	{"dano_que_passa", [](const Args& a) -> Var { return Var(Briga::dano_que_passa(a[0], a[1])); }},
	{"fechado", [](const Args& a) -> Var { return a.size() <= 2 ? Var(Briga::fechado(a[0], a[1])) : Var(Briga::fechado(a[0], a[1], a[2])); }},
	{"chance", [](const Args& a) -> Var { return a.size() <= 3 ? Var(Briga::chance(a[0], a[1], a[2])) : a.size() <= 4 ? Var(Briga::chance(a[0], a[1], a[2], a[3])) : a.size() <= 5 ? Var(Briga::chance(a[0], a[1], a[2], a[3], a[4])) : a.size() <= 6 ? Var(Briga::chance(a[0], a[1], a[2], a[3], a[4], a[5])) : Var(Briga::chance(a[0], a[1], a[2], a[3], a[4], a[5], a[6])); }},
	{"fim", [](const Args& a) -> Var { return a.size() <= 1 ? Var(Briga::fim(a[0])) : a.size() <= 2 ? Var(Briga::fim(a[0], a[1])) : a.size() <= 3 ? Var(Briga::fim(a[0], a[1], a[2])) : Var(Briga::fim(a[0], a[1], a[2], a[3])); }},
	{"vem_alguem", [](const Args& a) -> Var { return Var(Briga::vem_alguem(a[0], a[1], a[2], a[3])); }},
}, &Briga::preparar);

}  // namespace doutor
