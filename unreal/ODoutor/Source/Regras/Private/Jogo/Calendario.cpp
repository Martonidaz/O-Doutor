// Escrito por ferramentas/gd_para_cpp.py a partir de regras/calendario.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Calendario.h"


namespace doutor {

// A folhinha do jogo. Cada dia é um número só, e assim somar um dia é somar 1.
// O computador conta os dias a partir de 1º de janeiro de 1970. Antes disso, o número é negativo.

Var Calendario::SEGUNDOS_POR_DIA;
// 24 horas x 60 minutos x 60 segundos
// 20 de março de 1878, o dia seguinte ao de São José. Diz o povo que, sem chuva em São José,
// o ano é de seca. No jogo, a chuva só volta em outro São José, o de 1880.
Var Calendario::INICIO;
Var Calendario::SEM_DATA;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Calendario::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	SEGUNDOS_POR_DIA = 86400;
	INICIO = -33524;
	SEM_DATA = 0;
}

// De "1880-06-23" para o número do dia.
Int Calendario::ler(Tex texto) {
	return Int(Time::get_unix_time_from_datetime_string(texto)) / SEGUNDOS_POR_DIA;
}

// Do número para {"year", "month", "day", "weekday"}. O Godot já sabe dos anos bissextos.
Var Calendario::partes(Int data) {
	return Time::get_date_dict_from_unix_time(data * SEGUNDOS_POR_DIA);
}

// Dia, mês e ano, como se escreve no Brasil. %02d põe um zero na frente quando falta.
Tex Calendario::escrever(Int data) {
	Fixo hoje = partes(data);
	return "%02d/%02d/%d"_t % Var::lista({hoje.at("day"), hoje.at("month"), hoje.at("year")});
}

// De 7.5 para "07:30". A parte depois da vírgula é um pedaço de hora: 0,5 x 60 = 30 minutos.
Tex Calendario::escrever_hora(Flu hora) {
	Fixo minutos = posmod_(Int(hora * 60), Var(24) * 60);
	return "%02d:%02d"_t % Var::lista({minutos / 60, minutos % 60});
}

// Uma partida guardada antes de haver folhinha: parte da última cena vivida que tem data.
Int Calendario::recontar(Var cenas, Var marcas, Int dia) {
	Fixo data = Var(INICIO + dia) - 1;
	for (Var cena : cada(cenas)) {
		if (cena.has("data"_t) && marcas.contem("cena_"_t + Tex(cena.at("id")))) {
			data = EmOrdem{[&](const Var& o1, const Var& o2) { return o1 + o2; }, ler(cena.at("data")), maxi_(0, dia - Int(cena.at("dia")))}.valor();
		}
	}
	return data;
}

static const Classe::Registro registro_Calendario("calendario", {
	{"ler", [](const Args& a) -> Var { return Var(Calendario::ler(a[0])); }},
	{"partes", [](const Args& a) -> Var { return Var(Calendario::partes(a[0])); }},
	{"escrever", [](const Args& a) -> Var { return Var(Calendario::escrever(a[0])); }},
	{"escrever_hora", [](const Args& a) -> Var { return Var(Calendario::escrever_hora(a[0])); }},
	{"recontar", [](const Args& a) -> Var { return Var(Calendario::recontar(a[0], a[1], a[2])); }},
}, &Calendario::preparar);

}  // namespace doutor
