// Escrito por ferramentas/gd_para_cpp.py a partir de regras/tempo.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Tempo.h"


namespace doutor {

// A hora do dia, o tempo que faz e os anos que passam.

// As cores do céu em cada hora. Entre duas horas, a cor é misturada.
// "altura" é o ângulo do sol acima do chão, em graus. De noite, quem ilumina é a lua.
Var Tempo::HORAS;
// O que cada tempo faz com a cena. "verde" vai para as plantas.
Var Tempo::TEMPOS;
// Mistura as duas linhas da tabela em volta da hora pedida.
// O relógio da vila anda sozinho: um minuto de verdade é uma hora na vila.
// As horas depois da meia-noite contam 24, 25, 26... até amanhecer, porque ainda são a noite do mesmo dia.
Var Tempo::HORAS_POR_SEGUNDO;
Var Tempo::COMECO;
Var Tempo::ANOITECE;
// quem ainda esperava o doutor vai para casa
Var Tempo::TARDE_DEMAIS;
// duas da madrugada: o jogo avisa que o dia está para virar
Var Tempo::AMANHECE;
// cinco e meia: quem não dormiu vê o outro dia começar
Var Tempo::CONSULTA;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Tempo::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	HORAS = Var::lista({
		Var::dicio({
			{"hora", 0.0},
			{"alto", "0d1530"_t},
			{"horizonte", "26324f"_t},
			{"luz", "9db4e8"_t},
			{"forca", 0.16},
			{"ambiente", "4a5a88"_t},
			{"altura", 50.0}
		}),
		Var::dicio({
			{"hora", 4.8},
			{"alto", "1d2a50"_t},
			{"horizonte", "6a5570"_t},
			{"luz", "9db4e8"_t},
			{"forca", 0.12},
			{"ambiente", "56608a"_t},
			{"altura", 25.0}
		}),
		Var::dicio({
			{"hora", 6.0},
			{"alto", "5f86b0"_t},
			{"horizonte", "f2b27c"_t},
			{"luz", "ffc58a"_t},
			{"forca", 0.42},
			{"ambiente", "c39a86"_t},
			{"altura", 14.0}
		}),
		Var::dicio({
			{"hora", 8.0},
			{"alto", "4f88b8"_t},
			{"horizonte", "dfd9cc"_t},
			{"luz", "ffeed6"_t},
			{"forca", 0.44},
			{"ambiente", "c9b6a0"_t},
			{"altura", 40.0}
		}),
		Var::dicio({
			{"hora", 12.0},
			{"alto", "3f7fbc"_t},
			{"horizonte", "cfdbe0"_t},
			{"luz", "fff6e6"_t},
			{"forca", 0.5},
			{"ambiente", "cbbca8"_t},
			{"altura", 72.0}
		}),
		Var::dicio({
			{"hora", 15.5},
			{"alto", "4f88b8"_t},
			{"horizonte", "e2d6c2"_t},
			{"luz", "ffe6c0"_t},
			{"forca", 0.45},
			{"ambiente", "c9b49a"_t},
			{"altura", 38.0}
		}),
		Var::dicio({
			{"hora", 17.5},
			{"alto", "546a9a"_t},
			{"horizonte", "f08a4a"_t},
			{"luz", "ff9a55"_t},
			{"forca", 0.46},
			{"ambiente", "c08a78"_t},
			{"altura", 11.0}
		}),
		Var::dicio({
			{"hora", 18.6},
			{"alto", "232a54"_t},
			{"horizonte", "8a4a5a"_t},
			{"luz", "b0a0d8"_t},
			{"forca", 0.14},
			{"ambiente", "64587e"_t},
			{"altura", 20.0}
		}),
		Var::dicio({
			{"hora", 24.0},
			{"alto", "0d1530"_t},
			{"horizonte", "26324f"_t},
			{"luz", "9db4e8"_t},
			{"forca", 0.16},
			{"ambiente", "4a5a88"_t},
			{"altura", 50.0}
		})
	});
	TEMPOS = Var::dicio({
		{"estio", Var::dicio({{"verde", 0.35}, {"nevoa", "d3c9ba"_t}, {"longe", 150.0}, {"tinge", "ffffff"_t}, {"sol", 1.0}})},
		{"seca", Var::dicio({{"verde", 0.0}, {"nevoa", "cbb596"_t}, {"longe", 110.0}, {"tinge", "f4e3cd"_t}, {"sol", 1.0}})},
		{"chuva", Var::dicio({{"verde", 0.6}, {"nevoa", "8f97a0"_t}, {"longe", 60.0}, {"tinge", "8d99a8"_t}, {"sol", 0.4}})},
		{"verde", Var::dicio({{"verde", 1.0}, {"nevoa", "cbd6cf"_t}, {"longe", 170.0}, {"tinge", "eef6ff"_t}, {"sol", 1.0}})},
		{"lembranca", Var::dicio({{"verde", 0.3}, {"nevoa", "d9b98a"_t}, {"longe", 45.0}, {"tinge", "e8c48c"_t}, {"sol", 1.1}})},
		{"sangue", Var::dicio({{"verde", 0.2}, {"nevoa", "5a1c1c"_t}, {"longe", 60.0}, {"tinge", "c04038"_t}, {"sol", 0.9}})}
	});
	HORAS_POR_SEGUNDO = Var(1.0) / 60.0;
	COMECO = 7.5;
	ANOITECE = 18.2;
	TARDE_DEMAIS = 26.0;
	AMANHECE = 29.5;
	CONSULTA = 1.0;
}

