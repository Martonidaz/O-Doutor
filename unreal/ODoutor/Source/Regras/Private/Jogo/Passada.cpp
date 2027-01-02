// Escrito por ferramentas/gd_para_cpp.py a partir de regras/passada.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Passada.h"


namespace doutor {

// A matemática do jeito de andar. Aqui não há boneco: só ângulos e medidas.

// abre: quanto a perna vai para a frente, em radianos, andando a 1,4 m/s
// bracos: quanto os braços acompanham (1 é igual às pernas)
// ginga: o tronco pende para a perna de apoio, em radianos
// torce: os ombros giram contra o quadril
// inclina: o corpo vai para a frente (ou para trás, se negativo)
// pula: metros a mais para cima em cada passo
// manca: de 0 a 1, quanto a perna direita abre menos e o corpo cai para o lado dela
// arqueia: as pernas abertas para os lados, em radianos
// tomba: o corpo balança devagar, fora do ritmo dos passos
Var Passada::JEITOS;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Passada::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	JEITOS = Var::dicio({
		{"comum", Var::dicio({{"abre", 0.40}, {"bracos", 0.8}, {"ginga", 0.02}, {"torce", 0.05}})},
		{"firme", Var::dicio({{"abre", 0.46}, {"bracos", 1.2}, {"ginga", 0.0}, {"torce", 0.03}, {"inclina", -0.03}})},
		{"altivo", Var::dicio({{"abre", 0.38}, {"bracos", 0.45}, {"ginga", 0.015}, {"torce", 0.03}, {"inclina", -0.08}})},
		{"pesado", Var::dicio({
			{"abre", 0.30},
			{"bracos", 0.6},
			{"ginga", 0.085},
			{"torce", 0.06},
			{"inclina", -0.04},
			{"arqueia", 0.05}
		})},
		{"miudo", Var::dicio({{"abre", 0.22}, {"bracos", 0.5}, {"ginga", 0.03}, {"torce", 0.02}, {"inclina", 0.04}})},
		{"arrastado", Var::dicio({{"abre", 0.17}, {"bracos", 0.35}, {"ginga", 0.04}, {"torce", 0.02}, {"inclina", 0.10}})},
		{"manco", Var::dicio({{"abre", 0.34}, {"bracos", 0.6}, {"ginga", 0.03}, {"torce", 0.05}, {"manca", 1.0}})},
		{"gingado", Var::dicio({{"abre", 0.40}, {"bracos", 1.1}, {"ginga", 0.07}, {"torce", 0.17}, {"inclina", -0.03}})},
		{"apressado", Var::dicio({{"abre", 0.36}, {"bracos", 1.1}, {"ginga", 0.01}, {"torce", 0.06}, {"inclina", 0.11}})},
		{"saltitante", Var::dicio({{"abre", 0.50}, {"bracos", 1.3}, {"ginga", 0.03}, {"torce", 0.08}, {"pula", 0.07}})},
		{"vaqueiro", Var::dicio({{"abre", 0.36}, {"bracos", 0.7}, {"ginga", 0.075}, {"torce", 0.08}, {"arqueia", 0.13}})},
		{"leve", Var::dicio({{"abre", 0.36}, {"bracos", 0.6}, {"ginga", 0.045}, {"torce", 0.10}})},
		{"duro", Var::dicio({
			{"abre", 0.15},
			{"bracos", 0.2},
			{"ginga", 0.07},
			{"torce", 0.0},
			{"inclina", 0.07},
			{"arqueia", 0.06}
		})},
		{"pisa_algodao", Var::dicio({
			{"abre", 0.28},
			{"bracos", 0.5},
			{"ginga", 0.06},
			{"torce", 0.03},
			{"inclina", 0.05},
			{"pula", 0.03},
			{"tomba", 0.05}
		})},
		{"bebado", Var::dicio({{"abre", 0.30}, {"bracos", 0.9}, {"ginga", 0.06}, {"torce", 0.10}, {"tomba", 0.13}})}
	});
}

// Do beribéri: o pé dorme, e a perna sobe demais para ele não arrastar.
// Quanto a perna abre nesta velocidade. Correr abre mais, até um limite.
Flu Passada::abertura(Var jeito, Flu velocidade) {
	return jeito.at("abre") * clampf_(velocidade / 1.4, 0.0, 1.75);
}

// Quantos radianos o ciclo avança por metro, para o pé não escorregar no chão.
// A perna é um compasso: aberto em "a" para cada lado, um passo cobre 2 × perna × sen(a).
// Um ciclo (TAU radianos) são dois passos, ou 4 × perna × sen(a) metros.
Flu Passada::cadencia(Flu perna, Flu a) {
	return TAU_ / (4.0 * perna * sin_(maxf_(a, 0.08)));
}

// Quanto o quadril desce com as pernas abertas: a perna inclinada alcança menos altura.
Flu Passada::queda(Flu perna, Flu a) {
	return perna * (1.0 - cos_(a));
}

// O nome do andar diz o grosso; estes números dizem de quem ele é. Cada traço vai de -1 a 1 (vila/tracos.gd).
// cabeca: quanto a cabeça balança; abertos: os braços longe do corpo; cotovelo: quanto ele dobra, em radianos
// um_lado: um braço balança mais que o outro; pontas: os pés para fora (ou para dentro)
Var Passada::pessoal(Var jeito, Var andar) {
	Fixo novo_ = jeito.duplicate();
	novo_["abre"] = jeito.at("abre") * (1.0 + 0.16 * andar.at("abre"));
	novo_["bracos"] = jeito.at("bracos") * (1.0 + 0.45 * andar.at("balanca"));
	novo_["ginga"] = maxf_(0.0, jeito.at("ginga") * (1.0 + 0.4 * andar.at("ginga")) + 0.015 * andar.at("ginga"));
	novo_["torce"] = maxf_(0.0, jeito.at("torce") * (1.0 + 0.4 * andar.at("torce")) + 0.03 * andar.at("torce"));
	novo_["inclina"] = jeito.get("inclina"_t, 0.0) + 0.035 * andar.at("inclina");
	novo_["cabeca"] = 0.03 + 0.03 * andar.at("cabeca");
	novo_["abertos"] = 0.10 + 0.09 * andar.at("abertos");
	novo_["cotovelo"] = 0.30 + 0.28 * andar.at("cotovelo");
	novo_["um_lado"] = 0.28 * andar.at("um_lado");
	novo_["pontas"] = 0.10 + 0.14 * andar.at("pontas");
	return novo_;
}

static const Classe::Registro registro_Passada("passada", {
	{"abertura", [](const Args& a) -> Var { return Var(Passada::abertura(a[0], a[1])); }},
	{"cadencia", [](const Args& a) -> Var { return Var(Passada::cadencia(a[0], a[1])); }},
	{"queda", [](const Args& a) -> Var { return Var(Passada::queda(a[0], a[1])); }},
	{"pessoal", [](const Args& a) -> Var { return Var(Passada::pessoal(a[0], a[1])); }},
}, &Passada::preparar);

}  // namespace doutor
