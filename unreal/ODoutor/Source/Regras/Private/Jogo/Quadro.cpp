// Escrito por ferramentas/gd_para_cpp.py a partir de regras/quadro.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Quadro.h"


namespace doutor {

// O quadro de cada doença: o que ela faz com a cara, o corpo, o andar e a voz de quem a tem.
// Aqui só há números, de 0 (nada) a 1 (muito). Quem os desenha é vila/rosto.gd e vila/corpo.gd, quem os
// faz andar é vila/jeitos.gd, e quem os faz soar é som/som.gd.
// São sinais que qualquer livro de clínica descreve, exagerados para se verem de longe. Não servem para diagnosticar ninguém.

// Na pele: palidez, rubor (febre), amarelo (icterícia), azulado (falta de ar), suor, olheira, olhos_fundos, olho_vermelho,
// olho_amarelo, nariz_vermelho, labio_seco, gengiva (sangra), lagrima, inchaco (no rosto), manchas.
// No corpo: magreza, barriga, pernas (inchadas), tremor, curva (das costas), fraqueza (o passo encurta).
// juntas: os nós das mãos inchados. perna: o mal que se vê na perna nua.
// mao: onde a mão vai sozinha. tique: o que o corpo faz de tempos em tempos. andar: o passo que a doença impõe.
// voz: tom (1 é o de sempre), rouca, entupida e baixa (em decibéis).
Var Quadro::QUADROS;
// Males demorados.
// A perna que dói.
// Nervos: o corpo não tem nada, e mostra tudo.
// Quem chega trocando as pernas.
// Feridas.
// O que cada resposta acrescenta: quem tosse tosse, seja qual for a doença. É isto que separa dois doentes do mesmo mal.
Var Quadro::DOS_SINAIS;
Var Quadro::PALAVRAS;
Var Quadro::SARA;
// quanto sobra da doença em cada dia depois do remédio certo
Var Quadro::LAVRA;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Quadro::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	QUADROS = Var::dicio({
		{"maleita", Var::dicio({
			{"amarelo", 0.35},
			{"palidez", 0.3},
			{"rubor", 0.45},
			{"suor", 1.0},
			{"olheira", 0.5},
			{"tremor", 1.0},
			{"curva", 0.2},
			{"fraqueza", 0.6},
			{"mao", "abraca"_t},
			{"tique", "calafrio"_t},
			{"voz", Var::dicio({{"tom", 0.95}, {"baixa", 4.0}})}
		})},
		{"resfriado", Var::dicio({
			{"palidez", 0.45},
			{"nariz_vermelho", 1.0},
			{"olho_vermelho", 0.4},
			{"olheira", 0.65},
			{"suor", 0.6},
			{"curva", 0.1},
			{"fraqueza", 0.3},
			{"mao", ""_t},
			{"tique", "espirrar"_t},
			{"voz", Var::dicio({{"tom", 0.93}, {"entupida", 1.0}, {"rouca", 0.45}})}
		})},
		{"disenteria", Var::dicio({
			{"palidez", 0.65},
			{"olhos_fundos", 1.0},
			{"olheira", 0.9},
			{"labio_seco", 1.0},
			{"magreza", 0.5},
			{"suor", 0.25},
			{"curva", 0.38},
			{"fraqueza", 0.75},
			{"mao", "barriga"_t},
			{"tique", "colica"_t},
			{"andar", "miudo"_t},
			{"voz", Var::dicio({{"tom", 1.03}, {"baixa", 7.0}})}
		})},
		{"pneumonia", Var::dicio({
			{"rubor", 0.85},
			{"azulado", 0.75},
			{"suor", 0.8},
			{"olheira", 0.5},
			{"curva", 0.26},
			{"fraqueza", 0.7},
			{"mao", "peito"_t},
			{"tique", "tossir"_t},
			{"andar", "arrastado"_t},
			{"voz", Var::dicio({{"tom", 0.9}, {"rouca", 0.8}, {"baixa", 5.0}})}
		})},
		{"escorbuto", Var::dicio({
			{"palidez", 0.5},
			{"gengiva", 1.0},
			{"manchas", 0.7},
			{"olheira", 0.35},
			{"magreza", 0.4},
			{"curva", 0.1},
			{"fraqueza", 0.5},
			{"mao", ""_t},
			{"tique", "boca"_t},
			{"andar", "arrastado"_t},
			{"voz", Var::dicio({{"tom", 0.97}, {"baixa", 3.0}})}
		})},
		{"amarelao", Var::dicio({
			{"palidez", 1.0},
			{"amarelo", 0.5},
			{"labio_seco", 0.4},
			{"olheira", 0.6},
			{"magreza", 0.35},
			{"curva", 0.16},
			{"fraqueza", 0.85},
			{"mao", ""_t},
			{"tique", "ofegar"_t},
			{"andar", "arrastado"_t},
			{"voz", Var::dicio({{"tom", 0.94}, {"baixa", 6.0}})}
		})},
		{"barriga_dagua", Var::dicio({
			{"barriga", 1.0},
			{"magreza", 0.9},
			{"palidez", 0.4},
			{"amarelo", 0.4},
			{"olho_amarelo", 0.5},
			{"olheira", 0.4},
			{"curva", -0.1},
			{"fraqueza", 0.45},
			{"mao", "apoia"_t},
			{"tique", "ofegar"_t},
			{"andar", "pesado"_t},
			{"voz", Var::dicio({{"tom", 0.96}, {"baixa", 3.0}})}
		})},
		{"beriberi", Var::dicio({
			{"pernas", 1.0},
			{"inchaco", 0.45},
			{"palidez", 0.3},
			{"olheira", 0.3},
			{"curva", 0.06},
			{"fraqueza", 0.8},
			{"mao", ""_t},
			{"tique", "cambalear"_t},
			{"andar", "pisa_algodao"_t},
			{"voz", Var::dicio({{"tom", 0.95}, {"rouca", 0.3}, {"baixa", 2.0}})}
		})},
		{"lazaro", Var::dicio({
			{"manchas", 1.0},
			{"inchaco", 0.75},
			{"sem_sobrancelha", 1.0},
			{"curva", 0.12},
			{"fraqueza", 0.2},
			{"mao", "esconde"_t},
			{"tique", "desviar"_t},
			{"voz", Var::dicio({{"tom", 0.86}, {"rouca", 0.9}, {"baixa", 4.0}})}
		})},
		{"engasgo", Var::dicio({
			{"magreza", 1.0},
			{"olhos_fundos", 0.8},
			{"palidez", 0.4},
			{"labio_seco", 0.5},
			{"olheira", 0.4},
			{"fraqueza", 0.45},
			{"mao", "garganta"_t},
			{"tique", "engolir"_t},
			{"voz", Var::dicio({{"tom", 1.05}, {"rouca", 0.35}, {"baixa", 3.0}})}
		})},
		{"gota", Var::dicio({
			{"dor", 0.9},
			{"rubor", 0.25},
			{"suor", 0.2},
			{"barriga", 0.25},
			{"curva", 0.06},
			{"fraqueza", 0.2},
			{"perna", "gota"_t},
			{"mao", ""_t},
			{"tique", "levantar_o_pe"_t},
			{"andar", "manco"_t},
			{"voz", Var::dicio({{"tom", 1.02}})}
		})},
		{"enchente", Var::dicio({
			{"olho_vermelho", 1.0},
			{"amarelo", 1.3},
			{"olho_amarelo", 0.8},
			{"rubor", 0.4},
			{"suor", 0.7},
			{"labio_seco", 0.6},
			{"olheira", 0.3},
			{"curva", 0.3},
			{"fraqueza", 0.75},
			{"mao", "coxas"_t},
			{"tique", "apertar_a_perna"_t},
			{"andar", "miudo"_t},
			{"voz", Var::dicio({{"tom", 0.95}, {"rouca", 0.35}, {"baixa", 4.0}})}
		})},
		{"reumatismo", Var::dicio({
			{"palidez", 0.35},
			{"dor", 0.55},
			{"olheira", 0.3},
			{"curva", 0.34},
			{"fraqueza", 0.6},
			{"juntas", 1.0},
			{"mao", "cadeiras"_t},
			{"tique", "esfregar_a_junta"_t},
			{"andar", "duro"_t},
			{"voz", Var::dicio({{"tom", 0.98}, {"baixa", 2.0}})}
		})},
		{"luto", Var::dicio({
			{"olho_vermelho", 0.9},
			{"lagrima", 1.0},
			{"olheira", 0.8},
			{"palidez", 0.2},
			{"curva", 0.3},
			{"fraqueza", 0.4},
			{"mao", "peito"_t},
			{"tique", "solucar"_t},
			{"andar", "arrastado"_t},
			{"voz", Var::dicio({{"tom", 0.95}, {"entupida", 0.3}, {"baixa", 6.0}})}
		})},
		{"susto", Var::dicio({
			{"palidez", 0.6},
			{"suor", 0.7},
			{"olho_aberto", 1.0},
			{"tremor", 0.4},
			{"curva", 0.05},
			{"fraqueza", 0.0},
			{"mao", "peito"_t},
			{"tique", "sobressalto"_t},
			{"andar", "apressado"_t},
			{"voz", Var::dicio({{"tom", 1.1}})}
		})},
		{"sem_sono", Var::dicio({
			{"olheira", 1.0},
			{"olho_vermelho", 0.7},
			{"palidez", 0.3},
			{"pesada", 1.0},
			{"curva", 0.16},
			{"fraqueza", 0.35},
			{"mao", ""_t},
			{"tique", "bocejar"_t},
			{"andar", "arrastado"_t},
			{"voz", Var::dicio({{"tom", 0.9}, {"baixa", 3.0}})}
		})},
		{"vozes", Var::dicio({
			{"olho_aberto", 0.6},
			{"olheira", 0.4},
			{"curva", 0.1},
			{"fraqueza", 0.0},
			{"mao", "cabeca"_t},
			{"tique", "escutar"_t},
			{"voz", Var::dicio({{"tom", 1.0}, {"baixa", 8.0}})}
		})},
		{"delirio", Var::dicio({
			{"rubor", 1.0},
			{"suor", 1.0},
			{"olho_vermelho", 0.5},
			{"olho_aberto", 0.5},
			{"amarelo", 0.25},
			{"tremor", 0.7},
			{"curva", 0.14},
			{"fraqueza", 0.5},
			{"mao", ""_t},
			{"tique", "delirar"_t},
			{"andar", "bebado"_t},
			{"voz", Var::dicio({{"tom", 1.05}, {"rouca", 0.3}})}
		})},
		{"bebedeira", Var::dicio({
			{"rubor", 0.6},
			{"nariz_vermelho", 0.8},
			{"olho_vermelho", 0.7},
			{"pesada", 0.7},
			{"suor", 0.3},
			{"curva", 0.1},
			{"fraqueza", 0.2},
			{"mao", ""_t},
			{"tique", "solucinho"_t},
			{"andar", "bebado"_t},
			{"voz", Var::dicio({{"tom", 0.92}, {"rouca", 0.25}})}
		})},
		{"sol", Var::dicio({
			{"rubor", 0.9},
			{"labio_seco", 1.0},
			{"olhos_fundos", 0.7},
			{"magreza", 0.6},
			{"curva", 0.24},
			{"fraqueza", 0.7},
			{"mao", "testa"_t},
			{"tique", "cambalear"_t},
			{"andar", "bebado"_t},
			{"voz", Var::dicio({{"tom", 0.97}, {"rouca", 0.5}, {"baixa", 5.0}})}
		})},
		{"pancada", Var::dicio({
			{"galo", 1.0},
			{"palidez", 0.5},
			{"pesada", 0.35},
			{"curva", 0.14},
			{"fraqueza", 0.3},
			{"mao", "cabeca"_t},
			{"tique", "enjoo"_t},
			{"andar", "bebado"_t},
			{"voz", Var::dicio({{"tom", 0.94}, {"baixa", 4.0}})}
		})},
		{"falta", Var::dicio({
			{"tremor", 1.0},
			{"suor", 1.0},
			{"palidez", 0.55},
			{"olheira", 0.6},
			{"olho_aberto", 0.4},
			{"curva", 0.12},
			{"fraqueza", 0.25},
			{"mao", "abraca"_t},
			{"tique", "calafrio"_t},
			{"andar", "apressado"_t},
			{"voz", Var::dicio({{"tom", 1.02}, {"rouca", 0.3}})}
		})},
		{"corte", Var::dicio({
			{"palidez", 0.5},
			{"suor", 0.4},
			{"dor", 0.7},
			{"curva", 0.2},
			{"fraqueza", 0.25},
			{"ferida", "corte"_t},
			{"mao", "segura"_t},
			{"tique", "gemer"_t},
			{"voz", Var::dicio({{"tom", 1.03}, {"baixa", 1.0}})}
		})},
		{"queimadura", Var::dicio({
			{"rubor", 0.4},
			{"suor", 0.6},
			{"dor", 1.0},
			{"curva", 0.12},
			{"fraqueza", 0.1},
			{"ferida", "queimadura"_t},
			{"mao", "estende"_t},
			{"tique", "soprar"_t},
			{"andar", "apressado"_t},
			{"voz", Var::dicio({{"tom", 1.08}})}
		})},
		{"osso", Var::dicio({
			{"palidez", 0.65},
			{"suor", 0.5},
			{"dor", 0.9},
			{"curva", 0.16},
			{"fraqueza", 0.25},
			{"ferida", "osso"_t},
			{"mao", "segura"_t},
			{"tique", "gemer"_t},
			{"andar", "miudo"_t},
			{"voz", Var::dicio({{"tom", 1.02}, {"baixa", 2.0}})}
		})},
		{"cobra", Var::dicio({
			{"palidez", 0.75},
			{"suor", 0.9},
			{"dor", 0.8},
			{"pesada", 0.5},
			{"labio_seco", 0.4},
			{"curva", 0.26},
			{"fraqueza", 0.7},
			{"ferida", "cobra"_t},
			{"mao", ""_t},
			{"tique", "enjoo"_t},
			{"andar", "manco"_t},
			{"voz", Var::dicio({{"tom", 0.95}, {"rouca", 0.3}, {"baixa", 5.0}})}
		})},
		{"bala", Var::dicio({
			{"palidez", 1.0},
			{"azulado", 0.35},
			{"suor", 0.9},
			{"dor", 1.0},
			{"pesada", 0.4},
			{"curva", 0.42},
			{"fraqueza", 0.9},
			{"ferida", "bala"_t},
			{"mao", "segura"_t},
			{"tique", "gemer"_t},
			{"andar", "arrastado"_t},
			{"voz", Var::dicio({{"tom", 0.92}, {"rouca", 0.4}, {"baixa", 7.0}})}
		})}
	});
	DOS_SINAIS = Var::dicio({
		{"calafrio", Var::dicio({{"tremor", 0.5}, {"suor", 0.35}})},
		{"barriga", Var::dicio({{"curva", 0.1}, {"magreza", 0.15}})},
		{"tosse", Var::dicio({{"azulado", 0.15}})},
		{"gengiva", Var::dicio({{"gengiva", 0.6}})},
		{"palidez", Var::dicio({{"palidez", 0.45}})},
		{"barriga_alta", Var::dicio({{"barriga", 0.5}})},
		{"dormencia", Var::dicio({{"fraqueza", 0.15}})},
		{"engolir", Var::dicio({{"magreza", 0.3}})},
		{"perda", Var::dicio({{"lagrima", 0.5}, {"olho_vermelho", 0.3}})},
		{"aperto", Var::dicio({{"suor", 0.25}})},
		{"noites", Var::dicio({{"olheira", 0.4}})},
		{"bafo", Var::dicio({{"nariz_vermelho", 0.4}, {"rubor", 0.2}})},
		{"galo", Var::dicio({{"galo", 0.8}})},
		{"prato", Var::dicio({{"magreza", 0.3}})},
		{"mao_treme", Var::dicio({{"tremor", 0.5}})},
		{"dedao", Var::dicio({{"dor", 0.2}})},
		{"batata_da_perna", Var::dicio({{"fraqueza", 0.15}})},
		{"agua_suja", Var::dicio({{"olho_vermelho", 0.2}})},
		{"pula_de_junta", Var::dicio({{"juntas", 0.4}})}
	});
	PALAVRAS = Var::lista({"mao"_t, "tique"_t, "andar"_t, "ferida"_t, "perna"_t, "voz"_t});
	SARA = Var::lista({1.0, 0.55, 0.3, 0.12});
	LAVRA = Var::lista({1.0, 1.1, 1.2, 1.3});
}

