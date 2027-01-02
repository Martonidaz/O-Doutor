// Escrito por ferramentas/gd_para_cpp.py a partir de regras/pesca.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Pesca.h"

#include "Jogo/Despojos.h"

namespace doutor {

// A pesca de vara: que peixe há em cada água, a sorte de quem morde e a briga na linha.
// Aqui só há contas. A vara, a boia e as teclas estão em vila/pesca.gd.
// 
// Tilápia e tucunaré ficam de fora: chegaram aos açudes daqui no século XX.

// "vez" é o peso no sorteio, "kg" é o menor e o maior, "forca" é quanto ele puxa (1 é o normal)
// e "isca" é quantas vezes mais ele aparece com minhoca no anzol.
Var Pesca::PEIXES;
Var Pesca::BOTA;
// às vezes o que vem não é peixe
Var Pesca::CHANCE_DA_BOTA;
// Quantos cada água dá por dia. Na seca o açude é uma poça, e o mar nem sabe que há seca.
Var Pesca::POR_DIA;
Var Pesca::NA_SECA;
Var Pesca::PRECO_DA_VARA;
// A briga na linha. A tensão vai de 0 a 1: cada puxada soma, e o tempo alivia.
Var Pesca::LONGE;
// metros de linha no começo
Var Pesca::PUXADA;
// tensão de uma puxada num peixe de força 1
Var Pesca::NA_CORRIDA;
// puxar enquanto ele corre custa isto a mais
Var Pesca::ALIVIO;
// tensão que some por segundo
Var Pesca::RECOLHE;
// metros por puxada
Var Pesca::FOGE;
// metros por segundo que o peixe de força 1 toma de volta
Var Pesca::CORRE;
// quantas vezes mais ele toma durante a corrida
Var Pesca::ESCAPA;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Pesca::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	PEIXES = Var::dicio({
		{"piaba", Var::dicio({
			{"onde", Var::lista({"acude"_t, "rio"_t})},
			{"vez", 30},
			{"kg", Var::lista({0.03, 0.12})},
			{"forca", 0.5},
			{"isca", 1.0}
		})},
		{"cangati", Var::dicio({
			{"onde", Var::lista({"acude"_t, "rio"_t})},
			{"vez", 20},
			{"kg", Var::lista({0.1, 0.5})},
			{"forca", 0.7},
			{"isca", 1.5}
		})},
		{"piau", Var::dicio({
			{"onde", Var::lista({"acude"_t, "rio"_t})},
			{"vez", 18},
			{"kg", Var::lista({0.3, 1.5})},
			{"forca", 1.0},
			{"isca", 1.0}
		})},
		{"traira", Var::dicio({
			{"onde", Var::lista({"acude"_t, "rio"_t})},
			{"vez", 12},
			{"kg", Var::lista({0.5, 2.5})},
			{"forca", 1.3},
			{"isca", 2.0}
		})},
		{"curimata", Var::dicio({
			{"onde", Var::lista({"rio"_t})},
			{"vez", 16},
			{"kg", Var::lista({0.8, 3.5})},
			{"forca", 1.2},
			{"isca", 0.7}
		})},
		{"jundia", Var::dicio({
			{"onde", Var::lista({"rio"_t})},
			{"vez", 8},
			{"kg", Var::lista({1.0, 6.0})},
			{"forca", 1.5},
			{"isca", 2.0}
		})},
		{"agulha", Var::dicio({
			{"onde", Var::lista({"mar"_t})},
			{"vez", 28},
			{"kg", Var::lista({0.05, 0.2})},
			{"forca", 0.6},
			{"isca", 1.0}
		})},
		{"cioba", Var::dicio({
			{"onde", Var::lista({"mar"_t})},
			{"vez", 20},
			{"kg", Var::lista({0.8, 4.0})},
			{"forca", 1.2},
			{"isca", 1.5}
		})},
		{"cavala", Var::dicio({
			{"onde", Var::lista({"mar"_t})},
			{"vez", 12},
			{"kg", Var::lista({2.0, 9.0})},
			{"forca", 1.6},
			{"isca", 1.2}
		})},
		{"garoupa", Var::dicio({
			{"onde", Var::lista({"mar"_t})},
			{"vez", 6},
			{"kg", Var::lista({3.0, 15.0})},
			{"forca", 1.75},
			{"isca", 2.0}
		})}
	});
	BOTA = "bota"_t;
	CHANCE_DA_BOTA = 0.05;
	POR_DIA = Var::dicio({{"acude", 6}, {"rio", 7}, {"mar", 9}});
	NA_SECA = Var::dicio({{"acude", 2}, {"rio", 3}, {"mar", 9}});
	PRECO_DA_VARA = 4;
	LONGE = 7.0;
	PUXADA = 0.22;
	NA_CORRIDA = 2.2;
	ALIVIO = 0.38;
	RECOLHE = 0.75;
	FOGE = 0.25;
	CORRE = 1.6;
	ESCAPA = 12.0;
}

