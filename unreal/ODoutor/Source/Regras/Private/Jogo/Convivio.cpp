// Escrito por ferramentas/gd_para_cpp.py a partir de regras/convivio.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Convivio.h"


namespace doutor {

// Como a vila recebe o médico em casa: as contas de intimidade, horário e reputação.
// Só números e listas, para dar para testar sem abrir o jogo.

// Quanto cada período do dia pesa na porta. Chamar de madrugada custa caro até para um conhecido.
Var Convivio::PESO_DA_HORA;
Var Convivio::COMECO_DO_SERAO;
Var Convivio::HORA_POR_VISITA;
// depois do último doente, cada casa visitada gasta 48 minutos
Var Convivio::FIM_DO_SERAO;
// Os degraus da afinidade, do pior ao melhor, e o menor número de cada um. Vão de -100 a 100.
Var Convivio::DEGRAUS;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Convivio::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	PESO_DA_HORA = Var::dicio({{"manha", 0}, {"tarde", 0}, {"noite", -10}, {"madrugada", -45}});
	COMECO_DO_SERAO = 19.2;
	HORA_POR_VISITA = 0.8;
	FIM_DO_SERAO = 23.6;
	DEGRAUS = Var::dicio({{"inimigo", -100}, {"estranho", -15}, {"conhecido", 15}, {"amigo", 45}, {"compadre", 75}});
}

Tex Convivio::periodo(Flu hora) {
	if (hora < 11.0) {
		return "manha"_t;
	}
	if (hora <= 18.2) {
		return "tarde"_t;
	}
	return (hora < 21.5 ? Var("noite"_t) : Var("madrugada"_t));
}

Flu Convivio::hora_do_serao(Int visitas) {
	return minf_(COMECO_DO_SERAO + HORA_POR_VISITA * visitas, FIM_DO_SERAO);
}

// O que a pessoa sente por você em uma palavra.
Tex Convivio::nivel(Int intimidade) {
	Fixo degrau = "inimigo"_t;
	for (Tex nome : cada(DEGRAUS)) {
		if (intimidade >= DEGRAUS.at(nome)) {
			degrau = nome;
		}
	}
	return degrau;
}

// "amigo" ou mais: vale para amigo e para compadre.
Bol Convivio::alcanca(Int intimidade, Tex degrau) {
	return intimidade >= DEGRAUS.at(degrau);
}

// A soma que decide a porta. A intimidade pesa inteira; a fama e a honra são só o que se ouviu dizer.
Int Convivio::acolhida(Int intimidade, Int jeito, Int fama, Int honra, Tex quando) {
	return intimidade + jeito + roundi_(Var(fama - 50) / 2.5) + roundi_(honra / 10.0) + Int(PESO_DA_HORA.at(quando));
}

Tex Convivio::reacao(Int soma) {
	if (soma >= 30) {
		return "convida"_t;
	}
	return (soma >= 0 ? Var("porta"_t) : Var("frio"_t));
}

// Uma vez ou outra a pessoa está em casa e não ouve. A conta é fixa: chamar de novo não muda a sorte.
Bol Convivio::ocupado(Tex id, Int dia, Tex quando) {
	return Var(absi_(hash_("%s %d %s"_t % Var::lista({id, dia, quando}))) % 100) < 22;
}

// As cenas que podem acontecer agora nesta casa, ainda não vividas. As da própria pessoa vêm primeiro.
Var Convivio::cenas_para(Var cenas, Tex id, Tex como, Tex quando, Var marcas, Var vividas) {
	Fixo servem = cenas.filter(funcao([=](Var cena) -> Var {
		return cena.at("como") == como && cena.get("quem"_t, id) == id && !vividas.contem(cena.at("id")) && cena.get("quando"_t, Var::lista({quando})).contem(quando) && !marcas.contem(cena.get("senao"_t, ""_t));
	}));
	Fixo proprias = servem.filter(funcao([=](Var cena) -> Var { return cena.has("quem"_t); }));
	return (proprias.is_empty() ? Var(servem) : Var(proprias));
}

Var Convivio::favor_de(Var favores, Tex id, Int intimidade, Var marcas, Var feitos) {
	for (Var favor : cada(favores)) {
		if (favor.at("quem") == id && !feitos.contem(favor.at("id")) && intimidade >= Int(favor.get("intimidade"_t, 8)) && !marcas.contem(favor.get("senao"_t, ""_t))) {
			return favor;
		}
	}
	return Var::dicio({});
}

static const Classe::Registro registro_Convivio("convivio", {
	{"periodo", [](const Args& a) -> Var { return Var(Convivio::periodo(a[0])); }},
	{"hora_do_serao", [](const Args& a) -> Var { return Var(Convivio::hora_do_serao(a[0])); }},
	{"nivel", [](const Args& a) -> Var { return Var(Convivio::nivel(a[0])); }},
	{"alcanca", [](const Args& a) -> Var { return Var(Convivio::alcanca(a[0], a[1])); }},
	{"acolhida", [](const Args& a) -> Var { return Var(Convivio::acolhida(a[0], a[1], a[2], a[3], a[4])); }},
	{"reacao", [](const Args& a) -> Var { return Var(Convivio::reacao(a[0])); }},
	{"ocupado", [](const Args& a) -> Var { return Var(Convivio::ocupado(a[0], a[1], a[2])); }},
	{"cenas_para", [](const Args& a) -> Var { return Var(Convivio::cenas_para(a[0], a[1], a[2], a[3], a[4], a[5])); }},
	{"favor_de", [](const Args& a) -> Var { return Var(Convivio::favor_de(a[0], a[1], a[2], a[3], a[4])); }},
}, &Convivio::preparar);

}  // namespace doutor
