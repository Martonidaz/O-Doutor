// Escrito por ferramentas/gd_para_cpp.py a partir de regras/prosa.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Prosa.h"


namespace doutor {

// As contas de uma conversa: os jeitos de falar, a paciência de quem espera e o que fica de cada um.
// Só números, para dar para testar sem abrir o jogo. Quem sorteia e guarda é regras/partida.gd.

Var Prosa::JEITOS;
// O que cada jeito faz com a afinidade, dê certo ou não. Uma conversa pode somar mais em cima disto.
Var Prosa::PESA;
// O que se ganha e se perde numa conversa solta, sem assunto marcado.
Var Prosa::SOLTA;
Var Prosa::PERDAO;
// quanto volta quando a desculpa é aceita
Var Prosa::DIAS_ENTRE_PEDIDOS;
// amigo ajuda, mas não todo dia
Var Prosa::MENTIRA_DESCOBERTA;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Prosa::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	JEITOS = Var::lista({"convencer"_t, "mentir"_t, "intimidar"_t, "ignorar"_t});
	PESA = Var::dicio({
		{"convencer", Var::dicio({{"sim", 3}, {"nao", -1}})},
		{"mentir", Var::dicio({{"sim", 4}, {"nao", -10}})},
		{"intimidar", Var::dicio({{"sim", -12}, {"nao", -16}})},
		{"ignorar", Var::dicio({{"sim", -4}, {"nao", -4}})}
	});
	SOLTA = Var::dicio({
		{"convencer", Var::dicio({{"sim", Var::dicio({{"fama", 2}})}, {"nao", Var::dicio({})}})},
		{"mentir", Var::dicio({
			{"sim", Var::dicio({{"fama", 4}, {"honra", -2}})},
			{"nao", Var::dicio({{"fama", -3}, {"honra", -2}})}
		})},
		{"intimidar", Var::dicio({
			{"sim", Var::dicio({{"dinheiro", 5}, {"honra", -6}})},
			{"nao", Var::dicio({{"honra", -4}, {"fama", -2}})}
		})}
	});
	PERDAO = 20;
	DIAS_ENTRE_PEDIDOS = 5;
	MENTIRA_DESCOBERTA = -25;
}

// de afinidade, quando a mentira aparece dias depois
// De 5 a 95: nada é certo, e nada é impossível. "fala" é a chance de convencer, que vem da oratória e da fama.
// "medo" é a de intimidar. Quem gosta de você escuta mais, e um amigo não tem medo de você.
// "resiste" é o quanto esta pessoa é difícil para este jeito: vem de regras/dificuldade.gd.
Int Prosa::chance(Tex jeito, Int fala, Int medo, Int afinidade, Int resiste) {
	Fixo conta = 100;
	if (const Var caso_ = jeito; true) {
		if (caso_ == "convencer"_t) {
			conta = fala + roundi_(afinidade / 5.0);
		} else if (caso_ == "mentir"_t) {
			conta = fala + roundi_(afinidade / 10.0);
		} else if (caso_ == "intimidar"_t) {
			conta = medo - roundi_(maxi_(0, afinidade) / 5.0);
		} else {
			return 100;  // ignorar não depende de sorte
		}
	}
	return clampi_(conta - resiste, 5, 95);
}

// Quantos segundos a pessoa espera a sua resposta, depois de acabar de falar. Um amigo espera mais.
Flu Prosa::paciencia(Tex texto, Int afinidade) {
	return clampf_(12.0 + texto.length() / 15.0 + afinidade / 10.0, 10.0, 40.0);
}

static const Classe::Registro registro_Prosa("prosa", {
	{"chance", [](const Args& a) -> Var { return a.size() <= 4 ? Var(Prosa::chance(a[0], a[1], a[2], a[3])) : Var(Prosa::chance(a[0], a[1], a[2], a[3], a[4])); }},
	{"paciencia", [](const Args& a) -> Var { return Var(Prosa::paciencia(a[0], a[1])); }},
}, &Prosa::preparar);

}  // namespace doutor
