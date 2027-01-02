// Escrito por ferramentas/gd_para_cpp.py a partir de regras/festejos.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Festejos.h"

#include "Jogo/Calendario.h"

namespace doutor {

// A folhinha das festas: que dia cai o entrudo, a Paixão, o Natal e cada feriado do Império.
// As festas juninas têm regras próprias, em regras/festa.gd. O que se faz em cada festa está em regras/ritos.gd.

// Festas com dia certo. De mês e dia até mês e dia, contando os dois.
Var Festejos::FIXAS;
// Festas que andam com a Páscoa: quantos dias antes (negativo) ou depois dela.
Var Festejos::MOVEIS;
// Os três dias de festa nacional que a lei de 1848 deixou.
Var Festejos::NACIONAIS;
Var Festejos::ANO;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Festejos::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	FIXAS = Var::dicio({
		{"constituicao", Var::lista({Var::lista({3, 25}), Var::lista({3, 25})})},
		{"independencia", Var::lista({Var::lista({9, 7}), Var::lista({9, 7})})},
		{"finados", Var::lista({Var::lista({11, 2}), Var::lista({11, 2})})},
		{"aniversario", Var::lista({Var::lista({12, 2}), Var::lista({12, 2})})},
		{"galo", Var::lista({Var::lista({12, 24}), Var::lista({12, 24})})},
		{"boi", Var::lista({Var::lista({12, 25}), Var::lista({1, 6})})}
	});
	MOVEIS = Var::dicio({
		{"entrudo", Var::lista({-49, -47})},
		{"paixao", Var::lista({-2, -2})},
		{"judas", Var::lista({-1, -1})}
	});
	NACIONAIS = Var::lista({"constituicao"_t, "independencia"_t, "aniversario"_t});
	ANO = 366;
}

// até onde procurar a próxima festa
// O domingo de Páscoa é o primeiro depois da lua cheia que vem a partir de 21 de março.
// A conta é a de Gauss e Butcher. Só usa divisão inteira e resto: a divisão diz quantas vezes coube, e o resto, o que sobrou.
Int Festejos::pascoa(Int ano) {
	Fixo lua = ano % 19;  // a lua volta às mesmas datas a cada 19 anos
	Fixo seculo = ano / 100;
	Fixo resto = ano % 100;
	// "cheia" é quantos dias depois de 21 de março vem a lua cheia. O século entra por causa dos anos bissextos pulados.
	Fixo cheia = Var(Var(19 * lua + seculo - seculo / 4 - Var(Var(seculo - Var(seculo + 8) / 25) + 1) / 3) + 15) % 30;
	// "domingo" é quantos dias faltam dali até o domingo.
	Fixo domingo = Var(32 + 2 * (seculo % 4) + 2 * (resto / 4) - cheia - resto % 4) % 7;
	Fixo ajuste = Var(lua + 11 * cheia + 22 * domingo) / 451;  // duas exceções da Igreja, para não passar de 25 de abril
	Fixo conta = Var(cheia + domingo - 7 * ajuste) + 114;
	return Calendario::ler("%04d-%02d-%02d"_t % Var::lista({ano, conta / 31, Var(conta % 31) + 1}));
}

// As festas de um dia, pelo nome. Quase sempre a lista vem vazia.
Var Festejos::no_dia(Int data) {
	Fixo hoje = Calendario::partes(data);
	Int qual = hoje.at("month") * 100 + hoje.at("day");  // 25 de dezembro vira 1225: dá para comparar com < e >
	Var lista = Var::lista({});
	for (Tex id : cada(FIXAS)) {
		Int de = FIXAS.at(id).at(0).at(0) * 100 + FIXAS.at(id).at(0).at(1);
		Int ate = FIXAS.at(id).at(1).at(0) * 100 + FIXAS.at(id).at(1).at(1);
		// Uma festa que vira o ano começa depois do dia em que acaba: vale de "de" em diante ou até "ate".
		if ((de <= ate ? Var(qual >= de && qual <= ate) : Var(qual >= de || qual <= ate))) {
			lista.append(id);
		}
	}
	Int depois = data - pascoa(hoje.at("year"));
	for (Tex id : cada(MOVEIS)) {
		if (depois >= MOVEIS.at(id).at(0) && depois <= MOVEIS.at(id).at(1)) {
			lista.append(id);
		}
	}
	return lista;
}

// As repartições do governo fecham: domingo, festa nacional, Paixão, Finados e Natal.
Bol Festejos::feriado(Int data) {
	Fixo hoje = Calendario::partes(data);
	if (hoje.at("weekday") == 0 || (hoje.at("month") == 12 && hoje.at("day") == 25)) {
		return true;
	}
	return no_dia(data).any(funcao([=](Tex id) -> Var { return NACIONAIS.contem(id) || Var::lista({"paixao"_t, "finados"_t}).contem(id); }));
}

// As próximas festas, a partir de hoje: [{"id": "judas", "data": -33494}, ...]. Uma festa de vários dias conta no primeiro.
Var Festejos::proximas(Int data, Int quantas) {
	Var lista = Var::lista({});
	Var vistas = Var::lista({});
	for (Var dia : cada(range_(data, data + ANO))) {
		for (Var id : cada(no_dia(dia))) {
			if (!vistas.contem(id)) {
				vistas.append(id);
				lista.append(Var::dicio({{"id", id}, {"data", dia}}));
				if (lista.size() == quantas) {
					return lista;
				}
			}
		}
	}
	return lista;
}

static const Classe::Registro registro_Festejos("festejos", {
	{"pascoa", [](const Args& a) -> Var { return Var(Festejos::pascoa(a[0])); }},
	{"no_dia", [](const Args& a) -> Var { return Var(Festejos::no_dia(a[0])); }},
	{"feriado", [](const Args& a) -> Var { return Var(Festejos::feriado(a[0])); }},
	{"proximas", [](const Args& a) -> Var { return Var(Festejos::proximas(a[0], a[1])); }},
}, &Festejos::preparar);

}  // namespace doutor