Var Tempo::ceu(Flu hora) {
	hora = fposmod_(hora, 24.0);
	Fixo i = 0;
	while (HORAS.at(i + 1).at("hora") < hora) {
		i += 1;
	}
	Fixo de = HORAS.at(i);
	Fixo ate = HORAS.at(i + 1);
	Flu t = (hora - de.at("hora")) / (ate.at("hora") - de.at("hora"));
	Fixo agora = Var::dicio({});
	for (Tex campo : cada(de)) {
		if (de.at(campo).e_do_tipo("String")) {
			agora[campo] = Var::color(de.at(campo)).lerp(Var::color(ate.at(campo)), t);
		} else {
			agora[campo] = lerpf_(de.at(campo), ate.at(campo), t);
		}
	}
	return agora;
}

// o menos que uma consulta gasta do dia, em horas
// Cada doente leva um pedaço do dia. O último sai no fim da tarde.
Flu Tempo::hora_do_dia(Int atendidos, Int total) {
	return lerpf_(7.5, 17.4, clampf_(Flu(atendidos) / total, 0.0, 1.0));
}

// A Grande Seca foi de 1877 a 1880. Antes de o ano virar, chuva é notícia rara:
// uma trovoada por semana, que não salva a roça. O dia seguinte ainda amanhece com alguma folha.
Tex Tempo::tempo_do_dia(Int dia, Int ano) {
	if (ano >= 1880) {
		return Var::lista({"verde"_t, "verde"_t, "chuva"_t}).at(dia % 3);
	}
	if (Var(dia % 7) == 6) {
		return "chuva"_t;
	}
	return (dia <= 3 || Var(dia % 7) == 0 ? Var("estio"_t) : Var("seca"_t));
}

Bol Tempo::de_noite(Flu hora) {
	return hora < 5.5 || hora > 18.2;
}

// De noite ninguém diz "bom dia".
Tex Tempo::saudar(Tex frase, Flu hora) {
	if (!de_noite(hora)) {
		return frase;
	}
	if (frase.begins_with("Dia, "_t)) {
		frase = "Noite, "_t + frase.trim_prefix("Dia, "_t);
	}
	return frase.replace("Bom dia"_t, "Boa noite"_t).replace("Boa tarde"_t, "Boa noite"_t);
}

static const Classe::Registro registro_Tempo("tempo", {
	{"ceu", [](const Args& a) -> Var { return Var(Tempo::ceu(a[0])); }},
	{"hora_do_dia", [](const Args& a) -> Var { return Var(Tempo::hora_do_dia(a[0], a[1])); }},
	{"tempo_do_dia", [](const Args& a) -> Var { return Var(Tempo::tempo_do_dia(a[0], a[1])); }},
	{"de_noite", [](const Args& a) -> Var { return Var(Tempo::de_noite(a[0])); }},
	{"saudar", [](const Args& a) -> Var { return Var(Tempo::saudar(a[0], a[1])); }},
}, &Tempo::preparar);

}  // namespace doutor