// e quanto ela cresce sem ele
// O quadro de um doente: a doença, o que ele respondeu e a fase (1 a 3). "quem" faz cada um sofrer do seu jeito.
Var Quadro::de(Tex doenca, Var sinais, Int fase, Tex quem, Flu quanto) {
	if (!QUADROS.has(doenca) || quanto <= 0.0) {
		return Var::dicio({});
	}
	Var base = QUADROS.at(doenca);
	Fixo forca = quanto * (0.7 + 0.15 * fase);  // 0,85 no começo, 1 na segunda fase e 1,15 na última
	Fixo quadro = Var::dicio({{"doenca", doenca}, {"quanto", quanto}});
	for (Tex campo : cada(base)) {
		if (!PALAVRAS.contem(campo)) {
			quadro[campo] = EmOrdem{[&](const Var& o1, const Var& o2) { return o1 * o2; }, Flu(base.at(campo)) * forca, vezes(quem, campo)}.valor();
		}
	}
	for (Tex sinal : cada(sinais)) {
		if (sinais.at(sinal) && DOS_SINAIS.has(sinal)) {
			Var mais = DOS_SINAIS.at(sinal);
			for (Tex campo : cada(mais)) {
				quadro[campo] = minf_(EmOrdem{[&](const Var& o1, const Var& o2) { return o1 + o2; }, Flu(quadro.get(campo, 0.0)), EmOrdem{[&](const Var& o1, const Var& o2) { return o1 * o2; }, Flu(mais.at(campo)) * forca, vezes(quem, campo)}.valor()}.valor(), 1.3);
			}
		}
	}
	for (Var campo : cada(PALAVRAS)) {
		if (base.has(campo)) {
			quadro[campo] = base.at(campo);
		}
	}
	if (quadro.has("voz"_t)) {
		quadro["voz"] = quadro.at("voz").duplicate();  // a tabela é fixa, e na vila em comum quem visita muda o atendimento no lugar
	}
	if (sinais.get("tosse"_t, false) && !Var::lista({"pneumonia"_t, "resfriado"_t}).contem(doenca)) {
		quadro["tique"] = "tossir"_t;
	}
	// Quase bom, o corpo já não dobra nem para: some o passo da doença, e depois o tique.
	if (quanto < 0.5) {
		quadro.erase("andar"_t);
		quadro.erase("mao"_t);
	}
	if (quanto < 0.2) {
		quadro.erase("tique"_t);
	}
	return quadro;
}

