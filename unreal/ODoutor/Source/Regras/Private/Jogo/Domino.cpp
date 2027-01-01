// Escrito por ferramentas/gd_para_cpp.py a partir de regras/domino.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Domino.h"


namespace doutor {

// O dominó de dois: 28 pedras, sete para cada um, e o resto no monte. Quem bate primeiro ganha.
// Uma pedra é um Vector2i com os dois lados. A menor ponta vem primeiro.

Var Domino::NA_MAO;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Domino::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	NA_MAO = 7;
}

// da esquerda para a direita, já viradas para encaixar
// quantos passaram seguidos: com dois, o jogo fechou
Var Domino::todas() {
	Var pedras = Var::lista({});
	for (Var a : cada(7)) {
		for (Var b : cada(range_(a, 7))) {
			pedras.append(Var::vector2i(a, b));
		}
	}
	return pedras;
}

// Quem tem a maior dobrada começa. Sem nenhuma dobrada na mão, começa você.
Var Domino::nova(Var dado) {
	Var jogo = novo<Domino>();
	jogo["monte"] = todas();
	for (Var i : cada(range_(jogo.at("monte").size() - 1, 0, -1))) {
		Fixo j = dado.chama("randi_range", {0, i});
		Var guardada = jogo.at("monte").at(i);
		jogo.at("monte")[i] = jogo.at("monte").at(j);
		jogo.at("monte")[j] = guardada;
	}
	for (Var n : cada(NA_MAO)) {
		for (Var quem : cada(2)) {
			jogo.at("maos").at(quem).append(jogo.at("monte").pop_back());
		}
	}
	Fixo maior = -1;
	for (Var quem : cada(2)) {
		for (Var pedra : cada(jogo.at("maos").at(quem))) {
			if (pedra.at("x") == pedra.at("y") && pedra.at("x") > maior) {
				maior = pedra.at("x");
				jogo["vez"] = quem;
			}
		}
	}
	return jogo;
}

// As pontas abertas, ou (-1, -1) com a mesa vazia.
Var Domino::pontas() {
	return (mesa.is_empty() ? Var(Var::vector2i(-1, -1)) : Var(Var::vector2i(mesa.at(0).at("x"), mesa.at(-1).at("y"))));
}

// Em que lados a pedra encaixa: 0 é o esquerdo, 1 é o direito.
Var Domino::lados(Var pedra) {
	if (mesa.is_empty()) {
		return Var::lista({1});
	}
	Var abertos = Var::lista({});
	for (Var lado : cada(2)) {
		if (Var::lista({pedra.at("x"), pedra.at("y")}).contem(pontas().at(lado))) {
			abertos.append(lado);
		}
	}
	return abertos;
}

Bol Domino::pode_jogar(Int quem) {
	return maos.at(quem).any(funcao([=, this](Var pedra) -> Var { return !lados(pedra).is_empty(); }));
}

void Domino::jogar(Var pedra, Int lado) {
	maos.at(vez).erase(pedra);
	Fixo virada = Var::vector2i(pedra.at("y"), pedra.at("x"));
	if (lado == 0) {
		mesa.push_front((pedra.at("y") == pontas().at("x") ? Var(pedra) : Var(virada)));
	} else if (mesa.is_empty() || pedra.at("x") == pontas().at("y")) {
		mesa.append(pedra);
	} else {
		mesa.append(virada);
	}
	passes = 0;
	vez = 1 - vez;
}

void Domino::comprar() {
	maos.at(vez).append(monte.pop_back());
}

void Domino::passar() {
	passes += 1;
	vez = 1 - vez;
}

Int Domino::soma(Int quem) {
	return maos.at(quem).reduce(funcao([=](Int total, Var pedra) -> Var { return total + pedra.at("x") + pedra.at("y"); }), 0);
}

Bol Domino::acabou() {
	return maos.at(0).is_empty() || maos.at(1).is_empty() || passes >= 2;
}

// 1 se você ganhou, -1 se perdeu, 0 se empatou. Com o jogo fechado, ganha quem tem menos pontos na mão.
Int Domino::resultado() {
	return signi_(EmOrdem{[&](const Var& o1, const Var& o2) { return o1 - o2; }, soma(1), soma(0)}.valor());
}

