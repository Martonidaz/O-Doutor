// Escrito por ferramentas/gd_para_cpp.py a partir de regras/caca.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Caca.h"

#include "Jogo/Andancas.h"
#include "Jogo/Despojos.h"
#include "Jogo/Habilidades.h"
#include "Jogo/Lugares.h"
#include "Jogo/Roca.h"

namespace doutor {

// A caça miúda: onde há rastro hoje, quando o bicho se assusta e o que a arapuca pega de noite.
// Aqui só há contas. O bicho e as pegadas estão em vila/caca.gd.

// "medo" é a distância, em metros, em que ele percebe quem se mexe. O que ele deixa está em regras/despojos.gd.
Var Caca::BICHOS;
// Onde um rastro pode começar: beira de caminho, em chão que Lugares.livre deixa livre. Cada dia tem dois.
Var Caca::RASTROS;
Var Caca::POR_DIA;
Var Caca::PEGADAS;
Var Caca::COMPRIMENTO;
// metros do começo do rastro até o bicho
Var Caca::MAO;
// metros: a que distância dá para agarrar
Var Caca::TIRO;
// metros: o alcance da garrucha no bicho parado
Var Caca::QUIETO;
// metros por segundo: mais devagar que isto é estar parado
Var Caca::CORRENDO;
// quem corre se ouve até com o bicho comendo
Var Caca::COM_CRIA;
// a chance de ser uma fêmea com filhote
Var Caca::NA_SEMANA;
// daqui para cima é demais, e o mato se fecha
Var Caca::FECHADO;
// por quantos dias
Var Caca::DA_ARAPUCA;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Caca::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	BICHOS = Var::dicio({
		{"prea", Var::dicio({{"medo", 9.0}, {"correr", 6.5}, {"cor", "7a6248"_t}, {"tamanho", 0.75}})},
		{"moco", Var::dicio({{"medo", 11.0}, {"correr", 7.5}, {"cor", "6d6a66"_t}, {"tamanho", 1.0}})},
		{"cutia", Var::dicio({{"medo", 13.0}, {"correr", 8.5}, {"cor", "9a5a2e"_t}, {"tamanho", 1.35}})}
	});
	RASTROS = Var::lista({
		Var::vector3(-32, 0, -8),
		Var::vector3(34, 0, 8),
		Var::vector3(-47, 0, 40),
		Var::vector3(34, 0, 48),
		Var::vector3(-14, 0, 52),
		Var::vector3(16, 0, 56),
		Var::vector3(-16, 0, 78),
		Var::vector3(14, 0, 100),
		Var::vector3(-14, 0, 176),
		Var::vector3(16, 0, 192)
	});
	POR_DIA = 2;
	PEGADAS = 9;
	COMPRIMENTO = 16.0;
	MAO = 1.7;
	TIRO = 14.0;
	QUIETO = 0.4;
	CORRENDO = 3.6;
	COM_CRIA = 0.3;
	NA_SEMANA = 4;
	FECHADO = 3;
	DA_ARAPUCA = 50;
}

// por cento, no nível 1 de bichos
// Dois lugares diferentes por dia, sempre os mesmos para o mesmo dia.
Var Caca::rastros_de(Int dia) {
	Var lista = Var::lista({});
	Fixo primeiro = floori_(EmOrdem{[&](const Var& o1, const Var& o2) { return o1 * o2; }, Roca::sorte(dia, 10), RASTROS.size()}.valor());
	// O segundo pula de 1 a 9 casas para a frente: nunca cai no mesmo lugar.
	Fixo pulo = 1 + floori_(EmOrdem{[&](const Var& o1, const Var& o2) { return o1 * o2; }, Roca::sorte(dia, 11), RASTROS.size() - 1}.valor());
	for (Var i : cada(POR_DIA)) {
		Var bichos = BICHOS.keys();
		lista.append(Var::dicio({{"onde", RASTROS.at((primeiro + pulo * i) % RASTROS.size())}, {"bicho", bichos.at(floori_(EmOrdem{[&](const Var& o1, const Var& o2) { return o1 * o2; }, Roca::sorte(dia, 12 + i), bichos.size()}.valor()))}, {"cria", Roca::sorte(dia, 14 + i) < COM_CRIA}, {"id", "rastro%d"_t % i}}));
	}
	return lista;
}

// Pegada pode atravessar uma trilha. Casa e água, não.
Bol Caca::passa(Var ponto) {
	// Na primeira vila as casas vão até x = 32. Nas outras, a rua tem uma casa de cada lado.
	Fixo na_vila = absf_(ponto.at("x")) < (ponto.at("z") < 34 ? Var(32.0) : Var((ponto.at("z") < 115 ? Var(5.0) : Var(13.0))));
	return !na_vila && absf_(ponto.at("x")) < 53 && ponto.at("z") > -42 && ponto.distance_to(Lugares::LISTA.at("acude").at("centro")) > 12.0 && !Lugares::na_lavoura(ponto) && !Andancas::num_lugar(ponto);
}