// com tanta linha para fora, ele se solta
Int Pesca::estoque(Tex lugar, Var partida) {
	Int tem = (partida.at("ano") < 1880 && !partida.chama("chove", {}) ? Var(NA_SECA) : Var(POR_DIA)).at(lugar);
	return maxi_(0, tem - partida.at("feito_hoje").count("pescou_"_t + lugar));
}

// Quanto cada peixe pesa no sorteio desta água, com ou sem isca.
Var Pesca::pesos(Tex lugar, Bol isca) {
	Fixo lista = Var::dicio({});
	for (Tex peixe : cada(PEIXES)) {
		if (PEIXES.at(peixe).at("onde").contem(lugar)) {
			lista[peixe] = PEIXES.at(peixe).at("vez") * (isca ? Var(PEIXES.at(peixe).at("isca")) : Var(1.0));
		}
	}
	return lista;
}

// A chance de cada um: a parte dele dividida pelo todo.
Flu Pesca::chance(Tex peixe, Tex lugar, Bol isca) {
	Fixo lista = pesos(lugar, isca);
	Fixo todo = 0.0;
	for (Flu peso : cada(lista.values())) {
		todo += peso;
	}
	return (1.0 - CHANCE_DA_BOTA) * lista.get(peixe, 0.0) / todo;
}

// Imagine uma régua com um pedaço para cada peixe. O dado escolhe um ponto da régua.
Var Pesca::sortear(Tex lugar, Bol isca, Var dado) {
	if (dado.chama("randf", {}) < CHANCE_DA_BOTA) {
		return Var::dicio({{"peixe", BOTA}, {"kg", 1.0}, {"forca", 0.6}});
	}
	Fixo lista = pesos(lugar, isca);
	Fixo todo = 0.0;
	for (Flu peso : cada(lista.values())) {
		todo += peso;
	}
	Fixo ponto = dado.chama("randf", {}) * todo;
	Tex qual = lista.keys().at(-1);
	for (Tex peixe : cada(lista)) {
		ponto -= lista.at(peixe);
		if (ponto < 0) {
			qual = peixe;
			break;
		}
	}
	Var regra = PEIXES.at(qual);
	// O quadrado de um número entre 0 e 1 é menor que ele: por isso os grandes são raros.
	Flu kg = EmOrdem{[&](const Var& o1, const Var& o2, const Var& o3) { return lerpf_(o1, o2, o3); }, regra.at("kg").at(0), regra.at("kg").at(1), pow_(dado.chama("randf", {}), 2.0)}.valor();
	return Var::dicio({{"peixe", qual}, {"kg", snappedf_(kg, 0.01)}, {"forca", regra.at("forca")}});
}