// A jogada do outro: [pedra, lado], ou vazio se nada encaixa.
Var Domino::escolher(Flu descuido, Var dado) {
	Fixo jogadas = Var::lista({});
	for (Var pedra : cada(maos.at(vez))) {
		for (Var lado : cada(lados(pedra))) {
			jogadas.append(Var::lista({pedra, lado}));
		}
	}
	if (jogadas.is_empty() || dado.chama("randf", {}) < descuido) {
		return (jogadas.is_empty() ? Var(Var::lista({})) : Var(jogadas.at(EmOrdem{[&](const Var& o1, const Var& o2) { return o1 % o2; }, dado.chama("randi", {}), jogadas.size()}.valor())));
	}
	Fixo melhor = Var::lista({});
	Fixo maior = -INF_;
	for (Var jogada : cada(jogadas)) {
		Var pedra = jogada.at(0);
		// Larga as pesadas e as dobradas, e prefere deixar aberta uma ponta que ainda tem na mão.
		Fixo nota = Flu(pedra.at("x") + pedra.at("y")) + (pedra.at("x") == pedra.at("y") ? Var(4.0) : Var(0.0));
		Fixo aberta = pedra.at("y");
		if (!mesa.is_empty()) {
			aberta = (pontas().at(jogada.at(1)) == pedra.at("x") ? Var(pedra.at("y")) : Var(pedra.at("x")));
		}
		for (Var outra : cada(maos.at(vez))) {
			if (outra != pedra && Var::lista({outra.at("x"), outra.at("y")}).contem(aberta)) {
				nota += 2.5;
			}
		}
		if (nota > maior) {
			maior = nota;
			melhor = jogada;
		}
	}
	return melhor;
}

static const Classe::Registro registro_Domino("domino", {
	{"todas", [](const Args& a) -> Var { return Var(Domino::todas()); }},
	{"nova", [](const Args& a) -> Var { return Var(Domino::nova(a[0])); }},
	{"new", [](const Args&) -> Var { return novo<Domino>(); }},
}, &Domino::preparar);

Domino::Domino() {
	preparar();
}

static const Campos<Domino>& campos_Domino() {
	static const Campos<Domino> tabela = {
		{"monte", campo<&Domino::monte>()},
		{"maos", campo<&Domino::maos>()},
		{"mesa", campo<&Domino::mesa>()},
		{"vez", campo<&Domino::vez>()},
		{"passes", campo<&Domino::passes>()},
		{"NA_MAO", {[](const Domino&) -> Var { return Domino::NA_MAO; }, nullptr}},
	};
	return tabela;
}

static const Metodos<Domino>& metodos_Domino() {
	static const Metodos<Domino> tabela = {
		{"todas", [](Domino& e, const Args& a) -> Var { return Var(e.todas()); }},
		{"nova", [](Domino& e, const Args& a) -> Var { return Var(e.nova(a[0])); }},
		{"pontas", [](Domino& e, const Args& a) -> Var { return Var(e.pontas()); }},
		{"lados", [](Domino& e, const Args& a) -> Var { return Var(e.lados(a[0])); }},
		{"pode_jogar", [](Domino& e, const Args& a) -> Var { return Var(e.pode_jogar(a[0])); }},
		{"jogar", [](Domino& e, const Args& a) -> Var { return (e.jogar(a[0], a[1]), Var()); }},
		{"comprar", [](Domino& e, const Args& a) -> Var { return (e.comprar(), Var()); }},
		{"passar", [](Domino& e, const Args& a) -> Var { return (e.passar(), Var()); }},
		{"soma", [](Domino& e, const Args& a) -> Var { return Var(e.soma(a[0])); }},
		{"acabou", [](Domino& e, const Args& a) -> Var { return Var(e.acabou()); }},
		{"resultado", [](Domino& e, const Args& a) -> Var { return Var(e.resultado()); }},
		{"escolher", [](Domino& e, const Args& a) -> Var { return Var(e.escolher(a[0], a[1])); }},
	};
	return tabela;
}

Var Domino::le(const Var& nome) const { return ler_campo(campos_Domino(), *this, nome); }
void Domino::por(const Var& nome, const Var& valor) { por_campo(campos_Domino(), *this, nome, valor); }
Var Domino::chama(const std::string& nome, const Args& a) { return chamar_metodo(metodos_Domino(), *this, nome, a); }
bool Domino::tem(const std::string& nome) const { return campos_Domino().count(nome) > 0; }
bool Domino::tem_metodo(const std::string& nome) const { return metodos_Domino().count(nome) > 0; }

}  // namespace doutor