// Entre 0,75 e 1,25, sempre o mesmo para a mesma pessoa e o mesmo sinal.
Flu Quadro::vezes(Tex quem, Tex campo) {
	return 0.75 + Var(absi_(hash_(quem + campo)) % 1000) / 2000.0;
}

// Quanto resta da doença "dias" depois da consulta. "sarou" é se o desfecho foi bom.
Flu Quadro::quanto_resta(Int dias, Bol sarou) {
	if (sarou) {
		return (dias < SARA.size() ? Var(SARA.at(dias)) : Var(0.0));
	}
	return LAVRA.at(mini_(dias, LAVRA.size() - 1));
}

// O quadro de alguém da vila hoje, pelo que está escrito no prontuário. "casos" é a lista dos atendimentos dele.
// Antes de a notícia chegar ninguém sabe se o remédio serviu, mas o corpo sabe: o caso pendente conta o desfecho.
Var Quadro::na_vila(Var casos, Var pendente, Var retorno, Int hoje, Tex quem) {
	if (casos.is_empty()) {
		return Var::dicio({});
	}
	Var ultimo = casos.at(-1);
	if (Var::lista({"bicho"_t, "pedido"_t}).contem(ultimo.get("tipo"_t, "doente"_t))) {
		return Var::dicio({});
	}
	Fixo dias = maxi_(0, hoje - Int(ultimo.at("dia")));
	Tex desfecho = (ultimo.at("desfecho") != ""_t ? Var(ultimo.at("desfecho")) : Var(pendente.get("desfecho"_t, ""_t)));
	if (desfecho == "morreu"_t) {
		return Var::dicio({});
	}
	Fixo sarou = Var::lista({"certo"_t, "serviu"_t, "milagre"_t, "outra"_t}).contem(desfecho);
	if (!retorno.is_empty()) {
		sarou = false;
	} else if (!sarou && dias > 6) {  // passou sozinho, ou foi se tratar longe
		return Var::dicio({});
	}
	Int fase = retorno.get("fase"_t, ultimo.get("fase"_t, 1));
	Fixo quadro = de(ultimo.at("doenca"), Var::dicio({}), fase, quem, quanto_resta(dias, sarou));
	if (!quadro.is_empty() && ultimo.get("tipo"_t, ""_t) == "ferida"_t) {
		quadro["curativo"] = true;
	} else if (quadro.is_empty() && ultimo.get("tipo"_t, ""_t) == "ferida"_t && dias <= 9) {
		quadro = Var::dicio({{"doenca", ultimo.at("doenca")}, {"quanto", 0.0}, {"ferida", ultimo.at("doenca")}, {"curativo", true}});
	}
	return quadro;
}