// Oito direções; a primeira livre serve. A do dia vem na frente. Onde o bicho come, não pode haver nada.
Var Caca::direcao(Var rastro, Int dia) {
	for (Var i : cada(8)) {
		Fixo rumo = Vector3::RIGHT_.rotated(Vector3::UP_, Var(TAU_ * (Var(dia + i * 3) % 8)) / 8);
		if (Var::lista({4.0, 8.0, 12.0}).all(funcao([=](Flu metros) -> Var { return passa(rastro.at("onde") + rumo * metros); })) && Var::lista({COMPRIMENTO, COMPRIMENTO + 4.0}).all(funcao([=](Flu metros) -> Var { return passa(rastro.at("onde") + rumo * metros) && Lugares::livre(rastro.at("onde") + rumo * metros); }))) {
			return rumo;
		}
	}
	return Vector3::ZERO_;
}

Bol Caca::fechado(Var partida) {
	return partida.at("dia") < partida.at("campo").at("caca").at("fechado");
}

// Ele percebe quem se mexe enquanto olha em volta. Comendo, só percebe quem corre.
Bol Caca::assusta(Flu metros, Flu rapidez, Bol atento, Tex bicho, Int animais) {
	if (metros > Habilidades::distancia_do_medo(BICHOS.at(bicho).at("medo"), animais)) {
		return false;
	}
	return rapidez > (atento ? Var(QUIETO) : Var(CORRENDO));
}

// Quantos foram pegos nos últimos sete dias. O de hoje já conta.
Int Caca::na_semana(Var partida) {
	return partida.at("campo").at("caca").at("dias").filter(funcao([=](Int dia) -> Var { return dia > (partida.at("dia") - 7); })).size();
}

// Devolve verdadeiro quando passou da conta: o mato se fecha por uns dias.
Bol Caca::levar(Tex bicho, Var partida) {
	Despojos::levar(bicho, partida);
	return contar(partida);
}

// Mais um bicho manso do mato que não volta. Veado, raposa e tatu, de vila/feras.gd, contam junto com a caça miúda.
Bol Caca::contar(Var partida) {
	partida.chama("praticar", {"animais"_t, partida.at("PONTOS_POR_USO")});
	partida.at("campo").at("caca").at("dias").append(partida.at("dia"));
	partida.at("campo").at("caca")["dias"] = partida.at("campo").at("caca").at("dias").filter(funcao([=](Int dia) -> Var { return dia > (partida.at("dia") - 7); }));
	if (na_semana(partida) <= NA_SEMANA) {
		return false;
	}
	partida.at("campo").at("caca")["fechado"] = Var(partida.at("dia") + FECHADO) + 1;
	partida.at("campo").at("caca")["dias"] = Var::lista({});
	return true;
}

void Caca::soltar(Bol cria, Var partida) {
	partida.chama("aplicar", {Var::dicio({{"dinheiro", 0}, {"honra", (cria ? Var(3) : Var(1))}, {"fama", 0}})});
	partida.chama("praticar", {"animais"_t, partida.at("PONTOS_POR_USO")});
}

// --- Arapuca -----------------------------------------------------------------
Int Caca::chance_da_arapuca(Int animais) {
	return mini_(DA_ARAPUCA + 8 * (animais - 1), 90);
}

Bol Caca::armar(Var rastro, Var partida) {
	if (partida.at("campo").at("caca").at("arapuca")) {
		return false;
	}
	partida.at("campo").at("caca")["arapuca"] = Var::dicio({{"onde", rastro.at("onde")}, {"bicho", rastro.at("bicho")}, {"cria", rastro.at("cria")}, {"dia", partida.at("dia")}, {"pegou", false}});
	return true;
}

// De noite o bicho passa, ou não passa. A sorte é a do dia, e a chance é a do nível.
Var Caca::amanhecer(Var partida) {
	Var arapuca = partida.at("campo").at("caca").at("arapuca");
	if (!arapuca || arapuca.at("pegou")) {
		return Var::lista({});
	}
	arapuca["pegou"] = EmOrdem{[&](const Var& o1, const Var& o2) { return o1 < o2; }, Roca::sorte(partida.at("dia"), 20) * 100, chance_da_arapuca(partida.chama("nivel", {"animais"_t}))}.valor();
	return Var::lista({});
}

static const Classe::Registro registro_Caca("caca", {
	{"rastros_de", [](const Args& a) -> Var { return Var(Caca::rastros_de(a[0])); }},
	{"passa", [](const Args& a) -> Var { return Var(Caca::passa(a[0])); }},
	{"direcao", [](const Args& a) -> Var { return Var(Caca::direcao(a[0], a[1])); }},
	{"fechado", [](const Args& a) -> Var { return Var(Caca::fechado(a[0])); }},
	{"assusta", [](const Args& a) -> Var { return Var(Caca::assusta(a[0], a[1], a[2], a[3], a[4])); }},
	{"na_semana", [](const Args& a) -> Var { return Var(Caca::na_semana(a[0])); }},
	{"levar", [](const Args& a) -> Var { return Var(Caca::levar(a[0], a[1])); }},
	{"contar", [](const Args& a) -> Var { return Var(Caca::contar(a[0])); }},
	{"soltar", [](const Args& a) -> Var { return (Caca::soltar(a[0], a[1]), Var()); }},
	{"chance_da_arapuca", [](const Args& a) -> Var { return Var(Caca::chance_da_arapuca(a[0])); }},
	{"armar", [](const Args& a) -> Var { return Var(Caca::armar(a[0], a[1])); }},
	{"amanhecer", [](const Args& a) -> Var { return Var(Caca::amanhecer(a[0])); }},
}, &Caca::preparar);

}  // namespace doutor
