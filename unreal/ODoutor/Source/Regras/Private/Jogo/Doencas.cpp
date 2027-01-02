// Escrito por ferramentas/gd_para_cpp.py a partir de regras/doencas.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Doencas.h"


namespace doutor {

// O catálogo de doenças, os sinais de cada uma e a conta de Bayes com várias doenças.
// Os números são inventados para o jogo; não são dados médicos.

// "chance": de cada 100 pessoas que procuram o consultório, quantas têm a doença.
Var Doencas::DOENCAS;
// De cada 100 pessoas com a doença, quantas têm o sinal.
Var Doencas::SINAIS;
Var Doencas::PERGUNTAS;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Doencas::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	DOENCAS = Var::dicio({
		{"maleita", Var::dicio({{"nome", "maleita"_t}, {"chance", 0.25}, {"remedio", "quinino"_t}})},
		{"resfriado", Var::dicio({{"nome", "um resfriado forte"_t}, {"chance", 0.35}, {"remedio", "repouso"_t}})},
		{"disenteria", Var::dicio({{"nome", "disenteria"_t}, {"chance", 0.18}, {"remedio", "soro"_t}})},
		{"pneumonia", Var::dicio({{"nome", "pneumonia"_t}, {"chance", 0.12}, {"remedio", "xarope"_t}})},
		{"escorbuto", Var::dicio({{"nome", "escorbuto"_t}, {"chance", 0.10}, {"remedio", "limao"_t}})}
	});
	SINAIS = Var::dicio({
		{"calafrio", Var::dicio({
			{"maleita", 0.90},
			{"resfriado", 0.20},
			{"disenteria", 0.15},
			{"pneumonia", 0.35},
			{"escorbuto", 0.05}
		})},
		{"barriga", Var::dicio({
			{"maleita", 0.20},
			{"resfriado", 0.10},
			{"disenteria", 0.90},
			{"pneumonia", 0.10},
			{"escorbuto", 0.20}
		})},
		{"tosse", Var::dicio({
			{"maleita", 0.10},
			{"resfriado", 0.60},
			{"disenteria", 0.05},
			{"pneumonia", 0.90},
			{"escorbuto", 0.10}
		})},
		{"gengiva", Var::dicio({
			{"maleita", 0.05},
			{"resfriado", 0.03},
			{"disenteria", 0.05},
			{"pneumonia", 0.03},
			{"escorbuto", 0.85}
		})},
		{"baco", Var::dicio({
			{"maleita", 0.70},
			{"resfriado", 0.05},
			{"disenteria", 0.10},
			{"pneumonia", 0.05},
			{"escorbuto", 0.05}
		})},
		{"pulmao", Var::dicio({
			{"maleita", 0.05},
			{"resfriado", 0.10},
			{"disenteria", 0.03},
			{"pneumonia", 0.85},
			{"escorbuto", 0.05}
		})}
	});
	PERGUNTAS = Var::lista({"calafrio"_t, "barriga"_t, "tosse"_t, "gengiva"_t});
}

// A chance de cada doença antes de qualquer pergunta. Na chuva a água empoça, o mosquito
// nasce e a maleita pesa o dobro. A água que sobe também lava a toca do rato, e a febre da enchente dobra com ela. Dividir pelo total faz a soma voltar a ser 1.
// "doencas" e "sinais" são os do consultório de todo dia. Os outros tipos de atendimento, em regras/casos.gd,
// passam as suas tabelas e usam a mesma conta.
Var Doencas::de_saida(Bol chove, Var doencas) {
	Fixo pesos = Var::dicio({});
	Fixo total = 0.0;
	for (Tex doenca : cada(doencas)) {
		pesos[doenca] = doencas.at(doenca).at("chance") * (chove && Var::lista({"maleita"_t, "enchente"_t}).contem(doenca) ? Var(2.0) : Var(1.0));
		total += pesos.at(doenca);
	}
	for (Tex doenca : cada(pesos)) {
		pesos[doenca] /= total;
	}
	return pesos;
}

// Sorteia a doença e depois cada sinal, que depende dela.
Var Doencas::sortear(Var dado, Bol chove, Var doencas, Var tabela) {
	Fixo saida = de_saida(chove, doencas);
	Fixo doenca = ""_t;
	Fixo sorteio = dado.chama("randf", {});
	for (Tex candidata : cada(doencas)) {
		doenca = candidata;
		sorteio -= saida.at(candidata);
		if (sorteio < 0) {
			break;
		}
	}
	return Var::dicio({{"doenca", doenca}, {"sinais", sinais_de(doenca, dado, tabela)}});
}

Var Doencas::sinais_de(Tex doenca, Var dado, Var tabela) {
	Fixo sinais = Var::dicio({});
	for (Tex sinal : cada(tabela)) {
		sinais[sinal] = dado.chama("randf", {}) < tabela.at(sinal).at(doenca);
	}
	return sinais;
}

// A chance de cada doença, dadas as respostas já ouvidas: {"tosse": true, ...}.
// "riscadas" são as doenças cujo remédio já falhou neste doente: a chance delas é zero.
Var Doencas::chances(Var respostas, Bol chove, Var doencas, Var tabela, Var riscadas) {
	Fixo pesos = de_saida(chove, doencas);
	Fixo total = 0.0;
	for (Tex doenca : cada(doencas)) {
		Flu peso = (riscadas.contem(doenca) ? Var(0.0) : Var(pesos.at(doenca)));
		for (Tex sinal : cada(respostas)) {
			Flu parte = tabela.at(sinal).at(doenca);
			peso *= (respostas.at(sinal) ? Var(parte) : Var(1.0 - parte));
		}
		pesos[doenca] = peso;
		total += peso;
	}
	for (Tex doenca : cada(pesos)) {
		pesos[doenca] /= total;
	}
	return pesos;
}

// O resfriado passa sozinho. As outras pioram sem o remédio certo.
Bol Doencas::e_grave(Tex doenca) {
	return doenca != "resfriado"_t;
}

static const Classe::Registro registro_Doencas("doencas", {
	{"de_saida", [](const Args& a) -> Var { return a.size() <= 0 ? Var(Doencas::de_saida()) : a.size() <= 1 ? Var(Doencas::de_saida(a[0])) : Var(Doencas::de_saida(a[0], a[1])); }},
	{"sortear", [](const Args& a) -> Var { return a.size() <= 1 ? Var(Doencas::sortear(a[0])) : a.size() <= 2 ? Var(Doencas::sortear(a[0], a[1])) : a.size() <= 3 ? Var(Doencas::sortear(a[0], a[1], a[2])) : Var(Doencas::sortear(a[0], a[1], a[2], a[3])); }},
	{"sinais_de", [](const Args& a) -> Var { return a.size() <= 2 ? Var(Doencas::sinais_de(a[0], a[1])) : Var(Doencas::sinais_de(a[0], a[1], a[2])); }},
	{"chances", [](const Args& a) -> Var { return a.size() <= 1 ? Var(Doencas::chances(a[0])) : a.size() <= 2 ? Var(Doencas::chances(a[0], a[1])) : a.size() <= 3 ? Var(Doencas::chances(a[0], a[1], a[2])) : a.size() <= 4 ? Var(Doencas::chances(a[0], a[1], a[2], a[3])) : Var(Doencas::chances(a[0], a[1], a[2], a[3], a[4])); }},
	{"e_grave", [](const Args& a) -> Var { return Var(Doencas::e_grave(a[0])); }},
}, &Doencas::preparar);

}  // namespace doutor