// Depois do remédio: o curativo fica, a dor cede um pouco, e a cor ainda demora a voltar.
Var Quadro::aliviado(Var antes, Tex acao) {
	Fixo quadro = antes.duplicate();
	quadro["curativo"] = acao == "operar"_t;
	for (Tex campo : cada(Var::lista({"suor"_t, "dor"_t, "tremor"_t, "lagrima"_t}))) {
		if (quadro.has(campo)) {
			quadro[campo] *= 0.45;
		}
	}
	if (acao == "ouvir"_t) {  // quem foi ouvido se endireita
		quadro["curva"] = 0.0;
		quadro.erase("mao"_t);
	}
	return quadro;
}

static const Classe::Registro registro_Quadro("quadro", {
	{"de", [](const Args& a) -> Var { return a.size() <= 4 ? Var(Quadro::de(a[0], a[1], a[2], a[3])) : Var(Quadro::de(a[0], a[1], a[2], a[3], a[4])); }},
	{"vezes", [](const Args& a) -> Var { return Var(Quadro::vezes(a[0], a[1])); }},
	{"quanto_resta", [](const Args& a) -> Var { return Var(Quadro::quanto_resta(a[0], a[1])); }},
	{"na_vila", [](const Args& a) -> Var { return Var(Quadro::na_vila(a[0], a[1], a[2], a[3], a[4])); }},
	{"aliviado", [](const Args& a) -> Var { return Var(Quadro::aliviado(a[0], a[1])); }},
}, &Quadro::preparar);

}  // namespace doutor
