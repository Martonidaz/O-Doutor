// Escrito por ferramentas/gd_para_cpp.py a partir de regras/acasos.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Acasos.h"


namespace doutor {

// O que a rua apronta sem avisar: roubo, assalto, emboscada, briga dos outros e bêbados que tomam partido.
// Só números e listas, para dar para testar sem abrir o jogo.

Var Acasos::POR_DIA;
// acasos, no máximo
Var Acasos::PRIMEIRO;
// segundos de rua até o primeiro do dia
Var Acasos::SEGUINTES;
Var Acasos::PENDE_DE_VERDADE;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Acasos::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	POR_DIA = 5;
	PRIMEIRO = Var::vector2(35.0, 80.0);
	SEGUINTES = Var::vector2(60.0, 120.0);
	PENDE_DE_VERDADE = 15;
}

// daqui para cima o bêbado defende; do mesmo tanto para baixo, ataca
// "ladrao" e "assalto" multiplicam: quem governa a Câmara decide quem a polícia vê.
// Quanto pesa cada acaso agora. Zero é "não acontece". A chance de cada um é o seu peso dividido pela soma.
Var Acasos::pesos(Int dia, Bol noite, Int dinheiro, Int honra, Int mal_queridos, Int ladrao, Int assalto, Bol no_mato) {
	if (dia < 2) {
		return Var::dicio({{"encontrao", 2}, {"fera", (no_mato ? Var(3) : Var(0))}});  // no primeiro dia a vila ainda está sendo educada
	}
	return Var::dicio({{"roubo", (dinheiro < 5 ? Var(0) : Var(ladrao * (3 + mini_(floori_(dinheiro / 25.0), 4))))}, {"assalto", (dinheiro < 8 || dia < 3 ? Var(0) : Var(assalto * (noite ? Var(6) : Var(2))))}, {"emboscada", (dia < 4 || (mal_queridos == 0 && honra > -20) ? Var(0) : Var(2 + mini_(mal_queridos, 3) + (honra <= -40 ? Var(2) : Var(0))))}, {"briga", 3}, {"encontrao", (no_mato ? Var(0) : Var(4 + mini_(maxi_(0, floori_(Var(-honra) / 20.0)), 3)))}, {"fera", (no_mato ? Var(7) : Var((noite ? Var(3) : Var(0))))}});
}

// Quem mostra dinheiro chama ladrão: um ponto a cada 25 moedas, até quatro.
// Emboscada não é azar: é a conta do que o doutor fez.
// Quem não é querido leva mais esbarrão: um ponto a cada 20 de honra negativa.
// Uma roleta: cada peso é uma fatia, e "sorte", de 0 a 1, é onde a bolinha para.
Tex Acasos::sortear(Var quanto, Flu sorte) {
	Fixo soma = 0;
	for (Tex nome : cada(quanto)) {
		soma += Int(quanto.at(nome));
	}
	Fixo onde = sorte * soma;
	for (Tex nome : cada(quanto)) {
		onde -= Int(quanto.at(nome));
		if (onde < 0) {
			return nome;
		}
	}
	return ""_t;
}

Int Acasos::quanto_rouba(Int dinheiro, Flu sorte) {
	return clampi_(roundi_(dinheiro * lerpf_(0.15, 0.35, sorte)), mini_(dinheiro, 3), 30);
}

// O assaltante pede mais que o ladrão leva, porque ele pede olhando nos olhos.
Int Acasos::quanto_exige(Int dinheiro) {
	return clampi_(ceili_(dinheiro * 0.4), mini_(dinheiro, 8), 50);
}

// --- Os bêbados --------------------------------------------------------------
// Para que lado ele pende. A amizade pesa inteira, a fama vale metade e a honra, um terço.
Int Acasos::pende(Int afinidade, Int fama, Int honra) {
	return afinidade + roundi_(Var(fama - 50) / 2.0) + roundi_(honra / 3.0);
}

// "defende", "ataca" ou "olha". Nem o maior amigo é certeza: ele está bêbado.
Tex Acasos::lado(Int quanto, Flu sorte) {
	if (quanto >= PENDE_DE_VERDADE && sorte < minf_(0.3 + quanto / 120.0, 0.95)) {
		return "defende"_t;
	}
	if (quanto <= -PENDE_DE_VERDADE && sorte < minf_(0.25 - quanto / 120.0, 0.9)) {
		return "ataca"_t;
	}
	return "olha"_t;
}

// A chance de separar dois que brigam: ajuda quem fala bem, quem é conhecido e quem é querido dos dois.
Int Acasos::chance_de_apartar(Int convence, Int afinidade_media) {
	return clampi_(convence + 10 + roundi_(afinidade_media / 4.0), 10, 95);
}

static const Classe::Registro registro_Acasos("acasos", {
	{"pesos", [](const Args& a) -> Var { return a.size() <= 5 ? Var(Acasos::pesos(a[0], a[1], a[2], a[3], a[4])) : a.size() <= 6 ? Var(Acasos::pesos(a[0], a[1], a[2], a[3], a[4], a[5])) : a.size() <= 7 ? Var(Acasos::pesos(a[0], a[1], a[2], a[3], a[4], a[5], a[6])) : Var(Acasos::pesos(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7])); }},
	{"sortear", [](const Args& a) -> Var { return Var(Acasos::sortear(a[0], a[1])); }},
	{"quanto_rouba", [](const Args& a) -> Var { return Var(Acasos::quanto_rouba(a[0], a[1])); }},
	{"quanto_exige", [](const Args& a) -> Var { return Var(Acasos::quanto_exige(a[0])); }},
	{"pende", [](const Args& a) -> Var { return Var(Acasos::pende(a[0], a[1], a[2])); }},
	{"lado", [](const Args& a) -> Var { return Var(Acasos::lado(a[0], a[1])); }},
	{"chance_de_apartar", [](const Args& a) -> Var { return Var(Acasos::chance_de_apartar(a[0], a[1])); }},
}, &Acasos::preparar);

}  // namespace doutor
