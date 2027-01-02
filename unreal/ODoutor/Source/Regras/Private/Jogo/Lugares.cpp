// Escrito por ferramentas/gd_para_cpp.py a partir de regras/lugares.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Lugares.h"

#include "Jogo/Andancas.h"
#include "Jogo/Passatempos.h"
#include "Jogo/Trem.h"

namespace doutor {

// Os lugares abertos em volta das vilas. O mapa constrói, o minimapa desenha o
// ícone, e "textos/vila.json" conta o que você vê ao chegar.

// "raio" é o espaço que o mato deixa livre, em metros.
Var Lugares::LISTA;
// Quem ou o que espera num ponto certo. O que cada um diz está em "textos/sertao.json".
Var Lugares::ACHADOS;
// Um pedaço de chão limpo para cada encontro no mato, na ordem: o toco da Caipora, o canto da Comadre,
// a moça da estrada, a mãe-da-lua, o corpo-seco e o Labatut.
Var Lugares::CLAREIRAS;
// Quem conta causo longe da vila e só fica na rua de dia.
Var Lugares::CONTADORES;
// As casas de fé. Quem mora em cada uma e o que se conversa está em "textos/jornada.json".
// A Constituição de 1824 deixava crer em tudo, contanto que a casa não parecesse templo: por isso todas parecem casas.
Var Lugares::SAGRADOS;
// O que há na capital além da rua, e o chão guardado para as lojas de lá e de Barra das Almas.
Var Lugares::CAPITAL;
Var Lugares::RESERVADOS;
// A roça do doutor, entre o açude e a roça velha: x, z, largura e comprimento.
Var Lugares::LAVOURA;
// Por onde a boiada sai do curral. Um pé de pau ali seguraria a fila.
Var Lugares::CURRAL;
// A Câmara Municipal, a leste da vila, e o largo onde cada governo levanta a sua obra.
Var Lugares::PODER;
// Onde moram os coronéis de fora. O giro é para onde a casa olha: sempre para a estrada.
Var Lugares::CASAS_GRANDES;
Var Lugares::RIO;
// o rio corta a estrada antes de Barra das Almas
Var Lugares::MARGEM;
// metros do meio do rio até a beira
Var Lugares::TRILHA;
// a que distância da rua principal passam as trilhas
Var Lugares::TRAVESSAS;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Lugares::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	LISTA = Var::dicio({
		{"acude", Var::dicio({{"centro", Var::vector3(-46, 0, -5)}, {"raio", 12.0}})},
		{"roca", Var::dicio({{"centro", Var::vector3(-46, 0, 26)}, {"raio", 10.0}})},
		{"cemiterio", Var::dicio({{"centro", Var::vector3(-46, 0, -32)}, {"raio", 9.0}})},
		{"feira", Var::dicio({{"centro", Var::vector3(46, 0, 25)}, {"raio", 12.0}})},
		{"curral", Var::dicio({{"centro", Var::vector3(46, 0, -9)}, {"raio", 11.0}})},
		{"lajedo", Var::dicio({{"centro", Var::vector3(-22, 0, 130)}, {"raio", 9.0}})},
		{"arraial", Var::dicio({{"centro", Var::vector3(34, 0, 215)}, {"raio", 15.0}})},
		{"mina", Var::dicio({{"centro", Var::vector3(22, 0, 269)}, {"raio", 9.0}})}
	});
	ACHADOS = Var::dicio({
		{"aroeira", Var::vector3(28, 0, 35)},
		{"cumaru", Var::vector3(-29, 0, 37)},
		{"mamona", Var::vector3(-33, 0, 5)},
		{"trombeta", Var::vector3(-33, 0, -30)},
		{"quirino", Var::vector3(-14, 0, 126)},
		{"bernarda", Var::vector3(15, 0, 265)},
		{"anselmo", Var::vector3(29, 0, 217)}
	});
	CLAREIRAS = Var::lista({
		Var::vector3(-22, 0, 45),
		Var::vector3(50, 0, -34),
		Var::vector3(3.6, 0, 64),
		Var::vector3(-24, 0, 138),
		Var::vector3(-9, 0, 200),
		Var::vector3(-30, 0, 282)
	});
	CONTADORES = Var::dicio({
		{"Zeferino", Var::vector3(-5, 0, 51)},
		{"Donana", Var::vector3(-5, 0, 133)},
		{"Zabele", Var::vector3(5, 0, 184)},
		{"Amalia", Var::vector3(-4.6, 0, 258)}
	});
	SAGRADOS = Var::dicio({
		{"crentes", Var::vector3(30, 0, 118)},
		{"terreiro", Var::vector3(-40, 0, 258)},
		{"velas", Var::vector3(38, 0, 290)},
		{"aldeia", Var::vector3(-38, 0, 372)},
		{"mesa", Var::vector3(-38, 0, 552)},
		{"alufa", Var::vector3(38, 0, 580)}
	});
	CAPITAL = Var::dicio({
		{"abarracamento", Var::dicio({{"centro", Var::vector3(-40, 0, 516)}, {"raio", 13.0}})},
		{"passeio", Var::dicio({{"centro", Var::vector3(38, 0, 548)}, {"raio", 13.0}})},
		{"junta", Var::dicio({{"centro", Var::vector3(0, 0, 578)}, {"raio", 12.0}})},
		{"farol", Var::dicio({{"centro", Var::vector3(44, 0, 604)}, {"raio", 5.0}})}
	});
	RESERVADOS = Var::lista({
		Var::lista({Var::vector3(24, 0, 512), 12.0}),
		Var::lista({Var::vector3(22, 0, 400), 10.0}),
		Var::lista({Var::vector3(-16, 0, 70), 5.0}),
		Var::lista({Var::vector3(-45, 0, 430), 4.0})
	});
	LAVOURA = Var::rect2(-54.5, 7.4, 15.0, 7.2);
	CURRAL = Var::rect2(31.0, -18.0, 6.0, 21.0);
	PODER = Var::dicio({
		{"camara", Var::dicio({{"centro", Var::vector3(31, 0, -37)}, {"raio", 10.0}})},
		{"obra", Var::dicio({{"centro", Var::vector3(43, 0, -38.5)}, {"raio", 5.5}})}
	});
	CASAS_GRANDES = Var::dicio({
		{"Teodorico", Var::dicio({{"centro", Var::vector3(24, 0, 142)}, {"giro", Var(-PI_) / 2}})},
		{"Hermengarda", Var::dicio({{"centro", Var::vector3(-24, 0, 274)}, {"giro", PI_ / 2}})},
		{"Florencio", Var::dicio({{"centro", Var::vector3(-26, 0, 412)}, {"giro", PI_ / 2}})}
	});
	RIO = 357.0;
	MARGEM = 4.5;
	TRILHA = 37.0;
	TRAVESSAS = Var::lista({-19.75, 14.5});
}