// Quantos segundos até a boia afundar. Com isca, a metade.
Flu Pesca::espera(Bol isca, Var dado) {
	return dado.chama("randf_range", {3.0, 8.0}) * (isca ? Var(0.5) : Var(1.0));
}

// O tempo para reagir: peixe forte dá menos. Nunca menos de sete décimos de segundo.
Flu Pesca::janela(Flu forca) {
	return maxf_(0.7, 1.7 - 0.45 * forca);
}

// Um pedaço de segundo da briga. "linha" é {"tensao", "metros"}, e a função muda os dois.
Tex Pesca::brigar(Var linha, Flu forca, Bol corre, Bol puxou, Flu delta) {
	linha["tensao"] = maxf_(0.0, linha.at("tensao") - ALIVIO * delta);
	linha["metros"] += FOGE * forca * (corre ? Var(CORRE) : Var(1.0)) * delta;
	if (puxou) {
		linha["tensao"] += PUXADA * forca * (corre ? Var(NA_CORRIDA) : Var(1.0));
		linha["metros"] -= RECOLHE;
	}
	if (linha.at("tensao") >= 1.0) {
		return "quebrou"_t;
	}
	if (linha.at("metros") >= ESCAPA) {
		return "escapou"_t;
	}
	return (linha.at("metros") <= 0.8 ? Var("pegou"_t) : Var(""_t));
}

// Quantas refeições dá um peixe: uma a cada 700 gramas, no mínimo uma e no máximo seis.
Int Pesca::postas(Flu kg) {
	return clampi_(ceili_(kg / 0.7), 1, 6);
}

// Guarda o peixe. Devolve {"postas", "escamas", "recorde"}: recorde é o maior daquela espécie até hoje.
Var Pesca::levar(Var pego, Tex lugar, Var partida) {
	partida.at("feito_hoje").append("pescou_"_t + lugar);
	if (pego.at("peixe") == BOTA) {
		return Var::dicio({{"postas", 0}, {"escamas", 0}, {"recorde", false}});
	}
	Var recordes = partida.at("campo").at("pesca").at("recordes");
	Bol recorde = recordes.has(pego.at("peixe")) && pego.at("kg") > recordes.at(pego.at("peixe"));
	recordes[pego.at("peixe")] = maxf_(recordes.get(pego.at("peixe"), 0.0), pego.at("kg"));
	Fixo quanto = postas(pego.at("kg"));
	partida.at("Oficio").chama("por", {"peixe"_t, quanto, partida});
	Fixo escamas = Despojos::escamas(pego.at("peixe"), quanto);
	if (escamas > 0) {
		partida.at("Oficio").chama("por", {"escamas"_t, escamas, partida});
	}
	return Var::dicio({{"postas", quanto}, {"escamas", escamas}, {"recorde", recorde}});
}

static const Classe::Registro registro_Pesca("pesca", {
	{"estoque", [](const Args& a) -> Var { return Var(Pesca::estoque(a[0], a[1])); }},
	{"pesos", [](const Args& a) -> Var { return Var(Pesca::pesos(a[0], a[1])); }},
	{"chance", [](const Args& a) -> Var { return Var(Pesca::chance(a[0], a[1], a[2])); }},
	{"sortear", [](const Args& a) -> Var { return Var(Pesca::sortear(a[0], a[1], a[2])); }},
	{"espera", [](const Args& a) -> Var { return Var(Pesca::espera(a[0], a[1])); }},
	{"janela", [](const Args& a) -> Var { return Var(Pesca::janela(a[0])); }},
	{"brigar", [](const Args& a) -> Var { return Var(Pesca::brigar(a[0], a[1], a[2], a[3], a[4])); }},
	{"postas", [](const Args& a) -> Var { return Var(Pesca::postas(a[0])); }},
	{"levar", [](const Args& a) -> Var { return Var(Pesca::levar(a[0], a[1], a[2])); }},
}, &Pesca::preparar);

}  // namespace doutor
