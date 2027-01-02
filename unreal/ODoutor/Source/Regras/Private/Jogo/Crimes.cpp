// Escrito por ferramentas/gd_para_cpp.py a partir de regras/crimes.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Crimes.h"


namespace doutor {

// Os crimes, as acusações que eles deixam e o preço de um soldado. Só contas: a rua fica em vila/perigo.gd.
// 
// De qualquer parte do jogo:
// Partida.cometer("roubo", "Rita", visto)     o médico fez, e "visto" diz se alguém estava olhando
// Partida.levantar_suspeita(15, "imposto")    só a polícia, sem mexer em honra e fama

// O que cada um custa quando alguém vê.
Var Crimes::LISTA;
// "queixa" é a que ninguém sabe dizer qual é: fica por último e não aparece na tela.
Var Crimes::TODOS;
// Estes deixam falta. Mesmo sem testemunha, o dono percebe e se queixa: um terço da suspeita.
Var Crimes::DEIXAM_FALTA;
Var Crimes::TESTEMUNHA;
// metros: até aqui alguém vê
// O suborno, por estrelas. O índice é o nível de procurado, de 0 a 3.
Var Crimes::PRECO;
Var Crimes::ACEITA;
// de cada cem soldados, quantos pegam
Var Crimes::LEMBRA;
// dias em que um suborno ainda encarece o próximo
Var Crimes::MAIS_CARO;
// cada um soma metade do preço
Var Crimes::DESCONFIA;
// e tira dez pontos da chance
Var Crimes::POR_CARISMA;
Var Crimes::PISTA;
// metros: quem está mais perto que isto vê as moedas mudarem de mão
Var Crimes::RENDE_DA_CASA;
// moedas numa casa vazia
Var Crimes::RENDE_DO_BOLSO;
// e no bolso de quem caiu
Var Crimes::DIAS_ENTRE_ROUBOS;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Crimes::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	LISTA = Var::dicio({
		{"briga", Var::dicio({{"suspeita", 30}, {"honra", -5}, {"fama", -3}})},
		{"destruicao", Var::dicio({{"suspeita", 15}, {"honra", -3}, {"fama", -2}})},
		{"roubo", Var::dicio({{"suspeita", 25}, {"honra", -10}, {"fama", -4}})},
		{"suborno", Var::dicio({{"suspeita", 20}, {"honra", -4}, {"fama", -2}})},
		{"maus_tratos", Var::dicio({{"suspeita", 15}, {"honra", -6}, {"fama", -4}})}
	});
	TODOS = Var::lista({
		"charlatanismo"_t,
		"roubo"_t,
		"briga"_t,
		"destruicao"_t,
		"maus_tratos"_t,
		"suborno"_t,
		"invasao"_t,
		"imposto"_t,
		"capoeira"_t,
		"pijama"_t,
		"queixa"_t
	});
	DEIXAM_FALTA = Var::lista({"roubo"_t, "destruicao"_t});
	TESTEMUNHA = 12.0;
	PRECO = Var::lista({0, 12, 25, 45});
	ACEITA = Var::lista({0, 75, 60, 45});
	LEMBRA = 10;
	MAIS_CARO = 0.5;
	DESCONFIA = 10;
	POR_CARISMA = 3;
	PISTA = 8.0;
	RENDE_DA_CASA = Var::vector2i(4, 12);
	RENDE_DO_BOLSO = Var::vector2i(1, 6);
	DIAS_ENTRE_ROUBOS = 10;
}

// a mesma casa não junta moedas de um dia para o outro
// O que cobrar por um crime, visto ou não. A honra é de quem sabe o que fez: não depende de plateia.
Var Crimes::custo(Tex crime, Bol visto) {
	Var ficha = LISTA.at(crime);
	if (visto) {
		return ficha;
	}
	return Var::dicio({{"suspeita", (DEIXAM_FALTA.contem(crime) ? Var(floori_(ficha.at("suspeita") / 3.0)) : Var(0))}, {"honra", ficha.at("honra")}, {"fama", 0}});
}

// Da acusação que mais pesa para a que menos pesa. A queixa sem nome não entra.
Var Crimes::nomes(Var acusacoes) {
	Var lista = Var::lista({});
	lista.assign(TODOS.filter(funcao([=](Tex crime) -> Var { return crime != "queixa"_t && acusacoes.get(crime, 0) > 0; })));
	lista.sort_custom(funcao([=](Tex a, Tex b) -> Var {
		if (acusacoes.at(a) == acusacoes.at(b)) {
			return TODOS.find(a) < TODOS.find(b);  // sort_custom não garante a ordem dos empates
		}
		return acusacoes.at(a) > acusacoes.at(b);
	}));
	return lista;
}

// A que o soldado lê.
Tex Crimes::principal(Var acusacoes) {
	Fixo lista = nomes(acusacoes);
	return (lista.is_empty() ? Var("queixa"_t) : Var(lista.at(0)));
}

// "recentes" é quantos subornos deram certo nos últimos LEMBRA dias: a notícia corre no quartel.
Int Crimes::preco_do_suborno(Int estrelas, Int recentes) {
	return roundi_(PRECO.at(clampi_(estrelas, 1, 3)) * (1.0 + MAIS_CARO * recentes));
}

Int Crimes::chance_de_suborno(Int estrelas, Int recentes, Int carisma) {
	return clampi_(ACEITA.at(clampi_(estrelas, 1, 3)) - DESCONFIA * recentes + POR_CARISMA * (carisma - 1), 10, 95);
}

static const Classe::Registro registro_Crimes("crimes", {
	{"custo", [](const Args& a) -> Var { return Var(Crimes::custo(a[0], a[1])); }},
	{"nomes", [](const Args& a) -> Var { return Var(Crimes::nomes(a[0])); }},
	{"principal", [](const Args& a) -> Var { return Var(Crimes::principal(a[0])); }},
	{"preco_do_suborno", [](const Args& a) -> Var { return Var(Crimes::preco_do_suborno(a[0], a[1])); }},
	{"chance_de_suborno", [](const Args& a) -> Var { return Var(Crimes::chance_de_suborno(a[0], a[1], a[2])); }},
}, &Crimes::preparar);

}  // namespace doutor