// as ruas que ligam a vila às trilhas
// O mapa já é sorteado há muitas versões. Tirar pontos do sorteio mudaria tudo de lugar;
// por isso o que caiu aqui continua sorteado, e só não é desenhado.
Bol Lugares::na_lavoura(Var ponto) {
	return LAVOURA.has_point(Var::vector2(ponto.at("x"), ponto.at("z")));
}

// Onde o mato sorteado não é desenhado: a lavoura, os lugares para explorar e os passatempos de rua.
Bol Lugares::sem_mato(Var ponto) {
	return na_lavoura(ponto) || Andancas::ocupa(ponto) || Passatempos::ocupa(ponto);
}

Bol Lugares::livre(Var ponto) {
	for (Tex id : cada(LISTA)) {
		if (ponto.distance_to(LISTA.at(id).at("centro")) < LISTA.at(id).at("raio")) {
			return false;
		}
	}
	for (Var onde : cada(ACHADOS.values() + CONTADORES.values() + CLAREIRAS)) {
		if (ponto.distance_to(onde) < 3.5) {
			return false;
		}
	}
	for (Var onde : cada(SAGRADOS.values())) {
		if (ponto.distance_to(onde) < 9.0) {
			return false;
		}
	}
	for (Var lugar : cada(CAPITAL.values())) {
		if (ponto.distance_to(lugar.at("centro")) < lugar.at("raio")) {
			return false;
		}
	}
	for (Var item : cada(RESERVADOS)) {
		if (ponto.distance_to(item.at(0)) < item.at(1)) {
			return false;
		}
	}
	for (Var lugar : cada(PODER.values())) {
		if (ponto.distance_to(lugar.at("centro")) < lugar.at("raio")) {
			return false;
		}
	}
	for (Var casa : cada(CASAS_GRANDES.values())) {
		if (ponto.distance_to(casa.at("centro")) < 14.0) {
			return false;
		}
	}
	if (CURRAL.has_point(Var::vector2(ponto.at("x"), ponto.at("z")))) {
		return false;
	}
	if (!Trem::livre(ponto)) {
		return false;
	}
	if (absf_(ponto.at("z") - RIO) < (MARGEM + 1.5) || ponto.at("z") > 590) {
		return false;
	}
	if (ponto.at("z") > 498 && absf_(ponto.at("x")) < 34) {  // as ruas de Fortaleza
		return false;
	}
	if (ponto.at("z") > 32 || absf_(ponto.at("x")) > (TRILHA + 2)) {
		return true;
	}
	return absf_(absf_(ponto.at("x")) - TRILHA) > 2.2 && TRAVESSAS.all(funcao([=](Flu z) -> Var { return absf_(ponto.at("z") - z) > 2.2; }));
}

static const Classe::Registro registro_Lugares("lugares", {
	{"na_lavoura", [](const Args& a) -> Var { return Var(Lugares::na_lavoura(a[0])); }},
	{"sem_mato", [](const Args& a) -> Var { return Var(Lugares::sem_mato(a[0])); }},
	{"livre", [](const Args& a) -> Var { return Var(Lugares::livre(a[0])); }},
}, &Lugares::preparar);

}  // namespace doutor
