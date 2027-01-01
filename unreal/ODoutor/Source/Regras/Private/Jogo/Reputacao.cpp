// Escrito por ferramentas/gd_para_cpp.py a partir de regras/reputacao.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Reputacao.h"


namespace doutor {

// O que a vila pensa do doutor, e o que isso muda: preços, doentes na porta, porteiras e o peso de cada consulta.
// Honra é o que você fez. Fama é o que se ouviu dizer.

Var Reputacao::QUERIDO;
// de fama
Var Reputacao::FALADO;
// daqui para baixo, o povo evita o consultório
Var Reputacao::POR_PERGUNTA;
// minutos de consulta
Var Reputacao::POR_EXAME;
Var Reputacao::DEPRESSA;
// até aqui, a vila diz que o doutor nem olhou
Var Reputacao::DEMORADO;
// daqui para cima, a fila reclama
Var Reputacao::CASOS_PARA_JULGAR;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Reputacao::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	QUERIDO = 70;
	FALADO = 25;
	POR_PERGUNTA = 10;
	POR_EXAME = 15;
	DEPRESSA = 10;
	DEMORADO = 45;
	CASOS_PARA_JULGAR = 5;
}

// antes disso ninguém sabe se o doutor acerta
// O nome que a vila dá a quem você é. A chave está em textos/vila.json.
Tex Reputacao::nome(Int honra, Int fama) {
	if (fama >= 60) {
		return (honra >= 15 ? Var("respeitado"_t) : Var((honra <= -15 ? Var("charlatao"_t) : Var("famoso"_t))));
	}
	if (honra >= 15) {
		return "discreto"_t;
	}
	return (honra <= -15 || fama <= FALADO ? Var("malvisto"_t) : Var("comum"_t));
}

// Quem é querido ganha 5% de desconto. De quem tem má honra se cobra 15% a mais: é o preço da desconfiança.
Int Reputacao::preco(Int moedas, Int honra, Int fama) {
	Fixo vezes = 1.0 - (fama >= QUERIDO ? Var(0.05) : Var(0.0)) + (honra <= -30 ? Var(0.15) : Var(0.0));
	return maxi_(mini_(moedas, 1), roundi_(moedas * vezes));
}

// A mais ou a menos na fila de amanhã.
Int Reputacao::doentes(Int fama) {
	return (fama >= QUERIDO ? Var(1) : Var((fama <= FALADO ? Var(-1) : Var(0))));
}

// De -5 a 5: a palavra de quem é honrado pesa mais.
Int Reputacao::palavra(Int honra) {
	return clampi_(roundi_(honra / 10.0), -5, 5);
}

// --- O ritmo da consulta -------------------------------------------------------
Int Reputacao::minutos(Int perguntas, Int exames) {
	return POR_PERGUNTA * perguntas + POR_EXAME * exames;
}

Tex Reputacao::ritmo(Int quantos) {
	if (quantos <= DEPRESSA) {
		return "depressa"_t;
	}
	return (quantos >= DEMORADO ? Var("devagar"_t) : Var("normal"_t));
}

// O que o ritmo soma à notícia do caso. Acertar depressa é fama. Errar depressa é descaso.
// Quem demorou e errou ao menos tentou, mas a fila contou os minutos.
Var Reputacao::peso(Tex desfecho, Tex como) {
	if (como == "depressa"_t) {
		return (desfecho == "certo"_t ? Var(Var::dicio({{"honra", 0}, {"fama", 3}})) : Var((desfecho == "errado"_t ? Var(Var::dicio({{"honra", -3}, {"fama", -3}})) : Var(Var::dicio({{"honra", 0}, {"fama", 0}})))));
	}
	if (como == "devagar"_t) {
		return Var::dicio({{"honra", (Var::lista({"certo"_t, "errado"_t}).contem(desfecho) ? Var(2) : Var(0))}, {"fama", -1}});
	}
	return Var::dicio({{"honra", 0}, {"fama", 0}});
}

// A marca que a história guarda no fim: "mao_certa", "mao_errada" ou "" para quem ficou no meio.
Tex Reputacao::mao(Int acertos, Int tratados) {
	if (tratados < CASOS_PARA_JULGAR) {
		return ""_t;
	}
	Fixo parte = Flu(acertos) / tratados;
	return (parte >= 0.75 ? Var("mao_certa"_t) : Var((parte <= 0.4 ? Var("mao_errada"_t) : Var(""_t))));
}

static const Classe::Registro registro_Reputacao("reputacao", {
	{"nome", [](const Args& a) -> Var { return Var(Reputacao::nome(a[0], a[1])); }},
	{"preco", [](const Args& a) -> Var { return Var(Reputacao::preco(a[0], a[1], a[2])); }},
	{"doentes", [](const Args& a) -> Var { return Var(Reputacao::doentes(a[0])); }},
	{"palavra", [](const Args& a) -> Var { return Var(Reputacao::palavra(a[0])); }},
	{"minutos", [](const Args& a) -> Var { return Var(Reputacao::minutos(a[0], a[1])); }},
	{"ritmo", [](const Args& a) -> Var { return Var(Reputacao::ritmo(a[0])); }},
	{"peso", [](const Args& a) -> Var { return Var(Reputacao::peso(a[0], a[1])); }},
	{"mao", [](const Args& a) -> Var { return Var(Reputacao::mao(a[0], a[1])); }},
}, &Reputacao::preparar);

}  // namespace doutor
